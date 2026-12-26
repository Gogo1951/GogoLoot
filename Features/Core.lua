--------------------------------------------------------------------------------
-- GogoLoot Core
--------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

--------------------------------------------------------------------------------
-- Version
--------------------------------------------------------------------------------

local function GetVersion()
	local version = C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")
	if not version or version:find("@") then
		return "Dev"
	end
	return version
end

ns.Version = GetVersion()

--------------------------------------------------------------------------------
-- Default Ignore List Builders
--------------------------------------------------------------------------------

-- A row whose item this client doesn't have is skipped: saved, it could never load.
---@param rows table[] # { itemId, value? } rows from a flavor folder
---@param valueFor function # (row) -> the value to store for that item
---@return table
local function BuildListFromRows(rows, valueFor)
	local list = {}
	for _, row in ipairs(rows) do
		if C_Item.DoesItemExistByID(row[1]) then
			list[row[1]] = valueFor(row)
		end
	end
	return list
end

---@return table
function ns:BuildDefaultIgnoreListSolo()
	return BuildListFromRows(ns.DEFAULT_IGNORE_LIST_SOLO, function(row)
		return row[2]
	end)
end

---@return table
function ns:BuildDefaultIgnoreListMaster()
	return BuildListFromRows(ns.DEFAULT_IGNORE_LIST_MASTER, function()
		return true
	end)
end

--------------------------------------------------------------------------------
-- Saved Variables (AceDB-3.0)
--------------------------------------------------------------------------------

--[[
    GogoLootDB is an AceDB-3.0 database: every profile is stored account-wide in
    GogoLootDB.profiles, each character's active profile choice in
    GogoLootDB.profileKeys. Loot policy, the mini-map button and the loot
    toasts' look live inside the active profile (ns.db.profile). The
    account-wide records (the global table in Data/Default-Settings.lua: the
    notices, Speedy Loot, the Roll Macro, the Openables List changes and where
    the toasts and loot windows sit) live in ns.db.global instead, so
    switching, resetting, or deleting a profile never touches them: they are
    decisions about the client, the items and the screen rather than about a
    loot setup. What belongs to one character lives in ns.db.char.

    Defaults come from ns.DATABASE_DEFAULTS in Data/Default-Settings.lua. There
    is no manual defaults merge anywhere in the add-on.
]]

-- Deliberate: an empty item list means "never configured" and is re-seeded.
local function RebuildEmptyItemLists()
	local profile = ns.db.profile
	if next(profile.ignoredItemsMaster) == nil then
		profile.ignoredItemsMaster = ns:BuildDefaultIgnoreListMaster()
	end
	if next(profile.ignoredItemsSolo) == nil then
		profile.ignoredItemsSolo = ns:BuildDefaultIgnoreListSolo()
	end
end

--[[
    The new profile's tables replace the old ones wholesale, so everything that
    caches or shows profile state repaints here. Each hook is nil-guarded: a
    file a flavor's TOC leaves out drops its repaint.
]]
---@return nil
function ns:ApplyProfile()
	RebuildEmptyItemLists()
	if ns.IsAutoLootNeeded and ns:IsAutoLootNeeded() then
		ns.EnsureAutoLoot()
	end
	if ns.ScheduleOpeningScan then
		ns.ScheduleOpeningScan(true)
	end
	if ns.ApplyLootToastSettings then
		ns.ApplyLootToastSettings()
	end
	if ns.ApplyMinimapButton then
		ns:ApplyMinimapButton()
	end
	if ns.SyncStandardLootMessages then
		ns.SyncStandardLootMessages()
	end
	if ns.SyncBlizzardRollWonWindow then
		ns.SyncBlizzardRollWonWindow()
	end
	if ns.SyncTradeCheckbox then
		ns:SyncTradeCheckbox()
	end
	if ns.RefreshTradableTints then
		ns:RefreshTradableTints()
	end
	ns.RefreshSettings()
end

--------------------------------------------------------------------------------
-- Event Dispatcher
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame", "GogoLootEventFrame", UIParent)
ns.eventHandlers = {}

--[[
    The exported single source of truth for every event the add-on registers.
    Core's dispatcher fans out from ns.eventHandlers, and the diagnostics Event
    Registration probe (Diagnostics/Diagnostics-Kit.lua) reads THIS list, so the probe
    can never drift from the events the add-on actually uses — including
    on-demand, self-unregistering ones like the item lists'
    GET_ITEM_INFO_RECEIVED watcher, which would be absent from the live handler
    table at probe time. Update this list whenever a module starts registering a
    new event: RegisterModuleEvent prints a developer warning if handed an event
    missing from here. Kept sorted alphabetically.
]]
ns.EVENT_NAMES = {
	"ADDON_LOADED",
	"BAG_NEW_ITEMS_UPDATED",
	"BAG_UPDATE_DELAYED",
	"BANKFRAME_CLOSED",
	"CANCEL_LOOT_ROLL",
	"CHAT_MSG_ADDON",
	"CHAT_MSG_CURRENCY",
	"CHAT_MSG_INSTANCE_CHAT",
	"CHAT_MSG_INSTANCE_CHAT_LEADER",
	"CHAT_MSG_LOOT",
	"CHAT_MSG_MONEY",
	"CHAT_MSG_PARTY",
	"CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_RAID_WARNING",
	"CHAT_MSG_SYSTEM",
	"CONFIRM_LOOT_ROLL",
	"ENCOUNTER_END",
	"GET_ITEM_INFO_RECEIVED",
	"GOSSIP_CLOSED",
	"GROUP_ROSTER_UPDATE",
	"LOADING_SCREEN_DISABLED",
	"LOADING_SCREEN_ENABLED",
	"LOOT_BIND_CONFIRM",
	"LOOT_CLOSED",
	"LOOT_OPENED",
	"LOOT_READY",
	"LOOT_SLOT_CLEARED",
	"MAIL_CLOSED",
	"MERCHANT_CLOSED",
	"PARTY_LOOT_METHOD_CHANGED",
	"PLAYER_ENTERING_WORLD",
	"PLAYER_EQUIPMENT_CHANGED",
	"PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
	"PLAYER_LEVEL_UP",
	"PLAYER_LOGIN",
	"PLAYER_REGEN_ENABLED",
	"QUEST_FINISHED",
	"START_LOOT_ROLL",
	"TRADE_ACCEPT_UPDATE",
	"TRADE_CLOSED",
	"TRADE_REQUEST_CANCEL",
	"TRADE_SHOW",
	"UI_ERROR_MESSAGE",
	"UI_INFO_MESSAGE",
	"UNIT_SPELLCAST_SUCCEEDED",
	"UPDATE_CHAT_WINDOWS",
	"UPDATE_STEALTH",
	"ZONE_CHANGED_NEW_AREA",
}

local knownEventNames = {}
for _, eventName in ipairs(ns.EVENT_NAMES) do
	knownEventNames[eventName] = true
end
local warnedUnlistedEvents = {}

-- The unit filter each registered event went on with; nil for an ordinary event.
local eventUnits = {}
local warnedUnitConflicts = {}

-- ns:PrintMessage doesn't exist until Announcements.lua loads, after Core.
local function PrintDeveloperWarning(warning)
	if ns.PrintMessage then
		ns:PrintMessage(warning)
	else
		print(warning)
	end
end

--[[
    `unit` registers through RegisterUnitEvent, so the frame wakes only for that
    unit: UNIT_SPELLCAST_SUCCEEDED fires for every caster in range, and only the
    player's own casts matter. One frame carries one filter per event, so every
    handler on a unit event shares the first registration's unit; asking for a
    different one warns once rather than silently hearing the wrong unit.

    An event this client doesn't have is never registered: RegisterEvent errors
    on an unknown name, which would stop the file that asked partway through its
    load. Its handler is dropped with it, and the Event Registration probe in
    Diagnostics reports the name as invalid on this client.
]]
---@param eventName string
---@param handlerFunction function
---@param unit? string
---@return nil
function ns:RegisterModuleEvent(eventName, handlerFunction, unit)
	if not knownEventNames[eventName] and not warnedUnlistedEvents[eventName] then
		warnedUnlistedEvents[eventName] = true
		PrintDeveloperWarning(
			"Developer warning: event '"
				.. eventName
				.. "' is registered but missing from ns.EVENT_NAMES (Core.lua). Add it so Diagnostics stays in sync."
		)
	end
	if not C_EventUtils.IsEventValid(eventName) then
		return
	end
	if not ns.eventHandlers[eventName] then
		ns.eventHandlers[eventName] = {}
		eventUnits[eventName] = unit
		if unit then
			eventFrame:RegisterUnitEvent(eventName, unit)
		else
			eventFrame:RegisterEvent(eventName)
		end
	elseif eventUnits[eventName] ~= unit and not warnedUnitConflicts[eventName] then
		warnedUnitConflicts[eventName] = true
		PrintDeveloperWarning(
			"Developer warning: event '"
				.. eventName
				.. "' is registered with two different unit filters. Every handler hears the first one."
		)
	end
	table.insert(ns.eventHandlers[eventName], handlerFunction)
end

-- Never call from inside an event handler: OnEvent iterates the live list.
---@param eventName string
---@param handlerFunction function
---@return nil
function ns:UnregisterModuleEvent(eventName, handlerFunction)
	local handlers = ns.eventHandlers[eventName]
	if not handlers then
		return
	end
	for handlerIndex = #handlers, 1, -1 do
		if handlers[handlerIndex] == handlerFunction then
			table.remove(handlers, handlerIndex)
		end
	end
	if #handlers == 0 then
		ns.eventHandlers[eventName] = nil
		eventUnits[eventName] = nil
		eventFrame:UnregisterEvent(eventName)
	end
end

eventFrame:SetScript("OnEvent", function(self, eventName, ...)
	-- Diagnostics event-log tap: one boolean check gates all work, so this costs nothing when logging is off.
	if ns.diagnostics.logging then
		ns:LogEvent(eventName, ...)
	end
	local handlers = ns.eventHandlers[eventName]
	if handlers then
		-- A handler's error goes to the error handler, and the handlers after it still run.
		for _, handlerFunction in ipairs(handlers) do
			securecallfunction(handlerFunction, ...)
		end
	end
end)

--[[
    Character Rules lists the account's characters from their char sections and
    colors each by the class saved here, naming it in the form for the sex saved
    beside it. It also keeps a character with no rules in that list: AceDB drops
    an empty char section at logout.
]]
local function RecordCharacterClass()
	local _, classFile = UnitClass("player")
	if classFile then
		ns.db.char.classFile = classFile
	end
	local sex = UnitSex("player")
	if type(sex) == "number" then
		ns.db.char.sex = sex
	end
end

-- Character Rules words Automatically Greed on Low-Level Gear from it, on every character's page.
---@param level number|nil
local function RecordCharacterLevel(level)
	if type(level) == "number" and level > 0 then
		ns.db.char.level = level
	end
end

local function OnPlayerLogin()
	RecordCharacterLevel(UnitLevel("player"))
end

-- The event's own level: UnitLevel can still read the old one here.
local function OnPlayerLevelUp(level)
	RecordCharacterLevel(level)
	ns.RefreshSettings()
end

--[[
    Characters from another game version, dropped without a word. AceDB keys
    a character "Name - Realm" on realm clients and "First Last" on the
    realm-free ones (WoW Forever), so a saved key shaped the other way from
    the one being played came from a copied WTF folder: its char section,
    its profile choice and, unless someone still uses it, its own profile go.
]]
local REALM_KEY_SEPARATOR = " - "

---@param characterKey any
---@param realmClient boolean
---@return boolean
local function IsOtherClientKey(characterKey, realmClient)
	if type(characterKey) ~= "string" then
		return true
	end
	return (characterKey:find(REALM_KEY_SEPARATOR, 1, true) ~= nil) ~= realmClient
end

---@param sv table # the saved table, or one of its namespaces
---@param realmClient boolean
---@param profilesInUse table<string, boolean>
---@return nil
local function PruneSavedTable(sv, realmClient, profilesInUse)
	local pruned = {}
	for _, section in ipairs({ "char", "profileKeys" }) do
		local characters = sv[section]
		if type(characters) == "table" then
			for characterKey in pairs(characters) do
				if IsOtherClientKey(characterKey, realmClient) then
					characters[characterKey] = nil
					pruned[characterKey] = true
				end
			end
		end
	end
	if type(sv.profiles) == "table" then
		for characterKey in pairs(pruned) do
			if not profilesInUse[characterKey] then
				sv.profiles[characterKey] = nil
			end
		end
	end
end

---@return nil
local function PruneOtherClientCharacters()
	local currentKey = ns.db.keys and ns.db.keys.char
	local sv = ns.db.sv
	if type(currentKey) ~= "string" or type(sv) ~= "table" then
		return
	end
	local realmClient = currentKey:find(REALM_KEY_SEPARATOR, 1, true) ~= nil
	local profilesInUse = { [ns.db.keys.profile or ""] = true }
	for characterKey, profileName in pairs(sv.profileKeys or {}) do
		if not IsOtherClientKey(characterKey, realmClient) then
			profilesInUse[profileName] = true
		end
	end
	PruneSavedTable(sv, realmClient, profilesInUse)
	for _, namespace in pairs(sv.namespaces or {}) do
		if type(namespace) == "table" then
			PruneSavedTable(namespace, realmClient, profilesInUse)
		end
	end
end

--------------------------------------------------------------------------------
-- Open Sesame Handover
--------------------------------------------------------------------------------

--[[
    Open Sesame is now part of GogoLoot. Handover-Kit keeps a copy of its saved
    settings, fills each profile and the account in from it once, and turns it
    off for every character. Its welcome-line switch and mini-map button are
    not carried over.
]]
-- Open Sesame's own AceDB defaults (its Data/Default-Settings.lua), less showWelcome and minimap.
local OPEN_SESAME_DEFAULTS = {
	profile = {
		autoOpen = true,
		autoOpenWhere = "ALWAYS",
		autoOpenGroup = "ALWAYS",
		speedyLoot = true,
		lockboxTooltips = true,
		lockboxTooltipsScope = "ROGUES",
		lootSounds = true,
		lootSoundThreshold = 2,
		pickPocketSound = true,
		lockboxNotifications = true,
		lockboxNotificationsScope = "ROGUES",
		ignoreListNotifications = true,
	},
	global = {
		ignoreList = {},
	},
}

-- Open Sesame's profile key -> GogoLoot's: the same name, but for the Ignore List notice.
local OPEN_SESAME_PROFILE_KEYS = {
	autoOpen = "autoOpen",
	autoOpenWhere = "autoOpenWhere",
	autoOpenGroup = "autoOpenGroup",
	lockboxTooltips = "lockboxTooltips",
	lockboxTooltipsScope = "lockboxTooltipsScope",
	lockboxNotifications = "lockboxNotifications",
	lockboxNotificationsScope = "lockboxNotificationsScope",
	lootSounds = "lootSounds",
	lootSoundThreshold = "lootSoundThreshold",
	pickPocketSound = "pickPocketSound",
	ignoreListNotifications = "openingIgnoreNotifications",
}

-- The values GogoLoot's choice settings accept; any other key takes a value of its own type.
local OPEN_SESAME_CHOICES = {
	autoOpenWhere = { ALWAYS = true, OUTSIDE_INSTANCES = true },
	autoOpenGroup = { ALWAYS = true, SOLO_ONLY = true },
	lockboxTooltipsScope = { ROGUES = true, ALL = true },
	lockboxNotificationsScope = { ROGUES = true, ALL = true },
	lootSoundThreshold = { [2] = true, [3] = true, [4] = true }, -- the Loot Sounds dropdown's qualities
}

---@param key string # GogoLoot's key
---@param value any
---@param current any # GogoLoot's value now
---@return boolean
local function IsAcceptedValue(key, value, current)
	local choices = OPEN_SESAME_CHOICES[key]
	if choices then
		return choices[value] == true
	end
	return value ~= nil and type(value) == type(current)
end

---@param data table
---@param oldProfileName string
---@return table|nil
local function OpenSesameProfile(data, oldProfileName)
	local profile = type(data.profiles) == "table" and data.profiles[oldProfileName]
	return type(profile) == "table" and profile or nil
end

---@return nil
local function TakeOverOpenSesame()
	ns.HandoverKit.TakeOver({
		folder = "Open-Sesame",
		title = "Open Sesame",
		savedVariables = "OpenSesameDB",
		db = ns.db,
		defaults = OPEN_SESAME_DEFAULTS,
		applyProfile = function(data, oldProfileName)
			local old = OpenSesameProfile(data, oldProfileName)
			if not old then
				return
			end
			local profile = ns.db.profile
			for oldKey, key in pairs(OPEN_SESAME_PROFILE_KEYS) do
				if IsAcceptedValue(key, old[oldKey], profile[key]) then
					profile[key] = old[oldKey]
				end
			end
		end,
		applyAccount = function(data, oldProfileName)
			local old = OpenSesameProfile(data, oldProfileName)
			if old and IsAcceptedValue("speedyLoot", old.speedyLoot, ns.db.global.speedyLoot) then
				ns.db.global.speedyLoot = old.speedyLoot
			end
			-- Only an item GogoLoot would open is held back; an empty list carries nothing.
			local ignoreList = type(data.global) == "table" and data.global.ignoreList
			if type(ignoreList) ~= "table" then
				return
			end
			for itemIdentifier, ignored in pairs(ignoreList) do
				if ignored and ns:GetOpeningAction(itemIdentifier) == ns.OPENING_OPEN then
					ns.db.global.openingActions[itemIdentifier] = ns.OPENING_IGNORE
				end
			end
		end,
	})
end

local function OnAddonLoaded(loadedAddonName)
	if loadedAddonName ~= ADDON_NAME then
		return
	end

	ns.db = LibStub("AceDB-3.0"):New("GogoLootDB", ns.DATABASE_DEFAULTS, true)
	PruneOtherClientCharacters()
	TakeOverOpenSesame()
	RebuildEmptyItemLists()
	RecordCharacterClass()
	for _, msg in ipairs({ "OnProfileChanged", "OnProfileReset", "OnProfileCopied" }) do
		ns.db.RegisterCallback(ns, msg, "ApplyProfile")
	end

	if ns.InitMinimap then
		ns:InitMinimap()
	end
	if ns.RegisterOptionsPanels then
		ns.RegisterOptionsPanels()
	end
end

ns:RegisterModuleEvent("ADDON_LOADED", OnAddonLoaded)
ns:RegisterModuleEvent("PLAYER_LOGIN", OnPlayerLogin)
ns:RegisterModuleEvent("PLAYER_LEVEL_UP", OnPlayerLevelUp)
