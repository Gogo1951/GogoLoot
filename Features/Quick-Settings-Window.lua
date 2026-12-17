--------------------------------------------------------------------------------
-- GogoLoot Quick Settings Window
--------------------------------------------------------------------------------

-- luacheck: read globals OPTIONS

--[[
    A kit menu whose panel stays put: only its flyouts close when the cursor
    leaves. Nothing here is protected, so opening it in combat is safe.
]]
local ADDON_NAME, ns = ...
local L = ns.L
local Kit = ns.MenuKit

local FRAME_NAME = ADDON_NAME .. "QuickSettings"
local FLYOUT_CLOSE_DELAY = 0.4 -- As a menu's own: forgiving for a cursor that slips off the edge

-- Room on the title's line for the close button, so a long title never runs under it.
local CLOSE_ROOM = Kit.CHECK_BLANK .. Kit.CHECK_BLANK

local window

--------------------------------------------------------------------------------
-- Rows
--------------------------------------------------------------------------------

local function IsAutomationOff()
	return not ns.db.profile.autoMasterLoot
end

local function IsNotLeader()
	return not ns:IsGroupLeader()
end

-- A pick in a flyout closes the flyout, never the window it hangs from.
local function CloseFlyouts()
	if window then
		window:CloseFrom(2)
	end
end

local function Choice(label, selected, onPick)
	return {
		kind = "choice",
		left = label,
		selected = selected,
		onClick = function()
			onPick()
			CloseFlyouts()
		end,
	}
end

local function LeaderNote()
	local leaderName = ns:GetGroupLeaderName()
	if not leaderName then
		return L["MASTER_LOOTER_SOLO_NOTE"]
	end
	return L["MASTER_LOOTER_CURRENT_LOOT_CONTROLLED_BY"]:format(leaderName)
end

---@return table
local function AutomationToggle()
	local feature = ns.GetFeature("autoMasterLoot")
	return {
		kind = "toggle",
		left = L["TAB_MASTER_LOOTER"],
		on = ns.db.profile.autoMasterLoot and true or false,
		tooltip = Kit.OptionTooltip(L[feature.caption], ns.FeatureDescription(feature)),
		onClick = function()
			ns.FlipFeature("autoMasterLoot")
		end,
	}
end

---@return table
local function DestinationAnnouncementsToggle()
	local profile = ns.db.profile
	return {
		kind = "toggle",
		left = L["QUICK_SETTINGS_DESTINATION_ANNOUNCEMENTS"],
		on = profile.announceDestinations and true or false,
		tooltip = Kit.OptionTooltip(
			L["MASTER_LOOTER_ANNOUNCE_DESTINATION"],
			L["MASTER_LOOTER_ANNOUNCE_DESTINATION_DESCRIPTION"]
		),
		onClick = function()
			profile.announceDestinations = not profile.announceDestinations
		end,
	}
end

-- Gray while automation is off or the group isn't on Master Looter: nothing would be handed out.
---@return table
local function SendAllRow()
	local names = ns:GetGroupMemberNames()
	local choice = ns:GetSharedDestinationChoice()
	return {
		kind = "value",
		left = L["MASTER_LOOTER_SEND_ALL"],
		right = choice and names[choice] or nil,
		submenu = "sendAll",
		disabled = IsAutomationOff() or ns:SafeGetLootMethod() ~= "master",
		tooltip = Kit.OptionTooltip(L["MASTER_LOOTER_SEND_ALL"], L["QUICK_SETTINGS_SEND_ALL_DESCRIPTION"]),
	}
end

-- Loot Window, Self, then the group A to Z, as the panel's dropdown lists them.
local function SendAllFlyout()
	local names = ns:GetGroupMemberNames()
	local current = ns:GetSharedDestinationChoice()
	local entries = {}
	for _, key in ipairs(ns:GetGroupMemberSorting()) do
		entries[#entries + 1] = Choice(names[key], key == current, function()
			ns:SetAllDestinations(key)
		end)
	end
	return entries
end

-- The order the game's own loot menu lists them in; Personal Loot only where the client has it.
local LOOT_METHOD_ORDER = { "freeforall", "roundrobin", "master", "group", "needbeforegreed", "personal" }

local function LootMethodFlyout()
	local values = ns.LootMethodValues()
	local current = ns:SafeGetLootMethod()
	local entries = {}
	for _, method in ipairs(LOOT_METHOD_ORDER) do
		if values[method] then
			entries[#entries + 1] = Choice(values[method], method == current, function()
				ns:SafeSetLootMethod(method)
			end)
		end
	end
	return entries
end

local function LootThresholdFlyout()
	local values = ns.LootThresholdValues()
	local current = ns:SafeGetLootThreshold()
	local entries = {}
	for quality = 0, 4 do
		if values[quality] then
			entries[#entries + 1] = Choice(values[quality], quality == current, function()
				ns:SafeSetLootThreshold(quality)
			end)
		end
	end
	return entries
end

local function OptionsFlyout()
	local profile = ns.db.profile
	return {
		{
			kind = "toggle",
			left = L["QUICK_SETTINGS_POPUP"],
			on = profile.masterLooterPopup and true or false,
			tooltip = Kit.OptionTooltip(
				L["MASTER_LOOTER_POPUP_ENABLE"],
				L["MASTER_LOOTER_POPUP_TOOLTIP"]:format(MASTER_LOOTER)
			),
			onClick = function()
				profile.masterLooterPopup = not profile.masterLooterPopup
			end,
		},
		Kit.Spacer(),
		Kit.Separator(),
		{
			kind = "action",
			left = L["MENU_OPTIONS"],
			onClick = function()
				CloseFlyouts()
				if ns.OpenOptionsPanel then
					ns:OpenOptionsPanel()
				end
			end,
		},
	}
end

local FLYOUTS = {
	sendAll = SendAllFlyout,
	lootMethod = LootMethodFlyout,
	lootThreshold = LootThresholdFlyout,
	options = OptionsFlyout,
}

---@return table[]
function ns.BuildQuickSettingsEntries()
	local entries = {
		{ kind = "header", left = Kit.WindowTitle(L["QUICK_SETTINGS_TITLE"]), right = CLOSE_ROOM },
		Kit.Section(L["QUICK_SETTINGS_MASTER_LOOTING"]),
		AutomationToggle(),
	}
	if ns.db.profile.lootNotifications then
		entries[#entries + 1] = DestinationAnnouncementsToggle()
	end
	entries[#entries + 1] = SendAllRow()

	entries[#entries + 1] = Kit.Section(L["QUICK_SETTINGS_GROUP_LOOT"])
	entries[#entries + 1] = { kind = "note", left = LeaderNote() }
	local notLeader = IsNotLeader()
	local methods = ns.LootMethodValues()
	entries[#entries + 1] = {
		kind = "value",
		left = LOOT_METHOD,
		right = methods[ns:SafeGetLootMethod()],
		submenu = "lootMethod",
		disabled = notLeader,
		tooltip = Kit.OptionTooltip(LOOT_METHOD, L["MASTER_LOOTER_LOOT_METHOD_DESCRIPTION"]),
	}
	-- Free for all, round robin and personal loot never consult quality.
	if not ns.IsLootThresholdIrrelevant() then
		entries[#entries + 1] = {
			kind = "value",
			left = LOOT_THRESHOLD,
			right = ns.LootThresholdValues()[ns:SafeGetLootThreshold()],
			submenu = "lootThreshold",
			disabled = notLeader,
			tooltip = Kit.OptionTooltip(LOOT_THRESHOLD, L["MASTER_LOOTER_LOOT_THRESHOLD_DESCRIPTION"]),
		}
	end

	entries[#entries + 1] = { kind = "action", left = OPTIONS, submenu = "options" }
	return entries
end

---@param key string
---@return table[]|nil
function ns.BuildQuickSettingsFlyout(key)
	local flyout = FLYOUTS[key]
	return flyout and flyout() or nil
end

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------

-- The maintainer's choice: a drag lasts until the window closes; it never saves.
local function PlaceWindow(frame)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
end

-- Flyouts open toward the side of the screen with more room, as a menu's do.
local function FaceOpenSide(menu)
	local x = menu.frame:GetCenter()
	menu.state.openLeft = (x or 0) > UIParent:GetWidth() / 2
	menu.frame.tooltipAnchor = menu.state.openLeft and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
end

local function CreateWindow()
	local menu = Kit.CreateMenu({
		name = FRAME_NAME,
		publish = false,
		build = ns.BuildQuickSettingsEntries,
		flyouts = FLYOUTS,
		afterChange = function()
			ns.RefreshSettings()
		end,
	})
	local frame = menu.frame
	frame:SetFrameStrata("HIGH")
	frame:SetMovable(true)

	-- A window stays open; only its flyouts close once the cursor has left them.
	local idle = 0
	frame:SetScript("OnUpdate", function(_, elapsed)
		menu:SettleRow()
		if menu:IsCursorOver() then
			idle = 0
			return
		end
		idle = idle + elapsed
		if idle >= FLYOUT_CLOSE_DELAY then
			idle = 0
			menu:CloseFrom(2)
		end
	end)

	-- The title's line is the handle.
	local handle = CreateFrame("Frame", nil, frame)
	handle:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	handle:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	handle:SetHeight(Kit.WINDOW_BODY_TOP)
	handle:SetFrameLevel(frame:GetFrameLevel() + 10)
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", function()
		menu:CloseFrom(2)
		frame:StartMoving()
	end)
	handle:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		FaceOpenSide(menu)
	end)

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetSize(Kit.WINDOW_HEADER_HEIGHT, Kit.WINDOW_HEADER_HEIGHT)
	-- EDGE in from the right, centered on the title's row, as Kit.AddWindowHeader places its own.
	close:SetPoint(
		"RIGHT",
		frame,
		"TOPRIGHT",
		-Kit.WINDOW_EDGE,
		-(Kit.WINDOW_EDGE - Kit.WINDOW_ROW_INSET + Kit.ROW_HEIGHT / 2)
	)
	close:SetFrameLevel(handle:GetFrameLevel() + 1)
	close:SetScript("OnClick", function()
		menu:Hide()
	end)

	return menu
end

---@return boolean
function ns.IsMasterLooterPopupShown()
	return window ~= nil and window:IsShown()
end

---@return nil
function ns:ShowMasterLooterPopup()
	window = window or CreateWindow()
	window:Show(nil, "cursor")
	PlaceWindow(window.frame)
	FaceOpenSide(window)
	window:Render()
end
