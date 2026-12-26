--------------------------------------------------------------------------------
-- GogoLoot Speedy Loot Module
--------------------------------------------------------------------------------

-- "The window" is whichever loot window is in use: the game's, or ElvUI's or Tukui's (ns.GetLootWindow).
local _, ns = ...

local LOOT_THROTTLE_SECONDS = 0.3
local lastLootAttemptTime = nil

--[[
    True when the last pass left nothing behind but locked slots, which are
    still being rolled for, with bag space to spare, and after any opened bag
    item's pass with no bind left to settle, whatever stayed in the container
    and however full the bags are. A Hide() on LOOT_READY is a no-op (the frame
    isn't shown yet), so the show hook below re-hides it, after whatever showed
    it. Cleared on LOOT_CLOSED, so one loot's verdict never carries to the next.
]]
local suppressLootWindow = false

--[[
    True once a pass has run in this loot session, so the show hooks can still
    hide an opened bag item's window when its source GUID arrives after the
    pass. Cleared on LOOT_CLOSED with suppressLootWindow.
]]
local passRanThisSession = false

--[[
    True when the player still has a bind to settle, which keeps the window up:
    the pass left a corpse's Bind on Pickup item for them to take by hand
    (maintainer, 2026-12-19), or the game asked its bind question about an item
    (LOOT_BIND_CONFIRM), which hiding the window would cancel. A container's
    Bind on Pickup item, or one not yet loaded, never sets it by itself, so a
    container's window stays hidden (maintainer, 2026-12-21 and 2026-12-25).
    Cleared on LOOT_CLOSED.
]]
local holdForBind = false

-- For Diagnostics: whether a pass has run on the loot now open, whether a bind holds its window up, and whether that window is to stay hidden.
---@return boolean passRan
---@return boolean heldForBind
---@return boolean suppressed
function ns.GetSpeedyLootState()
	return passRanThisSession, holdForBind, suppressLootWindow
end

--------------------------------------------------------------------------------
-- Loot Slot Type
--------------------------------------------------------------------------------

local function IsItemLootSlot(slotIndex)
	return GetLootSlotType(slotIndex) == ns.LOOT_SLOT_TYPE_ITEM
end

--------------------------------------------------------------------------------
-- Bag Space
--------------------------------------------------------------------------------

local KEY_FAMILY = 256

local GetItemFamily = ns.GetItemFamily

-- `incoming` counts what this pass already sent, so two stacks of one cloth are measured against each other.
local function ReadBagSpace()
	local space = { general = 0, specialty = {}, incoming = {} }
	for bagIndex = 0, NUM_BAG_SLOTS do
		local free, family = C_Container.GetContainerNumFreeSlots(bagIndex)
		if free and free > 0 then
			if family == 0 or family == nil then
				space.general = space.general + free
			else
				space.specialty[#space.specialty + 1] = { free = free, family = family }
			end
		end
	end
	-- The keyring takes keys alone, whatever family it reports for itself.
	if ns.HasKeyring() then
		local free = C_Container.GetContainerNumFreeSlots(KEYRING_CONTAINER)
		if free and free > 0 then
			space.specialty[#space.specialty + 1] = { free = free, family = KEY_FAMILY }
		end
	end
	return space
end

--[[
    Whether an item has somewhere to go, spending the space it takes. Cheapest
    first, the same order the client fills bags in:

    1. ONTO A STACK ALREADY CARRIED. The room left on the carried stacks is
       counted as if every stack but the last were full, which is the least
       room they can have, so this never promises space that isn't there.
    2. A SPECIALTY BAG whose family the item shares (arrows in a quiver, herbs
       in a herb bag). A bag or quiver as loot is never one of these: its own
       family names what it HOLDS, not where it may go.
    3. A GENERAL-PURPOSE SLOT.

    An item the client hasn't loaded reads no stack size and no family, and a
    slot with no link reads nothing at all, so either falls through to a
    general slot, the conservative choice.
]]
local function TakeSpaceFor(space, itemLink, itemIdentifier, quantity)
	local stackSize = itemLink and select(8, C_Item.GetItemInfo(itemLink))
	if itemIdentifier and stackSize and stackSize > 1 then
		local carried = (C_Item.GetItemCount(itemIdentifier) or 0) + (space.incoming[itemIdentifier] or 0)
		local room = (stackSize - carried % stackSize) % stackSize
		if carried > 0 and room >= quantity then
			space.incoming[itemIdentifier] = (space.incoming[itemIdentifier] or 0) + quantity
			return true
		end
	end
	local classIdentifier = itemLink and select(6, C_Item.GetItemInfoInstant(itemLink))
	local isBag = classIdentifier == ns.ITEM_CLASS_BAG or classIdentifier == ns.ITEM_CLASS_QUIVER
	local itemFamily = itemLink and not isBag and GetItemFamily and GetItemFamily(itemLink) or 0
	local taken = false
	if itemFamily ~= 0 then
		for _, bag in ipairs(space.specialty) do
			if bag.free > 0 and bit.band(itemFamily, bag.family) ~= 0 then
				bag.free = bag.free - 1
				taken = true
				break
			end
		end
	end
	if not taken and space.general > 0 then
		space.general = space.general - 1
		taken = true
	end
	if taken and itemIdentifier then
		-- A fresh stack: what it holds is carried room for the next copy in this corpse.
		space.incoming[itemIdentifier] = (space.incoming[itemIdentifier] or 0) + quantity
	end
	return taken
end

--------------------------------------------------------------------------------
-- Speedy Loot
--------------------------------------------------------------------------------

--[[
    When a pass that took everything closed the loot, for OnUiErrorMessage. nil
    while the window stayed up, where a refused item is still in front of the
    player, and nil after a bag item's window was hidden with loot left in the
    container, or with the bags tight.
]]
local closedPassAt = nil

local function RunSpeedyLoot()
	if not ns.db or not ns.db.global.speedyLoot then
		return
	end

	--[[
        Stand down for the whole loot session whenever we are the master looter,
        not only when GogoLoot will auto-distribute. Master loot is a managed
        flow: at-or-above-threshold items are assigned through the master looter
        window (automatically by Master-Looter.lua, or by hand) and sub-threshold
        items are handed out by the group method. LootSlot here would vacuum that
        loot into the master looter's own bags before it can be assigned, and
        LootSlot on a threshold item pops MasterLooterFrame_Show, which errors on
        some clients (the nil colorInfo loot-frame crash). AreWeMasterLooter() is
        the superset of WillAutoMasterLoot(), so this also covers loot outside
        instances, where auto-distribution is off by default.
    ]]
	if ns:AreWeMasterLooter() then
		return
	end

	--[[
        Respect the user's Auto Loot setting plus the modifier-key inversion, so
        holding the auto-loot modifier still flips behavior as expected.
    ]]
	local autoLootEnabled = ns:IsAutoLootCVarEnabled()
	local modifierKeyHeld = IsModifiedClick("AUTOLOOTTOGGLE")
	if autoLootEnabled == modifierKeyHeld then
		return
	end

	-- Only for repeat LOOT_READY events within one loot session: containers open closer together than this, so LOOT_CLOSED resets it.
	local currentTime = GetTime()
	if lastLootAttemptTime and (currentTime - lastLootAttemptTime) < LOOT_THROTTLE_SECONDS then
		return
	end

	local lootSlotCount = GetNumLootItems()
	if lootSlotCount < 1 then
		return
	end

	passRanThisSession = true

	--[[
        Loot from a container opened in the bags is all taken, Bind on Pickup
        included, and keeps the window up only while the game asks a bind
        question (maintainer, 2026-12-25): the loot toasts show what came out,
        and anything not taken stays in the container, which can be opened
        again. Read before the loop, while every slot still names its source.
    ]]
	local fromBagItem = ns.CurrentLootSource() == "item"
	holdForBind = false

	local space = ReadBagSpace()

	--[[
        Set whenever a corpse's window has to stay up: an item with nowhere to
        go, a Bind on Pickup item left for the player, or an item not yet
        loaded, which may ask a bind question the client only asks while the
        loot session is open. A bag item's window stays up only for a bind
        question. It drives both re-showing the window and the suppression
        flag below: the window is only suppressed when this pass took
        everything, or the loot came out of a bag item with nothing held for a
        bind.
    ]]
	local leftBehind = false
	local tookItem = false

	--[[
        From the bottom of the list upward, mirroring the game's own auto loot
        and avoiding index shifts as slots empty. A corpse's Bind on Pickup item
        is never taken: it stays in the window for the player to take by hand
        (maintainer, 2026-12-19). Every other item is measured against the
        space read above and spends what it takes (TakeSpaceFor); one with
        nowhere to go stays in the window, and everything that fits, coin
        included, is still taken.
    ]]
	for slotIndex = lootSlotCount, 1, -1 do
		-- A locked slot is still being rolled for, or isn't the player's to take yet; its roll window handles it.
		local _, _, quantity, _, _, locked = GetLootSlotInfo(slotIndex)
		if not locked then
			if not IsItemLootSlot(slotIndex) then
				LootSlot(slotIndex)
			else
				local itemLink = GetLootSlotLink(slotIndex)
				local itemIdentifier = itemLink and tonumber(string.match(itemLink, "item:(%d+)"))
				--[[
                    Ignore on the Openables List only keeps a container sealed
                    in the bags; it is looted like anything else. Leaving it in
                    the window would lose it for good on loot that can't be
                    reopened, such as a fishing catch (maintainer, 2026-11-07).
                ]]
				local bindType = itemLink and select(14, C_Item.GetItemInfo(itemLink))
				if bindType == ns.BIND_ON_PICKUP and not fromBagItem then
					leftBehind = true
					holdForBind = true
				elseif TakeSpaceFor(space, itemLink, itemIdentifier, quantity or 1) then
					LootSlot(slotIndex)
					tookItem = true
					--[[
                        A nil bind type is an uncached item, which may be Bind
                        on Pickup and ask its bind question, so a corpse's
                        window stays up for it. A bag item's stays hidden:
                        anything not taken stays in the container.
                    ]]
					if itemLink and bindType == nil then
						leftBehind = true
					end
				else
					leftBehind = true
				end
			end
		end
	end
	-- A LootSlot above can raise the bind question before it returns (OnLootBindConfirm).
	leftBehind = leftBehind or holdForBind

	--[[
        Hiding the window closes the loot (the default UI calls CloseLoot from
        its OnHide), and the hide lands before the server has answered a single
        LootSlot. The free-slot count is only a guess until then: items from the
        previous corpse can still be arriving. So once this pass leaves fewer
        than ns.MinFreeSlots() general slots free, the line Automated Opening
        pauses at, the window stays up. It closes itself when the last item is
        taken, and a pickup that bounces off full bags stays in it instead of on
        a corpse the player can no longer see.
    ]]
	local bagsTight = tookItem and space.general < ns.MinFreeSlots()

	local tookEverything = not leftBehind and not bagsTight
	suppressLootWindow = tookEverything or (fromBagItem and not holdForBind)
	closedPassAt = (tookEverything and tookItem) and currentTime or nil

	-- Belt and braces with the loot window's own show: stranded corpse loot and Bind on Pickup loot must be seen.
	local lootWindow = ns.GetLootWindow()
	if leftBehind and (not fromBagItem or holdForBind) and lootWindow then
		lootWindow:Show()
	end

	lastLootAttemptTime = currentTime
end

--[[
    A pickup the server refused after the pass had already closed the loot:
    full bags (anything still arriving from the last corpse can fill them), or
    a unique item already carried. The item is still on the corpse or in the
    container, but the window that would have shown it is gone, and reopening
    the loot would mean holding every session open until the server answers. So
    the player is told instead, once per ns.BAG_FULL_COOLDOWN (shared with
    Automated Opening's warning), with the client's own reason, and for full
    bags hears their character's inventory-full line (never for a unique item,
    where "my bags are full" would be wrong). Only within ns.LOOT_BOUNCE_WINDOW
    of such a pass: any other refusal is the game's to report.
]]
local function OnUiErrorMessage(errorIdentifier, message)
	if not closedPassAt or (GetTime() - closedPassAt) > ns.LOOT_BOUNCE_WINDOW then
		return
	end
	if not ns.IsLootBounceErrorID(errorIdentifier) then
		return
	end
	closedPassAt = nil
	if ns.ClaimBagFullWarning() then
		local reason = type(message) == "string" and message or ERR_INV_FULL
		ns:StatusPrint(ns.L["MESSAGE_LOOT_LEFT_ON_CORPSE"]:format(reason))
		if ns.IsBagFullErrorID(errorIdentifier) then
			ns.PlayBagFullSound()
		end
	end
end

--------------------------------------------------------------------------------
-- Loot Window Hooks
--------------------------------------------------------------------------------

--[[
    Re-hide the loot window the instant it shows, but only when the last pass
    took everything, or the loot came out of a bag item with nothing held for
    a bind. This is what actually
    kills the flash; see suppressLootWindow above.

    THREE KINDS OF LOOT WINDOW.

    The game's old one (LootFrame_Show, a plain UIPanel) on Era, Anniversary and
    MoP Classic, and ElvUI's and Tukui's replacements (ElvLootFrame,
    TukuiLootFrame) on any client: each is shown by one Show() on LOOT_OPENED
    and closes the loot from its own OnHide, so hiding it from its own OnShow
    is clean.

    WoW Forever's own window is Retail's (LootFrameMixin), whose Open() shows
    the frame and THEN keeps going: it sets isOpen and plays its open
    animation. Hiding from OnShow there lands mid-Open, so Open finishes on a
    hidden frame that now believes it is open, with its item list already
    emptied by OnHide. The next time Blizzard re-applies the frame's shown
    state (SetShown(isOpen)) an empty "Items" window comes back and nothing
    closes it. So on that frame the hide waits until Open has returned, and
    goes through the frame's own Close and HideUIPanel, leaving isOpen, the
    animations and the UI panel slot the way Blizzard's own close leaves them.
    Open is a mixin method copied onto the frame table itself, so rawget finds
    it on Forever and nothing on the old frame, whose methods are all widget
    methods behind the metatable.
]]
local function ShouldHideLootWindow()
	return suppressLootWindow or (passRanThisSession and not holdForBind and ns.CurrentLootSource() == "item")
end

local function HideFromOnShow(frame)
	if ShouldHideLootWindow() then
		frame:Hide()
	end
end

local function IsForeverLootFrame(frame)
	return frame == LootFrame and type(rawget(LootFrame, "Open")) == "function"
end

local function CloseForeverLootFrame(frame)
	frame:Close()
	frame:StopAllAnimations()
	HideUIPanel(frame)
end

if LootFrame then
	if IsForeverLootFrame(LootFrame) then
		hooksecurefunc(LootFrame, "Open", function(self)
			if ShouldHideLootWindow() then
				CloseForeverLootFrame(self)
			end
		end)
	else
		LootFrame:HookScript("OnShow", HideFromOnShow)
	end
end

-- ElvUI and Tukui build their windows at login, after GogoLoot loads. Once per frame: a HookScript stacks.
local hookedReplacements = {}

local function HookReplacementLootWindows()
	for _, frameName in ipairs(ns.LOOT_WINDOW_REPLACEMENTS) do
		local frame = _G[frameName]
		if frame and not hookedReplacements[frameName] then
			hookedReplacements[frameName] = true
			frame:HookScript("OnShow", HideFromOnShow)
		end
	end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

--[[
    The LOOT_READY handler that empties the loot slots, and its order is
    load-bearing. The world-loot stamp and the Pick Pocket sound
    (Features/Loot-Sounds.lua) read the slots, so both run here, first.
    Anything else that reads the slots on LOOT_READY belongs here too, before
    RunSpeedyLoot: this file loads first, so another module's LOOT_READY
    handler runs after the pass and finds the slots empty. Other modules may
    listen to LOOT_READY only for the fact that it fired, as Automated Opening
    does to confirm its open.
]]
local function OnLootReady()
	HookReplacementLootWindows()
	ns.StampWorldLoot()
	ns.PlayPickPocketSound()
	RunSpeedyLoot()
end

--[[
    A bag item's source GUID can arrive after the pass, which then took the
    loot for a corpse's and showed the window for what it left. A later Show()
    on a frame already shown fires no OnShow, so the hooks above never see it:
    the window is checked again here, once the GUIDs have had time to land.
]]
local function OnLootOpened()
	local lootWindow = ns.GetLootWindow()
	if not lootWindow or not lootWindow:IsShown() or not ShouldHideLootWindow() then
		return
	end
	if IsForeverLootFrame(lootWindow) then
		CloseForeverLootFrame(lootWindow)
	else
		lootWindow:Hide()
	end
end

-- The question only works while the loot is open, and hiding the window closes it, so the window stays up for the answer.
local function OnLootBindConfirm()
	if passRanThisSession then
		holdForBind = true
		suppressLootWindow = false
	end
end

local function OnLootClosed()
	suppressLootWindow = false
	passRanThisSession = false
	holdForBind = false
	lastLootAttemptTime = nil
end

ns:RegisterModuleEvent("LOOT_READY", OnLootReady)
ns:RegisterModuleEvent("LOOT_OPENED", OnLootOpened)
ns:RegisterModuleEvent("LOOT_BIND_CONFIRM", OnLootBindConfirm)
ns:RegisterModuleEvent("LOOT_CLOSED", OnLootClosed)
ns:RegisterModuleEvent("UI_ERROR_MESSAGE", OnUiErrorMessage)
