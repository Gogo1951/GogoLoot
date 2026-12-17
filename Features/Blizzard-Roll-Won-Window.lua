--------------------------------------------------------------------------------
-- GogoLoot Blizzard Roll Won Window
--------------------------------------------------------------------------------
local _, ns = ...

--[[
    The game's own loot pop-ups that repeat what the toasts already say. Each
    has its own switch in Loot Toasts, off by default; with Enable Loot Toasts
    on and a switch off, GogoLoot unregisters that pop-up's events from the
    frame that draws it, and registers them back with either changed.

      Roll Winner Window   AlertFrame, LOOT_ITEM_ROLL_WON: the "You Won" window,
                           the roll type and winning roll on it.
      Loot Received Window AlertFrame, SHOW_LOOT_TOAST and its kin: the
                           "You Received" window for items, money and currency
                           (honor rides the same event, so it goes with them),
                           the upgraded and legendary item windows, and the
                           PvP reward ones.
      Boss Loot Banner     BossBanner, ENCOUNTER_LOOT_RECEIVED: the rows of
                           items and who got each under a boss kill's banner.
                           BOSS_KILL stays, so the "boss defeated" banner plays.

    WoW Forever loads all three (Gethe/wow-ui-source, forever branch:
    Mainline/AlertFrames.lua and BossBannerToast.lua, AllowLoadGameType
    mainline, which Forever's camelot game type falls under). The Classic
    clients' AlertFrame registers none of these events and they don't load
    BossBanner, so there is nothing to mute there and no option either.

    Only these events: AlertFrame's achievement and other alerts stay, and other
    add-ons' own registrations (Memento's screenshots) are untouched. Neither
    frame is protected, so flipping their events taints nothing, in combat or
    out. Whether each event was listened for is read once, before GogoLoot
    first touches it, so an event a client never listened for is never added.
]]
-- option: its row in Loot Toasts; label: its strings (_ENABLE, _DESCRIPTION, _MENU).
local SPLASHES = {
	{
		key = "rollWon",
		frame = "AlertFrame",
		setting = "lootToastBlizzardRollWon",
		option = "blizzardRollWonToggle",
		label = "LOOT_TOASTS_BLIZZARD_ROLL_WON",
		events = { "LOOT_ITEM_ROLL_WON" },
	},
	{
		key = "lootReceived",
		frame = "AlertFrame",
		setting = "lootToastBlizzardLootReceived",
		option = "blizzardLootReceivedToggle",
		label = "LOOT_TOASTS_BLIZZARD_LOOT_RECEIVED",
		events = {
			"SHOW_LOOT_TOAST",
			"SHOW_LOOT_TOAST_UPGRADE",
			"SHOW_LOOT_TOAST_LEGENDARY_LOOTED",
			"SHOW_PVP_FACTION_LOOT_TOAST",
			"SHOW_RATED_PVP_REWARD_TOAST",
		},
	},
	{
		key = "bossLoot",
		frame = "BossBanner",
		setting = "lootToastBlizzardBossLoot",
		option = "blizzardBossLootToggle",
		label = "LOOT_TOASTS_BLIZZARD_BOSS_LOOT",
		events = { "ENCOUNTER_LOOT_RECEIVED" },
	},
}
ns.BLIZZARD_LOOT_SPLASHES = SPLASHES

local SPLASH_BY_KEY = {}
for _, splash in ipairs(SPLASHES) do
	SPLASH_BY_KEY[splash.key] = splash
end

-- frame name -> event -> whether the game's frame listened before GogoLoot touched it
local listened = {}

---@param frameName string
---@param event string
---@return boolean
local function Listened(frameName, event)
	local byEvent = listened[frameName]
	if not byEvent then
		local frame = _G[frameName]
		if not frame or not frame.IsEventRegistered then
			return false
		end
		byEvent = {}
		listened[frameName] = byEvent
	end
	if byEvent[event] == nil then
		byEvent[event] = _G[frameName]:IsEventRegistered(event) and true or false
	end
	return byEvent[event]
end

---@param key string
---@return boolean # whether this client puts up that pop-up at all
function ns.HasBlizzardLootSplash(key)
	local splash = SPLASH_BY_KEY[key]
	if not splash then
		return false
	end
	local any = false
	-- Every event is read, so each records whether it listened before GogoLoot touches any.
	for _, event in ipairs(splash.events) do
		if Listened(splash.frame, event) then
			any = true
		end
	end
	return any
end

---@return boolean # whether this client puts up any of the game's loot pop-ups
function ns.HasBlizzardLootSplashes()
	local any = false
	for _, splash in ipairs(SPLASHES) do
		if ns.HasBlizzardLootSplash(splash.key) then
			any = true
		end
	end
	return any
end

---@return boolean # whether this client's AlertFrame puts up a window for a roll won
function ns.HasBlizzardRollWonWindow()
	return ns.HasBlizzardLootSplash("rollWon")
end

---@param key string
---@return boolean # whether the pop-up is muted right now
function ns.IsBlizzardLootSplashMuted(key)
	local splash = SPLASH_BY_KEY[key]
	local profile = ns.db and ns.db.profile
	if not splash or not profile then
		return false
	end
	return profile.lootToasts and not profile[splash.setting] and true or false
end

---@return nil
function ns.SyncBlizzardRollWonWindow()
	if not ns.db then
		return
	end
	for _, splash in ipairs(SPLASHES) do
		if ns.HasBlizzardLootSplash(splash.key) then
			local frame = _G[splash.frame]
			local show = not ns.IsBlizzardLootSplashMuted(splash.key)
			for _, event in ipairs(splash.events) do
				if Listened(splash.frame, event) then
					if show then
						frame:RegisterEvent(event)
					else
						frame:UnregisterEvent(event)
					end
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local function OnPlayerEnteringWorld()
	ns.SyncBlizzardRollWonWindow()
end

ns:RegisterModuleEvent("PLAYER_ENTERING_WORLD", OnPlayerEnteringWorld)
