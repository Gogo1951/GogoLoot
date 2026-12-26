--------------------------------------------------------------------------------
-- GogoLoot Utilities
--------------------------------------------------------------------------------

local _, ns = ...

--------------------------------------------------------------------------------
-- API Compatibility Shims
--------------------------------------------------------------------------------

--[[
    Every API the engines genuinely differ on gets its one accessor here, so a
    client change is a one-line edit in one file rather than a hunt through the
    feature modules. Each picks by AVAILABILITY, never by truthy result: a
    `(modern call) or (legacy call)` chain silently falls through to the legacy
    read whenever the modern one legitimately returns false. Namespaced APIs
    every target client ships (C_Item, C_Container, C_AddOns) are called
    directly instead, with no legacy fallback.
]]

--[[
    The same error carries a different id on every flavor, and several ERR_*
    globals are unbound on 1.15.9, so message correlation matches on this
    client's ids, never on translated text.
]]
ns.GetGameMessageInfo = GetGameMessageInfo

--[[
    One walk of the message table, shared by the master-loot error correlation
    (Master-Looter-Distribution.lua), the trade-result watcher
    (Announcements-Trade.lua), and the Diagnostics Loot Method report, which
    passes both of those constant tables at once so the report costs one scan
    rather than one per table. `names` is any table keyed by constant name; the
    result maps this client's numeric id back to the name that resolved, and a
    constant this client doesn't carry simply never appears in it.

    The second return is how many messages the walk saw, which is the only thing
    that separates "this client resolved nothing" from "this client has no
    message table to resolve against" — a distinction the report has to draw.
]]
---@param names table
---@return table resolved
---@return number scannedCount
function ns:ResolveGameMessageIds(names)
	local resolved = {}
	if type(ns.GetGameMessageInfo) ~= "function" then
		return resolved, 0
	end

	local messageIndex = 1
	while true do
		local constantName = ns.GetGameMessageInfo(messageIndex)
		if not constantName then
			break
		end
		if names[constantName] then
			resolved[messageIndex] = constantName
		end
		messageIndex = messageIndex + 1
	end

	return resolved, messageIndex - 1
end

--[[
    Loot method and threshold: the engines differ per function, not per client.
    1.15.9 dropped the legacy GetLootMethod / SetLootMethod pair but kept
    GetLootThreshold / SetLootThreshold, so each resolves on its own, C_PartyInfo
    first, once at load; a client with neither leaves that accessor nil. The
    C_PartyInfo setter takes the numeric Enum.LootMethod value where the legacy
    one takes a string, and ns.SET_LOOT_METHOD_TAKES_ENUM records which won.
]]
ns.GetLootMethod = (C_PartyInfo and C_PartyInfo.GetLootMethod) or GetLootMethod
ns.GetLootThreshold = (C_PartyInfo and C_PartyInfo.GetLootThreshold) or GetLootThreshold
ns.SetLootMethod = (C_PartyInfo and C_PartyInfo.SetLootMethod) or SetLootMethod
ns.SetLootThreshold = (C_PartyInfo and C_PartyInfo.SetLootThreshold) or SetLootThreshold
ns.SET_LOOT_METHOD_TAKES_ENUM = C_PartyInfo ~= nil and C_PartyInfo.SetLootMethod ~= nil

---@return string|number|nil method
---@return number|nil masterLooterPartyIndex
---@return number|nil masterLooterRaidIndex
function ns:SafeCallLootMethod()
	if not ns.GetLootMethod then
		return nil
	end
	return ns.GetLootMethod()
end

-- WoW Forever runs the Retail engine, which dropped LOOT_SLOT_ITEM for Enum.LootSlotType.Item.
if Enum.LootSlotType then
	ns.LOOT_SLOT_TYPE_ITEM = Enum.LootSlotType.Item
else
	ns.LOOT_SLOT_TYPE_ITEM = LOOT_SLOT_ITEM
end

-- Classic Era and TBC Anniversary have only the legacy global, which returns the same table.
ns.GetItemStats = C_Item.GetItemStats or GetItemStats

-- An item's bag-family bit field; nil on a client with neither call.
ns.GetItemFamily = C_Item.GetItemFamily or GetItemFamily

--[[
    Whether the player has a keyring, its call picked once at load, C_ActionBar
    first. MoP Classic still defines KEYRING_CONTAINER but has no keyring.
]]
if not KEYRING_CONTAINER then
	ns.HasKeyring = function()
		return false
	end
elseif C_ActionBar and C_ActionBar.ShouldShowKeyring then
	ns.HasKeyring = function()
		return C_ActionBar.ShouldShowKeyring() and true or false
	end
elseif IsKeyRingEnabled then
	ns.HasKeyring = function()
		return IsKeyRingEnabled() and true or false
	end
else
	ns.HasKeyring = function()
		return false
	end
end

-- Adds a chat filter; nil on a client with neither the ChatFrameUtil table nor the legacy global.
ns.AddMessageEventFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter

--[[
    Runs callback(tooltip) after the game fills an item tooltip. The script
    decides: where the game's two item tooltips have OnTooltipSetItem, it is
    hooked on each. TooltipDataProcessor alone proves nothing, since TBC
    Anniversary and MoP Classic ship it while their tooltips still fire the
    script and never its post-call. WoW Forever dropped the script, so there
    the post-call is the hook.
]]
---@param callback function
---@return nil
function ns.HookItemTooltips(callback)
	local hooked = false
	for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
		if tooltip and tooltip.HookScript and tooltip.HasScript and tooltip:HasScript("OnTooltipSetItem") then
			tooltip:HookScript("OnTooltipSetItem", callback)
			hooked = true
		end
	end
	if hooked then
		return
	end
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, callback)
	end
end

-- WoW Forever can hand over a unit's identity as a secret in combat: it can't be compared or matched.
ns.IsSecretValue = issecretvalue or function()
	return false
end

--[[
    A skill line's current rank, found by its name in the player's language, or
    nil when it can't be read. Resolved once, here. WoW Forever has no
    skill-line API, and other add-ons put look-alike globals back there
    (Questie restores GetSkillLineInfo), so on Forever it is always nil, and a
    skill count that isn't a number reads as unknown on every client.
]]
local SkillLineRankByName = function()
	return nil
end
if ns.FLAVOR ~= "Camelot" and GetNumSkillLines and GetSkillLineInfo then
	SkillLineRankByName = function(skillName)
		local skillCount = GetNumSkillLines()
		if type(skillCount) ~= "number" then
			return nil
		end
		for skillIndex = 1, skillCount do
			local lineName, isHeader, _, rank = GetSkillLineInfo(skillIndex)
			if not isHeader and lineName == skillName then
				return rank
			end
		end
		return nil
	end
end

---@param skillName string|nil
---@return number|nil
function ns.GetSkillLineRankByName(skillName)
	if not skillName then
		return nil
	end
	return SkillLineRankByName(skillName)
end

--------------------------------------------------------------------------------
-- UI Colors
--------------------------------------------------------------------------------

local function HexToNormalizedRGB(hex)
	local r = tonumber(string.sub(hex, 1, 2), 16) / 255
	local g = tonumber(string.sub(hex, 3, 4), 16) / 255
	local b = tonumber(string.sub(hex, 5, 6), 16) / 255
	return r, g, b
end

ns.COLORS = {}
ns.COLORS_RGB = {}

for colorKey, hexValue in pairs(ns.PALETTE) do
	ns.COLORS[colorKey] = "|cff" .. hexValue
	local r, g, b = HexToNormalizedRGB(hexValue)
	ns.COLORS_RGB[colorKey] = { r = r, g = g, b = b }
end

---@param key string
---@return string
function ns.GetColor(key)
	return ns.COLORS[key] or ns.COLORS.TEXT
end

---@param key string
---@return number r
---@return number g
---@return number b
function ns.GetColorRGB(key)
	local rgb = ns.COLORS_RGB[key] or ns.COLORS_RGB.TEXT
	return rgb.r, rgb.g, rgb.b
end

---@param quality number
---@return string
function ns.GetQualityColor(quality)
	local hex = ns.QUALITY_COLORS[quality] or ns.QUALITY_COLORS[1]
	return "|cff" .. hex
end

---@param quality number
---@return number r
---@return number g
---@return number b
function ns.GetQualityColorRGB(quality)
	return HexToNormalizedRGB(ns.QUALITY_COLORS[quality] or ns.QUALITY_COLORS[1])
end

---@param classFile string|nil
---@return string|nil
function ns.GetClassColor(classFile)
	local hex = classFile and ns.CLASS_COLORS[classFile]
	return hex and "|cff" .. hex or nil
end

---@param key string
---@return string
function ns.GetMoneyColor(key)
	return "|cff" .. (ns.MONEY_PALETTE[key] or ns.PALETTE.TEXT)
end

local GetColorRGB = ns.GetColorRGB

--------------------------------------------------------------------------------
-- Auto Loot CVar
--------------------------------------------------------------------------------

---@return boolean
function ns:IsAutoLootCVarEnabled()
	return C_CVar.GetCVarBool("autoLootDefault")
end

--------------------------------------------------------------------------------
-- Tooltip Helpers
--------------------------------------------------------------------------------

---@param tooltip table
---@param text string
---@param colorKey string|nil
---@param wrap any
---@return nil
function ns:AddTooltipLine(tooltip, text, colorKey, wrap)
	local r, g, b = GetColorRGB(colorKey or "TEXT")
	tooltip:AddLine(text, r, g, b, wrap)
end

-- A row under a tooltip block's header sits one step in.
ns.TOOLTIP_INDENT = "  "

-- Every GogoLoot block on a tooltip opens with this header.
---@param tooltip table
---@param title string
---@return nil
function ns:AddTooltipHeader(tooltip, title)
	local titleR, titleG, titleB = GetColorRGB("TITLE")
	local mutedR, mutedG, mutedB = GetColorRGB("MUTED")
	tooltip:AddDoubleLine(title, ns.L["ADDON_SHORT_NAME"], titleR, titleG, titleB, mutedR, mutedG, mutedB)
end

--------------------------------------------------------------------------------
-- Name / Text Helpers
--------------------------------------------------------------------------------

local captionMeasure

-- GameFontNormal, a button's caption font, differs only in color, so this measures button captions too.
---@param caption string
---@return number
function ns.MeasureCaptionPixels(caption)
	if not captionMeasure then
		local measureFrame = CreateFrame("Frame")
		measureFrame:Hide()
		captionMeasure = measureFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	end
	captionMeasure:SetText(caption)
	return captionMeasure:GetStringWidth()
end

---@param number number
---@return string
function ns:FormatCommaNumber(number)
	return (tostring(number):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

--[[
    Every amount of money GogoLoot writes: "7c", "1s", "12s 09c", "1g",
    "5g 00s 07c", "1,123g". The largest coin comes first with no leading zero,
    a whole amount of one coin stands alone, and otherwise every coin below the
    first follows in two digits. The letters are the client's own. Plain by
    default, for sent chat; a print colors the letters, and a toast its numbers
    too.
]]
---@param copper number
---@param colorLetters boolean|nil
---@param numberColorKey string|nil # a palette key
---@return string
function ns.FormatMoney(copper, colorLetters, numberColorKey)
	local coins = {
		{
			amount = math.floor(copper / ns.COPPER_PER_GOLD),
			symbol = GOLD_AMOUNT_SYMBOL,
			colorKey = "GOLD",
		},
		{
			amount = math.floor((copper % ns.COPPER_PER_GOLD) / ns.COPPER_PER_SILVER),
			symbol = SILVER_AMOUNT_SYMBOL,
			colorKey = "SILVER",
		},
		{ amount = copper % ns.COPPER_PER_SILVER, symbol = COPPER_AMOUNT_SYMBOL, colorKey = "COPPER" },
	}

	-- No money at all reads as copper: "0c".
	local first, filled = #coins, 0
	for index = #coins, 1, -1 do
		if coins[index].amount > 0 then
			first = index
			filled = filled + 1
		end
	end
	local last = filled > 1 and #coins or first

	local parts = {}
	for index = first, last do
		local coin = coins[index]
		local digits = index == first and ns:FormatCommaNumber(coin.amount) or string.format("%02d", coin.amount)
		local symbol = coin.symbol
		if numberColorKey then
			digits = ns.GetColor(numberColorKey) .. digits .. "|r"
		end
		if colorLetters then
			symbol = ns.GetMoneyColor(coin.colorKey) .. symbol .. "|r"
		end
		parts[#parts + 1] = digits .. symbol
	end
	return table.concat(parts, " ")
end

--[[
    Cross-realm members read "Name-Realm" in some APIs (GetMasterLootCandidate)
    and "Name" in others (UnitName), so every name comparison goes through
    ns:NormalizePlayerName. A WoW Forever name has no dash and passes whole.
]]
local function StripRealmSuffix(fullName)
	if not fullName then
		return nil
	end
	local dashPosition = string.find(fullName, "-")
	if dashPosition then
		return string.sub(fullName, 1, dashPosition - 1)
	end
	return fullName
end

--[[
    Lowercases A to Z only, for matching names and other text. string.lower can
    change the first byte of a Cyrillic, Korean or accented letter on some
    computers, so both sides of a comparison go through here.
]]
---@param text string
---@return string
function ns.LowerAtoZ(text)
	return (string.gsub(text, "[A-Z]", string.lower))
end

-- The result is sent to other players (a raid roll's claim), so it must be the same bytes on every computer.
---@param playerName string
---@return string|nil
function ns:NormalizePlayerName(playerName)
	if not playerName or playerName == "" then
		return nil
	end
	return ns.LowerAtoZ(StripRealmSuffix(playerName))
end

-- nil once the roster no longer holds them.
---@param playerName string|nil
---@return string|nil
function ns:GetGroupMemberClassColor(playerName)
	local wantedName = ns:NormalizePlayerName(playerName)
	if not wantedName then
		return nil
	end
	local unitPrefix = IsInRaid() and "raid" or "party"
	for memberIndex = 1, GetNumGroupMembers() do
		local unitIdentifier = unitPrefix .. memberIndex
		if ns:GetLowercaseUnitName(unitIdentifier) == wantedName then
			local _, classFile = UnitClass(unitIdentifier)
			return ns.GetClassColor(classFile)
		end
	end
	return nil
end

--[[
    A unit's name as GogoLoot knows the player: the bare character name, or on
    WoW Forever the whole "First Last" name. Forever's UnitName returns the last
    name where other flavors return the realm ("Aero", "Bramblefoot", the
    player included), while the loot window's candidates and chat authors read
    "Aero Bramblefoot". Rejoining the two is what lets a destination picked
    from the group roster match the loot window.

    A name that reads secret is unknown (nil), as every caller already treats a
    unit with no name: the roster's names all pass through here.
]]
---@param unitIdentifier string
---@return string|nil
function ns:GetCleanUnitName(unitIdentifier)
	local name, realm = UnitName(unitIdentifier)
	if ns.IsSecretValue(name) or ns.IsSecretValue(realm) then
		return nil
	end
	if ns.FLAVOR == "Camelot" and name and realm and realm ~= "" then
		return name .. " " .. realm
	end
	return StripRealmSuffix(name)
end

---@param unitIdentifier string
---@return string|nil
function ns:GetLowercaseUnitName(unitIdentifier)
	return self:NormalizePlayerName(self:GetCleanUnitName(unitIdentifier))
end

--[[
    ASCII only. string.upper works on bytes, and under a UTF-8 locale it maps
    a byte over 127 as a Latin-1 letter: the first byte of a Hangul or Chinese
    name (0xEA "ê") becomes 0xCA, which is no longer UTF-8, and the client then
    refuses the whole chat message. [a-z] is a byte range, unlike %l, which
    follows the locale too. Issue #180.
]]
---@param text string
---@return string
function ns:CapitalizeFirstLetter(text)
	if not text or text == "" then
		return text
	end
	return (string.gsub(text, "^[a-z]", string.upper))
end

--[[
    How a player name is written in anything sent to chat: the bare character
    name, realm stripped. Names are stored and compared realm-stripped and
    lowercased, which is right for matching but loses the original casing, so
    this restores the leading capital of each word (a WoW Forever name has two)
    without touching the rest.

    Names go out without the realm: "Name-Realm" is noise in a same-realm
    group, which is nearly all of them. The cost is that two cross-realm
    players sharing a first name read identically in chat; the candidate
    matching still tells them apart, only the message does not.

    Nothing here decorates the name. Chat escapes color codes into literal
    text, so how it renders is the receiving client's business.
]]
---@param playerName string
---@return string
function ns:FormatPlayerName(playerName)
	if not playerName or playerName == "" then
		return ""
	end
	local baseName = string.match(playerName, "^([^%-]+)") or playerName
	-- Split on a plain space: on some computers %S breaks a word at the second byte of "à".
	return (string.gsub(baseName, "[^ ]+", function(word)
		return ns:CapitalizeFirstLetter(word)
	end))
end

---@param itemLink string
---@return table|nil
function ns:ParseItemLink(itemLink)
	if not itemLink then
		return nil
	end
	local itemIdentifier, itemName = string.match(itemLink, "item:(%d+).-%[([^%]]+)%]")
	if not itemIdentifier then
		return nil
	end
	return {
		itemIdentifier = tonumber(itemIdentifier),
		itemName = itemName,
	}
end

---@param itemIdentifierOrLink number|string
---@return table|nil
function ns:SafeGetItemInfo(itemIdentifierOrLink)
	if not itemIdentifierOrLink then
		return nil
	end
	local itemName, itemLink, itemQuality, _, requiredLevel, _, _, _, equipLocation, _, _, classId, subclassId, bindType =
		C_Item.GetItemInfo(itemIdentifierOrLink)
	if not itemName then
		return nil
	end

	return {
		name = itemName,
		link = itemLink,
		quality = itemQuality,
		requiredLevel = requiredLevel,
		equipLocation = equipLocation,
		classId = classId,
		subclassId = subclassId,
		bindType = bindType,
	}
end

--[[
    Verified on 1.15.9: C_PartyInfo.GetLootMethod returns the legacy global's
    shape, the party index is 0 when the player is master looter, and the
    method is an Enum.LootMethod number (a string only from the legacy global).
]]
---@return boolean
function ns:AreWeMasterLooter()
	local method, masterLooterPartyIndex = ns:SafeCallLootMethod()
	if method == nil then
		return false
	end
	local isMasterLoot = method == "master" or method == Enum.LootMethod.Masterlooter
	return isMasterLoot and masterLooterPartyIndex == 0
end

-- Absolute: no Item Overrides entry can opt one of these back in.
---@param itemInformation table
---@return boolean
function ns:IsNeverAutomatedItem(itemInformation)
	if not itemInformation then
		return true
	end

	if itemInformation.quality == 5 then
		return true
	end
	if itemInformation.classId == ns.ITEM_CLASS_RECIPE then
		return true
	end
	if
		itemInformation.classId == ns.ITEM_CLASS_MISCELLANEOUS
		and (
			itemInformation.subclassId == ns.ITEM_SUBCLASS_COMPANION_PET
			or itemInformation.subclassId == ns.ITEM_SUBCLASS_MOUNT
		)
	then
		return true
	end

	return false
end

--[[
    Quest-class items are skipped by every path that picks items on its own,
    the roll threshold and master-loot distribution, but NOT by Item
    Overrides, which is an explicit per-item instruction from the player.

    That distinction is load-bearing rather than theoretical. The AQ and ZG
    war-effort tokens all report classId 12 with an ordinary bind type: scarabs
    (20858-20865), AQ20 idols (20866-20873), AQ40 idols (20874-20882), ZG coins
    (19698-19706), ZG bijous (19707-19715) and Wartorn scraps (22373-22376).
    Run this test ahead of the list and every one of those default entries
    becomes unreachable: correct ids, correct saved action, and no roll.
]]
---@param itemInformation table
---@return boolean
function ns:IsQuestClassItem(itemInformation)
	if not itemInformation then
		return true
	end
	return itemInformation.classId == ns.ITEM_CLASS_QUEST or itemInformation.bindType == ns.BIND_QUEST_ITEM
end

--------------------------------------------------------------------------------
-- The Loot Window
--------------------------------------------------------------------------------

--[[
    ElvUI and Tukui each replace the game's loot window with their own
    (ns.LOOT_WINDOW_REPLACEMENTS), and unregister LootFrame's events so the
    game's never opens. Each is created only while that UI's loot module is
    on, so whichever exists IS the loot window: the one Speedy Loot hides and
    shows, and the one Automated Opening waits on. Both are made after
    GogoLoot loads (ElvUI and Tukui build their modules at login), so this is
    asked at loot time, never cached at load. With Tukui's loot module off it
    only reskins LootFrame, which then stays the window.
]]
---@return table|nil
function ns.GetLootWindow()
	for _, frameName in ipairs(ns.LOOT_WINDOW_REPLACEMENTS) do
		local frame = _G[frameName]
		if frame then
			return frame
		end
	end
	return LootFrame
end

---@return boolean
function ns.IsLootWindowShown()
	local frame = ns.GetLootWindow()
	return frame ~= nil and frame:IsShown() and true or false
end

--------------------------------------------------------------------------------
-- Class
--------------------------------------------------------------------------------

---@return boolean
function ns.IsPlayerRogue()
	local _, classFile = UnitClass("player")
	return classFile == "ROGUE"
end

---@param scope string
---@return boolean
function ns.LockboxScopeAllows(scope)
	return scope ~= "ROGUES" or ns.IsPlayerRogue()
end
