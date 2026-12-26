--[[
    GogoLoot's test suite, run outside the game against Tests/Fakes:

        lua5.1 Tests/Run.lua        (from the add-on folder)

    In no TOC: the Style Guide keeps logic tests in the dev toolchain, never in the shipped Diagnostics panel.
]]

local ROOT = (arg and arg[0] or ""):match("^(.*)Tests/Run%.lua$") or "./"
package.path = ROOT .. "Tests/?.lua;" .. package.path

local Fake = require("Fakes.WoW")

--------------------------------------------------------------------------------
-- Assertions
--------------------------------------------------------------------------------

local Suite = { passed = 0, failed = 0, failures = {}, currentTest = "", environments = {} }

---@param condition any
---@param message string
---@return nil
local function check(condition, message)
	if condition then
		Suite.passed = Suite.passed + 1
		return
	end
	Suite.failed = Suite.failed + 1
	table.insert(Suite.failures, ("%s: %s"):format(Suite.currentTest, message))
end

local function checkEqual(expected, actual, message)
	check(expected == actual, ("%s (expected %s, got %s)"):format(message, tostring(expected), tostring(actual)))
end

-- Layout widths are sums of fractions: equal on a panel, never bit-identical in binary.
local function checkNear(expected, actual, message)
	check(
		type(actual) == "number" and math.abs(expected - actual) < 1e-9,
		("%s (expected %s, got %s)"):format(message, tostring(expected), tostring(actual))
	)
end

---@param name string
---@param body function
---@return nil
local function test(name, body)
	Suite.currentTest = name
	Suite.environments = {}
	local ok, err = pcall(body)
	if not ok then
		Suite.failed = Suite.failed + 1
		table.insert(Suite.failures, ("%s: threw %s"):format(name, tostring(err)))
	end
	-- The dispatcher's securecallfunction keeps a handler's error from reaching the pcall above.
	for _, env in ipairs(Suite.environments) do
		for _, handlerError in ipairs(env.__state.handlerErrors) do
			Suite.failed = Suite.failed + 1
			table.insert(Suite.failures, ("%s: a handler threw %s"):format(name, tostring(handlerError)))
		end
	end
end

--------------------------------------------------------------------------------
-- Add-on loading
--------------------------------------------------------------------------------

-- TOC order, Includes excluded (the Ace libraries are faked).
local FILES = {
	"Locales/enUS.lua",
	"Data/Flavor.lua",
	"Data/Data.lua",
	"Data/Vanilla/Character-Rule-Stats-Vanilla.lua",
	"Data/Vanilla/Character-Rule-Gear-Types-Vanilla.lua",
	"Data/Vanilla/Default-Item-Lists-Vanilla.lua",
	"Data/Vanilla/Lockbox-Skill-Levels-Vanilla.lua",
	"Data/Vanilla/Openable-Items-Vanilla.lua",
	"Data/Vanilla/Spells-Vanilla.lua",
	"Data/Vanilla/Game-IDs-Vanilla.lua",
	"Data/Discovery/Character-Rule-Stats-Discovery.lua",
	"Data/Discovery/Character-Rule-Gear-Types-Discovery.lua",
	"Data/Discovery/Default-Item-Lists-Discovery.lua",
	"Data/Discovery/Lockbox-Skill-Levels-Discovery.lua",
	"Data/Discovery/Openable-Items-Discovery.lua",
	"Data/Discovery/Spells-Discovery.lua",
	"Data/Discovery/Game-IDs-Discovery.lua",
	"Data/Default-Settings.lua",
	"Features/Core.lua",
	"Features/Utilities.lua",
	"Features/Utilities-Timers.lua",
	"Features/Utilities-Bags.lua",
	"Features/Utilities-Scan-Tooltip.lua",
	"Features/Utilities-Chat-Lines.lua",
	"Features/Handover-Kit.lua",
	"Features/Announcements.lua",
	"Features/Announcements-Trade.lua",
	"Features/Announcements-Trade-Checkbox.lua",
	"Features/Auto-Loot.lua",
	"Features/Openable-Items.lua",
	"Features/Loot-Sounds.lua",
	"Features/Speedy-Loot.lua",
	"Features/Automated-Opening.lua",
	"Features/Opening-Notices.lua",
	"Features/Lockbox-Tooltips.lua",
	"Features/Loot-Toasts-Winning-Rolls.lua",
	"Features/Roll-Audit.lua",
	"Features/Loot-Toasts-Filters.lua",
	"Features/Loot-Toasts.lua",
	"Features/Loot-Toasts-Handle.lua",
	"Features/Loot-Toasts-Money.lua",
	"Features/Standard-Loot-Messages.lua",
	"Features/Blizzard-Roll-Won-Window.lua",
	"Features/Master-Looter.lua",
	"Features/Master-Looter-Distribution.lua",
	"Features/Character-Rules.lua",
	"Features/Character-Rule-Stats.lua",
	"Features/Roll-Messages.lua",
	"Features/Automated-Rolls.lua",
	"Features/Roll-Preview-Tooltip.lua",
	"Features/Roll-Macro.lua",
	"Features/Raid-Roll-Winner.lua",
	"Features/Roll-Calls.lua",
	"Features/Loot-Master.lua",
	"Features/Drops-By-Boss.lua",
	"Features/Loot-Windows.lua",
	"Features/Loot-Master-Window.lua",
	"Features/Loot-Tracker-Window.lua",
	"Features/Tint-Tradable-Gear.lua",
	"Features/Menu-Kit.lua",
	"Features/Quick-Settings-Window.lua",
	"Features/Minimap-Menu.lua",
	"Features/Minimap-Button.lua",
	"Diagnostics/Diagnostics-Kit.lua",
	"Diagnostics/Manifests.lua",
	"Options/Options-Kit.lua",
	"Options/Options-Utilities.lua",
	"Options/Options-Utilities-Dropdown-Watch.lua",
	"Options/Options-Utilities-Item-Cache.lua",
	"Options/Options-Utilities-Item-List-Filter.lua",
	"Options/Options-Utilities-Item-Lists.lua",
	"Options/Options-Utilities-Item-List-Widgets.lua",
	"Options/Options-General.lua",
	"Options/Options-Speedy-Loot.lua",
	"Options/Options-Automated-Rolls.lua",
	"Options/Options-Item-Overrides.lua",
	"Options/Options-Character-Rules.lua",
	"Options/Options-Master-Looter.lua",
	"Options/Options-Master-Looter-Ignore-List.lua",
	"Options/Options-Roll-Macro.lua",
	"Options/Options-Sanity-Check.lua",
	"Options/Options-Tooltip-Roll-Preview.lua",
	"Options/Options-Loot-Master.lua",
	"Options/Options-Automated-Opening.lua",
	"Options/Options-Openable-Items.lua",
	"Options/Options-Lockboxes.lua",
	"Options/Options-Loot-Toasts.lua",
	"Options/Options-Loot-Toast-Filters.lua",
	"Options/Options-Loot-Sounds.lua",
	"Options/Options-Announcements.lua",
	"Options/Options-Profiles.lua",
	"Options/Options-Feedback-Support.lua",
	"Options/Options.lua",
}

-- Parked out of the TOCs until tested in game; still loaded so their tests keep running.
local PARKED_FILES = {
	["Features/Roll-Calls.lua"] = true,
	["Features/Loot-Master.lua"] = true,
	["Features/Drops-By-Boss.lua"] = true,
	["Features/Loot-Windows.lua"] = true,
	["Features/Loot-Master-Window.lua"] = true,
	["Features/Loot-Tracker-Window.lua"] = true,
	["Options/Options-Loot-Master.lua"] = true,
}

--- Loads the whole add-on into a fresh environment and fires ADDON_LOADED.
--- `beforeLoaded(ns, env)` runs after the files load and before ADDON_LOADED,
--- for a test that needs a load-time constant changed before registration reads it.
--- `beforeFiles(env)` runs before any file loads, for a client difference the
--- files read as they load (which events exist, say).
---@param beforeLoaded? function
---@param beforeFiles? function
---@return table ns, table env
local function loadAddon(beforeLoaded, beforeFiles)
	local env = Fake.newEnvironment()
	table.insert(Suite.environments, env)
	local ns = {}
	if beforeFiles then
		beforeFiles(env)
	end

	for _, relative in ipairs(FILES) do
		local flavorFiles = rawget(env, "__flavorFiles")
		local path = ROOT .. (flavorFiles and flavorFiles[relative] or relative)
		local chunk, err
		if setfenv then
			chunk, err = loadfile(path)
			if chunk then
				setfenv(chunk, env)
			end
		else
			chunk, err = loadfile(path, "t", env)
		end
		assert(chunk, ("%s failed to parse: %s"):format(relative, tostring(err)))
		local ok, runError = pcall(chunk, "GogoLoot", ns)
		assert(ok, ("%s failed to load: %s"):format(relative, tostring(runError)))
	end

	--[[
	    Toast tests push several rows at one fake instant and read them at once,
	    so rows enter together here; the one-at-a-time entry has its own test,
	    which puts the interval back.
	]]
	ns.LOOT_TOAST_ENTRY_INTERVAL = 0

	if beforeLoaded then
		beforeLoaded(ns, env)
	end

	local handlers = ns.eventHandlers and ns.eventHandlers.ADDON_LOADED
	assert(handlers, "no ADDON_LOADED handler registered")
	for _, handler in ipairs(handlers) do
		local ok, err = pcall(handler, "GogoLoot")
		assert(ok, ("ADDON_LOADED errored: %s"):format(tostring(err)))
	end

	--[[
	    The fake character wears nothing, so every gear roll would go to an open
	    slot. Off here, the roll tests read the rest of the gates; the open-slot
	    tests switch it back on.
	]]
	if ns.db then
		ns.db.profile.rollEmptySlotsManually = false
	end

	return ns, env
end

---@param ns table
---@param event string
---@param ... any
---@return nil
local function fire(ns, event, ...)
	for _, handler in ipairs(ns.eventHandlers[event] or {}) do
		handler(...)
	end
end

--- Runs `body` with lowercasing as some players' computers do it: a byte over
--- 127 read as a Latin-1 capital is moved too, which breaks a UTF-8 letter.
---@param env table
---@param body function
---@return nil
local function withLatin1Lowercase(env, body)
	local realString, realLower = env.string, env.strlower
	local function latin1Lower(text)
		return (
			string.lower(text):gsub("[\192-\214\216-\222]", function(byte)
				return string.char(byte:byte() + 32)
			end)
		)
	end
	env.string, env.strlower = setmetatable({ lower = latin1Lower }, { __index = string }), latin1Lower
	local ok, err = pcall(body)
	env.string, env.strlower = realString, realLower
	if not ok then
		error(err, 0)
	end
end

--- The same for uppercasing: a byte over 127 read as a Latin-1 small letter is
--- moved too, the first byte of a Hangul or Chinese letter among them.
---@param env table
---@param body function
---@return nil
local function withLatin1Uppercase(env, body)
	local realString, realUpper = env.string, env.strupper
	local function latin1Upper(text)
		return (
			string.upper(text):gsub("[\224-\246\248-\254]", function(byte)
				return string.char(byte:byte() - 32)
			end)
		)
	end
	env.string, env.strupper = setmetatable({ upper = latin1Upper }, { __index = string }), latin1Upper
	local ok, err = pcall(body)
	env.string, env.strupper = realString, realUpper
	if not ok then
		error(err, 0)
	end
end

--------------------------------------------------------------------------------
-- Fixtures
--------------------------------------------------------------------------------

--- A master-loot session holding `count` identical-quality items, named by
--- `itemNameFormat` (default "Test Item %d").
local function openMasterLootSession(ns, env, count, itemNameFormat)
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2 -- master, numeric like the real client
	state.masterLooterPartyIndex = 0
	state.masterLootCandidates = { "Bob" }
	state.lootSlots = {}
	state.itemNames = {}

	for slotIndex = 1, count do
		local itemId = 1000 + slotIndex
		local itemName = (itemNameFormat or "Test Item %d"):format(slotIndex)
		state.itemNames[itemId] = { name = itemName, quality = 4, classId = 4, bindType = 2 }
		state.lootSlots[slotIndex] = { link = ("|Hitem:%d|h[%s]|h"):format(itemId, itemName) }
	end

	ns.db.profile.destinations = {
		poor = "bob",
		common = "bob",
		uncommon = "bob",
		rare = "bob",
		epic = "bob",
	}
	ns.db.profile.autoMasterLoot = true
	ns.db.profile.announceMasterLootAuto = true
	ns.db.profile.announceMasterLootAutoThreshold = 0

	fire(ns, "LOOT_OPENED")
	return state
end

-- Ids must be dense from 1: the real scan walks GetGameMessageInfo upward and stops at the first nil.
---@param env table
---@param constantName string
---@return number
local function registerGameMessage(env, constantName)
	local messages = env.__state.gameMessages
	messages[#messages + 1] = constantName
	return #messages
end

local function chatContaining(env, needle)
	for _, entry in ipairs(env.__state.chat) do
		if entry.message:find(needle, 1, true) then
			return entry.message
		end
	end
	return nil
end

local function chatCount(env)
	return #env.__state.chat
end

--[[
    The fake builds every panel at registration, so the Openables List's rows
    join the item-cache watcher in every test (in game, only once that panel
    opens). Caching them keeps them from holding the watcher open.
]]
local function cacheOpenableItems(ns, env)
	for itemIdentifier in pairs(ns.OPENABLE_ITEMS) do
		env.__state.itemNames[itemIdentifier] = env.__state.itemNames[itemIdentifier]
			or { name = "Container " .. itemIdentifier, quality = 1, classId = 15 }
	end
	-- The Example lines' items, which the cache watches from login.
	for quality, itemIdentifier in pairs(ns.SAMPLE_ITEM_IDS) do
		env.__state.itemNames[itemIdentifier] = env.__state.itemNames[itemIdentifier]
			or { name = "Sample " .. itemIdentifier, quality = quality }
	end
	-- The Loot Roll Sanity Check's drops, watched once that panel is built.
	for _, pool in ipairs({ "SANITY_CHECK_TRASH", "SANITY_CHECK_DUNGEON_BOSSES", "SANITY_CHECK_RAID_BOSSES" }) do
		for _, row in ipairs(ns[pool] or {}) do
			local itemIdentifier = row[1]
			env.__state.itemNames[itemIdentifier] = env.__state.itemNames[itemIdentifier]
				or { name = "Sanity " .. itemIdentifier, quality = 2, classId = 4, equipLocation = "INVTYPE_HEAD" }
		end
	end
end

-- AceConfig's `hidden` and `disabled` may be a boolean or a function evaluated at paint time.
---@param field any
---@return boolean
local function evaluate(field)
	if type(field) == "function" then
		return field() and true or false
	end
	return field and true or false
end

--------------------------------------------------------------------------------
-- Tests
--------------------------------------------------------------------------------

test("add-on loads and initializes", function()
	local ns, env = loadAddon()
	check(#env.__state.blizOptions > 0, "options panels registered")
	check(ns.db ~= nil, "database created")
	check(type(ns.EnsureAutoLoot) == "function", "EnsureAutoLoot exposed")
end)

-- A child nests under its parent's category ID, never a title: nothing keeps titles unique.
test("the settings tree nests each child panel under its parent", function()
	local ns, env = loadAddon()
	local registry = ns.OPTIONS_REGISTRY
	local root = ns.L["ADDON_TITLE"]
	local expected = {
		{ registry.General, nil },
		{ registry.SpeedyLoot, root },
		{ registry.AutomatedRolls, root },
		{ registry.ItemOverrides, "category:" .. registry.AutomatedRolls },
		{ registry.CharacterRules, "category:" .. registry.AutomatedRolls },
		{ registry.SanityCheck, "category:" .. registry.AutomatedRolls },
		{ registry.TooltipRollPreview, "category:" .. registry.AutomatedRolls },
		{ registry.AutomatedOpening, root },
		{ registry.OpenableItems, "category:" .. registry.AutomatedOpening },
		{ registry.Lockboxes, "category:" .. registry.AutomatedOpening },
		{ registry.LootToasts, root },
		{ registry.LootToastFilters, "category:" .. registry.LootToasts },
		{ registry.LootSounds, root },
		{ registry.Announcements, root },
		{ registry.MasterLooter, root },
		{ registry.MasterLooterIgnoreList, "category:" .. registry.MasterLooter },
		{ registry.RollMacro, root },
		{ registry.LootMaster, root },
		{ registry.Profiles, root },
		{ registry.FeedbackSupport, root },
		{ registry.Diagnostics, root },
	}

	local registered = env.__state.blizOptions
	checkEqual(#expected, #registered, "every panel registered exactly once")
	for index, entry in ipairs(expected) do
		local actual = registered[index] or {}
		checkEqual(entry[1], actual.appName, ("panel %d is %s"):format(index, entry[1]))
		checkEqual(entry[2], actual.parent, entry[1] .. " sits under the right parent")
	end
	checkEqual(ns.L["TAB_ITEM_OVERRIDES"], registered[4].name, "a nested child keeps its own short name in the tree")
end)

test("a child panel's page title reads Parent > Child", function()
	local ns, env = loadAddon()
	local L = ns.L
	local registry = ns.OPTIONS_REGISTRY
	local function Title(key)
		return env.__state.optionsTables[registry[key]]().name
	end
	checkEqual(L["TAB_AUTOMATED_ROLLS"] .. " > " .. L["TAB_ITEM_OVERRIDES"], Title("ItemOverrides"), "Item Overrides")
	checkEqual(
		L["TAB_MASTER_LOOTER"] .. " > " .. L["TAB_IGNORE_LIST"],
		Title("MasterLooterIgnoreList"),
		"the Ignore List"
	)
	checkEqual(L["TAB_AUTOMATED_ROLLS"], Title("AutomatedRolls"), "a top-level panel keeps its plain name")
end)

-- The General panel's Features switches: a list in drawing order, and a map by ns.FEATURES setting.
local function FeatureToggles(ns)
	local list, bySetting = {}, {}
	local group = ns.BuildGeneralOptions().args.features
	for pairIndex = 1, 8 do
		local pair = group.args["pair" .. pairIndex]
		for cell = 1, 2 do
			local toggle = pair and pair.args["cell" .. cell]
			if toggle then
				list[#list + 1] = toggle
			end
		end
	end
	for index, feature in ipairs(ns.FEATURES) do
		bySetting[feature.setting] = list[index]
	end
	return list, bySetting
end

-- The Style Guide's Main Page Layout.
test("the General panel carries every feature's switch above /Commands", function()
	local ns = loadAddon()
	local args = ns.BuildGeneralOptions().args
	local features = args.features
	check(features ~= nil and features.type == "group" and features.inline, "the switches share one block")
	checkEqual(
		ns.L["OPTIONS_FEATURES_HEADER"],
		args.featuresHeader.name:match("|c%x%x%x%x%x%x%x%x(.-)|r"),
		"under Features"
	)
	check(features.order < args.headerCommands.order, "its section comes before /Commands")
	local lastOrder = 0
	for _, arg in pairs(args) do
		lastOrder = math.max(lastOrder, arg.order or 0)
	end
	checkEqual(args.descCommands.order, lastOrder, "and the panel ends at /Commands")

	-- The mini-map menu's order: its blocks first, then More Features.
	local expectedOrder = {
		"autoGreed",
		"autoOpen",
		"lootNotifications",
		"speedyLoot",
		"lootToasts",
		"lootSoundsEnabled",
		"autoMasterLoot",
		"rollMacro",
	}
	local list, toggles = FeatureToggles(ns)
	checkEqual(#expectedOrder, #list, "one switch per feature")
	for index, key in ipairs(expectedOrder) do
		local toggle = list[index]
		check(toggle ~= nil and toggle.type == "toggle", key .. " has a switch there")
		checkEqual(ns.L[ns.GetFeature(key).name], toggle and toggle.name, key .. " in its place, named without Enable")
	end
	checkEqual(ns.L["TAB_AUTOMATED_ROLLS"], list[1].name, "Automated Rolls leads")
	checkEqual(
		ns.L["TAB_ROLL_MACRO"],
		list[#list].name,
		"Roll Macro closes: Automated Roll Preview Tooltips isn't a core feature"
	)

	local toggle = toggles.speedyLoot
	local enforced = 0
	ns.EnsureAutoLoot = function()
		enforced = enforced + 1
	end
	toggle.set(nil, false)
	checkEqual(false, toggle.get(), "switching it off is saved")
	checkEqual(0, enforced, "without touching Auto Loot")
	toggle.set(nil, true)
	checkEqual(true, ns.db.global.speedyLoot, "switching it on is saved account-wide")
	checkEqual(1, enforced, "and enforces Auto Loot")
end)

-- On, every load restores a macro deleted or edited by hand; off, a load never touches a macro of that name.
test("the Roll Macro switch adds and deletes one General macro", function()
	local ns, env = loadAddon()
	local state = env.__state
	local inCombat = false
	env.InCombatLockdown = function()
		return inCombat
	end
	local panelArgs = ns.BuildRollMacroOptions().args
	local toggle = panelArgs.rollMacro
	local clickWidth
	for index, click in ipairs({ "MENU_CLICK_LEFT", "MENU_CLICK_RIGHT", "MENU_CLICK_MIDDLE" }) do
		local row = panelArgs["clickRow" .. index]
		local name = row and row.args.cell1
		check(name and name.name:find(ns.L[click], 1, true) ~= nil, click .. " heads its row")
		check(name and name.name:find(ns.COLORS.TEXT, 1, true) ~= nil, click .. " as a white caption")
		local wasOn = ns.db.global.rollMacro
		ns.db.global.rollMacro = false
		check(evaluate(row.hidden), click .. " leaves while the macro is off")
		ns.db.global.rollMacro = true
		check(not evaluate(row.hidden), click .. " and comes back with it")
		ns.db.global.rollMacro = wasOn
		clickWidth = clickWidth or (name and name.width)
		checkEqual(clickWidth, name and name.width, click .. " shares the column's width")
		checkNear(
			ns.OPTIONS_ROW_WIDTH,
			(name and name.width or 0) + (row and row.args.cell2.width or 0),
			"the row fills"
		)
		check(row and row.order > toggle.order, "the rows come after the switch")
		check(row and row.order < panelArgs.raidRollNote.order, "and before the raid roll note")
	end
	local _, features = FeatureToggles(ns)
	checkEqual(
		ns.L["TAB_ROLL_MACRO"],
		features.rollMacro.name,
		"the General switch is the feature's name, without Enable"
	)
	checkEqual(toggle.desc, features.rollMacro.desc, "with the same tooltip")
	checkEqual(true, ns.db.global.rollMacro, "on by default, account-wide")
	ns.db.global.rollMacro = false
	state.macros = {}

	table.insert(state.macros, { name = ns.ROLL_MACRO_NAME, icon = 1, body = "/roll" })
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual("/roll", state.macros[1].body, "a load with it off leaves a same-named macro alone")
	state.macros = {}

	local printsBefore = #state.prints
	toggle.set(nil, true)
	checkEqual(true, ns.db.global.rollMacro, "switching it on is saved")
	checkEqual(1, #state.macros, "one macro made")
	local macro = state.macros[1] or {}
	checkEqual(ns.ROLL_MACRO_NAME, macro.name, "named - Roll")
	checkEqual(ns.ROLL_MACRO_ICON, macro.icon, "with the gold coins")
	checkEqual(ns.ROLL_MACRO_BODY, macro.body, "and the roll text")
	check(#ns.ROLL_MACRO_BODY <= 255, "the text fits a macro")
	checkEqual(printsBefore + 1, #state.prints, "and chat says so")

	toggle.set(nil, true)
	checkEqual(1, #state.macros, "switching it on again makes no second macro")

	state.macros[1].body = "/roll 50"
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(ns.ROLL_MACRO_BODY, state.macros[1].body, "a load puts back text edited by hand")
	state.macros = {}
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(1, #state.macros, "and a macro deleted by hand")

	inCombat = true
	toggle.set(nil, false)
	checkEqual(1, #state.macros, "switching it off in combat waits")
	inCombat = false
	fire(ns, "PLAYER_REGEN_ENABLED")
	checkEqual(0, #state.macros, "and deletes it when combat ends")

	state.macroLimit = 0
	printsBefore = #state.prints
	toggle.set(nil, true)
	checkEqual(0, #state.macros, "a full General tab makes nothing")
	checkEqual(printsBefore + 1, #state.prints, "and chat says why")
	check((state.prints[#state.prints] or ""):find(ns.ROLL_MACRO_NAME, 1, true) ~= nil, "naming the macro")
end)

test("a feature's switch on the General panel is the one on its own panel", function()
	local ns = loadAddon()
	local _, features = FeatureToggles(ns)
	local panels = {
		{ key = "autoGreed", toggle = ns.BuildAutomatedRollOptions().args.autoGreed },
		{ key = "autoMasterLoot", toggle = ns.BuildMasterLooterOptions().args.autoMasterLoot },
		{ key = "autoOpen", toggle = ns.BuildAutomatedOpeningOptions().args.autoOpen },
		{ key = "lootToasts", toggle = ns.BuildLootToastOptions().args.lootToastsRow.args.toggle },
		{ key = "lootSoundsEnabled", toggle = ns.BuildLootSoundOptions().args.lootSoundsEnabled },
		{ key = "lootNotifications", toggle = ns.BuildAnnouncementOptions().args.lootNotifications },
	}
	local speedyLoot = ns.BuildSpeedyLootOptions().args.speedyLoot
	checkEqual(ns.L["TAB_SPEEDY_LOOT"], features.speedyLoot.name, "speedyLoot: the feature's name, without Enable")
	checkEqual(speedyLoot.desc, features.speedyLoot.desc, "speedyLoot: the same tooltip")
	features.speedyLoot.set(nil, false)
	checkEqual(false, speedyLoot.get(), "speedyLoot: its own panel reads the General switch, account-wide")

	for _, panel in ipairs(panels) do
		local hub = features[panel.key]
		checkEqual(ns.L[ns.GetFeature(panel.key).name], hub.name, panel.key .. ": the feature's name, without Enable")
		checkEqual(panel.toggle.desc, hub.desc, panel.key .. ": the same tooltip")
		hub.set(nil, false)
		checkEqual(false, ns.db.profile[panel.key], panel.key .. ": the General switch writes the setting")
		checkEqual(false, panel.toggle.get(), panel.key .. ": which its own panel reads")
		panel.toggle.set(nil, true)
		checkEqual(true, hub.get(), panel.key .. ": and the other way round")
	end
end)

test("the feature switches sit two to a line", function()
	local ns = loadAddon()
	local list = FeatureToggles(ns)
	for _, toggle in ipairs(list) do
		checkNear(ns.OptionsKit.PAIR_WIDTH, toggle.width, toggle.name .. " takes half a row")
	end
	local group = ns.BuildGeneralOptions().args.features
	local rows = math.ceil(#list / 2)
	checkEqual(rows, group.args["pair" .. rows] and rows, "two to a row")
	checkEqual(nil, group.args["pair" .. (rows + 1)], "and no row more")
end)

test("settings land in the right scope", function()
	local ns = loadAddon()
	check(ns.db.global.showWelcome ~= nil, "showWelcome is account-wide")
	check(ns.db.global.speedyLoot ~= nil, "speedyLoot is account-wide")
	check(rawget(ns.db.profile, "showWelcome") == nil, "showWelcome not left on the profile")
	check(ns.db.profile.autoGreed ~= nil, "roll settings stay per-profile")
end)

--[[
    Auto Loot is enforced, so the Speedy Loot and Automated Opening toggles are
    the opt-out: with both off there is no login-time write. Counted by
    callback, not by pending timers: PLAYER_ENTERING_WORLD also arms the master
    looter pop-up's zone-change settle.
]]
local function autoLootChecksScheduled(ns, env)
	local scheduled = 0
	for _, timer in ipairs(env.__state.timers) do
		if timer.callback == ns.EnsureAutoLoot then
			scheduled = scheduled + 1
		end
	end
	return scheduled
end

test("auto loot is enforced only while speedy loot or automated opening is on", function()
	local ns, env = loadAddon()

	ns.db.global.speedyLoot = false
	ns.db.profile.autoOpen = false
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(0, autoLootChecksScheduled(ns, env), "nothing scheduled while both are off")

	ns.db.profile.autoOpen = true
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(1, autoLootChecksScheduled(ns, env), "the check is scheduled once Automated Opening is on")

	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(1, autoLootChecksScheduled(ns, env), "and only once, not on every loading screen")
end)

test("speedy loot on its own is enough to enforce auto loot", function()
	local ns, env = loadAddon()
	ns.db.global.speedyLoot = true
	ns.db.profile.autoOpen = false
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(1, autoLootChecksScheduled(ns, env), "the check is scheduled for Speedy Loot alone")
end)

test("happy path announces each hand-out once", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 3)

	checkEqual(3, #env.__state.givenLoot, "three items handed out")

	for slotIndex = 1, 3 do
		fire(ns, "LOOT_SLOT_CLEARED", slotIndex)
	end

	checkEqual(3, chatCount(env), "one announcement per item")
	check(chatContaining(env, "Test Item 2") ~= nil, "the second item was named")
end)

test("a mapped error is attributed to the oldest hand-out, not the newest", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 3)
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")

	-- Slots 2 and 3 succeed; slot 1 is the one still outstanding.
	fire(ns, "LOOT_SLOT_CLEARED", 2)
	fire(ns, "LOOT_SLOT_CLEARED", 3)
	env.__state.chat = {}

	fire(ns, "UI_ERROR_MESSAGE", bagsFullId, "irrelevant text")
	Fake.advance(env, 1)

	local message = chatContaining(env, "bags are full")
	check(message ~= nil, "a bag-full error was announced")
	if message then
		check(message:find("Test Item 1", 1, true) ~= nil, "named the outstanding item, not the newest")
	end
end)

test("a failed hand-out prints to the Master Looter while Loot Announcements is off", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 1)
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	ns.db.profile.lootNotifications = false
	env.__state.chat = {}

	fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	Fake.advance(env, 1)

	checkEqual(0, chatCount(env), "nothing goes to the group")
	local printed
	for _, line in ipairs(env.__state.prints) do
		if line:find("bags are full", 1, true) then
			printed = line
		end
	end
	check(printed ~= nil, "the Master Looter is told")
	if printed then
		check(printed:find("Test Item 1", 1, true) ~= nil, "naming the item")
	end
end)

test("repeat failures for one player collapse into a single message", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 3)
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	env.__state.chat = {}

	fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	Fake.advance(env, 1)

	checkEqual(1, chatCount(env), "three failures produced one grouped line")
	local message = chatContaining(env, "bags are full")
	if message then
		check(message:find("Test Item 1", 1, true) and message:find("Test Item 3", 1, true), "all items listed")
	end
end)

test("a failure still in its batch window is reported when the loot window closes", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 1)
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	env.__state.chat = {}

	fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	fire(ns, "LOOT_CLOSED")
	check(chatContaining(env, "bags are full") ~= nil, "the report went out as the window closed")

	Fake.advance(env, 1)
	checkEqual(1, chatCount(env), "and only once")
end)

test("a multi-item failure report splits at the chat limit", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 6, "An Exceptionally Long Item Name For Overflow Testing %d")
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	env.__state.chat = {}

	for _ = 1, 6 do
		fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	end
	Fake.advance(env, 1)

	check(chatCount(env) > 1, "six long links went out as more than one message")
	for _, entry in ipairs(env.__state.chat) do
		check(#entry.message <= ns.CHAT_MESSAGE_MAX_LENGTH, "each message fits the chat limit")
		check(entry.message:find("bags are full", 1, true) ~= nil, "each message repeats the template")
	end
	for slotIndex = 1, 6 do
		check(
			chatContaining(env, ("Overflow Testing %d]"):format(slotIndex)) ~= nil,
			("item %d is named"):format(slotIndex)
		)
	end
end)

test("unmapped errors are ignored", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 1)
	env.__state.chat = {}

	registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	fire(ns, "UI_ERROR_MESSAGE", 999, "You are out of range of your target.")
	Fake.advance(env, 1)

	checkEqual(0, chatCount(env), "an unrelated combat error announced nothing")
end)

-- A failed hand-out is marked distributed and never retried, so the ticker must not stop at the first error.
test("one failed hand-out does not strand the slots whose item info was cold", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
	state.masterLootCandidates = { "Bob" }
	state.lootSlots = {}
	state.itemNames = {}

	-- Slot 1 is cached when the window opens; slot 2 is still cold.
	state.itemNames[1001] = { name = "Warm Item", quality = 4, classId = 4, bindType = 2 }
	state.lootSlots[1] = { link = "|Hitem:1001|h[Warm Item]|h" }
	state.lootSlots[2] = { link = "|Hitem:1002|h[Cold Item]|h" }

	ns.db.profile.destinations = { poor = "bob", common = "bob", uncommon = "bob", rare = "bob", epic = "bob" }
	ns.db.profile.autoMasterLoot = true

	fire(ns, "LOOT_OPENED")
	checkEqual(1, #state.givenLoot, "only the cached item went out on the first pass")

	-- That hand-out fails, and the cold item's info arrives right behind it.
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	fire(ns, "UI_ERROR_MESSAGE", bagsFullId)
	state.itemNames[1002] = { name = "Cold Item", quality = 4, classId = 4, bindType = 2 }

	Fake.advance(env, 0.2)
	checkEqual(2, #state.givenLoot, "the retry ticker still delivered the item that was only cold")
end)

test("the retry ticker keeps waiting on an item whose info arrives late", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
	state.masterLootCandidates = { "Bob" }
	state.itemNames = {}
	state.lootSlots = { { link = "|Hitem:1002|h[Cold Item]|h" } }
	ns.db.profile.destinations = { poor = "bob", common = "bob", uncommon = "bob", rare = "bob", epic = "bob" }
	ns.db.profile.autoMasterLoot = true

	fire(ns, "LOOT_OPENED")
	for _ = 1, 4 do
		Fake.advance(env, 0.1)
	end
	checkEqual(0, #state.givenLoot, "nothing goes out while the item info is still cold")

	state.itemNames[1002] = { name = "Cold Item", quality = 4, classId = 4, bindType = 2 }
	Fake.advance(env, 0.1)
	checkEqual(1, #state.givenLoot, "the item went out on the fifth tick, past the quiet-tick count")
end)

test("a slot below the loot threshold is never handed out", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
	state.masterLootCandidates = { "Bob" }
	state.itemNames = { [1003] = { name = "Plain Item", quality = 1, classId = 4, bindType = 2 } }
	state.lootSlots = { { link = "|Hitem:1003|h[Plain Item]|h" } }
	ns.db.profile.destinations = { poor = "bob", common = "bob", uncommon = "bob", rare = "bob", epic = "bob" }
	ns.db.profile.autoMasterLoot = true

	fire(ns, "LOOT_OPENED")
	for _ = 1, 5 do
		Fake.advance(env, 0.1)
	end
	checkEqual(0, #state.givenLoot, "a Common item under an Uncommon threshold stays in the loot window")
end)

test("a silent failure is reported when the slot still holds the item", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 1)
	env.__state.chat = {}

	-- No LOOT_SLOT_CLEARED, no error: the fallback fires first and only then arms the batched report.
	Fake.advance(env, 2)
	Fake.advance(env, 1)

	check(chatContaining(env, "Test Item 1") ~= nil, "the stuck hand-out was reported")
end)

test("a silent success stays quiet", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 1)
	env.__state.chat = {}

	-- Slot emptied, so the fallback must not treat it as a failure.
	fire(ns, "LOOT_SLOT_CLEARED", 1)
	env.__state.lootSlots[1] = nil
	env.__state.chat = {}
	Fake.advance(env, 2)

	checkEqual(0, chatCount(env), "nothing reported after a confirmed hand-out")
end)

test("closing the window flushes a manual hand-out", function()
	local ns, env = loadAddon()
	openMasterLootSession(ns, env, 1)
	env.__state.chat = {}

	-- The master looter hands the item out from the candidate dropdown: no automated flag.
	env.GiveMasterLoot(1, 1)
	fire(ns, "LOOT_CLOSED")

	check(chatContaining(env, "Test Item 1") ~= nil, "manual hand-out still announced")
end)

-- A failure still posts: an item stuck on the corpse is news the group needs either way.
test("with manual announcements off, a hand-out by hand posts nothing and a failure still does", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
	state.masterLootCandidates = { "Hippobob" }
	state.itemNames = {
		[1001] = { name = "Quiet Item", quality = 4, classId = 4, bindType = 2 },
		[1002] = { name = "Stuck Item", quality = 4, classId = 4, bindType = 2 },
		[1003] = { name = "Loud Item", quality = 4, classId = 4, bindType = 2 },
	}
	state.lootSlots = {
		{ link = "|Hitem:1001|h[Quiet Item]|h" },
		{ link = "|Hitem:1002|h[Stuck Item]|h" },
		{ link = "|Hitem:1003|h[Loud Item]|h" },
	}
	ns.db.profile.autoMasterLoot = false
	check(ns.db.profile.announceMasterLootManual, "manual hand-outs are announced out of the box")
	ns.db.profile.announceMasterLootManual = false
	fire(ns, "LOOT_OPENED")
	state.chat = {}

	env.GiveMasterLoot(1, 1)
	fire(ns, "LOOT_SLOT_CLEARED", 1)
	checkEqual(0, chatCount(env), "the hand-out that went through posts nothing")

	env.GiveMasterLoot(2, 1)
	fire(ns, "UI_ERROR_MESSAGE", registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL"))
	Fake.advance(env, 1)
	check(chatContaining(env, "Stuck Item") ~= nil, "the one that failed is still reported")

	ns.db.profile.announceMasterLootManual = true
	state.chat = {}
	env.GiveMasterLoot(3, 1)
	fire(ns, "LOOT_SLOT_CLEARED", 3)
	check(chatContaining(env, "Loud Item") ~= nil, "switched back on, the next one is announced")
end)

-- Last in Master Looter Announcements, under the automated hand-outs' example, which shows the line both post.
test("the manual hand-out toggle saves its setting", function()
	local ns = loadAddon()
	local toggle = ns.BuildAnnouncementOptions().args.manualAnnounce

	checkEqual("toggle", toggle.type, "it is a toggle")
	checkEqual(ns.L["MASTER_LOOTER_ANNOUNCE_MANUAL"], toggle.name, "named for manual hand-outs")
	toggle.set(nil, false)
	checkEqual(false, ns.db.profile.announceMasterLootManual, "it saves the setting the hook reads")
	check(not toggle.get(), "and reads it back")
end)

test("Send All Loot To reads and writes only the qualities the loot threshold reaches", function()
	local ns = loadAddon()
	local destinations = ns.db.profile.destinations
	destinations.uncommon, destinations.rare, destinations.epic = "hippobob", "hippobob", "hippobob"
	checkEqual("hippobob", ns:GetSharedDestination(), "three shown rows agreeing read as one player")
	checkEqual("hippobob", ns:GetSharedDestinationChoice(), "and the dropdown shows them")

	ns:SetAllDestinations("self")
	checkEqual(nil, destinations.poor, "Send All leaves Poor, below the threshold, alone")
	checkEqual(nil, destinations.common, "and Common")
	checkEqual("self", destinations.uncommon, "while every shown row takes the pick")

	ns:SetAllDestinations(ns.DESTINATION_LOOT_WINDOW)
	checkEqual(nil, destinations.epic, "Loot Window still clears every row")
end)

test("switching the destination back to yourself is announced", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	ns.db.profile.announceDestinations = true

	ns:SetAllDestinations("hippobob")
	check(chatContaining(env, "Hippobob") ~= nil, "handing loot to someone else announced")

	env.__state.chat = {}
	ns:SetAllDestinations("self")

	local message = chatContaining(env, "Tester")
	check(message ~= nil, "switching back to yourself announced by name")
	check(chatContaining(env, "Self") == nil, "did not announce the literal 'Self'")
	-- Bare character name: no realm suffix in chat.
	check(chatContaining(env, "-TestRealm") == nil, "no realm suffix in the announcement")
end)

-- An unset quality reads as Loot Window; Send All Loot To on it clears every quality, saying nothing.
test("Loot Window sends a quality back to the loot window", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = "Aero"
	ns.db.profile.autoMasterLoot = true
	ns.db.profile.announceDestinations = true
	local args = ns.BuildMasterLooterOptions().args
	local epic = args.destinationRow_epic.args.cell2

	checkEqual(ns.DESTINATION_LOOT_WINDOW, ns:GetGroupMemberSorting()[1], "Loot Window leads every dropdown")
	checkEqual("self", ns:GetGroupMemberSorting()[2], "then Self")
	checkEqual(
		ns.L["MASTER_LOOTER_DESTINATION_LOOT_WINDOW"],
		ns:GetGroupMemberNames()[ns.DESTINATION_LOOT_WINDOW],
		"reading Loot Window"
	)
	checkEqual(ns.DESTINATION_LOOT_WINDOW, epic.get(), "an unset quality reads Loot Window")
	checkEqual(ns.DESTINATION_LOOT_WINDOW, args.sendAll.args.cell2.get(), "and so does Send All Loot To")

	epic.set(nil, "aero")
	checkEqual("aero", ns.db.profile.destinations.epic, "picking a player saves them")
	state.chat = {}
	epic.set(nil, ns.DESTINATION_LOOT_WINDOW)
	checkEqual(nil, ns.db.profile.destinations.epic, "Loot Window clears the quality")
	checkEqual(0, #state.chat, "and says nothing")

	ns:SetAllDestinations("aero")
	state.chat = {}
	args.sendAll.args.cell2.set(nil, ns.DESTINATION_LOOT_WINDOW)
	checkEqual(nil, next(ns.db.profile.destinations), "Send All Loot To on Loot Window clears every quality")
	checkEqual(0, #state.chat, "quietly")
end)

local function quickRow(ns, label)
	for index, entry in ipairs(ns.BuildQuickSettingsEntries()) do
		if entry.left == label then
			return entry, index
		end
	end
end

test("Quick Settings carries the automation switch, and Send All Loot To leaves with it", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.inGroup = true
	state.lootMethod = 2
	ns.db.profile.autoMasterLoot = true
	local switch, switchAt = quickRow(ns, L["TAB_MASTER_LOOTER"])
	local _, announceAt = quickRow(ns, L["QUICK_SETTINGS_DESTINATION_ANNOUNCEMENTS"])
	local sendAll, sendAllAt = quickRow(ns, L["MASTER_LOOTER_SEND_ALL"])
	checkEqual("toggle", switch and switch.kind, "the automation switch")
	check(switchAt < announceAt and announceAt < sendAllAt, "then Destination Announcements, then Send All Loot To")
	check(not sendAll.disabled, "Send All Loot To is live while it is on")
	switch.onClick()
	checkEqual(false, ns.db.profile.autoMasterLoot, "the switch turns it off")
	checkEqual(nil, (quickRow(ns, L["MASTER_LOOTER_SEND_ALL"])), "and Send All Loot To leaves")
	quickRow(ns, L["TAB_MASTER_LOOTER"]).onClick()
	check(quickRow(ns, L["MASTER_LOOTER_SEND_ALL"]) ~= nil, "back on, it returns")
end)

--[[
    One Classic-style bag window with one button, painted through the
    ContainerFrame_Update hook, holding a tradable epic. The tint is a texture
    that keeps its last color and whether it shows.
]]
local function tintedBagButton(ns, env, beforePaint)
	local state = env.__state
	env.GetServerTime = function()
		return state.now or 0
	end
	env.ContainerFrame_Update = function() end
	state.itemNames[4200] = { name = "Raid Sword", quality = 4, classId = 2, bindType = 1 }
	state.bags[0] = { [1] = { itemId = 4200, link = "|Hitem:4200|h[Raid Sword]|h" } }
	ns.GetBagSlotTradeSeconds = function()
		return 60
	end
	local tint = {}
	function tint:SetAllPoints() end
	function tint:SetColorTexture(r, g, b, a)
		self.color = { r, g, b, a }
	end
	function tint:Show()
		self.shown = true
	end
	function tint:Hide()
		self.shown = false
	end
	local button = { tint = tint, paints = 0 }
	function button:GetName()
		return "TestBagItem1"
	end
	function button:GetID()
		return 1
	end
	function button:CreateTexture()
		return tint
	end
	env.TestBagItem1 = button
	local frame = { size = 1 }
	function frame:GetID()
		return 0
	end
	function frame:GetName()
		return "TestBag"
	end
	fire(ns, "PLAYER_LOGIN")
	if beforePaint then
		beforePaint()
	end
	state.hooks.ContainerFrame_Update(frame)
	return button
end

-- The switch takes the whole line; Tint Color sits under it, its silver caption beside the swatch.
test("Tint Color sits on its own row under Enable Tradable Gear Tint", function()
	local ns = loadAddon()
	local L = ns.L
	local args = ns.BuildMasterLooterOptions().args
	local toggle, row = args.tradableTintRow, args.tradableTintColorRow
	checkEqual("toggle", toggle.type, "the switch")
	checkEqual("full", toggle.width, "on a line of its own")
	check(toggle.order < row.order, "Tint Color right under it")
	local caption, swatch
	for _, cell in pairs(row.args) do
		if cell.type == "color" then
			swatch = cell
		elseif cell.name and cell.name ~= " " then
			caption = cell
		end
	end
	checkEqual(ns.OptionsKit.SubLabel(L["TRADABLE_TINT_COLOR"]), caption and caption.name, "a silver caption")
	checkEqual("", swatch and swatch.name, "and the swatch alone beside it")
	checkEqual(ns.OptionsKit.CONTROL_WIDTH, swatch.width, "in the control column")
	ns.db.profile.tradableTintEnabled = false
	checkEqual(true, row.hidden(), "gone while the tint is off")
end)

test("an open bag painted with the tint off is tinted when the tint turns on", function()
	local ns, env = loadAddon()
	local button = tintedBagButton(ns, env, function()
		ns.db.profile.tradableTintEnabled = false
	end)
	check(not button.tint.shown, "nothing is tinted while the tint is off")

	ns.db.profile.tradableTintEnabled = true
	ns:RefreshTradableTints()
	check(button.tint.shown, "the open bag's tradable epic is tinted without a bag change")
end)

test("a profile change repaints the bag tints at once", function()
	local ns, env = loadAddon()
	local button = tintedBagButton(ns, env)
	check(button.tint.shown, "the tradable epic is tinted")

	ns.db.profile.tradableTintColor = { r = 0, g = 1, b = 0, a = 1 }
	ns:ApplyProfile()
	checkEqual(1, button.tint.color[2], "the new profile's color is on without a bag change")

	ns.db.profile.tradableTintEnabled = false
	ns:ApplyProfile()
	check(not button.tint.shown, "and a profile with the tint off clears it")
end)

test("a trade clock that runs out repaints once, not on every check", function()
	local ns, env = loadAddon()
	local button = tintedBagButton(ns, env)
	local paints = 0
	local setColor = button.tint.SetColorTexture
	local hide = button.tint.Hide
	button.tint.SetColorTexture = function(self, ...)
		paints = paints + 1
		setColor(self, ...)
	end
	button.tint.Hide = function(self)
		paints = paints + 1
		hide(self)
	end

	Fake.advance(env, 61)
	check(not button.tint.shown, "the tint leaves when the clock runs out")
	local afterExpiry = paints
	for _ = 1, 4 do
		Fake.advance(env, ns.TRADABLE_TINT_CHECK_SECONDS)
	end
	checkEqual(afterExpiry, paints, "later checks leave the button alone")
end)

test("on WoW Forever, Master Loot names the leader by the whole name", function()
	local ns, env = loadAddon()
	ns.FLAVOR = "Camelot"
	env.__state.inGroup = true
	env.__state.unitRealms = { player = "Bramblefoot" }

	ns:SafeSetLootMethod("master")
	checkEqual(
		"Tester Bramblefoot",
		env.__state.setLootMethodCalls[1].masterLooter,
		"First Last, as the loot system knows it"
	)
end)

test("changing the loot method reaches the modern API", function()
	local ns, env = loadAddon()
	env.__state.inGroup = true

	ns:SafeSetLootMethod("master")
	checkEqual(1, #env.__state.setLootMethodCalls, "the setter was actually called")
	checkEqual(2, env.__state.setLootMethodCalls[1].method, "master loot mapped to its numeric enum")
	check(env.__state.setLootMethodCalls[1].masterLooter ~= nil, "master looter name supplied")

	ns:SafeSetLootMethod("group")
	checkEqual(3, env.__state.setLootMethodCalls[2].method, "group loot mapped to its numeric enum")
	checkEqual("group", ns:SafeGetLootMethod(), "the numeric value reads back as a method name")
end)

test("on MoP Classic, Personal Loot reads back as itself, not as Group Loot", function()
	local ns, env = loadAddon(nil, function(env)
		env.Enum.LootMethod.Personal = 5
		env.LOOT_PERSONAL_LOOT = "Personal Loot"
	end)
	env.__state.lootMethod = 5
	checkEqual("personal", ns:SafeGetLootMethod(), "the client's Personal value keeps its own name")
	checkEqual(true, ns.IsLootThresholdIrrelevant(), "and, like Free for All, it has no threshold to show")
	local args = {}
	ns.AddLootMethodRow(args, 1)
	local function FindSelect(node)
		if type(node) ~= "table" then
			return nil
		end
		if node.type == "select" then
			return node
		end
		for _, child in pairs(node.args or {}) do
			local found = FindSelect(child)
			if found then
				return found
			end
		end
	end
	local values = FindSelect(args.lootMethod).values()
	checkEqual("Personal Loot", values and values.personal, "the dropdown lists it, so it never reads blank")
end)

test("changing the group's loot type clears the destinations", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2

	ns:SetAllDestinations("hippobob")
	checkEqual("hippobob", ns:GetSharedDestination(), "destination set")

	-- First observation records the method rather than counting as a change.
	state.lootMethod = 2
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	checkEqual("hippobob", ns:GetSharedDestination(), "login reading did not wipe the setup")

	-- Master looter reassigned, method unchanged: must not wipe either.
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	checkEqual("hippobob", ns:GetSharedDestination(), "same method left the setup alone")

	-- Group loot: the setup is over.
	state.lootMethod = 3
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	checkEqual(nil, ns:GetSharedDestination(), "loot type change cleared every tier")
end)

-- PARTY_LOOT_METHOD_CHANGED need not reach every member, so the roster event must notice a method change on its own.
test("the roster event alone clears destinations when the method changed", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = "Hippobob"
	state.lootMethod = 2

	fire(ns, "GROUP_ROSTER_UPDATE")
	ns:SetAllDestinations("hippobob")
	checkEqual("hippobob", ns:GetSharedDestination(), "destination set under master loot")

	-- Leader switches to group loot; only the roster event reaches us.
	state.lootMethod = 3
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(nil, ns:GetSharedDestination(), "roster event noticed the new method and cleared")
end)

test("leaving the group clears the destinations", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = "Hippobob"

	-- Join first: the handler only sees a departure against a remembered arrival.
	fire(ns, "GROUP_ROSTER_UPDATE")
	ns:SetAllDestinations("hippobob")
	checkEqual("hippobob", ns:GetSharedDestination(), "destination set while grouped")

	state.inGroup = false
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(nil, ns:GetSharedDestination(), "dropping group cleared every tier")
end)

--[[
    Both windows build these rows from the same builders, so the rows are
    checked on the pop-up and the panel is checked for agreement rather than
    re-asserted case by case.
]]
test("Quick Settings reads as a window: its title, its two groups, and whose loot settings they are", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 3
	state.lootMethod = 2
	state.leaderUnit = "player"
	state.unitNames.party1 = "Zed"
	state.unitNames.party2 = "Abe"
	ns.db.profile.autoMasterLoot = true
	local entries = ns.BuildQuickSettingsEntries()
	checkEqual(ns.MenuKit.WindowTitle(L["QUICK_SETTINGS_TITLE"]), entries[1].left, "titled Quick Settings // GogoLoot")
	checkEqual(L["QUICK_SETTINGS_MASTER_LOOTING"], entries[2].left, "Master Looting heads the first group")
	checkEqual("section", entries[2].kind, "in gold")
	local heading, at = quickRow(ns, L["QUICK_SETTINGS_GROUP_LOOT"])
	checkEqual("section", heading and heading.kind, "Group Loot heads the second")
	checkEqual("note", entries[at + 1].kind, "with a gray note under it")
	checkEqual(
		L["MASTER_LOOTER_CURRENT_LOOT_CONTROLLED_BY"]:format(ns:GetGroupLeaderName()),
		entries[at + 1].left,
		"naming whose settings they are"
	)

	local flyout = ns.BuildQuickSettingsFlyout("sendAll")
	checkEqual(L["MASTER_LOOTER_DESTINATION_LOOT_WINDOW"], flyout[1].left, "its flyout lists Loot Window first")
	checkEqual(L["MASTER_LOOTER_DESTINATION_SELF"], flyout[2].left, "then Self")
	check(
		flyout[3].left:find("Abe", 1, true) ~= nil and flyout[4].left:find("Zed", 1, true) ~= nil,
		"then the group A to Z"
	)
end)

test("Quick Settings opens in the center, a pick keeps it open, and Escape or its close button shuts it", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.leaderUnit = "player"
	ns.db.profile.autoMasterLoot = true
	ns:ShowMasterLooterPopup()
	check(ns.IsMasterLooterPopupShown(), "it opens")
	local named = false
	for _, name in ipairs(env.UISpecialFrames) do
		named = named or name == "GogoLootQuickSettings"
	end
	check(named, "named for Escape")

	ns.BuildQuickSettingsFlyout("sendAll")[2].onClick()
	checkEqual("self", ns:GetSharedDestinationChoice(), "a pick sets every quality")
	check(ns.IsMasterLooterPopupShown(), "and leaves the window open")

	local frame, handle, close
	for _, created in ipairs(state.createdFrames) do
		if rawget(created, "frameName") == "GogoLootQuickSettings" then
			frame = created
		end
	end
	for _, created in ipairs(state.createdFrames) do
		if rawget(created, "parent") == frame and frame then
			if created.scripts.OnDragStop then
				handle = created
			elseif created.scripts.OnClick and rawget(created, "highlight") == nil then
				close = created
			end
		end
	end
	frame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 40, -50)
	handle.scripts.OnDragStop()
	checkEqual(nil, ns.db.profile.quickSettingsPosition, "dragging its title saves nothing")

	close.scripts.OnClick()
	check(not ns.IsMasterLooterPopupShown(), "the close button shuts it")
	ns:ShowMasterLooterPopup()
	checkEqual("CENTER", frame.lastPoint[1], "and it opens again in the center")
	checkEqual(0, frame.lastPoint[4], "not where it was dragged")
end)

test("the loot threshold row hides under free for all", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.leaderUnit = "player"
	local panelArgs = ns.BuildMasterLooterOptions().args
	local function threshold()
		return quickRow(ns, env.LOOT_THRESHOLD)
	end

	state.lootMethod = 2 -- Master loot.
	check(threshold() ~= nil, "threshold shown under master loot")
	state.lootMethod = 3 -- Group loot: the threshold still decides what rolls.
	check(threshold() ~= nil, "threshold shown under group loot")
	state.lootMethod = 4 -- Need before greed: quality still decides what rolls.
	check(threshold() ~= nil, "threshold shown under need before greed")
	state.lootMethod = 1 -- Round robin: whole drops in turn, quality ignored.
	check(threshold() == nil, "threshold gone under round robin")
	state.lootMethod = 0 -- Free for all.
	check(threshold() == nil, "threshold gone under free for all")
	check(quickRow(ns, env.LOOT_METHOD) ~= nil, "the loot method itself stays")

	check(evaluate(panelArgs.lootThreshold.hidden), "the options panel hides it on the same terms")
	check(evaluate(panelArgs.spacerAfterLootType.hidden), "and hides its spacer too")
end)

-- The destination is GogoLoot's own setting, so it stays usable by non-leaders.
test("the loot method and threshold are greyed out for non-leaders", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.unitNames.party1 = "Hippobob"
	ns.db.profile.autoMasterLoot = true
	local panelArgs = ns.BuildMasterLooterOptions().args
	local function disabled(label)
		return (quickRow(ns, label)).disabled
	end

	state.leaderUnit = "party1"
	checkEqual(true, disabled(env.LOOT_METHOD), "loot method greyed out for a member")
	checkEqual(true, disabled(env.LOOT_THRESHOLD), "loot threshold greyed out for a member")
	check(not disabled(L["MASTER_LOOTER_SEND_ALL"]), "the destination stays usable")
	check(evaluate(panelArgs.lootMethod.args.cell2.disabled), "the options panel greys the method out too")
	check(evaluate(panelArgs.lootThreshold.args.cell2.disabled), "and the threshold")

	state.leaderUnit = "player"
	checkEqual(false, disabled(env.LOOT_METHOD), "the leader can change the method")
	checkEqual(false, disabled(env.LOOT_THRESHOLD), "and the threshold")

	-- Solo there is no group to set a method for, so both stay greyed.
	state.inGroup = false
	checkEqual(true, disabled(env.LOOT_METHOD), "greyed out again once solo")
	checkEqual(true, disabled(env.LOOT_THRESHOLD), "threshold greyed out once solo")
end)

--[[
    The pop-up carries the switch because it is the window a player most wants
    to turn it off from. One row builder keeps both surfaces in step.
]]
test("Quick Settings' Options line carries the pop-up switch, then GogoLoot Options", function()
	local ns, env = loadAddon()
	local L = ns.L
	local panelToggle = ns.BuildMasterLooterOptions().args.masterLooterPopup
	local entries = ns.BuildQuickSettingsEntries()
	local line = entries[#entries]
	checkEqual(env.OPTIONS, line.left, "the Options line closes the window")
	checkEqual("options", line.submenu, "and opens its flyout")

	local flyout = ns.BuildQuickSettingsFlyout("options")
	checkEqual(L["QUICK_SETTINGS_POPUP"], flyout[1].left, "the pop-up switch first")
	checkEqual("toggle", flyout[1].kind, "as a switch")
	checkEqual("separator", flyout[3].kind, "then a separator")
	checkEqual(L["MENU_OPTIONS"], flyout[4].left, "then GogoLoot Options")

	ns.db.profile.masterLooterPopup = true
	checkEqual(true, flyout[1].on, "it reads the live setting")
	flyout[1].onClick()
	checkEqual(false, ns.db.profile.masterLooterPopup, "and writes it")
	check(not panelToggle.get(), "which the panel's copy reads back immediately")
end)

-- The destination only means anything under master loot.
test("send all loot to shows only while the method is master loot", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.leaderUnit = "player"
	ns.db.profile.autoMasterLoot = true
	local function shown()
		return quickRow(ns, L["MASTER_LOOTER_SEND_ALL"]) ~= nil
	end

	state.lootMethod = 2
	check(shown(), "on show under master loot")
	state.lootMethod = 3
	check(not shown(), "gone under group loot")
	state.lootMethod = 0
	check(not shown(), "gone under free for all")
	state.lootMethod = 2
	ns.db.profile.autoMasterLoot = false
	check(not shown(), "gone under master loot while automation is off")
	ns.db.profile.autoMasterLoot = true

	-- The Master Looter panel keeps its row on show whatever the method, while automation is on.
	local panelArgs = ns.BuildMasterLooterOptions().args
	check(not evaluate(panelArgs.sendAll.hidden), "the Master Looter panel keeps its row on show")
end)

--[[
    The on/off choices and Loot Destinations do nothing while automation is off
    (ns:WillAutoMasterLoot returns false), so they hide. Group Loot Settings
    stays: the pop-up opens on becoming Master Looter either way.
]]
test("the master looter panel hides what tunes the automation, and keeps the group's settings", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.leaderUnit = "player"
	state.lootMethod = 2
	local args = ns.BuildMasterLooterOptions().args

	local alwaysShown = {
		autoDesc = true,
		spacerAfterAutoDesc = true,
		autoMasterLoot = true,
		spacerBeforeCurrentLoot = true,
		currentLootHeader = true,
		spacerAfterCurrentLootHeader = true,
		leaderNote = true,
		spacerAfterLeaderNote = true,
		lootMethodLabel = true,
		lootMethod = true,
		spacerAfterLootType = true,
		lootThresholdLabel = true,
		lootThreshold = true,
		spacerBeforePopupToggle = true,
		masterLooterPopup = true,
		-- Tradable Gear Tint answers to its own switch, not the automation's.
		spacerBeforeTradableTint = true,
		tradableTintHeader = true,
		spacerAfterTradableTintHeader = true,
		tradableTintDesc = true,
		spacerAfterTradableTintDesc = true,
		tradableTintRow = true,
		tradableTintColorRow = true,
	}

	ns.db.profile.autoMasterLoot = false
	for key, entry in pairs(args) do
		if alwaysShown[key] then
			check(not evaluate(entry.hidden), key .. " stays on show while automated master looting is off")
		else
			check(evaluate(entry.hidden), key .. " hides while automated master looting is off")
		end
	end

	ns.db.profile.autoMasterLoot = true
	for _, key in ipairs({
		"outsideInstancesRow",
		"questItemsRow",
		"destinationsHeader",
		"sendAll",
		"destinationRow_epic",
	}) do
		check(not evaluate(args[key].hidden), key .. " comes back once it is on")
	end
end)

-- Turning the master switch back on must not show a row hidden for its own reason.
test("the master switch is an extra reason to hide, not a replacement", function()
	local ns, env = loadAddon()
	local state = env.__state
	local args = ns.BuildMasterLooterOptions().args

	ns.db.profile.autoMasterLoot = true

	state.lootMethod = 0 -- Free for All: no threshold to apply.
	check(evaluate(args.lootThreshold.hidden), "the threshold row keeps its own reason to hide")

	state.lootMethod = 2
	check(not evaluate(args.lootThreshold.hidden), "and shows once that reason is gone")

	check(evaluate(args.destinationRow_poor.hidden), "a quality below the loot threshold stays hidden")
end)

-- Hidden behind its parent's switch, a child panel would open onto a blank page.
test("child panels stay usable while their parent's switch is off, and say it is off", function()
	local ns = loadAddon()
	local L = ns.L
	ns.db.profile.autoMasterLoot = false
	ns.db.profile.autoGreed = false
	ns.db.profile.autoOpen = false

	local children = {
		{
			name = "the Master Looter Ignore List",
			args = ns.BuildMasterLooterIgnoreListOptions().args,
			list = "ignoreList",
			feature = "TAB_MASTER_LOOTER",
			switch = "autoMasterLoot",
		},
		{
			name = "Item Overrides",
			args = ns.BuildItemOverridesOptions().args,
			list = "itemOverrides",
			feature = "TAB_AUTOMATED_ROLLS",
			switch = "autoGreed",
		},
		{
			name = "the Openables List",
			args = ns.BuildOpenableItemsOptions().args,
			list = "itemList",
			feature = "TAB_AUTOMATED_OPENING",
			switch = "autoOpen",
		},
	}
	for _, child in ipairs(children) do
		local args = child.args
		check(not evaluate(args[child.list].hidden), child.name .. " still shows its list")
		check(not evaluate(args.featureOffNote.hidden), child.name .. " says its feature is off")
		local noteName = args.featureOffNote.name
		if type(noteName) == "function" then
			noteName = noteName()
		end
		local feature = L[child.feature]
		checkEqual(
			ns.GetColor("HELP")
				.. L["OPTIONS_FEATURE_OFF_STATUS"]:format(ns.GetColor("TITLE") .. feature .. "|r", feature)
				.. "|r",
			noteName,
			child.name .. ", in silver, naming the feature in gold and the page its switch is on"
		)
		check(args.spacerAfterDesc.order < args.featureOffNote.order, child.name .. ": under the description")
		check(args.featureOffNote.order < args[child.list].order, child.name .. ": above the list")

		ns.db.profile[child.switch] = true
		check(evaluate(args.featureOffNote.hidden), child.name .. " drops the line once the feature is on")
		check(evaluate(args.spacerAfterFeatureOffNote.hidden), child.name .. " and its spacer with it")
	end
end)

--[[
    AceConfig pins a checkbox at its widget's left edge, so padding the caption
    would move the words and leave the box under its parent's. The row wrapper
    keeps the pair on one line.
]]
test("sub-options are indented by a leading cell, not by padded captions", function()
	local ns = loadAddon()
	local masterLooterArgs = ns.BuildMasterLooterOptions().args
	local rollArgs = ns.BuildAutomatedRollOptions().args
	local announcementArgs = ns.BuildAnnouncementOptions().args

	for _, entry in ipairs({
		{ masterLooterArgs, "outsideInstancesRow" },
		{ masterLooterArgs, "questItemsRow" },
		{ masterLooterArgs, "destinationRow_epic" },
		{ rollArgs, "qualityRowParty" },
		{ announcementArgs, "tradeOutputRow" },
		{ announcementArgs, "tradeExampleRow" },
		{ announcementArgs, "destinationExampleRow" },
		{ announcementArgs, "autoExampleRow" },
		{ announcementArgs, "manualExampleRow" },
		{ ns.BuildAutomatedOpeningOptions().args, "outsideInstancesRow" },
		{ ns.BuildAutomatedOpeningOptions().args, "soloOnlyRow" },
		{ ns.BuildOpenableItemsOptions().args, "ignoreNotificationsExampleRow" },
		{ ns.BuildLockboxOptions().args, "notificationsExampleRow" },
	}) do
		local key = entry[2]
		local row = entry[1][key]
		-- An Example is the kit's: its label on a line of its own, its lines a sub-row under it.
		if key:find("ExampleRow$") then
			check(row.args.label.name():find(ns.L["SAMPLE_EXAMPLE"], 1, true) ~= nil, key .. " is labeled Example")
			row = row.args.lines
		end
		checkEqual("group", row.type, key .. " is a row wrapper")
		check(row.inline, key .. " renders as a bare SimpleGroup, so it takes a line of its own")
		checkEqual("", row.name, key .. " draws no title")
		checkEqual(ns.OPTIONS_SUB_INDENT_WIDTH, row.args.indent.width, key .. " leads with the one sub-option indent")

		-- A caption may be a function, exactly as AceConfig's `name` accepts.
		local caption = row.args.cell1.name
		if type(caption) == "function" then
			caption = caption()
		end
		check(not caption:find("^%s"), key .. " does not also pad its caption")
	end
end)

-- The quest-item caveats and the outside-instances caution ride in the toggles' desc, with no note rows.
test("the master looter sub-options explain themselves in their tooltips", function()
	local ns = loadAddon()
	local args = ns.BuildMasterLooterOptions().args

	checkEqual(
		ns.L["MASTER_LOOTER_QUEST_ITEMS_DESCRIPTION"],
		args.questItemsRow.args.cell1.desc,
		"the quest item toggle carries its whole explanation"
	)
	checkEqual(
		ns.L["MASTER_LOOTER_OUTSIDE_INSTANCES_DESCRIPTION"],
		args.outsideInstancesRow.args.cell1.desc,
		"and so does the outside-instances toggle"
	)
	for _, key in ipairs({ "outsideInstancesCaution", "questItemsNote", "questItemsCaution" }) do
		checkEqual(nil, args[key], key .. " is gone from the panel")
	end
end)

--[[
    Hiding rides on the group, not the control inside it: hiding only the label
    and dropdown would leave the tier rows' indent cells as blank lines.
]]
test("a hidden sub-row takes its indent cell with it", function()
	local ns = loadAddon()
	local row = ns.OptionsKit.SubRow(1, function()
		return true
	end, { { type = "description", name = "text", width = 1 } })

	check(evaluate(row.hidden), "the group carries the hidden check")
	check(not evaluate(row.args.indent.hidden), "the indent cell has none of its own, so it hides with the group")
	check(not evaluate(row.args.cell1.hidden), "and neither does the control")
end)

-- The fake's loot threshold is Uncommon: Epic sits above it, Poor below.
test("the quality rows follow the loot threshold, each in its own color", function()
	local ns = loadAddon()
	local args = ns.BuildMasterLooterOptions().args
	ns.db.profile.autoMasterLoot = true

	for _, entry in ipairs({ { "epic", 4, true }, { "rare", 3, true }, { "uncommon", 2, true }, { "poor", 0, false } }) do
		local row = args["destinationRow_" .. entry[1]]
		local shown = not evaluate(row.hidden)
		checkEqual(entry[3], shown, entry[1] .. " row shown only at or above the loot threshold")
		checkEqual(nil, args["spacer_destination_" .. entry[1]], entry[1] .. " sits tight, with no spacer of its own")
		check(
			row.args.cell1.name:find(ns.GetQualityColor(entry[2]), 1, true) ~= nil,
			entry[1] .. " is captioned in its own quality's color"
		)
	end
	check(args.sendAll.order < args.destinationRow_epic.order, "Send All Loot To leads the rows")
	checkEqual(nil, args.setTiersIndividually, "and no toggle collapses them")
end)

-- One picked quality is enough to drop the line: the blank rows speak for the rest.
test("a line says loot waits for you while nobody is picked", function()
	local ns = loadAddon()
	local args = ns.BuildMasterLooterOptions().args
	local note = args.noDestinationNote
	ns.db.profile.autoMasterLoot = true
	ns.db.profile.destinations = {}

	check(not evaluate(note.hidden), "shown while nobody is picked")
	checkEqual(ns.GetColor("HELP") .. ns.L["MASTER_LOOTER_NO_DESTINATIONS_NOTE"] .. "|r", note.name, "in silver")
	check(args.destinationsDesc.order < note.order and note.order < args.sendAll.order, "under the description")

	ns.db.profile.destinations.poor = "self"
	check(not evaluate(note.hidden), "a quality below the threshold doesn't count")
	ns.db.profile.destinations.rare = "self"
	check(evaluate(note.hidden), "one picked quality drops it")
	check(evaluate(args.spacerAfterNoDestinationNote.hidden), "its spacer with it")

	ns.db.profile.destinations = {}
	ns.db.profile.autoMasterLoot = false
	check(evaluate(note.hidden), "and it leaves with the switch")
end)

-- A sub-option's indent comes out of its caption, so every dropdown shares one column and right edge.
test("a sub-option dropdown keeps the panel's control column", function()
	local ns = loadAddon()
	local row = ns.BuildMasterLooterOptions().args.destinationRow_epic

	checkEqual(ns.OPTIONS_CONTROL_WIDTH, row.args.cell2.width, "a tier row keeps the shared control width")
	checkNear(
		ns.OPTIONS_LABEL_WIDTH,
		row.args.indent.width + row.args.cell1.width,
		"it spends exactly one label column on indent and caption"
	)
	checkNear(
		ns.OPTIONS_ROW_WIDTH,
		row.args.indent.width + row.args.cell1.width + row.args.cell2.width,
		"and ends on the panel's shared right edge"
	)

	-- A roll's quality row, under its roll, keeps the column too.
	local qualityRow = ns.BuildAutomatedRollOptions().args.qualityRowParty
	checkEqual(ns.OPTIONS_CONTROL_WIDTH, qualityRow.args.cell2.width, "the roll threshold keeps the control column")
	checkNear(
		ns.OPTIONS_ROW_WIDTH,
		qualityRow.args.indent.width + qualityRow.args.cell1.width + qualityRow.args.cell2.width,
		"and ends on the right edge"
	)
end)

--[[
    Top to bottom: what GogoLoot does, with who receives each quality under its
    switch, then the group's loot settings, closed by the pop-up. The opening
    block has no header: the tab's title already describes it.
]]
test("the master looter panel leads with what the add-on does", function()
	local ns = loadAddon()
	local args = ns.BuildMasterLooterOptions().args

	checkEqual(nil, args.autoHeader, "the opening block takes the panel's own title")
	checkEqual(1, args.autoDesc.order, "so the panel opens straight on its description")

	local function order(key)
		return args[key].order
	end
	check(order("autoDesc") < order("autoMasterLoot"), "description, then the master switch")
	check(order("autoMasterLoot") < order("questItemsRow"), "then its sub-options")
	check(order("questItemsRow") < order("destinationsHeader"), "then Loot Destinations")
	check(order("destinationsHeader") < order("sendAll"), "which opens on Send All Loot To")
	check(order("sendAll") < order("destinationRow_epic"), "then a row per quality")
	check(order("destinationRow_poor") < order("currentLootHeader"), "then Group Loot Settings")
	checkEqual(
		ns.GetColor("TITLE") .. ns.L["MASTER_LOOTER_CURRENT_LOOT_HEADER"] .. "|r",
		args.currentLootHeader.name,
		"under its own header"
	)
	check(order("currentLootHeader") < order("leaderNote"), "which opens on who controls it")
	check(order("leaderNote") < order("lootMethod"), "then the loot method")
	check(order("lootMethod") < order("lootThreshold"), "then the threshold")
	check(order("lootThreshold") < order("masterLooterPopup"), "and the pop-up that shows them closes it")
	checkEqual(nil, args.ignoreList, "the Ignore List lives on a child panel, not here")
end)

--[[
    A fact about whose group it is, not a complaint about a greyed control, so
    it stays up when the leader is you. Solo, a silver line says why both are
    greyed out.
]]
test("the leader note names whoever leads, the player included", function()
	local ns, env = loadAddon()
	local state = env.__state
	local args = ns.BuildMasterLooterOptions().args
	local note = args.leaderNote

	state.inGroup = false
	state.leaderUnit = nil
	checkEqual(
		ns.GetColor("HELP") .. ns.L["MASTER_LOOTER_SOLO_NOTE"] .. "|r",
		note.name(),
		"solo, it says to join a group, in silver"
	)
	check(not evaluate(args.spacerAfterLeaderNote.hidden), "with its blank line after it")

	state.inGroup = true
	state.groupMembers = 2
	state.leaderUnit = "party1"
	state.unitNames.party1 = "Hippobob"
	check(not evaluate(note.hidden), "it appears once somebody else leads")
	check(note.name():find("Hippobob", 1, true) ~= nil, "and names them")
	check(evaluate(args.lootMethod.args.cell2.disabled), "which is when the dropdowns are greyed")

	-- A party's unit ids (party1..) never include the player, so this case can resolve to no leader.
	state.leaderUnit = "player"
	state.unitNames.player = "Gogoshaman"
	check(not evaluate(note.hidden), "and stays up when the leader is you, in a party")
	check(note.name():find("Gogoshaman", 1, true) ~= nil, "naming you")
	check(not evaluate(args.spacerAfterLeaderNote.hidden), "its spacer with it")
	check(not evaluate(args.lootMethod.args.cell2.disabled), "with the dropdowns live, since you control them")

	state.inRaid = true
	state.groupMembers = 5
	state.unitNames.raid1 = "Gogoshaman"
	check(not evaluate(note.hidden), "and in a raid you lead")
	check(note.name():find("Gogoshaman", 1, true) ~= nil, "naming you there too")
end)

-- The spacers hide too, or the page would be a toggle over a column of blank lines.
test("the automated rolls panel hides everything behind its master switch", function()
	local ns = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args

	local alwaysShown = {
		description = true,
		spacerAfterDesc = true,
		autoGreed = true,
	}

	ns.db.profile.autoGreed = false
	for key, entry in pairs(args) do
		if alwaysShown[key] then
			check(not evaluate(entry.hidden), key .. " stays on show — it is the switch itself, or leads to it")
		else
			check(evaluate(entry.hidden), key .. " hides while automated rolls are off")
		end
	end

	-- With a group on Need, so the Safety Warning's Example has a warning to show, and the empty-slot option on, as it ships.
	ns.db.profile.autoGreed = true
	ns.db.profile.autoRollActionParty = ns.NEED
	ns.db.profile.rollEmptySlotsManually = true
	for key, entry in pairs(args) do
		check(not evaluate(entry.hidden), key .. " comes back once automated rolls are on")
	end
end)

-- A Manual roll has nothing for a quality to limit. No captions sit over the dropdowns.
test("each roll sits beside its context, with its quality under it until it is Manual", function()
	local ns = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args
	ns.db.profile.autoGreed = true

	for _, suffix in ipairs({ "Party", "Raid" }) do
		local rollRow = args["rollRow" .. suffix]
		local qualityRow = args["qualityRow" .. suffix]
		checkEqual(
			ns.L["ROLLS_IN_" .. string.upper(suffix)],
			rollRow.args.cell1.name,
			suffix .. ": the context captions its row"
		)
		checkEqual(ns.ROLL_OVERRIDE_LABELS, rollRow.args.cell2.values, suffix .. ": the roll sits beside it")
		checkEqual(nil, rollRow.args.indent, suffix .. ": at the panel's own level")
		check(rollRow.order < qualityRow.order, suffix .. ": its quality comes under it")
		checkEqual(
			ns.OptionsKit.SubLabel(ns.L["ROLLS_UP_TO_QUALITY"]),
			qualityRow.args.cell1.name,
			suffix .. ": captioned Up to Quality, in silver"
		)

		ns.db.profile["autoRollAction" .. suffix] = ns.MANUAL
		check(evaluate(qualityRow.hidden), suffix .. ": Manual takes the quality row away")
		ns.db.profile["autoRollAction" .. suffix] = ns.GREED
		check(not evaluate(qualityRow.hidden), suffix .. ": and a roll brings it back")
	end
	checkEqual(nil, args.rollColumns, "no column captions over the dropdowns")
	checkEqual(nil, args.rollReportRow, "and Report Each Roll is gone")
end)

test("the automated rolls panel has a Party and Raid Rolls and a Roll Messages section", function()
	local ns, env = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args
	local L = ns.L
	ns.db.profile.autoGreed = true

	check(
		args.partyAndRaidHeader.name:find(L["ROLLS_PARTY_AND_RAID_HEADER"], 1, true) ~= nil,
		"Party and Raid Rolls heads the rolls"
	)
	check(
		args.rollMessagesHeader.name:find(L["ROLLS_MESSAGES_HEADER"], 1, true) ~= nil,
		"Roll Messages heads the messages"
	)
	local inOrder = {
		args.autoGreed,
		args.partyAndRaidHeader,
		args.rollRowParty,
		args.rollRowRaid,
		args.rollMessagesHeader,
		args.printRolledItems,
		args.printRolledItemsExampleRow,
		args.spacerAfterPrintRolledItems,
		args.hideRollMessagesRow,
		args.winnerSummaryExampleRow,
	}
	for index = 2, #inOrder do
		check(inOrder[index - 1].order < inOrder[index].order, "row " .. index .. " comes after the one before it")
	end
	checkEqual(L["ROLLS_PRINT_ITEM"], args.printRolledItems.name, "Print Item in Chat")
	local example = args.printRolledItemsExampleRow.args.lines.args.cell1.name()
	check(
		example:find(ns.GetColor("TEXT") .. "You rolled " .. env.GREED .. " on ", 1, true) ~= nil
			and example:find(ns.GetColor("INFO") .. L["ADDON_TITLE"] .. "|r", 1, true) ~= nil,
		"its example is the printed line"
	)
end)

-- Without a break, the restore button (first in the list) reads as part of the toggle above.
test("the Item Overrides list is separated from the toggle above it", function()
	local ns = loadAddon()
	local args = ns.BuildItemOverridesOptions().args

	check(args.spacerBeforeItemOverrides ~= nil, "a break sits between the toggle and the list")
	check(args.itemOverridesEnable.order < args.spacerBeforeItemOverrides.order, "after the toggle")
	check(args.spacerBeforeItemOverrides.order < args.itemOverrides.order, "and before the list")
end)

test("Restore Defaults is gray while a list matches its defaults", function()
	local ns = loadAddon()
	local function Restore(args)
		return args.restoreRow.args.cell2
	end
	local overrides = Restore(ns.BuildItemOverridesOptions().args.itemOverrides.args)
	check(overrides.disabled(), "Global Item Overrides at its defaults: gray")
	ns.db.profile.ignoredItemsSolo[999001] = ns.MANUAL
	check(not overrides.disabled(), "an added item makes it live")

	local ignore = Restore(ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args)
	check(ignore.disabled(), "the Ignore List at its defaults: gray")

	local openables = Restore(ns.BuildOpenableItemsOptions().args.itemList.args)
	check(openables.disabled(), "the Openables List at its defaults: gray")
	ns.db.global.openingActions[999002] = ns.OPENING_OPEN
	check(not openables.disabled(), "an added container makes it live")
end)

test("the Global Item Overrides list leaves while its switch is off", function()
	local ns = loadAddon()
	local args = ns.BuildItemOverridesOptions().args
	ns.db.profile.customRollList = true
	check(not args.itemOverrides.hidden(), "shown while on")
	ns.db.profile.customRollList = false
	check(args.itemOverrides.hidden(), "hidden while off")
	check(args.spacerBeforeItemOverrides.hidden(), "with its spacer")
end)

-- The rows carrying a toggle's one setting on its line, each with the saved key its toggle reads.
local function ToggleRowsWithSetting(ns)
	local announcementArgs = ns.BuildAnnouncementOptions().args
	local lockboxArgs = ns.BuildLockboxOptions().args
	return {
		{ key = "autoAnnounceRow", row = announcementArgs.autoAnnounceRow, setting = "announceMasterLootAuto" },
		{ key = "tradeRow", row = announcementArgs.tradeRow, setting = "announceTrade" },
		{ key = "lootSoundRow", row = ns.BuildLootSoundOptions().args.lootSoundRow, setting = "lootSounds" },
		{ key = "tooltipsRow", row = lockboxArgs.tooltipsRow, setting = "lockboxTooltips" },
		{ key = "notificationsRow", row = lockboxArgs.notificationsRow, setting = "lockboxNotifications" },
	}
end

-- In the control column, uncaptioned (the toggle names it), ending where every other row does.
test("a toggle's setting rides on the toggle's own line", function()
	local ns = loadAddon()

	for _, entry in ipairs(ToggleRowsWithSetting(ns)) do
		local key, row = entry.key, entry.row
		local cells = row.args
		checkEqual("group", row.type, key .. " is a row wrapper")
		check(row.inline, key .. " takes a line of its own")
		checkEqual("", row.name, key .. " draws no title")
		checkEqual("toggle", cells.toggle.type, key .. " leads with its toggle")
		checkEqual(1, cells.toggle.order, key .. " puts the toggle first")
		checkEqual(nil, cells.below, key .. " keeps the setting on the toggle's line")
		checkEqual("", cells.control.name, key .. " leaves the setting uncaptioned")
		checkEqual(ns.OPTIONS_CONTROL_WIDTH, cells.control.width, key .. " keeps the shared control width")
		check(cells.control.order > cells.toggle.order, key .. " puts the setting after the toggle")

		-- A sound's speaker is the one cell allowed past the edge, in the margin after the setting.
		local lineWidth = 0
		for cellKey, cell in pairs(cells) do
			if cellKey ~= "preview" then
				lineWidth = lineWidth + cell.width
			end
		end
		checkNear(ns.OPTIONS_ROW_WIDTH, lineWidth, key .. " ends on the panel's shared right edge")
	end
end)

-- A sound's speaker leaves with it; the toggle and its row stay.
test("a toggle's setting leaves its line while the toggle is off", function()
	local ns = loadAddon()

	for _, entry in ipairs(ToggleRowsWithSetting(ns)) do
		local key, row = entry.key, entry.row
		ns.db.profile[entry.setting] = true
		check(not evaluate(row.args.control.hidden), key .. " shows its setting while on")

		ns.db.profile[entry.setting] = false
		check(evaluate(row.args.control.hidden), key .. " hides its setting while off")
		if row.args.preview then
			check(evaluate(row.args.preview.hidden), key .. " and the speaker after it")
		end
		check(not evaluate(row.hidden), key .. " keeps its row")
		check(not evaluate(row.args.toggle.hidden), key .. " and its toggle")
	end
end)

-- AceGUI cuts long checkbox captions short, so a caption too wide for the label column (translations run long) takes the line.
test("a caption too long to share its line sends the setting to the line below", function()
	local ns = loadAddon()
	ns.OptionsKit.ToggleWidth = function()
		return ns.OPTIONS_LABEL_WIDTH + 0.5
	end
	local cells = ns.BuildLockboxOptions().args.tooltipsRow.args

	checkEqual("full", cells.toggle.width, "the caption takes the whole line")
	checkEqual(nil, cells.control, "with nothing beside it")
	local below = cells.below
	checkEqual("group", below.type, "the line below is a group, which always starts a line of its own")
	check(below.inline, "drawn inline")
	checkEqual("", below.name, "with no title")
	checkNear(ns.OPTIONS_LABEL_WIDTH, below.args.filler.width, "a filler spans the label column")
	checkEqual(ns.OPTIONS_CONTROL_WIDTH, below.args.control.width, "so the setting lands in the control column")
	check(below.args.filler.order < below.args.control.order, "filler first")

	ns.db.profile.lockboxTooltips = false
	check(evaluate(below.hidden), "the line leaves with the toggle")
	ns.db.profile.lockboxTooltips = true
	check(not evaluate(below.hidden), "and comes back with it")

	-- A sound's speaker drops with its setting, still after it.
	local soundCells = ns.BuildLootSoundOptions().args.lootSoundRow.args
	checkEqual("full", soundCells.toggle.width, "a long sound caption takes the whole line too")
	checkEqual(nil, soundCells.preview, "with nothing beside it")
	local soundBelow = soundCells.below.args
	check(soundBelow.preview.order > soundBelow.control.order, "its speaker drops with its quality, after it")
end)

--[[
    As in Control Freak: past the row's end, in the right margin. A sound with
    no dropdown gets a blank cell in its place, so the speakers line up.
]]
test("a sound toggle's speaker sits after its dropdown and leaves with the toggle", function()
	local ns, env = loadAddon()
	local args = ns.BuildLootSoundOptions().args

	for _, key in ipairs({ "lootSoundRow", "pickPocketRow" }) do
		local cells = args[key].args
		checkEqual("execute", cells.preview.type, key .. " carries a speaker")
		check(cells.preview.image ~= nil, key .. " drawn as an icon")
		checkEqual("", cells.preview.name, key .. " with no caption of its own")
		checkEqual(
			ns.L["OPTIONS_SOUND_PREVIEW_DESCRIPTION"],
			cells.preview.desc,
			key .. " with the kit's speaker tooltip"
		)
		checkEqual(ns.OptionsKit.SPEAKER_WIDTH, cells.preview.width, key .. " sizes the speaker to its icon")
		checkEqual(ns.OPTIONS_LABEL_WIDTH, cells.toggle.width, key .. " gives its caption the label column")
		local beforeSpeaker = cells.control or cells.controlSpace
		checkEqual(ns.OPTIONS_CONTROL_WIDTH, beforeSpeaker.width, key .. " fills the control column")
		check(cells.preview.order > beforeSpeaker.order, key .. " puts the speaker after it, past the row's end")
	end
	checkEqual(nil, args.pickPocketRow.args.control, "the Pick Pocket sound has no setting of its own")
	checkEqual(" ", args.pickPocketRow.args.controlSpace.name, "so a blank cell holds its place")

	local sounds = env.__state.sounds
	args.lootSoundRow.args.preview.func()
	checkEqual("file", sounds[#sounds] and sounds[#sounds].kind, "the speaker plays the loot sound")
	checkEqual(ns.LOOT_SOUND_FILE, sounds[#sounds] and sounds[#sounds].sound, "the file the loot sound plays")
	args.pickPocketRow.args.preview.func()
	checkEqual(
		ns.SOUND_KIT_IDS.PICK_POCKET,
		sounds[#sounds] and sounds[#sounds].sound,
		"and the Pick Pocket one its own"
	)

	ns.db.profile.lootSounds = false
	ns.db.profile.pickPocketSound = false
	check(evaluate(args.lootSoundRow.args.preview.hidden), "the speaker leaves while its sound is off")
	check(evaluate(args.pickPocketRow.args.preview.hidden), "and so does Pick Pocket's")
	check(evaluate(args.pickPocketRow.args.controlSpace.hidden), "taking its blank cell along")
	ns.db.profile.lootSounds = true
	check(not evaluate(args.lootSoundRow.args.preview.hidden), "and it comes back with the toggle")
end)

-- Each keeps the saved string its feature reads, so no migration is needed.
test("the sub-toggles keep the saved strings their features read", function()
	local ns = loadAddon()
	local profile = ns.db.profile

	local cases = {
		{
			row = ns.BuildAutomatedOpeningOptions().args.outsideInstancesRow,
			caption = "AUTOMATED_OPENING_ONLY_OUTSIDE_INSTANCES",
			parent = "autoOpen",
			setting = "autoOpenWhere",
			on = "OUTSIDE_INSTANCES",
			off = "ALWAYS",
		},
		{
			row = ns.BuildAutomatedOpeningOptions().args.soloOnlyRow,
			caption = "AUTOMATED_OPENING_ONLY_SOLO",
			parent = "autoOpen",
			setting = "autoOpenGroup",
			on = "SOLO_ONLY",
			off = "ALWAYS",
		},
		{
			row = ns.BuildAutomatedOpeningOptions().args.fishingPoleRow,
			caption = "AUTOMATED_OPENING_WITH_FISHING_POLE",
			parent = "autoOpen",
			setting = "autoOpenWithFishingPole",
			on = true,
			off = false,
		},
	}

	for _, case in ipairs(cases) do
		local toggle = case.row.args.cell1
		local label = case.setting
		checkEqual(ns.OPTIONS_SUB_INDENT_WIDTH, case.row.args.indent.width, label .. " is indented under its toggle")
		checkEqual(ns.OptionsKit.SubLabel(ns.L[case.caption]), toggle.name, label .. " carries a silver caption")

		toggle.set(nil, true)
		checkEqual(case.on, profile[case.setting], label .. " saves its on string")
		check(toggle.get(), label .. " and reads it back as on")
		toggle.set(nil, false)
		checkEqual(case.off, profile[case.setting], label .. " saves its off string")
		check(not toggle.get(), label .. " and reads it back as off")

		profile[case.parent] = false
		check(evaluate(case.row.hidden), label .. " leaves the panel with its toggle")
		profile[case.parent] = true
		check(not evaluate(case.row.hidden), label .. " and comes back with it")
	end
end)

-- It writes announceTradeOutput, which the trade module and the trade window's tooltip read.
test("trade announcements pick whisper, group chat, or Me Only from a Channel dropdown", function()
	local ns = loadAddon()
	local profile = ns.db.profile
	local row = ns.BuildAnnouncementOptions().args.tradeOutputRow
	local caption, dropdown = row.args.cell1, row.args.cell2

	checkEqual(ns.OptionsKit.SubLabel(ns.L["TRADE_CHANNEL"]), caption.name, "it is captioned Channel, in silver")
	checkEqual("select", dropdown.type, "it is a dropdown")
	checkEqual(ns.OPTIONS_CONTROL_WIDTH, dropdown.width, "in the shared control column")
	checkEqual("Whisper", dropdown.values.whisper, "offering the game's own Whisper")
	checkEqual(ns.L["CHANNEL_GROUP_CHAT"], dropdown.values.group, "Group Chat")
	checkEqual(ns.L["CHANNEL_ME_ONLY"], dropdown.values.self, "and Me Only")
	checkEqual("whisper", dropdown.sorting[1], "Whisper first")
	checkEqual("self", dropdown.sorting[3], "Me Only last")

	dropdown.set(nil, "group")
	checkEqual("group", profile.announceTradeOutput, "it saves the string the trade module reads")
	checkEqual("group", dropdown.get(), "and reads it back")

	profile.announceTrade = false
	check(evaluate(row.hidden), "it leaves the panel with its toggle")
	profile.announceTrade = true
	check(not evaluate(row.hidden), "and comes back with it")
end)

-- The gaps between sections leave too, so with the switch off the panel ends at it.
test("a panel below its switch leaves with it, gaps included", function()
	-- A boss kill banner, as WoW Forever has, so every Blizzard pop-up's row is on the page.
	local ns = loadAddon(nil, function(env)
		env.BossBanner = env.CreateFrame("Frame")
		function env.BossBanner:IsEventRegistered(event)
			return self.events[event] ~= nil
		end
		env.BossBanner:RegisterEvent("ENCOUNTER_LOOT_RECEIVED")
	end)
	-- Whole Group, so Group Quality, which belongs to it, is on show with the rest.
	ns.db.profile.lootToastSource = "GROUP"

	for _, case in ipairs({
		{
			name = "Announcements",
			args = ns.BuildAnnouncementOptions().args,
			setting = "lootNotifications",
			alwaysShown = { description = true, spacerAfterDesc = true, lootNotifications = true },
		},
		{
			name = "Loot Toasts",
			args = ns.BuildLootToastOptions().args,
			setting = "lootToasts",
			alwaysShown = {
				description = true,
				spacerAfterDesc = true,
				lootToastsRow = true,
			},
			-- The section header's own gap stands in for it.
			neverShown = { spacerBefore_blizzardRollWonToggle = true },
		},
		{
			name = "Automated Opening",
			args = ns.BuildAutomatedOpeningOptions().args,
			setting = "autoOpen",
			alwaysShown = { description = true, spacerAfterDesc = true, autoOpen = true },
		},
	}) do
		ns.db.profile[case.setting] = false
		for key, entry in pairs(case.args) do
			if case.alwaysShown[key] then
				check(not evaluate(entry.hidden), case.name .. ": " .. key .. " stays on show")
			else
				check(evaluate(entry.hidden), case.name .. ": " .. key .. " leaves with the switch")
			end
		end

		ns.db.profile[case.setting] = true
		for key, entry in pairs(case.args) do
			if case.neverShown and case.neverShown[key] then
				check(evaluate(entry.hidden), case.name .. ": " .. key .. " stays away")
			else
				check(not evaluate(entry.hidden), case.name .. ": " .. key .. " comes back with it")
			end
		end
	end
end)

-- One frame per pop-up owner, listening for exactly the events given, as a client that has only some of them would.
local function withBlizzardWindows(windows)
	return function(env)
		for frameName, events in pairs(windows) do
			local frame = env.CreateFrame("Frame")
			env[frameName] = frame
			function frame:IsEventRegistered(event)
				return self.events[event] ~= nil
			end
			for _, event in ipairs(events) do
				frame:RegisterEvent(event)
			end
		end
	end
end

test(
	"Loot Toasts closes on Blizzard Windows, one gap above the first switch, only where the client has them",
	function()
		local SWITCHES = { "blizzardRollWonToggle", "blizzardLootReceivedToggle", "blizzardBossLootToggle" }
		local HEADER = { "spacerBefore_blizzardHeader", "blizzardHeader", "spacerAfter_blizzardHeader" }
		for _, case in ipairs({
			{
				name = "all three",
				windows = {
					AlertFrame = { "LOOT_ITEM_ROLL_WON", "SHOW_LOOT_TOAST" },
					BossBanner = { "ENCOUNTER_LOOT_RECEIVED" },
				},
				shown = { true, true, true },
			},
			{
				name = "all but the first",
				windows = { AlertFrame = { "SHOW_LOOT_TOAST" }, BossBanner = { "ENCOUNTER_LOOT_RECEIVED" } },
				shown = { false, true, true },
			},
			{ name = "none", windows = { AlertFrame = {}, BossBanner = {} }, shown = { false, false, false } },
		}) do
			local ns = loadAddon(nil, withBlizzardWindows(case.windows))
			ns.db.profile.lootToasts = true
			local args = ns.BuildLootToastOptions().args
			check(
				args.tooltipsToggle.order < args.positionRow.order,
				case.name .. ": Toast Position follows the tooltips"
			)
			check(args.positionRow.order < args.blizzardHeader.order, case.name .. ": and comes before the section")
			check(args.outlineRow.order < args.blizzardHeader.order, case.name .. ": which comes after the Text rows")

			local any = false
			for index, key in ipairs(SWITCHES) do
				checkEqual(case.shown[index], not evaluate(args[key].hidden), case.name .. ": " .. key)
				checkEqual(
					case.shown[index] and any,
					not evaluate(args["spacerBefore_" .. key].hidden),
					case.name .. ": a gap above " .. key .. " only when a switch sits above it"
				)
				any = any or case.shown[index]
			end
			for _, key in ipairs(HEADER) do
				checkEqual(any, not evaluate(args[key].hidden), case.name .. ": " .. key)
			end
		end
	end
)

-- It works with nothing opening, so nothing on it hides behind the Automated Opening switch.
test("Automated Opening shows the line it prints when the bags fill, after its sub-toggles", function()
	local ns = loadAddon()
	local args = ns.BuildAutomatedOpeningOptions().args
	ns.db.profile.autoOpen = true
	check(args.fishingPoleRow.order < args.pausedExampleRow.order, "after the last sub-toggle")
	local example = args.pausedExampleRow.args.lines.args.cell1.name()
	check(
		example:find(ns.L["MESSAGE_OPENING_PAUSED"]:format(ns.MIN_FREE_SLOTS), 1, true) ~= nil,
		"the paused line, with the free slots it waits for"
	)
	ns.db.profile.autoOpen = false
	checkEqual(true, args.pausedExampleRow.hidden(), "gone while Automated Opening is off")
end)

test("Lockboxes is a child panel of Automated Opening", function()
	local ns = loadAddon()
	local args = ns.BuildLockboxOptions().args

	checkEqual(ns.L["TAB_LOCKBOXES"], ns.BuildLockboxOptions().name, "titled Lockboxes")
	checkEqual(
		ns.L["LOCKBOXES_SECTION_DESCRIPTION"]:format("Rogue", "Lockpicking"),
		args.description.name,
		"with its description, in the game's own names"
	)
	check(args.description.order < args.tooltipsRow.order, "description first")
	check(args.tooltipsRow.order < args.notificationsRow.order, "then tooltips, then notifications")

	for key in pairs(ns.BuildAutomatedOpeningOptions().args) do
		check(
			not key:find("^lockbox") and key ~= "tooltipsRow",
			"the Automated Opening panel no longer carries " .. key
		)
	end

	ns.db.profile.autoOpen = false
	for key, entry in pairs(args) do
		if key ~= "notificationsExampleRow" then
			check(not evaluate(entry.hidden), key .. " stays on show with opening off")
		end
	end
	check(evaluate(args.notificationsExampleRow.hidden), "the notice's Example leaves, since nothing would print")
	ns.db.profile.autoOpen = true
	ns.db.profile.lockboxNotifications = true
	ns.db.profile.lockboxNotificationsScope = "ALL"
	check(not evaluate(args.notificationsExampleRow.hidden), "and comes back once it would")
end)

-- The tooltips still work, so their row stays as it is.
test("Lockboxes says in silver when Automated Opening is off", function()
	local ns = loadAddon()
	local L = ns.L
	local args = ns.BuildLockboxOptions().args
	local note = args.notificationsOffNote
	ns.db.profile.autoOpen = true
	check(evaluate(note.hidden), "hidden while opening is on")
	check(evaluate(args.spacerAfterNotificationsOffNote.hidden), "its spacer with it")
	ns.db.profile.autoOpen = false
	ns.db.profile.lockboxNotifications = false
	check(not evaluate(note.hidden), "shown while opening is off, whatever the notifications toggle says")
	local name = L["TAB_AUTOMATED_OPENING"]
	checkEqual(
		ns.GetColor("HELP")
			.. L["LOCKBOXES_NOTIFICATIONS_OFF_NOTE"]:format(ns.GetColor("TITLE") .. name .. "|r", name)
			.. "|r",
		note.name(),
		"in silver, the feature in gold"
	)
	check(args.description.order < note.order and note.order < args.tooltipsRow.order, "right under the description")
	check(not evaluate(args.tooltipsRow.hidden), "and Lockbox Tooltips stays")
end)

test("the Ignore notice lives on the Openables List and never hides", function()
	local ns = loadAddon()
	local args = ns.BuildOpenableItemsOptions().args
	local toggle = args.ignoreNotifications

	checkEqual("toggle", toggle.type, "it is a checkbox")
	checkEqual("full", toggle.width, "at the panel's own level, not indented")
	checkEqual(ns.L["OPENABLE_ITEMS_NOTIFICATIONS_ENABLE"], toggle.name, "Enable Ignore Notifications")
	check(toggle.order < args.itemList.order, "above the list")
	toggle.set(nil, false)
	checkEqual(false, ns.db.profile.openingIgnoreNotifications, "it writes the setting Speedy Loot and opening read")
	ns.db.profile.autoOpen = false
	check(not evaluate(toggle.hidden), "it stays on show with opening off")

	checkEqual(
		nil,
		ns.BuildAutomatedOpeningOptions().args.ignoreNotifications,
		"Automated Opening no longer carries it"
	)
end)

-- While opening is off it shows Speedy Loot's left-in-the-window notice instead, the one that still prints then.
test("the Ignore notice's example is its real printed line", function()
	local ns, env = loadAddon()
	local L = ns.L
	local args = ns.BuildOpenableItemsOptions().args
	local row = args.ignoreNotificationsExampleRow

	local container = ns.ExampleIgnoredContainer()
	checkEqual(ns.OPENING_IGNORE, ns.OPENABLE_ITEMS[container], "the container is one the data sets to Ignore")
	-- A stand-in template, so the example is seen to follow whatever the notice says.
	L["MESSAGE_ITEM_IGNORED"] = "<%s is ignored>"
	check(
		row.args.lines.args.cell1.name():find(L["LOADING_ITEM"]:format(container), 1, true) ~= nil,
		"it reads as loading until the client has the item"
	)
	env.__state.itemNames[container] = { name = "Sealed Box", quality = 1 }
	local text = row.args.lines.args.cell1.name()
	check(row.args.label.name():find(L["SAMPLE_EXAMPLE"], 1, true) ~= nil, "it reads Example, on its own line")
	check(text:find(ns.GetColor("INFO") .. L["ADDON_TITLE"] .. "|r", 1, true) ~= nil, "the printed line, name first")
	check(
		text:find(ns.GetColor("TEXT") .. "<|Hitem:" .. container .. "|h[Sealed Box]|h is ignored>", 1, true) ~= nil,
		"the notice in the print's own body color, with the real link"
	)
	checkEqual(nil, text:find("UI-RaidTargetingIcon", 1, true), "with no marker, since nobody else sees it")

	check(args.ignoreNotifications.order < row.order, "it sits under its toggle")
	ns.db.profile.autoOpen = false
	check(evaluate(row.hidden), "it leaves with opening off, when the notice can't print")
	ns.db.profile.autoOpen = true
	check(not evaluate(row.hidden), "and comes back with opening on")
	ns.db.profile.openingIgnoreNotifications = false
	check(evaluate(row.hidden), "and leaves with its own toggle (Options-Kit.md → Examples)")
	ns.db.profile.openingIgnoreNotifications = true
	check(
		row.args.lines.args.cell1.name():find("[Sealed Box]|h is ignored>", 1, true) ~= nil,
		"still showing the opening notice, the only one Ignore gives"
	)
end)

-- Nothing on it hides behind the toasts' toggle.
test("Loot Sounds is a panel of its own, right after Loot Toasts", function()
	local ns = loadAddon()
	local options = ns.BuildLootSoundOptions()
	local args = options.args
	checkEqual(ns.L["TAB_LOOT_SOUNDS"], options.name, "titled Loot Sounds")
	checkEqual(
		ns.L["LOOT_SOUNDS_PANEL_DESCRIPTION"]:format("Pick Pocket"),
		args.description.name,
		"opening on its description, with the spell's own name"
	)
	checkEqual(ns.L["LOOT_SOUNDS_SWITCH"], args.lootSoundsEnabled.name, "then Enable Loot Sounds")
	checkEqual("full", args.lootSoundsEnabled.width, "on a line of its own")
	check(args.description.order < args.lootSoundsEnabled.order, "below the description")
	check(args.lootSoundsEnabled.order < args.lootSoundRow.order, "above the chime")
	check(args.lootSoundRow.order < args.pickPocketRow.order, "then the chime, then the Pick Pocket sound")
	ns.db.profile.lootToasts = false
	for key, entry in pairs(args) do
		check(not evaluate(entry.hidden), key .. " stays with the toasts off")
	end

	ns.db.profile.lootSoundsEnabled = false
	for _, key in ipairs({ "spacerAfterSwitch", "lootSoundRow", "spacerBeforePickPocket", "pickPocketRow" }) do
		check(evaluate(args[key].hidden), key .. " leaves with the master switch")
	end
	check(not evaluate(args.lootSoundsEnabled.hidden), "while the switch itself stays")
end)

-- The sounds, which only the player hears, live on the Loot Sounds panel.
test("the announcements panel opens on its switch, then trades and master loot", function()
	local ns, env = loadAddon()
	local L = ns.L
	local options = ns.BuildAnnouncementOptions()
	local args = options.args
	checkEqual("Loot Announcements", L["TAB_ANNOUNCEMENTS"], "the panel is called Loot Announcements")
	checkEqual(L["TAB_ANNOUNCEMENTS"], options.name, "and titled so")
	checkEqual("toggle", args.lootNotifications.type, "it opens on its switch")
	checkEqual("full", args.lootNotifications.width, "on a line of its own")
	checkEqual(nil, args.lootSoundRow, "the loot sound lives on the Loot Sounds panel")
	checkEqual(nil, args.pickPocketRow, "and so does the Pick Pocket sound")

	for _, section in ipairs({
		{ header = "tradeHeader", title = "TAB_TRADE_ANNOUNCEMENTS", desc = "tradeDesc", text = "TRADE_DESCRIPTION" },
		{
			header = "masterLooterHeader",
			title = "TAB_MASTER_LOOTER_ANNOUNCEMENTS",
			desc = "masterLooterDesc",
			text = "MASTER_LOOTER_ANNOUNCE_DESCRIPTION",
		},
	}) do
		checkEqual("header", args[section.header].type, section.title .. " has a header")
		check(args[section.header].name:find(L[section.title], 1, true) ~= nil, section.title .. " is titled")
		checkEqual(L[section.text], args[section.desc].name, section.title .. " has its description")
	end

	local topToBottom = {
		"lootNotifications",
		"tradeHeader",
		"tradeRow",
		"tradeOutputRow",
		"tradeExampleRow",
		"masterLooterHeader",
		"announceDestinations",
		"destinationExampleRow",
		"autoAnnounceRow",
		"autoExampleRow",
		"manualAnnounce",
	}
	for index = 2, #topToBottom do
		local above, below = topToBottom[index - 1], topToBottom[index]
		check(args[above].order < args[below].order, above .. " comes before " .. below)
	end

	local treeName
	for _, entry in ipairs(env.__state.blizOptions) do
		if entry.appName == ns.OPTIONS_REGISTRY.Announcements then
			treeName = entry.name
		end
	end
	checkEqual(L["TAB_ANNOUNCEMENTS"], treeName, "and so is its entry in the settings tree")
end)

--[[
    Filters and Loot Sounds are panels of their own. The rows sit at the panel's
    own level: no indent cell, no silver caption, the shared control column.
]]
test("the loot toasts panel opens on its switch and position buttons, then Stack and Text", function()
	local ns = loadAddon()
	local args = ns.BuildLootToastOptions().args

	checkEqual("Loot Toasts", ns.BuildLootToastOptions().name, "the panel is titled Loot Toasts")
	checkEqual("header", args.stackHeader.type, "Stack has a header")
	checkEqual("header", args.textHeader.type, "and so does Text")
	check(args.stackHeader.name:find(ns.L["LOOT_TOASTS_STACK_HEADER"], 1, true) ~= nil, "and Stack")
	check(args.textHeader.name:find(ns.L["LOOT_TOASTS_TEXT_HEADER"], 1, true) ~= nil, "and Text")
	checkEqual(ns.OPTIONS_LABEL_WIDTH, args.lootToastsRow.args.toggle.width, "the toggle shares its line")
	checkEqual("select", args.lootToastsRow.args.control.type, "with the Standard Loot Messages dropdown beside it")

	local topToBottom = {
		"lootToastsRow",
		"positionRow",
		"stackHeader",
		"maxItemsRow",
		"durationRow",
		"growthRow",
		"alignRow",
		"textHeader",
		"fontRow",
		"fontSizeRow",
		"outlineRow",
	}
	for index = 2, #topToBottom do
		local above, below = topToBottom[index - 1], topToBottom[index]
		check(args[above].order < args[below].order, above .. " comes before " .. below)
	end
	for _, key in ipairs({
		"sourceRow",
		"groupQualityRow",
		"alwaysShowCaption",
		"alwaysShowGrid",
		"displayHeader",
		"bagCountToggle",
		"winningRollRow",
		"lootSoundsHeader",
		"lootSoundRow",
		"pickPocketRow",
		"filtersHeader",
		"filtersCaption",
		"filterRow_ARMOR",
	}) do
		checkEqual(nil, args[key], key .. " is gone")
	end

	for _, key in ipairs({
		"maxItemsRow",
		"durationRow",
		"growthRow",
		"alignRow",
		"fontRow",
		"outlineRow",
		"fontSizeRow",
	}) do
		local cells = args[key].args
		checkEqual(nil, cells.indent, key .. " has no indent cell")
		checkEqual(ns.OPTIONS_LABEL_WIDTH, cells.cell1.width, key .. " gives its caption the label column")
		checkEqual(ns.OPTIONS_CONTROL_WIDTH, cells.cell2.width, key .. " keeps the shared control width")
		checkEqual("", cells.cell2.name, key .. " leaves its dropdown uncaptioned")
	end

	local position = args.positionRow.args
	checkEqual(nil, position.indent, "the position buttons have no indent cell either")
	checkNear(ns.OPTIONS_ROW_WIDTH, position.cell1.width + position.cell2.width, "and end on the shared right edge")
end)

--[[
    Item types in three groups: the rarity rows, the other types A to Z by the
    client's name, then GogoLoot's own three. A blank cell stands in for a
    cleared rarity row's quality dropdown, so every Group box lines up. Gem
    waits for an expansion that has it; Money has no Group box.
]]
test("every Filters row carries a Mine and a Group box, with a quality on the rarity rows", function()
	local ns = loadAddon()
	local profile = ns.db.profile
	local args = ns.BuildLootToastFilterOptions().args

	checkEqual(nil, args.filterRow_GEM, "Classic has no Gem row")
	check(args.filterRow_COMPANION_PET.order < args.filterRow_CONSUMABLE.order, "types run A to Z by name")
	check(args.filterRow_CONSUMABLE.order < args.filterRow_CONTAINER.order, "and on")
	check(args.filterRow_REAGENT.order < args.filterRow_RECIPE.order, "to the last type")

	local armor = args.filterRow_ARMOR.args
	checkEqual("Armor", armor.cell1.name, "a type row is captioned with the client's own name")
	checkEqual(ns.OPTIONS_FILTER_LABEL_WIDTH, armor.cell1.width, "in the narrow caption column")
	checkEqual(ns.L["LOOT_TOASTS_FILTER_MINE"], armor.cell2.name, "then the Mine box")
	checkEqual(ns.L["LOOT_TOASTS_FILTER_GROUP"], armor.cell5.name, "and the Group box")
	checkEqual(ns.L["LOOT_TOASTS_FILTER_MINE_RARITY_DESCRIPTION"]:format("Armor"), armor.cell2.desc, "naming the type")
	checkNear(
		ns.OPTIONS_ROW_WIDTH,
		armor.cell1.width + armor.cell2.width + armor.cell3.width + armor.cell5.width + armor.cell6.width,
		"a rarity row ends on the shared right edge"
	)
	checkNear(armor.cell3.width, armor.cell4.width, "its stand-in cell is the dropdown's width")

	-- Mine ships on at Poor+, Group at Uncommon+ for armor.
	check(armor.cell2.get(), "Mine is ticked")
	check(not evaluate(armor.cell3.hidden), "so its quality shows")
	check(evaluate(armor.cell4.hidden), "and its stand-in doesn't")
	checkEqual(0, armor.cell3.get(), "at Poor+")
	check(armor.cell5.get(), "Group is ticked for armor too")
	checkEqual(2, armor.cell6.get(), "at Uncommon+")

	armor.cell5.set(nil, false)
	checkEqual(false, profile.lootToastGroup.ARMOR, "clearing the Group box saves it")
	check(evaluate(armor.cell6.hidden), "and its quality leaves")
	check(not evaluate(armor.cell7.hidden), "with the stand-in keeping the column")
	armor.cell3.set(nil, 3)
	checkEqual(3, profile.lootToastMineQuality.ARMOR, "a quality saves to its side")

	local quest = args.filterRow_QUEST.args
	checkEqual("Quest", quest.cell1.name, "a plain type row")
	checkEqual(ns.OPTIONS_FILTER_COLUMN_WIDTH, quest.cell2.width, "its box takes the whole column")
	checkEqual(nil, quest.cell4, "and it carries no quality")
	check(quest.cell3.get(), "Group shows the group's quest items by default")
	check(not args.filterRow_CONSUMABLE.args.cell3.get(), "and not their consumables")

	checkEqual(ns.L["TAB_LOOT_TOAST_FILTERS"], ns.BuildLootToastFilterOptions().name, "the panel is titled Filters")
	checkEqual(ns.L["LOOT_TOASTS_FILTERS_CAPTION"], args.description.name, "opening on what it is for")
	profile.lootToasts = false
	check(not evaluate(args.featureOffNote.hidden), "with Loot Toasts off, a red line says so")
	check(not evaluate(args.filterRow_ARMOR.hidden), "and the rows stay to edit")
	profile.lootToasts = true
	check(evaluate(args.featureOffNote.hidden), "the line leaves once it is on")

	local money = args.filterRow_MONEY.args
	checkEqual("Money", money.cell1.name, "Money is the game's own word")
	checkEqual(nil, money.cell3, "with no Group box")
	checkEqual(ns.L["LOOT_TOASTS_FILTER_MONEY_DESCRIPTION"], money.cell2.desc, "saying why")
end)

-- Bag Count reads the player's own bags, so it has a Mine box only.
test("Bag Count and Winning Roll sit in the Filters grid, under its columns", function()
	local ns = loadAddon()
	local args = ns.BuildLootToastFilterOptions().args
	local bagCount = args.filterRow_BAG_COUNT.args
	local winningRoll = args.filterRow_WINNING_ROLL.args
	local quest = args.filterRow_QUEST.args

	checkEqual(ns.L["LOOT_TOASTS_FILTER_BAG_COUNT"], bagCount.cell1.name, "captioned Bag Count")
	checkEqual(ns.L["LOOT_TOASTS_WINNING_ROLL"], winningRoll.cell1.name, "and Winning Roll")
	checkEqual(quest.cell1.width, bagCount.cell1.width, "in the grid's caption column")
	checkEqual(quest.cell2.width, winningRoll.cell2.width, "with its Mine column")
	checkEqual(quest.cell3.width, winningRoll.cell3.width, "and its Group column")
	checkEqual(nil, bagCount.cell3, "Bag Count has no Group box")
	checkEqual(ns.L["LOOT_TOASTS_BAG_COUNT_DESCRIPTION"], bagCount.cell2.desc, "explaining itself")

	checkEqual(false, bagCount.cell2.get(), "Bag Count ships off")
	bagCount.cell2.set(nil, true)
	checkEqual(true, ns.db.profile.lootToastBagCount, "and saves the setting the toasts read")
	check(winningRoll.cell2.get() and winningRoll.cell3.get(), "both Winning Roll boxes ship ticked")
	winningRoll.cell3.set(nil, false)
	checkEqual(false, ns.db.profile.lootToastWinningRollGroup, "the Group box saves its own setting")
end)

-- A size saved between the steps still reads back.
test("Font Size is a dropdown in steps of two", function()
	local ns = loadAddon()
	local dropdown = ns.BuildLootToastOptions().args.fontSizeRow.args.cell2
	checkEqual("select", dropdown.type, "a dropdown, not a slider")
	checkEqual("8, 10, 12, 14, 16, 18, 20, 22, 24", table.concat(dropdown.sorting(), ", "), "in steps of two")
	checkEqual(16, dropdown.get(), "on 16 by default")
	ns.db.profile.lootToastFontSize = 17
	checkEqual(
		"16, 17, 18",
		table.concat(dropdown.sorting(), ", "):match("16, 17, 18"),
		"a size saved between steps is offered"
	)
	checkEqual("17", dropdown.values()[17], "and reads back")
end)

-- What an announcement posts shows under its toggle, so no tooltip repeats it.
test("the announcements controls explain themselves in their tooltips", function()
	local ns, env = loadAddon()
	local L = ns.L
	local args = ns.BuildAnnouncementOptions().args

	checkEqual(L["ANNOUNCEMENTS_ENABLE_DESCRIPTION"], args.lootNotifications.desc, "the master switch")
	checkEqual(L["MASTER_LOOTER_ANNOUNCE_DESTINATION_DESCRIPTION"], args.announceDestinations.desc, "destinations")
	checkEqual(L["MASTER_LOOTER_ANNOUNCE_AUTO_DESCRIPTION"], args.autoAnnounceRow.args.toggle.desc, "automated")
	checkEqual(
		L["MASTER_LOOTER_ANNOUNCE_AUTO_THRESHOLD_DESCRIPTION"],
		args.autoAnnounceRow.args.control.desc,
		"the automated hand-outs' threshold"
	)
	checkEqual(
		L["MASTER_LOOTER_ANNOUNCE_MANUAL_TOOLTIP"]:format(env.MASTER_LOOTER),
		args.manualAnnounce.desc,
		"manual hand-outs"
	)
	checkEqual(L["TRADE_ENABLE_DESCRIPTION"], args.tradeRow.args.toggle.desc, "trade")
	checkEqual(L["TRADE_CONDITION_DESCRIPTION"], args.tradeRow.args.control.desc, "when it posts")
	checkEqual(L["TRADE_CHANNEL_TOOLTIP"]:format(env.WHISPER), args.tradeOutputRow.args.cell2.desc, "where it posts")
	for _, key in ipairs({
		"TRADE_ENABLE_DESCRIPTION",
		"MASTER_LOOTER_ANNOUNCE_DESTINATION_DESCRIPTION",
		"MASTER_LOOTER_ANNOUNCE_AUTO_DESCRIPTION",
	}) do
		checkEqual(nil, L[key]:find(ns.TARGET_MARKER, 1, true), key .. " leaves its example to the panel")
	end
end)

--[[
    Drawn as party chat from the player's own character, so a change to a
    message shows in its example. The trade example follows where the summary
    goes: a whisper as the partner receives it, party chat, or the printed line.
]]
test("each announcement's example is its real message", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	local args = ns.BuildAnnouncementOptions().args
	local function example(key)
		return args[key].args.lines.args.cell1.name()
	end
	for quality, itemIdentifier in pairs(ns.SAMPLE_ITEM_IDS) do
		state.itemNames[itemIdentifier] = { name = "Sample " .. quality, quality = quality }
	end
	local function link(quality)
		return ("|Hitem:%d|h[Sample %d]|h"):format(ns.SAMPLE_ITEM_IDS[quality], quality)
	end
	local you = ns.GetClassColor("WARRIOR") .. "Tester|r"

	-- Stand-in templates, so the examples are seen to follow whatever the messages say.
	L["MESSAGE_DESTINATION_SET"] = "<%s holds %s>"
	L["MESSAGE_GAVE"] = "<gave %s to %s>"
	L["MESSAGE_TRADE_GAVE_RECEIVED"] = "<gave %s to %s for %s>"

	local destination = example("destinationExampleRow")
	check(destination:find("<Aero holds Epic>", 1, true) ~= nil, "the destination example runs its template")
	local handOut = example("autoExampleRow")
	check(
		handOut:find("<gave " .. link(3) .. " to Aero>", 1, true) ~= nil,
		"the hand-out example's item is the threshold's quality"
	)
	ns.db.profile.announceMasterLootAutoThreshold = 4
	check(example("autoExampleRow"):find(link(4), 1, true) ~= nil, "and follows it when it changes")
	ns.db.profile.announceTradeOutput = "group"
	local trade = example("tradeExampleRow")
	check(
		trade:find("<gave " .. link(2) .. " x2 to Aero for 5g>", 1, true) ~= nil,
		"the trade example gives two of an item for 5 gold"
	)

	for name, text in pairs({ destination = destination, trade = trade, handOut = handOut }) do
		check(
			text:find("|cffAAAAFF[Party] [" .. you .. "]: ", 1, true) ~= nil,
			name .. " is party chat from the player's own character, in party color"
		)
		check(text:find("UI-RaidTargetingIcon_4", 1, true) ~= nil, name .. " draws the marker as its icon")
		checkEqual(nil, text:find(ns.TARGET_MARKER, 1, true), name .. " rather than printing it")
		check(text:find(L["ADDON_TITLE"], 1, true) ~= nil, name .. " carries the add-on's name, as posted")
	end

	ns.db.profile.announceTradeOutput = "whisper"
	check(
		example("tradeExampleRow"):find("|cffFF80FF[" .. you .. "] whispers: ", 1, true) ~= nil,
		"a whispered summary is drawn as the whisper the partner receives"
	)

	-- Me Only prints the summary, so its example is the printed line: name first, no marker.
	L["MESSAGE_TRADE_GAVE_RECEIVED_PRINT"] = "<printed %s to %s for %s>"
	ns.db.profile.announceTradeOutput = "self"
	local printed = example("tradeExampleRow")
	check(
		printed:find(ns.GetColor("INFO") .. L["ADDON_TITLE"] .. "|r", 1, true) ~= nil,
		"the Me Only example is the printed line, name first"
	)
	check(
		printed:find("<printed " .. link(2) .. " x2 to " .. ns.GetClassColor("DRUID") .. "Aero|r", 1, true) ~= nil,
		"naming the partner in their class color"
	)
	check(
		printed:find("5" .. ns.GetMoneyColor("GOLD") .. "g|r", 1, true) ~= nil,
		"with the coin letter colored, as printed"
	)
	checkEqual(nil, printed:find("UI-RaidTargetingIcon", 1, true), "with no marker, since nobody else sees it")
end)

-- The player's recolored chat colors win over the fallbacks, and the line's color returns after every |r.
test("the Example renderers draw each form in its chat colors", function()
	local ns, env = loadAddon()
	local you = ns.GetClassColor("WARRIOR") .. "Tester|r"
	local closed = "|cff112233[Link]|r"

	local printed = ns.OptionsPrintedLine("body " .. closed .. " tail")
	checkEqual(
		1,
		printed:find(ns.GetColor("TEXT") .. ns.GetColor("INFO") .. ns.L["ADDON_TITLE"] .. "|r", 1, true),
		"printed: the print helper's line"
	)
	check(printed:find(ns.GetColor("TEXT") .. "body " .. closed, 1, true) ~= nil, "printed: the body in its color")
	check(
		printed:find(closed .. " tail", 1, true) ~= nil,
		"printed: a link closes only its own color, so the body runs on (Kit.Tint)"
	)

	env.ChatTypeInfo = { PARTY = { r = 1, g = 0, b = 0 }, WHISPER = { r = 0, g = 1, b = 0 } }
	local party = ns.OptionsKit.SentLine("PARTY", "{rt4} hi " .. closed .. " tail")
	checkEqual(1, party:find("|cffff0000[Party] [" .. you .. "]: ", 1, true), "party: the player's party color")
	check(party:find(closed .. " tail|r", 1, true) ~= nil, "party: a link closes only its own color")
	check(party:find("UI-RaidTargetingIcon_4", 1, true) ~= nil, "party: the marker as its icon")

	local whisper = ns.OptionsKit.SentLine("WHISPER", "hi")
	checkEqual(1, whisper:find("|cff00ff00[" .. you .. "] whispers: hi", 1, true), "whisper: as received")
end)

--------------------------------------------------------------------------------
-- The master looter pop-up trigger
--------------------------------------------------------------------------------

--[[
    Spies on ns:ShowMasterLooterPopup, the seam every trigger path shares: one
    open per genuine promotion, none for anything else.
]]
local function watchPopup(ns)
	local opened = { count = 0 }
	ns.ShowMasterLooterPopup = function()
		opened.count = opened.count + 1
	end
	return opened
end

--- In a group that is NOT master looting, with the pop-up enabled.
local function joinGroupWithoutMasterLoot(ns, env)
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 3
	state.lootMethod = 3
	state.masterLooterPartyIndex = nil
	ns.db.profile.masterLooterPopup = true
	fire(ns, "GROUP_ROSTER_UPDATE")
	return state
end

local function becomeMasterLooter(state)
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
end

test("being made master looter opens the pop-up", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)

	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")

	checkEqual(1, opened.count, "the window opened on the promotion")
end)

--[[
    The role can also fall to you because whoever held it left, and no
    loot-method event accompanies that — only the roster update. Narrowing the
    trigger to PARTY_LOOT_METHOD_CHANGED would drop this case silently.
]]
test("inheriting master looter when its holder leaves opens the pop-up", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)

	becomeMasterLooter(state)
	state.groupMembers = 2
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, opened.count, "the roster path still opens the window")
end)

--[[
    A loading screen re-syncs the party's loot state: the method reads as the
    default for a moment, then master loot again, both on GROUP_ROSTER_UPDATE,
    which fires freely throughout.
]]
test("changing zones never opens the pop-up", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)
	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	checkEqual(1, opened.count, "opened once on the genuine promotion")

	fire(ns, "PLAYER_ENTERING_WORLD")
	state.lootMethod = 3
	state.masterLooterPartyIndex = nil
	fire(ns, "GROUP_ROSTER_UPDATE")
	becomeMasterLooter(state)
	fire(ns, "GROUP_ROSTER_UPDATE")
	Fake.advance(env, 5)
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, opened.count, "still once — the zone change opened nothing")
end)

test("crossing a zone border without a loading screen opens nothing either", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)
	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")

	fire(ns, "ZONE_CHANGED_NEW_AREA")
	state.lootMethod = 3
	state.masterLooterPartyIndex = nil
	fire(ns, "GROUP_ROSTER_UPDATE")
	becomeMasterLooter(state)
	fire(ns, "GROUP_ROSTER_UPDATE")
	Fake.advance(env, 5)
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, opened.count, "no second window from the border crossing")
end)

-- The settle window freezes the tracked state, so the first reading afterwards compares against the pre-loading-screen state.
test("a promotion that lands mid-loading-screen opens the window once it settles", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)

	fire(ns, "PLAYER_ENTERING_WORLD")
	becomeMasterLooter(state)
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual(0, opened.count, "nothing while the zone change is settling")

	Fake.advance(env, 5)
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, opened.count, "the window opens a beat late rather than never")
end)

test("a promotion inside the settle window opens the window when it closes, with no later roster event", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)

	fire(ns, "ZONE_CHANGED_NEW_AREA")
	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	checkEqual(0, opened.count, "nothing while the border crossing settles")

	Fake.advance(env, 5)

	checkEqual(1, opened.count, "the window opens as the settle window closes")
end)

test("a method change inside the settle window clears destinations when it closes", function()
	local ns, env = loadAddon()
	watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)
	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	ns:SetAllDestinations("hippobob")

	fire(ns, "ZONE_CHANGED_NEW_AREA")
	state.lootMethod = 3
	state.masterLooterPartyIndex = nil
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	checkEqual("hippobob", ns:GetSharedDestination(), "the setup is untouched while it settles")

	Fake.advance(env, 5)

	checkEqual(nil, ns:GetSharedDestination(), "the change to group loot clears it when the window closes")
end)

--[[
    Login and /reload are loading screens too, and are the two the pop-up is
    meant to answer from a standing start. PLAYER_ENTERING_WORLD's own arguments
    are what tell them apart from a zone change.
]]
test("logging in or reloading already master looter still opens the pop-up", function()
	for _, entry in ipairs({
		{ label = "login", isInitialLogin = true, isReloadingUi = false },
		{ label = "reload", isInitialLogin = false, isReloadingUi = true },
	}) do
		local ns, env = loadAddon()
		local opened = watchPopup(ns)
		local state = env.__state
		state.inGroup = true
		state.groupMembers = 3
		ns.db.profile.masterLooterPopup = true
		becomeMasterLooter(state)

		fire(ns, "PLAYER_ENTERING_WORLD", entry.isInitialLogin, entry.isReloadingUi)
		fire(ns, "GROUP_ROSTER_UPDATE")

		checkEqual(1, opened.count, entry.label .. " is a standing start, not a zone change")
	end
end)

--[[
    A group left while logged out is never seen leaving, so a login that
    settles solo ends the setup. A login in a group, and any /reload, keep it.
]]
test("a login that settles solo clears the destinations; a grouped login or a reload keeps them", function()
	for _, entry in ipairs({
		{ label = "solo login", inGroup = false, isInitialLogin = true, isReloadingUi = false, cleared = true },
		{ label = "grouped login", inGroup = true, isInitialLogin = true, isReloadingUi = false, cleared = false },
		{ label = "solo reload", inGroup = false, isInitialLogin = false, isReloadingUi = true, cleared = false },
	}) do
		local ns, env = loadAddon()
		watchPopup(ns)
		local state = env.__state
		state.inGroup = entry.inGroup
		state.groupMembers = entry.inGroup and 3 or 0
		ns:SetAllDestinations("hippobob")

		fire(ns, "PLAYER_ENTERING_WORLD", entry.isInitialLogin, entry.isReloadingUi)
		Fake.advance(env, 5)

		local expected = "hippobob"
		if entry.cleared then
			expected = nil
		end
		checkEqual(
			expected,
			ns:GetSharedDestination(),
			entry.label .. (entry.cleared and " clears the setup" or " keeps the setup")
		)
	end
end)

-- The same false-then-true shape arrives without any zone change whenever the loot API has no answer yet.
test("a loot method the client cannot answer for is not a demotion", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)
	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")

	state.lootMethod = nil
	state.masterLooterPartyIndex = nil
	fire(ns, "GROUP_ROSTER_UPDATE")
	becomeMasterLooter(state)
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, opened.count, "the gap in the API opened no second window")
end)

test("the pop-up toggle still turns the window off", function()
	local ns, env = loadAddon()
	local opened = watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)
	ns.db.profile.masterLooterPopup = false

	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")

	checkEqual(0, opened.count, "no window while the toggle is off")
end)

--------------------------------------------------------------------------------
-- The loading-screen guard, past the pop-up
--------------------------------------------------------------------------------

--[[
    The zoning transient reaches two more consumers: ns:SafeGetLootMethod reads its nil as "group", which
    would fire the destination reset, and the leaver sweep reads its empty roster as everyone leaving.
    Both must ignore it, and neither may record it.
]]
local function masterLootSetupWithDestinations(ns, env)
	-- Becoming master looter opens the window; stub it out as the pop-up tests do.
	watchPopup(ns)
	local state = joinGroupWithoutMasterLoot(ns, env)
	-- Bob is really in the group, or the leaver sweep would reassign him on sight.
	state.unitNames.party1 = "Bob"
	becomeMasterLooter(state)
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")
	ns:SetAllDestinations("bob")
	return state
end

--- Everything a loading screen does to the loot state, start to finish.
local function zoneThrough(ns, state)
	fire(ns, "PLAYER_ENTERING_WORLD")
	state.lootMethod = 3
	state.masterLooterPartyIndex = nil
	fire(ns, "GROUP_ROSTER_UPDATE")
	state.lootMethod = nil
	fire(ns, "GROUP_ROSTER_UPDATE")
	becomeMasterLooter(state)
	fire(ns, "GROUP_ROSTER_UPDATE")
end

test("changing zones never wipes the loot destinations", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)
	checkEqual("bob", ns.db.profile.destinations.epic, "the setup starts assigned")

	zoneThrough(ns, state)
	Fake.advance(env, 5)
	fire(ns, "GROUP_ROSTER_UPDATE")

	-- The fakes' loot threshold is Uncommon, so Send All set the three qualities it reaches.
	for _, qualityKey in ipairs({ "uncommon", "rare", "epic" }) do
		checkEqual("bob", ns.db.profile.destinations[qualityKey], qualityKey .. " survived the loading screen")
	end
end)

test("a genuine loot method change still clears the destinations", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)

	state.lootMethod = 3 -- The leader really did switch to Group Loot.
	state.masterLooterPartyIndex = nil
	fire(ns, "PARTY_LOOT_METHOD_CHANGED")

	checkEqual(nil, ns.db.profile.destinations.epic, "the setup is scoped to one master-loot session")
end)

-- Frozen, not swallowed: the mid-window reading is never recorded, so the change lands a beat late rather than never.
test("a loot method change made mid-loading-screen lands once it settles", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)

	fire(ns, "PLAYER_ENTERING_WORLD")
	state.lootMethod = 3
	state.masterLooterPartyIndex = nil
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual("bob", ns.db.profile.destinations.epic, "nothing acted on while the state was unreadable")

	Fake.advance(env, 5)
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(nil, ns.db.profile.destinations.epic, "and the change was noticed on the first good reading")
end)

test("a player who leaves mid-loading-screen is caught once it settles", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)
	env.__state.chat = {}

	fire(ns, "PLAYER_ENTERING_WORLD")
	state.unitNames.party1 = nil -- Bob really does leave, mid-loading-screen.
	state.groupMembers = 2
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual("bob", ns.db.profile.destinations.epic, "no tier reassigned while the roster is unreadable")
	checkEqual(0, chatCount(env), "and nobody announced as having left")

	Fake.advance(env, 5)
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual("self", ns.db.profile.destinations.epic, "the genuine leaver is caught on the first good reading")
	check(chatContaining(env, "has left the group") ~= nil, "and announced then")
end)

test("a player holding every quality who leaves is announced once", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)
	env.__state.chat = {}

	state.unitNames.party1 = nil
	state.groupMembers = 2
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, chatCount(env), "one line for one leaver, not one per quality")
	check(chatContaining(env, "all loot") ~= nil, "naming all loot rather than a list of qualities")
	for _, qualityKey in ipairs({ "uncommon", "rare", "epic" }) do
		checkEqual("self", ns.db.profile.destinations[qualityKey], qualityKey .. " still moves to the master looter")
	end
end)

test("a member who can't be named is never taken for a leaver", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)
	env.__state.chat = {}

	-- Bob is still there, but his name reads secret (WoW Forever, in combat).
	state.unitNames.party1 = nil
	state.unitExists.party1 = true
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual("bob", ns.db.profile.destinations.epic, "no tier moved while a member can't be named")
	checkEqual(0, chatCount(env), "and nobody announced as having left")

	-- At login a raider's name reads Unknown until it has loaded.
	state.unitNames.party1 = env.UNKNOWNOBJECT
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual("bob", ns.db.profile.destinations.epic, "no tier moved while a name hasn't loaded")
	checkEqual(0, chatCount(env), "and nobody announced as having left then either")
end)

test("a destination saved with a realm suffix still matches its member", function()
	local ns, env = loadAddon()
	masterLootSetupWithDestinations(ns, env)
	ns.db.profile.destinations.epic = "bob-otherrealm"
	env.__state.chat = {}

	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual("bob-otherrealm", ns.db.profile.destinations.epic, "Bob is still in the group")
	checkEqual(0, chatCount(env), "and isn't announced as having left")
end)

test("a player holding some qualities who leaves is announced once, with each quality named", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)
	ns.db.profile.destinations.epic = "self"
	env.__state.chat = {}

	state.unitNames.party1 = nil
	state.groupMembers = 2
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(1, chatCount(env), "one line for one leaver")
	local message = chatContaining(env, "has left the group") or ""
	check(
		message:find(env.ITEM_QUALITY2_DESC .. ", " .. env.ITEM_QUALITY3_DESC, 1, true) ~= nil,
		"naming the qualities"
	)
end)

test("a leaver who held only a quality below the threshold goes unannounced", function()
	local ns, env = loadAddon()
	local state = masterLootSetupWithDestinations(ns, env)
	ns:SetAllDestinations("self")
	ns.db.profile.destinations.poor = "bob"
	env.__state.chat = {}

	state.unitNames.party1 = nil
	state.groupMembers = 2
	fire(ns, "GROUP_ROSTER_UPDATE")

	checkEqual(0, chatCount(env), "the panel never showed Poor, so nobody is told about it")
	checkEqual(nil, ns.db.profile.destinations.poor, "and the hidden tier is cleared, never set to Self")
end)

-- WoW Forever blocks raid markers only in /say and public channels, which GogoLoot never uses.
test("sent messages lead with the marker and end with the add-on name", function()
	local ns = loadAddon()
	local expected = ("%s Gave [Item] to Bob // %s"):format(ns.TARGET_MARKER, ns.L["ADDON_TITLE"])
	for _, flavor in ipairs({ "Vanilla", "TBC", "Camelot" }) do
		ns.FLAVOR = flavor
		checkEqual(expected, ns:BuildAnnounceMessage("MESSAGE_GAVE", "[Item]", "Bob"), flavor .. " uses the one format")
	end
end)

--[[
    " // GogoLoot" follows every sent message, so a template ending in a
    period would read "... for the group. // GogoLoot". A printed line ends on
    its message, which closes like any sentence; CHAT_LOADED is the welcome
    line's mandated copy, which closes on "(=".
]]
local SENT_TEMPLATES = {
	MESSAGE_GAVE = true,
	MESSAGE_DESTINATION_SET = true,
	MESSAGE_DESTINATION_SET_ALL = true,
	MESSAGE_DESTINATION_LEFT = true,
	MESSAGE_DESTINATION_LEFT_ALL = true,
	MESSAGE_TRADE_GAVE_RECEIVED = true,
	MESSAGE_TRADE_RECEIVED = true,
	MESSAGE_RAID_ROLL = true,
}

test("sent templates end bare and printed lines end on punctuation", function()
	local ns = loadAddon()
	for key, text in pairs(ns.L) do
		if SENT_TEMPLATES[key] or key:find("^ERROR_") then
			check(not text:find("[%.!?]$"), key .. " ends without end punctuation")
		elseif (key:find("^MESSAGE_") or key:find("^CHAT_")) and key ~= "CHAT_LOADED" then
			check(text:find("[%.!?]$") ~= nil, key .. " ends with end punctuation")
		end
	end
end)

test("local prints lead with the add-on name", function()
	local ns, env = loadAddon()
	ns:PrintMessage("Hello.")
	local printed = env.__state.prints[#env.__state.prints] or ""
	local plainText = printed:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	checkEqual(ns.L["ADDON_TITLE"] .. " // Hello.", plainText, "the name first, the information after")
end)

test("a group member whose name reads secret is unknown, never compared", function()
	local secretName = {}
	local ns, env = loadAddon(nil, function(loadingEnv)
		loadingEnv.issecretvalue = function(value)
			return value == secretName
		end
	end)
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = secretName

	checkEqual(nil, ns:GetCleanUnitName("party1"), "a secret name reads as unknown")
	checkEqual(nil, ns:GetGroupMemberClassColor("Hippobob"), "the class-color lookup skips it")
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual("Tester", ns:GetCleanUnitName("player"), "a readable name still reads")
end)

-- A secret chat line is still a string, so every reader has to ask before it matches.
test("a chat line that reads secret is skipped, never matched", function()
	local link = "|cff9d9d9d|Hitem:117::::::::3:1491:::::::::|h[Tough Jerky]|h|r"
	local secretLine
	local ns, env = loadAddon(nil, function(loadingEnv)
		loadingEnv.issecretvalue = function(value)
			return value == secretLine
		end
	end)
	secretLine = env.LOOT_ITEM_SELF:format(link)

	checkEqual(nil, ns.ParseOwnLootMessage(secretLine), "an own loot line")
	checkEqual(nil, ns.ParseGroupLootMessage(secretLine), "a group loot line")
	checkEqual(false, ns.IsRollChatterMessage(secretLine), "roll chatter")
	checkEqual(nil, ns.ParseRollResultMessage(secretLine), "a roll result")
	checkEqual(nil, ns.ParseRollWonMessage(secretLine), "a roll won")
	checkEqual(0, ns.ParseMoney(secretLine), "a money line")
	checkEqual(nil, ns.ParseCurrencyMessage(secretLine), "a currency line")
	check(ns.ParseOwnLootMessage(env.LOOT_ITEM_SELF:format(link .. " ")) ~= nil, "a readable line still reads")
end)

--[[
    WoW Forever names are "First Last". Its UnitName returns the last name where
    other flavors return the realm, the player included, while the loot window's
    candidates read "Hippobob Bramblefoot". A destination picked from the roster
    has to match that, and has to survive the roster check for players who left.
]]
test("a WoW Forever destination matches the loot window's First Last name", function()
	local ns, env = loadAddon()
	ns.FLAVOR = "Camelot"
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
	state.unitNames = { player = "Gogohunter", party1 = "Hippobob" }
	state.unitRealms = { player = "Classic", party1 = "Bramblefoot" }
	state.masterLootCandidates = { "Gogohunter Classic", "Hippobob Bramblefoot" }
	state.itemNames = { [1001] = { name = "Frayed Pants", quality = 2, classId = 4, bindType = 2 } }
	state.lootSlots = { { link = "|Hitem:1001|h[Frayed Pants]|h" } }
	ns.db.profile.autoMasterLoot = true
	ns.db.profile.announceDestinations = true
	ns.db.profile.announceMasterLootAuto = true
	ns.db.profile.announceMasterLootAutoThreshold = 0
	ns.db.profile.masterLooterPopup = false

	local memberNames = ns:GetGroupMemberNames()
	checkEqual("Hippobob Bramblefoot", memberNames["hippobob bramblefoot"], "the dropdown offers the whole name")
	ns:SetAllDestinations("hippobob bramblefoot")
	check(chatContaining(env, "Hippobob Bramblefoot will be holding") ~= nil, "the setup names them in full")

	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual("hippobob bramblefoot", ns.db.profile.destinations.uncommon, "the roster check still finds them")

	fire(ns, "LOOT_OPENED")
	checkEqual(2, state.givenLoot[1] and state.givenLoot[1].candidateIndex, "the item went to Hippobob Bramblefoot")
	fire(ns, "LOOT_SLOT_CLEARED", 1)
	check(chatContaining(env, "to Hippobob Bramblefoot") ~= nil, "and the hand-out names them in full")

	fire(ns, "LOOT_CLOSED")
	state.givenLoot = {}
	ns.db.profile.destinations.uncommon = "self"
	fire(ns, "LOOT_OPENED")
	checkEqual(1, state.givenLoot[1] and state.givenLoot[1].candidateIndex, "Self finds the player's whole name too")
end)

test("elsewhere the second half of a name is a realm and is dropped", function()
	local ns, env = loadAddon()
	ns.FLAVOR = "Vanilla"
	env.__state.unitNames.party1 = "Bob"
	env.__state.unitRealms.party1 = "OtherRealm"

	checkEqual("bob", ns:GetLowercaseUnitName("party1"), "the roster keys the bare name")
	checkEqual("Bob", ns:FormatPlayerName("Bob-OtherRealm"), "and chat shows it without the realm")
end)

-- Issue #180: a byte-wise capital turned a Hangul name into text chat refuses.
test("a Korean or Chinese name reaches chat byte for byte", function()
	local ns, env = loadAddon()
	withLatin1Uppercase(env, function()
		checkEqual(
			"가나다 라마바",
			ns:FormatPlayerName("가나다 라마바"),
			"a Hangul first and last name are untouched"
		)
		checkEqual("张伟", ns:FormatPlayerName("张伟"), "so is a Chinese name")
		checkEqual("Bàtman", ns:FormatPlayerName("Bàtman"), "and an accented one")
		checkEqual(
			"Hippobob Bramblefoot",
			ns:FormatPlayerName("hippobob bramblefoot"),
			"and a Latin name still gets its capitals"
		)
	end)
end)

-- UI_INFO_MESSAGE fires with the id alone: the trade watcher matches on it, as from a client with no ERR_* string.
test("a WoW Forever trade whispers the partner's whole name", function()
	local ns, env = loadAddon()
	ns.FLAVOR = "Camelot"
	local state = env.__state
	state.unitNames.npc = "Hippobob"
	state.unitRealms.npc = "Bramblefoot"
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")

	fire(ns, "TRADE_SHOW")
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
	state.chat = {}
	fire(ns, "UI_INFO_MESSAGE", completeId)

	local whisper = state.chat[1]
	checkEqual("WHISPER", whisper and whisper.channel, "the trade went out as a whisper")
	checkEqual("Hippobob Bramblefoot", whisper and whisper.target, "to the partner's whole name")
	check(chatContaining(env, "Hippobob Bramblefoot") ~= nil, "and the message names them in full")
end)

test("a completed trade announces from the message id alone", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.unitNames.npc = "Hippobob"
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }
	state.tradeTargetItems[1] = { link = "|Hitem:2002|h[Taken Item]|h", count = 1 }

	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")

	fire(ns, "TRADE_SHOW")
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
	state.chat = {}
	fire(ns, "UI_INFO_MESSAGE", completeId)

	check(chatContaining(env, "Given Item") ~= nil, "the item we handed over was named")
	check(chatContaining(env, "Taken Item") ~= nil, "and the one we received")
	check(chatContaining(env, "Hippobob") ~= nil, "along with the trade partner")
end)

test("a trade summary writes coin in the client's own symbols", function()
	local ns, env = loadAddon()
	local state = env.__state
	env.GOLD_AMOUNT_SYMBOL, env.SILVER_AMOUNT_SYMBOL, env.COPPER_AMOUNT_SYMBOL = "po", "pa", "pc"
	state.unitNames.npc = "Hippobob"
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }
	state.tradeTargetMoney = 50203
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")

	fire(ns, "TRADE_SHOW")
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
	state.chat = {}
	fire(ns, "UI_INFO_MESSAGE", completeId)

	check(chatContaining(env, "5po 02pa 03pc") ~= nil, "gold, silver and copper take the client's own symbols")
end)

test("money is written one way: the largest coin first, then every coin below it in two digits", function()
	local ns = loadAddon()
	for copper, expected in pairs({
		[0] = "0c",
		[7] = "7c",
		[77] = "77c",
		[100] = "1s",
		[1209] = "12s 09c",
		[10000] = "1g",
		[17219] = "1g 72s 19c",
		[10500] = "1g 05s 00c",
		[50007] = "5g 00s 07c",
		[12340000] = "1,234g",
		[12340001] = "1,234g 00s 01c",
	}) do
		checkEqual(expected, ns.FormatMoney(copper), copper .. " copper")
	end
	checkEqual(
		"5"
			.. ns.GetMoneyColor("GOLD")
			.. "g|r 00"
			.. ns.GetMoneyColor("SILVER")
			.. "s|r 07"
			.. ns.GetMoneyColor("COPPER")
			.. "c|r",
		ns.FormatMoney(50007, true),
		"a print colors each letter"
	)
end)

-- WoW Forever's order: our item goes in, we accept, then our slot empties as the trade executes, just before the result.
test("what we gave survives the window emptying as the trade completes", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.unitNames.npc = "Hippobob"
	state.tradeTargetItems[1] = { link = "|Hitem:2002|h[Taken Item]|h", count = 1 }
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")

	fire(ns, "TRADE_SHOW")
	fire(ns, "TRADE_TARGET_ITEM_CHANGED", 1)
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }
	fire(ns, "TRADE_PLAYER_ITEM_CHANGED", 1)
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 0)
	state.tradePlayerItems[1] = nil
	fire(ns, "TRADE_PLAYER_ITEM_CHANGED", 1)
	state.chat = {}
	fire(ns, "UI_INFO_MESSAGE", completeId, "Trade complete.")

	check(chatContaining(env, "Given Item") ~= nil, "what we gave is still in the summary")
	check(chatContaining(env, "Taken Item") ~= nil, "alongside what we received")
end)

test("an enchant taken back out before the trade completes is left out of the summary", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.unitNames.npc = "Hippobob"
	state.tradeTargetItems[1] = { link = "|Hitem:2002|h[Taken Item]|h", count = 1 }
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")

	fire(ns, "TRADE_SHOW")
	state.tradePlayerItems[ns.TRADE_ENCHANT_SLOT] =
		{ link = "|Hitem:4632|h[Ornate Bronze Lockbox]|h", count = 1, enchant = "Pick Lock" }
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 0)
	state.tradePlayerItems[ns.TRADE_ENCHANT_SLOT] = nil
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
	state.chat = {}
	fire(ns, "UI_INFO_MESSAGE", completeId, "Trade complete.")

	check(chatContaining(env, "Taken Item") ~= nil, "the trade is still announced")
	checkEqual(nil, chatContaining(env, "Pick Lock"), "without the enchant that was taken back out")
end)

test("a cancelled trade announces nothing and drops the snapshot", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.unitNames.npc = "Hippobob"
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }

	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")
	local cancelledId = registerGameMessage(env, "ERR_TRADE_CANCELLED")

	fire(ns, "TRADE_SHOW")
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
	state.chat = {}
	fire(ns, "UI_INFO_MESSAGE", cancelledId)
	checkEqual(0, chatCount(env), "a cancel announced nothing")

	-- The snapshot went with it, so a stray completion has nothing left to post.
	fire(ns, "UI_INFO_MESSAGE", completeId)
	checkEqual(0, chatCount(env), "and left no snapshot behind to announce later")
end)

-- It answers to Enable Announcements like the summaries that are sent.
test("a Me Only trade summary is printed and sent to nobody", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.unitNames.npc = "Hippobob"
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }
	state.tradeTargetItems[1] = { link = "|Hitem:2002|h[Taken Item]|h", count = 1 }
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")
	ns.db.profile.announceTradeOutput = "self"

	local function trade()
		fire(ns, "TRADE_SHOW")
		fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
		state.chat, state.prints = {}, {}
		fire(ns, "UI_INFO_MESSAGE", completeId)
		local printed = (state.prints[#state.prints] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		return printed
	end

	local printed = trade()
	checkEqual(0, chatCount(env), "nothing is sent")
	checkEqual(
		ns.L["ADDON_TITLE"]
			.. " // "
			.. ns.L["MESSAGE_TRADE_GAVE_RECEIVED_PRINT"]:format(
				"|Hitem:2001|h[Given Item]|h",
				"Hippobob",
				"|Hitem:2002|h[Taken Item]|h"
			),
		printed,
		"the summary is printed, name first"
	)

	state.tradeTargetItems[1] = nil
	check(
		trade():find(ns.L["MESSAGE_GAVE_PRINT"]:format("|Hitem:2001|h[Given Item]|h", "Hippobob"), 1, true) ~= nil,
		"a gift prints on its own line"
	)

	state.tradeTargetMoney = 50203
	check(trade():find("5g 02s 03c", 1, true) ~= nil, "coin is printed in the same shape as it is sent")
	check(
		state.prints[#state.prints]:find("5" .. ns.GetMoneyColor("GOLD") .. "g|r", 1, true) ~= nil,
		"with its letters colored"
	)

	ns.db.profile.lootNotifications = false
	checkEqual("", trade(), "and with announcements off, nothing is printed either")
end)

--[[
    The Loot Method report is the only place a tester can see whether the trade
    constants resolved on this flavor, so it has to print a constant the client
    doesn't carry as plainly as one it does.
]]
test("the loot method report prints resolved ids for loot errors and trade results", function()
	local ns, env = loadAddon()
	local tooFarId = registerGameMessage(env, "ERR_LOOT_TOO_FAR")
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")

	local report = ns:BuildLootMethodReport()

	check(report:find("Loot error message ids", 1, true) ~= nil, "the loot error block is present")
	check(report:find("Trade result message ids", 1, true) ~= nil, "the trade result block is present")
	check(report:find(("ERR_LOOT_TOO_FAR = %d"):format(tooFarId), 1, true) ~= nil, "a loot error reports its id")
	check(report:find(("ERR_TRADE_COMPLETE = %d"):format(completeId), 1, true) ~= nil, "a trade result reports its id")
	check(
		report:find("ERR_TRADE_CANCELLED = NOT FOUND", 1, true) ~= nil,
		"a constant this client doesn't carry reads NOT FOUND"
	)

	-- One walk covers both blocks, so the scan count is reported exactly once.
	checkEqual(1, select(2, report:gsub("game messages", "")), "the scan count printed once for both blocks")
end)

--[[
    UI_ERROR_MESSAGE and UI_INFO_MESSAGE fire for every combat line, which would
    bury the loot signal in the 500-entry ring buffer. Only correlated ids are
    logged as lines; the rest are counted per id.
]]
test("the event log lists correlated message ids and counts the combat spam", function()
	local ns, env = loadAddon()
	local bagsFullId = registerGameMessage(env, "ERR_LOOT_MASTER_INV_FULL")
	local cooldownId = registerGameMessage(env, "ERR_ABILITY_COOLDOWN")

	ns:StartEventLog()
	ns:LogEvent("LOOT_OPENED", true)
	ns:LogEvent("UI_ERROR_MESSAGE", bagsFullId, "Bob's bags are full.")
	for _ = 1, 40 do
		ns:LogEvent("UI_ERROR_MESSAGE", cooldownId, "Ability is not ready yet.")
	end
	local report = ns:BuildEventLogReport()

	check(report:find("LOOT_OPENED", 1, true) ~= nil, "loot events still logged")
	check(
		report:find(("UI_ERROR_MESSAGE(%d,"):format(bagsFullId), 1, true) ~= nil,
		"a correlated error id logged as a full line"
	)
	check(report:find("x40", 1, true) ~= nil, "the spam collapsed to one counted row")
	local _, spamTextCount = report:gsub("Ability is not ready yet", "")
	checkEqual(1, spamTextCount, "the spam text appears once, not forty times")
end)

test("a trade result id is logged while unrelated info spam is counted", function()
	local ns, env = loadAddon()
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")
	local questId = registerGameMessage(env, "ERR_QUEST_OBJECTIVE_COMPLETE_S")

	ns:StartEventLog()
	ns:LogEvent("UI_INFO_MESSAGE", completeId, "Trade complete.")
	ns:LogEvent("UI_INFO_MESSAGE", questId, "Objective Complete.")
	ns:LogEvent("UI_INFO_MESSAGE", questId, "Objective Complete.")
	local report = ns:BuildEventLogReport()

	check(
		report:find(("UI_INFO_MESSAGE(%d,"):format(completeId), 1, true) ~= nil,
		"the trade result stayed a full line"
	)
	check(report:find("x2", 1, true) ~= nil, "the quest spam collapsed to a counted row")
end)

test("a message event with no numeric id is logged verbatim", function()
	local ns = loadAddon()

	ns:StartEventLog()
	ns:LogEvent("UI_ERROR_MESSAGE", "an odd build with no numeric id")
	local report = ns:BuildEventLogReport()

	check(report:find("an odd build with no numeric id", 1, true) ~= nil, "unclassifiable events stay signal")
end)

test("one uncorrelated id on two events counts as two rows", function()
	local ns, env = loadAddon()
	local questId = registerGameMessage(env, "ERR_QUEST_OBJECTIVE_COMPLETE_S")

	ns:StartEventLog()
	ns:LogEvent("UI_ERROR_MESSAGE", questId, "Objective Complete.")
	ns:LogEvent("UI_INFO_MESSAGE", questId, "Objective Complete.")
	ns:LogEvent("UI_INFO_MESSAGE", questId, "Objective Complete.")
	local report = ns:BuildEventLogReport()

	check(
		report:find(("UI_ERROR_MESSAGE(%d, Objective Complete.) x1"):format(questId), 1, true) ~= nil,
		"its error row"
	)
	check(report:find(("UI_INFO_MESSAGE(%d, Objective Complete.) x2"):format(questId), 1, true) ~= nil, "its info row")
end)

-- A secret value (WoW Forever) can't be compared or turned into text, so the log never tries.
test("the event log records a secret argument and counts a secret message id", function()
	local secretValue = {}
	local ns = loadAddon(nil, function(loadingEnv)
		loadingEnv.issecretvalue = function(value)
			return value == secretValue
		end
	end)

	ns:StartEventLog()
	ns:LogEvent("CHAT_MSG_LOOT", secretValue, "Tester")
	ns:LogEvent("UI_ERROR_MESSAGE", secretValue, "Ability is not ready yet.")
	ns:LogEvent("UI_ERROR_MESSAGE", secretValue, "Ability is not ready yet.")
	local report = ns:BuildEventLogReport()

	check(report:find("CHAT_MSG_LOOT(<secret>, Tester)", 1, true) ~= nil, "a secret argument records as <secret>")
	check(report:find("UI_ERROR_MESSAGE(<secret>) x2", 1, true) ~= nil, "a secret id folds into one counted row")
end)

-- Boss mods fill CHAT_MSG_ADDON in a raid; only GogoLoot's own prefix is signal.
test("the event log keeps GogoLoot's add-on messages and counts every other add-on's", function()
	local ns = loadAddon()

	ns:StartEventLog()
	ns:LogEvent("CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "claim", "RAID", "Tester")
	for _ = 1, 30 do
		ns:LogEvent("CHAT_MSG_ADDON", "D5", "timer", "RAID", "Tester")
	end
	local report = ns:BuildEventLogReport()

	check(
		report:find(("CHAT_MSG_ADDON(%s, claim"):format(ns.ADDON_MESSAGE_PREFIX), 1, true) ~= nil,
		"GogoLoot's own message logged as a full line"
	)
	check(report:find("CHAT_MSG_ADDON(other add-ons' messages) x30", 1, true) ~= nil, "the rest counted in one row")
	checkEqual(nil, report:find("timer", 1, true), "no other add-on's message is listed")
end)

test("removing a row with a roll action confirms, a plain Ignore List row does not", function()
	local ns = loadAddon()

	local rollRow = ns.BuildItemOverridesOptions().args.itemOverrides.args["item_20873"]
	local ignoreRow = ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args["item_12662"]

	checkEqual(true, rollRow and rollRow.args.remove.confirm, "the Automated Rolls row asks first")
	check(
		rollRow and rollRow.args.remove.confirmText == ns.L["ITEM_OVERRIDES_REMOVE_CONFIRM"],
		"with its own list's text"
	)
	checkEqual(nil, ignoreRow and ignoreRow.args.remove.confirm, "the Master Looter row removes on one click")
end)

test("an item id the client lacks never holds the cache watcher open", function()
	local ns, env = loadAddon()
	local state = env.__state
	cacheOpenableItems(ns, env)
	state.itemsNotOnClient[999001] = true
	state.itemsNotOnClient[999002] = true
	ns.db.profile.ignoredItemsSolo = { [999001] = ns.MANUAL }
	ns.db.profile.ignoredItemsMaster = { [999002] = true }

	fire(ns, "GET_ITEM_INFO_RECEIVED", 12345)
	Fake.advance(env, 2)

	checkEqual(nil, ns.eventHandlers.GET_ITEM_INFO_RECEIVED, "the watcher unregistered")
	checkEqual(
		nil,
		ns.BuildItemOverridesOptions().args.itemOverrides.args["item_999001"],
		"and the item is never loaded into a row"
	)
end)

-- A default row this client doesn't have is never seeded: a flavor-folder slip must not reach the saved list, where it could never load.
test("seeding skips a default item this client doesn't have", function()
	local ns, env = loadAddon()
	env.__state.itemsNotOnClient[5002] = true
	ns.DEFAULT_IGNORE_LIST_MASTER = { { 5001 }, { 5002 } }

	local seeded = ns:BuildDefaultIgnoreListMaster()
	checkEqual(true, seeded[5001], "an item the client has is seeded")
	checkEqual(nil, seeded[5002], "one it doesn't is left out")
end)

--[[
    WoW Forever reports some later-expansion items as existing but never serves
    them: the item query comes back with success = false. That answer, not
    DoesItemExistByID, is what settles the row.
]]
test("an item the server says it doesn't have stops holding the cache watcher open", function()
	local ns, env = loadAddon()
	cacheOpenableItems(ns, env)
	ns.db.profile.ignoredItemsSolo = { [23572] = ns.MANUAL }
	ns.db.profile.ignoredItemsMaster = { [34845] = true }

	fire(ns, "GET_ITEM_INFO_RECEIVED", 23572, false)
	fire(ns, "GET_ITEM_INFO_RECEIVED", 34845, false)
	Fake.advance(env, 2)

	checkEqual(nil, ns.eventHandlers.GET_ITEM_INFO_RECEIVED, "the watcher unregistered")
	checkEqual(
		nil,
		ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args["item_34845"],
		"and the refused item drops out of the list"
	)
end)

--[[
    Reading an uncached item asks the server for it, so a refused item read on
    every repaint is a request on every repaint. Two items, so the name sort
    has something to compare.
]]
test("a refused item is never asked for again when the list repaints", function()
	local ns, env = loadAddon()
	local refused = { [34845] = true, [34846] = true }
	local requests = 0
	local fakeGetItemInfo = env.C_Item.GetItemInfo
	env.C_Item.GetItemInfo = function(identifier)
		if refused[identifier] then
			requests = requests + 1
			return nil
		end
		return fakeGetItemInfo(identifier)
	end
	ns.db.profile.ignoredItemsMaster = { [34845] = true, [34846] = true }

	fire(ns, "GET_ITEM_INFO_RECEIVED", 34845, false)
	fire(ns, "GET_ITEM_INFO_RECEIVED", 34846, false)
	Fake.advance(env, 2)
	requests = 0

	for _ = 1, 3 do
		ns.BuildMasterLooterIgnoreListOptions()
		ns:GetItemDisplayName(34845)
		ns:GetItemDisplayName(34846)
	end
	Fake.advance(env, 2)

	checkEqual(0, requests, "no repaint asked the server again")
end)

--[[
    Runs one Validate Data file to the end and returns its report, its STATUS
    tallies, and any error, as the report runner's callback receives them.
]]
local function RunValidation(ns, env, fileIndex)
	local result = {}
	ns:StartDataValidation(fileIndex, function(text, counts, problem)
		result.text, result.counts, result.problem = text, counts, problem
	end)
	for _ = 1, 80 do
		if result.text or result.problem then
			break
		end
		Fake.advance(env, 0.5)
	end
	return result.text or "", result.counts or {}, result.problem
end

local function DataSourceIndex(ns, label)
	for index, entry in ipairs(ns.DIAGNOSTIC_DATA_SOURCES) do
		if entry.label == label then
			return index
		end
	end
end

test("validate data flags each row with its status", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5001] = { name = "Known Item", quality = 2 }
	state.itemsNotOnClient[5002] = true
	ns.DEFAULT_IGNORE_LIST_SOLO = { { 5001, ns.NEED } }
	ns.DEFAULT_IGNORE_LIST_MASTER = { { 5002 } }

	local report, counts, problem = RunValidation(ns, env, DataSourceIndex(ns, "Default-Item-Lists"))

	checkEqual(nil, problem, "the run finishes without an error")
	check(report:find("Flavor Vanilla // Data Vanilla", 1, true) ~= nil, "the header names the flavor and folder")
	check(report:find("STATUS\tSOURCE\tITEM_ID\tNAME", 1, true) ~= nil, "the item block opens with its header row")
	check(report:find("OK\tDEFAULT_IGNORE_LIST_SOLO\t5001\tKnown Item", 1, true) ~= nil, "a loaded item reads OK")
	check(
		report:find("NOT ON CLIENT\tDEFAULT_IGNORE_LIST_MASTER\t5002", 1, true) ~= nil,
		"an id the client lacks is flagged"
	)
	checkEqual(1, counts.OK, "the tally counts the OK row")
	checkEqual(1, counts["NOT ON CLIENT"], "and the flagged one")
end)

test("validate data reports a table this client never built", function()
	local ns, env = loadAddon()
	ns.LOCKBOX_SKILL_LEVELS = nil

	local report, counts = RunValidation(ns, env, DataSourceIndex(ns, "Lockbox-Skill-Levels"))

	check(report:find("TABLE MISSING\tLOCKBOX_SKILL_LEVELS", 1, true) ~= nil, "the missing table gets a row")
	checkEqual(1, counts["TABLE MISSING"], "and a tally")
end)

test("a validate data report is titled by the file this client loaded", function()
	local ns = loadAddon()
	local entry = ns.DIAGNOSTIC_DATA_SOURCES[DataSourceIndex(ns, "Openable-Items")]
	checkEqual("Vanilla/Openable-Items-Vanilla.lua", ns.DataSourceFileName(entry), "the file in the Vanilla folder")
end)

test("stopping the event log keeps what it captured", function()
	local ns = loadAddon()
	ns:SetDiagnosticsEnabled(true)

	ns:StartEventLog()
	ns:LogEvent("LOOT_OPENED", true)
	ns:StopEventLog()
	local report = ns:BuildEventLogReport()

	check(report:find("LOOT_OPENED", 1, true) ~= nil, "the captured event survives Stop")
end)

test("turning diagnostics off releases the event log", function()
	local ns = loadAddon()
	ns:SetDiagnosticsEnabled(true)
	ns:StartEventLog()
	ns:LogEvent("LOOT_OPENED", true)

	ns:SetDiagnosticsEnabled(false)

	checkEqual(nil, ns.diagnostics.log, "the buffer is released")
	checkEqual(false, ns.diagnostics.logging, "and capture has stopped")
end)

test("named timers replace rather than stack", function()
	local ns, env = loadAddon()
	local runs = 0
	ns:After("test.timer", 1, function()
		runs = runs + 1
	end)
	ns:After("test.timer", 1, function()
		runs = runs + 1
	end)
	Fake.advance(env, 2)
	checkEqual(1, runs, "the superseded timer did not fire")

	ns:After("test.cancelled", 1, function()
		runs = runs + 1
	end)
	ns:CancelTimer("test.cancelled")
	Fake.advance(env, 2)
	checkEqual(1, runs, "the cancelled timer did not fire")
end)

-- Cancelling forgets the identifier, so the next timer under that name must not inherit the cancelled one's generation.
test("a cancelled timer cannot fire in place of its replacement", function()
	local ns, env = loadAddon()
	local ran = {}

	ns:After("reused", 1, function()
		table.insert(ran, "cancelled")
	end)
	ns:CancelTimer("reused")
	ns:After("reused", 5, function()
		table.insert(ran, "replacement")
	end)

	Fake.advance(env, 2)
	checkEqual(0, #ran, "the cancelled callback stayed dead inside the replacement's window")

	Fake.advance(env, 4)
	checkEqual(1, #ran, "exactly one callback ran")
	checkEqual("replacement", ran[1], "and it was the replacement")
end)

test("every locale carries the same keys as enUS", function()
	local enUS = {}
	for key in io.open(ROOT .. "Locales/enUS.lua"):read("*a"):gmatch('L%["([A-Z0-9_]+)"%]') do
		enUS[key] = true
	end

	for _, locale in ipairs({ "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
		local body = io.open(ROOT .. "Locales/" .. locale .. ".lua"):read("*a")
		local present = {}
		for key in body:gmatch('L%["([A-Z0-9_]+)"%]') do
			present[key] = true
		end
		for key in pairs(enUS) do
			check(present[key], ("%s is missing %s"):format(locale, key))
		end
	end
end)

--[[
    The /Commands line names every literal the options command answers to, in
    registration order (Style Guide → Slash Commands). Every locale carries its
    own copy, so a stale one would show a command that no longer exists.
]]
test("every locale's /Commands line shows the registered command", function()
	local _, env = loadAddon()
	-- rawget: the fake environment answers every other global with a stub.
	local literals = {}
	while rawget(env, "SLASH_GOGOLOOT" .. (#literals + 1)) do
		literals[#literals + 1] = rawget(env, "SLASH_GOGOLOOT" .. (#literals + 1))
	end
	local command = table.concat(literals, ", ")
	checkEqual("/gogo", command, "the options command answers to /gogo alone")
	checkEqual("function", type(env.SlashCmdList.GOGOLOOT), "and it is wired")

	for _, locale in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
		local body = io.open(ROOT .. "Locales/" .. locale .. ".lua"):read("*a")
		local shown = body:match('L%["OPTIONS_COMMAND"%]%s*=%s*"([^"]*)"')
		-- A locale without its own copy falls back to enUS's.
		if shown or locale == "enUS" then
			checkEqual(command, shown, locale .. " shows the registered command")
		end
	end
end)

--------------------------------------------------------------------------------
-- Automated Rolls: Item Overrides vs the type skips
--------------------------------------------------------------------------------

--[[
    Starts one live roll on `itemId` and returns the rolls the add-on issued.
    classId 12 (Quest) and bindType 1 (BoP) default because the AQ and ZG tokens
    report them: the trap where a blanket type skip ahead of the list leaves the
    right ids and action with no roll ever going out. Every test below leans on
    it, so it is the default rather than something each one has to remember to
    spell.
]]
local function startRoll(ns, env, itemId, description)
	local state = env.__state
	description = description or {}
	state.itemNames[itemId] = {
		name = description.name or ("Item " .. itemId),
		quality = description.quality or 2,
		classId = description.classId or 12,
		subclassId = description.subclassId or 0,
		bindType = description.bindType or 1,
	}
	state.lootRolls[7] = { itemId = itemId, canNeed = description.canNeed, canGreed = description.canGreed }
	state.rollsPerformed = {}

	ns.db.profile.autoGreed = true
	fire(ns, "START_LOOT_ROLL", 7)
	return state.rollsPerformed
end

test("a quest-class item on Item Overrides rolls the action it was given", function()
	local ns, env = loadAddon()

	-- Stone Scarab, straight out of the shipped defaults.
	local rolls = startRoll(ns, env, 20858, { name = "Stone Scarab" })

	checkEqual(1, #rolls, "the scarab produced exactly one roll")
	checkEqual(ns.ROLL_ACTION_NEED, rolls[1] and rolls[1].action, "it rolled Need")
end)

test("a quest-class item the list does not mention is left alone by the threshold path", function()
	local ns, env = loadAddon()

	--[[
	    Uncommon and BoE clears the threshold and the BoP guard, so only the
	    quest-class skip can stop it; without it, every quest token would Greed.
	]]
	local rolls = startRoll(ns, env, 40001, { quality = 2, bindType = 2 })

	checkEqual(0, #rolls, "an unlisted quest item never rolled")
end)

test("a listed legendary is still never rolled", function()
	local ns, env = loadAddon()
	ns.db.profile.ignoredItemsSolo[40002] = ns.NEED

	local rolls = startRoll(ns, env, 40002, { quality = 5 })

	checkEqual(0, #rolls, "Item Overrides cannot opt a legendary back in")
end)

test("a listed mount is still never rolled", function()
	local ns, env = loadAddon()
	ns.db.profile.ignoredItemsSolo[40003] = ns.NEED

	local rolls = startRoll(ns, env, 40003, { quality = 4, classId = ns.ITEM_CLASS_MISCELLANEOUS, subclassId = 5 })

	checkEqual(0, #rolls, "Item Overrides cannot opt a mount back in")
end)

test("a listed item set to Manual is left to the player", function()
	local ns, env = loadAddon()

	-- Wartorn Leather Scrap ships listed, at Manual, on purpose.
	local rolls = startRoll(ns, env, 22373, { name = "Wartorn Leather Scrap" })

	checkEqual(0, #rolls, "a Manual entry rolled nothing")
end)

test("Need falls back to Greed when the client will not allow Need", function()
	local ns, env = loadAddon()

	local rolls = startRoll(ns, env, 20858, { canNeed = false, canGreed = true })

	checkEqual(1, #rolls, "the roll still went out")
	checkEqual(ns.ROLL_ACTION_GREED, rolls[1] and rolls[1].action, "it fell back to Greed")
end)

-- The roll window closes the moment GogoLoot rolls, so the line names the roll actually made.
test("an automated roll prints the item and the roll it made", function()
	local ns, env = loadAddon()
	local state = env.__state
	local L = ns.L
	local function lastPrint()
		return (state.prints[#state.prints] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	end

	checkEqual(true, ns.db.profile.printRolledItems, "it ships on")

	state.prints = {}
	startRoll(ns, env, 20858, { name = "Stone Scarab" })
	checkEqual(1, #state.prints, "one line goes to chat")
	check(
		lastPrint():find(L["ADDON_TITLE"] .. " // You rolled " .. env.NEED .. " on ", 1, true) ~= nil,
		"naming the roll, name first"
	)
	check(lastPrint():find("Stone Scarab", 1, true) ~= nil, "and the item")

	state.prints = {}
	startRoll(ns, env, 20858, { name = "Stone Scarab", canNeed = false, canGreed = true })
	check(
		lastPrint():find("You rolled " .. env.GREED .. " on ", 1, true) ~= nil,
		"a Need that fell back reads as Greed"
	)

	ns.db.profile.ignoredItemsSolo[20858] = ns.PASS
	state.prints = {}
	startRoll(ns, env, 20858, { name = "Stone Scarab" })
	check(lastPrint():find("You passed on ", 1, true) ~= nil, "a Pass reads as a pass")

	ns.db.profile.printRolledItems = false
	state.prints = {}
	startRoll(ns, env, 20858, { name = "Stone Scarab" })
	checkEqual(1, #state.rollsPerformed, "switched off, the roll still goes out")
	checkEqual(0, #state.prints, "and nothing is printed")
end)

-- A moment after the loading screen. Greed, the open world, a /reload and re-entering the same instance soon after say nothing.
test("entering a dungeon set to Need or Pass warns, with a sound", function()
	local ns, env = loadAddon()
	local state = env.__state
	local function enter(instanceType, isReloadingUi)
		state.instanceType = instanceType
		state.prints, state.sounds = {}, {}
		fire(ns, "PLAYER_ENTERING_WORLD", false, isReloadingUi or false)
		Fake.advance(env, 5)
	end
	local function warned()
		for _, line in ipairs(state.prints) do
			if line:find("Heads up!", 1, true) then
				return line
			end
		end
	end
	local function alerted()
		for _, sound in ipairs(state.sounds) do
			if sound.sound == ns.ROLL_SAFETY_WARNING_SOUND_FILE then
				return true
			end
		end
		return false
	end

	checkEqual(true, ns.db.profile.rollSafetyWarning, "it ships on")
	checkEqual(true, ns.db.profile.rollSafetyWarningSound, "with its sound")

	state.inRaid = false
	ns.db.profile.autoRollActionParty = ns.GREED
	enter("party")
	checkEqual(nil, warned(), "Greed says nothing")

	ns.db.profile.autoRollActionParty = ns.NEED
	enter("none")
	checkEqual(nil, warned(), "the open world says nothing")

	enter("party")
	local line = (warned() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	check(
		line:find("Automated Rolls will " .. env.NEED .. " on items up to Uncommon here.", 1, true) ~= nil,
		"a Need dungeon warns"
	)
	check(alerted(), "and plays the alert")

	enter("party")
	checkEqual(nil, warned(), "coming straight back into the same instance stays quiet")
	Fake.advance(env, 31 * 60)
	enter("party")
	check(warned() ~= nil, "a later run warns again")

	enter("party", true)
	checkEqual(nil, warned(), "a /reload stays quiet")

	state.inRaid = true
	ns.db.profile.autoRollActionRaid = ns.PASS
	enter("raid")
	check((warned() or ""):find(env.PASS, 1, true) ~= nil, "a raid group reads the raid's roll")

	ns.db.profile.rollSafetyWarningSound = false
	ns.db.profile.autoRollActionRaid = ns.NEED
	enter("raid")
	check(warned() ~= nil and not alerted(), "Play Sound off keeps the line and drops the alert")

	ns.db.profile.rollSafetyWarning = false
	ns.db.profile.autoRollActionRaid = ns.PASS
	enter("raid")
	checkEqual(nil, warned(), "switched off, nothing")

	ns.db.profile.rollSafetyWarning = true
	ns.db.profile.autoGreed = false
	ns.db.profile.autoRollActionRaid = ns.NEED
	enter("party")
	checkEqual(nil, warned(), "and nothing while Automated Rolls is off")
end)

-- Its Play Sound and Example leave with the warning.
test("the automated rolls panel opens with a Safety section under its switch", function()
	local ns = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args
	local L = ns.L
	ns.db.profile.autoGreed = true

	check(args.safetyWarningsHeader.name:find(L["ROLLS_SAFETY_HEADER"], 1, true) ~= nil, "Safety heads it")
	local inOrder = {
		args.autoGreed,
		args.safetyWarningsHeader,
		args.rollSafetyWarning,
		args.rollSafetyWarningSoundRow,
		args.rollSafetyWarningExampleRow,
		args.rollEmptySlotsManually,
		args.rollLowSlotsManuallyRow,
		args.partyAndRaidHeader,
	}
	for index = 2, #inOrder do
		check(inOrder[index - 1].order < inOrder[index].order, "row " .. index .. " comes after the one before it")
	end
	ns.db.profile.autoRollActionParty = ns.NEED
	checkEqual(false, args.rollSafetyWarningSoundRow.hidden(), "Play Sound shows while the warning is on")
	checkEqual(false, args.rollSafetyWarningExampleRow.hidden(), "and so does its Example")
	ns.db.profile.rollSafetyWarning = false
	checkEqual(true, args.rollSafetyWarningSoundRow.hidden(), "both leave with it")
	checkEqual(true, args.rollSafetyWarningExampleRow.hidden(), "Example included")
	ns.db.profile.rollSafetyWarning = true
	ns.db.profile.rollEmptySlotsManually = true
	checkEqual(false, args.rollEmptySlotsManually.hidden(), "the empty-slot option stays without the warning's rows")
	checkEqual(false, args.rollLowSlotsManuallyRow.hidden(), "Items in Slots Are Below shows while it is on")
	local quality = args.rollLowSlotsManuallyRow.args.cell2
	check(quality.values[2]:find("Uncommon Quality", 1, true) ~= nil, "its dropdown reads Uncommon Quality")
	checkEqual(false, quality.disabled(), "and is live while its box is ticked")
	ns.db.profile.rollLowSlotsManually = false
	checkEqual(true, quality.disabled(), "gray while it isn't")
	ns.db.profile.rollEmptySlotsManually = false
	checkEqual(true, args.rollLowSlotsManuallyRow.hidden(), "the sub-row leaves with the empty-slot option")
	ns.db.profile.autoGreed = false
	checkEqual(true, args.rollSafetyWarning.hidden(), "the section leaves with the master switch")
	checkEqual(true, args.rollEmptySlotsManually.hidden(), "the empty-slot option with it")
end)

-- Each Example shows what the Party and Raid settings would print, and leaves while they would print nothing.
test("Automated Rolls' Examples follow the Party and Raid settings", function()
	local ns, env = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args
	local L = ns.L
	local profile = ns.db.profile
	profile.autoGreed = true
	profile.printRolledItems = true
	local function printExample()
		return args.printRolledItemsExampleRow.args.lines.args.cell1.name()
	end
	local function warningExample()
		return args.rollSafetyWarningExampleRow.args.lines.args.cell1.name()
	end
	local function sample(quality)
		return ns.OptionsExampleLink(ns.SAMPLE_ITEM_IDS[quality])
	end

	profile.autoRollActionParty, profile.autoRollThresholdParty = ns.NEED, 3
	check(
		printExample():find(L["MESSAGE_ROLL_PRINT"]:format(env.NEED, sample(3)), 1, true) ~= nil,
		"Print Item follows In Party's roll and quality"
	)
	profile.autoRollActionParty = ns.MANUAL
	profile.autoRollActionRaid, profile.autoRollThresholdRaid = ns.PASS, 1
	check(
		printExample():find(L["MESSAGE_ROLL_PASS_PRINT"]:format(sample(1)), 1, true) ~= nil,
		"and In Raid's while Party is Manual"
	)
	profile.autoRollActionRaid = ns.MANUAL
	checkEqual(true, args.printRolledItemsExampleRow.hidden(), "hidden while both are Manual")

	checkEqual(
		true,
		args.rollSafetyWarningExampleRow.hidden(),
		"the warning's Example hides with neither on Need or Pass"
	)
	profile.autoRollActionParty = ns.GREED
	profile.autoRollActionRaid, profile.autoRollThresholdRaid = ns.NEED, 4
	checkEqual(false, args.rollSafetyWarningExampleRow.hidden(), "and shows once one is")
	check(
		warningExample():find(ns.BuildRollSafetyWarning(ns.NEED, 4), 1, true) ~= nil,
		"naming that group's roll and quality"
	)
	check(warningExample():find(ns.GetQualityColor(4), 1, true) ~= nil, "the quality in its color")
end)

-- The player still has the roll window for it.
test("a roll GogoLoot leaves alone prints nothing", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.prints = {}
	startRoll(ns, env, 99001, { name = "Unlisted Quest Thing", classId = 12 })
	checkEqual(0, #state.rollsPerformed, "no roll went out")
	checkEqual(0, #state.prints, "and nothing was printed")
end)

test("the master switch still silences Item Overrides", function()
	local ns, env = loadAddon()
	local state = env.__state

	state.itemNames[20858] = { name = "Stone Scarab", quality = 2, classId = 12, subclassId = 0, bindType = 1 }
	state.lootRolls[7] = { itemId = 20858 }
	state.rollsPerformed = {}

	ns.db.profile.autoGreed = false
	fire(ns, "START_LOOT_ROLL", 7)

	checkEqual(0, #state.rollsPerformed, "Automated Rolls off means nothing rolls")
end)

--[[
    A war-effort token's first drop of the session starts its roll before the
    item query answers, so the link and item info both read nil. That is not a
    dead roll: it retries until the info lands or the roll ends.
]]
test("a listed token whose item is uncached at roll start still rolls once it resolves", function()
	local ns, env = loadAddon()
	local state = env.__state

	-- Stone Scarab drops, entirely cold: no itemNames entry means no link, no info.
	state.lootRolls[7] = { itemId = 20858 }
	state.rollsPerformed = {}
	ns.db.profile.autoGreed = true
	fire(ns, "START_LOOT_ROLL", 7)

	checkEqual(0, #state.rollsPerformed, "nothing rolled while the item was unresolved")

	-- The item query answers mid-roll; the next retry tick must pick it up.
	Fake.advance(env, 1)
	state.itemNames[20858] = { name = "Stone Scarab", quality = 1, classId = 12, subclassId = 0, bindType = 1 }
	Fake.advance(env, 1)

	checkEqual(1, #state.rollsPerformed, "the roll went out once the info resolved")
	checkEqual(
		ns.ROLL_ACTION_NEED,
		state.rollsPerformed[1] and state.rollsPerformed[1].action,
		"with the listed action"
	)
end)

test("the retry outlives a slow item query instead of giving up at five seconds", function()
	local ns, env = loadAddon()
	local state = env.__state

	state.lootRolls[7] = { itemId = 19708 }
	state.rollsPerformed = {}
	ns.db.profile.autoGreed = true
	fire(ns, "START_LOOT_ROLL", 7)

	-- Twelve retry ticks with the info still cold.
	for _ = 1, 12 do
		Fake.advance(env, 1)
	end
	checkEqual(0, #state.rollsPerformed, "still nothing while the item stays unresolved")

	state.itemNames[19708] = { name = "Blue Hakkari Bijou", quality = 3, classId = 12, subclassId = 0, bindType = 1 }
	Fake.advance(env, 1)

	checkEqual(1, #state.rollsPerformed, "the roll still went out after the old cap would have quit")
end)

test("a cancelled roll stops the cold-item poll for good", function()
	local ns, env = loadAddon()
	local state = env.__state

	state.lootRolls[7] = { itemId = 20858 }
	state.rollsPerformed = {}
	ns.db.profile.autoGreed = true
	fire(ns, "START_LOOT_ROLL", 7)

	-- The roll ends before the item ever resolves; the poll must die with it.
	fire(ns, "CANCEL_LOOT_ROLL", 7)
	state.lootRolls[7] = nil
	state.itemNames[20858] = { name = "Stone Scarab", quality = 1, classId = 12, subclassId = 0, bindType = 1 }
	Fake.advance(env, 10)

	checkEqual(0, #state.rollsPerformed, "no roll fired after the roll was cancelled")
end)

--[[
    Quest items are the one skip Automated Master Looting can be talked out of.
    Both ways an item reads as quest-class are covered: the AQ and ZG tokens
    carry classId 12 with an ordinary bind type, while an ordinary quest drop
    is the quest bind type instead.
]]
local function openQuestItemLootSession(ns, env)
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.lootMethod = 2
	state.masterLooterPartyIndex = 0
	state.masterLootCandidates = { "Bob" }
	state.lootSlots = {}
	state.itemNames = {}

	state.itemNames[2001] = { name = "Quest Class Item", quality = 2, classId = 12, subclassId = 0, bindType = 2 }
	state.itemNames[2002] = { name = "Quest Bound Item", quality = 2, classId = 4, subclassId = 0, bindType = 4 }
	state.lootSlots[1] = { link = "|Hitem:2001|h[Quest Class Item]|h" }
	state.lootSlots[2] = { link = "|Hitem:2002|h[Quest Bound Item]|h" }

	ns.db.profile.destinations = { poor = "bob", common = "bob", uncommon = "bob", rare = "bob", epic = "bob" }
	ns.db.profile.autoMasterLoot = true
	return state
end

test("master-loot distribution skips quest items until the player opts in", function()
	local ns, env = loadAddon()
	local state = openQuestItemLootSession(ns, env)

	fire(ns, "LOOT_OPENED")
	Fake.advance(env, 1)

	checkEqual(0, #state.givenLoot, "nothing handed out while the quest-item toggle is off")
end)

test("the quest-item opt-in hands out both kinds of quest item", function()
	local ns, env = loadAddon()
	local state = openQuestItemLootSession(ns, env)
	ns.db.profile.autoMasterLootQuestItems = true

	fire(ns, "LOOT_OPENED")

	checkEqual(2, #state.givenLoot, "the quest-class item and the quest-bound one both went out")
end)

test("the quest-item opt-in reaches nothing but the quest-class skip", function()
	local ns, env = loadAddon()
	local state = openQuestItemLootSession(ns, env)
	state.itemNames[2003] = { name = "Quest Legendary", quality = 5, classId = 12, subclassId = 0, bindType = 1 }
	state.lootSlots[3] = { link = "|Hitem:2003|h[Quest Legendary]|h" }
	ns.db.profile.autoMasterLootQuestItems = true

	fire(ns, "LOOT_OPENED")

	local givenSlots = {}
	for _, given in ipairs(state.givenLoot) do
		givenSlots[given.slotIndex] = true
	end
	check(givenSlots[1] and givenSlots[2], "distribution stops skipping quest items")
	check(not givenSlots[3], "the never-automated set is not opted out of")

	local questItem = { quality = 2, classId = 12, subclassId = 0, bindType = 1 }
	check(ns:IsQuestClassItem(questItem), "the roll path's own quest check reads the same as ever")
	check(not ns:IsNeverAutomatedItem(questItem), "quest items are not in the never-automated set")
end)

test("the quest-item opt-in does not make Automated Rolls roll on quest items", function()
	local ns, env = loadAddon()
	local state = env.__state

	-- Unlisted, so nothing but the threshold path could pick it up.
	state.itemNames[2001] = { name = "Quest Class Item", quality = 2, classId = 12, subclassId = 0, bindType = 2 }
	state.lootRolls[7] = { itemId = 2001 }
	state.rollsPerformed = {}
	ns.db.profile.autoGreed = true
	ns.db.profile.autoMasterLootQuestItems = true

	fire(ns, "START_LOOT_ROLL", 7)
	Fake.advance(env, 1)

	checkEqual(0, #state.rollsPerformed, "the roll path kept its own quest-class skip")
end)

--------------------------------------------------------------------------------
-- Automated Rolls: Character Rules
--------------------------------------------------------------------------------

--[[
    The add-on as a client with the given X-Flavor loads it. Classic Era is the
    default; the secondary stats only exist from WoW Forever on.
]]
local function loadFlavorAddon(flavor)
	return loadAddon(nil, function(env)
		-- The flavor folder's stat and gear lists in place of Vanilla's, as that flavor's TOC loads them.
		env.__flavorFiles = {
			["Data/Vanilla/Character-Rule-Stats-Vanilla.lua"] = ("Data/%s/Character-Rule-Stats-%s.lua"):format(
				flavor,
				flavor
			),
			["Data/Vanilla/Character-Rule-Gear-Types-Vanilla.lua"] = ("Data/%s/Character-Rule-Gear-Types-%s.lua"):format(
				flavor,
				flavor
			),
			["Data/Vanilla/Game-IDs-Vanilla.lua"] = ("Data/%s/Game-IDs-%s.lua"):format(flavor, flavor),
		}
		local readMetadata = env.C_AddOns.GetAddOnMetadata
		env.C_AddOns.GetAddOnMetadata = function(addonName, field)
			if field == "X-Flavor" then
				return flavor
			end
			return readMetadata(addonName, field)
		end
	end)
end

--[[
    A roll on one piece of gear as `classFile`: Uncommon, Bind on Equip plate
    with no stats by default, within the default Up to Quality's reach. `item` overrides any of
    those fields, `item.stats` is what GetItemStats reports, and the player's
    rules are set to `rules`.
]]
local function startGearRoll(ns, env, classFile, item, rules)
	local state = env.__state
	state.playerClassFile = classFile
	item = item or {}
	-- Gear the character's level needs, so Low-Level Gear Greed stays out of the way unless asked for.
	state.playerLevel = item.playerLevel or 59
	state.itemStats[4100] = item.stats or {}
	state.itemNames[4100] = {
		name = "Gear Item",
		quality = item.quality or 2,
		classId = item.classId or 4,
		subclassId = item.subclassId or 4,
		bindType = item.bindType or 2,
		equipLocation = item.equipLocation or "INVTYPE_CHEST",
		minLevel = item.requiredLevel or state.playerLevel,
	}
	state.lootRolls[8] = {
		itemId = 4100,
		suffixId = item.suffixId,
		canNeed = item.canNeed == nil and false or item.canNeed,
		canGreed = item.canGreed,
	}
	state.rollsPerformed = {}
	ns.db.char.characterRules = rules
	ns.db.profile.autoGreed = true
	fire(ns, "START_LOOT_ROLL", 8)
	return state.rollsPerformed
end

local function rolledAction(rolls)
	return rolls[1] and rolls[1].action
end

--[[
    Always Manual Roll When Item Slots Are Empty, and under it Items in Slots
    Are Below [Uncommon Quality]: gear for an empty slot, or one holding an
    item below the chosen quality, keeps its roll window, ahead of Character
    Overrides; Item Overrides still roll. A mage Greeds plate it doesn't want,
    so the roll is there to keep.
]]
test("gear for an empty or gray-or-white slot is left to the player", function()
	local ns, env = loadAddon()
	local state = env.__state
	local defaults = ns.DATABASE_DEFAULTS.profile
	checkEqual(true, defaults.rollEmptySlotsManually, "it ships on")
	checkEqual(true, defaults.rollLowSlotsManually, "with Items in Slots Are Below on")
	checkEqual(2, defaults.rollLowSlotsQuality, "at Uncommon")
	ns.db.profile.rollEmptySlotsManually = true

	local function filled(slot, quality)
		state.equipped[slot] = "|Hitem:" .. (9000 + slot) .. "|h[Worn]|h"
		state.equippedQuality[slot] = quality
	end
	for slot = 1, 18 do
		filled(slot, 2)
	end

	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE")), "a fully geared mage Greeds the plate chest")

	state.equipped[5] = nil
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE")), "an empty chest slot keeps the roll window")

	filled(5, 1)
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE")), "a white chest counts as open")
	filled(5, 0)
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE")), "and a gray one")
	ns.db.profile.rollLowSlotsManually = false
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE")), "Items in Slots Are Below off: only empty counts")
	ns.db.profile.rollLowSlotsManually = true
	filled(5, 2)
	ns.db.profile.rollLowSlotsQuality = 3
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE")), "below Rare: a green chest counts as open")
	ns.db.profile.rollLowSlotsQuality = 2

	local ring = { subclassId = 0, equipLocation = "INVTYPE_FINGER", stats = { ITEM_MOD_STRENGTH_SHORT = 8 } }
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE", ring)), "two rings worn: the ring rolls")
	state.equipped[12] = nil
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE", ring)), "one finger open: the ring waits")
	filled(12, 2)

	local shield = { subclassId = 6, equipLocation = "INVTYPE_SHIELD" }
	state.itemNames[9016] = { name = "Staff", equipLocation = "INVTYPE_2HWEAPON" }
	state.equipped[17] = nil
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE", shield)), "a two-hander fills the off hand")
	state.itemNames[9016] = { name = "Dagger", equipLocation = "INVTYPE_WEAPON" }
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE", shield)), "a one-hander leaves it open")
	filled(17, 2)

	state.equipped[4] = nil
	local shirt = { subclassId = 0, equipLocation = "INVTYPE_BODY" }
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE", shirt)), "an empty shirt slot never counts")

	state.equipped[5] = nil
	ns.db.profile.customRollList = true
	ns.db.profile.ignoredItemsSolo[4100] = ns.NEED
	checkEqual(
		1,
		rolledAction(startGearRoll(ns, env, "MAGE", { canNeed = true })),
		"a Global Item Override still rolls"
	)
	ns.db.profile.ignoredItemsSolo[4100] = nil

	ns.db.profile.rollEmptySlotsManually = false
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE")), "switched off, the empty slot's chest Greeds")
end)

-- Mists has no ranged slot: bows, guns and wands go in the main hand, and a bow or gun there fills the off hand too.
test("on Mists a ranged weapon fills the main hand, not the missing ranged slot", function()
	local BOW = { classId = 2, subclassId = 2, equipLocation = "INVTYPE_RANGED" }
	local SHIELD = { subclassId = 6, equipLocation = "INVTYPE_SHIELD" }

	local ns, env = loadAddon()
	local state = env.__state
	ns.db.profile.rollEmptySlotsManually = true
	for slot = 1, 17 do
		state.equipped[slot] = "|Hitem:" .. (9000 + slot) .. "|h[Worn]|h"
	end
	checkEqual(
		nil,
		rolledAction(startGearRoll(ns, env, "MAGE", BOW)),
		"on Classic Era an empty ranged slot keeps a bow"
	)

	ns, env = loadFlavorAddon("Mists")
	state = env.__state
	ns.db.profile.rollEmptySlotsManually = true
	for slot = 1, 16 do
		state.equipped[slot] = "|Hitem:" .. (9000 + slot) .. "|h[Worn]|h"
	end
	state.itemNames[9016] = { name = "Bow", classId = 2, subclassId = 2, equipLocation = "INVTYPE_RANGED" }
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE", BOW)), "on Mists a bow in the main hand: the bow rolls")
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE", SHIELD)), "and the bow fills the off hand")
	state.itemNames[9016] = { name = "Gun", classId = 2, subclassId = 3, equipLocation = "INVTYPE_RANGEDRIGHT" }
	checkEqual(2, rolledAction(startGearRoll(ns, env, "MAGE", SHIELD)), "so does a gun")
	env.Enum.ItemWeaponSubclass = { Wand = 19 }
	state.itemNames[9016] = { name = "Wand", classId = 2, subclassId = 19, equipLocation = "INVTYPE_RANGEDRIGHT" }
	checkEqual(nil, rolledAction(startGearRoll(ns, env, "MAGE", SHIELD)), "a wand leaves the off hand open")
end)

local STRENGTH = { ITEM_MOD_STRENGTH_SHORT = 8 }
local INTELLECT = { ITEM_MOD_INTELLECT_SHORT = 8 }
local CLOTH = 1
local LEATHER = 2

test(
	"gear that matches keeps its roll window, and Everything Else Greeds the rest up to the group's quality",
	function()
		local ns, env = loadAddon()
		checkEqual(0, #startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH }), "Strength plate on a warrior")
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(startGearRoll(ns, env, "WARRIOR", { stats = INTELLECT })),
			"Intellect plate isn't a warrior's, so it Greeds"
		)
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(startGearRoll(ns, env, "MAGE", { stats = INTELLECT })),
			"nor is plate a mage's, whatever its stats"
		)
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(startGearRoll(ns, env, "WARRIOR", { stats = { ITEM_MOD_STAMINA_SHORT = 20 } })),
			"Stamina starts unticked for everyone, so Stamina-only plate Greeds"
		)
		checkEqual(
			0,
			#startGearRoll(ns, env, "WARRIOR", { stats = { ITEM_MOD_STAMINA_SHORT = 20, ITEM_MOD_STRENGTH_SHORT = 5 } }),
			"while Strength and Stamina plate keeps its roll window"
		)
		checkEqual(0, #startGearRoll(ns, env, "WARRIOR"), "and so does plate with no stats read")
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(startGearRoll(ns, env, "MAGE", { quality = 0 })),
			"a Poor piece Greeds too"
		)
	end
)

test("gear that doesn't match stops at the group context's Up to Quality", function()
	local ns, env = loadAddon()
	checkEqual(2, ns.db.profile.autoRollThresholdParty, "In Party starts on Uncommon & Lower")
	checkEqual(
		0,
		#startGearRoll(ns, env, "MAGE", { quality = 3 }),
		"so plate a mage can't use keeps its roll window as a Rare"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", { quality = 2 })),
		"and Greeds as an Uncommon"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "MAGE", { quality = 3 }, { unwanted = { threshold = 4 } }),
		"an old Everything Else quality left in saved data counts for nothing"
	)
	env.__state.inRaid = true
	ns.db.profile.autoRollThresholdRaid = 3
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", { quality = 3 })),
		"in a raid, In Raid's quality decides"
	)
end)

test("Everything Else's choices, and a group context set to Manual", function()
	local ns, env = loadAddon()
	local plate = {}
	checkEqual(
		ns.ROLL_ACTION_PASS,
		rolledAction(startGearRoll(ns, env, "MAGE", plate, { unwanted = { action = ns.PASS } })),
		"Pass passes"
	)

	local bindOnPickup = { bindType = 1 }
	checkEqual(0, #startGearRoll(ns, env, "MAGE", bindOnPickup), "Bind on Pickup keeps its roll window by default")
	ns.db.profile.rollBindOnPickupParty = true
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", bindOnPickup)),
		"until Include Bind on Pickup is on"
	)
	ns.db.profile.rollBindOnPickupParty = false

	checkEqual(
		0,
		#startGearRoll(ns, env, "MAGE", plate, { unwanted = { action = ns.MANUAL } }),
		"Manual leaves gear that doesn't match to the player"
	)

	ns.db.profile.autoRollThresholdParty = 3
	checkEqual(
		0,
		#startGearRoll(ns, env, "MAGE", { quality = 4 }, { unwanted = { action = ns.PASS } }),
		"an Epic past In Party's reach keeps its window, even on Pass"
	)
	checkEqual(ns.ROLL_ACTION_GREED, rolledAction(startGearRoll(ns, env, "MAGE", { quality = 3 })), "a Rare within it")
	ns.db.profile.autoRollThresholdParty = 2

	checkEqual(0, #startGearRoll(ns, env, "MAGE", { canGreed = false }), "no Greed open, no roll")

	ns.db.profile.autoRollActionParty = ns.MANUAL
	checkEqual(0, #startGearRoll(ns, env, "MAGE", plate), "a group context set to Manual rolls nothing")
end)

test("a box saved on the character wins over its class starter", function()
	local ns, env = loadAddon()
	checkEqual(
		0,
		#startGearRoll(ns, env, "MAGE", { stats = INTELLECT }, { wanted = { ARMOR_4 = true } }),
		"plate ticked on for a mage"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH }, { wanted = { ARMOR_4 = false } })),
		"plate ticked off"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH }, { wanted = { STAT_STRENGTH = false } })),
		"Strength ticked off"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", { stats = INTELLECT }, { wanted = { STAT_INTELLECT = true } }),
		"Intellect ticked on"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", { stats = { ITEM_MOD_INTELLECT_SHORT = 8, ITEM_MOD_STRENGTH_SHORT = 8 } }),
		"one ticked stat is enough"
	)
end)

test("Low-Level Gear names the level it works out to for the character on the page", function()
	local ns = loadAddon()
	local HIPPO = "Hippo - Realm"
	ns.db.sv.char[HIPPO] = { classFile = "ROGUE" }
	local other = ns.db.sv.char[HIPPO]

	-- A character's page, rebuilt as the panel rebuilds it.
	local function read(characterKey)
		local page = ns.BuildCharacterRulesOptions().args[characterKey]
		local control = page.args.lowLevelGear.args.cell2
		local note = page.args.lowLevelGearNote
		local text
		if not evaluate(note.hidden) then
			text = note.args.cell2.name()
		end
		return control.values()[control.get()], text, control, page
	end
	local function expect(characterKey, label, note, message)
		local shownLabel, shownNote = read(characterKey)
		checkEqual(label, shownLabel, message .. ": the choice")
		checkEqual(note and ns.OptionsKit.Color("HELP", note) or nil, shownNote, message .. ": the line under it")
	end

	expect(HIPPO, "10 Levels Below You", nil, "a level nobody has recorded")
	other.level = 42
	expect(HIPPO, "Level 32 & Lower", "10 levels below you. Rises as you level.", "level 42")
	other.level = 8
	expect(HIPPO, "10 Levels Below You", "Starts once you're level 11.", "level 8")
	other.level = 10
	expect(HIPPO, "10 Levels Below You", "Starts once you're level 11.", "level 10")
	other.level = 11
	expect(HIPPO, "Level 1 & Lower", "10 levels below you. Rises as you level.", "level 11")

	other.level = 42
	local _, _, control, page = read(HIPPO)
	control.set(nil, 1)
	expect(HIPPO, "Level 41 & Lower", "1 level below you. Rises as you level.", "one level below")
	control.set(nil, 0)
	expect(HIPPO, "Off", nil, "Off")
	control.set(nil, 10)
	checkEqual(nil, other.characterRules, "and the default saves nothing")
	check(page.args.lowLevelGear.order < page.args.lowLevelGearNote.order, "the line sits under its row")
	checkEqual(
		ns.L["CHARACTER_RULES_LOW_LEVEL_DESCRIPTION"],
		page.args.lowLevelGear.args.cell1.desc,
		"the caption explains itself on hover too"
	)

	-- The one being played: saved at login, then from the level-up itself.
	local mine = ns.db.keys.char
	fire(ns, "PLAYER_LOGIN")
	check(type(ns.db.char.level) == "number", "login saves the level")
	fire(ns, "PLAYER_LEVEL_UP", 30)
	checkEqual(30, ns.db.char.level, "a level-up saves the new one")
	expect(mine, "Level 20 & Lower", "10 levels below you. Rises as you level.", "level 30")
	expect(HIPPO, "Level 32 & Lower", "10 levels below you. Rises as you level.", "another character keeps its own")
end)

test("gear far enough below the character's level Greeds whatever it matches, ten levels below by default", function()
	local ns, env = loadAddon()
	local outgrown = { stats = STRENGTH, playerLevel = 30, requiredLevel = 20 }
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", outgrown)),
		"Strength plate needing level 20 Greeds on a level 30 warrior"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH, playerLevel = 30, requiredLevel = 21 }),
		"and keeps its roll window at level 21"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(
			startGearRoll(
				ns,
				env,
				"WARRIOR",
				{ stats = STRENGTH, playerLevel = 30, requiredLevel = 29 },
				{ unwanted = { lowLevelGear = 1 } }
			)
		),
		"one level below Greeds gear one level down"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", outgrown, { unwanted = { lowLevelGear = 0 } }),
		"Off keeps its roll window"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", outgrown, { unwanted = { action = ns.PASS } })),
		"it Greeds even when Everything Else passes"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH, playerLevel = 30, requiredLevel = 20, bindType = 1 }),
		"Bind on Pickup gear waits for Include Bind on Pickup"
	)
	ns.db.profile.rollBindOnPickupParty = true
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(
			startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH, playerLevel = 30, requiredLevel = 20, bindType = 1 })
		),
		"and Greeds once it is on"
	)
	ns.db.profile.rollBindOnPickupParty = false
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH, playerLevel = 30, requiredLevel = 20, quality = 3 }),
		"and nothing past In Party's quality"
	)
	checkEqual(false, ns.IsLowLevelGear(nil, nil, 30), "a required level nobody can read is never low-level")
end)

test("Item Overrides beat Character Rules", function()
	local ns, env = loadAddon()
	ns.db.profile.ignoredItemsSolo[4100] = ns.PASS
	checkEqual(
		ns.ROLL_ACTION_PASS,
		rolledAction(startGearRoll(ns, env, "WARRIOR", { stats = STRENGTH })),
		"the item's override decided"
	)
end)

test("amulets, rings, cloaks and trinkets start ticked for all, and shirts and tabards are never judged", function()
	local ns, env = loadAddon()
	for _, slot in ipairs({ "INVTYPE_NECK", "INVTYPE_FINGER", "INVTYPE_CLOAK", "INVTYPE_TRINKET" }) do
		local subclassId = slot == "INVTYPE_CLOAK" and CLOTH or 0
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(
				startGearRoll(ns, env, "WARRIOR", { subclassId = subclassId, equipLocation = slot, stats = INTELLECT })
			),
			slot .. " with Intellect Greeds on a warrior"
		)
		checkEqual(
			0,
			#startGearRoll(ns, env, "WARRIOR", { subclassId = subclassId, equipLocation = slot, stats = STRENGTH }),
			slot .. " with Strength keeps its roll window, cloth or not"
		)
		checkEqual(
			0,
			#startGearRoll(ns, env, nil, { subclassId = subclassId, equipLocation = slot }),
			slot .. " starts ticked even for a character with no class saved"
		)
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(
				startGearRoll(
					ns,
					env,
					"WARRIOR",
					{ subclassId = subclassId, equipLocation = slot, stats = STRENGTH },
					{ wanted = { ["ARMOR_" .. ns.CHARACTER_RULE_GEAR_SLOT_ROWS[slot]] = false } }
				)
			),
			slot .. " Greeds once its row is ticked off, whatever its stats"
		)
	end

	local pass = { unwanted = { action = ns.PASS } }
	for _, slot in ipairs({ "INVTYPE_TABARD", "INVTYPE_BODY" }) do
		checkEqual(
			ns.ROLL_ACTION_GREED,
			rolledAction(
				startGearRoll(
					ns,
					env,
					"WARRIOR",
					{ subclassId = 0, equipLocation = slot, quality = 2, bindType = 2, stats = INTELLECT },
					pass
				)
			),
			slot .. " rolls as the threshold says, never Everything Else's Pass"
		)
	end
end)

test("a held off-hand goes by its slot", function()
	local ns, env = loadAddon()
	local orb = { subclassId = 0, equipLocation = "INVTYPE_HOLDABLE", stats = INTELLECT }
	checkEqual(ns.ROLL_ACTION_GREED, rolledAction(startGearRoll(ns, env, "WARRIOR", orb)), "a warrior greeds an orb")
	checkEqual(0, #startGearRoll(ns, env, "MAGE", orb), "a mage keeps its roll window")
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", orb, { wanted = { ARMOR_HELD = false } })),
		"unless the mage ticked held off-hands off"
	)

	local shield = { subclassId = 6, equipLocation = "INVTYPE_SHIELD", stats = STRENGTH }
	local group, row = ns.GetCharacterRuleGearRow({ classId = 4, subclassId = 6, equipLocation = "INVTYPE_SHIELD" })
	checkEqual("ITEM 6", tostring(group and group.key) .. " " .. tostring(row), "a shield is its own Shields row")
	checkEqual(0, #startGearRoll(ns, env, "WARRIOR", shield), "a warrior keeps a shield's roll window")
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR", shield, { wanted = { ARMOR_HELD = true } }),
		"whatever Held In Off-hand says"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", shield, { wanted = { ARMOR_HELD = true } })),
		"and a mage greeds one, held off-hands ticked or not"
	)
end)

test("armor or weapons no row names fall to Other, which starts ticked for everyone", function()
	local ns, env = loadAddon()
	local pole = { classId = 2, subclassId = 20, equipLocation = "INVTYPE_2HWEAPON" }
	checkEqual(0, #startGearRoll(ns, env, "MAGE", pole), "a fishing pole keeps its roll window")
	checkEqual(
		0,
		#startGearRoll(ns, env, nil, { classId = 2, subclassId = 14, equipLocation = "INVTYPE_WEAPON" }),
		"and a Miscellaneous weapon, even for a character with no class saved"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", pole, { wanted = { OTHER_GEAR = false } })),
		"until Other is ticked off"
	)
end)

test("each class starts from what it can train and the stats its specs use", function()
	local ns, env = loadAddon()
	checkEqual(
		0,
		#startGearRoll(
			ns,
			env,
			"HUNTER",
			{ classId = 2, subclassId = 16, equipLocation = "INVTYPE_THROWN", stats = { ITEM_MOD_AGILITY_SHORT = 5 } }
		),
		"a hunter can train Thrown"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(
			startGearRoll(
				ns,
				env,
				"PRIEST",
				{ classId = 2, subclassId = 8, equipLocation = "INVTYPE_2HWEAPON", stats = INTELLECT }
			)
		),
		"a priest can't use a two-handed sword"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "PALADIN", { subclassId = 8, equipLocation = "INVTYPE_RELIC" })),
		"nor a paladin an idol"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "ROGUE", { subclassId = LEATHER, stats = { ITEM_MOD_AGILITY_SHORT = 5 } }),
		"Agility leather on a rogue"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "PRIEST", { subclassId = CLOTH, stats = { ITEM_MOD_SPIRIT_SHORT = 5 } }),
		"Spirit cloth on a priest"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", { subclassId = CLOTH, stats = { ITEM_MOD_SPIRIT_SHORT = 5 } })),
		"but not on a mage"
	)
	checkEqual(
		0,
		#startGearRoll(ns, env, "PALADIN", { subclassId = CLOTH, stats = INTELLECT }),
		"a paladin starts with every lighter armor too, for healing cloth"
	)
	checkEqual(0, #startGearRoll(ns, env, "DRUID", { subclassId = CLOTH, stats = INTELLECT }), "and a druid with cloth")
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "DRUID", { subclassId = 3, stats = INTELLECT })),
		"but never armor the class can't wear"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, nil, { subclassId = CLOTH })),
		"a character with no class starts with nothing ticked"
	)
end)

test("Classic Era, Season of Discovery and TBC offer every stat", function()
	for _, flavor in ipairs({ "Vanilla", "TBC" }) do
		local ns = loadFlavorAddon(flavor)
		checkEqual(11, #ns.CHARACTER_RULE_STATS, flavor .. " lists all eleven")
		checkEqual(2, #ns.CHARACTER_RULE_GROUPS, flavor .. " has both sections")
		check(next(ns.CHARACTER_RULE_EQUIP_SPELLS) ~= nil, flavor .. " lists the Equip spells it reads")
	end
	local foreverEquipSpells = loadFlavorAddon("Camelot").CHARACTER_RULE_EQUIP_SPELLS
	check(
		type(foreverEquipSpells) == "table" and next(foreverEquipSpells) == nil,
		"WoW Forever reads its stats off the item"
	)

	-- Season of Discovery runs on the Classic Era client: the same stats, the same Equip spells.
	local function statFileBody(folder)
		local file = assert(io.open(("Data/%s/Character-Rule-Stats-%s.lua"):format(folder, folder)))
		-- A checkout can hold Windows line breaks, though git stores Unix ones, so read either.
		local text = file:read("*a"):gsub("\r\n", "\n")
		file:close()
		return text:match("ns%.CHARACTER_RULE_STAT_KEYS = .-\n}\n.-ns%.CHARACTER_RULE_EQUIP_SPELLS = .-\n}\n")
	end
	check(statFileBody("Vanilla") ~= nil, "the Classic Era stat file has both tables")
	checkEqual(statFileBody("Vanilla"), statFileBody("Discovery"), "and Season of Discovery's matches it")
end)

-- An Equip line's tooltip on the gear item, as the scan tooltip reads it.
local function equipLine(env, line)
	env.__state.hyperlinkTooltipLines[4100] = { "Gear Item", line }
end

test("Classic Era reads spell power off the gear's Equip line, in the words of the spell's own description", function()
	local ns, env = loadFlavorAddon("Vanilla")
	equipLine(env, "Equip: Increases damage and healing done by magical spells and effects by up to 30.")
	checkEqual(
		0,
		#startGearRoll(ns, env, "WARRIOR"),
		"before the spell's description loads, the line isn't read, so plate goes by its type"
	)
	local requested = false
	for _, spellIdentifier in ipairs(env.__state.spellDataRequested) do
		requested = requested or spellIdentifier == 9397
	end
	check(requested, "and the description is asked for")

	env.__state.spellDescriptions[9397] = "Increases damage and healing done by magical spells and effects by up to 12."
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR")),
		"once it loads, spell power plate isn't a warrior's, whatever the number"
	)
	checkEqual(0, #startGearRoll(ns, env, "MAGE", { subclassId = CLOTH }), "spell power cloth is a mage's")
	checkEqual(0, #startGearRoll(ns, env, "PRIEST", { subclassId = CLOTH }), "and, as healing, a priest's")

	equipLine(env, "Equip: Improves your chance to get a critical strike by 2%.")
	env.__state.spellDescriptions[7597] = "Improves your chance to get a critical strike by 1%."
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", nil, { wanted = { STAT_CRIT = false } })),
		"a percentage reads too: crit plate Greeds once crit is ticked off"
	)
	checkEqual(0, #startGearRoll(ns, env, "WARRIOR"), "and keeps its roll window while crit is ticked")

	equipLine(env, "Equip: Increases damage and healing done by magical spells and effects by up to 30. Rarely.")
	checkEqual(0, #startGearRoll(ns, env, "WARRIOR"), "a line that only starts the same way isn't the stat")
end)

test("TBC reads a two-number Equip line, and a client in another language words its own", function()
	local ns, env = loadFlavorAddon("TBC")
	env.__state.spellDescriptions[7678] =
		"Increases healing done by up to 44 and damage done by up to 15 for all magical spells and effects."
	equipLine(
		env,
		"Equip: Increases healing done by up to 88 and damage done by up to 29 for all magical spells and effects."
	)
	checkEqual(0, #startGearRoll(ns, env, "PRIEST", { subclassId = CLOTH }), "healing cloth is a priest's")
	checkEqual(ns.ROLL_ACTION_GREED, rolledAction(startGearRoll(ns, env, "WARRIOR")), "and not a warrior's plate")

	local german, germanEnv = loadAddon(nil, function(loadingEnv)
		loadingEnv.ITEM_SPELL_TRIGGER_ONEQUIP = "Anlegen:"
	end)
	germanEnv.__state.spellDescriptions[9330] = "+12 Angriffskraft."
	equipLine(germanEnv, "Anlegen: +40 Angriffskraft.")
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(german, germanEnv, "MAGE", { subclassId = CLOTH })),
		"an attack power line in German is attack power, so a mage's cloth with it Greeds"
	)
end)

test("Mana Per 5 counts from the item on WoW Forever, and hit starts on for everyone", function()
	local ns, env = loadFlavorAddon("Camelot")
	local mp5 = { subclassId = CLOTH, stats = { ITEM_MOD_MANA_REGENERATION_SHORT = 4 } }
	checkEqual(0, #startGearRoll(ns, env, "PRIEST", mp5), "a priest wants Mana Per 5 cloth")
	checkEqual(ns.ROLL_ACTION_GREED, rolledAction(startGearRoll(ns, env, "MAGE", mp5)), "a mage doesn't")
	checkEqual(
		0,
		#startGearRoll(ns, env, "MAGE", { subclassId = CLOTH, stats = { ITEM_MOD_HIT_SPELL_RATING_SHORT = 10 } }),
		"hit starts ticked for every class"
	)
end)

test("Spell Power on a later client counts as healing gear too", function()
	local ns, env = loadFlavorAddon("Camelot")
	local wand = { subclassId = CLOTH, stats = { ITEM_MOD_SPELL_POWER_SHORT = 20 } }
	local healerOnly = { wanted = { STAT_SPELL_POWER = false, STAT_INTELLECT = false, STAT_HEALING_POWER = true } }
	checkEqual(0, #startGearRoll(ns, env, "MAGE", wand, healerOnly), "healing ticked keeps Spell Power gear")
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "MAGE", wand, { wanted = { STAT_SPELL_POWER = false } })),
		"and without it, Spell Power gear Greeds"
	)
end)

test("a suffix's stats are read off the tooltip in the game's own words where no table has them", function()
	local ns, env = loadAddon()
	-- What a suffix line looks like on the scan tooltip: color-wrapped and newline-terminated.
	env.__state.hyperlinkTooltipLines[4100] = { "Gear Item", "|cffffffff+15 Intellect|r\n", "+9 Stamina" }
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", { suffixId = 99999 })),
		"+15 Intellect on the tooltip is Intellect gear"
	)
end)

test("a stat the gear lowers isn't a stat it carries", function()
	local ns, env = loadAddon()
	env.__state.hyperlinkTooltipLines[4100] = { "Gear Item", "-10 Strength", "+9 Intellect" }
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(startGearRoll(ns, env, "WARRIOR", { suffixId = 99999 })),
		"-10 Strength doesn't make it Strength gear"
	)
end)

test("MoP Classic lists no relics or thrown weapons, and knows the monk and death knight", function()
	local ns, env = loadFlavorAddon("Mists")
	for _, identifier in ipairs(ns.CHARACTER_RULE_ITEM_TYPES) do
		check(identifier ~= 7 and identifier ~= 8 and identifier ~= 9, "no relic row " .. tostring(identifier))
	end
	for _, identifier in ipairs(ns.CHARACTER_RULE_WEAPON_TYPES) do
		check(identifier ~= 16, "no thrown row")
	end

	local agility = { ITEM_MOD_AGILITY_SHORT = 5 }
	checkEqual(
		0,
		#startGearRoll(
			ns,
			env,
			"MONK",
			{ classId = 2, subclassId = 6, equipLocation = "INVTYPE_2HWEAPON", stats = agility }
		),
		"a monk wants an Agility polearm"
	)
	checkEqual(
		ns.ROLL_ACTION_GREED,
		rolledAction(
			startGearRoll(
				ns,
				env,
				"MONK",
				{ classId = 2, subclassId = 8, equipLocation = "INVTYPE_2HWEAPON", stats = agility }
			)
		),
		"and greeds a two-handed sword"
	)
	checkEqual(0, #startGearRoll(ns, env, "DEATHKNIGHT", { stats = STRENGTH }), "a death knight keeps Strength plate")
end)

test("every flavor's starter lists name only rows that folder lists and stats that exist", function()
	local everyStat = {}
	for _, stat in ipairs(loadFlavorAddon("Camelot").CHARACTER_RULE_STATS) do
		everyStat[stat.key] = stat
	end
	for _, flavor in ipairs({ "Vanilla", "TBC", "Camelot", "Mists" }) do
		local ns = loadFlavorAddon(flavor)
		for _, pair in ipairs({
			{ "CHARACTER_RULE_ARMOR_TYPES", "CLASS_ARMOR_STARTER" },
			{ "CHARACTER_RULE_WEAPON_TYPES", "CLASS_WEAPON_STARTER" },
		}) do
			local listed = {}
			for _, identifier in ipairs(ns[pair[1]]) do
				listed[identifier] = true
			end
			-- Item Types shares the armor starter list.
			for _, identifier in ipairs(pair[1] == "CHARACTER_RULE_ARMOR_TYPES" and ns.CHARACTER_RULE_ITEM_TYPES or {}) do
				listed[identifier] = true
			end
			for classFile, starter in pairs(ns[pair[2]]) do
				for _, identifier in ipairs(starter) do
					check(
						listed[identifier],
						("%s %s %s %s is a row"):format(flavor, pair[2], classFile, tostring(identifier))
					)
				end
			end
		end
		for classFile, starter in pairs(ns.CLASS_STAT_STARTER) do
			check(#starter > 0, flavor .. " " .. classFile .. " starts with a stat")
			for _, statKey in ipairs(starter) do
				local stat = everyStat[statKey]
				check(
					stat ~= nil and statKey ~= "STAMINA",
					("%s %s %s is a stat, not Stamina"):format(flavor, classFile, statKey)
				)
			end
		end
		checkEqual(4, #ns.CHARACTER_RULE_GEAR_GROUPS, flavor .. " offers Armor, Items, Weapons and Other")
	end
end)

-- A checkbox list's labels in the order the panel shows them, and each label's key.
local function checkboxLabels(list)
	local places = {}
	for place in pairs(list.values) do
		places[#places + 1] = place
	end
	table.sort(places)
	local labels, placeOf = {}, {}
	for index, place in ipairs(places) do
		labels[index] = list.values[place]
		placeOf[list.values[place]] = place
	end
	return table.concat(labels, ", "), placeOf
end

test("a female character's class line names her class in its female form", function()
	local ns, env = loadFlavorAddon("Camelot")
	env.__state.playerClassFile = "WARRIOR"
	env.__state.playerSex = 3
	ns.db.sv.char["Hippo - Realm"] = { classFile = "ROGUE", sex = 3 }
	ns.db.sv.char["Nobody - Realm"] = { classFile = "ROGUE" }

	local panel = ns.BuildCharacterRulesOptions()
	local mine = panel.args["Aero - Realm"].args.classLine.name
	check(mine:find("Warrior (Female)", 1, true) ~= nil, "the played character's own class, female")
	local alt = panel.args["Hippo - Realm"].args.classLine.name
	check(alt:find("Rogue (Female)", 1, true) ~= nil, "another character's, from the sex she saved")
	local unknown = panel.args["Nobody - Realm"].args.classLine.name
	check(unknown:find("Rogue|r", 1, true) ~= nil, "and the male form when no sex was saved")
end)

test("the Character Rules panel lists every character in its class color and edits the one picked", function()
	local ns, env = loadFlavorAddon("Camelot")
	env.__state.playerClassFile = "WARRIOR"
	ns.db.sv.char["Hippo - Realm"] = { classFile = "ROGUE" }
	ns.db.sv.char["Nobody - Realm"] = {}

	local panel = ns.BuildCharacterRulesOptions()
	checkEqual("tree", panel.childGroups, "characters down the left, rules on the right")
	local mine, alt = panel.args["Aero - Realm"], panel.args["Hippo - Realm"]
	check(mine ~= nil and alt ~= nil, "both characters are listed")
	checkEqual("|cffC69B6DAero - Realm|r", mine and mine.name, "the player in their class color")
	checkEqual("|cffFFF468Hippo - Realm|r", alt and alt.name, "another character in the color it saved")
	check(mine.order < alt.order, "sorted by name")

	local layout = {}
	for key, entry in pairs(alt.args) do
		layout[#layout + 1] = { key = key, order = entry.order }
	end
	table.sort(layout, function(left, right)
		return left.order < right.order
	end)
	local keys = {}
	for index, entry in ipairs(layout) do
		keys[index] = entry.key
	end
	checkEqual(
		table.concat({
			"classLine",
			"spacerAfterClassLine",
			"lowLevelGear",
			"lowLevelGearNote",
			"spacerBeforeARMOR",
			"headerARMOR",
			"listARMOR",
			"spacerBeforeITEM",
			"headerITEM",
			"listITEM",
			"spacerBeforeWEAPON",
			"headerWEAPON",
			"listWEAPON",
			"spacerBeforeOTHER",
			"headerOTHER",
			"toggleOTHER",
			"spacerBeforePRIMARY",
			"headerPRIMARY",
			"listPRIMARY",
			"spacerBeforeSECONDARY",
			"headerSECONDARY",
			"listSECONDARY",
			"spacerBeforeUNWANTED",
			"headerUNWANTED",
			"unwantedAction",
			"spacerBeforeReset",
			"reset",
		}, " "),
		table.concat(keys, " "),
		"the class, types, then stats, then Everything Else and the reset"
	)
	checkEqual(
		ns.GetColor("TITLE") .. "Class: |cffFFF468Rogue|r|r",
		alt.args.classLine.name,
		"the class as a gold header, the class in its color"
	)
	checkEqual(nil, panel.args["Nobody - Realm"].args.classLine, "and no class line for a character with none saved")
	check(alt.args.headerARMOR.name:find("Armor Types", 1, true) ~= nil, "the armor section's caption")
	check(alt.args.headerOTHER.name:find("Other", 1, true) ~= nil, "the catch-all under the game's own Other")
	checkEqual("multiselect", alt.args.listARMOR.type, "each section is a checkbox list")

	local armorLabels, armorPlace = checkboxLabels(alt.args.listARMOR)
	checkEqual("Cloth, Leather, Mail, Plate", armorLabels, "armor lightest first")
	check(alt.args.headerITEM.name:find("Item Types", 1, true) ~= nil, "the item section's caption")
	local itemLabels, itemPlace = checkboxLabels(alt.args.listITEM)
	checkEqual(
		"Amulets, Cloaks, Rings, Trinkets, Idols, Librams, Totems, Held In Off-hand, Shields",
		itemLabels,
		"item types in the maintainer's order"
	)
	checkEqual(
		"Bows, Crossbows, Daggers, Fist Weapons, Guns, One-Handed Axes, One-Handed Maces, One-Handed Swords, "
			.. "Polearms, Staves, Thrown, Two-Handed Axes, Two-Handed Maces, Two-Handed Swords, Wands",
		(checkboxLabels(alt.args.listWEAPON)),
		"weapons A to Z"
	)
	checkEqual("Other Armor and Weapons", alt.args.toggleOTHER.name, "Other is one full-width toggle")
	checkEqual("full", alt.args.toggleOTHER.width, "so its name never truncates")
	checkEqual(true, alt.args.toggleOTHER.get(), "starting on")
	alt.args.toggleOTHER.set(nil, false)
	checkEqual(false, ns.db.sv.char["Hippo - Realm"].characterRules.wanted.OTHER_GEAR, "and saving when ticked off")
	alt.args.toggleOTHER.set(nil, true)
	checkEqual(nil, alt.args.noteOTHER, "with no note line under it")
	check(alt.args.toggleOTHER.desc:find("Fishing Poles", 1, true) ~= nil, "its tooltip says what it catches")
	local primary, primaryPlace = checkboxLabels(alt.args.listPRIMARY)
	checkEqual("Strength, Agility, Stamina, Intellect, Spirit", primary, "every primary stat has a box")
	checkEqual(false, alt.args.listPRIMARY.get(nil, primaryPlace.Stamina), "Stamina starting off")
	local secondary, secondaryPlace = checkboxLabels(alt.args.listSECONDARY)
	check(
		secondary:find("Hit", 1, true) ~= nil and secondary:find("Critical", 1, true) ~= nil,
		"and so do hit and crit"
	)
	for label, place in pairs(secondaryPlace) do
		if label:find("Hit", 1, true) or label:find("Critical", 1, true) then
			checkEqual(true, alt.args.listSECONDARY.get(nil, place), label .. " starting on")
		end
	end

	local list = alt.args.listARMOR
	checkEqual(true, list.get(nil, armorPlace.Leather), "a rogue starts with leather")
	checkEqual(true, list.get(nil, armorPlace.Cloth), "and cloth")
	checkEqual(false, list.get(nil, armorPlace.Plate), "and without plate")
	local items = alt.args.listITEM
	checkEqual(true, items.get(nil, itemPlace.Rings), "with rings ticked")
	items.set(nil, itemPlace.Rings, false)
	checkEqual(
		false,
		ns.db.sv.char["Hippo - Realm"].characterRules.wanted.ARMOR_FINGER,
		"and rings tick off, saved where they were before the split"
	)
	items.set(nil, itemPlace.Rings, true)
	checkEqual(nil, ns.db.sv.char["Hippo - Realm"].characterRules, "and back on saves nothing")
	list.set(nil, armorPlace.Plate, true)
	checkEqual(true, ns.db.sv.char["Hippo - Realm"].characterRules.wanted.ARMOR_4, "the box lands on that character")
	checkEqual(true, list.get(nil, armorPlace.Plate), "and reads back")
	checkEqual(nil, ns.db.char.characterRules, "not on the one being played")
	list.set(nil, armorPlace.Plate, false)
	checkEqual(nil, ns.db.sv.char["Hippo - Realm"].characterRules, "back to the starter saves nothing")
	list.set(nil, armorPlace.Leather, false)
	checkEqual(false, ns.db.sv.char["Hippo - Realm"].characterRules.wanted.ARMOR_2, "a starter type ticks off")

	local action = alt.args.unwantedAction.args.cell2
	checkEqual(ns.GREED, action.get(), "Everything Else starts on Greed")
	checkEqual(nil, alt.args.unwantedThreshold, "with no quality of its own: In Party and In Raid set that")
	local lowLevel = alt.args.lowLevelGear.args.cell2
	checkEqual(10, lowLevel.get(), "Low-Level Gear starts on ten levels below")
	checkEqual("10 Levels Below You", lowLevel.values()[10], "worded as a gap while the character's level isn't known")
	checkEqual("Off", lowLevel.values()[0], "with Off first")
	checkEqual(16, #lowLevel.sorting, "then 1 to 15 levels below")
	checkEqual(15, lowLevel.sorting[16], "ending on 15")
	lowLevel.set(nil, 0)
	checkEqual(0, ns.db.sv.char["Hippo - Realm"].characterRules.unwanted.lowLevelGear, "and Off saves")
	lowLevel.set(nil, 10)
	checkEqual(nil, ns.db.sv.char["Hippo - Realm"].characterRules.unwanted, "back to the default, it saves nothing")
	action.set(nil, ns.PASS)
	local saved = ns.db.sv.char["Hippo - Realm"].characterRules.unwanted
	checkEqual(ns.PASS, saved.action, "Pass is saved")
	action.set(nil, ns.GREED)
	checkEqual(nil, saved.action, "back to the default saves nothing")

	check(not alt.args.reset.args.cell2.disabled(), "Reset is live while something is saved")
	alt.args.reset.args.cell2.func()
	checkEqual(nil, ns.db.sv.char["Hippo - Realm"].characterRules, "Reset to Class Defaults drops everything saved")
	checkEqual(false, list.get(nil, armorPlace.Plate), "and the boxes read the starter again")

	local nobody = panel.args["Nobody - Realm"].args
	checkEqual(
		false,
		nobody.listARMOR.get(nil, armorPlace.Cloth),
		"a character with no class saved starts with no cloth"
	)
	checkEqual(
		true,
		nobody.listITEM.get(nil, itemPlace.Trinkets),
		"but with trinkets, which every character starts with"
	)
end)

--[[
    Ten drops per kind of kill through ns.DecideRoll. Trash and Dungeon Bosses
    read the In Party settings, Raid Bosses In Raid, whatever group the player
    is in. Each drop is two lines: item and outcome, then tags and why.
]]
test("the Loot Roll Sanity Check shows how each drawn drop would roll", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.playerLevel = 59
	state.itemNames[12427] = {
		name = "Imperial Plate Helm",
		quality = 2,
		minLevel = 55,
		classId = 4,
		subclassId = 4,
		bindType = 2,
		equipLocation = "INVTYPE_HEAD",
	}
	state.itemStats[12427] = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 10 }
	state.itemNames[13857] = {
		name = "Runecloth Tunic",
		quality = 2,
		minLevel = 55,
		classId = 4,
		subclassId = 1,
		bindType = 1,
		equipLocation = "INVTYPE_CHEST",
	}
	state.itemStats[13857] = { ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 10 }
	ns.SANITY_CHECK_TRASH = { { 12427, "UNCOMMON" }, { 13857, "UNCOMMON" } }
	ns.SANITY_CHECK_DUNGEON_BOSSES = { { 12427, "UNCOMMON" } }
	ns.SANITY_CHECK_RAID_BOSSES = { { 13857, "UNCOMMON" } }
	ns.db.profile.rollBindOnPickupParty = true
	ns.db.profile.rollBindOnPickupRaid = true
	ns.DrawSanityCheckDrops()

	-- [itemId] = { item = first line's cells, tags = second line's cells, hidden }
	local function drops(section)
		local args, found = ns.BuildSanityCheckOptions().args, {}
		for index = 1, 10 do
			local row = args[section .. "Drop" .. index]
			if row then
				found[tonumber(row.args.cell1.get())] =
					{ item = row.args, tags = args[section .. "Tags" .. index].args, hidden = row.hidden }
			end
		end
		return found
	end
	local function outcome(section, itemIdentifier)
		return drops(section)[itemIdentifier].item.cell2.name()
	end
	local function reason(section, itemIdentifier)
		return drops(section)[itemIdentifier].tags.cell2.name()
	end
	local HELP = ns.GetColor("HELP")

	local panel = ns.BuildSanityCheckOptions()
	checkEqual(ns.L["TAB_SANITY_CHECK"], panel.name, "the page is the Loot Roll Sanity Check")
	checkEqual(
		"execute",
		panel.args.refresh.args.cell2.type,
		"with a button that picks new drops, in the control column"
	)
	check(panel.args.TRASHHeader.name:find("Trash", 1, true) ~= nil, "a Trash section")
	check(panel.args.DUNGEON_BOSSESHeader.name:find("Dungeon Bosses", 1, true) ~= nil, "a Dungeon Bosses section")
	check(panel.args.RAID_BOSSESHeader.name:find("Raid Bosses", 1, true) ~= nil, "and a Raid Bosses section")
	check(panel.args.TRASHContext.name:find("In Party", 1, true) ~= nil, "Trash reads In Party")
	check(panel.args.RAID_BOSSESContext.name:find("In Raid", 1, true) ~= nil, "Raid Bosses reads In Raid")

	local helm = drops("TRASH")[12427]
	checkEqual(ns.OptionsKit.ITEM_LINK_WIDGET, helm.item.cell1.dialogControl, "each drop leads with its item as a link")
	checkEqual(
		ns.GetColor("TEXT") .. "Manual Roll|r",
		outcome("TRASH", 12427),
		"Strength plate is a Manual Roll on a warrior"
	)
	checkEqual(
		HELP .. "Bind on Equip, Strength, Stamina|r",
		helm.tags.cell1.name(),
		"its tag line: binding, then stats"
	)
	checkEqual(HELP .. "Character Overrides|r", reason("TRASH", 12427), "and why, under the outcome")

	local robe = outcome("TRASH", 13857)
	check(robe:find("UI-GroupLoot-Coin-Up", 1, true) ~= nil, "an Intellect robe shows the Greed button's art")
	check(robe:find("Automatic " .. ns.ROLL_OVERRIDE_LABELS[ns.GREED], 1, true) ~= nil, "and Automatic Greed")
	checkEqual(
		HELP .. "Bind on Pickup, Intellect, Spirit|r",
		drops("TRASH")[13857].tags.cell1.name(),
		"a BoP robe says so"
	)

	ns.db.profile.autoRollActionRaid = ns.MANUAL
	checkEqual(ns.GetColor("TEXT") .. "Manual Roll|r", outcome("RAID_BOSSES", 13857), "Raid Bosses reads In Raid")
	checkEqual(HELP .. "Party and Raid Rolls|r", reason("RAID_BOSSES", 13857), "and says Party and Raid Rolls decided")
	check(outcome("TRASH", 13857):find("Automatic", 1, true) ~= nil, "while Trash still greeds")

	state.playerLevel = 65
	checkEqual(HELP .. "Low-Level Gear|r", reason("DUNGEON_BOSSES", 12427), "ten levels past the helm, it rolls")
	state.playerLevel = 59

	ns.db.profile.autoGreed = false
	checkEqual(HELP .. "Automated Rolls Off|r", reason("TRASH", 13857), "with Automated Rolls off, it says so")
	ns.db.profile.autoGreed = true

	state.itemsNotOnClient[13857] = true
	check(drops("TRASH")[13857].hidden(), "a drawn item this client stops knowing hides its lines")
	ns.BuildSanityCheckOptions().args.refresh.args.cell2.func()
	checkEqual(nil, drops("TRASH")[13857], "and is never drawn again")
	checkEqual(nil, ns.BuildSanityCheckOptions().args.RAID_BOSSESDrop1, "a section with nothing to draw has no rows")
end)

test("every Sanity Check draw holds ten different drops with its section's greens, blues and epics", function()
	local ns = loadAddon()
	local kinds, pool = {}, {}
	local function add(kind, count)
		for _ = 1, count do
			local itemIdentifier = 900001 + #pool
			pool[#pool + 1] = { itemIdentifier, kind }
			kinds[itemIdentifier] = kind
		end
	end
	add("UNCOMMON", 3)
	add("RARE", 3)
	add("EPIC_BOE", 3)
	add("EPIC", 21)
	ns.SANITY_CHECK_TRASH, ns.SANITY_CHECK_DUNGEON_BOSSES, ns.SANITY_CHECK_RAID_BOSSES = pool, pool, pool
	local minimums = {
		TRASH = { UNCOMMON = 2, RARE = 2, EPIC_BOE = 2 },
		DUNGEON_BOSSES = { UNCOMMON = 2, RARE = 2 },
		RAID_BOSSES = { UNCOMMON = 2, RARE = 2, EPIC_BOE = 2 },
	}
	for _ = 1, 25 do
		ns.DrawSanityCheckDrops()
		local args = ns.BuildSanityCheckOptions().args
		for section, minimum in pairs(minimums) do
			local seen, counts, total = {}, {}, 0
			for index = 1, 10 do
				local itemIdentifier = tonumber(args[section .. "Drop" .. index].args.cell1.get())
				check(not seen[itemIdentifier], section .. " never draws a drop twice")
				seen[itemIdentifier] = true
				counts[kinds[itemIdentifier]] = (counts[kinds[itemIdentifier]] or 0) + 1
				total = total + 1
			end
			checkEqual(10, total, section .. " draws ten")
			checkEqual(nil, args[section .. "Drop11"], section .. " and no more")
			for kind, least in pairs(minimum) do
				check((counts[kind] or 0) >= least, ("%s holds at least %d %s"):format(section, least, kind))
			end
		end
	end
end)

test("every folder's Sanity Check lists hold tagged item ids, each once, with room for each minimum", function()
	local KINDS = { UNCOMMON = true, RARE = true, EPIC_BOE = true, EPIC = true, OTHER = true }
	local NEEDS = {
		SANITY_CHECK_TRASH = { "UNCOMMON", "RARE", "EPIC_BOE" },
		SANITY_CHECK_DUNGEON_BOSSES = { "UNCOMMON", "RARE" },
		SANITY_CHECK_RAID_BOSSES = { "UNCOMMON", "RARE", "EPIC_BOE" },
	}
	for _, flavor in ipairs({ "Vanilla", "TBC", "Camelot", "Mists" }) do
		local ns = loadFlavorAddon(flavor)
		for pool, needs in pairs(NEEDS) do
			local list, seen, counts = ns[pool], {}, {}
			check(type(list) == "table" and #list >= 20, ("%s %s has at least twenty drops"):format(flavor, pool))
			for _, row in ipairs(list or {}) do
				check(type(row[1]) == "number", ("%s %s rows start with an item id"):format(flavor, pool))
				check(KINDS[row[2]], ("%s %s row %s has a known kind"):format(flavor, pool, tostring(row[1])))
				check(not seen[row[1]], ("%s %s lists %s once"):format(flavor, pool, tostring(row[1])))
				seen[row[1]] = true
				counts[row[2]] = (counts[row[2]] or 0) + 1
			end
			for _, kind in ipairs(needs) do
				check((counts[kind] or 0) >= 4, ("%s %s has at least four %s"):format(flavor, pool, kind))
			end
		end
	end
end)

test("Automated Rolls ships on, and says so once", function()
	local ns, env = loadAddon()
	checkEqual(true, ns.db.profile.autoGreed, "on by default")
	local notice = ns.L["MESSAGE_AUTOMATED_ROLLS_ON"]
	local function noticesPrinted(printed)
		local count = 0
		for _, line in ipairs(printed or env.__state.prints) do
			if line:find(notice, 1, true) then
				count = count + 1
			end
		end
		return count
	end
	fire(ns, "PLAYER_LOGIN")
	checkEqual(1, noticesPrinted(), "the first login says so")
	fire(ns, "PLAYER_LOGIN")
	checkEqual(1, noticesPrinted(), "and only the first")

	local quiet, quietEnv = loadAddon()
	quiet.db.profile.autoGreed = false
	fire(quiet, "PLAYER_LOGIN")
	checkEqual(0, noticesPrinted(quietEnv.__state.prints), "nothing while it's off")
end)

test("Character Rules opens on the character being played, every time it's shown", function()
	local ns, env = loadAddon()
	local registryName = ns.OPTIONS_REGISTRY.CharacterRules
	local status = env.__state.dialogStatus[registryName]
	checkEqual("Aero - Realm", status and status.groups and status.groups.selected, "picked at registration")

	status.groups.selected = "Hippo - Realm"
	local panelFrame
	for _, entry in ipairs(env.__state.blizOptions) do
		if entry.appName == registryName then
			panelFrame = entry.frame
		end
	end
	for _, hook in ipairs(panelFrame.hooks.OnHide or {}) do
		hook()
	end
	checkEqual("Aero - Realm", status.groups.selected, "and picked again once the panel hides")
end)

test("each character saves its class for the list's colors", function()
	local ns = loadAddon(nil, function(loadingEnv)
		loadingEnv.__state.playerClassFile = "PRIEST"
	end)
	checkEqual("PRIEST", ns.db.char.classFile, "the class is saved at load")
end)

test("a WoW Forever load drops every character copied over from a realm client", function()
	local ns = loadAddon(nil, function(loadingEnv)
		loadingEnv.__state.characterKey = "Aero Bramblefoot"
		loadingEnv.__state.savedCharacters = {
			["Hippo Gogo"] = { classFile = "ROGUE", characterRules = { wanted = { STAT_STRENGTH = false } } },
			["Hippo - Mankrik"] = { classFile = "ROGUE", characterRules = { wanted = { STAT_INTELLECT = true } } },
			["Togo - Pagle"] = { classFile = "SHAMAN" },
		}
		loadingEnv.__state.savedProfiles = {
			["Hippo - Mankrik"] = {},
			["Togo - Pagle"] = {},
		}
		loadingEnv.__state.savedProfileKeys = {
			["Hippo - Mankrik"] = "Hippo - Mankrik",
			["Hippo Gogo"] = "Togo - Pagle",
		}
		loadingEnv.__state.savedNamespaces = {
			Extra = { char = { ["Hippo - Mankrik"] = {}, ["Hippo Gogo"] = {} } },
		}
	end)
	local sv = ns.db.sv
	checkEqual(nil, sv.profiles["Hippo - Mankrik"], "a realm character's own profile goes")
	check(sv.profiles["Togo - Pagle"] ~= nil, "unless a staying character still uses it")
	checkEqual(nil, sv.namespaces.Extra.char["Hippo - Mankrik"], "namespaces drop it too")
	check(sv.namespaces.Extra.char["Hippo Gogo"] ~= nil, "and keep the Forever character")
	check(sv.char["Aero Bramblefoot"] ~= nil, "the character being played stays")
	checkEqual(
		false,
		sv.char["Hippo Gogo"].characterRules.wanted.STAT_STRENGTH,
		"another Forever character keeps its rules"
	)
	checkEqual(nil, sv.char["Hippo - Mankrik"], "a realm character's section goes")
	checkEqual(nil, sv.char["Togo - Pagle"], "every realm's")
	checkEqual(nil, sv.profileKeys["Hippo - Mankrik"], "and its profile choice")
	checkEqual("Togo - Pagle", sv.profileKeys["Hippo Gogo"], "a Forever character's profile choice stays")
	check(sv.profiles.Default ~= nil, "other profiles stay")

	local panel = ns.BuildCharacterRulesOptions()
	checkEqual(nil, panel.args["Hippo - Mankrik"], "and Character Rules no longer lists it")
end)

test("a realm client drops characters copied over from WoW Forever and keeps every realm", function()
	local ns = loadAddon(nil, function(loadingEnv)
		loadingEnv.__state.savedCharacters = {
			["Hippo Gogo"] = { classFile = "ROGUE" },
			["Hippo - Mankrik"] = { classFile = "ROGUE" },
		}
		loadingEnv.__state.savedProfiles = { ["Hippo Gogo"] = {} }
		loadingEnv.__state.savedProfileKeys = { ["Hippo Gogo"] = "Hippo Gogo" }
	end)
	local sv = ns.db.sv
	checkEqual(nil, sv.profiles["Hippo Gogo"], "a Forever character's own profile goes")
	checkEqual(nil, sv.char["Hippo Gogo"], "a Forever character's section goes")
	checkEqual(nil, sv.profileKeys["Hippo Gogo"], "and its profile choice")
	check(sv.char["Hippo - Mankrik"] ~= nil, "a character on another realm stays")
	check(sv.char["Aero - Realm"] ~= nil, "and so does the one being played")
end)

--------------------------------------------------------------------------------
-- War-effort token defaults
--------------------------------------------------------------------------------

-- Every id the war-effort roll list covers, by the action it should ship with.
local WAR_EFFORT_NEED_IDENTIFIERS = {
	-- Zul'Gurub bijous
	19707,
	19708,
	19709,
	19710,
	19711,
	19712,
	19713,
	19714,
	19715,
	-- Zul'Gurub coins
	19698,
	19699,
	19700,
	19701,
	19702,
	19703,
	19704,
	19705,
	19706,
	-- Ahn'Qiraj scarabs
	20858,
	20859,
	20860,
	20861,
	20862,
	20863,
	20864,
	20865,
	-- AQ20 idols
	20866,
	20867,
	20868,
	20869,
	20870,
	20871,
	20872,
	20873,
	-- AQ40 idols (20880 is not a live item id)
	20874,
	20875,
	20876,
	20877,
	20878,
	20879,
	20881,
	20882,
	-- Scarab Bag and both coffer keys
	21156,
	21761,
	21762,
}

local WARTORN_SCRAP_IDENTIFIERS = { 22373, 22374, 22375, 22376 }

test("the shipped defaults cover every war-effort token with the intended action", function()
	local ns = loadAddon()
	local rollList = ns.db.profile.ignoredItemsSolo

	for _, itemIdentifier in ipairs(WAR_EFFORT_NEED_IDENTIFIERS) do
		checkEqual(ns.NEED, rollList[itemIdentifier], ("%d ships at Need"):format(itemIdentifier))
	end
	for _, itemIdentifier in ipairs(WARTORN_SCRAP_IDENTIFIERS) do
		checkEqual(ns.MANUAL, rollList[itemIdentifier], ("%d ships at Manual"):format(itemIdentifier))
	end
end)

--------------------------------------------------------------------------------
-- Merged Features: Shared Helpers
--------------------------------------------------------------------------------

--[[
    Item ids from this client's container data (Data/Vanilla), each chosen for
    the default it carries: a clam opens on sight, the junkbox and the two
    lockboxes wait on a lock, the gem sack is a raid drop, the footlocker holds
    unique quest items, and the crate holds a Bind on Pickup weapon. CUSTOM_BOX
    is in no data at all, for the items a player adds.
]]
local CLAM = 7973 -- Big-mouth Clam
local BATTERED_JUNKBOX = 16882 -- skill 1
local IRON_LOCKBOX = 4634 -- skill 70
local ORNATE_BRONZE_LOCKBOX = 4632 -- skill 1
local BLUE_SACK_OF_GEMS = 17962 -- default Ignore - Raid Boss
local PIRATES_FOOTLOCKER = 9276 -- default Ignore - Contains Unique
local WATERLOGGED_CRATE = 6352 -- default Ignore
local CUSTOM_BOX = 900001

local function itemLink(itemIdentifier, name, colorHex)
	return ("|cff%s|Hitem:%d::::::::60:::::|h[%s]|h|r"):format(colorHex or "ffffff", itemIdentifier, name)
end

local function putInBag(env, bagIndex, slotIndex, itemIdentifier, name, fields)
	local state = env.__state
	state.bags[bagIndex] = state.bags[bagIndex] or {}
	local slot = { itemId = itemIdentifier, name = name, link = itemLink(itemIdentifier, name) }
	for key, value in pairs(fields or {}) do
		slot[key] = value
	end
	state.bags[bagIndex][slotIndex] = slot
	return slot
end

local function printedContaining(env, needle)
	for _, line in ipairs(env.__state.prints) do
		if line:find(needle, 1, true) then
			return line
		end
	end
	return nil
end

local function printCount(env, needle)
	local count = 0
	for _, line in ipairs(env.__state.prints) do
		if line:find(needle, 1, true) then
			count = count + 1
		end
	end
	return count
end

local function soundsPlayed(env, kind, sound)
	local count = 0
	for _, entry in ipairs(env.__state.sounds) do
		if entry.kind == kind and entry.sound == sound then
			count = count + 1
		end
	end
	return count
end

--[[
    Automated Opening scans nothing until ns.WORLD_LOAD_DELAY after a login or
    reload, so a test first plays the login through, once per environment.
]]
local function finishWorldLoad(ns, env)
	if env.__state.worldLoaded then
		return
	end
	env.__state.worldLoaded = true
	fire(ns, "PLAYER_ENTERING_WORLD", true, false)
	Fake.advance(env, ns.WORLD_LOAD_DELAY)
end

-- A Fishing Pole (weapon subclass 20) in the main hand.
local FISHING_POLE = 6256
local SWORD_FOR_POLE_TEST = 2131
local function equipFishingPole(state)
	state.itemNames[FISHING_POLE] = { name = "Fishing Pole", itemType = "Weapon", classId = 2, subclassId = 20 }
	state.equipped[16] = itemLink(FISHING_POLE, "Fishing Pole")
end

local function scanAndTick(ns, env)
	finishWorldLoad(ns, env)
	ns.ScheduleOpeningScan(true)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
end

--------------------------------------------------------------------------------
-- Merged Features: Openable Items
--------------------------------------------------------------------------------

-- A default's reason belongs to the item, not the setting: it stays as the row's tag whatever the player sets.
test("each openable item starts from its data's default, and keeps its reason as a tag", function()
	local ns = loadAddon()
	local L = ns.L
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(CLAM), "a clam opens on sight")
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(IRON_LOCKBOX), "a lockbox is set to Open, and waits for its lock")
	checkEqual(ns.OPENING_IGNORE, ns:GetOpeningAction(BLUE_SACK_OF_GEMS), "a raid gem sack is ignored")
	checkEqual(ns.OPENING_IGNORE, ns:GetOpeningAction(PIRATES_FOOTLOCKER), "so is the footlocker with its unique items")
	checkEqual(ns.OPENING_IGNORE, ns:GetOpeningAction(WATERLOGGED_CRATE), "and the crate with its Bind on Pickup loot")
	checkEqual(nil, ns:GetOpeningAction(6948), "nothing outside the data is openable at all")

	local reasons = {
		{
			IRON_LOCKBOX,
			ns.OPENING_UNLOCKED,
			"Locked",
			"a lockbox",
		},
		{ BLUE_SACK_OF_GEMS, ns.OPENING_IGNORE_RAID, "OPENING_TAG_SEALED", "a raid drop" },
		{ WATERLOGGED_CRATE, ns.OPENING_IGNORE, "OPENING_TAG_SEALED", "a crate" },
		{
			PIRATES_FOOTLOCKER,
			ns.OPENING_IGNORE_UNIQUE,
			"OPENING_TAG_UNIQUE",
			"the footlocker",
		},
	}
	for _, reason in ipairs(reasons) do
		local itemIdentifier, default, tag, name = reason[1], reason[2], reason[3], reason[4]
		checkEqual(default, ns:GetOpeningDefault(itemIdentifier), name .. " keeps its data default, reason and all")
		checkEqual(L[tag] or tag, ns:GetOpeningTag(itemIdentifier), name .. " is tagged with its reason")
	end
	checkEqual(nil, ns:GetOpeningTag(CLAM), "a row with no reason has no tag")

	ns:SetOpeningAction(BLUE_SACK_OF_GEMS, ns.OPENING_OPEN)
	checkEqual(L["OPENING_TAG_SEALED"], ns:GetOpeningTag(BLUE_SACK_OF_GEMS), "a tag stays whatever the item is set to")
end)

test("every kind of Ignore leaves an item alone", function()
	local ns, env = loadAddon()
	for _, itemIdentifier in ipairs({ BLUE_SACK_OF_GEMS, PIRATES_FOOTLOCKER, WATERLOGGED_CRATE }) do
		checkEqual(
			ns.OPENING_IGNORE,
			ns:GetOpeningAction(itemIdentifier),
			("%d counts as ignored"):format(itemIdentifier)
		)
	end
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(CLAM), "a container set to Open doesn't")
	putInBag(env, 0, 1, BLUE_SACK_OF_GEMS, "Blue Sack of Gems")
	putInBag(env, 0, 2, PIRATES_FOOTLOCKER, "Pirate's Footlocker")
	putInBag(env, 0, 3, WATERLOGGED_CRATE, "Waterlogged Crate")
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "none of the three is opened")
end)

test("only the player's changes are saved, so new data reaches them", function()
	local ns = loadAddon()
	ns:SetOpeningAction(BLUE_SACK_OF_GEMS, ns.OPENING_OPEN)
	checkEqual(ns.OPENING_OPEN, ns.db.global.openingActions[BLUE_SACK_OF_GEMS], "a change is saved")
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(BLUE_SACK_OF_GEMS), "and read back")

	ns:SetOpeningAction(BLUE_SACK_OF_GEMS, ns.OPENING_IGNORE)
	checkEqual(nil, ns.db.global.openingActions[BLUE_SACK_OF_GEMS], "setting it back to its default saves nothing")

	ns:SetOpeningAction(IRON_LOCKBOX, ns.OPENING_OPEN)
	checkEqual(nil, ns.db.global.openingActions[IRON_LOCKBOX], "a lockbox's default is Open, so Open saves nothing")

	ns:SetOpeningAction(CLAM, ns.OPENING_IGNORE)
	ns:SetOpeningAction(IRON_LOCKBOX, ns.OPENING_IGNORE)
	ns:RestoreDefaultOpeningActions()
	checkEqual(nil, next(ns.db.global.openingActions), "Restore Defaults clears every change")

	ns:SetOpeningAction(6948, ns.OPENING_OPEN)
	checkEqual(nil, ns.db.global.openingActions[6948], "and an item off the list can't be set to open")
	ns:SetOpeningAction(CLAM, ns.OPENING_REMOVED)
	checkEqual(nil, ns.db.global.openingActions[CLAM], "nor can a dropdown remove an item")
	for _, reason in ipairs({ ns.OPENING_UNLOCKED, ns.OPENING_IGNORE_RAID, ns.OPENING_IGNORE_UNIQUE }) do
		ns:SetOpeningAction(CLAM, reason)
		checkEqual(nil, ns.db.global.openingActions[CLAM], "nor set a reason, which belongs to the data: " .. reason)
	end
end)

test("an item the data lacks can be added, and joins set to open", function()
	local ns, env = loadAddon()
	check(ns:AddOpeningItem(CUSTOM_BOX), "it joins the list")
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(CUSTOM_BOX), "set to Open")
	check(ns:GetOpenableItemList()[CUSTOM_BOX], "and is listed")
	putInBag(env, 0, 1, CUSTOM_BOX, "Custom Box")
	scanAndTick(ns, env)
	checkEqual(1, #env.__state.usedContainerItems, "Automated Opening opens it")

	ns:SetOpeningAction(CUSTOM_BOX, ns.OPENING_IGNORE)
	checkEqual(ns.OPENING_IGNORE, ns.db.global.openingActions[CUSTOM_BOX], "its setting is saved")
	check(ns:AddOpeningItem(CUSTOM_BOX), "adding it again")
	checkEqual(ns.OPENING_IGNORE, ns:GetOpeningAction(CUSTOM_BOX), "leaves its setting as it was")

	ns:RemoveOpeningItem(CUSTOM_BOX)
	checkEqual(nil, ns.db.global.openingActions[CUSTOM_BOX], "removing it leaves nothing saved")
	checkEqual(nil, ns:GetOpeningAction(CUSTOM_BOX), "and takes it off the list")
end)

test("a listed item the player removes is an ordinary item until added back", function()
	local ns, env = loadAddon()
	ns:RemoveOpeningItem(CLAM)
	checkEqual(ns.OPENING_REMOVED, ns.db.global.openingActions[CLAM], "the removal is saved")
	checkEqual(nil, ns:GetOpeningAction(CLAM), "it is off the list")
	check(not ns:GetOpenableItemList()[CLAM], "so it gets no row")
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "and is never opened")

	ns:RemoveOpeningItem(BLUE_SACK_OF_GEMS)
	checkEqual(nil, ns:GetOpeningAction(BLUE_SACK_OF_GEMS), "a removed Ignore row is no longer ignored")

	check(ns:AddOpeningItem(CLAM), "adding it back")
	checkEqual(nil, ns.db.global.openingActions[CLAM], "clears the removal")
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(CLAM), "and its default returns")
end)

test("gear and bags can't be added, since using one equips it", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[900002] = { name = "Shiny Sword", equipLocation = "INVTYPE_WEAPON" }
	state.itemNames[900003] = { name = "Small Pack", equipLocation = "INVTYPE_BAG" }
	state.itemNames[900004] = { name = "Some Box", equipLocation = "INVTYPE_NON_EQUIP_IGNORE" }
	state.itemsNotOnClient[900005] = true
	check(not ns:AddOpeningItem(900002), "a weapon is refused")
	check(not ns:AddOpeningItem(900003), "so is a bag")
	checkEqual(nil, ns:GetOpeningAction(900002), "and neither joins the list")
	check(ns:AddOpeningItem(900004), "an unequippable item on a Retail-engine client joins")
	check(not ns:AddOpeningItem(900005), "and an item this client lacks can't")
	checkEqual(nil, ns.db.global.openingActions[900005], "nor is it saved")
end)

test("Restore Defaults brings removed items back and sends added ones away", function()
	local ns = loadAddon()
	ns:AddOpeningItem(CUSTOM_BOX)
	ns:RemoveOpeningItem(CLAM)
	ns:SetOpeningAction(IRON_LOCKBOX, ns.OPENING_IGNORE)
	ns:RestoreDefaultOpeningActions()
	checkEqual(nil, ns:GetOpeningAction(CUSTOM_BOX), "the added item is gone")
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(CLAM), "the removed one is back at its default")
	checkEqual(ns.OPENING_OPEN, ns:GetOpeningAction(IRON_LOCKBOX), "and the changed one too")
end)

test("the openable items panel adds, removes and sets items, each with its own dropdown", function()
	local ns, env = loadAddon()
	env.__state.itemsNotOnClient[CLAM] = true
	local function ListArgs()
		return ns.BuildOpenableItemsOptions().args.itemList.args
	end
	local listArgs = ListArgs()
	local addItem = listArgs.addRow.args.addItemInput
	check(addItem ~= nil, "there is an add box")
	local row = listArgs["item_" .. IRON_LOCKBOX]
	check(row ~= nil, "a lockbox has a row")
	checkEqual(ns.OPENING_OPEN, row.args.action.get(), "its dropdown shows its default, Open")
	checkEqual(2, #ns.OPENING_ACTION_ORDER, "the dropdown offers two choices")
	for _, action in ipairs({ ns.OPENING_OPEN, ns.OPENING_IGNORE }) do
		check(row.args.action.values[action] ~= nil, "the dropdown offers " .. action)
	end
	checkEqual(ns.ROLL_ACTION_DROPDOWN_WIDTH, row.args.action.width, "as narrow as the Item Overrides dropdowns")
	check(row.args.tag.name:find("Locked", 1, true) ~= nil, "the row is tagged Locked")
	check(row.args.tag.name:find(ns.GetColor("HELP"), 1, true) ~= nil, "in silver")
	check(row.args.label.order < row.args.tag.order, "after the item")
	check(row.args.tag.order < row.args.action.order, "before the dropdown")
	checkEqual(" ", listArgs["item_" .. ORNATE_BRONZE_LOCKBOX] and " " or nil, "every listed row gets a tag cell")
	check(row.args.remove ~= nil, "each row has a remove icon")
	check(row.args.remove.confirm, "which confirms, since the row carries a setting")
	checkNear(
		ns.OPTIONS_ROW_WIDTH,
		row.args.label.width + row.args.tag.width + row.args.action.width + row.args.remove.width,
		"and the row spends the full width"
	)
	checkEqual(nil, listArgs["item_" .. CLAM], "an item this client doesn't have gets no row")

	row.args.action.set(nil, ns.OPENING_IGNORE)
	checkEqual(ns.OPENING_IGNORE, ns:GetOpeningAction(IRON_LOCKBOX), "the dropdown sets the item's action")
	check(ListArgs()["item_" .. IRON_LOCKBOX].args.tag.name:find("Locked", 1, true) ~= nil, "tag and all")

	addItem.set(nil, ("|Hitem:%d|h[Custom Box]|h"):format(CUSTOM_BOX))
	check(ListArgs()["item_" .. CUSTOM_BOX] ~= nil, "a dragged-in item gets a row")

	row.args.remove.func()
	checkEqual(nil, ListArgs()["item_" .. IRON_LOCKBOX], "and a removed one loses its row")

	env.__state.itemNames[900002] = { name = "Shiny Sword", equipLocation = "INVTYPE_WEAPON" }
	addItem.set(nil, "900002")
	checkEqual(nil, ListArgs()["item_900002"], "a weapon gets no row")
	check(printedContaining(env, "Shiny Sword") ~= nil, "and the player is told why")
end)

--------------------------------------------------------------------------------
-- Merged Features: Automated Opening
--------------------------------------------------------------------------------

test("automated opening opens a container set to open", function()
	local ns, env = loadAddon()
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	checkEqual(1, #env.__state.usedContainerItems, "the clam was opened")
	checkEqual(1, env.__state.usedContainerItems[1].slot, "from its own slot")
end)

test("an item set to ignore is never opened", function()
	local ns, env = loadAddon()
	putInBag(env, 0, 1, BLUE_SACK_OF_GEMS, "Blue Sack of Gems")
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "the gem sack stays shut")
end)

test("opening waits out an item under the cursor, then carries on by itself", function()
	local ns, env = loadAddon()
	local hovering = true
	env.GameTooltip.IsShown = function()
		return hovering
	end
	env.GameTooltip.GetItem = function()
		if hovering then
			return "Linen Cloth", "|Hitem:2589|h[Linen Cloth]|h"
		end
		return nil
	end
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(0, #env.__state.usedContainerItems, "nothing opens while the player looks at an item")

	hovering = false
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #env.__state.usedContainerItems, "the clam opens once the tooltip hides, with no bag event")
end)

test("a scan during a cast still starts the tick, which opens once the cast ends", function()
	local ns, env = loadAddon()
	env.__state.casting = true
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(0, #env.__state.usedContainerItems, "nothing opens mid-cast")

	env.__state.casting = false
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #env.__state.usedContainerItems, "the clam opens once the cast ends, with no bag event")
end)

test("opening waits out a spell held for its target, then carries on by itself", function()
	local ns, env = loadAddon()
	env.__state.spellTargeting = true
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(0, #env.__state.usedContainerItems, "nothing opens while a spell waits for its target")

	env.__state.spellTargeting = false
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #env.__state.usedContainerItems, "the clam opens once the spell is cast or cancelled")
end)

test("with automated opening off nothing opens", function()
	local ns, env = loadAddon()
	ns.db.profile.autoOpen = false
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "the clam stays shut")
end)

test("a container above the player's level waits for the level, then opens on the level-up", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[CLAM] = { name = "Big-mouth Clam", minLevel = 30 }
	state.playerLevel = 12
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	Fake.advance(env, 5)
	checkEqual(0, #state.usedContainerItems, "a level 30 container is never tried at level 12")

	state.playerLevel = 30
	fire(ns, "PLAYER_LEVEL_UP", 30)
	Fake.advance(env, ns.SCAN_DEBOUNCE)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #state.usedContainerItems, "and it opens once the player reaches it")
end)

test("a container the game keeps refusing is set aside after three tries, until a level-up", function()
	local ns, env = loadAddon()
	local state = env.__state
	-- The fake bag never empties and no loot window answers, as when the game refuses the open.
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	for _ = 1, 40 do
		Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	end
	checkEqual(ns.OPEN_REFUSAL_LIMIT, #state.usedContainerItems, "it is tried three times, a second apart")

	ns.ScheduleOpeningScan(true)
	Fake.advance(env, 5)
	checkEqual(ns.OPEN_REFUSAL_LIMIT, #state.usedContainerItems, "and a later scan leaves it alone")

	fire(ns, "PLAYER_LEVEL_UP", 61)
	Fake.advance(env, ns.SCAN_DEBOUNCE)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(ns.OPEN_REFUSAL_LIMIT + 1, #state.usedContainerItems, "a level-up gives it another try")
end)

--[[
    The game can refuse the loot (a unique item already carried) and close the
    window with the container still in its slot. That is a refusal too, or the
    container reopens forever.
]]
test("a container whose loot window closes with it still in the bag is set aside", function()
	local ns, env = loadAddon()
	local state = env.__state
	local useContainerItem = env.C_Container.UseContainerItem
	env.C_Container.UseContainerItem = function(bagIndex, slotIndex)
		useContainerItem(bagIndex, slotIndex)
		fire(ns, "LOOT_READY")
		-- The refused loot closes the window a moment later; the container stays put.
		env.C_Timer.After(0.1, function()
			fire(ns, "LOOT_CLOSED")
		end)
	end
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	for _ = 1, 40 do
		Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	end
	local tries = #state.usedContainerItems
	check(tries >= ns.OPEN_REFUSAL_LIMIT, "it is tried at least three times")
	check(tries <= ns.OPEN_REFUSAL_LIMIT * 4, "and then left alone, not reopened forever")

	ns.ScheduleOpeningScan(true)
	Fake.advance(env, 5)
	checkEqual(tries, #state.usedContainerItems, "a later scan leaves it alone")
end)

test("a stack opened one at a time, each window closing, is never set aside", function()
	local ns, env = loadAddon()
	local state = env.__state
	local slot
	local useContainerItem = env.C_Container.UseContainerItem
	env.C_Container.UseContainerItem = function(bagIndex, slotIndex)
		useContainerItem(bagIndex, slotIndex)
		fire(ns, "LOOT_READY")
		-- The loot is taken a moment later, using up one clam, and the window closes.
		env.C_Timer.After(0.1, function()
			slot.count = slot.count - 1
			if slot.count == 0 then
				state.bags[bagIndex][slotIndex] = nil
			end
			fire(ns, "LOOT_CLOSED")
		end)
	end
	slot = putInBag(env, 0, 1, CLAM, "Big-mouth Clam", { count = 8 })
	scanAndTick(ns, env)
	for _ = 1, 80 do
		Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	end
	checkEqual(8, #state.usedContainerItems, "every clam in the stack is opened")
end)

test("an open the game takes is never counted as refused", function()
	local ns, env = loadAddon()
	local state = env.__state
	local useContainerItem = env.C_Container.UseContainerItem
	env.C_Container.UseContainerItem = function(bagIndex, slotIndex)
		useContainerItem(bagIndex, slotIndex)
		fire(ns, "LOOT_OPENED", true)
	end
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam", { count = 20 })
	scanAndTick(ns, env)
	for _ = 1, 20 do
		Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	end
	check(#state.usedContainerItems > ns.OPEN_REFUSAL_LIMIT + 1, "a stack keeps opening while each open is answered")
end)

test("a locked box waits for its lock whatever it is set to, then opens once picked", function()
	local ns, env = loadAddon()
	local slot = putInBag(env, 0, 1, BATTERED_JUNKBOX, "Battered Junkbox", { locked = true })
	ns:SetOpeningAction(BATTERED_JUNKBOX, ns.OPENING_OPEN)
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "a locked box set to Open is not tried")

	slot.locked = false
	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_LOCK)
	Fake.advance(env, ns.PICK_LOCK_RESCAN_DELAY)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #env.__state.usedContainerItems, "the picked box opens after the lock settles")
end)

test("opening pauses below the free-slot line and says so, then resumes", function()
	local ns, env = loadAddon()
	local state = env.__state
	-- A login with full bags pauses without a line; this is the bags filling up later.
	finishWorldLoad(ns, env)
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	state.freeSlotsPerBag = 0
	scanAndTick(ns, env)
	checkEqual(0, #state.usedContainerItems, "nothing opens with the bags full")
	check(ns:IsAutomatedOpeningPaused(), "opening reports itself paused")
	check(
		printedContaining(env, ns.L["MESSAGE_OPENING_PAUSED"]:format(ns.MIN_FREE_SLOTS)) ~= nil,
		"and names the free slots it waits for"
	)

	state.freeSlotsPerBag = 4
	scanAndTick(ns, env)
	check(not ns:IsAutomatedOpeningPaused(), "room again lifts the pause")
	check(printedContaining(env, ns.L["MESSAGE_OPENING_RESUMED"]) ~= nil, "and says so")
	checkEqual(1, #state.usedContainerItems, "and the clam opens")
end)

test("opening waits out the login delay, even when bag events fire first", function()
	local ns, env = loadAddon()
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	fire(ns, "PLAYER_ENTERING_WORLD", true, false)
	fire(ns, "BAG_UPDATE_DELAYED")
	Fake.advance(env, 1)
	checkEqual(0, #env.__state.usedContainerItems, "nothing opens in the first seconds after login")
	Fake.advance(env, ns.WORLD_LOAD_DELAY)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #env.__state.usedContainerItems, "and the clam opens once the delay has passed")
end)

test("a pause line the loading screen held back still goes out", function()
	local ns, env = loadAddon()
	local state = env.__state
	finishWorldLoad(ns, env)
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	state.freeSlotsPerBag = 0
	fire(ns, "LOADING_SCREEN_DISABLED")
	ns.ScheduleOpeningScan(true)
	local pausedLine = ns.L["MESSAGE_OPENING_PAUSED"]:format(ns.MIN_FREE_SLOTS)
	checkEqual(nil, printedContaining(env, pausedLine), "nothing prints inside the quiet window")
	Fake.advance(env, 5)
	ns.ScheduleOpeningScan(true)
	check(printedContaining(env, pausedLine) ~= nil, "the next scan after it says opening is paused")
end)

test("each hold-off names itself for the menu", function()
	local ns, env = loadAddon()
	local state = env.__state
	finishWorldLoad(ns, env)
	checkEqual(nil, ns:GetAutomatedOpeningHold(), "nothing holds it on its own")
	ns.db.profile.autoOpenGroup = "SOLO_ONLY"
	state.inGroup = true
	checkEqual("GROUP", ns:GetAutomatedOpeningHold(), "a group with Solo Only")
	ns.db.profile.autoOpenWhere = "OUTSIDE_INSTANCES"
	state.inInstance = true
	checkEqual("INSTANCE", ns:GetAutomatedOpeningHold(), "an instance with Outside Instances")
	equipFishingPole(state)
	checkEqual("FISHING", ns:GetAutomatedOpeningHold(), "a fishing pole")
end)

test("each hold-off keeps containers shut", function()
	local cases = {
		{
			"inside an instance with Where set to Outside Instances",
			function(ns, state)
				ns.db.profile.autoOpenWhere = "OUTSIDE_INSTANCES"
				state.inInstance = true
			end,
		},
		{
			"in a group with Group set to Solo Only",
			function(ns, state)
				ns.db.profile.autoOpenGroup = "SOLO_ONLY"
				state.inGroup = true
			end,
		},
		{
			"with a fishing pole equipped and With Fishing Pole Equipped off",
			function(_, state)
				equipFishingPole(state)
			end,
		},
		{
			"in combat",
			function(_, state)
				state.inCombat = true
			end,
		},
		{
			"while stealthed",
			function(_, state)
				state.stealthed = true
			end,
		},
		{
			"while Shadowmelded",
			function(ns, state)
				state.playerAuras[ns.SPELLS.SHADOWMELD] = { spellId = ns.SPELLS.SHADOWMELD }
			end,
		},
		{
			"while auras read secret, so Shadowmeld can't be ruled out",
			function(_, state)
				state.secretAuras = true
			end,
		},
		{
			"while casts read secret, so a cast can't be ruled out",
			function(_, state)
				state.secretCasts = true
			end,
		},
		{
			"while a vendor window is open",
			function(_, state)
				state.shownFrames.MerchantFrame = true
			end,
		},
		{
			"while WoW Forever's auction house is open",
			function(_, state)
				state.shownFrames.AuctionHouseFrame = true
			end,
		},
		{
			"while a loot window is open",
			function(_, state)
				state.shownFrames.LootFrame = true
			end,
		},
	}
	for _, case in ipairs(cases) do
		local ns, env = loadAddon()
		putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
		case[2](ns, env.__state)
		scanAndTick(ns, env)
		checkEqual(0, #env.__state.usedContainerItems, "nothing opens " .. case[1])
	end
end)

test("a hold that rescans when it lifts skips the bag walk, and lifting it opens", function()
	local cases = {
		{
			"Outside Instances inside an instance",
			function(ns, state)
				ns.db.profile.autoOpenWhere = "OUTSIDE_INSTANCES"
				state.inInstance = true
			end,
			function(ns, env)
				env.__state.inInstance = false
				fire(ns, "PLAYER_ENTERING_WORLD", false, false)
			end,
		},
		{
			"Solo Only in a group",
			function(ns, state)
				ns.db.profile.autoOpenGroup = "SOLO_ONLY"
				state.inGroup = true
			end,
			function(ns, env)
				env.__state.inGroup = false
				fire(ns, "GROUP_ROSTER_UPDATE")
			end,
		},
		{
			"too few free bag slots",
			function(_, state)
				state.freeSlotsPerBag = 0
			end,
			function(ns, env)
				env.__state.freeSlotsPerBag = 4
				fire(ns, "BAG_UPDATE_DELAYED")
			end,
		},
	}
	for _, case in ipairs(cases) do
		local ns, env = loadAddon()
		local state = env.__state
		putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
		finishWorldLoad(ns, env)
		case[2](ns, state)
		fire(ns, "GROUP_ROSTER_UPDATE")
		local bagReads = 0
		local readSlots = env.C_Container.GetContainerNumSlots
		env.C_Container.GetContainerNumSlots = function(...)
			bagReads = bagReads + 1
			return readSlots(...)
		end
		ns.ScheduleOpeningScan(true)
		checkEqual(0, bagReads, "no bag is read with " .. case[1])
		case[3](ns, env)
		Fake.advance(env, 5)
		Fake.advance(env, ns.OPEN_TICK_INTERVAL)
		checkEqual(1, #state.usedContainerItems, "and lifting it opens the clam, after " .. case[1])
	end
end)

test("a container above the player's level is set aside untried, even with the item cache cold", function()
	local ns, env = loadAddon()
	local ROCKSCALE_COD = 21164
	checkEqual(25, ns.OPENABLE_ITEM_LEVELS[ROCKSCALE_COD], "the flavor folder knows its level")
	env.__state.itemNames[ROCKSCALE_COD] = nil
	env.__state.playerLevel = 10
	putInBag(env, 0, 1, ROCKSCALE_COD, "Bloated Rockscale Cod")
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "nothing is tried below its level")
	env.__state.playerLevel = 25
	fire(ns, "PLAYER_LEVEL_UP", 25)
	Fake.advance(env, 5)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #env.__state.usedContainerItems, "and it opens at its level")
end)

test("With Fishing Pole Equipped starts off, and turned on lets opening run with a pole in hand", function()
	local ns, env = loadAddon()
	checkEqual(false, ns.db.profile.autoOpenWithFishingPole, "the setting starts off")
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	equipFishingPole(env.__state)
	ns.db.profile.autoOpenWithFishingPole = true
	scanAndTick(ns, env)
	checkEqual(1, #env.__state.usedContainerItems, "the clam opens while fishing once the player opts in")
end)

test("a fishing pole holds opening once told, and taking it off resumes without a bag event", function()
	local ns, env = loadAddon()
	local state = env.__state
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	putInBag(env, 0, 2, CLAM, "Big-mouth Clam")
	equipFishingPole(state)
	scanAndTick(ns, env)
	checkEqual(0, #state.usedContainerItems, "nothing opens with the pole in hand")
	local notice = ns.L["MESSAGE_OPENING_FISHING_POLE"]
	checkEqual(1, printCount(env, notice), "the player is told where to change it")
	Fake.advance(env, 60)
	scanAndTick(ns, env)
	checkEqual(1, printCount(env, notice), "and told only once a session")

	state.equipped[ns.INVENTORY_SLOT_MAIN_HAND] = nil
	fire(ns, "PLAYER_EQUIPMENT_CHANGED", ns.INVENTORY_SLOT_MAIN_HAND, true)
	Fake.advance(env, ns.SCAN_DEBOUNCE)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #state.usedContainerItems, "taking the pole off resumes opening")
end)

--[[
    Open Now sets aside a hold the player chose, opens what waits one at a
    time, stacks in full, and the hold is back once they are open. Full bags
    are never set aside.
]]
test("Open Now opens what waits under a fishing pole, then the hold comes back", function()
	local ns, env = loadAddon()
	local state = env.__state
	-- An open uses one container, as the game's does.
	local use = env.C_Container.UseContainerItem
	env.C_Container.UseContainerItem = function(bagIndex, slotIndex)
		use(bagIndex, slotIndex)
		local slot = state.bags[bagIndex][slotIndex]
		if slot.count and slot.count > 1 then
			slot.count = slot.count - 1
		else
			state.bags[bagIndex][slotIndex] = nil
		end
	end
	local function settle()
		for _ = 1, 60 do
			Fake.advance(env, 0.5)
		end
	end
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam", { count = 2 })
	putInBag(env, 0, 2, CLAM, "Big-mouth Clam")
	checkEqual(0, ns.CountOpenNow(), "nothing to count while no hold stands in the way")
	equipFishingPole(state)
	scanAndTick(ns, env)
	checkEqual(0, #state.usedContainerItems, "the pole holds opening")
	checkEqual(3, ns.CountOpenNow(), "three wait, the stack counted in full")

	ns.OpenNow()
	settle()
	checkEqual(3, #state.usedContainerItems, "Open Now opens all three, one at a time")
	checkEqual(0, ns.CountOpenNow(), "and none is left")

	putInBag(env, 0, 3, CLAM, "Big-mouth Clam")
	ns.ScheduleOpeningScan(true)
	settle()
	checkEqual(3, #state.usedContainerItems, "a clam that arrives after waits: the hold is back")

	state.freeSlotsPerBag = 0
	ns.ScheduleOpeningScan(true)
	checkEqual(0, ns.CountOpenNow(), "with the bags full there is nothing to count")
	ns.OpenNow()
	settle()
	checkEqual(3, #state.usedContainerItems, "and Open Now never opens into full bags")
end)

test("Open Now finishes a stack even when each loot window closes before its recheck", function()
	local ns, env = loadAddon()
	local state = env.__state
	local use = env.C_Container.UseContainerItem
	env.C_Container.UseContainerItem = function(bagIndex, slotIndex)
		use(bagIndex, slotIndex)
		local slot = state.bags[bagIndex][slotIndex]
		if slot.count and slot.count > 1 then
			slot.count = slot.count - 1
		else
			state.bags[bagIndex][slotIndex] = nil
		end
		-- The server answers a moment later, and Speedy Loot empties the window well inside the recheck delay.
		env.C_Timer.After(0.05, function()
			fire(ns, "LOOT_READY")
			fire(ns, "LOOT_CLOSED")
		end)
	end
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam", { count = 3 })
	equipFishingPole(state)
	scanAndTick(ns, env)
	checkEqual(3, ns.CountOpenNow(), "a stack of three waits behind the pole")

	ns.OpenNow()
	for _ = 1, 60 do
		Fake.advance(env, 0.5)
	end
	checkEqual(3, #state.usedContainerItems, "Open Now opens the whole stack")
	checkEqual(0, ns.CountOpenNow(), "and none is left")

	putInBag(env, 0, 2, CLAM, "Big-mouth Clam")
	ns.ScheduleOpeningScan(true)
	for _ = 1, 60 do
		Fake.advance(env, 0.5)
	end
	checkEqual(3, #state.usedContainerItems, "then the hold is back")
end)

test("the menu offers Open Now under the hold's note, with how many wait", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	local function openNow()
		local entries = ns.BuildMenuEntries()
		for index, entry in ipairs(entries) do
			if entry.left == L["MENU_OPEN_NOW"] then
				return entry, entries[index - 1]
			end
		end
	end
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	putInBag(env, 0, 2, CLAM, "Big-mouth Clam")
	checkEqual(nil, openNow(), "no Open Now while opening runs")
	equipFishingPole(state)
	local row, before = openNow()
	checkEqual("action", row and row.kind, "a blue action row while the pole holds opening")
	checkEqual(L["MENU_OPENING_FISHING_POLE"], before and before.left, "right under the hold's note")
	checkEqual(L["MENU_OPEN_NOW_COUNT"]:format(2), row.right, "saying how many wait")
	checkEqual(true, row.closes, "it closes the menu")
	checkEqual(ns.OpenNow, row.onClick, "and opens them")
	state.bags[0][2] = nil
	checkEqual(L["MENU_OPEN_NOW_COUNT_ONE"]:format(1), (openNow()).right, "one, in the singular")
	state.bags[0][1] = nil
	checkEqual(nil, openNow(), "gone while nothing waits")
end)

test("an ordinary main-hand weapon doesn't hold opening", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[SWORD_FOR_POLE_TEST] = { name = "Shortsword", itemType = "Weapon", classId = 2, subclassId = 7 }
	state.equipped[ns.INVENTORY_SLOT_MAIN_HAND] = itemLink(SWORD_FOR_POLE_TEST, "Shortsword")
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	checkEqual(1, #state.usedContainerItems, "the clam opens")
	checkEqual(0, printCount(env, ns.L["MESSAGE_OPENING_FISHING_POLE"]), "and no fishing notice prints")
end)

test("opening waits for an open loot window and resumes once it closes", function()
	local ns, env = loadAddon()
	local state = env.__state
	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	state.shownFrames.LootFrame = true
	scanAndTick(ns, env)
	checkEqual(0, #state.usedContainerItems, "nothing opens while the loot window is up")

	state.shownFrames.LootFrame = false
	fire(ns, "LOOT_CLOSED")
	-- A corpse's window only schedules the debounced scan; an open's own window rescans at once.
	Fake.advance(env, ns.SCAN_DEBOUNCE)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(1, #state.usedContainerItems, "and the clam opens once it closes, without waiting on a bag event")
end)

test("a full bag hit by GogoLoot's own open pauses opening once, with the character's own voice line", function()
	local ns, env = loadAddon()
	fire(ns, "UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	checkEqual(0, printCount(env, env.ERR_INV_FULL), "a full bag with no open in flight is the game's to report")
	checkEqual(0, soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.BAG_FULL_BY_RACE.Human[2]), "so no voice line either")

	putInBag(env, 0, 1, CLAM, "Big-mouth Clam")
	scanAndTick(ns, env)
	fire(ns, "UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	check(ns:IsAutomatedOpeningPaused(), "opening pauses")
	checkEqual(1, printCount(env, env.ERR_INV_FULL), "the player is told, in the game's own words")
	checkEqual(1, soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.BAG_FULL_BY_RACE.Human[2]), "in their race's voice")

	fire(ns, "UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	checkEqual(1, printCount(env, env.ERR_INV_FULL), "and not again inside the cooldown")

	fire(ns, "UI_ERROR_MESSAGE", 999, "Something else.")
	checkEqual(
		1,
		soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.BAG_FULL_BY_RACE.Human[2]),
		"another error is not a full bag"
	)
end)

test("locked items lists the waiting boxes by name, one row per box", function()
	local ns, env = loadAddon()
	putInBag(env, 0, 1, IRON_LOCKBOX, "Iron Lockbox", { locked = true })
	putInBag(env, 0, 2, BATTERED_JUNKBOX, "Battered Junkbox", { locked = true })
	putInBag(env, 1, 1, BATTERED_JUNKBOX, "Battered Junkbox", { locked = true })
	putInBag(env, 1, 2, ORNATE_BRONZE_LOCKBOX, "Ornate Bronze Lockbox")
	putInBag(env, 1, 3, BLUE_SACK_OF_GEMS, "Blue Sack of Gems", { locked = true })

	local rows = ns.GetLockedBoxes()
	checkEqual(2, #rows, "two kinds of box wait; unlocked and ignored ones don't")
	checkEqual("Battered Junkbox", rows[1].name, "sorted by name")
	checkEqual(2, rows[1].count, "with a count per kind")
	checkEqual("Iron Lockbox", rows[2].name, "then the next name")
end)

test("the menu lists the containers kept sealed inside Automated Opening, with their reason", function()
	local ns, env = loadAddon()
	local L = ns.L
	putInBag(env, 0, 1, BLUE_SACK_OF_GEMS, "Blue Sack of Gems")
	putInBag(env, 0, 2, BLUE_SACK_OF_GEMS, "Blue Sack of Gems")
	putInBag(env, 0, 3, IRON_LOCKBOX, "Iron Lockbox")

	local rows = ns.GetSealedContainers()
	checkEqual(1, #rows, "only the Ignore container, not the one it opens")
	checkEqual(2, rows[1].count, "with its count")
	checkEqual(L["OPENING_TAG_SEALED"], rows[1].tag, "and its reason tag")

	local function SealedRow()
		for _, entry in ipairs(ns.BuildMenuEntries()) do
			if entry.kind == "item" and entry.right == L["OPENING_TAG_SEALED"] then
				return entry
			end
		end
	end
	ns.db.profile.autoOpen = true
	local row = SealedRow()
	check(row ~= nil and row.left:find("Blue Sack of Gems", 1, true) ~= nil, "drawn in the block")
	checkEqual("MUTED", row and row.rightColor, "its reason in gray")
	ns.db.profile.autoOpen = false
	checkEqual(nil, SealedRow(), "and gone while opening is off")
end)

test("the menu says why containers stay sealed, a gray line for each reason on show", function()
	local GEMS = { BLUE_SACK_OF_GEMS, "Blue Sack of Gems" }
	local FOOTLOCKER = { PIRATES_FOOTLOCKER, "Pirate's Footlocker" }
	local PLAIN_CLAM = { CLAM, "Big-mouth Clam" }
	for _, case in ipairs({
		{ name = "sell sealed", bags = { GEMS }, notes = { "MENU_SEALED_NOTE" } },
		{ name = "may hold a unique", bags = { FOOTLOCKER }, notes = { "MENU_UNIQUE_NOTE" } },
		{ name = "both", bags = { FOOTLOCKER, GEMS }, notes = { "MENU_SEALED_NOTE", "MENU_UNIQUE_NOTE" } },
		{ name = "ignored by the player", bags = { PLAIN_CLAM }, notes = {} },
		{ name = "opening off", bags = { FOOTLOCKER, GEMS }, notes = {}, off = true },
	}) do
		local ns, env = loadAddon()
		local L = ns.L
		ns.db.profile.autoOpen = not case.off
		ns:SetOpeningAction(CLAM, ns.OPENING_IGNORE)
		for slotIndex, item in ipairs(case.bags) do
			putInBag(env, 0, slotIndex, item[1], item[2])
		end
		local notes, itemAt, noteAt = {}, 0, math.huge
		for index, entry in ipairs(ns.BuildMenuEntries()) do
			if entry.kind == "item" then
				itemAt = index
			elseif entry.left == L["MENU_SEALED_NOTE"] or entry.left == L["MENU_UNIQUE_NOTE"] then
				checkEqual("note", entry.kind, case.name .. ": in gray")
				notes[#notes + 1] = entry.left
				noteAt = math.min(noteAt, index)
			end
		end
		checkEqual(#case.notes, #notes, case.name .. ": how many reasons")
		for index, key in ipairs(case.notes) do
			checkEqual(L[key], notes[index], case.name .. ": reason " .. index)
		end
		check(itemAt < noteAt, case.name .. ": under the containers")
	end
end)

test("looting a lockbox says it will open once unlocked, for a rogue by default", function()
	local ns, env = loadAddon()
	local link = itemLink(BATTERED_JUNKBOX, "Battered Junkbox")
	local expected = ns.L["MESSAGE_ITEM_WILL_AUTO_OPEN"]:format(link)

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	checkEqual(nil, printedContaining(env, expected), "a warrior isn't told by default")

	env.__state.playerClassFile = "ROGUE"
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	check(printedContaining(env, expected) ~= nil, "a rogue is")

	ns.db.profile.autoOpen = false
	env.__state.prints = {}
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	checkEqual(nil, printedContaining(env, expected), "and nobody is promised an opening that's switched off")
end)

test("looting an ignored container says so once, and never for someone else's loot", function()
	local ns, env = loadAddon()
	local link = itemLink(WATERLOGGED_CRATE, "Waterlogged Crate")
	local expected = ns.L["MESSAGE_ITEM_IGNORED"]:format(link)

	fire(ns, "CHAT_MSG_LOOT", "Hippobob receives loot: " .. link .. ".")
	checkEqual(0, printCount(env, expected), "someone else's loot is not ours")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	checkEqual(1, printCount(env, expected), "one notice inside the cooldown")
end)

test("with Automated Opening off, looting an ignored container says nothing", function()
	local ns, env = loadAddon()
	ns.db.profile.autoOpen = false
	local link = itemLink(WATERLOGGED_CRATE, "Waterlogged Crate")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	checkEqual(
		0,
		printCount(env, ns.L["MESSAGE_ITEM_IGNORED"]:format(link)),
		"no notice speaks for a feature that's off"
	)
end)

test("the Openables List's off note doesn't depend on Speedy Loot", function()
	local ns = loadAddon()
	ns.db.profile.autoOpen = false
	local function Note()
		local name = ns.BuildOpenableItemsOptions().args.featureOffNote.name
		return type(name) == "function" and name() or name
	end
	check(Note():find(ns.L["TAB_AUTOMATED_OPENING"], 1, true) ~= nil, "the list isn't used with opening off")
	ns.db.global.speedyLoot = false
	check(Note():find(ns.L["TAB_AUTOMATED_OPENING"], 1, true) ~= nil, "whatever Speedy Loot is set to")
end)

test("each Ignore that gives a reason says it when its container is looted", function()
	local ns, env = loadAddon()
	local sackLink = itemLink(BLUE_SACK_OF_GEMS, "Blue Sack of Gems")
	local footlockerLink = itemLink(PIRATES_FOOTLOCKER, "Pirate's Footlocker")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(sackLink))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(footlockerLink))
	check(
		printedContaining(env, ns.L["MESSAGE_ITEM_IGNORED_RAID"]:format(sackLink)) ~= nil,
		"a raid boss container says it stays unopened to trade or sell"
	)
	check(
		printedContaining(env, ns.L["MESSAGE_ITEM_IGNORED_UNIQUE"]:format(footlockerLink)) ~= nil,
		"a container of a unique item says so"
	)
	checkEqual(0, printCount(env, ns.L["MESSAGE_ITEM_IGNORED"]:format(sackLink)), "neither gets the plain notice")

	ns.db.profile.openingIgnoreNotifications = false
	env.__state.prints = {}
	Fake.advance(env, ns.ITEM_ANNOUNCE_COOLDOWN + 1)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(sackLink))
	checkEqual(0, printCount(env, sackLink), "and the Ignore Notifications switch silences them all")
end)

--------------------------------------------------------------------------------
-- Merged Features: Speedy Loot
--------------------------------------------------------------------------------

local function openLootWindow(env, slots)
	env.__state.lootSlots = slots
end

test("speedy loot takes everything and keeps the window from flashing", function()
	local ns, env = loadAddon()
	env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1 }
	openLootWindow(env, {
		{ link = itemLink(2589, "Linen Cloth") },
		{ slotType = 2 },
	})
	fire(ns, "LOOT_READY")
	checkEqual(2, #env.__state.lootedSlots, "both slots were looted")
	checkEqual(2, env.__state.lootedSlots[1], "bottom slot first")

	env.LootFrame:Show()
	check(not env.LootFrame:IsShown(), "the default UI's show is undone")

	fire(ns, "LOOT_CLOSED")
	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "and the next window is not hidden on this one's say-so")
end)

--[[
    WoW Forever's LootFrameMixin shows itself partway through Open() and marks
    itself open after, so a hide from OnShow leaves it marked open and Blizzard
    re-shows it empty. The hide waits for Open to return and closes the frame
    Blizzard's way.
]]
test("speedy loot closes Forever's loot frame after Open, so it can't come back empty", function()
	local ns, env = loadAddon(nil, function(clientEnv)
		local frame = clientEnv.LootFrame
		rawset(frame, "Open", function(self)
			self:Show()
			self.isOpen = true
		end)
		rawset(frame, "Close", function(self)
			self.isOpen = false
		end)
		rawset(frame, "StopAllAnimations", function(self)
			self.animationsStopped = true
		end)
		clientEnv.HideUIPanel = function(panel)
			panel:Hide()
		end
	end)
	-- The fake's hooksecurefunc records post-hooks rather than wrapping, so Open runs them by hand.
	local function blizzardOpen()
		env.LootFrame:Open()
		rawget(env.LootFrame, "__postHooks").Open(env.LootFrame)
	end
	env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1 }
	openLootWindow(env, { { link = itemLink(2589, "Linen Cloth") } })
	fire(ns, "LOOT_READY")

	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "the show inside Open is left alone, so Open finishes on a shown frame")

	blizzardOpen()
	check(not env.LootFrame:IsShown(), "once Open returns, the window is hidden")
	check(env.LootFrame.isOpen == false, "and marked closed, so Blizzard has nothing to re-show")
	check(env.LootFrame.animationsStopped, "with its open animation stopped")

	fire(ns, "LOOT_CLOSED")
	blizzardOpen()
	check(env.LootFrame:IsShown() and env.LootFrame.isOpen, "and the next window opens normally")
end)

--[[
    Bag space is measured per item: one that stacks onto a stack already
    carried needs no slot at all, but only as much as the stack has room for,
    counting what the same corpse has already sent.
]]
test("speedy loot stacks onto what the player carries, even with no free slot", function()
	local ns, env = loadAddon()
	env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1, stackCount = 20 }
	env.__state.freeSlotsPerBag = 0
	putInBag(env, 0, 1, 2589, "Linen Cloth", { count = 15 })
	openLootWindow(env, {
		{ link = itemLink(2589, "Linen Cloth"), quantity = 3 },
		{ link = itemLink(2589, "Linen Cloth"), quantity = 3 },
		{ slotType = 2 },
	})
	fire(ns, "LOOT_READY")
	checkEqual(2, #env.__state.lootedSlots, "the coin and the first cloth are taken")
	checkEqual(3, env.__state.lootedSlots[1], "coin first, from the bottom")
	checkEqual(2, env.__state.lootedSlots[2], "then the cloth that fits the stack's 5 of room")
	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "the second cloth, with only 2 of room left, keeps the window up")
end)

test("speedy loot asks C_ActionBar about the keyring before IsKeyRingEnabled", function()
	-- Loots a key with only the keyring free, the two keyring questions answered as given.
	-- The client's keyring calls are set before load, where the add-on picks one.
	local function KeysLooted(actionBar)
		local ns, env = loadAddon(nil, function(loadingEnv)
			loadingEnv.KEYRING_CONTAINER = -2
			loadingEnv.C_ActionBar = actionBar
			loadingEnv.IsKeyRingEnabled = function()
				return true
			end
		end)
		env.__state.freeSlotsByBag = { [0] = 0, [1] = 0, [2] = 0, [3] = 0, [4] = 0, [-2] = 4 }
		env.__state.itemNames[5396] = { name = "Key to Searing Gorge", quality = 1, stackCount = 1, family = 256 }
		openLootWindow(env, { { link = itemLink(5396, "Key to Searing Gorge"), quantity = 1 } })
		fire(ns, "LOOT_READY")
		return #env.__state.lootedSlots
	end
	local noKeyring = {
		ShouldShowKeyring = function()
			return false
		end,
	}
	checkEqual(0, KeysLooted(noKeyring), "no keyring when C_ActionBar says so, whatever the old global says")
	checkEqual(1, KeysLooted({}), "and the old global answers where C_ActionBar is missing")
end)

test("speedy loot puts arrows in a quiver, but never a bag in a profession bag", function()
	local ns, env = loadAddon()
	env.__state.freeSlotsByBag = { [0] = 0, [1] = 0, [2] = 0, [3] = 0, [4] = 6 }
	env.__state.bagFamilies = { [4] = 1 }
	env.__state.itemNames[2512] = { name = "Rough Arrow", quality = 1, stackCount = 200, family = 1 }
	openLootWindow(env, { { link = itemLink(2512, "Rough Arrow"), quantity = 20 } })
	fire(ns, "LOOT_READY")
	checkEqual(1, #env.__state.lootedSlots, "the arrows go in the quiver")

	local bagNs, bagEnv = loadAddon()
	bagEnv.__state.freeSlotsByBag = { [0] = 0, [1] = 0, [2] = 0, [3] = 0, [4] = 6 }
	bagEnv.__state.bagFamilies = { [4] = 32 }
	-- A Herb Pouch's own family names what it holds (herbs), not where it can go.
	bagEnv.__state.itemNames[22250] =
		{ name = "Herb Pouch", quality = 1, family = 32, classId = 1, itemType = "Container" }
	openLootWindow(bagEnv, { { link = itemLink(22250, "Herb Pouch") } })
	fire(bagNs, "LOOT_READY")
	checkEqual(0, #bagEnv.__state.lootedSlots, "the pouch has nowhere to go and stays in the window")
	bagEnv.LootFrame:Show()
	check(bagEnv.LootFrame:IsShown(), "which stays up")
end)

-- The window is gone, so chat gives the client's reason and the inventory-full line plays, once per cooldown, only after such a pass.
test("a pickup refused after speedy loot closed the window is reported once", function()
	local ns, env = loadAddon()
	env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1 }
	openLootWindow(env, { { link = itemLink(2589, "Linen Cloth") } })
	fire(ns, "LOOT_READY")
	env.LootFrame:Show()
	check(not env.LootFrame:IsShown(), "the pass took everything and closed the window")

	local soundsBefore = #env.__state.sounds
	fire(ns, "UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	check(printedContaining(env, "Inventory is full. Some loot was left behind."), "chat says why")
	check(not printedContaining(env, "corpse"), "without naming a corpse, since a chest's loot prints it too")
	checkEqual(soundsBefore + 1, #env.__state.sounds, "and the inventory-full line plays")

	env.__state.prints = {}
	fire(ns, "UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	check(not printedContaining(env, "left behind"), "a second refusal from the same pass says nothing more")

	fire(ns, "LOOT_CLOSED")
	Fake.advance(env, ns.BAG_FULL_COOLDOWN + 1)
	fire(ns, "UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	check(not printedContaining(env, "left behind"), "and long after a pass, a refusal is the game's to report")
end)

--[[
    ElvUI and Tukui put their own loot windows in place of the game's, built at
    login after GogoLoot loads. Speedy Loot hides and shows whichever is in
    use, and Automated Opening waits on it.
]]
test("speedy loot hides and shows ElvUI's and Tukui's loot windows", function()
	for _, frameName in ipairs({ "ElvLootFrame", "TukuiLootFrame" }) do
		local ns, env = loadAddon()
		local window = env.CreateFrame("Button", frameName)
		rawset(env, frameName, window)
		env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1 }
		openLootWindow(env, { { link = itemLink(2589, "Linen Cloth") } })
		fire(ns, "LOOT_READY")
		window:Show()
		check(not window:IsShown(), frameName .. ": its show is undone once the pass took everything")

		fire(ns, "LOOT_CLOSED")
		Fake.advance(env, 1)
		-- An item the client hasn't loaded may be Bind on Pickup, so it keeps the window up.
		openLootWindow(env, { { link = itemLink(9999, "Unknown Item") } })
		fire(ns, "LOOT_READY")
		check(window:IsShown(), frameName .. ": it is the window shown for loot left behind")
		check(not env.LootFrame:IsShown(), frameName .. ": and the game's own stays shut")
		check(ns.IsLootWindowShown(), frameName .. ": Automated Opening sees it open")
	end
end)

test("speedy loot leaves an item still being rolled for alone", function()
	local ns, env = loadAddon()
	openLootWindow(env, {
		{ link = itemLink(2589, "Linen Cloth") },
		{ link = itemLink(1001, "Rolled Sword"), locked = true },
	})
	fire(ns, "LOOT_READY")
	checkEqual(1, #env.__state.lootedSlots, "only the unlocked slot was taken")
	checkEqual(1, env.__state.lootedSlots[1], "the cloth's slot")
end)

--[[
    Ignore only keeps a container sealed. Loot left in the window can be lost
    for good, a fishing catch above all, so Speedy Loot takes it like anything
    else (maintainer, 2026-11-07).
]]
test("speedy loot takes an ignored container like any other item", function()
	for _, autoOpen in ipairs({ true, false }) do
		local ns, env = loadAddon()
		ns.db.profile.autoOpen = autoOpen
		ns.db.profile.openingIgnoreNotifications = true
		local label = autoOpen and "opening on" or "opening off"
		local sackLink = itemLink(BLUE_SACK_OF_GEMS, "Blue Sack of Gems")
		local crateLink = itemLink(WATERLOGGED_CRATE, "Waterlogged Crate")
		openLootWindow(env, {
			{ link = sackLink },
			{ link = crateLink },
			{ link = itemLink(2589, "Linen Cloth") },
		})
		fire(ns, "LOOT_READY")
		checkEqual(3, #env.__state.lootedSlots, label .. ": every slot was taken, the ignored ones too")
		checkEqual(nil, printedContaining(env, sackLink), label .. ": with nothing said about being left behind")
		checkEqual(nil, printedContaining(env, crateLink), label .. ": for either container")
	end
end)

test("an ignored container speedy loot took still stays sealed in the bags", function()
	local ns, env = loadAddon()
	openLootWindow(env, { { link = itemLink(WATERLOGGED_CRATE, "Waterlogged Crate") } })
	fire(ns, "LOOT_READY")
	checkEqual(1, #env.__state.lootedSlots, "the crate was taken")
	putInBag(env, 0, 1, WATERLOGGED_CRATE, "Waterlogged Crate")
	scanAndTick(ns, env)
	checkEqual(0, #env.__state.usedContainerItems, "and Automated Opening leaves it shut")
end)

test("speedy loot keeps the window up when the bags are nearly full", function()
	local ns, env = loadAddon()
	env.__state.freeSlotsPerBag = 1
	openLootWindow(env, {
		{ link = itemLink(2589, "Linen Cloth") },
		{ link = itemLink(2592, "Wool Cloth") },
	})
	fire(ns, "LOOT_READY")
	checkEqual(2, #env.__state.lootedSlots, "it still takes what fits")
	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "but leaves the window up in case something bounces")
end)

-- The player takes a corpse's Bind on Pickup loot by hand (maintainer, 2026-12-19); a container's is taken (2026-12-25).
test("speedy loot leaves a corpse's Bind on Pickup item in the window, and takes a container's", function()
	local ns, env = loadAddon()
	env.__state.itemNames[900003] = { name = "Bound Ring", quality = 3, bindType = ns.BIND_ON_PICKUP }
	env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1, bindType = 0 }
	openLootWindow(env, {
		{ link = itemLink(900003, "Bound Ring", "0070dd") },
		{ link = itemLink(2589, "Linen Cloth") },
	})
	fire(ns, "LOOT_READY")
	checkEqual(1, #env.__state.lootedSlots, "only the cloth is taken")
	checkEqual(2, env.__state.lootedSlots[1], "the cloth's slot")
	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "and the window stays up for the ring")

	fire(ns, "LOOT_CLOSED")
	Fake.advance(env, 1)
	env.__state.lootedSlots = {}
	openLootWindow(env, {
		{ link = itemLink(900003, "Bound Ring", "0070dd"), source = "Item-0-1-2-3-4-5" },
		{ link = itemLink(2589, "Linen Cloth"), source = "Item-0-1-2-3-4-5" },
	})
	fire(ns, "LOOT_READY")
	checkEqual(2, #env.__state.lootedSlots, "from a bag item, the ring is taken too")
	env.LootFrame:Hide()
	env.LootFrame:Show()
	check(not env.LootFrame:IsShown(), "and no window shows")
end)

-- The bind question dies with the loot session, which hiding the window ends.
test("speedy loot keeps a container's window up while the game asks a bind question", function()
	-- "during" asks from inside LootSlot, "after" once the pass is done.
	for _, asked in ipairs({ "during", "after" }) do
		local ns, env = loadAddon()
		env.__state.itemNames[900003] = { name = "Bound Ring", quality = 3, bindType = ns.BIND_ON_PICKUP }
		if asked == "during" then
			env.LootSlot = function(slotIndex)
				fire(ns, "LOOT_BIND_CONFIRM", slotIndex)
			end
		end
		openLootWindow(env, { { link = itemLink(900003, "Bound Ring", "0070dd"), source = "Item-0-1-2-3-4-5" } })
		fire(ns, "LOOT_READY")
		if asked == "after" then
			fire(ns, "LOOT_BIND_CONFIRM", 1)
		end
		env.LootFrame:Show()
		fire(ns, "LOOT_OPENED")
		check(env.LootFrame:IsShown(), "asked " .. asked .. " the pass: the window stays up for the answer")

		fire(ns, "LOOT_CLOSED")
		env.LootFrame:Hide()
		Fake.advance(env, 1)
		env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1, bindType = 0 }
		env.LootSlot = function() end
		openLootWindow(env, { { link = itemLink(2589, "Linen Cloth"), source = "Item-0-1-2-3-4-5" } })
		fire(ns, "LOOT_READY")
		env.LootFrame:Show()
		check(not env.LootFrame:IsShown(), "asked " .. asked .. " the pass: the next container shows none")
	end
end)

test("speedy loot keeps the window up for an item the client hasn't loaded yet", function()
	local ns, env = loadAddon()
	openLootWindow(env, {
		{ link = itemLink(900004, "Unloaded Ring", "0070dd") },
	})
	fire(ns, "LOOT_READY")
	checkEqual(1, #env.__state.lootedSlots, "the item is still looted")
	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "and the window stays up, since it may be Bind on Pickup")
end)

-- The loot toasts show what came out of a container, so its window never covers them (maintainer, 2026-12-19).
test("speedy loot always hides the window for a container opened in the bags", function()
	local ns, env = loadAddon()
	env.__state.freeSlotsPerBag = 0
	openLootWindow(env, {
		{ link = itemLink(900004, "Unloaded Ring", "0070dd"), source = "Item-0-1-2-3-4-5" },
		{ link = itemLink(2589, "Linen Cloth"), source = "Item-0-1-2-3-4-5" },
	})
	fire(ns, "LOOT_READY")
	check(not env.LootFrame:IsShown(), "nothing re-shows it for what the pass left")
	env.LootFrame:Show()
	check(not env.LootFrame:IsShown(), "and the default UI's show is undone, room or not, loaded or not")

	fire(ns, "LOOT_CLOSED")
	Fake.advance(env, 1)
	openLootWindow(env, { { link = itemLink(900004, "Unloaded Ring", "0070dd"), source = "Creature-0-1-2-3-4-5" } })
	fire(ns, "LOOT_READY")
	env.LootFrame:Show()
	check(env.LootFrame:IsShown(), "while a corpse's window still stays up for what it left")
end)

test("speedy loot empties containers opened back to back and hides each one's window", function()
	local ns, env = loadAddon()
	env.__state.itemNames[2589] = { name = "Linen Cloth", quality = 1, bindType = 0 }
	local window = env.CreateFrame("Button", "ElvLootFrame")
	rawset(env, "ElvLootFrame", window)
	for open = 1, 4 do
		env.__state.lootedSlots = {}
		openLootWindow(env, { { link = itemLink(2589, "Linen Cloth"), source = "Item-0-1-2-3-4-5" } })
		fire(ns, "LOOT_READY")
		window:Show()
		fire(ns, "LOOT_OPENED")
		checkEqual(1, #env.__state.lootedSlots, "container " .. open .. " is looted")
		check(not window:IsShown(), "container " .. open .. " shows no window")
		fire(ns, "LOOT_CLOSED")
		Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	end
end)

test("speedy loot hides a bag item's window for an item the client hasn't loaded, with room to spare", function()
	local ns, env = loadAddon()
	local window = env.CreateFrame("Button", "ElvLootFrame")
	rawset(env, "ElvLootFrame", window)
	openLootWindow(env, { { link = itemLink(900004, "Unloaded Ring"), source = "Item-0-1-2-3-4-5" } })
	fire(ns, "LOOT_READY")
	window:Show()
	fire(ns, "LOOT_OPENED")
	checkEqual(1, #env.__state.lootedSlots, "the item is taken")
	check(not window:IsShown(), "and its window stays hidden")
end)

-- A Show() on a frame already up fires no OnShow, so the late source is caught on LOOT_OPENED.
test("speedy loot hides a bag item's window when its source arrives after the pass", function()
	local ns, env = loadAddon()
	env.__state.freeSlotsPerBag = 0
	local slots = {
		{ link = itemLink(2589, "Linen Cloth") },
		{ link = itemLink(2589, "Linen Cloth") },
	}
	openLootWindow(env, slots)
	fire(ns, "LOOT_READY")
	check(env.LootFrame:IsShown(), "with no source yet, the pass shows the window for what it left")

	slots[1].source = "Item-0-1-2-3-4-5"
	slots[2].source = "Item-0-1-2-3-4-5"
	fire(ns, "LOOT_OPENED")
	check(not env.LootFrame:IsShown(), "and hides it once the slots name a bag item")
end)

test("speedy loot stands down for the master looter", function()
	local ns, env = loadAddon()
	env.__state.lootMethod = 2
	env.__state.masterLooterPartyIndex = 0
	openLootWindow(env, { { link = itemLink(2589, "Linen Cloth") } })
	fire(ns, "LOOT_READY")
	checkEqual(0, #env.__state.lootedSlots, "nothing was looted")
end)

test("the loot sounds read the window before speedy loot empties it", function()
	local ns, env = loadAddon()
	local order = {}
	local stamp, pickPocket = ns.StampWorldLoot, ns.PlayPickPocketSound
	ns.StampWorldLoot = function()
		table.insert(order, "stamp")
		stamp()
	end
	ns.PlayPickPocketSound = function()
		table.insert(order, "pick pocket")
		pickPocket()
	end
	env.LootSlot = function()
		table.insert(order, "loot")
	end
	openLootWindow(env, { { link = itemLink(2589, "Linen Cloth") } })
	fire(ns, "LOOT_READY")
	checkEqual("stamp", order[1], "the world-loot stamp goes first")
	checkEqual("pick pocket", order[2], "then the Pick Pocket sound")
	checkEqual("loot", order[3], "and only then is anything taken")
end)

--------------------------------------------------------------------------------
-- Merged Features: Loot Sounds
--------------------------------------------------------------------------------

test("the loot chime plays for corpse loot at the chosen quality, not for disenchants", function()
	local ns, env = loadAddon()
	local green = itemLink(2589, "Green Thing", "1eff00")
	env.__state.lootSlots = { { link = green, source = "Creature-0-1-2-3-4-5" } }
	fire(ns, "LOOT_OPENED")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(1, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "an uncommon from a corpse chimes")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2590, "White Thing")))
	checkEqual(1, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "a common one doesn't")

	env.__state.lootSlots = { { link = green, source = "Item-0-1-2-3-4-5" } }
	fire(ns, "LOOT_OPENED")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(1, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "and item-made loot stays silent")
end)

test("the loot chime waits for a corpse item taken while its window stays open", function()
	local ns, env = loadAddon()
	local green = itemLink(2589, "Green Thing", "1eff00")
	env.__state.lootSlots = { { link = green, source = "Creature-0-1-2-3-4-5" } }
	fire(ns, "LOOT_OPENED")
	Fake.advance(env, 5)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(1, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "a Bind on Pickup confirmed seconds later chimes")

	fire(ns, "LOOT_CLOSED")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(2, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "a line landing just after the close still chimes")

	Fake.advance(env, ns.LOOT_SOUND_WINDOW + 1)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(2, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "a roll win long after the close stays silent")
end)

test("the pick pocket sound plays once for pockets that held something", function()
	local ns, env = loadAddon()
	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_POCKET)
	env.__state.lootSlots = { { slotType = 2 } }
	fire(ns, "LOOT_READY")
	fire(ns, "LOOT_OPENED")
	checkEqual(1, soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.PICK_POCKET), "one cast, one sound")

	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_POCKET)
	env.__state.lootSlots = {}
	fire(ns, "LOOT_OPENED")
	checkEqual(1, soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.PICK_POCKET), "empty pockets make no sound")
end)

test("Enable Loot Sounds silences the chime and the Pick Pocket sound", function()
	local ns, env = loadAddon()
	local green = itemLink(2589, "Green Thing", "1eff00")
	ns.db.profile.lootSoundsEnabled = false
	env.__state.lootSlots = { { link = green, source = "Creature-0-1-2-3-4-5" } }
	fire(ns, "LOOT_OPENED")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(0, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "an uncommon from a corpse stays silent")

	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_POCKET)
	env.__state.lootSlots = { { slotType = 2 } }
	fire(ns, "LOOT_READY")
	fire(ns, "LOOT_OPENED")
	checkEqual(
		0,
		soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.PICK_POCKET),
		"and so does a Pick Pocket that took something"
	)

	ns.db.profile.lootSoundsEnabled = true
	env.__state.lootSlots = { { link = green, source = "Creature-0-1-2-3-4-5" } }
	fire(ns, "LOOT_OPENED")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(1, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "switched back on, the chime plays again")
end)

test("a cast that reads secret is never compared, so it neither arms a sound nor rescans", function()
	local ns, env = loadAddon()
	env.__state.secretCasts = true
	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_POCKET)
	env.__state.lootSlots = { { slotType = 2 } }
	fire(ns, "LOOT_OPENED")
	checkEqual(0, soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.PICK_POCKET), "the pick pocket sound isn't armed")

	local slot = putInBag(env, 0, 1, BATTERED_JUNKBOX, "Battered Junkbox", { locked = true })
	ns:SetOpeningAction(BATTERED_JUNKBOX, ns.OPENING_OPEN)
	slot.locked = false
	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_LOCK)
	Fake.advance(env, ns.PICK_LOCK_RESCAN_DELAY)
	Fake.advance(env, ns.OPEN_TICK_INTERVAL)
	checkEqual(0, #env.__state.usedContainerItems, "and nothing opens while casts read secret")
end)

--------------------------------------------------------------------------------
-- Loot Notifications: the master switch
--------------------------------------------------------------------------------

-- Even hand-outs with no toggle of their own stay silent; the sounds are the player's alone and still play.
test("with announcements off, nothing is posted, and the sounds still play", function()
	local ns, env = loadAddon()
	local state = env.__state
	ns.db.profile.lootNotifications = false
	state.chat = {}

	ns:Announce("PARTY", nil, "MESSAGE_GAVE", "[Thing]", "Hippobob")
	ns:AnnounceParts("RAID", nil, "MESSAGE_GAVE", { "[Thing]" }, function(itemList)
		return itemList, "Hippobob"
	end)
	checkEqual(0, chatCount(env), "no announcement goes out, whoever calls")

	state.unitNames.npc = "Hippobob"
	state.tradePlayerItems[1] = { link = "|Hitem:2001|h[Given Item]|h", count = 1 }
	local completeId = registerGameMessage(env, "ERR_TRADE_COMPLETE")
	fire(ns, "TRADE_SHOW")
	fire(ns, "TRADE_ACCEPT_UPDATE", 1, 1)
	fire(ns, "UI_INFO_MESSAGE", completeId)
	checkEqual(0, chatCount(env), "not even a finished trade")

	local green = itemLink(2589, "Green Thing", "1eff00")
	state.lootSlots = { { link = green, source = "Creature-0-1-2-3-4-5" } }
	fire(ns, "LOOT_OPENED")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(green))
	checkEqual(1, soundsPlayed(env, "file", ns.LOOT_SOUND_FILE), "the loot chime still plays")
	fire(ns, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SPELLS.PICK_POCKET)
	state.lootSlots = { { slotType = 2 } }
	fire(ns, "LOOT_READY")
	fire(ns, "LOOT_OPENED")
	checkEqual(1, soundsPlayed(env, "kit", ns.SOUND_KIT_IDS.PICK_POCKET), "and so does Pick Pocket's")

	ns.db.profile.lootNotifications = true
	ns:Announce("PARTY", nil, "MESSAGE_GAVE", "[Thing]", "Hippobob")
	checkEqual(1, chatCount(env), "switched back on, announcements go out again")
end)

test("the trade window checkbox and Quick Settings' toggle leave with announcements", function()
	local ns, env = loadAddon()
	local toggle = ns.BuildAnnouncementOptions().args.lootNotifications
	local function announceRow()
		return quickRow(ns, ns.L["QUICK_SETTINGS_DESTINATION_ANNOUNCEMENTS"])
	end
	fire(ns, "TRADE_SHOW")
	local checkbox
	for _, frame in ipairs(env.__state.createdFrames) do
		if rawget(frame, "frameName") == "GogoLootTradeAnnounceCheckbox" then
			checkbox = frame
		end
	end
	check(checkbox ~= nil and checkbox:IsShown(), "the trade window carries the checkbox")
	check(announceRow() ~= nil, "and Quick Settings its destination toggle")

	toggle.set(nil, false)
	check(checkbox and not checkbox:IsShown(), "switching notifications off takes the checkbox away")
	check(announceRow() == nil, "and Quick Settings' toggle")

	toggle.set(nil, true)
	check(checkbox and checkbox:IsShown(), "switching them back on returns the checkbox")
	check(announceRow() ~= nil, "and the toggle")

	fire(ns, "TRADE_CLOSED")
	check(checkbox and not checkbox:IsShown(), "closing the trade takes the checkbox with it")
	check(checkbox and checkbox.parent == env.UIParent, "which sits on UIParent, never on the trade window")
end)

--------------------------------------------------------------------------------
-- Merged Features: Loot Toasts
--------------------------------------------------------------------------------

local function visibleToastTexts(env)
	local texts = {}
	-- rawget: a fake frame answers every other key with a no-op method.
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if rawget(frame, "shown") and rawget(frame, "fade") and text and text.text then
			texts[#texts + 1] = text.text
		end
	end
	return texts
end

local function toastShowing(env, needle)
	for _, text in ipairs(visibleToastTexts(env)) do
		if text:find(needle, 1, true) then
			return true
		end
	end
	return false
end

--[[
    An item the toast filters can read: a name, a quality and the class the
    client files it under. The fake answers GetItemInfoInstant only for an item
    given a type, as the real client does for every item it has.
]]
local function knownItem(env, identifier, name, quality, classId, fields)
	local entry = { name = name, quality = quality or 1, classId = classId or 7, itemType = "Type", bindType = 2 }
	for key, value in pairs(fields or {}) do
		entry[key] = value
	end
	env.__state.itemNames[identifier] = entry
end

test("the Mine boxes decide which of the player's own loot gets a toast", function()
	local ns, env = loadAddon()
	local profile = ns.db.profile
	profile.lootToasts = true
	profile.lootToastsIntroSeen = true
	knownItem(env, 2601, "Green Helm", 2, ns.ITEM_CLASS_ARMOR)
	knownItem(env, 2602, "Blue Helm", 3, ns.ITEM_CLASS_ARMOR)
	knownItem(env, 2603, "Linen Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2604, "Soulbound Blade", 1, ns.ITEM_CLASS_WEAPON, { bindType = 1 })
	knownItem(env, CLAM, "Big-mouth Clam", 1, ns.ITEM_CLASS_MISCELLANEOUS)
	-- Whether this pickup reached the screen, as a row of its own or as a count added to one already showing.
	local function iLoot(identifier, name, colorHex)
		local before = table.concat(visibleToastTexts(env), "\n")
		fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(identifier, name, colorHex)))
		return table.concat(visibleToastTexts(env), "\n") ~= before
	end

	check(iLoot(2603, "Linen Cloth"), "out of the box every pickup shows")
	check(not toastShowing(env, "[Linen Cloth]"), "the link's brackets are dropped")

	profile.lootToastMineQuality.ARMOR = 3
	check(not iLoot(2601, "Green Helm", "1eff00"), "armor below its quality stays quiet")
	check(iLoot(2602, "Blue Helm", "0070dd"), "armor at it shows")

	profile.lootToastMine.TRADE_GOODS = false
	check(not iLoot(2603, "Linen Cloth"), "a cleared type shows nothing")

	profile.lootToastMine.WEAPON = false
	check(iLoot(2604, "Soulbound Blade"), "Bind on Pickup reaches across a cleared type")
	profile.lootToastMine.MISCELLANEOUS = false
	check(iLoot(CLAM, "Big-mouth Clam"), "and so do Openables")
	profile.lootToastMine.OPENABLES = false
	profile.lootToastMine.BIND_ON_PICKUP = false
	check(not iLoot(2604, "Soulbound Blade") and not iLoot(CLAM, "Big-mouth Clam"), "until they are cleared too")
end)

test("a stack of loot shows its count, and coin gets its own toast", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 2589, "Linen Cloth")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF_MULTIPLE:format(itemLink(2589, "Linen Cloth"), 3))
	check(toastShowing(env, "Linen Cloth|h|r x3"), "the count follows the name")
	fire(ns, "CHAT_MSG_MONEY", "You loot 1 Gold, 2 Silver, 3 Copper")
	check(toastShowing(env, "02"), "coin shows, padded below its largest unit")

	local quietNs, quietEnv = loadAddon()
	quietNs.db.profile.lootToasts = true
	quietNs.db.profile.lootToastsIntroSeen = true
	quietNs.db.profile.lootToastMine.MONEY = false
	fire(quietNs, "CHAT_MSG_MONEY", "You loot 1 Gold, 2 Silver, 3 Copper")
	checkEqual(0, #visibleToastTexts(quietEnv), "with Money cleared, coin shows nothing")
end)

-- A coin toast has no item behind it, so it never takes the pointer.
test("hovering an item toast shows the item's tooltip and holds its fade", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 2589, "Linen Cloth")
	env.__state.hyperlinkTooltipLines[2589] = { "Linen Cloth", "Trade Goods" }
	local link = itemLink(2589, "Linen Cloth")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	fire(ns, "CHAT_MSG_MONEY", "You loot 3 Copper")

	local itemToast, coinToast
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if rawget(frame, "shown") and rawget(frame, "fade") and text and text.text then
			if text.text:find("Linen Cloth", 1, true) then
				itemToast = frame
			else
				coinToast = frame
			end
		end
	end
	check(itemToast ~= nil and coinToast ~= nil, "both toasts are up")
	checkEqual(false, ns.db.profile.lootToastTooltips, "tooltips ship off")
	checkEqual(false, rawget(itemToast.hover, "mouseMotionEnabled"), "so even the item row lets the pointer through")
	itemToast.hover.scripts.OnEnter(itemToast.hover)
	check(not env.GameTooltip:IsOwned(itemToast.hover), "and shows no tooltip")

	ns.BuildLootToastOptions().args.tooltipsToggle.set(nil, true)
	checkEqual(true, ns.db.profile.lootToastTooltips, "the panel's checkbox turns them on")
	checkEqual(true, rawget(itemToast.hover, "mouseMotionEnabled"), "the item row already up takes the pointer")
	checkEqual(false, rawget(coinToast.hover, "mouseMotionEnabled"), "the coin row doesn't")

	local paused, resumed = false, false
	itemToast.fade.Pause = function()
		paused = true
	end
	itemToast.fade.Play = function()
		resumed = true
	end
	itemToast.hover.scripts.OnEnter(itemToast.hover)
	check(env.GameTooltip:IsOwned(itemToast.hover), "hovering opens the tooltip on the row")
	checkEqual("Linen Cloth", env.GameTooltip.lines[1], "showing the looted item")
	check(paused, "and holds the fade")
	itemToast.hover.scripts.OnLeave(itemToast.hover)
	check(not env.GameTooltip:IsOwned(itemToast.hover), "leaving closes it")
	check(resumed, "and lets the fade run on")

	itemToast.hover.scripts.OnEnter(itemToast.hover)
	ns.ReleaseLootToast(itemToast)
	check(not env.GameTooltip:IsOwned(itemToast.hover), "a row that goes while hovered takes its tooltip with it")
	checkEqual(false, rawget(itemToast.hover, "mouseMotionEnabled"), "and stops taking the pointer in the pool")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	local again
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if
			rawget(frame, "shown")
			and rawget(frame, "fade")
			and text
			and text.text
			and text.text:find("Linen Cloth", 1, true)
		then
			again = frame
		end
	end
	again.hover.scripts.OnEnter(again.hover)
	ns.BuildLootToastOptions().args.tooltipsToggle.set(nil, false)
	check(not env.GameTooltip:IsOwned(again.hover), "turning them off closes a tooltip being read")
	checkEqual(false, rawget(again.hover, "mouseMotionEnabled"), "and the row lets the pointer through again")
end)

-- Each new row restarts the time of every row already up; an Epic or better row flashes.
test("toasts enter one at a time and keep the stack up while loot arrives", function()
	local ns, env = loadAddon()
	ns.LOOT_TOAST_ENTRY_INTERVAL = 0.15
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 2589, "Linen Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2592, "Wool Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2601, "Purple Helm", 4, ns.ITEM_CLASS_ARMOR)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2589, "Linen Cloth")))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2592, "Wool Cloth")))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2601, "Purple Helm", "a335ee")))
	checkEqual(1, #visibleToastTexts(env), "the first row enters at once")

	local firstToast
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if rawget(frame, "shown") and text and text.text and text.text:find("Linen Cloth", 1, true) then
			firstToast = frame
		end
	end
	local restarted = 0
	firstToast.fade.Play = function()
		restarted = restarted + 1
	end
	check(rawget(firstToast, "flashColor") == nil, "a Common row doesn't flash")

	Fake.advance(env, 0.15)
	checkEqual(2, #visibleToastTexts(env), "the second follows one interval later")
	checkEqual(1, restarted, "and starts the first row's time over")
	Fake.advance(env, 0.15)
	checkEqual(3, #visibleToastTexts(env), "then the third")

	local epicToast
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if rawget(frame, "shown") and text and text.text and text.text:find("Purple Helm", 1, true) then
			epicToast = frame
		end
	end
	check(epicToast and rawget(epicToast, "flashColor") ~= nil, "the Epic row flashes")
end)

-- A purchase can print a loot line per item, so 200 arrows must land as one row, not a column of singles.
test("a burst of one item lands as one row with the total", function()
	local ns, env = loadAddon()
	ns.LOOT_TOAST_ENTRY_INTERVAL = 0.15
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 3030, "Razor Arrow", 1, ns.ITEM_CLASS_PROJECTILE)
	knownItem(env, 2592, "Wool Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	local arrow = env.LOOT_ITEM_SELF:format(itemLink(3030, "Razor Arrow"))
	for _ = 1, 200 do
		fire(ns, "CHAT_MSG_LOOT", arrow)
	end
	checkEqual(1, #visibleToastTexts(env), "two hundred lines put up one row")
	check(toastShowing(env, "Razor Arrow|h|r x200"), "reading the total")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2592, "Wool Cloth")))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2592, "Wool Cloth")))
	Fake.advance(env, 0.15)
	checkEqual(2, #visibleToastTexts(env), "a queued item takes its repeats too")
	check(toastShowing(env, "Wool Cloth|h|r x2"), "and shows their total")

	Fake.advance(env, ns.LOOT_TOAST_MERGE_WINDOW + 0.1)
	fire(ns, "CHAT_MSG_LOOT", arrow)
	checkEqual(3, #visibleToastTexts(env), "later loot of the same item gets a row of its own")
end)

test("a row under the pointer keeps its paused fade when new loot arrives", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastTooltips = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 2589, "Linen Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2592, "Wool Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2589, "Linen Cloth")))
	local hovered
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if rawget(frame, "shown") and text and text.text and text.text:find("Linen Cloth", 1, true) then
			hovered = frame
		end
	end
	hovered.hover.scripts.OnEnter(hovered.hover)
	local restarted = 0
	hovered.fade.Play = function()
		restarted = restarted + 1
	end
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2592, "Wool Cloth")))
	checkEqual(0, restarted, "its fade stays paused for the tooltip")
end)

-- From the game's currency line (MoP Classic's Justice and Valor Points), answering to the Currency row's Mine box.
test("currency gets its own toast, with its count", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	env.__state.currencies = { [395] = { iconFileID = 463446, quality = 3 } }
	local link = "|cff0070dd|Hcurrency:395:30|h[Justice Points]|h|r"
	fire(ns, "CHAT_MSG_CURRENCY", env.CURRENCY_GAINED_MULTIPLE:format(link, 30))
	check(toastShowing(env, "Justice Points"), "the currency shows")
	check(toastShowing(env, "x30"), "with how many came")
	check(not toastShowing(env, "[Justice Points]"), "without the link's brackets")

	local parsedLink, count = ns.ParseCurrencyMessage(env.CURRENCY_GAINED:format(link))
	checkEqual(link, parsedLink, "a single currency line reads its link")
	checkEqual(1, count, "and counts one")
	local _, bonusCount = ns.ParseCurrencyMessage(env.CURRENCY_GAINED_MULTIPLE_BONUS:format(link, 12))
	checkEqual(12, bonusCount, "the bonus form keeps its count")

	ns.db.profile.lootToastMine.CURRENCY = false
	local before = #visibleToastTexts(env)
	fire(ns, "CHAT_MSG_CURRENCY", env.CURRENCY_GAINED:format(link))
	checkEqual(before, #visibleToastTexts(env), "with Currency cleared, nothing more shows")
end)

--[[
    At the default font size every row measure is a step of the 2, 4, 8, 16,
    32 scale: a 32 row the framed icon fills, 8 to the text, 8 between rows,
    so 40 from one row to the next.
]]
test("toast rows sit on the 2, 4, 8, 16, 32 grid at the default font size", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	checkEqual(16, ns.db.profile.lootToastFontSize, "the default font size is the grid's")
	knownItem(env, 2589, "Linen Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2592, "Wool Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2589, "Linen Cloth")))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2592, "Wool Cloth")))
	local older, newer
	for _, frame in ipairs(env.__state.createdFrames) do
		local text = rawget(frame, "text")
		if rawget(frame, "shown") and text and text.text then
			if text.text:find("Linen Cloth", 1, true) then
				older = frame
			elseif text.text:find("Wool Cloth", 1, true) then
				newer = frame
			end
		end
	end
	checkEqual(32, rawget(newer, "height"), "a row is 32 tall")
	checkEqual(32 + 8 + 16 * 32, rawget(newer, "width"), "the framed icon, the 8 gap, then room for the name")
	checkEqual(0, newer.lastPoint[5], "the newest row sits at the anchor")
	checkEqual(40, math.abs(older.lastPoint[5]), "the one before it 40 away: the 32 row and 8 between")
end)

test("the toast cap retires the oldest, and unlimited never retires any", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	ns.db.profile.lootToastMaxVisible = 2
	for index = 1, 3 do
		knownItem(env, 3000 + index, "Thing " .. index)
		fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(3000 + index, "Thing " .. index)))
	end
	checkEqual(2, #visibleToastTexts(env), "two toasts on screen")
	check(not toastShowing(env, "Thing 1"), "the oldest one left")

	local unlimitedNs, unlimitedEnv = loadAddon()
	unlimitedNs.db.profile.lootToasts = true
	unlimitedNs.db.profile.lootToastsIntroSeen = true
	unlimitedNs.db.profile.lootToastMaxVisible = unlimitedNs.LOOT_TOAST_UNLIMITED
	for index = 1, 3 do
		knownItem(unlimitedEnv, 3000 + index, "Thing " .. index)
		fire(
			unlimitedNs,
			"CHAT_MSG_LOOT",
			unlimitedEnv.LOOT_ITEM_SELF:format(itemLink(3000 + index, "Thing " .. index))
		)
	end
	checkEqual(3, #visibleToastTexts(unlimitedEnv), "Unlimited keeps them all")
end)

-- Out of the box: their quest items and Uncommon-or-better weapons and armor, none of their cloth.
test("the Group boxes add the group's loot with its looter", function()
	local ns, env = loadAddon()
	local profile = ns.db.profile
	profile.lootToasts = true
	profile.lootToastsIntroSeen = true
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = "Aero"
	state.playerClassFile = "ROGUE"
	knownItem(env, 2589, "Linen Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2590, "Wool Cloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	knownItem(env, 2594, "Gnoll Paw", 1, ns.ITEM_CLASS_QUEST)
	knownItem(env, 2595, "Green Axe", 2, ns.ITEM_CLASS_WEAPON)
	knownItem(env, 2596, "White Axe", 1, ns.ITEM_CLASS_WEAPON)
	knownItem(env, 2592, "Runecloth", 1, ns.ITEM_CLASS_TRADE_GOODS)
	local function theyLoot(name, identifier, colorHex, looter)
		fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format(looter or "Aero", itemLink(identifier, name, colorHex)))
		return toastShowing(env, name .. "|h|r (")
	end

	check(not theyLoot("Linen Cloth", 2589), "their cloth stays quiet")
	check(theyLoot("Gnoll Paw", 2594), "their quest item shows")
	check(not theyLoot("White Axe", 2596), "a white weapon stays under Uncommon+")
	check(theyLoot("Green Axe", 2595, "1eff00"), "a green one shows")
	check(toastShowing(env, "Green Axe|h|r (|cffFFF468Aero|r)"), "naming them, in class color")

	profile.lootToastGroup.TRADE_GOODS = true
	profile.lootToastGroupQuality.TRADE_GOODS = 0
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_MULTIPLE:format("Aero", itemLink(2590, "Wool Cloth"), 4))
	check(toastShowing(env, "Wool Cloth|h|r x4 ("), "a ticked type shows, a stack's count before the name")
	check(theyLoot("Linen Cloth", 2589, nil, "Stranger"), "a name the roster doesn't hold")
	check(toastShowing(env, "(" .. ns.GetColor("HELP") .. "Stranger|r)"), "reads silver")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(2592, "Runecloth")))
	check(toastShowing(env, "Runecloth|h|r"), "the player's own loot still shows")
	check(not toastShowing(env, "Runecloth|h|r ("), "with no name after it")
end)

-- The bags may take the item before or after the loot line prints, so the count is read at the toast and again as the bags settle.
test("Show Bag Count adds what the player now carries, landing once the bags settle", function()
	local ns, env = loadAddon()
	local profile = ns.db.profile
	profile.lootToasts = true
	profile.lootToastsIntroSeen = true
	knownItem(env, 2589, "Linen Cloth")
	knownItem(env, 2590, "Wool Cloth")
	local cloth = itemLink(2589, "Linen Cloth")
	local stack = putInBag(env, 0, 1, 2589, "Linen Cloth", { count = 24 })

	checkEqual(false, profile.lootToastBagCount, "it ships off")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF_MULTIPLE:format(cloth, 3))
	check(toastShowing(env, "Linen Cloth|h|r x3"), "so the toast shows")
	check(not toastShowing(env, "x3 ("), "reading as before")

	profile.lootToastBagCount = true
	-- Past the merge window, so this pickup gets a row of its own rather than joining the first.
	Fake.advance(env, ns.LOOT_TOAST_MERGE_WINDOW + 0.1)
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF_MULTIPLE:format(cloth, 3))
	check(toastShowing(env, "Linen Cloth|h|r x3 (24)"), "on, it reads the bags as the toast goes up")
	stack.count = 27
	fire(ns, "BAG_UPDATE_DELAYED")
	check(toastShowing(env, "Linen Cloth|h|r x3 (27)"), "and lands on the true count once they settle")

	putInBag(env, 0, 2, 2590, "Wool Cloth", { count = 3 })
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF_MULTIPLE:format(itemLink(2590, "Wool Cloth"), 3))
	check(toastShowing(env, "Wool Cloth|h|r x3"), "a first stack shows")
	check(not toastShowing(env, "Wool Cloth|h|r x3 ("), "with no count that only repeats its own")

	profile.lootToastGroup.TRADE_GOODS = true
	profile.lootToastGroupQuality.TRADE_GOODS = 0
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format("Aero", itemLink(2589, "Linen Cloth")))
	fire(ns, "BAG_UPDATE_DELAYED")
	check(toastShowing(env, "Aero"), "the group member's toast is up")
	for _, text in ipairs(visibleToastTexts(env)) do
		if text:find("Aero", 1, true) then
			checkEqual(nil, text:find("27", 1, true), "a group member's loot carries no count: their bags aren't ours")
		end
	end
end)

-- Winning Roll reads the roll lines and the won line after them, or the won line alone with the game's roll spam turned down.
test("a loot or roll line parsed twice gives the same answer both times", function()
	local ns, env = loadAddon()
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")
	local own = env.LOOT_ITEM_SELF:format(hammer)
	local firstLink, firstCount = ns.ParseOwnLootMessage(own)
	local againLink, againCount = ns.ParseOwnLootMessage(own)
	check(firstLink == hammer and againLink == firstLink and againCount == firstCount, "the player's own line")
	local group = env.LOOT_ITEM:format("Aero", hammer)
	local looter, link = ns.ParseGroupLootMessage(group)
	local againLooter, againGroupLink = ns.ParseGroupLootMessage(group)
	check(looter == "Aero" and againLooter == looter and againGroupLink == link, "a group member's line")
	local won = env.LOOT_ROLL_WON:format(9, "Aero", hammer)
	local _, winner = ns.ParseRollWonMessage(won)
	local _, againWinner = ns.ParseRollWonMessage(won)
	check(winner == "Aero" and againWinner == winner, "a won line")
	checkEqual(nil, ns.ParseOwnLootMessage(group), "and a new line gets its own answer")
end)

test("with the toasts off, a won line still reaches the winner summary", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = false
	local heard
	ns.OnRollWon = function(winnerName, wonLink)
		heard = { winnerName, wonLink }
	end
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(11, "Aero", hammer))
	check(heard and heard[1] == "Aero" and heard[2] == hammer, "who won and what")
end)

test("a won item's toast carries the winning roll", function()
	local ns, env = loadAddon()
	local profile = ns.db.profile
	profile.lootToasts = true
	profile.lootToastsIntroSeen = true
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = "Aero"
	knownItem(env, 15259, "Hefty Battlehammer", 2, ns.ITEM_CLASS_WEAPON)
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")
	local function rollRound(winner, kind, roll)
		fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_GREED:format(11, 12, hammer, "Tester"))
		fire(ns, "CHAT_MSG_LOOT", env["LOOT_ROLL_ROLLED_" .. kind]:format(11, roll, hammer, winner))
		if winner == "Tester" then
			fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_YOU_WON:format(11, hammer))
			fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(hammer))
		else
			fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(11, winner, hammer))
			fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format(winner, hammer))
		end
	end

	rollRound("Aero", "NEED", 87)
	check(toastShowing(env, "Aero|r, " .. ns.GetColor("HELP") .. "Need 87|r)"), "a group member's win names the roll")
	rollRound("Tester", "GREED", 54)
	check(
		toastShowing(env, "Hefty Battlehammer|h|r (You Won, " .. ns.GetColor("HELP") .. "Greed 54|r)"),
		"and so does the player's"
	)

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON_NO_SPAM_GREED:format(12, "Aero", hammer, 33))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format("Aero", hammer))
	check(toastShowing(env, "Greed 33|r)"), "with roll spam turned down, the won line alone carries it")

	profile.lootToastWinningRollGroup = false
	rollRound("Aero", "NEED", 91)
	check(not toastShowing(env, "Need 91"), "Show Winning Roll's Group box takes it off their toasts")
	profile.lootToastWinningRollMine = false
	rollRound("Tester", "GREED", 72)
	check(not toastShowing(env, "Greed 72"), "and its Mine box off the player's")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format("Aero", hammer))
	check(toastShowing(env, "Hefty Battlehammer|h|r (|"), "loot nobody rolled for reads as before")
end)

--[[
    Hide Roll Messages hides every pick and number, never who won. It belongs
    to Automated Rolls: with that switch off it hides nothing, keeping the
    saved choice.
]]
test("Hide Roll Messages falls back to the legacy chat filter global", function()
	local legacyFilters = {}
	local _, env = loadAddon(nil, function(loadingEnv)
		loadingEnv.ChatFrameUtil = false
		loadingEnv.ChatFrame_AddMessageEventFilter = function(event, filter)
			legacyFilters[#legacyFilters + 1] = { event = event, filter = filter }
		end
	end)
	checkEqual(1, #legacyFilters, "the legacy global adds the one filter")
	checkEqual("CHAT_MSG_LOOT", legacyFilters[1] and legacyFilters[1].event, "for loot lines")
	checkEqual(nil, env.__state.chatFilters.CHAT_MSG_LOOT, "and the modern table isn't asked")
end)

test("Hide Roll Messages keeps the picks and numbers out of chat, never who won", function()
	local ns, env = loadAddon()
	local filters = env.__state.chatFilters.CHAT_MSG_LOOT or {}
	checkEqual(1, #filters, "one chat filter is added for loot lines")
	local function hidden(message)
		return filters[1] and filters[1](nil, "CHAT_MSG_LOOT", message) and true or false
	end
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")

	checkEqual(true, ns.db.profile.hideRollMessages, "it ships on")
	ns.db.profile.autoGreed = false
	check(not hidden(env.LOOT_ROLL_GREED:format(11, "Aero", hammer)), "with Automated Rolls off, nothing is hidden")
	checkEqual(true, ns.db.profile.hideRollMessages, "and the choice is kept")
	ns.db.profile.autoGreed = true
	check(hidden(env.LOOT_ROLL_GREED:format(11, "Aero", hammer)), "a pick is hidden")
	check(hidden(env.LOOT_ROLL_NEED_SELF:format(11, hammer)), "the player's own pick too")
	check(hidden(env.LOOT_ROLL_PASSED:format(11, "Aero", hammer)), "and a pass")
	check(hidden(env.LOOT_ROLL_ROLLED_NEED:format(11, 87, hammer, "Aero")), "a number is hidden")
	check(hidden(env.LOOT_ROLL_STARTED:format(11, hammer)), "and the line opening the roll")
	checkEqual(ns.WINNER_SUMMARY_PRINT, ns.db.profile.winnerSummary, "the winner summary ships on")
	check(hidden(env.LOOT_ROLL_WON:format(11, "Aero", hammer)), "so the game's won line gives way to it")
	check(hidden(env.LOOT_ROLL_WON_NO_SPAM_GREED:format(11, "Aero", hammer, 33)), "in either form")
	check(hidden(env.LOOT_ROLL_YOU_WON:format(11, hammer)), "the player's own too")
	ns.db.profile.winnerSummary = ns.WINNER_SUMMARY_NONE
	check(not hidden(env.LOOT_ROLL_WON:format(11, "Aero", hammer)), "without the summary, who won stays")
	check(not hidden(env.LOOT_ROLL_WON_NO_SPAM_GREED:format(11, "Aero", hammer, 33)), "in either form")
	check(not hidden(env.LOOT_ITEM:format("Aero", hammer)), "and so does what they received")
	check(not hidden(env.LOOT_ITEM_SELF:format(hammer)), "and the player's own loot")

	ns.db.profile.hideRollMessages = false
	check(not hidden(env.LOOT_ROLL_GREED:format(11, "Aero", hammer)), "switched off, nothing is hidden")
end)

--[[
    Standard Loot Messages takes General's Item Loot and Money Loot lines away
    while the toasts are on, and gives back only what it took. An ordinary login
    changes nothing, so a box ticked back in Blizzard's window sticks.
]]
local function chatGroupCount(state, wanted)
	local found = 0
	for _, group in ipairs(state.chatFrameGroups) do
		if group == wanted then
			found = found + 1
		end
	end
	return found
end

test("Loot Toasts takes the standard loot lines out of General, and gives them back", function()
	local ns, env = loadAddon()
	local state = env.__state
	local switch = ns.FeatureSwitch("lootToasts")
	local dropdown = ns.BuildLootToastOptions().args.lootToastsRow.args.control

	checkEqual(false, ns.db.profile.lootToasts, "the toasts ship off")
	ns.SyncStandardLootMessages()
	checkEqual(1, chatGroupCount(state, "LOOT"), "so a first login leaves General alone")
	checkEqual(ns.STANDARD_LOOT_MESSAGES_DISABLE, dropdown.get(), "the dropdown ships on Disable")
	switch.set(nil, true)
	checkEqual(0, chatGroupCount(state, "LOOT"), "turning the toasts on takes Item Loot off General")
	checkEqual(0, chatGroupCount(state, "MONEY"), "and Money Loot")
	check(env.ChatFrame1:ContainsMessageGroup("SYSTEM"), "and nothing else")

	switch.set(nil, false)
	checkEqual(1, chatGroupCount(state, "LOOT"), "turning the toasts off brings Item Loot back")
	checkEqual(1, chatGroupCount(state, "MONEY"), "and Money Loot")
	switch.set(nil, true)
	checkEqual(0, chatGroupCount(state, "LOOT"), "turning them on takes it away again")

	dropdown.set(nil, ns.STANDARD_LOOT_MESSAGES_ENABLE)
	checkEqual(1, chatGroupCount(state, "LOOT"), "Enable on the dropdown brings it back with the toasts on")
	dropdown.set(nil, ns.STANDARD_LOOT_MESSAGES_DISABLE)
	checkEqual(0, chatGroupCount(state, "LOOT"), "and Disable takes it away")

	env.ChatFrame1:AddMessageGroup("LOOT")
	ns.SyncStandardLootMessages()
	checkEqual(1, chatGroupCount(state, "LOOT"), "an ordinary login leaves a hand-ticked Item Loot alone")
end)

test("taking the loot lines off General, or giving them back, prints nothing", function()
	local ns, env = loadAddon()
	local state = env.__state
	local switch = ns.FeatureSwitch("lootToasts")
	state.prints = {}

	switch.set(nil, true)
	checkEqual(0, chatGroupCount(state, "LOOT"), "the lines come off")
	checkEqual(0, #state.prints, "without a word in chat")
	switch.set(nil, false)
	checkEqual(1, chatGroupCount(state, "LOOT"), "the lines come back")
	checkEqual(0, #state.prints, "without a word either")
end)

test("the dropdown sits beside Enable Loot Toasts and leaves with it", function()
	local ns = loadAddon()
	local row = ns.BuildLootToastOptions().args.lootToastsRow
	local dropdown = row.args.control
	checkEqual("select", dropdown.type, "a dropdown")
	checkEqual(
		ns.L["LOOT_TOASTS_STANDARD_MESSAGES_DISABLE"],
		dropdown.values[ns.STANDARD_LOOT_MESSAGES_DISABLE],
		"Disable"
	)
	checkEqual(
		ns.L["LOOT_TOASTS_STANDARD_MESSAGES_ENABLE"],
		dropdown.values[ns.STANDARD_LOOT_MESSAGES_ENABLE],
		"Enable"
	)
	ns.db.profile.lootToasts = false
	check(dropdown.hidden(), "it leaves while the toasts are off")
end)

test("Loot Toasts never brings back loot lines it didn't take", function()
	local ns, env = loadAddon()
	local state = env.__state
	ns.db.profile.lootToasts = true
	env.ChatFrame1:RemoveMessageGroup("LOOT")
	ns.SyncStandardLootMessages()
	ns.FeatureSwitch("lootToasts").set(nil, false)
	checkEqual(0, chatGroupCount(state, "LOOT"), "General stays without Item Loot, as the player had it")
	checkEqual(1, chatGroupCount(state, "MONEY"), "while the Money Loot it took comes back")
end)

test("nothing changes before the General tab has loaded", function()
	local ns, env = loadAddon()
	local state = env.__state
	ns.db.profile.lootToasts = true
	env.ChatFrame1.isInitialized = 0
	ns.SyncStandardLootMessages()
	checkEqual(1, chatGroupCount(state, "LOOT"), "Item Loot is untouched")
	checkEqual(nil, ns.db.char.standardLootMessagesHidden, "and the sync waits for the tab")
end)

--[[
    Blizzard's roll-won window: on a client whose AlertFrame listens for
    LOOT_ITEM_ROLL_WON (WoW Forever), the toasts take that one event off it
    unless the player keeps the window; on one that never listens (the Classic
    clients), GogoLoot never registers it and shows no option.
]]
local function withAlertFrame(listens)
	return function(env)
		env.AlertFrame = env.CreateFrame("Frame")
		function env.AlertFrame:IsEventRegistered(event)
			return self.events[event] ~= nil
		end
		if listens then
			env.AlertFrame:RegisterEvent("LOOT_ITEM_ROLL_WON")
			env.AlertFrame:RegisterEvent("SHOW_LOOT_TOAST")
			env.AlertFrame:RegisterEvent("SHOW_LOOT_TOAST_UPGRADE")
		end
		env.AlertFrame:RegisterEvent("ACHIEVEMENT_EARNED")
	end
end

test("Loot Toasts takes Blizzard's roll-won window away unless the player keeps it", function()
	local ns, env = loadAddon(nil, withAlertFrame(true))
	local alertFrame = env.AlertFrame
	local toggle = ns.BuildLootToastOptions().args.blizzardRollWonToggle

	checkEqual(false, ns.db.profile.lootToastBlizzardRollWon, "the window ships off")
	check(alertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "but with the toasts off, the game keeps it")
	ns.FeatureSwitch("lootToasts").set(nil, true)
	check(not alertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "turning the toasts on takes it away")
	check(alertFrame:IsEventRegistered("ACHIEVEMENT_EARNED"), "and leaves the game's other alerts")
	check(not toggle.hidden(), "the option shows on this client")

	toggle.set(nil, true)
	check(alertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "ticking the option brings it back")
	toggle.set(nil, false)
	check(not alertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "and unticking takes it away again")

	ns.FeatureSwitch("lootToasts").set(nil, false)
	check(alertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "turning the toasts off gives it back")
	check(toggle.hidden(), "and the option leaves with them")
end)

test("a client with no roll-won window gets none, and no option", function()
	local ns, env = loadAddon(nil, withAlertFrame(false))
	ns.FeatureSwitch("lootToasts").set(nil, true)
	ns.db.profile.lootToastBlizzardRollWon = true
	ns.SyncBlizzardRollWonWindow()
	ns.db.profile.lootToastBlizzardLootReceived = true
	ns.SyncBlizzardRollWonWindow()
	check(not env.AlertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "GogoLoot never registers it")
	check(not env.AlertFrame:IsEventRegistered("SHOW_LOOT_TOAST"), "nor the loot received window's")
	local args = ns.BuildLootToastOptions().args
	check(args.blizzardRollWonToggle.hidden(), "and the options stay off the panel")
	check(args.blizzardLootReceivedToggle.hidden(), "every one of them")
	check(args.blizzardBossLootToggle.hidden(), "the boss banner's too")
	for _, row in ipairs(ns.BuildMenuFlyout("rollMessages")) do
		check(row.kind ~= "toggle", "and the menu offers no switch for them")
	end
end)

test("Loot Toasts takes Blizzard's loot received window away unless the player keeps it", function()
	local ns, env = loadAddon(nil, withAlertFrame(true))
	local alertFrame = env.AlertFrame
	local toggle = ns.BuildLootToastOptions().args.blizzardLootReceivedToggle

	checkEqual(false, ns.db.profile.lootToastBlizzardLootReceived, "the window ships off")
	check(alertFrame:IsEventRegistered("SHOW_LOOT_TOAST"), "but with the toasts off, the game keeps it")
	ns.FeatureSwitch("lootToasts").set(nil, true)
	check(not alertFrame:IsEventRegistered("SHOW_LOOT_TOAST"), "turning the toasts on takes it away")
	check(not alertFrame:IsEventRegistered("SHOW_LOOT_TOAST_UPGRADE"), "with its upgraded item window")
	check(
		not alertFrame:IsEventRegistered("SHOW_LOOT_TOAST_LEGENDARY_LOOTED"),
		"and never adds one the client didn't listen for"
	)
	check(not toggle.hidden(), "the option shows on this client")

	toggle.set(nil, true)
	check(alertFrame:IsEventRegistered("SHOW_LOOT_TOAST"), "ticking the option brings it back")
	check(alertFrame:IsEventRegistered("SHOW_LOOT_TOAST_UPGRADE"), "with its upgraded item window")
	check(not alertFrame:IsEventRegistered("SHOW_LOOT_TOAST_LEGENDARY_LOOTED"), "and still nothing new")
	check(not alertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "the roll winner window keeps its own switch")
end)

test("the Roll Messages menu switches the game's loot windows while the toasts are on", function()
	local ns, env = loadAddon(nil, withAlertFrame(true))
	local function SwitchRows()
		local switches = {}
		for _, row in ipairs(ns.BuildMenuFlyout("rollMessages")) do
			if row.kind == "toggle" then
				switches[#switches + 1] = row
			end
		end
		return switches
	end

	checkEqual(0, #SwitchRows(), "with the toasts off, nothing is muted, so no switches")
	ns.FeatureSwitch("lootToasts").set(nil, true)
	local switches = SwitchRows()
	checkEqual(2, #switches, "the two windows this client has, and no boss banner")
	checkEqual(false, switches[1].on, "each shown off")
	switches[1].onClick()
	checkEqual(true, ns.db.profile.lootToastBlizzardRollWon, "a click keeps the game's window")
	check(env.AlertFrame:IsEventRegistered("LOOT_ITEM_ROLL_WON"), "and puts it back on screen")
end)

-- WoW Forever's boss kill banner lists each item and who got it; its own switch keeps or mutes that list.
local function withBossBanner(env)
	withAlertFrame(true)(env)
	env.BossBanner = env.CreateFrame("Frame")
	function env.BossBanner:IsEventRegistered(event)
		return self.events[event] ~= nil
	end
	env.BossBanner:RegisterEvent("BOSS_KILL")
	env.BossBanner:RegisterEvent("ENCOUNTER_LOOT_RECEIVED")
end

test("Loot Toasts takes the boss banner's loot winners away unless the player keeps them", function()
	local ns, env = loadAddon(nil, withBossBanner)
	local banner = env.BossBanner
	local toggle = ns.BuildLootToastOptions().args.blizzardBossLootToggle

	checkEqual(false, ns.db.profile.lootToastBlizzardBossLoot, "the loot list ships off")
	check(banner:IsEventRegistered("ENCOUNTER_LOOT_RECEIVED"), "with the toasts off, the banner keeps its loot list")
	ns.FeatureSwitch("lootToasts").set(nil, true)
	check(not banner:IsEventRegistered("ENCOUNTER_LOOT_RECEIVED"), "turning the toasts on takes the loot list away")
	check(banner:IsEventRegistered("BOSS_KILL"), "and the boss defeated banner itself stays")

	toggle.set(nil, true)
	check(banner:IsEventRegistered("ENCOUNTER_LOOT_RECEIVED"), "ticking the option brings the loot list back")
	toggle.set(nil, false)
	check(not banner:IsEventRegistered("ENCOUNTER_LOOT_RECEIVED"), "and unticking takes it away again")

	ns.FeatureSwitch("lootToasts").set(nil, false)
	check(banner:IsEventRegistered("ENCOUNTER_LOOT_RECEIVED"), "turning the toasts off gives it back")
end)

-- Print Winner Summary reads the roll lines whether or not they are drawn. It needs Hide Roll Messages, not the toasts.
test("two copies of one item rolled at once keep their own winning rolls", function()
	local ns, env = loadAddon()
	local profile = ns.db.profile
	profile.lootToasts = true
	profile.lootToastsIntroSeen = true
	local state = env.__state
	state.inGroup = true
	state.groupMembers = 3
	state.unitNames.party1 = "Aero"
	state.unitNames.party2 = "Bram"
	knownItem(env, 15259, "Hefty Battlehammer", 2, ns.ITEM_CLASS_WEAPON)
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_NEED:format(21, 87, hammer, "Aero"))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_NEED:format(22, 64, hammer, "Bram"))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_NEED:format(22, 12, hammer, "Aero"))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(21, "Aero", hammer))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format("Aero", hammer))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(22, "Bram", hammer))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM:format("Bram", hammer))

	check(toastShowing(env, "Need 87|r)"), "the first copy keeps its winner's roll")
	check(toastShowing(env, "Need 64|r)"), "and the second copy keeps its own")
end)

test("the winner summary names the winner, the item and the winning roll", function()
	local ns, env = loadAddon()
	local state = env.__state
	local L = ns.L
	ns.db.profile.autoGreed = true
	checkEqual(false, ns.db.profile.lootToasts, "with the toasts off")
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")
	local function lastPrint()
		return (state.prints[#state.prints] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	end

	state.prints = {}
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_GREED:format(11, 95, hammer, "Aero"))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_GREED:format(11, 40, hammer, "Tester"))
	checkEqual(0, #state.prints, "nothing prints while the roll is open")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(11, "Aero", hammer))
	checkEqual(1, #state.prints, "one line when it's won")
	check(lastPrint():find(L["ADDON_TITLE"] .. " // Aero won ", 1, true) ~= nil, "naming the winner, name first")
	check(lastPrint():find("Hefty Battlehammer", 1, true) ~= nil, "the item")
	check(lastPrint():find(", " .. env.GREED .. " 95.", 1, true) ~= nil, "and the winning roll, not another")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON_NO_SPAM_GREED:format(12, "Aero", hammer, 33))
	check(lastPrint():find(", " .. env.GREED .. " 33.", 1, true) ~= nil, "the spam-free won line carries its own roll")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_YOU_WON:format(13, hammer))
	check(lastPrint():find(L["ADDON_TITLE"] .. " // You won ", 1, true) ~= nil, "the player's own win")
	check(lastPrint():sub(-1) == ".", "with no roll seen, it ends on the item")

	state.prints = {}
	ns.db.profile.winnerSummary = ns.WINNER_SUMMARY_NONE
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(14, "Aero", hammer))
	checkEqual(0, #state.prints, "Don't Print Winner Summary prints nothing")
	ns.db.profile.winnerSummary = ns.WINNER_SUMMARY_PRINT
	ns.db.profile.hideRollMessages = false
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(15, "Aero", hammer))
	checkEqual(0, #state.prints, "nor does it with Hide Roll Messages off")
	ns.db.profile.hideRollMessages = true
	ns.db.profile.autoGreed = false
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(16, "Aero", hammer))
	checkEqual(0, #state.prints, "or with Automated Rolls off")
end)

test("the winner summary names a group member in their class color", function()
	local ns, env = loadAddon()
	local state = env.__state
	ns.db.profile.autoGreed = true
	state.inGroup = true
	state.groupMembers = 2
	state.unitNames.party1 = "Aero"
	state.playerClassFile = "ROGUE"
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")
	state.prints = {}
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON_NO_SPAM_GREED:format(11, "Aero", hammer, 95))
	check((state.prints[1] or ""):find("|cffFFF468Aero|r won ", 1, true) ~= nil, "Aero, in Rogue yellow")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON_NO_SPAM_GREED:format(12, "Stranger", hammer, 95))
	check((state.prints[2] or ""):find("Stranger won ", 1, true) ~= nil, "a name the roster doesn't hold reads plain")
end)

test("the winner summary sits beside Hide Roll Messages, its example under it", function()
	local ns, env = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args
	ns.db.profile.autoGreed = true
	local dropdown = args.hideRollMessagesRow.args.control
	checkEqual("select", dropdown.type, "a dropdown beside the toggle")
	checkEqual(ns.L["ROLLS_WINNER_SUMMARY_PRINT"], dropdown.values[ns.WINNER_SUMMARY_PRINT], "Print Winner Summary")
	checkEqual(ns.L["ROLLS_WINNER_SUMMARY_NONE"], dropdown.values[ns.WINNER_SUMMARY_NONE], "Don't Print Winner Summary")
	ns.db.profile.hideRollMessages = false
	check(dropdown.hidden(), "it leaves while Hide Roll Messages is off")
	local row = args.winnerSummaryExampleRow
	check(row.hidden(), "and so does its example, since nothing prints")
	ns.db.profile.hideRollMessages = true
	check(not row.hidden(), "the example shows while the summary prints")
	local example = row.args.lines.args.cell1.name()
	check(
		example:find(ns.GetColor("INFO") .. ns.L["ADDON_TITLE"] .. "|r", 1, true) ~= nil,
		"the example is the printed line"
	)
	check(example:find(ns.GetClassColor("DRUID") .. "Aero|r", 1, true) ~= nil, "naming Aero in Druid orange")
	check(example:find(", " .. env.GREED .. " 95.", 1, true) ~= nil, "with its roll")
	ns.db.profile.winnerSummary = ns.WINNER_SUMMARY_NONE
	check(row.hidden(), "and leaves when the dropdown says not to print")
end)

-- Read through the client's own formats, the hidden [Loot] link dropped.
test("roll lines give the player, the roll and the item", function()
	local ns, env = loadAddon()
	local hammer = itemLink(15259, "Hefty Battlehammer", "1eff00")
	local name, kind, roll, link = ns.ParseRollResultMessage(env.LOOT_ROLL_ROLLED_GREED:format(9, 54, hammer, "Aero"))
	checkEqual("Aero", name, "the player")
	checkEqual(ns.ROLL_KIND_GREED, kind, "the kind of roll")
	checkEqual(54, roll, "the number, not the history link's")
	checkEqual(hammer, link, "the item")
	name, kind, roll = ns.ParseRollResultMessage(env.LOOT_ROLL_ROLLED_DE:format(12, hammer, "Aero"))
	checkEqual("Aero", name, "a line with no history link names the player")
	checkEqual(ns.ROLL_KIND_DISENCHANT, kind, "and the kind")
	checkEqual(12, roll, "with its number")

	local isWon, winner, wonLink, wonKind = ns.ParseRollWonMessage(env.LOOT_ROLL_WON:format(9, "Aero", hammer))
	check(
		isWon and winner == "Aero" and wonLink == hammer and wonKind == nil,
		"who won, with no roll on the plain line"
	)
	isWon, winner = ns.ParseRollWonMessage(env.LOOT_ROLL_YOU_WON:format(9, hammer))
	check(isWon and winner == nil, "the player's own win names nobody")
	local wonRoll
	isWon, winner, wonLink, wonKind, wonRoll =
		ns.ParseRollWonMessage(env.LOOT_ROLL_YOU_WON_NO_SPAM_NEED:format(9, hammer, 87))
	check(isWon and winner == nil and wonLink == hammer, "the quiet form names the item")
	check(wonKind == ns.ROLL_KIND_NEED and wonRoll == 87, "and carries the roll")
	checkEqual(nil, ns.ParseRollWonMessage(env.LOOT_ITEM:format("Aero", hammer)), "a loot line is no win")
	checkEqual(nil, ns.ParseRollResultMessage(env.LOOT_ITEM:format("Aero", hammer)), "nor a roll")
end)

--[[
    WoW Forever and Retail print the player's own loot lines without the full
    stop Era's carry, and color links by named quality. The patterns come from
    the client's own formats, so that shape reads the same.
]]
test("own loot reads on a client whose formats drop the full stop", function()
	local ns, env = loadAddon(nil, function(clientEnv)
		clientEnv.LOOT_ITEM_SELF = "You receive loot: %s"
		clientEnv.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d"
		clientEnv.LOOT_ITEM_PUSHED_SELF = "You receive item: %s"
		clientEnv.LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d"
	end)
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 117, "Tough Jerky", 1, ns.ITEM_CLASS_CONSUMABLE)
	local link = "|cnIQ1:|Hitem:117::::::::3:1491:::::::::|h[Tough Jerky]|h|r"

	local parsedLink, quantity = ns.ParseOwnLootMessage(env.LOOT_ITEM_SELF:format(link))
	checkEqual(link, parsedLink, "a single item")
	checkEqual(1, quantity, "counts one")
	parsedLink, quantity = ns.ParseOwnLootMessage(env.LOOT_ITEM_SELF_MULTIPLE:format(link, 5))
	checkEqual(link, parsedLink, "a stack keeps its link")
	checkEqual(5, quantity, "and its count")

	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(link))
	check(toastShowing(env, "Tough Jerky"), "and it toasts")
end)

test("the handle's Lock Position button locks it and keeps the toasts on", function()
	local ns = loadAddon()
	ns.db.profile.lootToasts = true
	ns.SetLootToastsUnlocked(true)
	local handle = ns.GetLootToastAnchor()
	checkEqual(ns.L["LOOT_TOASTS_LOCK"], handle.lock:GetText(), "it reads Lock Position")
	handle.lock:GetScript("OnClick")(handle.lock)
	check(not ns.AreLootToastsUnlocked(), "a click locks the handle")
	check(ns.db.profile.lootToasts, "and leaves Loot Toasts on")
	check(ns.db.profile.lootToastsIntroSeen, "and counts as meeting the handle")
end)

-- How many modules are listening for item names; the options' own item watcher may be one.
local function nameWatchers(ns)
	return #(ns.eventHandlers.GET_ITEM_INFO_RECEIVED or {})
end

test("the sample toasts are real items, each quality once before any repeats", function()
	local ns, env = loadAddon()
	local L = ns.L
	local watchers = nameWatchers(ns)
	local NAMES = { [0] = "Rabbit's Foot", "Linen Cloth", "Moss Agate", "Arcanite Reaper", "Earthshaker" }
	for quality, name in pairs(NAMES) do
		knownItem(env, ns.SAMPLE_ITEM_IDS[quality], name, quality)
	end
	local icons = {}
	local iconOf = ns.GetItemIconByID
	ns.GetItemIconByID = function(itemIdentifier)
		icons[itemIdentifier] = true
		return iconOf(itemIdentifier)
	end
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastMaxVisible = 5
	for _, row in ipairs(ns.LOOT_TOAST_FILTER_ROWS) do
		if row.rarity then
			ns.db.profile.lootToastMine[row.key] = false
		end
	end
	ns.SetLootToastsUnlocked(true)
	checkEqual(5, #visibleToastTexts(env), "a sample per row")
	for quality, name in pairs(NAMES) do
		check(toastShowing(env, ns.GetQualityColor(quality) .. name .. "|r"), name .. " shows in its own color")
		check(icons[ns.SAMPLE_ITEM_IDS[quality]], name .. " brings its own icon")
	end
	check(not toastShowing(env, L["LOOT_TOASTS_EXAMPLE_ITEM"]), "with no stand-in left")
	checkEqual(watchers, nameWatchers(ns), "and nothing to wait for")

	-- Only Rare and better ticked under Mine: two qualities, taking turns.
	for _, row in ipairs(ns.LOOT_TOAST_FILTER_ROWS) do
		if row.rarity then
			ns.db.profile.lootToastMine[row.key] = true
			ns.db.profile.lootToastMineQuality[row.key] = 3
		end
	end
	ns.db.profile.lootToastMaxVisible = 3
	ns.ApplyLootToastLimit()
	checkEqual(3, #visibleToastTexts(env), "three rows")
	check(toastShowing(env, NAMES[3]) and toastShowing(env, NAMES[4]), "both qualities show before one repeats")
	for quality = 0, 2 do
		check(not toastShowing(env, NAMES[quality]), NAMES[quality] .. " is below the lowest quality ticked")
	end
end)

test("a sample toast stands in until its item's name loads", function()
	local ns, env = loadAddon()
	local L = ns.L
	local watchers = nameWatchers(ns)
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastMaxVisible = 5
	for _, row in ipairs(ns.LOOT_TOAST_FILTER_ROWS) do
		if row.rarity then
			ns.db.profile.lootToastMine[row.key] = false
		end
	end
	ns.SetLootToastsUnlocked(true)
	check(toastShowing(env, L["LOOT_TOASTS_EXAMPLE_ITEM"]), "the stand-in shows while nothing has loaded")

	local before = visibleToastTexts(env)
	knownItem(env, ns.SAMPLE_ITEM_IDS[4], "Earthshaker", 4)
	fire(ns, "GET_ITEM_INFO_RECEIVED", ns.SAMPLE_ITEM_IDS[4], true)
	local after = visibleToastTexts(env)
	local changed = 0
	for index, text in ipairs(after) do
		if text ~= before[index] then
			changed = changed + 1
			checkEqual(ns.GetQualityColor(4) .. "Earthshaker|r", text, "the name lands on its own sample")
		end
	end
	checkEqual(1, changed, "and the others stay where they are")

	fire(ns, "GET_ITEM_INFO_RECEIVED", ns.SAMPLE_ITEM_IDS[3], false)
	check(toastShowing(env, L["LOOT_TOASTS_EXAMPLE_ITEM"]), "an item the server won't send keeps its stand-in")

	ns.SetLootToastsUnlocked(false)
	checkEqual(watchers, nameWatchers(ns), "locking stops the wait")
	knownItem(env, ns.SAMPLE_ITEM_IDS[2], "Moss Agate", 2)
	fire(ns, "GET_ITEM_INFO_RECEIVED", ns.SAMPLE_ITEM_IDS[2], true)
	check(not toastShowing(env, "Moss Agate"), "and a late name puts nothing on screen")

	ns.SetLootToastsUnlocked(true)
	for _, itemIdentifier in pairs(ns.SAMPLE_ITEM_IDS) do
		fire(ns, "GET_ITEM_INFO_RECEIVED", itemIdentifier, false)
	end
	checkEqual(watchers + 1, nameWatchers(ns), "the watcher never leaves inside its own event")
	Fake.advance(env, 0.1)
	checkEqual(watchers, nameWatchers(ns), "but goes right after the last answer")
end)

-- Titled as every window is, and Escape puts it away as a right-click does.
test("the handle reads Loot Toasts // GogoLoot, and Escape locks it", function()
	local ns, env = loadAddon()
	local L = ns.L
	ns.db.profile.lootToasts = true
	ns.SetLootToastsUnlocked(true)
	local handle = ns.GetLootToastAnchor()
	checkEqual(ns.MenuKit.WindowTitle(L["LOOT_TOASTS_HANDLE_TITLE"]), handle.title:GetText(), "the window's title")
	local lines = handle.label:GetText()
	check(
		lines:find(L["LOOT_TOASTS_CLICK_DRAG"], 1, true) ~= nil
			and lines:find(L["LOOT_TOASTS_RIGHT_CLICK_LOCK"], 1, true) ~= nil,
		"then how to move it and lock it"
	)
	local named = false
	for _, name in ipairs(env.UISpecialFrames) do
		named = named or name == "GogoLootLootToastAnchor"
	end
	check(named, "named for Escape")
	handle:Hide()
	handle:GetScript("OnHide")(handle)
	check(not ns.AreLootToastsUnlocked(), "Escape locks it")
	check(ns.db.profile.lootToasts, "and leaves Loot Toasts on")
	check(ns.db.profile.lootToastsIntroSeen, "and counts as meeting the handle")
end)

test("toasts introduce themselves once per profile", function()
	local ns = loadAddon()
	ns.db.profile.lootToasts = true
	fire(ns, "PLAYER_LOGIN")
	check(ns.AreLootToastsUnlocked(), "a profile that hasn't met the handle is shown it")
	ns.DismissLootToastIntro()
	ns.SetLootToastsUnlocked(false)
	fire(ns, "PLAYER_LOGIN")
	check(not ns.AreLootToastsUnlocked(), "and not again once it has been put away")

	ns.SetLootToastsEnabled(false)
	check(not ns.db.profile.lootToasts, "the handle's Disable button turns the feature off")
end)

--------------------------------------------------------------------------------
-- Merged Features: Lockbox Tooltips
--------------------------------------------------------------------------------

local function tooltipHasLine(tooltip, needle)
	for _, line in ipairs(tooltip.lines) do
		if type(line) == "string" and line:find(needle, 1, true) then
			return true
		end
	end
	return false
end

test("a lockbox tooltip names the skill it needs, for a rogue by default", function()
	-- The skill-line API resolves once at load, so it is faked before; the skill list starts empty.
	local ns, env = loadAddon(nil, function(env)
		env.GetNumSkillLines = function()
			return env.__state.skillLineCount or 0
		end
		env.GetSkillLineInfo = function()
			return "Lockpicking", false, nil, 100
		end
	end)
	fire(ns, "PLAYER_LOGIN")
	putInBag(env, 0, 1, IRON_LOCKBOX, "Iron Lockbox", { locked = true })

	env.GameTooltip:SetBagItem(0, 1)
	check(not tooltipHasLine(env.GameTooltip, env.ITEM_REQ_SKILL:format("Lockpicking")), "not for a warrior")

	env.__state.playerClassFile = "ROGUE"
	env.GameTooltip:SetBagItem(0, 1)
	check(tooltipHasLine(env.GameTooltip, env.ITEM_REQ_SKILL:format("Lockpicking")), "for a rogue")

	env.__state.skillLineCount = 1
	env.GameTooltip:SetBagItem(0, 1)
	check(tooltipHasLine(env.GameTooltip, ns.GetColor("ON")), "a rogue who can pick it sees it in green")

	putInBag(env, 0, 2, CLAM, "Big-mouth Clam")
	env.GameTooltip:SetBagItem(0, 2)
	check(not tooltipHasLine(env.GameTooltip, ns.L["ADDON_TITLE"]), "and a clam gets no block at all")
end)

-- Every GogoLoot block on a tooltip opens alike: what it is on the left, GogoLoot on the right, rows one step in.
test("GogoLoot's tooltip blocks open with what they are, GogoLoot on the right, rows one step in", function()
	local ns, env = loadAddon(nil, function(env)
		env.GetNumSkillLines = function()
			return 0
		end
	end)
	local L = ns.L
	fire(ns, "PLAYER_LOGIN")
	local function headerAt(tooltip, title)
		for index, line in ipairs(tooltip.lines) do
			if line == title then
				return index
			end
		end
	end

	env.__state.playerClassFile = "ROGUE"
	putInBag(env, 0, 1, IRON_LOCKBOX, "Iron Lockbox", { locked = true })
	local tooltip = env.GameTooltip
	tooltip:SetBagItem(0, 1)
	local skillName = ns.GetLockpickingSkillName()
	local at = headerAt(tooltip, skillName)
	check(skillName ~= nil and at ~= nil, "a lockbox's block is headed by the game's own name for Lockpicking")
	checkEqual(L["ADDON_SHORT_NAME"], at and tooltip.rightLines[at], "with GogoLoot on the right")
	check(tooltip.lines[at + 1]:find("^" .. ns.TOOLTIP_INDENT) ~= nil, "its row one step in")
	rawget(tooltip, "__postHooks").SetBagItem(tooltip, 0, 1)
	checkEqual(at + 1, #tooltip.lines, "and a tooltip drawn again gets no second block")

	-- Automated Roll Preview adds its block during the build, before this hook runs.
	tooltip:SetLines({ "Iron Lockbox", env.LOCKED })
	ns:AddTooltipHeader(tooltip, L["ROLL_PREVIEW_TOOLTIP_HEADER"])
	rawget(tooltip, "__postHooks").SetBagItem(tooltip, 0, 1)
	check(
		headerAt(tooltip, skillName) ~= nil,
		"another GogoLoot block above it doesn't keep the Lockpicking block away"
	)

	fire(ns, "TRADE_SHOW")
	local checkbox
	for _, frame in ipairs(env.__state.createdFrames) do
		if rawget(frame, "frameName") == "GogoLootTradeAnnounceCheckbox" then
			checkbox = frame
		end
	end
	tooltip:ClearLines()
	checkbox.scripts.OnEnter(checkbox)
	checkEqual(L["TAB_TRADE_ANNOUNCEMENTS"], tooltip.lines[1], "the trade box's tooltip is headed by what it is")
	checkEqual(L["ADDON_SHORT_NAME"], tooltip.rightLines[1], "with GogoLoot on the right, not a line of its own")
	checkEqual(ns.TOOLTIP_INDENT .. L["TRADE_WHEN"], tooltip.lines[4], "When one step in")
	checkEqual(ns.TOOLTIP_INDENT .. L["TRADE_CHANNEL"], tooltip.lines[5], "and Channel")
end)

test("a lockbox in the loot window gets the same block as in the bags", function()
	local ns, env = loadAddon(nil, function(env)
		env.GameTooltip.SetLootItem = function(self, slotIndex)
			self:SetLines({ "Iron Lockbox", env.LOCKED })
			self.shown = true
			local postHooks = rawget(self, "__postHooks")
			if postHooks and postHooks.SetLootItem then
				postHooks.SetLootItem(self, slotIndex)
			end
		end
	end)
	fire(ns, "PLAYER_LOGIN")
	env.__state.playerClassFile = "ROGUE"
	env.__state.lootSlots =
		{ { link = itemLink(IRON_LOCKBOX, "Iron Lockbox") }, { link = itemLink(CLAM, "Big-mouth Clam") } }

	env.GameTooltip:SetLootItem(1)
	check(
		tooltipHasLine(env.GameTooltip, env.ITEM_REQ_SKILL:format("Lockpicking")),
		"the loot window's lockbox names its skill"
	)
	env.GameTooltip:SetLootItem(2)
	check(not tooltipHasLine(env.GameTooltip, ns.L["ADDON_TITLE"]), "and a clam there gets no block")
end)

test("a lockbox in a main bank slot gets the same block as in the bags", function()
	local ns, env = loadAddon(nil, function(env)
		env.GameTooltip.SetInventoryItem = function(self, unitIdentifier, slotIndex)
			self:SetLines({ "Iron Lockbox", env.LOCKED })
			self.shown = true
			local postHooks = rawget(self, "__postHooks")
			if postHooks and postHooks.SetInventoryItem then
				postHooks.SetInventoryItem(self, unitIdentifier, slotIndex)
			end
		end
	end)
	fire(ns, "PLAYER_LOGIN")
	env.__state.playerClassFile = "ROGUE"
	env.__state.equipped[40] = itemLink(IRON_LOCKBOX, "Iron Lockbox")

	env.GameTooltip:SetInventoryItem("player", 40)
	check(
		tooltipHasLine(env.GameTooltip, env.ITEM_REQ_SKILL:format("Lockpicking")),
		"the bank slot's lockbox names its skill"
	)
end)

test("without Lockbox Tooltips loaded, the Lockboxes panel drops its rows", function()
	local ns = loadAddon()
	check(ns.BuildLockboxOptions().args.tooltipsRow ~= nil, "the tooltip row shows where the feature loads")
	ns.GetLockpickingSkillName = nil
	local args = ns.BuildLockboxOptions().args
	checkEqual(nil, args.tooltipsRow, "and leaves where it doesn't, as on MoP Classic")
	check(args.notificationsRow ~= nil, "while the notices stay")
	checkEqual(
		ns.L["LOCKBOXES_SECTION_DESCRIPTION_NO_TOOLTIPS"]:format("Rogue"),
		args.description.name,
		"and the description says only who picks a lockbox, with no blank where the skill would go"
	)
end)

test("WoW Forever never reads a skill rank, even with skill-line globals put back", function()
	local ns = loadAddon(nil, function(env)
		local readMetadata = env.C_AddOns.GetAddOnMetadata
		env.C_AddOns.GetAddOnMetadata = function(addonName, field)
			if field == "X-Flavor" then
				return "Camelot"
			end
			return readMetadata(addonName, field)
		end
		env.GetNumSkillLines = function()
			return 1
		end
		env.GetSkillLineInfo = function()
			return "Lockpicking", false, nil, 100
		end
	end)
	checkEqual(nil, ns.GetSkillLineRankByName("Lockpicking"), "the rank stays unknown")
end)

test("a skill count that isn't a number reads as unknown", function()
	local ns = loadAddon(nil, function(env)
		env.GetNumSkillLines = function()
			return nil
		end
		env.GetSkillLineInfo = function()
			return "Lockpicking", false, nil, 100
		end
	end)
	checkEqual(nil, ns.GetSkillLineRankByName("Lockpicking"), "rather than throwing")
end)

--[[
    The skill list shows skill-line names, and in esMX the Lockpicking spell
    ("Forzar cerraduras") and skill line ("Ganzúa") are named differently: the
    rank is found by the skill line's name, never the spell's.
]]
test("a rogue's lockpicking rank is found by the skill line's name, not the spell's", function()
	local ns, env = loadAddon(nil, function(env)
		env.__state.skillLineNames[633] = "Ganzúa"
		env.GetNumSkillLines = function()
			return 1
		end
		env.GetSkillLineInfo = function()
			return "Ganzúa", false, nil, 100
		end
	end)
	fire(ns, "PLAYER_LOGIN")
	putInBag(env, 0, 1, IRON_LOCKBOX, "Iron Lockbox", { locked = true })
	env.__state.playerClassFile = "ROGUE"
	env.C_Spell.GetSpellName = function()
		return "Forzar cerraduras"
	end
	env.GameTooltip:SetBagItem(0, 1)
	checkEqual(100, ns.GetPlayerLockpickingSkill(), "the rank reads off the skill line")
	check(tooltipHasLine(env.GameTooltip, env.ITEM_REQ_SKILL:format("Ganzúa")), "and the block names the skill line")
end)

--------------------------------------------------------------------------------
-- Merged Features: Mini-map Button
--------------------------------------------------------------------------------

-- A second Left-Click closes the menu (Style Guide → MINIMAP MENU → Button Clicks).
test("the mini-map button's Left-Click holds the menu, and no other click does anything", function()
	local ns, env = loadAddon()
	local button = env.__state.brokerObjects.GogoLoot
	check(button ~= nil, "the button exists")
	local opened = 0
	ns.OpenOptionsPanel = function()
		opened = opened + 1
	end
	local profile = ns.db.profile
	local function snapshot()
		return table.concat({
			tostring(profile.autoGreed),
			tostring(profile.autoOpen),
			tostring(profile.lootNotifications),
			tostring(profile.autoMasterLoot),
			tostring(ns.db.global.speedyLoot),
		}, " ")
	end
	local frame = env.CreateFrame("Button")
	local before = snapshot()

	button.OnClick(frame, "LeftButton")
	check(ns.IsMenuShown(), "left-click opens the menu")
	checkEqual(before, snapshot(), "and switches nothing")
	button.OnClick(frame, "LeftButton")
	check(not ns.IsMenuShown(), "a second left-click closes it")

	for _, click in ipairs({
		{ "RightButton", false },
		{ "MiddleButton", false },
		{ "LeftButton", true },
		{ "RightButton", true },
		{ "MiddleButton", true },
	}) do
		env.__state.shiftDown = click[2]
		if not click[2] or click[1] ~= "LeftButton" then
			button.OnClick(frame, click[1])
			checkEqual(before, snapshot(), (click[2] and "shift + " or "") .. click[1] .. " switches nothing")
		end
	end
	env.__state.shiftDown = false
	checkEqual(0, opened, "and no click opens the options")
end)

test("no menu row names a click, and each Toggle row flips its block's switch", function()
	local ns = loadAddon()
	local L = ns.L
	local profile = ns.db.profile
	local clickNames =
		{ [L["MENU_CLICK_LEFT"]] = true, [L["MENU_CLICK_RIGHT"]] = true, [L["MENU_CLICK_MIDDLE"]] = true }
	local toggles = 0
	for _, entry in ipairs(ns.BuildMenuEntries()) do
		check(not (entry.right and clickNames[entry.right]), (entry.left or entry.kind) .. " names no click")
		check(entry.click == nil, (entry.left or entry.kind) .. " carries no click")
		if entry.kind == "action" and entry.left == L["MENU_TOGGLE"] then
			toggles = toggles + 1
			local function Snapshot()
				return table.concat({
					tostring(profile.autoGreed),
					tostring(profile.autoOpen),
					tostring(profile.lootNotifications),
				}, " ")
			end
			local before = Snapshot()
			entry.onClick()
			check(Snapshot() ~= before, "the Toggle row flips a switch")
			entry.onClick()
			checkEqual(before, Snapshot(), "and flips it back")
		end
	end
	checkEqual(3, toggles, "three Toggle rows, one per block")
end)

test("the mini-map menu leads with the boxes still waiting on a lock", function()
	local ns, env = loadAddon()
	local L = ns.L
	checkEqual(
		L["TAB_AUTOMATED_ROLLS"],
		ns.BuildMenuEntries()[3].left,
		"with nothing locked, Automated Rolls follows the title"
	)
	putInBag(env, 0, 1, IRON_LOCKBOX, "Iron Lockbox", { locked = true })
	local entries = ns.BuildMenuEntries()
	checkEqual("header", entries[1].kind, "the add-on's name heads it")
	checkEqual(L["MINIMAP_LOCKED_ITEMS"], entries[3].left, "Locked Items follows the title")
	checkEqual("item", entries[4].kind, "an item row per box")
	check(entries[4].left:find("Iron Lockbox", 1, true) ~= nil, "naming the box")
	checkEqual(nil, entries[4].left:find("[Iron Lockbox]", 1, true), "without the link's brackets")
	checkEqual("note", entries[5].kind, "then the gray note on what to do")
	check(entries[5].left:find(env.LOCALIZED_CLASS_NAMES_MALE.ROGUE, 1, true) ~= nil, "a Rogue can pick them")
	checkEqual(L["TAB_AUTOMATED_ROLLS"], entries[6].left, "then the feature blocks")
end)

test("the menu's Locked Items lists eight boxes, then counts the rest", function()
	local ns, env = loadAddon()
	local L = ns.L
	env.__state.bagSlotCount = 10
	for slot = 1, 10 do
		putInBag(env, 0, slot, 90000 + slot, "Box " .. slot, { locked = true })
		ns.OPENABLE_ITEMS[90000 + slot] = ns.OPENING_OPEN
	end
	local entries = ns.BuildMenuEntries()
	local items, more = 0, nil
	for _, entry in ipairs(entries) do
		if entry.kind == "item" then
			items = items + 1
		elseif entry.kind == "note" and entry.left == L["MENU_MORE"]:format(2) then
			more = entry
		end
	end
	checkEqual(8, items, "eight item rows")
	check(more ~= nil, "and a note counting the two more")
end)

-- Parked out of the TOCs, the loot windows' files never load; the button and /gogo must not reach for them.
test("with the loot windows unloaded, the mini-map and /gogo leave them out", function()
	local ns, env = loadAddon()
	ns.db.profile.lootMaster = true
	for _, name in ipairs({
		"GetRollListEntries",
		"ShowLootMaster",
		"ShowLootTracker",
		"ToggleLootMaster",
		"ToggleLootTracker",
		"PrintDrops",
	}) do
		ns[name] = nil
	end
	local opened = 0
	ns.OpenOptionsPanel = function()
		opened = opened + 1
	end
	local button = env.__state.brokerObjects.GogoLoot
	local frame = env.CreateFrame("Button")
	check(pcall(button.OnClick, frame, "LeftButton"), "the menu opens")
	check(ns.IsMenuShown(), "and shows")
	check(pcall(button.OnClick, frame, "MiddleButton"), "a plain middle-click does nothing")
	check(pcall(env.SlashCmdList.GOGOLOOT, "master"), "/gogo master doesn't throw")
	checkEqual(1, opened, "and opens the options instead")
end)

-- The set-and-forget features (Speedy Loot, Automated Master Looting...) are in More Features, not blocks.
test("the mini-map menu lists its blocks, then More Features and Options", function()
	local ns = loadAddon()
	local L = ns.L
	local entries = ns.BuildMenuEntries()
	local function indexOf(predicate, after)
		for index = (after or 0) + 1, #entries do
			if predicate(entries[index]) then
				return index
			end
		end
	end
	local previous = 0
	for _, block in ipairs({
		{ L["TAB_AUTOMATED_ROLLS"] },
		{ L["TAB_AUTOMATED_OPENING"] },
		{ L["TAB_ANNOUNCEMENTS"] },
	}) do
		local title = indexOf(function(entry)
			return entry.kind == "status" and entry.left == block[1]
		end, previous)
		check(title ~= nil, block[1] .. " has a block, after the one before it")
		checkEqual("description", title and entries[title + 1].kind, block[1] .. " says what it does")
		local toggle = title and indexOf(function(entry)
			return entry.left == L["MENU_TOGGLE"]
		end, title)
		checkEqual("action", toggle and entries[toggle].kind, block[1] .. "'s Toggle is a blue action row")
		checkEqual(nil, toggle and entries[toggle].right, "naming no click")
		previous = toggle or previous
	end
	local more = entries[previous + 1]
	checkEqual("submenu", more and more.kind, "More Features follows the blocks")
	checkEqual(L["MENU_MORE_FEATURES"], more and more.left, "under its own name")
	checkEqual("spacer", entries[#entries - 2].kind, "then a spacer")
	checkEqual("separator", entries[#entries - 1].kind, "a separator")
	checkEqual(L["MENU_OPTIONS"], entries[#entries].left, "and the Options row closes it, straight after")
	checkEqual(nil, entries[#entries].right, "naming no click")
	for _, entry in ipairs(entries) do
		check(
			entry.left ~= L["TAB_SPEEDY_LOOT"] and entry.left ~= L["TAB_MASTER_LOOTER"],
			"no block for a set-and-forget feature"
		)
	end
end)

-- In the options' main-page order, counted the kit's way: Off, a bar, then On.
test("More Features counts and lists only its own switches", function()
	local ns, env = loadAddon()
	local L = ns.L
	local function moreFeatures()
		for _, entry in ipairs(ns.BuildMenuEntries()) do
			if entry.kind == "submenu" and entry.left == L["MENU_MORE_FEATURES"] then
				return entry
			end
		end
	end
	local rows = moreFeatures().flyout()
	local expected =
		{ "speedyLoot", "lootToasts", "lootSoundsEnabled", "autoMasterLoot", "rollMacro", "tooltipRollPreview" }
	checkEqual(#expected, #rows, "one row per set-and-forget feature")
	for index, setting in ipairs(expected) do
		local feature = ns.GetFeature(setting)
		checkEqual(L[feature.name], rows[index] and rows[index].left, setting .. " in the main page's order")
		checkEqual("toggle", rows[index] and rows[index].kind, setting .. " is a switch")
	end

	local function countText()
		return moreFeatures().right
	end
	local function countOrder(first, second)
		local text = countText()
		local a, b = text:find(first, 1, true), text:find(second, 1, true)
		return a ~= nil and b ~= nil and a < b
	end
	ns.db.global.speedyLoot = true
	ns.db.profile.lootToasts = false
	ns.db.profile.lootSoundsEnabled = false
	ns.db.profile.autoMasterLoot = false
	ns.db.global.rollMacro = false
	ns.db.profile.tooltipRollPreview = false
	checkEqual(1, (ns.CountMoreFeatures()), "one of them on")
	check(
		countOrder(L["MENU_FEATURE_COUNT_OFF"]:format(5), L["MENU_FEATURE_COUNT_ON"]:format(1)),
		"the row says 5 Off, then 1 On"
	)
	check(countOrder(L["MENU_FEATURE_COUNT_OFF"]:format(5), "||"), "with the bar between them")

	ns.db.profile.autoMasterLoot = true
	ns.db.profile.lootToasts = true
	ns.db.profile.lootSoundsEnabled = true
	ns.db.global.rollMacro = true
	ns.db.profile.tooltipRollPreview = true
	check(countText():find(L["MENU_FEATURE_COUNT_ON"]:format(6), 1, true) ~= nil, "all on shows 6 On")
	check(countText():find(L["MENU_FEATURE_COUNT_OFF"]:format(0), 1, true) == nil, "and no Off count")
	for _, setting in ipairs(expected) do
		local feature = ns.GetFeature(setting)
		ns.db[feature.store][setting] = false
	end
	check(countText():find(L["MENU_FEATURE_COUNT_ON"]:format(0), 1, true) == nil, "all off shows no On count")
	check(countText():find(L["MENU_FEATURE_COUNT_OFF"]:format(6), 1, true) ~= nil, "only 6 Off")
	ns.db.global.speedyLoot = true

	ns.db.profile.autoGreed = false
	ns.db.profile.autoOpen = false
	ns.db.profile.lootNotifications = false
	local on, off = ns.CountMoreFeatures()
	checkEqual(1, on, "a block's switch never counts")
	checkEqual(5, off, "on either side")

	-- A row flips its switch the way the options do, side effects first.
	local printed = #env.__state.prints
	rows = moreFeatures().flyout()
	rows[4].onClick()
	checkEqual(true, ns.db.profile.autoMasterLoot, "the Automated Master Looting row switches it on")
	checkEqual(printed + 1, #env.__state.prints, "and says so when you aren't the master looter, as the option does")
	rows[1].onClick()
	checkEqual(false, ns.db.global.speedyLoot, "an account-wide switch flips account-wide")
end)

-- Named with the game's own word for the context: the roll and its quality, or the roll alone on Manual.
test("the mini-map menu reads back what Automated Rolls rolls in each context", function()
	local ns, env = loadAddon()
	local L = ns.L
	ns.db.profile.autoRollActionParty = ns.GREED
	ns.db.profile.autoRollThresholdParty = 2
	ns.db.profile.autoRollActionRaid = ns.MANUAL
	local entries = ns.BuildMenuEntries()
	local rolls
	for index, entry in ipairs(entries) do
		if entry.left == L["MINIMAP_AUTOMATED_ROLLS_DESCRIPTION"] then
			rolls = index
		end
	end
	local party, raid = rolls and entries[rolls + 1], rolls and entries[rolls + 2]
	checkEqual(env.PARTY, party and party.left, "the party row names the context")
	checkEqual(
		"|T"
			.. ns.ROLL_ICONS[ns.GREED]
			.. ":0:0:0:0:32:32:0:32:0:32:255:255:255|t "
			.. L["MENU_ROLLS_SETTING"]:format(
				"Greed",
				ns.GetQualityColor(2) .. L["THRESHOLD_AND_LOWER"]:format("Uncommon") .. "|r"
			),
		party and party.right,
		"and reads its roll with Greed's coin and its quality in the item color"
	)
	checkEqual("value", party and party.kind, "as a value row, so the kit draws it all in light yellow")
	checkEqual(nil, party and party.rightColor, "with no color of its own")
	checkEqual("rollsParty", party and party.submenu, "and opens the party flyout")
	checkEqual(env.RAID, raid and raid.left, "the raid row")
	checkEqual(L["ROLL_MANUAL"], raid and raid.right, "and a Manual raid says only Manual")
	checkEqual("rollsRaid", raid and raid.submenu, "and opens the raid flyout")
end)

test("a pick in a roll flyout keeps the menu open, and the flyout leaves the Sanity Check to the block", function()
	local ns = loadAddon()
	local L = ns.L
	for _, key in ipairs({ "rollsParty", "rollsRaid" }) do
		local rows = ns.BuildMenuFlyout(key)
		local pick, link
		for _, row in ipairs(rows) do
			if row.kind == "choice" and not pick then
				pick = row
			end
			if row.left == L["TAB_SANITY_CHECK"] then
				link = row
			end
		end
		check(pick ~= nil, key .. ": the flyout has picks")
		checkEqual(nil, pick.closes, key .. ": a pick keeps the menu open and redraws it")
		checkEqual(nil, link, key .. ": no Loot Roll Sanity Check link")
		checkEqual(L["TAB_CHARACTER_RULES"], rows[#rows].left, key .. ": it ends on Character Overrides")
	end
end)

test("Loot Announcements opens a flyout of its four switches, only while it's on", function()
	local ns = loadAddon()
	local L = ns.L
	local profile = ns.db.profile
	local function Title()
		for _, entry in ipairs(ns.BuildMenuEntries()) do
			if entry.left == L["TAB_ANNOUNCEMENTS"] then
				return entry
			end
		end
	end

	profile.lootNotifications = true
	checkEqual("announcements", Title().submenu, "on, its title opens the flyout")
	local rows = ns.BuildMenuFlyout("announcements")
	local labels = {
		L["MENU_ANNOUNCE_TRADE"],
		L["MENU_ANNOUNCE_DESTINATIONS"],
		L["MENU_ANNOUNCE_HAND_OUTS_AUTO"],
		L["MENU_ANNOUNCE_HAND_OUTS_MANUAL"],
	}
	checkEqual(#labels, #rows, "the flyout holds the four switches")
	for index, label in ipairs(labels) do
		checkEqual("toggle", rows[index].kind, "each a switch")
		checkEqual(label, rows[index].left, "in the options page's order")
	end

	local synced = 0
	ns.SyncTradeCheckbox = function()
		synced = synced + 1
	end
	local before = profile.announceTrade and true or false
	rows[1].onClick()
	checkEqual(not before, profile.announceTrade and true or false, "Trade Announcements flips its setting")
	checkEqual(1, synced, "and syncs the trade window's box, as its options switch does")

	profile.lootNotifications = false
	checkEqual(nil, Title().submenu, "off, its title has no flyout")
	checkEqual(0, #ns.BuildMenuFlyout("announcements"), "and the flyout is empty")
end)

test("a roll context's flyout sets its roll, quality and Bind on Pickup, and links both override pages", function()
	local ns = loadAddon()
	local L = ns.L
	local profile = ns.db.profile
	profile.autoRollActionRaid = ns.GREED
	profile.autoRollThresholdRaid = 2
	-- A row by its words: an exact match first, else a roll after its icon or a quality inside its color.
	local function find(rows, left)
		for index, row in ipairs(rows) do
			if row.left == left then
				return row, index
			end
		end
		for index, row in ipairs(rows) do
			if row.left and row.left:find(left, 1, true) then
				return row, index
			end
		end
	end
	local rows = ns.BuildMenuFlyout("rollsRaid")
	local automation, automationAt = find(rows, L["MENU_ROLLS_AUTOMATION"])
	local threshold, thresholdAt = find(rows, L["ROLLS_UP_TO_QUALITY"])
	check(automation and automation.kind == "section" and automationAt == 1, "Automation heads it")
	check(threshold and threshold.kind == "section", "then Threshold")
	for offset, action in ipairs(ns.ROLL_OVERRIDE_ORDER) do
		local row = rows[automationAt + offset]
		local label = ns.ROLL_OVERRIDE_LABELS[action]
		check(row and row.left:sub(-#label) == label, "the rolls in order: " .. action)
		check(row and row.left:find("|T", 1, true) == 1, "each after an icon, Manual's a blank: " .. action)
		checkEqual(action == ns.GREED, row and row.selected, "only Greed is checked: " .. action)
		if ns.ROLL_ICONS[action] then
			check(row.left:find(":255:255:255|t", 1, true) ~= nil, "every icon at full strength: " .. action)
		end
	end
	for quality = 0, 4 do
		local row = rows[thresholdAt + 1 + quality]
		check(
			row and row.left:find(ns.ROLL_THRESHOLD_LABELS[quality], 1, true),
			"the qualities Poor to Epic: " .. quality
		)
		checkEqual(quality == 2, row and row.selected, "only Uncommon is checked: " .. quality)
		check(row and row.left:find(ns.GetQualityColor(quality), 1, true) ~= nil, "each in its item color: " .. quality)
	end

	find(rows, ns.ROLL_OVERRIDE_LABELS[ns.NEED]).onClick()
	checkEqual(ns.NEED, profile.autoRollActionRaid, "a roll picked is saved for the raid")
	checkEqual(ns.GREED, profile.autoRollActionParty, "and not the party")
	find(rows, ns.ROLL_THRESHOLD_LABELS[3]).onClick()
	checkEqual(3, profile.autoRollThresholdRaid, "and so is a quality")

	local bindOnPickup = find(rows, L["ROLLS_INCLUDE_BIND_ON_PICKUP"])
	checkEqual(false, bindOnPickup and bindOnPickup.on, "Include Bind on Pickup reads off")
	bindOnPickup.onClick()
	checkEqual(true, profile.rollBindOnPickupRaid, "and switches on for the raid")
	checkEqual(false, profile.rollBindOnPickupParty, "but not the party")

	local note = L["MENU_ROLLS_OVERRIDES_NOTE"]:format(L["TAB_ITEM_OVERRIDES"], L["TAB_CHARACTER_RULES"])
	check(find(rows, note) ~= nil, "the note names both override pages")
	local noteIndex
	for index, row in ipairs(rows) do
		if row.left == note then
			noteIndex = index
		end
	end
	checkEqual("separator", rows[noteIndex - 1].kind, "a line sets the note and its links apart")
	checkEqual("spacer", rows[noteIndex - 2].kind, "after a gap, as the menu's own foot does")
	local itemOverridesLink = find(rows, L["TAB_ITEM_OVERRIDES"])
	local characterLink = find(rows, L["TAB_CHARACTER_RULES"])
	check(
		itemOverridesLink and itemOverridesLink.kind == "action" and itemOverridesLink.onClick,
		"Item Overrides links to its page"
	)
	check(characterLink and characterLink.kind == "action" and characterLink.onClick, "and so does Character Overrides")
	checkEqual("Character Overrides", L["TAB_CHARACTER_RULES"], "under its new name")
	checkEqual("Global Item Overrides", L["TAB_ITEM_OVERRIDES"], "and Item Overrides under its own")

	profile.customRollList = false
	rows = ns.BuildMenuFlyout("rollsRaid")
	check(
		find(rows, L["MENU_ROLLS_OVERRIDE_NOTE"]:format(L["TAB_CHARACTER_RULES"])) ~= nil,
		"with Item Overrides off, the note names Character Overrides alone"
	)
	checkEqual(L["MENU_OFF"], find(rows, L["TAB_ITEM_OVERRIDES"]).right, "and the Item Overrides link says Off")
end)

test("a roll context's flyout drops its quality and Bind on Pickup on Manual, and brings them back", function()
	local ns = loadAddon()
	local L = ns.L
	local profile = ns.db.profile
	profile.autoRollActionRaid = ns.MANUAL
	profile.autoRollThresholdRaid = 3
	profile.rollBindOnPickupRaid = true
	profile.customRollList = true
	local function read()
		local rows, byLeft, noteText = ns.BuildMenuFlyout("rollsRaid"), {}, nil
		for _, row in ipairs(rows) do
			byLeft[row.left or ""] = row
			if row.kind == "note" then
				noteText = row.left
			end
		end
		return rows, byLeft, noteText
	end

	local _, byLeft, note = read()
	checkEqual(nil, byLeft[L["ROLLS_UP_TO_QUALITY"]], "no Up to Quality on Manual")
	checkEqual(nil, byLeft[L["ROLLS_INCLUDE_BIND_ON_PICKUP"]], "nor Include Bind on Pickup")
	checkEqual(L["MENU_ROLLS_MANUAL_NOTE"]:format(L["TAB_ITEM_OVERRIDES"]), note, "the note names Item Overrides alone")
	check(byLeft[L["TAB_ITEM_OVERRIDES"]] and byLeft[L["TAB_CHARACTER_RULES"]], "both pages keep their links")

	profile.customRollList = false
	local rows
	rows, byLeft, note = read()
	checkEqual(nil, note, "with Item Overrides off too, nothing rolls, so there is no note")
	for index, row in ipairs(rows) do
		if row == byLeft[L["TAB_ITEM_OVERRIDES"]] then
			checkEqual("separator", rows[index - 1].kind, "and the line sits right above the links")
		end
	end

	profile.autoRollActionRaid = ns.GREED
	rows, byLeft = read()
	check(byLeft[L["ROLLS_UP_TO_QUALITY"]] ~= nil, "Greed brings Up to Quality back")
	checkEqual(true, byLeft[L["ROLLS_INCLUDE_BIND_ON_PICKUP"]].on, "and Include Bind on Pickup, still on")
	local picked
	for _, row in ipairs(rows) do
		if row.selected and row.left:find(ns.ROLL_THRESHOLD_LABELS[3], 1, true) then
			picked = true
		end
	end
	check(picked, "with Rare still picked")
end)

test("Include Bind on Pickup is set per group context", function()
	local ns, env = loadAddon()
	local args = ns.BuildAutomatedRollOptions().args
	local party, raid = args.bindOnPickupRowParty, args.bindOnPickupRowRaid
	check(
		party and party.order > args.qualityRowParty.order and party.order < args.rollRowRaid.order,
		"Party's sits under its quality"
	)
	check(raid and raid.order > args.qualityRowRaid.order, "and Raid's under its own")
	check(args.rollBindOnPickup == nil, "the one shared row is gone")
	raid.args.cell1.set(nil, true)
	checkEqual(true, ns.db.profile.rollBindOnPickupRaid, "Raid's row writes the raid's setting")
	checkEqual(false, ns.db.profile.rollBindOnPickupParty, "and leaves the party's")
	ns.db.profile.autoRollActionParty = ns.MANUAL
	checkEqual(true, party.hidden(), "a Manual context hides its row")
	checkEqual(false, ns.RollsBindOnPickup(false), "the party reads its own")
	env.__state.inRaid = true
	checkEqual(true, ns.RollsBindOnPickup(true), "and the raid its own")
end)

test("Automated Opening reads On, Paused or Off in the menu", function()
	local ns = loadAddon()
	local L = ns.L
	local function OpeningTitle()
		for _, entry in ipairs(ns.BuildMenuEntries()) do
			if entry.left == L["TAB_AUTOMATED_OPENING"] then
				return entry
			end
		end
	end
	ns.db.profile.autoOpen = true
	local hold = nil
	ns.GetAutomatedOpeningHold = function()
		return hold
	end
	checkEqual(L["MENU_ON"], OpeningTitle().right, "On")
	checkEqual("ON", OpeningTitle().rightColor, "in green")
	for _, reason in ipairs({ "BAGS", "FISHING", "INSTANCE", "GROUP" }) do
		hold = reason
		checkEqual(L["MENU_PAUSED"], OpeningTitle().right, "Paused while held: " .. reason)
		checkEqual("MUTED", OpeningTitle().rightColor, "in gray: " .. reason)
	end
	ns.db.profile.autoOpen = false
	checkEqual(L["MENU_OFF"], OpeningTitle().right, "Off")
	checkEqual("MUTED", OpeningTitle().rightColor, "in gray, never red")
end)

test("the menu's Automated Opening says how many free slots it waits for, only while paused", function()
	local ns = loadAddon()
	local L = ns.L
	local waiting = L["MENU_OPENING_WAITING"]:format(ns.MIN_FREE_SLOTS)
	local function WaitingNote()
		local entries = ns.BuildMenuEntries()
		for index, entry in ipairs(entries) do
			if entry.left == L["MINIMAP_AUTOMATED_OPENING_DESCRIPTION"] then
				local next = entries[index + 1]
				return next and next.kind == "note" and next.left or nil
			end
		end
	end
	local hold = nil
	ns.GetAutomatedOpeningHold = function()
		return hold
	end
	ns.db.profile.autoOpen = true
	checkEqual(nil, WaitingNote(), "no note while opening runs")
	hold = "BAGS"
	checkEqual(waiting, WaitingNote(), "the note while paused, naming the free slots")
	hold = "FISHING"
	checkEqual(L["MENU_OPENING_FISHING_POLE"], WaitingNote(), "the fishing pole's note")
	hold = "INSTANCE"
	checkEqual(L["MENU_OPENING_INSTANCE"], WaitingNote(), "the instance note")
	hold = "GROUP"
	checkEqual(L["MENU_OPENING_GROUP"], WaitingNote(), "the group note")
	ns.db.profile.autoOpen = false
	checkEqual(nil, WaitingNote(), "and none with opening off")
end)

-- A party of four for Roll Audit: Joe the Mage, Sally the Hunter and Mike the Rogue, the player a Druid.
local function rollAuditParty(env)
	env.__state.inGroup = true
	env.__state.groupMembers = 4
	env.__state.unitNames.party1 = "Joe"
	env.__state.unitNames.party2 = "Sally"
	env.__state.unitNames.party3 = "Mike"
	env.__state.unitClasses = { party1 = "MAGE", party2 = "HUNTER", party3 = "ROGUE" }
	env.__state.playerClassFile = "DRUID"
end

-- Hovering an item lists Needs, Greeds, Pass, then No Roll for anyone who never picked; the player shows as You.
test("Roll Audit lists each roll's winner, then everyone's roll in order", function()
	local ns, env = loadAddon()
	local L = ns.L
	rollAuditParty(env)
	local orb = itemLink(12811, "Righteous Orb", "1eff00")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_PASSED:format(5, "Mike", orb))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_GREED:format(5, 99, orb, "Sally"))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_NEED:format(5, 32, orb, "Joe"))
	checkEqual(0, #ns.GetRollAudit(), "a roll still open isn't listed")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON:format(5, "Joe", orb))

	local auditRow
	for _, entry in ipairs(ns.BuildMenuEntries()) do
		if entry.left == L["MENU_RECENT_ROLLS"] then
			auditRow = entry
		end
	end
	checkEqual("rollAudit", auditRow and auditRow.submenu, "the Recent Rolls row opens Recent Rolls")

	local rows = ns.BuildMenuFlyout("rollAudit")
	checkEqual(orb, rows[1].link, "the item first, with no heading over it")
	checkEqual(
		L["MENU_ROLL_AUDIT_WINNER"]:format("|cff" .. ns.CLASS_COLORS.MAGE .. "Joe|r", "Need"),
		rows[1].right,
		"with its winner in his class color and his roll"
	)
	local lines = rows[1].flyout()
	checkEqual(4, #lines, "everyone in the group has a line")
	checkEqual("|cff" .. ns.CLASS_COLORS.MAGE .. "Joe|r", lines[1].left, "Joe's Need first")
	checkEqual(L["MENU_ROLL_AUDIT_RESULT"]:format("Need", 32), lines[1].right, "with his number")
	checkEqual("|cff" .. ns.CLASS_COLORS.HUNTER .. "Sally|r", lines[2].left, "then Sally's Greed")
	checkEqual(L["MENU_ROLL_AUDIT_RESULT"]:format("Greed", 99), lines[2].right, "with hers")
	checkEqual("|cff" .. ns.CLASS_COLORS.ROGUE .. "Mike|r", lines[3].left, "then Mike")
	checkEqual(env.PASS, lines[3].right, "who passed")
	checkEqual("|cff" .. ns.CLASS_COLORS.DRUID .. L["MENU_ROLL_AUDIT_YOU"] .. "|r", lines[4].left, "then You")
	checkEqual(L["MENU_ROLL_AUDIT_NO_ROLL"], lines[4].right, "who never picked")
end)

test(
	"Roll Messages, then Recent Rolls, then Sanity Check; its submenu picks the summary or the game's lines",
	function()
		local ns = loadAddon()
		local L = ns.L
		local function rows()
			local entries = ns.BuildMenuEntries()
			for index, entry in ipairs(entries) do
				if entry.left == L["ROLLS_MESSAGES_HEADER"] then
					return entry, entries[index + 1], entries[index + 2]
				end
			end
		end
		local row, after, last = rows()
		checkEqual("rollMessages", row and row.submenu, "Roll Messages opens its submenu")
		checkEqual(L["MENU_RECENT_ROLLS"], after and after.left, "with Recent Rolls right below it")
		checkEqual(L["TAB_SANITY_CHECK"], last and last.left, "then Loot Roll Sanity Check")
		checkEqual("action", last and last.kind, "a link")
		ns.OpenOptionsPanel = function(_, key)
			ns.openedPanel = key
		end
		last.onClick()
		checkEqual("SanityCheck", ns.openedPanel, "Sanity Check opens Options at the Loot Roll Sanity Check")
		checkEqual(L["MENU_ROLL_MESSAGES_SUMMARY"], row.right, "showing the summary, as it ships")

		local flyout = ns.BuildMenuFlyout("rollMessages")
		checkEqual(L["MENU_ROLL_MESSAGES_SUMMARY"], flyout[1].left, "the summary first, with no heading over it")
		checkEqual(true, flyout[1].selected, "checked")
		local standard = flyout[2]
		checkEqual(2, #flyout, "nothing but the two picks")
		checkEqual(L["MENU_ROLL_MESSAGES_STANDARD"], standard.left, "then the game's own lines")
		checkEqual(false, standard.selected, "not checked")

		standard.onClick()
		checkEqual(false, ns.db.profile.hideRollMessages, "picking the game's lines turns Hide Roll Messages off")
		checkEqual(L["MENU_ROLL_MESSAGES_STANDARD"], (rows()).right, "and the row says so")

		ns.db.profile.hideRollMessages = true
		ns.db.profile.winnerSummary = ns.WINNER_SUMMARY_NONE
		checkEqual(L["MENU_ROLL_MESSAGES_HIDDEN"], (rows()).right, "hidden with no summary reads as one short word")
		flyout = ns.BuildMenuFlyout("rollMessages")
		checkEqual(false, flyout[1].selected or flyout[2].selected, "and checks neither pick")
		flyout[1].onClick()
		checkEqual(true, ns.db.profile.hideRollMessages, "picking the summary keeps the game's lines hidden")
		checkEqual(ns.WINNER_SUMMARY_PRINT, ns.db.profile.winnerSummary, "and prints the summary")
	end
)

test("Roll Audit's empty list, a roll everyone passed, and the newest roll first", function()
	local ns, env = loadAddon()
	local L = ns.L
	rollAuditParty(env)
	local rows = ns.BuildMenuFlyout("rollAudit")
	checkEqual(L["MENU_ROLL_AUDIT_EMPTY"], rows[1] and rows[1].left, "an empty list says so")
	checkEqual("note", rows[1] and rows[1].kind, "in a gray note")

	local cloth = itemLink(14047, "Runecloth", "ffffff")
	local rune = itemLink(20520, "Dark Rune", "1eff00")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ALL_PASSED:format(6, cloth))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ROLLED_NEED:format(7, 58, rune, "Tester"))
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_YOU_WON:format(7, rune))
	rows = ns.BuildMenuFlyout("rollAudit")
	checkEqual(rune, rows[1].link, "the newest roll first")
	checkEqual(
		L["MENU_ROLL_AUDIT_WINNER"]:format("|cff" .. ns.CLASS_COLORS.DRUID .. L["MENU_ROLL_AUDIT_YOU"] .. "|r", "Need"),
		rows[1].right,
		"won by You"
	)
	checkEqual(cloth, rows[2].link, "then the one before")
	checkEqual(L["MENU_ROLL_AUDIT_ALL_PASSED"], rows[2].right, "which everyone passed")
	checkEqual("MUTED", rows[2].rightColor, "in gray")
end)

-- The row counts the rolls; the list shows the newest eight, then a note counting the rest.
test("Recent Rolls counts its rolls on its row and lists the newest eight", function()
	local ns, env = loadAddon()
	local L = ns.L
	rollAuditParty(env)
	local function auditRow()
		for _, entry in ipairs(ns.BuildMenuEntries()) do
			if entry.left == L["MENU_RECENT_ROLLS"] then
				return entry
			end
		end
	end
	checkEqual(nil, auditRow().right, "nothing on the right while it is empty")
	local links = {}
	for index = 1, 10 do
		links[index] = itemLink(14000 + index, "Item " .. index, "ffffff")
		fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ALL_PASSED:format(index, links[index]))
		if index == 1 then
			checkEqual(L["MENU_RECENT_ROLLS_COUNT_ONE"]:format(1), auditRow().right, "one roll, in the singular")
		end
	end
	checkEqual(L["MENU_RECENT_ROLLS_COUNT"]:format(10), auditRow().right, "ten rolls counted")
	local rows = ns.BuildMenuFlyout("rollAudit")
	checkEqual(links[10], rows[1].link, "the newest first")
	checkEqual(links[3], rows[8].link, "eight of them")
	checkEqual("note", rows[9].kind, "then a gray note")
	checkEqual(L["MENU_MORE"]:format(2), rows[9].left, "counting the other two")
	checkEqual(9, #rows, "and nothing after it")
end)

-- With the game's roll spam turned down, only the won line prints.
test("Roll Audit read from a won line alone lists only the winner", function()
	local ns, env = loadAddon()
	rollAuditParty(env)
	local axe = itemLink(9423, "The Jackhammer", "0070dd")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_WON_NO_SPAM_GREED:format(8, "Sally", axe, 71))
	local rows = ns.BuildMenuFlyout("rollAudit")
	local lines = rows[1].flyout()
	checkEqual(1, #lines, "one line")
	checkEqual(ns.L["MENU_ROLL_AUDIT_RESULT"]:format("Greed", 71), lines[1].right, "the winner's roll")
end)

test("Roll Audit starts over in a different instance, and keeps its list in the same one", function()
	local ns, env = loadAddon()
	rollAuditParty(env)
	local instanceID = 33
	env.GetInstanceInfo = function()
		return "Test", "party", 1, "Normal", 5, 0, false, instanceID
	end
	fire(ns, "PLAYER_ENTERING_WORLD")
	local orb = itemLink(12811, "Righteous Orb", "1eff00")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ROLL_ALL_PASSED:format(9, orb))
	checkEqual(1, #ns.GetRollAudit(), "one roll")
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(1, #ns.GetRollAudit(), "kept on coming back into the same instance")
	instanceID = 34
	fire(ns, "PLAYER_ENTERING_WORLD")
	checkEqual(0, #ns.GetRollAudit(), "and gone in a different one")
end)

-- After the game's lines: the title with GogoLoot on the right, a Party row, a Raid row. Nothing while Automated Rolls is off.
test("an item's tooltip says what Automated Rolls would roll in a party and a raid", function()
	local ns, env = loadAddon()
	local L = ns.L
	local tooltip = env.GameTooltip
	local hook = tooltip.scriptHooks.OnTooltipSetItem
	check(hook ~= nil, "the item tooltip is hooked")
	local shown = itemLink(15259, "Hefty Battlehammer", "1eff00")
	rawset(tooltip, "GetItem", function()
		return "Hefty Battlehammer", shown
	end)
	local doubles = {}
	rawset(tooltip, "AddDoubleLine", function(_, left, right)
		doubles[#doubles + 1] = { left, right }
	end)
	ns.DecidePlayerRoll = function(_, inRaid)
		if inRaid then
			return nil, "MANUAL_CONTEXT"
		end
		return ns.GREED, "QUALITY"
	end

	checkEqual(false, ns.db.profile.tooltipRollPreview, "off by default")
	ns.db.profile.tooltipRollPreview = true
	ns.db.profile.autoGreed = true
	hook(tooltip)
	checkEqual(3, #doubles, "a title and two rows")
	checkEqual(L["ROLL_PREVIEW_TOOLTIP_HEADER"], doubles[1][1], "Automated Roll Preview heads it")
	checkEqual(L["ADDON_SHORT_NAME"], doubles[1][2], "with GogoLoot on the right")
	checkEqual("  " .. env.PARTY, doubles[2][1], "then Party")
	checkEqual(ns.ROLL_OVERRIDE_LABELS[ns.GREED], doubles[2][2], "rolling Greed")
	checkEqual("  " .. env.RAID, doubles[3][1], "then Raid")
	checkEqual(ns.ROLL_OVERRIDE_LABELS[ns.MANUAL], doubles[3][2], "left Manual")

	doubles = {}
	ns.db.profile.autoGreed = false
	hook(tooltip)
	checkEqual(0, #doubles, "nothing while Automated Rolls is off")

	ns.db.profile.autoGreed = true
	ns.db.profile.tooltipRollPreview = false
	hook(tooltip)
	checkEqual(0, #doubles, "nor while Automated Roll Preview Tooltips is off")
	ns.db.profile.tooltipRollPreview = true

	ns.DecidePlayerRoll = function()
		return nil, nil
	end
	hook(tooltip)
	checkEqual(0, #doubles, "nor while the item loads")
end)

-- TBC Anniversary and MoP Classic ship TooltipDataProcessor, but their tooltips still fire the script and never its post-call.
test("the item tooltip's script is hooked even where TooltipDataProcessor exists", function()
	local postCalls = 0
	local _, env = loadAddon(nil, function(env)
		env.Enum.TooltipDataType = { Item = 0 }
		env.TooltipDataProcessor = {
			AddTooltipPostCall = function()
				postCalls = postCalls + 1
			end,
		}
	end)
	check(env.GameTooltip.scriptHooks.OnTooltipSetItem ~= nil, "the script is hooked")
	checkEqual(0, postCalls, "and no post-call is registered")
end)

test("the item tooltip's post-call is used where the script is gone, as on WoW Forever", function()
	local postCallType, postCall
	local _, env = loadAddon(nil, function(env)
		env.Enum.TooltipDataType = { Item = 0 }
		env.TooltipDataProcessor = {
			AddTooltipPostCall = function(dataType, callback)
				postCallType, postCall = dataType, callback
			end,
		}
		env.ItemRefTooltip = env.CreateFrame("GameTooltip", "ItemRefTooltip")
		for _, tooltip in ipairs({ env.GameTooltip, env.ItemRefTooltip }) do
			rawset(tooltip, "HasScript", function()
				return false
			end)
		end
	end)
	checkEqual(0, postCallType, "registered for items")
	check(type(postCall) == "function", "with the preview's callback")
	check(env.GameTooltip.scriptHooks.OnTooltipSetItem == nil, "and no script is hooked")
end)

test("the roll preview reads the hovered link's random suffix, as the real roll does", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.playerClassFile = "MAGE"
	state.playerLevel = 59
	state.itemNames[4100] = {
		name = "Gear Item",
		quality = 2,
		classId = 4,
		subclassId = CLOTH,
		bindType = 2,
		equipLocation = "INVTYPE_CHEST",
		minLevel = 59,
	}
	-- Only the suffix carries a stat: the base item has none.
	ns.GetItemStats = function(link)
		if tostring(link):match("item:4100::::::%d+") then
			return { ITEM_MOD_STRENGTH_SHORT = 8 }
		end
		return {}
	end
	ns.db.char.characterRules = nil
	ns.db.profile.autoGreed = true
	local suffixLink = "|Hitem:4100::::::99999|h[Gear Item of the Bear]|h"
	local action, reason = ns.DecidePlayerRoll(4100, false, suffixLink)
	checkEqual(ns.GREED, action, "Strength on a mage's cloth Greeds")
	checkEqual("EVERYTHING_ELSE", reason, "by the Everything Else row")
	action, reason = ns.DecidePlayerRoll(4100, false)
	checkEqual(nil, action, "the bare ID reads no stats")
	checkEqual("WANTED", reason, "and keeps its roll window")
end)

-- The button's position and its Enable Mini-map Button preference live on the profile (Simple save model).
test("the mini-map button reads and writes the profile's table", function()
	local ns, env = loadAddon()
	checkEqual(ns.db.profile.minimap, env.__state.minimapButtons.GogoLoot.db, "the button reads the profile's table")

	local generalArgs = ns.BuildGeneralOptions().args
	generalArgs.minimapButton.set(nil, true)
	checkEqual(false, ns.db.profile.minimap.hide, "Enable Mini-map Button writes the profile")
	check(env.__state.minimapButtons.GogoLoot.refreshes > 0, "and refreshes the button")
	check(generalArgs.minimapButton.get(), "reading it back")
end)

--------------------------------------------------------------------------------
-- Merged Features: Client Strings and Registration
--------------------------------------------------------------------------------

test("a loot line whose translation numbers its arguments is still read by argument", function()
	local ns = loadAddon(nil, function(env)
		env.LOOT_ITEM = "%2$s goes to %1$s."
		env.LOOT_ITEM_MULTIPLE = "%2$sx%3$d goes to %1$s."
	end)
	local link = itemLink(2589, "Linen Cloth")
	local looter, item, count = ns.ParseGroupLootMessage(link .. " goes to Aero.")
	checkEqual("Aero", looter, "the looter is the first argument, though printed last")
	checkEqual(link, item, "the item is the second")
	checkEqual(1, count, "one came")
	looter, item, count = ns.ParseGroupLootMessage(link .. "x4 goes to Aero.")
	checkEqual("Aero", looter, "a counted line too")
	checkEqual(link, item, "its item")
	checkEqual(4, count, "and its count")
end)

test("a roll line whose translation numbers its arguments is still read", function()
	local ns = loadAddon(nil, function(env)
		env.LOOT_ROLL_ROLLED_NEED = "|HlootHistory:%1$d|h[Loot]|h: %4$s würfelt Bedarf %2$d für %3$s"
	end)
	local link = itemLink(15259, "Hefty Battlehammer", "1eff00")
	local playerName, rollKind, roll, item =
		ns.ParseRollResultMessage("|HlootHistory:7|h[Loot]|h: Aero würfelt Bedarf 87 für " .. link)
	checkEqual("Aero", playerName, "the player")
	checkEqual(ns.ROLL_KIND_NEED, rollKind, "the kind of roll")
	checkEqual(87, roll, "the numbered roll")
	checkEqual(link, item, "and the item")
end)

test("own loot lines are read whole, with their counts", function()
	local ns, env = loadAddon()
	local link = itemLink(2589, "Linen Cloth")
	local parsedLink, quantity = ns.ParseOwnLootMessage(env.LOOT_ITEM_SELF:format(link))
	checkEqual(link, parsedLink, "a single item")
	checkEqual(1, quantity, "counts one")
	parsedLink, quantity = ns.ParseOwnLootMessage(env.LOOT_ITEM_SELF_MULTIPLE:format(link, 4))
	checkEqual(link, parsedLink, "a stack keeps its link")
	checkEqual(4, quantity, "and its count")
	parsedLink = ns.ParseOwnLootMessage(env.LOOT_ITEM_PUSHED_SELF:format(link))
	checkEqual(link, parsedLink, "a pushed item is ours too")
	checkEqual(nil, ns.ParseOwnLootMessage("Hippobob receives loot: " .. link .. "."), "someone else's isn't")
	checkEqual(nil, ns.ParseOwnLootMessage(nil), "nor is nothing")
end)

test("crafted item lines are read apart from loot lines", function()
	local ns, env = loadAddon()
	local link = itemLink(1251, "Linen Bandage")
	local parsedLink, quantity = ns.ParseCreatedItemMessage(env.LOOT_ITEM_CREATED_SELF:format(link))
	checkEqual(link, parsedLink, "a single crafted item")
	checkEqual(1, quantity, "counts one")
	parsedLink, quantity = ns.ParseCreatedItemMessage(env.LOOT_ITEM_CREATED_SELF_MULTIPLE:format(link, 5))
	checkEqual(link, parsedLink, "a crafted stack keeps its link")
	checkEqual(5, quantity, "and its count")
	checkEqual(nil, ns.ParseOwnLootMessage(env.LOOT_ITEM_CREATED_SELF:format(link)), "it isn't a loot line")
	checkEqual(nil, ns.ParseCreatedItemMessage(env.LOOT_ITEM_SELF:format(link)), "and a loot line isn't crafted")
	checkEqual(nil, ns.ParseCreatedItemMessage(nil), "nor is nothing")
end)

test("a crafted item shows a toast", function()
	local ns, env = loadAddon()
	ns.db.profile.lootToasts = true
	ns.db.profile.lootToastsIntroSeen = true
	knownItem(env, 1251, "Linen Bandage")
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_CREATED_SELF_MULTIPLE:format(itemLink(1251, "Linen Bandage"), 2))
	check(toastShowing(env, "Linen Bandage|h|r x2"), "the crafted item and its count")
end)

test("a group member's loot lines give the looter, the item and the count", function()
	local ns, env = loadAddon()
	local link = itemLink(2589, "Linen Cloth")
	local looterName, parsedLink, quantity = ns.ParseGroupLootMessage(env.LOOT_ITEM:format("Hippobob", link))
	checkEqual("Hippobob", looterName, "the looter")
	checkEqual(link, parsedLink, "the item")
	checkEqual(1, quantity, "one of it")

	looterName, parsedLink, quantity =
		ns.ParseGroupLootMessage(env.LOOT_ITEM_MULTIPLE:format("Hippobob Bramblefoot", link, 3))
	checkEqual("Hippobob Bramblefoot", looterName, "a WoW Forever name whole")
	checkEqual(link, parsedLink, "a stack keeps its link")
	checkEqual(3, quantity, "and its count")

	looterName = ns.ParseGroupLootMessage(env.LOOT_ITEM_PUSHED:format("Hippobob-Stormrage", link))
	checkEqual("Hippobob-Stormrage", looterName, "a pushed item is a group member's too, realm and all")
	checkEqual(nil, ns.ParseGroupLootMessage(env.LOOT_ITEM_SELF:format(link)), "the player's own line isn't")
	checkEqual(nil, ns.ParseGroupLootMessage(nil), "nor is nothing")
end)

test("coin and quality come back out of the client's own formats", function()
	local ns = loadAddon()
	checkEqual(10203, ns.ParseMoney("You loot 1 Gold, 2 Silver, 3 Copper"), "gold, silver and copper")
	checkEqual(7, ns.ParseMoney("You loot 7 Copper"), "a unit the message leaves out is none")
	checkEqual(0, ns.ParseMoney(nil), "and no message is no coin")
	checkEqual(4, ns.GetLinkQuality(itemLink(1, "Epic Thing", "a335ee")), "a hex quality color")
	checkEqual(3, ns.GetLinkQuality("|cnIQ3:|Hitem:1::|h[Rare Thing]|h|r"), "a named quality color")
	local pattern = "^" .. ns.BuildFormatPattern("You receive loot: %sx%d.") .. "$"
	local itemText, count = ("You receive loot: [Linen Cloth]x2."):match(pattern)
	checkEqual("[Linen Cloth]", itemText, "a format becomes a pattern that captures the item")
	checkEqual("2", count, "and the count")
	checkEqual(nil, ("You receive loot: [Linen Cloth]x2!"):match(pattern), "with its punctuation matched literally")
end)

local function eventFrameOf(env)
	for _, frame in ipairs(env.__state.createdFrames) do
		if frame.frameName == "GogoLootEventFrame" then
			return frame
		end
	end
	return nil
end

test("a unit event is registered for its unit, and an event the client lacks not at all", function()
	local ns, env = loadAddon(nil, function(loadingEnv)
		loadingEnv.C_EventUtils.IsEventValid = function(eventName)
			return eventName ~= "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"
		end
	end)
	local eventFrame = eventFrameOf(env)
	checkEqual("player", eventFrame.events.UNIT_SPELLCAST_SUCCEEDED, "only the player's own casts are heard")
	checkEqual(true, eventFrame.events.LOOT_READY, "an ordinary event carries no unit")
	checkEqual(nil, eventFrame.events.PLAYER_INTERACTION_MANAGER_FRAME_HIDE, "an event the client lacks is skipped")
	checkEqual(nil, ns.eventHandlers.PLAYER_INTERACTION_MANAGER_FRAME_HIDE, "and so is its handler")
	check(ns.eventHandlers.MERCHANT_CLOSED ~= nil, "while the rest still register")
end)

test("one handler's error doesn't stop the handlers after it", function()
	local ns, env = loadAddon()
	local laterHandlerRan = false
	ns:RegisterModuleEvent("PLAYER_REGEN_ENABLED", function()
		error("a broken handler")
	end)
	ns:RegisterModuleEvent("PLAYER_REGEN_ENABLED", function()
		laterHandlerRan = true
	end)
	local eventFrame = eventFrameOf(env)
	eventFrame.scripts.OnEvent(eventFrame, "PLAYER_REGEN_ENABLED")
	check(laterHandlerRan, "the handler after the broken one still runs")
	checkEqual(1, #env.__state.handlerErrors, "and the error still reaches the error handler")
	env.__state.handlerErrors = {}
end)

test("every registered event is listed for diagnostics, and the list is sorted", function()
	local ns, env = loadAddon()
	for index = 2, #ns.EVENT_NAMES do
		check(ns.EVENT_NAMES[index - 1] < ns.EVENT_NAMES[index], ns.EVENT_NAMES[index] .. " is in order")
	end
	for _, line in ipairs(env.__state.prints) do
		check(not line:find("Developer warning", 1, true), "no module registered an unlisted event: " .. line)
	end
end)

-- Builds one flavor folder's tables into a bare namespace carrying the constants its rows read.
local function LoadDataFolder(folder, constants)
	local ns = { IS_DISCOVERY = folder == "Discovery" }
	for key, value in pairs(constants) do
		ns[key] = value
	end
	for _, tableName in ipairs({
		"Default-Item-Lists",
		"Lockbox-Skill-Levels",
		"Openable-Items",
		"Spells",
		"Character-Rule-Stats",
		"Character-Rule-Gear-Types",
		"Game-IDs",
	}) do
		local chunk = assert(loadfile(ROOT .. ("Data/%s/%s-%s.lua"):format(folder, tableName, folder)))
		chunk("GogoLoot", ns)
	end
	return ns
end

-- The Data.lua constants a flavor folder's rows name: the roll actions and the opening actions.
local function DataFolderConstants()
	local loaded = loadAddon()
	local constants = { NEED = loaded.NEED, MANUAL = loaded.MANUAL, GREED = loaded.GREED, PASS = loaded.PASS }
	for key, value in pairs(loaded) do
		if type(key) == "string" and key:find("^OPENING_") then
			constants[key] = value
		end
	end
	return constants, loaded
end

test("every data folder declares every table, and the container data holds together", function()
	local constants, loaded = DataFolderConstants()
	-- A row's default is an action, or an action with its reason: never anything the code can't read.
	local dataDefaults = {
		[loaded.OPENING_OPEN] = true,
		[loaded.OPENING_IGNORE] = true,
		[loaded.OPENING_UNLOCKED] = true,
		[loaded.OPENING_IGNORE_RAID] = true,
		[loaded.OPENING_IGNORE_UNIQUE] = true,
	}
	for _, folder in ipairs({ "Vanilla", "Discovery", "TBC", "Camelot", "Wrath", "Mists", "Mainline" }) do
		local ns = LoadDataFolder(folder, constants)
		for _, key in ipairs({
			"DEFAULT_IGNORE_LIST_SOLO",
			"DEFAULT_IGNORE_LIST_MASTER",
			"OPENABLE_ITEMS",
			"OPENABLE_ITEM_LEVELS",
			"LOCKBOX_SKILL_LEVELS",
			"SPELLS",
			"CHARACTER_RULE_STAT_KEYS",
			"CHARACTER_RULE_EQUIP_SPELLS",
			"CHARACTER_RULE_ARMOR_TYPES",
			"CHARACTER_RULE_ITEM_TYPES",
			"CHARACTER_RULE_WEAPON_TYPES",
			"CLASS_ARMOR_STARTER",
			"CLASS_WEAPON_STARTER",
			"CLASS_STAT_STARTER",
			"SANITY_CHECK_TRASH",
			"SANITY_CHECK_DUNGEON_BOSSES",
			"SANITY_CHECK_RAID_BOSSES",
			"OPEN_SLOT_INVENTORY_SLOTS",
		}) do
			check(type(ns[key]) == "table", ("%s declares %s"):format(folder, key))
		end
		checkEqual(nil, ns.DEFAULT_IGNORE_LIST_OPENING, folder .. " keeps its Ignore defaults on the rows themselves")
		for itemIdentifier, default in pairs(ns.OPENABLE_ITEMS or {}) do
			check(
				dataDefaults[default],
				("%s: row %d defaults to a value the code reads"):format(folder, itemIdentifier)
			)
		end
		for itemIdentifier, level in pairs(ns.OPENABLE_ITEM_LEVELS or {}) do
			check(
				ns.OPENABLE_ITEMS[itemIdentifier] ~= nil and type(level) == "number" and level > 1,
				("%s: level row %d is an Openables row with a level above 1"):format(folder, itemIdentifier)
			)
		end
		for itemIdentifier, skill in pairs(ns.LOCKBOX_SKILL_LEVELS or {}) do
			check(
				ns.OPENABLE_ITEMS[itemIdentifier] == loaded.OPENING_UNLOCKED,
				("%s: skill row %d is a lockbox"):format(folder, itemIdentifier)
			)
			check(type(skill) == "number", ("%s: skill row %d is a number"):format(folder, itemIdentifier))
		end
	end
end)

test("each folder holds only the containers its own client can open", function()
	local constants = DataFolderConstants()
	local folders = {}
	for _, folder in ipairs({ "Vanilla", "Discovery", "TBC", "Camelot", "Wrath", "Mists", "Mainline" }) do
		folders[folder] = LoadDataFolder(folder, constants).OPENABLE_ITEMS
	end
	local TWILIGHT_SET = 227372 -- a Season of Discovery set box
	check(folders.Discovery[TWILIGHT_SET] ~= nil, "Season of Discovery has its own set boxes")
	checkEqual(nil, folders.Vanilla[TWILIGHT_SET], "Classic Era doesn't, though its client knows the id")
	checkEqual(nil, folders.Camelot[TWILIGHT_SET], "and neither does WoW Forever")
	local ZIGRIS_FOOTLOCKER = 22233 -- flagged openable, but a 16 slot bag
	for folder, rows in pairs(folders) do
		checkEqual(nil, rows[ZIGRIS_FOOTLOCKER], folder .. " leaves out a bag, which using would equip")
	end
	for _, folder in ipairs({ "Vanilla", "Discovery", "TBC", "Camelot" }) do
		check(folders[folder][CLAM] ~= nil, folder .. " opens clams through the loot flag")
	end
	for _, folder in ipairs({ "Wrath", "Mists", "Mainline" }) do
		checkEqual(nil, folders[folder][CLAM], folder .. " opens clams through a spell, which an add-on can't cast")
	end
end)

test("the test harness loads exactly what the Vanilla TOC loads", function()
	local listed = {}
	for line in io.lines(ROOT .. "GogoLoot_Vanilla.toc") do
		-- Git stores the TOCs with LF, but a working copy can hold CRLF, which the game reads fine.
		line = line:gsub("\r$", "")
		local isOtherLocale = line:match("^Locales/") and line ~= "Locales/enUS.lua"
		if line:match("^[%w].*%.lua$") and not line:match("^Includes/") and not isOtherLocale then
			listed[#listed + 1] = line
		end
	end
	local loaded = {}
	for _, file in ipairs(FILES) do
		if not PARKED_FILES[file] then
			loaded[#loaded + 1] = file
		end
	end
	checkEqual(#listed, #loaded, "the same number of files")
	for index, file in ipairs(listed) do
		checkEqual(file, loaded[index], ("file %d"):format(index))
	end
end)

--[[
    One TOC per flavor, matching the Vanilla TOC line for line but for its
    Interface and X-Flavor fields, its data folder (its own folder's files in
    place of Data/Vanilla's, and no Data/Discovery, which only the Classic Era
    client can need) and any feature the flavor can't run.
]]
test("every flavor TOC loads the Vanilla TOC's files, with its own data folder", function()
	local function ReadToc(flavor)
		local fields, files = {}, {}
		for line in io.lines(ROOT .. ("GogoLoot_%s.toc"):format(flavor)) do
			line = line:gsub("\r$", "") -- CRLF in a working copy, as above
			local key, value = line:match("^## ([%w%-]+): (.*)$")
			if key then
				fields[key] = value
			elseif line:match("^[%w].*%.lua$") or line:match("^[%w].*%.xml$") then
				files[#files + 1] = line
			end
		end
		return fields, files
	end

	-- A feature with no path on a flavor stays out of that flavor's TOC (Style Guide → COMPATIBILITY).
	local leftOut = { Mists = { ["Features/Lockbox-Tooltips.lua"] = true } }
	local vanillaFields, vanillaFiles = ReadToc("Vanilla")
	checkEqual("Vanilla", vanillaFields["X-Flavor"], "the Vanilla TOC names its flavor")
	for _, flavor in ipairs({ "TBC", "Camelot", "Mists" }) do
		local fields, files = ReadToc(flavor)
		checkEqual(flavor, fields["X-Flavor"], flavor .. " names its own flavor")
		for key, value in pairs(vanillaFields) do
			if key ~= "Interface" and key ~= "X-Flavor" then
				checkEqual(value, fields[key], ("%s carries the same %s"):format(flavor, key))
			end
		end
		local expected = {}
		for _, file in ipairs(vanillaFiles) do
			if not file:match("^Data/Discovery/") and not (leftOut[flavor] and leftOut[flavor][file]) then
				local ownFile =
					file:gsub("^Data/Vanilla/(.-)%-Vanilla%.lua$", ("Data/%s/%%1-%s.lua"):format(flavor, flavor))
				expected[#expected + 1] = ownFile
			end
		end
		checkEqual(#expected, #files, flavor .. " lists as many files")
		for index, file in ipairs(expected) do
			checkEqual(file, files[index], ("%s file %d"):format(flavor, index))
		end
	end
end)

--------------------------------------------------------------------------------
-- Merged Features: Diagnostics
--------------------------------------------------------------------------------

test("an inventory-full error stays in the event log as a full line", function()
	local ns, env = loadAddon()
	ns:StartEventLog()
	ns:LogEvent("UI_ERROR_MESSAGE", env.LE_GAME_ERR_INV_FULL, "Inventory is full.")
	local report = ns:BuildEventLogReport()
	check(
		report:find(("UI_ERROR_MESSAGE(%d, Inventory is full.)"):format(env.LE_GAME_ERR_INV_FULL), 1, true) ~= nil,
		"the error Automated Opening pauses on is logged, not counted as noise"
	)
end)

test("a unique item the bags refused stays in the event log as a full line", function()
	local ns, env = loadAddon()
	env.LE_GAME_ERR_ITEM_MAX_COUNT = 41
	ns:StartEventLog()
	ns:LogEvent("UI_ERROR_MESSAGE", 41, "You can't carry any more of those items.")
	local report = ns:BuildEventLogReport()
	check(
		report:find("UI_ERROR_MESSAGE(41, You can't carry any more of those items.)", 1, true) ~= nil,
		"the refusal Speedy Loot warns about is logged, not counted as noise"
	)
end)

test("the locked boxes report gives each openable item its action and lock verdict", function()
	local ns, env = loadAddon()
	putInBag(env, 0, 1, IRON_LOCKBOX, "Iron Lockbox", { locked = true })
	putInBag(env, 0, 2, 2589, "Linen Cloth")
	local report = ns:BuildLockedBoxesReport()
	check(report:find(("0\t1\t%d\t"):format(IRON_LOCKBOX), 1, true) ~= nil, "the lockbox has a row")
	check(
		report:find("\tUNLOCKED\tOPEN\ttrue\t2", 1, true) ~= nil,
		"with its default, reason and all, then its action, verdict and line count"
	)
	check(report:find("2589", 1, true) == nil, "and a bag slot that isn't openable has none")
end)

test("Gear Stats lists the gear in the bags and on the character, each stat's sources, and the rule", function()
	local ns, env = loadAddon()
	local state = env.__state
	local robe = { classId = 4, subclassId = 1, equipLocation = "INVTYPE_ROBE", itemType = "Armor" }
	state.itemNames[14152] = { name = "Robe of the Archmage", quality = 4 }
	state.itemNames[4001] = { name = "Owl Robe", quality = 2 }
	for field, value in pairs(robe) do
		state.itemNames[14152][field], state.itemNames[4001][field] = value, value
	end
	state.itemNames[2589] = { name = "Linen Cloth", quality = 1, classId = 7, itemType = "Trade Goods" }
	state.itemStats[14152] = { ITEM_MOD_INTELLECT_SHORT = 10 }
	putInBag(env, 0, 1, 4001, "Owl Robe", { link = "|Hitem:4001::::::754|h[Owl Robe]|h" })
	state.hyperlinkTooltipLines[4001] = { "Owl Robe of the Owl", "+5 Intellect", "+5 Spirit" }
	putInBag(env, 0, 2, 2589, "Linen Cloth")
	state.equipped[5] = "|Hitem:14152|h[Robe of the Archmage]|h"
	ns.db.char.characterRules = { wanted = { STAT_SPIRIT = true } }

	local report = ns:BuildGearStatsReport()
	check(
		report:find(
			"Ticked on Aero - Realm: ARMOR_1, ARMOR_2, ARMOR_3, ARMOR_4, ARMOR_NECK, ARMOR_CLOAK, ARMOR_FINGER, "
				.. "ARMOR_TRINKET, ARMOR_6",
			1,
			true
		)
				~= nil
			and report:find("STAT_STRENGTH, STAT_SPIRIT", 1, true) ~= nil,
		"the header names this character's ticked boxes"
	)
	check(
		report:find(
			"EQUIPPED 5\t14152\t\t||Hitem:14152||h[Robe of the Archmage]||h\t"
				.. "INTELLECT (ITEM)\tNOT WANTED (ARMOR_1)",
			1,
			true
		) ~= nil,
		"the equipped robe shows its item stat, and isn't wanted"
	)
	check(
		report:find("BAG 0/1\t4001\t754\t", 1, true) ~= nil
			and report:find("INTELLECT (TOOLTIP); SPIRIT (TOOLTIP)\tWANTED (ARMOR_1)", 1, true) ~= nil,
		"the of the Owl piece shows its suffix and its stats, and is wanted"
	)
	check(report:find("2589", 1, true) == nil, "and what isn't gear has no row")
end)

-- Validate Data resolves its spell reads once at load, so the test swaps them in before the files load.
test("validate data checks spells too, each in its own block", function()
	local SHADOWMELD = 20580
	local ns, env = loadAddon(nil, function(env)
		env.C_Spell.DoesSpellExist = function(spellIdentifier)
			return spellIdentifier ~= SHADOWMELD
		end
		env.C_Spell.GetSpellName = function()
			return "Some Spell"
		end
	end)
	checkEqual(SHADOWMELD, ns.SPELLS.SHADOWMELD, "the Vanilla data's Shadowmeld id")

	local report = RunValidation(ns, env, DataSourceIndex(ns, "Spells"))

	check(report:find("STATUS\tSOURCE\tSPELL_ID\tNAME", 1, true) ~= nil, "the spell block has its own header")
	check(report:find("ITEM_ID", 1, true) == nil, "and no item block, with no item in the file")
	check(
		report:find(("OK\tSPELLS\t%d\tSome Spell"):format(ns.SPELLS.PICK_LOCK), 1, true) ~= nil,
		"a spell the client has reads OK"
	)
	check(
		report:find(("NOT ON CLIENT\tSPELLS\t%d"):format(ns.SPELLS.SHADOWMELD), 1, true) ~= nil,
		"and one it lacks is flagged"
	)
	check(report:find("PICK_LOCK", 1, true) ~= nil, "with the row's own key beside it")
end)

-- The tabs exist only while the gate is on: left out, not hidden, since a hidden tab still draws an empty bordered frame.
test("the diagnostic tabs are left out of the panel until it is enabled", function()
	local ns = loadAddon()
	local off = ns.BuildDiagnosticsOptions()
	checkEqual(nil, off.args.runTests, "no Run Tests tab while off")
	checkEqual(nil, off.args.settings, "and no report tabs")

	ns:SetDiagnosticsEnabled(true)
	local on = ns.BuildDiagnosticsOptions()
	check(on.args.runTests ~= nil, "Run Tests appears once enabled")
	for _, section in ipairs(ns:GetDiagnosticSections()) do
		check(on.args[section.key] ~= nil, section.key .. " appears too")
	end
	checkEqual(#ns.DIAGNOSTIC_DATA_SOURCES, #ns:GetDiagnosticSection("data").reports, "one Data row per data file")
end)

test("a tab's Run All prints the header once and a block per report", function()
	local ns, env = loadAddon()
	ns:SetDiagnosticsEnabled(true)

	ns:RunDiagnosticSection("code")
	for _ = 1, 20 do
		Fake.advance(env, 0.1)
	end

	local output = ns.diagnostics.outputs.code or ""
	local _, headerCount = output:gsub("Flavor Vanilla // Data Vanilla", "")
	checkEqual(1, headerCount, "the client header prints once")
	for _, title in ipairs({ "Event Registration", "API Endpoints", "Library Versions" }) do
		check(output:find("---- " .. title .. " ----", 1, true) ~= nil, title .. " has its block")
	end
	checkEqual(nil, ns.diagnostics.running, "and the run is over")
	checkEqual("done", ns:GetDiagnosticReportStatus("api"), "each report reads Done")
end)

test("turning diagnostics off stops a run and clears every report", function()
	local ns, env = loadAddon()
	ns:SetDiagnosticsEnabled(true)
	ns:RunDiagnosticSection("settings")

	ns:SetDiagnosticsEnabled(false)
	Fake.advance(env, 2)

	checkEqual(nil, ns.diagnostics.running, "the run stopped")
	checkEqual(nil, next(ns.diagnostics.outputs), "the boxes are empty")
	checkEqual(nil, next(ns.diagnostics.status), "and no report keeps a state")
end)

test("every Settings report builds without an error", function()
	local ns, env = loadAddon()
	ns:SetDiagnosticsEnabled(true)

	ns:RunDiagnosticSection("settings")
	for _ = 1, 30 do
		Fake.advance(env, 0.1)
	end

	local output = ns.diagnostics.outputs.settings or ""
	check(output:find("ERROR:", 1, true) == nil, "no report threw: " .. (output:match("ERROR:[^\n]*") or ""))
	check(output:find("---- Loot Method ----", 1, true) ~= nil, "Loot Method ran")
	check(output:find("---- Saved Variables ----", 1, true) ~= nil, "Saved Variables ran")
end)

--------------------------------------------------------------------------------
-- Item List Filter
--------------------------------------------------------------------------------

-- The item IDs a built list shows a row for, in ID order.
local function ListedItems(listArgs)
	local listed = {}
	for key in pairs(listArgs) do
		local itemIdentifier = key:match("^item_(%d+)$")
		if itemIdentifier then
			listed[#listed + 1] = tonumber(itemIdentifier)
		end
	end
	table.sort(listed)
	return listed
end

-- A built list top to bottom: "# " and the text of each type header, and each row's item ID.
local function ListLayout(listArgs)
	local entries = {}
	for key, option in pairs(listArgs) do
		local itemIdentifier = key:match("^item_(%d+)$")
		if itemIdentifier then
			entries[#entries + 1] = { order = option.order, text = itemIdentifier }
		elseif key:find("^sectionHeader") then
			local heading = option.name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
			entries[#entries + 1] = { order = option.order, text = "# " .. heading }
		end
	end
	table.sort(entries, function(a, b)
		return a.order < b.order
	end)
	local texts = {}
	for index, entry in ipairs(entries) do
		texts[index] = entry.text
	end
	return table.concat(texts, ", ")
end

-- The boxes sit in the label column at one width, the dropdowns in the control column; Restore Defaults closes the list.
test("every item list opens with its add line, a blank line, then the filter line", function()
	local ns = loadAddon()
	local L = ns.L
	for _, entry in ipairs({
		{ "Item Overrides", ns.BuildItemOverridesOptions().args.itemOverrides.args },
		{ "the Master Looter Ignore List", ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args },
		{ "Openables List", ns.BuildOpenableItemsOptions().args.itemList.args },
	}) do
		local listName, listArgs = entry[1], entry[2]
		local filterRow, addRow = listArgs.filterRow, listArgs.addRow
		for _, line in ipairs({ { "the filter's line", filterRow }, { "the add box's line", addRow } }) do
			local lineName, group = line[1], line[2]
			checkEqual(
				"group",
				group.type,
				listName .. ": " .. lineName .. " is a group, which takes a line of its own"
			)
			check(group.inline and group.name == "", listName .. ": " .. lineName .. " is drawn bare, with no title")
		end
		check(addRow.order < listArgs.spacerAfterAddRow.order, listName .. ": the add line comes first")
		check(listArgs.spacerAfterAddRow.order < filterRow.order, listName .. ": then a blank line, then the filter's")

		local filter, kindFilter = filterRow.args.itemFilter, filterRow.args.kindFilter
		local addItem, addFromBags = addRow.args.addItemInput, addRow.args.addFromBags
		checkEqual(ns.ITEM_LIST_FILTER_WIDGET_TYPE, filter.dialogControl, listName .. " draws the filter box")
		checkEqual("select", kindFilter.type, listName .. " and the kind filter")
		checkEqual(ns.ITEM_LIST_ADD_WIDGET_TYPE, addItem.dialogControl, listName .. " and the add box")
		checkEqual("select", addFromBags.type, listName .. " and Add from Bags")
		check(filter.order < kindFilter.order, listName .. ": the filter, then the kind filter")
		check(addItem.order < addFromBags.order, listName .. ": the add box, then Add from Bags")
		checkNear(ns.OPTIONS_LABEL_WIDTH, filter.width, listName .. "'s filter takes the label column")
		checkNear(ns.OPTIONS_CONTROL_WIDTH, kindFilter.width, listName .. "'s kind filter the control column")
		checkNear(ns.OPTIONS_CONTROL_WIDTH, addFromBags.width, listName .. "'s Add from Bags too")
		checkNear(
			ns.OPTIONS_ROW_WIDTH,
			filter.width + kindFilter.width,
			listName .. ": the filter's line ends on the shared right edge"
		)
		checkNear(filter.width, addItem.width, listName .. "'s add box is as wide as the filter")
		checkEqual(L["ITEM_LIST_ADD"], addItem.name, listName .. ": the add box's tooltip is titled Add Item")
		check((addItem.desc or "") ~= "", listName .. ": and says what it takes")
		checkEqual(L["ITEM_LIST_KIND_DESCRIPTION"], kindFilter.desc, listName .. ": the kind filter explains itself")
		local resting = kindFilter.values[kindFilter.get()]
		checkEqual(L["ITEM_LIST_KIND_ALL"], resting, listName .. ": it starts on Show All Kinds of Items")

		local restore = listArgs.restoreRow
		checkEqual(nil, listArgs.restoreDefaults, listName .. ": no Restore Defaults button above the rows")
		checkEqual(L["ITEM_LIST_RESTORE"], restore.args.cell2.name, listName .. ": it reads Restore Defaults")
		check(restore.args.cell2.confirm, listName .. ": and confirms")
		checkNear(
			ns.OPTIONS_ROW_WIDTH,
			restore.args.cell1.width + restore.args.cell2.width,
			listName .. ": right-aligned on the shared right edge"
		)
		for key, option in pairs(listArgs) do
			if key:find("^item_") then
				check(addRow.order < option.order, listName .. ": the tools sit above " .. key)
				check(option.order < restore.order, listName .. ": and Restore Defaults below " .. key)
			end
		end
	end
end)

-- Headers in the list's A to Z order, after Show All Kinds of Items; it works alongside the filter.
test("the kind filter offers the list's own headers and shows only the one picked, on every list", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.itemNames[5101] = { name = "Zesty Clam", itemType = "Trade Goods", itemSubType = "Other" }
	state.itemNames[5102] = { name = "Heavy Junkbox", itemType = "Miscellaneous", itemSubType = "Junk" }
	state.itemNames[5103] = { name = "Bundle of Reports", itemType = "Quest", itemSubType = "Quest" }
	state.itemNames[5104] = { name = "Apple Crate", itemType = "Miscellaneous", itemSubType = "Junk" }
	state.itemNames[5105] = { name = "Worn Reports", itemType = "Quest", itemSubType = "Quest" }

	-- Each list holds the four typed items; the Openables List also holds its defaults, which the fake can't type: no header, no kind.
	ns.db.profile.ignoredItemsSolo = { [5101] = ns.NEED, [5102] = ns.NEED, [5103] = ns.NEED, [5104] = ns.NEED }
	ns.db.profile.ignoredItemsMaster = { [5101] = true, [5102] = true, [5103] = true, [5104] = true }
	for itemIdentifier = 5101, 5104 do
		ns:AddOpeningItem(itemIdentifier)
	end
	local lists = {
		{
			name = "Item Overrides",
			build = function()
				return ns.BuildItemOverridesOptions().args.itemOverrides.args
			end,
		},
		{
			name = "the Master Looter Ignore List",
			build = function()
				return ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args
			end,
		},
		{
			name = "the Openables List",
			build = function()
				return ns.BuildOpenableItemsOptions().args.itemList.args
			end,
		},
	}

	-- Each list keeps its own kind.
	lists[1].build().filterRow.args.kindFilter.set(nil, "Quest")
	checkEqual(
		"ALL",
		lists[2].build().filterRow.args.kindFilter.get(),
		"picking one list's kind leaves the others alone"
	)
	lists[1].build().filterRow.args.kindFilter.set(nil, "ALL")

	for _, list in ipairs(lists) do
		local listArgs = list.build()
		local kindFilter = listArgs.filterRow.args.kindFilter
		checkEqual(
			"ALL, Miscellaneous, Quest, Trade Goods",
			table.concat(kindFilter.sorting, ", "),
			list.name .. ": Show All Kinds of Items, then its headers A to Z, the kind alone"
		)
		checkEqual(
			L["ITEM_LIST_KIND_ALL"],
			kindFilter.values.ALL,
			list.name .. ": the first reads Show All Kinds of Items"
		)
		for index = 2, #kindFilter.sorting do
			local heading = kindFilter.sorting[index]
			checkEqual(heading, kindFilter.values[heading], list.name .. ": the others read as their headers do")
		end
		local all = #ListedItems(listArgs)

		kindFilter.set(nil, "Miscellaneous")
		listArgs = list.build()
		checkEqual("Miscellaneous", listArgs.filterRow.args.kindFilter.get(), list.name .. ": the pick holds")
		checkEqual(
			"# Miscellaneous, 5104, 5102",
			ListLayout(listArgs),
			list.name .. ": a kind picked shows its section alone, header and all"
		)

		listArgs.filterRow.args.itemFilter.set(nil, "apple")
		checkEqual("# Miscellaneous, 5104", ListLayout(list.build()), list.name .. ": the filter narrows it further")
		list.build().filterRow.args.itemFilter.set(nil, "reports")
		checkEqual(0, #ListedItems(list.build()), list.name .. ": the filter finds nothing of that kind")
		check(list.build().noFilterMatches ~= nil, list.name .. ": and the list says so")
		list.build().filterRow.args.itemFilter.set(nil, "")

		list.build().filterRow.args.kindFilter.set(nil, "ALL")
		checkEqual(all, #ListedItems(list.build()), list.name .. ": Show All Kinds of Items brings every row back")
		checkEqual(nil, list.build().noFilterMatches, list.name .. ": without the no-match line")
	end

	-- A kind that leaves the list puts it back on Show All Kinds of Items, and an item of that kind returning doesn't narrow it again.
	local overrides = lists[1]
	overrides.build().filterRow.args.kindFilter.set(nil, "Quest")
	overrides.build().item_5103.args.remove.func()
	local listArgs = overrides.build()
	checkEqual(
		"ALL",
		listArgs.filterRow.args.kindFilter.get(),
		"the list's last quest item gone, it reads Show All Kinds of Items"
	)
	checkEqual(3, #ListedItems(listArgs), "and shows every row left")
	checkEqual(nil, listArgs.filterRow.args.kindFilter.values.Quest, "with Quest no longer offered")
	ns.db.profile.ignoredItemsSolo[5105] = ns.NEED
	checkEqual(4, #ListedItems(overrides.build()), "a quest item added later shows among every row")
end)

--[[
    One choice per item, A to Z, with the count carried. The Openables List
    leaves out what it would refuse; with nothing to offer, the dropdown greys
    out and says so.
]]
test("Add from Bags offers what the bags hold that the list doesn't", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.itemNames[5201] = { name = "Zebra Hide", itemType = "Trade Goods" }
	state.itemNames[5202] = { name = "Apple", itemType = "Consumable" }
	state.itemNames[5203] = { name = "Iron Helm", itemType = "Armor", equipLocation = "INVTYPE_HEAD" }
	putInBag(env, 0, 1, 5201, "Zebra Hide", { count = 3 })
	putInBag(env, 0, 2, 5201, "Zebra Hide", { count = 2 })
	putInBag(env, 0, 3, 5202, "Apple")
	putInBag(env, 1, 1, 5203, "Iron Helm")
	ns.db.profile.ignoredItemsSolo = { [5202] = ns.NEED }
	local function addFromBags()
		return ns.BuildItemOverridesOptions().args.itemOverrides.args.addRow.args.addFromBags
	end

	local dropdown = addFromBags()
	checkEqual("CAPTION, 5203, 5201", table.concat(dropdown.sorting, ", "), "its caption, then the bags' items A to Z")
	check(dropdown.values.CAPTION:find(L["ITEM_LIST_ADD_FROM_BAGS"], 1, true) ~= nil, "resting on Add from Bags")
	checkEqual("CAPTION", dropdown.get(), "which it reads")
	check(dropdown.values[5201]:find("x5$") ~= nil, "a carried stack counts every slot")
	checkEqual(nil, dropdown.values[5202], "an item already on the list isn't offered")
	check(not evaluate(dropdown.disabled), "and it can be opened")

	dropdown.set(nil, 5201)
	check(ns.db.profile.ignoredItemsSolo[5201] ~= nil, "picking an item adds it")
	dropdown.set(nil, "CAPTION")
	checkEqual(nil, ns.db.profile.ignoredItemsSolo.CAPTION, "picking the caption adds nothing")

	local openables = ns.BuildOpenableItemsOptions().args.itemList.args.addRow.args.addFromBags
	checkEqual(nil, openables.values[5203], "the Openables List doesn't offer gear")
	checkEqual(L["OPENABLE_ITEMS_ADD_FROM_BAGS_DESCRIPTION"], openables.desc, "and says why in its tooltip")

	ns.db.profile.ignoredItemsSolo[5203] = ns.NEED
	dropdown = addFromBags()
	check(evaluate(dropdown.disabled), "with nothing left to offer, it greys out")
	check(dropdown.values.CAPTION:find(L["ITEM_LIST_BAGS_EMPTY"], 1, true) ~= nil, "and says so")
	checkEqual(L["ITEM_LIST_BAGS_EMPTY_DESCRIPTION"], dropdown.desc, "in its tooltip too")
end)

-- Newest first, whether added by ID or from the bags.
test("an item just added sits under New at the top until the list is filtered or the window closes", function()
	local ns, env = loadAddon()
	local L = ns.L
	local state = env.__state
	state.itemNames[5301] = { name = "Apple", itemType = "Consumable" }
	state.itemNames[5302] = { name = "Zebra Hide", itemType = "Trade Goods" }
	state.itemNames[5303] = { name = "Bread", itemType = "Consumable" }
	putInBag(env, 0, 1, 5302, "Zebra Hide")
	ns.db.profile.ignoredItemsSolo = { [5301] = ns.NEED }
	local function listArgs()
		return ns.BuildItemOverridesOptions().args.itemOverrides.args
	end

	listArgs().addRow.args.addFromBags.set(nil, 5302)
	listArgs().addRow.args.addItemInput.set(nil, "5303")
	checkEqual(
		"# " .. L["ITEM_LIST_NEW"] .. ", 5303, 5302, # Consumable, 5301",
		ListLayout(listArgs()),
		"the new rows lead under New, newest first, out of their kinds"
	)
	check(listArgs().filterRow.args.kindFilter.values["Trade Goods"] ~= nil, "the kind filter still offers their kinds")
	checkEqual(
		"",
		ListLayout(ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args):find(L["ITEM_LIST_NEW"], 1, true)
				and "New"
			or "",
		"another list has no New section"
	)

	listArgs().filterRow.args.itemFilter.set(nil, "")
	checkEqual(
		"# Consumable, 5301, 5303, # Trade Goods, 5302",
		ListLayout(listArgs()),
		"filtering puts them back under their kinds"
	)

	listArgs().addRow.args.addItemInput.set(nil, "5301")
	check(ListLayout(listArgs()):find(L["ITEM_LIST_NEW"], 1, true) ~= nil, "adding again brings New back")
	listArgs().filterRow.args.kindFilter.set(nil, "ALL")
	checkEqual(nil, ListLayout(listArgs()):find(L["ITEM_LIST_NEW"], 1, true), "and the kind filter ends it too")

	listArgs().addRow.args.addItemInput.set(nil, "5303")
	ns.ForgetNewListItems()
	checkEqual(nil, ListLayout(listArgs()):find(L["ITEM_LIST_NEW"], 1, true), "as does closing the window")
end)

-- Adding never depends on knowing to press Enter: each way in fires OnEnterPressed, which AceConfigDialog hands to the set.
test("the add box adds from its Add button, from Enter, and from a dropped item", function()
	local ns, env = loadAddon()
	local widget = env.__state.widgetConstructors[ns.ITEM_LIST_ADD_WIDGET_TYPE]()
	local added = {}
	widget:SetCallback("OnEnterPressed", function(_, _, value)
		added[#added + 1] = value
	end)
	checkEqual(ns.L["ITEM_LIST_ADD_PLACEHOLDER"], widget.placeholder.text, "the empty box carries its hint")
	checkEqual(ns.L["ITEM_LIST_ADD_BUTTON"], widget.button:GetText(), "and an Add button beside it")

	widget.editbox:SetText("12345")
	widget.button:GetScript("OnClick")(widget.button)
	checkEqual("12345", added[1], "Add hands over what was typed, no Enter needed")
	checkEqual("", widget.editbox:GetText(), "and empties the box")
	widget.button:GetScript("OnClick")(widget.button)
	checkEqual(1, #added, "an empty box adds nothing")

	widget.editbox:SetText("67890")
	widget.editbox:GetScript("OnEnterPressed")(widget.editbox)
	checkEqual("67890", added[2], "Enter does the same")

	local droppedLink = "|Hitem:2589|h[Linen Cloth]|h"
	env.GetCursorInfo = function()
		return "item", 2589, droppedLink
	end
	widget.editbox:GetScript("OnReceiveDrag")(widget.editbox)
	checkEqual(droppedLink, added[3], "a dropped item is added as it lands")
end)

test("adding a listed item keeps its setting, and a bad ID is never saved", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5001] = { name = "Demonic Rune" }
	ns.db.profile.ignoredItemsSolo = { [5001] = ns.GREED }
	local function AddItem(value)
		ns.BuildItemOverridesOptions().args.itemOverrides.args.addRow.args.addItemInput.set(nil, value)
	end

	AddItem("5001")
	checkEqual(ns.GREED, ns.db.profile.ignoredItemsSolo[5001], "a listed item keeps its roll")

	state.itemsNotOnClient[5009] = true
	for _, value in ipairs({ "0", "1.5", "-3", "0x10", "5009" }) do
		AddItem(value)
	end
	local saved = 0
	for _ in pairs(ns.db.profile.ignoredItemsSolo) do
		saved = saved + 1
	end
	checkEqual(1, saved, "zero, fractions, negatives, hex and an ID the client lacks are all refused")

	AddItem(" 5002 ")
	checkEqual(ns.MANUAL, ns.db.profile.ignoredItemsSolo[5002], "a real ID still joins, set to Manual")
end)

test("an item added while one kind is picked still shows, under New", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5101] = { name = "Rusty Sword", itemType = "Weapon", classId = 2 }
	state.itemNames[5102] = { name = "Linen Cloth", itemType = "Trade Goods", classId = 7 }
	state.itemNames[5103] = { name = "Wool Cloth", itemType = "Trade Goods", classId = 7 }
	ns.db.profile.ignoredItemsSolo = { [5101] = ns.GREED, [5102] = ns.GREED }
	local function ListArgs()
		return ns.BuildItemOverridesOptions().args.itemOverrides.args
	end

	ListArgs().filterRow.args.kindFilter.set(nil, "Weapon")
	ListArgs().addRow.args.addItemInput.set(nil, "5103")
	check(ListArgs()["item_5103"] ~= nil, "the cloth just added shows with Weapon picked")
	checkEqual(nil, ListArgs()["item_5102"], "while the rest of the cloth stays filtered out")
end)

test("the filter narrows a list by name, item ID or setting, whatever the case", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5001] = { name = "Demonic Rune" }
	state.itemNames[5002] = { name = "Dark Rune" }
	state.itemNames[5003] = { name = "Onyxia Hide Backpack" }
	ns.db.profile.ignoredItemsSolo = { [5001] = ns.NEED, [5002] = ns.MANUAL, [5003] = ns.GREED }
	local function ListArgs()
		return ns.BuildItemOverridesOptions().args.itemOverrides.args
	end
	local filter = ListArgs().filterRow.args.itemFilter

	checkEqual(3, #ListedItems(ListArgs()), "an empty filter shows every row")
	filter.set(nil, "RUNE")
	checkEqual(2, #ListedItems(ListArgs()), "a name matches whatever its case")
	checkEqual("RUNE", filter.get(), "and the box keeps what was typed")
	filter.set(nil, "5003")
	checkEqual(5003, ListedItems(ListArgs())[1], "an item ID matches")
	filter.set(nil, "need")
	checkEqual(1, #ListedItems(ListArgs()), "a row's setting matches as the dropdown reads it")
	checkEqual(5001, ListedItems(ListArgs())[1], "that row alone")
	filter.set(nil, "  onyxia  ")
	checkEqual(5003, ListedItems(ListArgs())[1], "surrounding spaces don't count")
	filter.set(nil, "zzz")
	checkEqual(0, #ListedItems(ListArgs()), "nothing matches")
	check(ListArgs().noFilterMatches ~= nil, "and the list says so")
	filter.set(nil, "")
	checkEqual(3, #ListedItems(ListArgs()), "clearing it brings every row back")
	checkEqual(nil, ListArgs().noFilterMatches, "without the no-match line")
end)

test("each list keeps a filter of its own", function()
	local ns = loadAddon()
	ns.BuildItemOverridesOptions().args.itemOverrides.args.filterRow.args.itemFilter.set(nil, "zzz")
	checkEqual(
		"",
		ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args.filterRow.args.itemFilter.get(),
		"filtering one list leaves the others alone"
	)
end)

--------------------------------------------------------------------------------
-- Item Kind Sections
--------------------------------------------------------------------------------

test("item list rows sit under the kind of item, A to Z", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5101] = { name = "Zesty Clam", itemType = "Trade Goods", itemSubType = "Other" }
	state.itemNames[5102] = { name = "Heavy Junkbox", itemType = "Miscellaneous", itemSubType = "Junk" }
	state.itemNames[5103] = { name = "Bundle of Reports", itemType = "Quest", itemSubType = "Quest" }
	state.itemNames[5104] = { name = "Apple Crate", itemType = "Miscellaneous", itemSubType = "Junk" }
	state.itemNames[5105] = { name = "Care Package", itemType = "Consumable", itemSubType = "Other" }
	state.itemNames[5106] = { name = "Mystery Box" }
	ns.db.profile.ignoredItemsSolo = {}
	for itemIdentifier = 5101, 5106 do
		ns.db.profile.ignoredItemsSolo[itemIdentifier] = ns.NEED
	end
	local function ListArgs()
		return ns.BuildItemOverridesOptions().args.itemOverrides.args
	end

	checkEqual(
		"5106, # Consumable, 5105, # Miscellaneous, 5104, 5102, # Quest, 5103, # Trade Goods, 5101",
		ListLayout(ListArgs()),
		"headers A to Z, the kind alone, with the rows A to Z under each, and a row the client can't type above them all"
	)
	local listArgs = ListArgs()
	for key, option in pairs(listArgs) do
		local sectionIndex = key:match("^sectionHeader(%d+)$")
		if sectionIndex then
			checkEqual("header", option.type, key .. " is a header")
			checkEqual(
				option.order - 1,
				listArgs["spacerBeforeSection" .. sectionIndex].order,
				key .. " has space above"
			)
			checkEqual(
				option.order + 1,
				listArgs["spacerAfterSectionHeader" .. sectionIndex].order,
				key .. " and below"
			)
		end
	end

	ListArgs().filterRow.args.itemFilter.set(nil, "junk")
	checkEqual("# Miscellaneous, 5102", ListLayout(ListArgs()), "a section the filter empties loses its header")
	ListArgs().filterRow.args.itemFilter.set(nil, "")

	ns.db.profile.ignoredItemsSolo[5106] = nil
	listArgs = ListArgs()
	checkEqual(nil, listArgs.spacerBeforeSection1, "a header that leads the list takes no extra space above it")
	checkEqual(listArgs.spacerBeforeItems.order + 1, listArgs.sectionHeader1.order, "and follows the list's own spacer")
end)

-- The "Quest Item" tooltip line decides: Soft-shelled Clam is a Key.
test("an item bound as a quest item sits under Quest, whatever its class", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5401] = { name = "Soft-shelled Clam", itemType = "Key", classId = 13, bindType = 4 }
	state.itemNames[5402] = { name = "Skeleton Key", itemType = "Key", classId = 13, bindType = 1 }
	state.itemNames[5403] = { name = "Gnoll Paw", itemType = "Quest", classId = 12, bindType = 4 }
	ns.db.profile.ignoredItemsSolo = { [5401] = ns.NEED, [5402] = ns.NEED, [5403] = ns.NEED }
	checkEqual(
		"# Key, 5402, # Quest, 5403, 5401",
		ListLayout(ns.BuildItemOverridesOptions().args.itemOverrides.args),
		"the quest-bound key joins Quest, and the other key stays under Key"
	)
end)

test("the Quest box takes an item bound as a quest item, whatever its class", function()
	local ns, env = loadAddon()
	local profile = ns.db.profile
	profile.lootToasts = true
	profile.lootToastsIntroSeen = true
	profile.lootToastMine.KEY = false
	knownItem(env, 5401, "Soft-shelled Clam", 1, ns.ITEM_CLASS_KEY, { bindType = 4 })
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(5401, "Soft-shelled Clam")))
	check(toastShowing(env, "Soft-shelled Clam"), "with Key cleared, Quest still shows it")
	profile.lootToastMine.QUEST = false
	knownItem(env, 5404, "Hard-shelled Clam", 1, ns.ITEM_CLASS_KEY, { bindType = 4 })
	fire(ns, "CHAT_MSG_LOOT", env.LOOT_ITEM_SELF:format(itemLink(5404, "Hard-shelled Clam")))
	check(not toastShowing(env, "Hard-shelled Clam"), "and with both cleared, nothing does")
end)

test("every item list carries the kind headers", function()
	local ns, env = loadAddon()
	local state = env.__state
	state.itemNames[5102] = { name = "Heavy Junkbox", itemType = "Miscellaneous", itemSubType = "Junk" }
	state.itemNames[5104] = { name = "Apple Crate", itemType = "Miscellaneous", itemSubType = "Junk" }
	ns.db.profile.ignoredItemsSolo = { [5102] = ns.NEED, [5104] = ns.NEED }
	ns.db.profile.ignoredItemsMaster = { [5102] = true, [5104] = true }
	ns:AddOpeningItem(5102)
	ns:AddOpeningItem(5104)
	for _, entry in ipairs({
		{ "Item Overrides", ns.BuildItemOverridesOptions().args.itemOverrides.args },
		{ "the Master Looter Ignore List", ns.BuildMasterLooterIgnoreListOptions().args.ignoreList.args },
		{ "Openables List", ns.BuildOpenableItemsOptions().args.itemList.args },
	}) do
		check(
			ListLayout(entry[2]):find("# Miscellaneous, 5104, 5102", 1, true) ~= nil,
			entry[1] .. " heads its rows by kind"
		)
	end
end)

test("case folding reaches Latin and Cyrillic capitals", function()
	local ns, env = loadAddon()
	local function Matches(typed, itemName)
		ns.SetItemListFilter("caseFoldingTest", typed, true)
		return ns.ItemListRowMatchesFilter(ns.GetItemListFilterNeedle("caseFoldingTest"), 1, itemName, nil, nil)
	end
	local function checkFolding(where)
		check(Matches("идол", "ИДОЛ"), "Cyrillic" .. where)
		check(Matches("идол", "Идол"), "a leading Cyrillic capital" .. where)
		check(Matches("ёж", "ЁЖ"), "including Ё" .. where)
		check(Matches("ärger élan", "ÄRGER ÉLAN"), "Latin-1 accents" .. where)
		check(Matches("SWORD", "Sword"), "plain letters" .. where)
		check(Matches(" voilà ", "Voilà Blade"), "a search ending in à, trimmed" .. where)
		check(Matches("×", "×"), "and × is left alone" .. where)
		check(not Matches("÷", "×"), "without turning into another character" .. where)
	end
	checkFolding("")
	withLatin1Lowercase(env, function()
		checkFolding(", where lowercasing also moves bytes over 127")
	end)
end)

--------------------------------------------------------------------------------
-- Loot Master: Roll Calls
--------------------------------------------------------------------------------

-- The loot windows ship off while they're parked out of the TOCs; their tests switch them on.
local function loadLootWindows(beforeLoaded, beforeFiles)
	local ns, env = loadAddon(beforeLoaded, beforeFiles)
	ns.db.profile.lootMaster = true
	return ns, env
end

-- A raid of the player ("Tester", raid1) and the named members, raid2 onward.
local function joinRaid(env, names)
	local state = env.__state
	state.inGroup, state.inRaid = true, true
	state.groupMembers = #names + 1
	state.unitNames.raid1 = "Tester"
	for index, name in ipairs(names) do
		state.unitNames["raid" .. (index + 1)] = name
	end
	state.leaderUnit = "player"
	-- An ordinary raid, not an instance group: the fake's IsInGroup otherwise answers yes to every category.
	env.IsInGroup = function(category)
		return state.inGroup and category == nil
	end
end

local function rollLine(env, name, value, low, high)
	return env.RANDOM_ROLL_RESULT:format(name, value, low or 1, high or 100)
end

local function roll(ns, env, name, value, low, high)
	fire(ns, "CHAT_MSG_SYSTEM", rollLine(env, name, value, low, high))
end

local STRIKERS_MARK = itemLink(17069, "Striker's Mark", "a335ee")

local function rollFor(session, name)
	for _, entry in ipairs(session.rolls) do
		if entry.name == name and not entry.reject then
			return entry
		end
	end
	return nil
end

test("a /roll line is read in the client's own words, and nothing else is", function()
	local ns, env = loadLootWindows()
	local name, value, low, high = ns.ParseRandomRollMessage(rollLine(env, "Aero", 57))
	checkEqual("Aero", name, "the player")
	checkEqual(57, value, "the roll")
	checkEqual(1, low, "the low end")
	checkEqual(100, high, "the high end")
	check(ns.ParseRandomRollMessage("Aero rolls a lot") == nil, "an ordinary line isn't a roll")
	check(ns.ParseRandomRollMessage(nil) == nil, "nor is nothing")
end)

test("only a plain first /roll from the group counts, and the rest stay listed with the reason", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero", "Bob" })
	local session = ns:StartRoll(STRIKERS_MARK)
	check(session ~= nil, "the roll starts")
	check(chatContaining(env, "Roll for " .. STRIKERS_MARK .. " with /roll, 20 seconds") ~= nil, "and is called")
	checkEqual("RAID_WARNING", env.__state.chat[1].channel, "in a raid warning, as leader")
	roll(ns, env, "Aero", 88)
	roll(ns, env, "Aero", 92)
	roll(ns, env, "Bob", 640, 1, 1000)
	roll(ns, env, "Stranger", 99)
	checkEqual(3, #session.rolls, "a stranger's roll is ignored outright")
	local counted = ns:GetCountedRolls(session)
	checkEqual(1, #counted, "only one roll counts")
	checkEqual(88, counted[1].value, "Aero's first")
	checkEqual(ns.ROLL_REJECT_REPEAT, session.rolls[2].reject, "Aero's second is an extra roll")
	checkEqual(ns.ROLL_REJECT_RANGE, session.rolls[3].reject, "Bob's 1-1000 is the wrong range")
	check(ns:StartRoll(STRIKERS_MARK) == nil, "and a second roll can't start while this one is open")
end)

test("a roll closes on time, says what didn't count, then names the winner in group chat", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero", "Bob" })
	local session = ns:StartRoll(STRIKERS_MARK)
	roll(ns, env, "Aero", 88)
	roll(ns, env, "Aero", 92)
	roll(ns, env, "Bob", 41)
	Fake.advance(env, 15)
	check(chatContaining(env, "5 seconds left on") ~= nil, "the last-call warning goes out")
	Fake.advance(env, 7)
	check(not session.open, "the roll closes after its time and the grace")
	local notCounted = chatContaining(env, "Not counted on")
	check(notCounted ~= nil and notCounted:find("Aero's extra roll (92)", 1, true) ~= nil, "the extra roll is named")
	local wins = chatContaining(env, "Aero wins " .. STRIKERS_MARK .. " with 88")
	check(wins ~= nil, "the winner is announced")
	for _, entry in ipairs(env.__state.chat) do
		if entry.message == wins then
			checkEqual("RAID", entry.channel, "in raid chat, not a raid warning")
		end
	end
	checkEqual(ns.ENTRY_WON, session.status, "and the roll is won")
end)

test("a tie re-rolls among the tied players only", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero", "Bob", "Carl" })
	local session = ns:StartRoll(STRIKERS_MARK)
	roll(ns, env, "Aero", 50)
	roll(ns, env, "Bob", 50)
	roll(ns, env, "Carl", 10)
	Fake.advance(env, 22)
	check(session.open, "a tie-break opens")
	checkEqual(2, session.round, "as a second round")
	check(chatContaining(env, "Aero, Bob tied at 50") ~= nil, "the tie is called")
	roll(ns, env, "Carl", 99)
	checkEqual(ns.ROLL_REJECT_NOT_TIED, session.rolls[#session.rolls].reject, "Carl isn't in the tie-break")
	roll(ns, env, "Aero", 70)
	roll(ns, env, "Bob", 20)
	Fake.advance(env, 22)
	checkEqual("Aero", session.winner and session.winner.name, "Aero wins the tie-break")
end)

test("disqualifying the winner hands the win on and says so, and restoring hands it back", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero", "Bob" })
	local session = ns:StartRoll(STRIKERS_MARK)
	roll(ns, env, "Aero", 90)
	roll(ns, env, "Bob", 80)
	Fake.advance(env, 22)
	local aero = rollFor(session, "Aero")
	ns:DisqualifyRoll(session, aero, "NOT_ELIGIBLE")
	check(
		chatContaining(env, "I disqualified Aero's roll of 90 on " .. STRIKERS_MARK .. " (Not eligible for this item)")
			~= nil,
		"the disqualification is announced with its reason"
	)
	check(chatContaining(env, "Bob now wins " .. STRIKERS_MARK .. " with 80") ~= nil, "and the new winner")
	checkEqual("Bob", session.winner.name, "Bob holds the win")
	ns:RestoreRoll(session, aero)
	check(chatContaining(env, "I restored Aero's roll of 90 on") ~= nil, "the restore is announced")
	check(chatContaining(env, "Aero now wins") ~= nil, "and the win goes back")
	checkEqual("Aero", session.winner.name, "Aero holds it again")
end)

test("a roll made just before the call shows as early and doesn't count", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	roll(ns, env, "Aero", 99)
	Fake.advance(env, 2)
	local session = ns:StartRoll(STRIKERS_MARK)
	checkEqual(1, #session.rolls, "the early roll is kept")
	checkEqual(ns.ROLL_REJECT_EARLY, session.rolls[1].reject, "as early")
	roll(ns, env, "Aero", 12)
	checkEqual(12, ns:GetCountedRolls(session)[1].value, "and Aero's roll inside the window counts")
end)

test("pause holds the clock, and resume gives the time back", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	local session = ns:StartRoll(STRIKERS_MARK)
	Fake.advance(env, 5)
	ns:PauseRoll(session)
	check(chatContaining(env, "Hold your rolls. " .. STRIKERS_MARK .. " is on pause") ~= nil, "the pause is called")
	Fake.advance(env, 60)
	check(session.open, "a paused roll stays open")
	ns:ResumeRoll(session)
	check(
		chatContaining(env, "Rolls back on for " .. STRIKERS_MARK .. ", 15 seconds left") ~= nil,
		"resume says what's left"
	)
	Fake.advance(env, 17)
	check(not session.open, "and it closes once that time is up")
end)

test("outside a group, a call goes nowhere and is printed instead", function()
	local ns, env = loadLootWindows()
	ns:StartRoll(STRIKERS_MARK)
	checkEqual(0, chatCount(env), "nothing is sent")
	check(printedContaining(env, "Roll for " .. STRIKERS_MARK) ~= nil, "the line is printed as a preview")
end)

test("a raider follows the loot master's roll from its add-on messages", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Leader", "Aero" })
	env.__state.leaderUnit = "raid2"
	fire(ns, "CHAT_MSG_ADDON", "GogoLoot", "START\tleader:1:5\t1\t20\t\t" .. STRIKERS_MARK, "RAID", "Leader")
	local session = ns.currentRoll
	check(session ~= nil and session.open and not session.isMine, "the roll opens here, as someone else's")
	check(session and session.synced, "followed through add-on messages")
	roll(ns, env, "Aero", 77)
	roll(ns, env, "Tester", 30)
	fire(ns, "CHAT_MSG_ADDON", "GogoLoot", "DQ\tleader:1:5\t1\tALREADY_WON", "RAID", "Leader")
	checkEqual(ns.ROLL_REJECT_MANUAL, session.rolls[1].reject, "the loot master's disqualification lands")
	fire(ns, "CHAT_MSG_ADDON", "GogoLoot", "END\tleader:1:5\tTester\t30", "RAID", "Leader")
	checkEqual("Tester", session.winner and session.winner.name, "and so does their result")
	checkEqual(0, chatCount(env), "a raider sends nothing")
end)

test("a raid warning with an item, from someone without GogoLoot, opens a roll to follow", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Leader", "Aero" })
	fire(ns, "CHAT_MSG_RAID_WARNING", "roll " .. STRIKERS_MARK .. " go", "Leader")
	local session = ns.currentRoll
	check(session ~= nil and session.open and not session.synced, "a roll is spotted")
	fire(ns, "CHAT_MSG_RAID", "pass", "Aero")
	check(session.passes.aero, "and pass in raid chat is a pass")
end)

test("with the Loot Master off, no roll is read", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	ns.db.profile.lootMaster = false
	fire(ns, "CHAT_MSG_RAID_WARNING", "roll " .. STRIKERS_MARK, "Aero")
	check(ns.currentRoll == nil, "nothing opens")
end)

test("a roll spotted in chat never stops the loot master calling one of their own", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	fire(ns, "CHAT_MSG_RAID_WARNING", "roll " .. STRIKERS_MARK, "Aero")
	local spotted = ns.currentRoll
	check(spotted ~= nil and spotted.open, "a roll is spotted")
	local mine = ns:StartRoll(STRIKERS_MARK)
	check(mine ~= nil, "the loot master's call still starts")
	check(not spotted.open, "and the spotted one is put away")
end)

test("a followed roll whose caller leaves the group is decided where it stands", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Leader", "Aero" })
	fire(ns, "CHAT_MSG_ADDON", "GogoLoot", "START\tleader:1:5\t1\t20\t\t" .. STRIKERS_MARK, "RAID", "Leader")
	fire(ns, "CHAT_MSG_ADDON", "GogoLoot", "PAUSE\tleader:1:5\t12", "RAID", "Leader")
	local session = ns.currentRoll
	env.__state.unitNames.raid2 = nil
	env.__state.groupMembers = 2
	env.__state.unitNames.raid2 = "Aero"
	Fake.advance(env, 1)
	check(not session.open, "the roll closes rather than waiting on a pause nobody will lift")
end)

test("in a tie-break the caller is one of the tied, End Early waits for them too", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	ns.db.profile.rollEndWhenAllRolled = true
	local session = ns:StartRoll(STRIKERS_MARK)
	roll(ns, env, "Aero", 50)
	roll(ns, env, "Tester", 50)
	Fake.advance(env, 1)
	checkEqual(2, session.round, "a tie-break opens between Aero and the caller")
	roll(ns, env, "Aero", 40)
	Fake.advance(env, 1)
	check(session.open, "the tie-break waits for the caller's roll")
	roll(ns, env, "Tester", 60)
	Fake.advance(env, 1)
	checkEqual("Tester", session.winner and session.winner.name, "and the caller can win it")
end)

test("a roll saved mid-way goes back to waiting after a /reload", function()
	local ns = loadLootWindows()
	ns.db.char.rollList = {
		{
			key = "floor:17011",
			link = itemLink(17011, "Lava Core"),
			itemId = 17011,
			count = 2,
			source = ns.LOOT_SOURCE_FLOOR,
			status = ns.ENTRY_ROLLING,
			sessionId = "gone",
		},
	}
	fire(ns, "PLAYER_LOGIN")
	checkEqual(ns.ENTRY_WAITING, ns:GetRollListEntries()[1].status, "it waits for a roll again")
end)

test("disqualifying a winner moves the win on the Drops tab too", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero", "Bob" })
	knownItem(env, 17069, "Striker's Mark", 4, 2)
	fire(ns, "ENCOUNTER_END", 664, "Magmadar", 9, 40, 1)
	env.__state.lootSlots = { { link = STRIKERS_MARK, source = "Creature-0-1-2-3-11982-0" } }
	fire(ns, "LOOT_OPENED")
	local session = ns:StartRoll(STRIKERS_MARK)
	roll(ns, env, "Aero", 90)
	roll(ns, env, "Bob", 80)
	Fake.advance(env, 22)
	local drop = ns:GetDropRaids()[1].bosses[1].items[1]
	checkEqual("Aero", drop.winner, "the drop names the winner")
	ns:DisqualifyRoll(session, rollFor(session, "Aero"), "NONE")
	checkEqual("Bob", drop.winner, "and the new one after a disqualification")
	checkEqual(80, drop.value, "with their roll")
end)

--------------------------------------------------------------------------------
-- Loot Master: Trade Clock, Roll List, Floor Loot, Drops
--------------------------------------------------------------------------------

test("the trade clock is read off the tooltip in the client's own words", function()
	local ns, env = loadLootWindows()
	local function seconds(duration)
		return ns.ParseTradeTimeLine(env.BIND_TRADE_TIME_REMAINING:format(duration))
	end
	checkEqual(6120, seconds("1 hour 42 min"), "hours and minutes")
	checkEqual(7500, seconds("2 hrs 5 min"), "the plural form")
	checkEqual(2520, seconds("42 min"), "minutes alone")
	check(ns.ParseTradeTimeLine("Soulbound") == nil, "another line is no clock")
end)

local function putTradable(env, bagIndex, slotIndex, itemIdentifier, name, duration)
	knownItem(env, itemIdentifier, name, 4, 2, { bindType = 1 })
	return putInBag(env, bagIndex, slotIndex, itemIdentifier, name, {
		tooltipLines = { duration and env.BIND_TRADE_TIME_REMAINING:format(duration) or "Soulbound" },
	})
end

test("tradable Bind on Pickup loot joins the Roll List with its clock, and leaves with the item", function()
	local ns, env = loadLootWindows()
	putTradable(env, 0, 1, 17069, "Striker's Mark", "1 hour 30 min")
	putTradable(env, 0, 2, 17073, "Earthshaker", nil)
	ns:ScanTradableLoot()
	local entries = ns:GetRollListEntries()
	checkEqual(1, #entries, "only the item still on a clock joins")
	checkEqual(5400, ns:GetEntrySecondsLeft(entries[1]), "with its time left")
	env.__state.bags[0][1] = nil
	ns:ScanTradableLoot()
	checkEqual(0, #ns:GetRollListEntries(), "and it leaves once the bags no longer hold it")
end)

test("the low-time warning prints once, and a clock that runs out turns the item soulbound", function()
	local ns, env = loadLootWindows()
	putTradable(env, 0, 1, 17069, "Striker's Mark", "11 min")
	ns:ScanTradableLoot()
	fire(ns, "PLAYER_LOGIN")
	env.__state.serverTime = 1700000000 + 61
	Fake.advance(env, 1)
	check(printedContaining(env, "can be traded for 10 more minutes") ~= nil, "the warning prints")
	env.__state.serverTime = 1700000000 + 700
	Fake.advance(env, 1)
	checkEqual(ns.ENTRY_EXPIRED, ns:GetRollListEntries()[1].status, "and the item reads as soulbound now")
end)

test("Roll All works down the Roll List in order and says when it's done", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	putTradable(env, 0, 1, 17069, "Striker's Mark", "1 hour")
	putTradable(env, 0, 2, 17073, "Earthshaker", "1 hour")
	ns:ScanTradableLoot()
	local first, second = ns:GetRollListEntries()[1], ns:GetRollListEntries()[2]
	ns:MoveRollListEntry(second, -1)
	checkEqual(second, ns:GetRollListEntries()[1], "an entry moves up")
	ns:StartRollAll()
	check(chatContaining(env, "Rolling these off in order:") ~= nil, "the order is posted")
	Fake.advance(env, 5)
	checkEqual(
		second.key,
		ns.currentRoll and ns.currentRoll.entryKey,
		"the first in the player's order is called first"
	)
	roll(ns, env, "Aero", 60)
	Fake.advance(env, 22)
	checkEqual(ns.ENTRY_WON, second.status, "it is won")
	Fake.advance(env, 6)
	checkEqual(first.key, ns.currentRoll and ns.currentRoll.entryKey, "then the next is called")
	Fake.advance(env, 22)
	checkEqual(ns.ENTRY_NOBODY, first.status, "nobody rolled on it")
	Fake.advance(env, 6)
	check(printedContaining(env, "Roll All is done") ~= nil, "and Roll All says it's done")
	check(not ns.rollAll.running, "and stops")
end)

test("a winner's trade gets what they won put in, and the trade moves it to Awarded", function()
	local ns, env = loadLootWindows()
	joinRaid(env, { "Aero" })
	putTradable(env, 0, 1, 17069, "Striker's Mark", "1 hour")
	ns:ScanTradableLoot()
	local entry = ns:GetRollListEntries()[1]
	ns:RollEntry(entry)
	roll(ns, env, "Aero", 60)
	Fake.advance(env, 22)
	env.__state.unitNames.npc = "Aero"
	fire(ns, "TRADE_SHOW")
	Fake.advance(env, 1)
	checkEqual(1, env.__state.pickedUpItems and #env.__state.pickedUpItems or 0, "the item is picked up from the bags")
	checkEqual(1, env.__state.tradeClicks and env.__state.tradeClicks[1], "into the first trade slot")
	check(printedContaining(env, "in the trade window for") ~= nil, "and the player is told")
	ns.OnLootMasterTradeCompleted("Aero", { [1] = { link = entry.link, count = 1 } })
	checkEqual(0, #ns:GetRollListEntries(), "the traded item leaves the Roll List")
	checkEqual("Aero", ns:GetAwarded()[1].winner, "for Awarded")
end)

test("Floor Loot starts empty and rolls a whole stack", function()
	local ns, env = loadLootWindows()
	knownItem(env, 17011, "Lava Core", 3, 7)
	putInBag(env, 0, 1, 17011, "Lava Core", { count = 3 })
	putInBag(env, 0, 2, 17011, "Lava Core", { count = 1 })
	checkEqual(0, #ns:GetFloorLoot(), "nothing is on it to start")
	checkEqual(17011, ns:ResolveFloorLootInput("lava"), "a name finds the item in the bags")
	check(ns:AddFloorLoot(17011), "it is added")
	check(not ns:AddFloorLoot(17011), "only once")
	local entry = ns:AddFloorLootToRollList(17011)
	checkEqual(4, entry and entry.count, "one roll for everything the bags hold")
	checkEqual(entry, ns:GetFloorLootEntry(17011), "and the list knows it's on the Roll List")
end)

test("Floor Loot finds a name ending in an accented letter, typed with spaces around it", function()
	local ns, env = loadLootWindows()
	knownItem(env, 17010, "Fiery Coré", 3, 7)
	knownItem(env, 17011, "Lava Lunità", 3, 7)
	putInBag(env, 0, 1, 17010, "Fiery Coré", { count = 1 })
	putInBag(env, 0, 2, 17011, "Lava Lunità", { count = 1 })
	checkEqual(17011, ns:ResolveFloorLootInput("  Lunità  "), "the spaces go and the letter stays whole")
	checkEqual(17011, ns:ResolveFloorLootInput(" à "), "even when the letter is all that was typed")
end)

test("drops go under the boss that was killed, trash under Trash, and print as one line each", function()
	local ns, env = loadLootWindows()
	knownItem(env, 16805, "Felheart Gloves", 4, 4)
	knownItem(env, 17011, "Lava Core", 3, 7)
	fire(ns, "ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
	env.__state.lootSlots =
		{ { link = itemLink(16805, "Felheart Gloves", "a335ee"), source = "Creature-0-1-2-3-12118-0" } }
	fire(ns, "LOOT_OPENED")
	env.__state.lootSlots = { { link = itemLink(17011, "Lava Core", "0070dd"), source = "Creature-0-1-2-3-11666-0" } }
	fire(ns, "LOOT_OPENED")
	local raid = ns:GetDropRaids()[1]
	checkEqual("Lucifron", raid.bosses[1].name, "the boss is recorded")
	checkEqual(1, #raid.bosses[1].items, "with its drop")
	checkEqual(1, #raid.bosses[2].items, "and the other corpse's drop goes under Trash")
	ns:PrintDrops()
	check(printedContaining(env, "Lucifron: ") ~= nil, "the boss prints as a line of its own")
	check(printedContaining(env, "Trash: ") ~= nil, "and so does the trash")
end)

test("bosses are told apart by encounter ID, never by name", function()
	local ns, env = loadLootWindows()
	knownItem(env, 16805, "Felheart Gloves", 4, 4)
	local gloves = itemLink(16805, "Felheart Gloves", "a335ee")
	fire(ns, "ENCOUNTER_END", 663, "Twin", 9, 40, 1)
	fire(ns, "ENCOUNTER_END", 664, "Twin", 9, 40, 1)
	local bosses = ns:GetDropRaids()[1].bosses
	checkEqual(2, #bosses, "two bosses with one name are two records")

	-- A raider on another language sends the same boss under another name.
	local drop = table.concat({ "DROP", 663, "Zwilling", "Creature-0-1-2-3-12118-0:1", 1, gloves }, "\t")
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, drop, "RAID", "Leader")
	checkEqual(2, #bosses, "their drop opens no third record")
	checkEqual(1, #bosses[1].items, "it goes under the boss with that ID")
	checkEqual("Twin", bosses[1].name, "which keeps this client's name")

	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, (drop:gsub("663", "665", 1)), "RAID", "Leader")
	checkEqual("Zwilling", bosses[3].name, "a boss not seen here yet takes the sender's name")
	fire(ns, "ENCOUNTER_END", 665, "Twin", 9, 40, 1)
	checkEqual("Twin", bosses[3].name, "until this client names it")
end)

test("a new instance is told by its ID, though its name reads the same", function()
	local ns, env = loadLootWindows()
	fire(ns, "ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
	env.__state.instanceID = 1234
	fire(ns, "ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
	checkEqual(2, #ns:GetDropRaids(), "two instances, two records")
end)

test("a secret chat or add-on message is ignored by the loot windows without an error", function()
	local secret = {}
	local ns, env = loadLootWindows(nil, function(loadingEnv)
		loadingEnv.issecretvalue = function(value)
			return value == secret
		end
	end)
	joinRaid(env, { "Leader" })
	fire(ns, "CHAT_MSG_ADDON", secret, "START", "RAID", "Leader")
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, secret, "RAID", "Leader")
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "START\tleader:1:5\t1\t20\t\t" .. STRIKERS_MARK, "RAID", secret)
	fire(ns, "CHAT_MSG_RAID_WARNING", "Roll for " .. STRIKERS_MARK, secret)
	check(ns.currentRoll == nil, "none of them opens a roll")
end)

test("a loot window moves by its title bar, and Reset Position centers it again", function()
	local ns, env = loadLootWindows()
	local frame = ns.CreateLootWindow("GogoLootTestWindow", "Test", 400, 300)
	check(frame.scripts.OnDragStart == nil, "the window itself doesn't drag")
	check(frame.titleBar.scripts.OnDragStart ~= nil, "its title bar does")
	check(ns.AreLootWindowsCentered(), "nothing to reset at first")
	rawset(frame, "GetPoint", function()
		return "TOPLEFT", nil, "TOPLEFT", 10, -10
	end)
	frame.titleBar.scripts.OnDragStop(frame.titleBar)
	checkEqual("TOPLEFT", ns.db.global.lootWindowPositions.GogoLootTestWindow[1], "its place is saved")
	check(not ns.AreLootWindowsCentered(), "so there is something to reset")
	local placedAt
	rawset(frame, "SetPoint", function(_, point)
		placedAt = point
	end)
	ns.ResetLootWindowPositions()
	checkEqual("CENTER", placedAt, "Reset puts it back in the center")
	check(ns.AreLootWindowsCentered(), "and forgets the place")
	check(env.GogoLootTestWindow ~= nil, "the window is still there")
end)

test("the Loot Tracker's Pass button says the client's own word, never broken text", function()
	local function passMessage(word)
		local ns, env = loadLootWindows(nil, function(loadingEnv)
			loadingEnv.PASS = word
		end)
		joinRaid(env, { "Aero" })
		withLatin1Lowercase(env, function()
			ns:ShowLootTracker()
			for _, created in ipairs(env.__state.createdFrames) do
				if rawget(created, "textValue") == word and created.scripts.OnClick then
					created.scripts.OnClick(created)
				end
			end
		end)
		checkEqual(1, #env.__state.chat, word .. " is sent once")
		return env.__state.chat[1] and env.__state.chat[1].message
	end
	checkEqual("Пас", passMessage("Пас"), "a Russian word goes out byte for byte")
	checkEqual("pass", passMessage("Pass"), "and an English one in lowercase")
end)

--------------------------------------------------------------------------------
-- Raid Roll Winner
--------------------------------------------------------------------------------

-- A party of the player and the named members, party1 onward.
local function joinParty(env, names)
	local state = env.__state
	state.inGroup, state.inRaid = true, false
	state.groupMembers = #names + 1
	for index, name in ipairs(names) do
		state.unitNames["party" .. index] = name
	end
	env.IsInGroup = function(category)
		return state.inGroup and category == nil
	end
end

local TEN_RAIDERS = { "Aero", "Bob", "Cid", "Dot", "Eve", "Fay", "Gus", "Hal", "Ivy" }

test("a roster change repaints the panels only while one is on screen", function()
	local ns, env = loadAddon()
	joinParty(env, { "Aero" })
	fire(ns, "GROUP_ROSTER_UPDATE")
	local refreshes = 0
	local refresh = ns.RefreshSettings
	ns.RefreshSettings = function(...)
		refreshes = refreshes + 1
		return refresh(...)
	end
	env.__state.unitNames.party2, env.__state.groupMembers = "Bram", 3
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual(0, refreshes, "nothing repaints with Options closed")
	env.__state.blizOptions[1].frame.visible = true
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual(1, refreshes, "an open panel repaints with the new roster")
	fire(ns, "GROUP_ROSTER_UPDATE")
	checkEqual(1, refreshes, "and not again while the roster stays the same")
end)

test("a raid roll names the raider at the roll's place in the roster", function()
	local ns, env = loadAddon()
	joinRaid(env, TEN_RAIDERS)
	env.__state.unitClasses = { raid2 = "ROGUE", raid7 = "WARRIOR" }
	roll(ns, env, "Aero", 7, 1, 10)
	local line = printedContaining(env, "raid rolled 7 of 10")
	check(line ~= nil, "Me Only prints it")
	check(line and line:find("Fay", 1, true) ~= nil, "landing on raid7")
	check(line and line:find(ns.GetClassColor("WARRIOR") .. "Fay", 1, true) ~= nil, "in the winner's class color")
	check(line and line:find(ns.GetClassColor("ROGUE") .. "Aero", 1, true) ~= nil, "and the roller's")
	checkEqual(0, #env.__state.chat, "and posts nothing")
end)

test("in a party a raid roll counts the player first, then party1 to party4", function()
	local ns, env = loadAddon()
	joinParty(env, { "Aero", "Bob", "Cid" })
	roll(ns, env, "Bob", 1, 1, 4)
	local function landedOn(name)
		for _, line in ipairs(env.__state.prints) do
			local plain = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
			if plain:find("lands on " .. name, 1, true) then
				return true
			end
		end
		return false
	end
	check(landedOn("Tester"), "1 is the player")
	roll(ns, env, "Bob", 3, 1, 4)
	check(landedOn("Bob"), "3 is party2")
end)

test("a roll that isn't a raid roll, or one while solo, names nobody", function()
	local ns, env = loadAddon()
	roll(ns, env, "Tester", 1, 1, 1)
	checkEqual(0, printCount(env, "raid rolled"), "solo, nothing")
	joinRaid(env, TEN_RAIDERS)
	roll(ns, env, "Aero", 7, 1, 100)
	roll(ns, env, "Aero", 7, 2, 10)
	roll(ns, env, "Aero", 7, 1, 9)
	roll(ns, env, "Stranger", 7, 1, 10)
	checkEqual(0, printCount(env, "raid rolled"), "a 1-100 roll, another range, or someone outside the group, nothing")
	ns.db.profile.raidRollWinner = false
	roll(ns, env, "Aero", 7, 1, 10)
	checkEqual(0, printCount(env, "raid rolled"), "and nothing with the feature off")
end)

test("Group Chat claims at once and posts once, unless an earlier roster place claimed it", function()
	local ns, env = loadAddon()
	local state = env.__state
	joinRaid(env, TEN_RAIDERS)
	ns.db.profile.raidRollOutput = ns.RAID_ROLL_OUTPUT_GROUP
	roll(ns, env, "Aero", 7, 1, 10)
	local claim = state.addonMessages and state.addonMessages[1]
	check(claim and claim.prefix == ns.ADDON_MESSAGE_PREFIX, "the claim goes out the moment the roll is read")
	checkEqual("RAIDROLL:1:aero:7:10", claim and claim.message, "carrying this player's roster place")
	checkEqual(0, #state.chat, "nothing is posted during the wait")
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(1, #state.chat, "raid1 posts after the wait")
	checkEqual("RAID", state.chat[1].channel, "to the raid")
	check(
		state.chat[1].message:find("Aero raid rolled 7 of 10, which lands on Fay", 1, true) ~= nil,
		"naming the winner"
	)
	checkEqual(0, printCount(env, "raid rolled"), "and prints nothing")

	-- Now the player sits third: raid1's claim arrives inside the wait, so nothing is posted.
	state.unitNames.raid1, state.unitNames.raid3 = "Bob", "Tester"
	state.chat = {}
	roll(ns, env, "Aero", 5, 1, 10)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:1:aero:5:10", "RAID", "Bob")
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(0, #state.chat, "a claim from an earlier place holds this one back")

	roll(ns, env, "Aero", 6, 1, 10)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:5:aero:6:10", "RAID", "Eve")
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(1, #state.chat, "a claim from a later place doesn't")

	state.chat = {}
	roll(ns, env, "Aero", 4, 1, 10)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:aero:4:10", "RAID", "Bob")
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(0, #state.chat, "an older GogoLoot's claim, with no place, holds it back too")
end)

-- Every computer has to send the same bytes for a name, or two claims for one roll never match and both post.
test("a raid roll claim carries a Russian or accented name byte for byte", function()
	local ns, env = loadAddon()
	local state = env.__state
	joinRaid(env, { "Дарья", "Bob" })
	ns.db.profile.raidRollOutput = ns.RAID_ROLL_OUTPUT_GROUP
	withLatin1Lowercase(env, function()
		checkEqual("Дарья", ns:NormalizePlayerName("Дарья"), "a Russian name is untouched")
		checkEqual("Éowyn", ns:NormalizePlayerName("Éowyn"), "so is an accented letter")
		checkEqual("bob", ns:NormalizePlayerName("Bob-OtherRealm"), "a plain name still loses its capital and realm")
		roll(ns, env, "Дарья", 3, 1, 3)
	end)
	local claim = state.addonMessages and state.addonMessages[1]
	checkEqual("RAIDROLL:1:Дарья:3:3", claim and claim.message, "and the claim holds the name unchanged")
end)

-- In a party every client counts itself first, so every claim says place 1 and the name decides.
test("in a party, an equal claim from a name sorting first holds the post back", function()
	local ns, env = loadAddon()
	local state = env.__state
	joinParty(env, { "Aero", "Zed" })
	ns.db.profile.raidRollOutput = ns.RAID_ROLL_OUTPUT_GROUP
	roll(ns, env, "Aero", 2, 1, 3)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:1:aero:2:3", "PARTY", "Aero")
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(0, #state.chat, "Aero sorts before Tester, so Tester stays quiet")
end)

test("in a party, an equal claim from a name sorting later doesn't", function()
	local ns, env = loadAddon()
	local state = env.__state
	joinParty(env, { "Aero", "Zed" })
	ns.db.profile.raidRollOutput = ns.RAID_ROLL_OUTPUT_GROUP
	roll(ns, env, "Aero", 3, 1, 3)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:1:aero:3:3", "PARTY", "Zed")
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(1, #state.chat, "Zed sorts after Tester, so Tester posts")
	checkEqual("PARTY", state.chat[1] and state.chat[1].channel, "to the party")
end)

-- A secret value (WoW Forever) can't be compared, so a secret claim is dropped before anything reads it.
test("a raid roll claim with a secret prefix or sender is ignored, never compared", function()
	local secretValues = {}
	local ns, env = loadAddon(nil, function(loadingEnv)
		loadingEnv.issecretvalue = function(value)
			return value ~= nil and secretValues[value] == true
		end
	end)
	local state = env.__state
	joinRaid(env, TEN_RAIDERS)
	ns.db.profile.raidRollOutput = ns.RAID_ROLL_OUTPUT_GROUP
	state.unitNames.raid1, state.unitNames.raid3 = "Bob", "Tester"

	secretValues[ns.ADDON_MESSAGE_PREFIX] = true
	roll(ns, env, "Aero", 5, 1, 10)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:1:aero:5:10", "RAID", "Bob")
	secretValues[ns.ADDON_MESSAGE_PREFIX] = nil
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(1, #state.chat, "a secret prefix doesn't hold the post back")

	state.chat = {}
	secretValues.Bob = true
	roll(ns, env, "Aero", 6, 1, 10)
	fire(ns, "CHAT_MSG_ADDON", ns.ADDON_MESSAGE_PREFIX, "RAIDROLL:1:aero:6:10", "RAID", "Bob")
	secretValues.Bob = nil
	Fake.advance(env, ns.RAID_ROLL_CLAIM_WAIT)
	checkEqual(1, #state.chat, "nor does a secret sender")
end)

test("Group Chat with Loot Announcements off prints instead", function()
	local ns, env = loadAddon()
	joinRaid(env, TEN_RAIDERS)
	ns.db.profile.raidRollOutput = ns.RAID_ROLL_OUTPUT_GROUP
	ns.db.profile.lootNotifications = false
	roll(ns, env, "Aero", 7, 1, 10)
	Fake.advance(env, 1)
	checkEqual(0, #env.__state.chat, "nothing is posted")
	check(printedContaining(env, "raid rolled 7 of 10") ~= nil, "and it prints")
end)

test("the posted raid roll fits one chat message with the longest names in every locale", function()
	local ns = loadAddon()
	local longName = string.rep("Щ", 12) .. " " .. string.rep("Щ", 12)
	for _, locale in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
		local body = io.open(ROOT .. "Locales/" .. locale .. ".lua"):read("*a")
		local template = body:match('L%["MESSAGE_RAID_ROLL"%]%s*=%s*"([^"]*)"')
		check(template ~= nil, locale .. " has the posted line")
		if template then
			local message = ns.TARGET_MARKER
				.. " "
				.. template:format(longName, 40, 40, longName)
				.. " // "
				.. ns.L["ADDON_SHORT_NAME"]
			check(#message <= ns.CHAT_MESSAGE_MAX_LENGTH, locale .. " fits")
		end
	end
end)

test("Raid Rolls follows the click rows, and its example follows the output and the toggle", function()
	local ns = loadAddon()
	local args = ns.BuildRollMacroOptions().args
	check(args.raidRollHeader.order > args.clickRow3.order, "the header follows the click rows")
	check(args.raidRollNote.order > args.raidRollHeader.order, "the note sits under it")
	local row = args.raidRollWinnerRow
	check(row.order > args.raidRollNote.order, "then the toggle")
	check(args.raidRollExample.order > row.order, "then the example")
	checkEqual(true, row.args.toggle.get(), "on by default")
	local control = row.args.control
	checkEqual(ns.RAID_ROLL_OUTPUT_SELF, control.get(), "Me Only by default")
	checkEqual(ns.L["CHANNEL_GROUP_CHAT"], control.values[ns.RAID_ROLL_OUTPUT_GROUP], "the other choice is Group Chat")

	local function exampleText()
		return args.raidRollExample.args.lines.args.cell1.name()
	end
	check(exampleText():find("lands on", 1, true) ~= nil, "the example shows the printed line")
	check(
		exampleText():find("|Hplayer", 1, true) == nil and exampleText():find("[Party]", 1, true) == nil,
		"not a sent one"
	)
	control.set(nil, ns.RAID_ROLL_OUTPUT_GROUP)
	check(
		exampleText():find("Fathom raid rolled 7 of 10, which lands on Katz", 1, true) ~= nil,
		"Group Chat shows the sent line"
	)
	ns.db.profile.lootNotifications = false
	check(exampleText():find("lands on", 1, true) ~= nil, "with Loot Announcements off the example still shows")
	check(exampleText():find("[Party]", 1, true) == nil, "as the printed line, since nothing is sent")
	ns.db.profile.lootNotifications = true
	check(exampleText():find("[Party]", 1, true) ~= nil, "and the sent line returns with them on")
	check(args.raidRollExample.hidden() == false, "shown while on")
	row.args.toggle.set(nil, false)
	check(args.raidRollExample.hidden() == true, "and leaves with the toggle")
end)

--------------------------------------------------------------------------------
-- Report
--------------------------------------------------------------------------------

print(("GogoLoot tests: %d passed, %d failed"):format(Suite.passed, Suite.failed))
for _, failure in ipairs(Suite.failures) do
	print("  FAIL " .. failure)
end
os.exit(Suite.failed == 0 and 0 or 1)
