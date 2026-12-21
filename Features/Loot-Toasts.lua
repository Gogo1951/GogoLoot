--------------------------------------------------------------------------------
-- GogoLoot Loot Toasts
--------------------------------------------------------------------------------

--[[
    Speedy Loot hides the loot window, so the only record of what was picked up
    is the chat log. Toasts are a small on-screen readout of the same thing:
    icon, colored link, quantity. Which loot gets one is the Filters rows: a
    Mine and a Group box per item type (see ns.LOOT_TOAST_FILTER_ROWS), so the
    rest of the group's pickups can join the player's, each naming its looter.
    An item won on a roll says how it was won.

    The stack reads like a chat log. A new entry appears at the anchor and
    everything already on screen shifts one row away from it, upward by
    default, downward when lootToastGrowth is "DOWN", so the oldest row is
    always the one at the far end, fading out of it. That keeps the reading
    order stable, and the row the player just triggered is always in the same
    place on screen.

    The anchor the stack hangs from, its drag handle and the first-login
    introduction live in Features/Loot-Toasts-Handle.lua.
]]
local _, ns = ...
local L = ns.L
local GetColor = ns.GetColor
local LSM = LibStub("LibSharedMedia-3.0")

--[[
    THE GRID. Every size in a row is a step of the 2, 4, 8, 16, 32 scale at
    the default font size (GRID_FONT_SIZE, 16), and scales with the font from
    there (GridSize), so the layout keeps its proportions at every size. At 16:

        row 32, the framed icon filling it: 28 of art inside a 2 border
        8 from the frame to the text, 8 between rows, so 40 row to row

    The frame is the item's quality color, the way bags and the loot window
    mark quality, and its corners are rounded (see ICON_BORDER_MASK). The icon
    art is cropped by ICON_CROP on every side to drop the bevel Blizzard
    paints into each icon, which would otherwise double the frame.
]]
local GRID_FONT_SIZE = 16
local ROW_UNITS = 32
local BORDER_UNITS = 2
local TEXT_GAP_UNITS = 8
local ROW_SPACING_UNITS = 8
local ICON_CROP = 0.07

--[[
    Rounded corners. A texture can't round its own corners, so each square is
    cut by an alpha mask shipped with the add-on: the frame by one whose
    corners are 4 of its 32, the art by one whose corners are 2 of its 28, so
    the two curves stay concentric (outer radius less the border) at every
    size. Both are 64-pixel squares, a power of two as masks must be.
]]
local ICON_BORDER_MASK = "Interface\\AddOns\\GogoLoot\\Includes\\Images\\Toast-Icon-Border-Mask.tga"
local ICON_ART_MASK = "Interface\\AddOns\\GogoLoot\\Includes\\Images\\Toast-Icon-Art-Mask.tga"

--[[
    A dark shade behind each row, darkest at the icon and fading to nothing a
    few characters past the end of the text, so the text holds up over a bright
    world without a hard box edge. BACKDROP_TAIL_UNITS is that fade-out run
    beyond the text, on the grid (64 at the default size). The shade starts
    under the middle of the icon, so its square end stays hidden behind the
    rounded frame.
]]
local BACKDROP_ALPHA = 0.7
local BACKDROP_DARK = CreateColor(0, 0, 0, BACKDROP_ALPHA)
local BACKDROP_CLEAR = CreateColor(0, 0, 0, 0)
local BACKDROP_TAIL_UNITS = 64

--[[
    Motion. A new row slides in from the side the stack lines up on and fades
    up while it does; a burst of loot enters one row per
    ns.LOOT_TOAST_ENTRY_INTERVAL rather than all at once, so each can be read
    as it arrives. The slide is on the grid too (16 at the default size).
]]
local SLIDE_DURATION = 0.2
local SLIDE_UNITS = 16

local FLASH_MIN_QUALITY = 4
local FLASH_ALPHA = 0.6
local FLASH_DURATION = 1

--[[
    How wide a row may get: roughly 64 characters at any size, since a glyph
    averages about half the em box. That clears the longest thing Classic can
    name, a random-suffix weapon, with room for a quantity. It scales with the
    font, because doubling the font halves how many characters fit a fixed
    width. It is a ceiling, not the working width: Measure sizes the text to the
    string and truncates only a name that overruns it.
]]
local TEXT_WIDTH_RATIO = 32

-- Sample rows the position preview shows when the cap is Unlimited, which has no count to mirror.
local SAMPLE_COUNT_UNLIMITED = 8

local pool = {}
local active = {}
local samples = {}

--------------------------------------------------------------------------------
-- Appearance
--------------------------------------------------------------------------------

--[[
    Fonts come from LibSharedMedia, the registry other add-ons publish their
    faces into. GogoLoot ships it, so the dropdown is never empty: on its own
    the library still registers the faces the client itself carries, and it
    masks its list by locale, so a koKR client is only offered faces that can
    draw Korean.

    "DEFAULT" is our own sentinel rather than a registered face: it resolves to
    whatever GameFontNormal uses, the only right answer on a locale whose client
    ships its own font. A face the library no longer knows falls back to it too.
]]
local function FontPath(value, defaultPath)
	if not value or value == "DEFAULT" then
		return defaultPath
	end
	return LSM:IsValid("font", value) and LSM:Fetch("font", value) or defaultPath
end

-- Rebuilt on every call, so a face registered by a later add-on still turns up.
---@return table values
---@return table sorting
function ns.GetLootToastFontChoices()
	local values = { DEFAULT = L["LOOT_TOASTS_FONT_DEFAULT"] }
	local sorting = { "DEFAULT" }
	for _, fontName in ipairs(LSM:List("font")) do
		values[fontName] = fontName
		sorting[#sorting + 1] = fontName
	end
	return values, sorting
end

--[[
    THE FLAG STRING CARRIES THE WEIGHT, because the client offers no bold:
    SetFont takes a face, a size and a flag string, and a thicker outline is what
    reads as heavier against a bright world. "NONE" is ours and resolves to the
    empty string SetFont expects.
]]
local function ResolveFlags()
	local flags = ns.db and ns.db.profile.lootToastFontFlags
	if not flags or flags == "NONE" then
		return ""
	end
	return flags
end

local function FontSize()
	return (ns.db and ns.db.profile.lootToastFontSize) or ns.LOOT_TOAST_FONT_SIZE_MIN
end

--[[
    Resolved once per restack and passed down: every row in a pass uses the same
    face. Deliberately not cached across restacks, so a face registered later,
    or a font change, reaches rows already on screen.
]]
local function ResolveFont()
	local fallbackPath = GameFontNormal:GetFont()
	return FontPath(ns.db and ns.db.profile.lootToastFont, fallbackPath), FontSize(), ResolveFlags(), fallbackPath
end

-- The flags ride both calls, so a face that fails to load keeps its weight on the fallback.
local function ApplyFont(fontString, path, size, flags, fallbackPath)
	if fontString:SetFont(path, size, flags) == false then
		fontString:SetFont(fallbackPath, size, flags)
	end
end

local function GridSize(units, minimum)
	return math.max(minimum, math.floor(units * FontSize() / GRID_FONT_SIZE + 0.5))
end

local function FramedIconSize()
	return GridSize(ROW_UNITS, 8)
end

local function BorderSize()
	return GridSize(BORDER_UNITS, 1)
end

local function IconSize()
	return FramedIconSize() - 2 * BorderSize()
end

local function IconGap()
	return GridSize(TEXT_GAP_UNITS, 2)
end

local function RowSpacing()
	return GridSize(ROW_SPACING_UNITS, 2)
end

--[[
    Unlimited is stored as 0, which must never reach the cap arithmetic as a
    number: `#active >= 0` is always true and would retire every row the moment
    it was drawn. It resolves to infinity, so the same comparison never fires.
]]
local function MaxVisible()
	local limit = ns.db and ns.db.profile.lootToastMaxVisible
	if not limit or limit <= ns.LOOT_TOAST_UNLIMITED then
		return math.huge
	end
	return limit
end

local function RowWidth()
	return FramedIconSize() + IconGap() + math.floor(FontSize() * TEXT_WIDTH_RATIO)
end

--[[
    Which end of the anchor a row hangs off, and which side of the row its icon
    takes. The handle's caption goes to the opposite end, so the preview text and
    the rows never collide.
]]
local function AlignsRight()
	return ns.db ~= nil and ns.db.profile.lootToastAlign == "RIGHT"
end

-- The handle lays its caption out by the same alignment (Features/Loot-Toasts-Handle.lua).
ns.LootToastsAlignRight = AlignsRight

local function RowHeight()
	return FramedIconSize()
end

--[[
    One owner for every font-dependent measurement and the row's internal
    layout, run from Restack, so a change to the font, size or alignment reaches
    toasts already on screen.

    THE TRAP: a text box spanning the whole row makes the name's position depend
    on its justification, and one row holding a stale justification stranded
    its name at the far end, far from its own icon. So the box is sized to the
    string (SetWidth(0) auto-sizes) and pinned to the icon; only a name too long
    for the row takes a fixed width, and it fills that box.
]]
local function Measure(toast, path, size, flags, fallbackPath)
	local iconSize = IconSize()
	local border = BorderSize()
	local gap = IconGap()
	local tail = GridSize(BACKDROP_TAIL_UNITS, 8)
	local iconMiddle = math.floor(FramedIconSize() / 2)
	toast:SetSize(RowWidth(), RowHeight())
	toast.icon:SetSize(iconSize, iconSize)
	toast.icon:ClearAllPoints()
	toast.text:ClearAllPoints()
	toast.backdrop:ClearAllPoints()

	toast.border:ClearAllPoints()
	toast.border:SetPoint("TOPLEFT", toast.icon, "TOPLEFT", -border, border)
	toast.border:SetPoint("BOTTOMRIGHT", toast.icon, "BOTTOMRIGHT", border, -border)

	-- Font first: SetFont resets a font string's justification.
	ApplyFont(toast.text, path, size, flags, fallbackPath)

	-- SetGradient's first color is always the left end, so the colors swap with the alignment.
	local dark, clear = BACKDROP_DARK, BACKDROP_CLEAR
	toast.text:SetWidth(0)
	if AlignsRight() then
		toast.icon:SetPoint("RIGHT", -border, 0)
		toast.text:SetPoint("RIGHT", toast.border, "LEFT", -gap, 0)
		toast.text:SetJustifyH("RIGHT")
		toast.backdrop:SetPoint("TOPRIGHT", -iconMiddle, 0)
		toast.backdrop:SetPoint("BOTTOMRIGHT", -iconMiddle, 0)
		toast.backdrop:SetPoint("LEFT", toast.text, "LEFT", -tail, 0)
		toast.backdrop:SetGradient("HORIZONTAL", clear, dark)
		if toast.flashColor then
			toast.flash:SetGradient("HORIZONTAL", toast.flashClear, toast.flashColor)
		end
	else
		toast.icon:SetPoint("LEFT", border, 0)
		toast.text:SetPoint("LEFT", toast.border, "RIGHT", gap, 0)
		toast.text:SetJustifyH("LEFT")
		toast.backdrop:SetPoint("TOPLEFT", iconMiddle, 0)
		toast.backdrop:SetPoint("BOTTOMLEFT", iconMiddle, 0)
		toast.backdrop:SetPoint("RIGHT", toast.text, "RIGHT", tail, 0)
		toast.backdrop:SetGradient("HORIZONTAL", dark, clear)
		if toast.flashColor then
			toast.flash:SetGradient("HORIZONTAL", toast.flashColor, toast.flashClear)
		end
	end

	local maxTextWidth = RowWidth() - FramedIconSize() - gap
	if toast.text:GetStringWidth() > maxTextWidth then
		toast.text:SetWidth(maxTextWidth)
	end

	toast.hover:ClearAllPoints()
	if AlignsRight() then
		toast.hover:SetPoint("TOPRIGHT", toast.border, "TOPRIGHT")
		toast.hover:SetPoint("BOTTOMRIGHT", toast.border, "BOTTOMRIGHT")
		toast.hover:SetPoint("LEFT", toast.text, "LEFT")
	else
		toast.hover:SetPoint("TOPLEFT", toast.border, "TOPLEFT")
		toast.hover:SetPoint("BOTTOMLEFT", toast.border, "BOTTOMLEFT")
		toast.hover:SetPoint("RIGHT", toast.text, "RIGHT")
	end
end

-- Coin has no quality, so its frame stays black.
local function SetToastQuality(toast, quality)
	if quality then
		toast.border:SetVertexColor(ns.GetQualityColorRGB(quality))
	else
		toast.border:SetVertexColor(0, 0, 0)
	end
end

--------------------------------------------------------------------------------
-- Toast Frames
--------------------------------------------------------------------------------

-- The time on screen is a setting, so it is stamped on the animation at play time.
local function PlayFade(toast)
	toast.fadeOut:SetStartDelay(ns.db.profile.lootToastDuration)
	toast.fade:Play()
end

--[[
    New loot keeps the whole stack up: every row already on screen starts its
    time over, and one already fading comes back to full, so a run of pickups
    stays readable together and leaves together. Not a row under the pointer,
    whose fade is paused for its tooltip and resumes when the pointer leaves,
    and not the samples, which never fade.

    THE TRAP: stopping a fade can fire its OnFinished, which would release the
    row. `restarting` tells that handler this stop is not the end.
]]
local function RestartFades()
	for _, toast in ipairs(active) do
		if not toast.isSample and not toast.hovered then
			toast.restarting = true
			toast.fade:Stop()
			toast.restarting = nil
			toast:SetAlpha(1)
			PlayFade(toast)
		end
	end
end

local function PlayEnter(toast)
	local distance = GridSize(SLIDE_UNITS, 4)
	local offset = AlignsRight() and distance or -distance
	toast.enterOffset:SetOffset(offset, 0)
	toast.enterSlide:SetOffset(-offset, 0)
	toast.enter:Play()
end

local function PlayFlash(toast, quality)
	if not quality or quality < FLASH_MIN_QUALITY then
		toast.flashColor = nil
		toast.flash:Hide()
		return
	end
	local r, g, b = ns.GetQualityColorRGB(quality)
	toast.flashColor, toast.flashClear = CreateColor(r, g, b, FLASH_ALPHA), CreateColor(r, g, b, 0)
	toast.flash:Show()
	toast.flashAnimation:Play()
end

--[[
    Whether a row's hover area takes the pointer: only an item row, and only
    with Enable Tooltips on Loot Toast Items on. Off, the whole stack is mouse
    transparent, so hovering and clicking go straight to the world beneath.
]]
local function TakesPointer(toast)
	return toast.itemLink ~= nil and ns.db ~= nil and ns.db.profile.lootToastTooltips == true
end

--[[
    An item row shows the item's own tooltip on hover, the one chat shows for
    the same link. It sits against the hovered icon and name, on the side away
    from where the rows line up. THE TRAP: not against the row's frame, which is
    RowWidth() wide whatever the text, so a short name left the tooltip stranded
    far across the screen. The fade pauses while the pointer is on the row and
    resumes where it left off, so a row can't vanish from under a tooltip being read.
]]
local function OnToastEnter(hover)
	local toast = hover:GetParent()
	if not TakesPointer(toast) then
		return
	end
	toast.hovered = true
	toast.fade:Pause()
	GameTooltip:SetOwner(hover, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	if AlignsRight() then
		GameTooltip:SetPoint("RIGHT", hover, "LEFT")
	else
		GameTooltip:SetPoint("LEFT", hover, "RIGHT")
	end
	GameTooltip:SetHyperlink(toast.itemLink)
	GameTooltip:Show()
end

local function OnToastLeave(hover)
	local toast = hover:GetParent()
	toast.hovered = nil
	if GameTooltip:IsOwned(hover) then
		GameTooltip:Hide()
	end
	-- Hiding a row under the pointer leaves it too, and a pooled row has no fade to resume.
	if toast.itemLink and not toast.pooled then
		toast.fade:Play()
	end
end

local function AcquireToast()
	local toast = table.remove(pool)
	if toast then
		toast.pooled = nil
		return toast
	end
	toast = CreateFrame("Frame", nil, UIParent)
	-- Measure positions the backdrop, border, icon, text and hover area per alignment; the flash follows the backdrop.
	-- White bases, so the gradient and the quality tint are the only color either carries.
	toast.backdrop = toast:CreateTexture(nil, "BACKGROUND")
	toast.backdrop:SetColorTexture(1, 1, 1, 1)
	-- The Epic flash glows over the shade, across the same span; its gradient is painted with the shade's.
	toast.flash = toast:CreateTexture(nil, "BACKGROUND", nil, 1)
	toast.flash:SetColorTexture(1, 1, 1, 1)
	toast.flash:SetBlendMode("ADD")
	toast.flash:SetAllPoints(toast.backdrop)
	toast.flash:Hide()
	toast.border = toast:CreateTexture(nil, "BORDER")
	toast.border:SetColorTexture(1, 1, 1, 1)
	toast.icon = toast:CreateTexture(nil, "ARTWORK")
	toast.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	-- The masks follow their textures' size and place, so Measure never touches them.
	toast.borderMask = toast:CreateMaskTexture()
	toast.borderMask:SetTexture(ICON_BORDER_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	toast.borderMask:SetAllPoints(toast.border)
	toast.border:AddMaskTexture(toast.borderMask)
	toast.iconMask = toast:CreateMaskTexture()
	toast.iconMask:SetTexture(ICON_ART_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	toast.iconMask:SetAllPoints(toast.icon)
	toast.icon:AddMaskTexture(toast.iconMask)
	toast.text = toast:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	-- One line, always. An over-long name truncates rather than breaking the row.
	toast.text:SetWordWrap(false)

	--[[
        THE TRAP: the row is far wider than its text (RowWidth is a ceiling), so
        a mouse-enabled row would put a long invisible strip over the world. The
        hover area is a child covering only the icon and text (see Measure), it
        takes the pointer only on an item row with tooltips on (see TakesPointer), and it never
        takes clicks, so a click on a toast still reaches whatever is behind it.
    ]]
	toast.hover = CreateFrame("Frame", nil, toast)
	toast.hover:SetMouseClickEnabled(false)
	toast.hover:SetMouseMotionEnabled(false)
	toast.hover:SetScript("OnEnter", OnToastEnter)
	toast.hover:SetScript("OnLeave", OnToastLeave)

	toast.fade = toast:CreateAnimationGroup()
	toast.fadeOut = toast.fade:CreateAnimation("Alpha")
	toast.fadeOut:SetFromAlpha(1)
	toast.fadeOut:SetToAlpha(0)
	toast.fadeOut:SetDuration(ns.LOOT_TOAST_FADE_DURATION)
	toast.fade:SetScript("OnFinished", function(group)
		local finished = group:GetParent()
		if not finished.restarting then
			ns.ReleaseLootToast(finished)
		end
	end)

	--[[
	    The slide: a zero-length jump out to the side, then the glide back to
	    the row's place while it fades up. Translations don't persist, so the
	    row is exactly where Restack put it once this ends, and a restack while
	    it plays carries the slide along with the row.
	]]
	toast.enter = toast:CreateAnimationGroup()
	toast.enterOffset = toast.enter:CreateAnimation("Translation")
	toast.enterOffset:SetDuration(0)
	toast.enterOffset:SetOrder(1)
	toast.enterSlide = toast.enter:CreateAnimation("Translation")
	toast.enterSlide:SetDuration(SLIDE_DURATION)
	toast.enterSlide:SetOrder(2)
	toast.enterSlide:SetSmoothing("OUT")
	local enterAlpha = toast.enter:CreateAnimation("Alpha")
	enterAlpha:SetFromAlpha(0)
	enterAlpha:SetToAlpha(1)
	enterAlpha:SetDuration(SLIDE_DURATION)
	enterAlpha:SetOrder(2)

	toast.flashAnimation = toast:CreateAnimationGroup()
	local flashFade = toast.flashAnimation:CreateAnimation("Alpha")
	flashFade:SetTarget(toast.flash)
	flashFade:SetFromAlpha(1)
	flashFade:SetToAlpha(0)
	flashFade:SetDuration(FLASH_DURATION)
	toast.flashAnimation:SetScript("OnFinished", function()
		toast.flash:Hide()
	end)
	return toast
end

--[[
    `active` runs oldest first, and the offset is measured from the END of the
    list, so the newest row sits at the anchor and age carries a row away from
    it. Adding a row raises the count, so every row already up moves one step;
    retiring the oldest drops the count and every survivor's index together,
    which cancels, so nothing near the anchor twitches.

    Rows pin to a corner of the anchor, never its center: growth picks the top
    or bottom edge and alignment picks the left or right end. Centered, a row's
    width would decide where its icon landed and a font change would walk the
    stack across the screen.
]]
local function Restack()
	local count = #active
	local step = RowHeight() + RowSpacing()
	local growDown = ns.db and ns.db.profile.lootToastGrowth == "DOWN"
	local corner = (growDown and "TOP" or "BOTTOM") .. (AlignsRight() and "RIGHT" or "LEFT")
	local path, size, flags, fallbackPath = ResolveFont()
	for index, toast in ipairs(active) do
		Measure(toast, path, size, flags, fallbackPath)
		toast:ClearAllPoints()
		local offset = (count - index) * step
		toast:SetPoint(corner, ns.GetLootToastAnchor(), corner, 0, growDown and -offset or offset)
	end
end

--[[
    THE TRAP: callers loop until a list shrinks, so a release that removed
    nothing would spin forever and freeze the client. The two removals below
    therefore ALWAYS run, and every call makes progress.

    Only the pooling is idempotent: stopping the fade can fire its own
    OnFinished, which releases the same frame again, and pooling it twice would
    hand one frame out as two rows.

    A loop releasing several rows passes skipRestack and restacks once after it.
]]
---@param toast table
---@param skipRestack boolean|nil
---@return nil
function ns.ReleaseLootToast(toast, skipRestack)
	for index, candidate in ipairs(samples) do
		if candidate == toast then
			table.remove(samples, index)
			break
		end
	end
	for index, candidate in ipairs(active) do
		if candidate == toast then
			table.remove(active, index)
			break
		end
	end
	if not toast.pooled then
		toast.pooled = true
		toast.countItem = nil
		toast.itemLink = nil
		toast.merge = nil
		toast.isSample = nil
		toast.awaitedItem = nil
		toast.hovered = nil
		toast.flashColor = nil
		toast.enter:Stop()
		toast.flashAnimation:Stop()
		toast.flash:Hide()
		toast.hover:SetMouseMotionEnabled(false)
		if GameTooltip:IsOwned(toast.hover) then
			GameTooltip:Hide()
		end
		toast.fade:Stop()
		toast:Hide()
		toast:SetAlpha(1)
		pool[#pool + 1] = toast
	end
	if not skipRestack then
		Restack()
	end
end

--------------------------------------------------------------------------------
-- Entry Points
--------------------------------------------------------------------------------

--[[
    Bag Count: how many of the item the player now carries, after the count
    the toast looted, as "x3 (27)". It reads live rather than once, because the
    client may print the loot line before the bags take the item or after: the
    count is read as the toast goes up and again whenever the bags settle while
    it is on screen, so it always lands on the true number. Shown only when it
    says more than the toast's own count, so a first stack or a piece of gear
    reads as before.
]]
local function WriteToastText(toast)
	local carried = toast.countItem and ns.db.profile.lootToastBagCount and C_Item.GetItemCount(toast.countItem)
	if carried and carried > toast.countQuantity then
		toast.text:SetText(toast.baseText .. " " .. L["LOOT_TOASTS_BAG_COUNT"]:format(carried))
	else
		toast.text:SetText(toast.baseText)
	end
end

--[[
    Everything a row does once its icon and text are decided, so an item and a
    coin pile reach the screen the same way. The cap retires the OLDEST toast
    rather than dropping the new one: a burst of loot should show what just
    arrived. An item row passes its link, for its tooltip; an item of the
    player's own also passes its id and looted count, for Bag Count. An item
    row that can take more of its item carries its merge (see PushToast).
]]
---@param entry table # icon, text, itemLink, countItem, countQuantity, quality (nil for coin), merge
---@return nil
local function EnterToast(entry)
	-- The Restack below covers every release here.
	while #active >= MaxVisible() do
		ns.ReleaseLootToast(active[1], true)
	end
	RestartFades()
	local toast = AcquireToast()
	toast.icon:SetTexture(entry.icon)
	SetToastQuality(toast, entry.quality)
	toast.baseText, toast.countItem, toast.countQuantity = entry.text, entry.countItem, entry.countQuantity
	toast.itemLink = entry.itemLink
	toast.merge = entry.merge
	if toast.merge then
		toast.merge.at = GetTime()
	end
	toast.hover:SetMouseMotionEnabled(TakesPointer(toast))
	WriteToastText(toast)
	toast:SetAlpha(1)
	toast:Show()
	active[#active + 1] = toast
	-- The flash's colors first: Restack paints its gradient with the shade's.
	PlayFlash(toast, entry.quality)
	Restack()
	PlayEnter(toast)
	PlayFade(toast)
end

--[[
    Rows enter one per ns.LOOT_TOAST_ENTRY_INTERVAL. A row with nothing ahead
    of it and no row just entered goes up at once; anything else waits its turn
    in `pending`, which drains on one timer at a time. Bag Count is read as a
    row enters, not as it queues, so a queued row still lands on the true
    count. Turning the toasts off empties the queue.
]]
local pending = {}
local lastEntryAt = nil
local drainScheduled = false

local ScheduleDrain

local function DrainPending()
	drainScheduled = false
	if not ns.db or not ns.db.profile.lootToasts then
		wipe(pending)
		return
	end
	local entry = table.remove(pending, 1)
	if entry then
		lastEntryAt = GetTime()
		EnterToast(entry)
	end
	if #pending > 0 then
		ScheduleDrain()
	end
end

function ScheduleDrain()
	if drainScheduled then
		return
	end
	drainScheduled = true
	C_Timer.After(math.max(0, (lastEntryAt or 0) + ns.LOOT_TOAST_ENTRY_INTERVAL - GetTime()), DrainPending)
end

--[[
    MERGING. The client can print one loot line per item for a single purchase
    or move, so a stack of 200 arrows read as a column of single arrows. A line
    carrying a merge (same item, same looter, not won on a roll) adds its count
    to a row for that item still waiting in the queue, or to one on screen that
    took its last addition within ns.LOOT_TOAST_MERGE_WINDOW, instead of putting
    up a row of its own. The row then reads the total, "x200".
]]
local function AddToMerge(held, incoming)
	held.count = held.count + incoming.count
	return held.build(held.count)
end

local function MergeIntoQueued(incoming)
	for _, entry in ipairs(pending) do
		local held = entry.merge
		if held and held.key == incoming.key then
			entry.text = AddToMerge(held, incoming)
			if entry.countItem then
				entry.countQuantity = held.count
			end
			return true
		end
	end
	return false
end

local function MergeIntoShown(incoming)
	local now = GetTime()
	for _, toast in ipairs(active) do
		local held = toast.merge
		if held and held.key == incoming.key and now - held.at <= ns.LOOT_TOAST_MERGE_WINDOW then
			toast.baseText = AddToMerge(held, incoming)
			held.at = now
			if toast.countItem then
				toast.countQuantity = held.count
			end
			WriteToastText(toast)
			RestartFades()
			Restack()
			return true
		end
	end
	return false
end

---@param merge table|nil # key, count, and build(count) giving the row's text
local function PushToast(icon, text, itemLink, countItem, countQuantity, quality, merge)
	if merge and (MergeIntoQueued(merge) or MergeIntoShown(merge)) then
		return
	end
	local entry = {
		icon = icon,
		text = text,
		itemLink = itemLink,
		countItem = countItem,
		countQuantity = countQuantity,
		quality = quality,
		merge = merge,
	}
	local now = GetTime()
	if #pending == 0 and (not lastEntryAt or now - lastEntryAt >= ns.LOOT_TOAST_ENTRY_INTERVAL) then
		lastEntryAt = now
		EnterToast(entry)
		return
	end
	pending[#pending + 1] = entry
	ScheduleDrain()
end

-- The money toasts reach the screen the same way (Features/Loot-Toasts-Money.lua).
ns.PushLootToast = PushToast

local function LooterNameColor(looterName)
	return ns:GetGroupMemberClassColor(looterName) or GetColor("HELP")
end

-- A group item turned down while uncached (bind type unknown) is judged once more.
local GROUP_ITEM_RETRY_SECONDS = 1

--[[
    The square brackets a link carries are chat punctuation, marking where a
    link starts and ends in running text; a toast is one item on its own line,
    so they go. The escape sequence stays, so the text is still a real link.

    A group member's loot names its looter after the item, so every row's item
    still starts at its icon. An item won on a roll adds the winning roll, in
    silver, after the looter, or after "You Won" when it was the player's,
    while Winning Roll is on for that side.
]]
local function ItemToastText(itemLink, count, looterText, rollText)
	local text = string.gsub(itemLink, "|h%[(.-)%]|h", "|h%1|h")
	if count > 1 then
		text = text .. " " .. L["ITEM_QUANTITY"]:format(count)
	end
	if looterText and rollText then
		return L["LOOT_TOASTS_LOOTED_BY_ROLL"]:format(text, looterText, rollText)
	end
	if looterText then
		return L["LOOT_TOASTS_LOOTED_BY"]:format(text, looterText)
	end
	if rollText then
		return L["LOOT_TOASTS_YOU_WON_ROLL"]:format(text, rollText)
	end
	return text
end

---@param itemLink string
---@param quantity number|nil
---@param looterName string|nil # nil for the player's own loot
---@param winningRoll string|nil # the roll it was won with, as LOOT_TOASTS_ROLL_RESULT reads
---@param retried boolean|nil # true on the second look at an uncached group item
---@return nil
function ns.ShowLootToast(itemLink, quantity, looterName, winningRoll, retried)
	if not itemLink or not ns.db or not ns.db.profile.lootToasts then
		return
	end
	local itemIdentifier = tonumber(string.match(itemLink, "item:(%d+)"))
	local quality = ns.GetLinkQuality(itemLink)
	if not ns.IsLootToastWanted(quality, itemIdentifier, looterName) then
		if looterName and itemIdentifier and not retried and not C_Item.GetItemInfo(itemIdentifier) then
			C_Item.RequestLoadItemDataByID(itemIdentifier)
			C_Timer.After(GROUP_ITEM_RETRY_SECONDS, function()
				ns.ShowLootToast(itemLink, quantity, looterName, winningRoll, true)
			end)
		end
		return
	end
	local count = quantity or 1
	local profile = ns.db.profile
	local showRoll = winningRoll
		and (looterName and profile.lootToastWinningRollGroup or not looterName and profile.lootToastWinningRollMine)
	local rollText = showRoll and (GetColor("HELP") .. winningRoll .. "|r") or nil
	local looterText = looterName and (LooterNameColor(looterName) .. looterName .. "|r") or nil
	-- Only the player's own loot reads Bag Count.
	local countItem, countQuantity
	if not looterName then
		countItem, countQuantity = itemIdentifier, count
	end
	-- A won item is always a row of its own, never folded into another.
	local merge
	if not winningRoll then
		merge = {
			key = (looterName or "") .. "\n" .. itemLink,
			count = count,
			build = function(total)
				return ItemToastText(itemLink, total, looterText, nil)
			end,
		}
	end
	local text = ItemToastText(itemLink, count, looterText, rollText)
	PushToast(ns.GetItemIconByID(itemIdentifier), text, itemLink, countItem, countQuantity, quality, merge)
end

--------------------------------------------------------------------------------
-- Samples
--------------------------------------------------------------------------------

--[[
    ReleaseLootToast takes the frame out of `samples` itself, so drain the tail.
    Its caller, ns.RefreshLootToastSamples, restacks once afterwards.
]]
local function ReleaseSamples()
	while #samples > 0 do
		ns.ReleaseLootToast(samples[#samples], true)
	end
end

-- The cap just changed: trim now, so the setting just picked is the one on screen.
---@return nil
function ns.ApplyLootToastLimit()
	-- ns.RefreshLootToastSamples, below, restacks once for every release here.
	while #active > MaxVisible() do
		ns.ReleaseLootToast(active[1], true)
	end
	ns.RefreshLootToastSamples()
end

---@return nil
function ns.ApplyLootToastTooltips()
	for _, toast in ipairs(active) do
		local takes = TakesPointer(toast)
		if not takes and toast.hovered then
			OnToastLeave(toast.hover)
		end
		toast.hover:SetMouseMotionEnabled(takes)
	end
end

-- Epic, the top of ns.SAMPLE_ITEM_IDS.
local MAX_SAMPLE_QUALITY = 4

local function LowestMineQuality()
	local profile = ns.db.profile
	local lowest
	for _, row in ipairs(ns.LOOT_TOAST_FILTER_ROWS) do
		if row.rarity and profile.lootToastMine[row.key] then
			local quality = profile.lootToastMineQuality[row.key] or 0
			lowest = math.min(lowest or quality, quality)
		end
	end
	return math.min(lowest or 0, MAX_SAMPLE_QUALITY)
end

local SAMPLE_NAMES_TIMER = "lootToastSampleNames"
local awaitingSampleNames = false
local OnSampleItemLoaded

local function IsAwaitingSampleName()
	for _, toast in ipairs(samples) do
		if toast.awaitedItem then
			return true
		end
	end
	return false
end

local function StopAwaitingSampleNames()
	if awaitingSampleNames and not IsAwaitingSampleName() then
		awaitingSampleNames = false
		ns:UnregisterModuleEvent("GET_ITEM_INFO_RECEIVED", OnSampleItemLoaded)
	end
end

local function SetSampleName(toast, quality, name)
	toast.text:SetText(ns.GetQualityColor(quality) .. name .. "|r")
end

--[[
    A name that arrives goes on the sample already standing there, so the stack
    never reshuffles for it. A toast released meanwhile awaits nothing. The
    watcher leaves on a timer, since a handler can't unregister inside its event.
]]
OnSampleItemLoaded = function(itemIdentifier, success)
	local information = success ~= false and ns:SafeGetItemInfo(itemIdentifier) or nil
	local named = false
	for _, toast in ipairs(samples) do
		if toast.awaitedItem == itemIdentifier and (information or success == false) then
			toast.awaitedItem = nil
			if information then
				SetSampleName(toast, toast.sampleQuality, information.name)
				named = true
			end
		end
	end
	if named then
		Restack()
	end
	if not IsAwaitingSampleName() then
		ns:After(SAMPLE_NAMES_TIMER, 0, StopAwaitingSampleNames)
	end
end

local function FillSample(toast, quality)
	local itemIdentifier = ns.SAMPLE_ITEM_IDS[quality]
	local information = ns:SafeGetItemInfo(itemIdentifier)
	toast.isSample = true
	toast.sampleQuality = quality
	toast.icon:SetTexture(ns.GetItemIconByID(itemIdentifier))
	SetToastQuality(toast, quality)
	SetSampleName(toast, quality, information and information.name or L["LOOT_TOASTS_EXAMPLE_ITEM"])
	if information then
		return
	end
	toast.awaitedItem = itemIdentifier
	if not awaitingSampleNames then
		awaitingSampleNames = true
		ns:RegisterModuleEvent("GET_ITEM_INFO_RECEIVED", OnSampleItemLoaded)
	end
	C_Item.RequestLoadItemDataByID(itemIdentifier)
end

--[[
    While the handle is up it stands in one sample per row the cap allows, each
    the real item ns.SAMPLE_ITEM_IDS has for its quality, from the lowest
    quality ticked on a Mine rarity row (Poor when none is) to Epic. The
    preview shows at once where the stack sits, how many rows it holds, what
    the font looks like, and which qualities the Mine rarity rows let through.
    The samples are rebuilt on every appearance change, running through the
    qualities in turn from a random one, so every item shows before any repeats
    and the preview visibly answers each change. Samples never fade; they go
    when the handle does.
]]
---@return nil
function ns.RefreshLootToastSamples()
	ReleaseSamples()
	ns.ApplyLootToastHandleLayout()
	-- Restack still runs while locked, so a change with real toasts on screen re-hangs them too.
	if ns.db and ns.AreLootToastsUnlocked() then
		local rows = MaxVisible()
		if rows == math.huge then
			rows = SAMPLE_COUNT_UNLIMITED
		end
		local lowestQuality = LowestMineQuality()
		local span = MAX_SAMPLE_QUALITY - lowestQuality + 1
		local start = math.random(0, span - 1)
		for row = 1, rows do
			local toast = AcquireToast()
			toast:SetAlpha(1)
			toast:Show()
			active[#active + 1] = toast
			samples[#samples + 1] = toast
			FillSample(toast, lowestQuality + (start + row) % span)
		end
	end
	StopAwaitingSampleNames()
	Restack()
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

--[[
    The player's own loot, and the rest of the group's. The client prints loot
    lines only for the player's own party or raid, so a line naming someone else
    is already a group member's; the Group boxes decide whether it shows.
]]
local function OnChatMessageLoot(message)
	-- A roll line is never a loot line; Loot-Toasts-Winning-Rolls.lua records it on its own handler.
	if not ns.db.profile.lootToasts or ns.ParseRollResultMessage(message) or ns.ParseRollWonMessage(message) then
		return
	end
	local itemLink, quantity = ns.ParseOwnLootMessage(message)
	if itemLink then
		ns.ShowLootToast(itemLink, quantity, nil, ns.ClaimWinningRoll(ns:GetCleanUnitName("player"), itemLink))
		return
	end
	-- A crafted item is the player's own and was never rolled for.
	local createdLink, createdQuantity = ns.ParseCreatedItemMessage(message)
	if createdLink then
		ns.ShowLootToast(createdLink, createdQuantity)
		return
	end
	local looterName, groupItemLink, groupQuantity = ns.ParseGroupLootMessage(message)
	if groupItemLink then
		ns.ShowLootToast(groupItemLink, groupQuantity, looterName, ns.ClaimWinningRoll(looterName, groupItemLink))
	end
end

local function OnBagUpdateDelayed()
	if not ns.db or not ns.db.profile.lootToastBagCount then
		return
	end
	local rewritten = false
	for _, toast in ipairs(active) do
		if toast.countItem then
			WriteToastText(toast)
			rewritten = true
		end
	end
	if rewritten then
		Restack()
	end
end

ns:RegisterModuleEvent("CHAT_MSG_LOOT", OnChatMessageLoot)
ns:RegisterModuleEvent("BAG_UPDATE_DELAYED", OnBagUpdateDelayed)
