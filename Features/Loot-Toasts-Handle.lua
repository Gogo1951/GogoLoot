--------------------------------------------------------------------------------
-- GogoLoot Loot Toasts: Handle
--------------------------------------------------------------------------------

local _, ns = ...
local L = ns.L
local GetColor = ns.GetColor

local TOAST_HANDLE_WIDTH = 400 -- The drag handle only; rows size themselves

--[[
    THE SIZE IS FIXED, never font-derived: the handle marks where rows start,
    so a size that drifted with the font would walk the whole stack. Caption
    and buttons keep to the end the rows don't hang from, so the newest row
    never runs under a button.
]]
local TOAST_HANDLE_HEIGHT = 128
local TOAST_HANDLE_LABEL_WIDTH = 256
local TOAST_HANDLE_BUTTON_GAP = 8
local TOAST_HANDLE_BUTTON_WIDTH = 128
local TOAST_HANDLE_BUTTON_HEIGHT = 32
local TOAST_HANDLE_PADDING = 16 -- From the handle's edge to its text and buttons, as a window's (Style Guide → WINDOWS)
local TOAST_HANDLE_LINE_GAP = 8 -- Between the title and the lines under it

local anchor
local unlocked = false

--------------------------------------------------------------------------------
-- Anchor
--------------------------------------------------------------------------------

local function GetAnchor()
	if anchor then
		return anchor
	end
	anchor = CreateFrame("Button", "GogoLootLootToastAnchor", UIParent)
	anchor:SetSize(TOAST_HANDLE_WIDTH, TOAST_HANDLE_HEIGHT)
	anchor:SetMovable(true)
	anchor:SetClampedToScreen(true)
	anchor:Hide()

	anchor.background = anchor:CreateTexture(nil, "BACKGROUND")
	anchor.background:SetAllPoints()
	anchor.background:SetColorTexture(0, 0, 0, 0.5)

	-- Widths of their own, so long translated lines wrap inside the handle.
	anchor.title = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	anchor.title:SetWidth(TOAST_HANDLE_LABEL_WIDTH)
	anchor.title:SetJustifyV("TOP")
	anchor.label = anchor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	anchor.label:SetWidth(TOAST_HANDLE_LABEL_WIDTH)
	anchor.label:SetJustifyV("TOP")

	--[[
        The way out, offered where the feature is: a player meeting toasts for
        the first time shouldn't have to find an options panel to decline them.
    ]]
	anchor.disable = CreateFrame("Button", nil, anchor, "UIPanelButtonTemplate")
	anchor.disable:SetSize(TOAST_HANDLE_BUTTON_WIDTH, TOAST_HANDLE_BUTTON_HEIGHT)
	anchor.disable:SetText(L["LOOT_TOASTS_DISABLE_BUTTON"])
	anchor.disable:SetScript("OnClick", function()
		ns.DismissLootToastIntro()
		ns.SetLootToastsEnabled(false)
		ns.RefreshSettings()
	end)

	-- Does what right-click does, as a button anyone can find, so finishing a drag never means switching toasts off.
	anchor.lock = CreateFrame("Button", nil, anchor, "UIPanelButtonTemplate")
	anchor.lock:SetSize(TOAST_HANDLE_BUTTON_WIDTH, TOAST_HANDLE_BUTTON_HEIGHT)
	anchor.lock:SetText(L["LOOT_TOASTS_LOCK"])
	anchor.lock:SetScript("OnClick", function()
		ns.DismissLootToastIntro()
		ns.SetLootToastsUnlocked(false)
	end)

	anchor:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	anchor:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		ns.SaveLootToastPosition()
	end)

	anchor:RegisterForClicks("RightButtonUp")
	anchor:SetScript("OnClick", function()
		ns.DismissLootToastIntro()
		ns.SetLootToastsUnlocked(false)
	end)
	-- Named in UISpecialFrames, so Escape hides it; hidden while unlocked, it locks as a right-click would.
	table.insert(UISpecialFrames, anchor:GetName())
	anchor:SetScript("OnHide", function()
		if unlocked then
			ns.DismissLootToastIntro()
			ns.SetLootToastsUnlocked(false)
		end
	end)
	return anchor
end

ns.GetLootToastAnchor = GetAnchor

-- For Diagnostics, which must not create the frame.
---@return table|nil
function ns.GetLootToastAnchorFrame()
	return anchor
end

-- Re-run on every appearance change: the alignment setting can flip which end the rows use.
local function ApplyHandleLayout()
	local frame = GetAnchor()
	frame.title:ClearAllPoints()
	frame.label:ClearAllPoints()
	frame.disable:ClearAllPoints()
	frame.lock:ClearAllPoints()
	if ns.LootToastsAlignRight() then
		frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", TOAST_HANDLE_PADDING, -TOAST_HANDLE_PADDING)
		frame.title:SetJustifyH("LEFT")
		frame.label:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -TOAST_HANDLE_LINE_GAP)
		frame.label:SetJustifyH("LEFT")
		frame.disable:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", TOAST_HANDLE_PADDING, TOAST_HANDLE_PADDING)
		frame.lock:SetPoint("LEFT", frame.disable, "RIGHT", TOAST_HANDLE_BUTTON_GAP, 0)
	else
		frame.title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -TOAST_HANDLE_PADDING, -TOAST_HANDLE_PADDING)
		frame.title:SetJustifyH("RIGHT")
		frame.label:SetPoint("TOPRIGHT", frame.title, "BOTTOMRIGHT", 0, -TOAST_HANDLE_LINE_GAP)
		frame.label:SetJustifyH("RIGHT")
		frame.disable:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -TOAST_HANDLE_PADDING, TOAST_HANDLE_PADDING)
		frame.lock:SetPoint("RIGHT", frame.disable, "LEFT", -TOAST_HANDLE_BUTTON_GAP, 0)
	end
end

ns.ApplyLootToastHandleLayout = ApplyHandleLayout

---@return nil
function ns.ApplyLootToastPosition()
	local frame = GetAnchor()
	local saved = ns.db and ns.db.global.lootToastPosition
	frame:ClearAllPoints()
	if saved and saved.point then
		frame:SetPoint(saved.point, UIParent, saved.relativePoint, saved.x, saved.y)
	else
		-- Default: above center, clear of the action bars and the chat frame.
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 192)
	end
end

---@return nil
function ns.SaveLootToastPosition()
	local point, _, relativePoint, x, y = GetAnchor():GetPoint()
	ns.db.global.lootToastPosition = { point = point, relativePoint = relativePoint, x = x, y = y }
end

---@return nil
function ns.ResetLootToastPosition()
	ns.db.global.lootToastPosition = {}
	ns.ApplyLootToastPosition()
end

--[[
    The window's title, "Loot Toasts // GogoLoot", then the lines in body white
    rather than helper silver: they ARE the point, read over open world.
    unlocked is set before the handle hides, so its OnHide (Escape) doesn't lock it twice.
]]
---@param isUnlocked boolean
---@return nil
local function ApplyUnlocked(isUnlocked)
	local frame = GetAnchor()
	unlocked = isUnlocked and true or false
	if isUnlocked then
		frame.title:SetText(ns.MenuKit.WindowTitle(L["LOOT_TOASTS_HANDLE_TITLE"]))
		frame.label:SetText(
			GetColor("BODY") .. L["LOOT_TOASTS_CLICK_DRAG"] .. "\n" .. L["LOOT_TOASTS_RIGHT_CLICK_LOCK"] .. "|r"
		)
		frame:RegisterForDrag("LeftButton")
		frame:EnableMouse(true)
		frame:Show()
	else
		frame:RegisterForDrag()
		frame:EnableMouse(false)
		frame:Hide()
	end
	ns.RefreshLootToastSamples()
end

---@param isUnlocked boolean
---@return nil
function ns.SetLootToastsUnlocked(isUnlocked)
	ApplyUnlocked(isUnlocked)
	ns.RefreshSettings()
end

---@return boolean
function ns.AreLootToastsUnlocked()
	return unlocked
end

--------------------------------------------------------------------------------
-- The Introduction
--------------------------------------------------------------------------------

-- Per profile, so a new or reset profile shows it again. Every way out of the handle calls this.
---@return nil
function ns.DismissLootToastIntro()
	if ns.db then
		ns.db.profile.lootToastsIntroSeen = true
	end
end

--[[
    A profile with the toasts on that has never put the handle away gets it
    raised at login, so the first a player knows of them isn't loot drawn
    somewhere they didn't choose: it says what the feature is, where it will
    draw, how to move it and put it away, and offers a button to decline.
]]
---@return nil
function ns.ShowLootToastIntro()
	if not ns.db or ns.db.profile.lootToastsIntroSeen or not ns.db.profile.lootToasts then
		return
	end
	ApplyUnlocked(true)
end

--[[
    Re-applies the active profile's toast settings on a profile switch, reset or
    copy. The handle settles to locked first either way: unlocking is a runtime
    choice the profile doesn't carry, and the samples refresh it runs re-measures
    every row on screen, so the new profile's look reaches toasts already drawn.
    Then the incoming profile gets its own introduction, if it is owed one.
]]
---@return nil
function ns.ApplyLootToastSettings()
	ApplyUnlocked(false)
	ns.ShowLootToastIntro()
end

-- Switching on raises the handle: the player has no other way to see where or how big. The caller refreshes.
---@param enabled boolean
---@return nil
function ns.SetLootToastsEnabled(enabled)
	ns.db.profile.lootToasts = enabled and true or false
	ApplyUnlocked(ns.db.profile.lootToasts)
	ns.SyncStandardLootMessages()
	ns.SyncBlizzardRollWonWindow()
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local function OnPlayerLogin()
	ns.ApplyLootToastPosition()
	ns.ShowLootToastIntro()
end

ns:RegisterModuleEvent("PLAYER_LOGIN", OnPlayerLogin)
