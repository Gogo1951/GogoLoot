--------------------------------------------------------------------------------
-- GogoLoot Lockbox Tooltips
--------------------------------------------------------------------------------

--[[
    Adds the Lockpicking skill a locked container needs to its tooltip, and for
    a Rogue colors it by whether their skill is high enough. It answers the
    question the bag raises on its own: why is this box still sitting there, and
    what does it take to open it.

    Read-only: nothing here casts, sends chat or writes state.
]]
local _, ns = ...
local L = ns.L
local GetColor = ns.GetColor

--------------------------------------------------------------------------------
-- Player Lockpicking Skill
--------------------------------------------------------------------------------

--[[
    The skill list shows skill-line names, so the rank is found by the skill
    line's own name, looked up from its ID. The Lockpicking spell's name is a
    different record and differs from it in some locales (esMX: "Forzar
    cerraduras" against "Ganzúa"), so it never stands in. The name only finds a
    rank on a client with a skill-line API; WoW Forever has none, so there the
    rank is always unknown, but the name still captions the tooltip block. MoP
    Classic has no Lockpicking skill line at all (Cataclysm retired it), so its
    data carries no ID and the name stays nil, which adds no tooltip block.

    THE TRAP: the tooltip is not a source for this name. Reading it off the
    tooltip's own "Requires Lockpicking (225)" line is circular: on a client that
    doesn't print that line, the name is never learned, the rank is always nil,
    and the requirement stays neutral white instead of green or red.
]]
local lockpickingSkillName

---@return string|nil
function ns.GetLockpickingSkillName()
	local skillLineIdentifier = ns.SKILL_LINE_IDS.LOCKPICKING
	if not lockpickingSkillName and skillLineIdentifier then
		lockpickingSkillName = C_TradeSkillUI.GetTradeSkillDisplayName(skillLineIdentifier)
	end
	return lockpickingSkillName
end

-- Nil when unreadable (non-Rogue, untrained, skill line not named yet, WoW Forever); callers color neutrally.
---@return number|nil
function ns.GetPlayerLockpickingSkill()
	return ns.GetSkillLineRankByName(ns.GetLockpickingSkillName())
end

--------------------------------------------------------------------------------
-- Tooltip Line
--------------------------------------------------------------------------------

--[[
    The client may print its own requirement line on some builds, and repeating
    it would be noise, so the pattern behind ITEM_MIN_SKILL decides which of the
    two shapes below to add. Matching the format rather than the skill's name
    keeps it precise: other add-ons print lines that name Lockpicking without
    stating a requirement, and a name match would read those as the client's.
]]
local requirementPattern = ns.BuildFormatPattern(ITEM_MIN_SKILL)

-- Built once per line index and side: a hovered tooltip re-runs the scan every frame.
local lineNamesByTooltip = {}

---@param tooltipName string
---@param side string "Left" or "Right"
---@param lineIndex number
---@return string
local function LineName(tooltipName, side, lineIndex)
	local key = tooltipName .. side
	local names = lineNamesByTooltip[key]
	if not names then
		names = {}
		lineNamesByTooltip[key] = names
	end
	local name = names[lineIndex]
	if not name then
		name = tooltipName .. "Text" .. side .. lineIndex
		names[lineIndex] = name
	end
	return name
end

--[[
    Our header is the skill's name on the left and the Short Name on its right
    (matched as a substring, in case a color escape wraps it). The right side
    alone isn't enough: every GogoLoot block's header carries the Short Name.
]]
---@param tooltip table
---@param skillName string
---@return boolean hasOurBlock
---@return boolean statesRequirement
local function ScanTooltipLines(tooltip, skillName)
	local tooltipName = tooltip:GetName()
	if not tooltipName then
		return false, false
	end
	local shortName = L["ADDON_SHORT_NAME"]
	local statesRequirement = false
	for lineIndex = 1, tooltip:NumLines() do
		local line = _G[LineName(tooltipName, "Left", lineIndex)]
		local text = line and line:GetText()
		if text == skillName then
			local right = _G[LineName(tooltipName, "Right", lineIndex)]
			local rightText = right and right:GetText()
			if type(rightText) == "string" and string.find(rightText, shortName, 1, true) then
				return true, statesRequirement
			end
		end
		if type(text) == "string" and requirementPattern and string.match(text, requirementPattern) then
			statesRequirement = true
		end
	end
	return false, statesRequirement
end

local function LockboxTooltipsEnabled()
	return ns.db ~= nil and ns.db.profile.lockboxTooltips and ns.LockboxScopeAllows(ns.db.profile.lockboxTooltipsScope)
end

local function AddLockboxLine(tooltip, itemIdentifier)
	if not LockboxTooltipsEnabled() then
		return
	end
	local requiredSkill = itemIdentifier and ns.LOCKBOX_SKILL_LEVELS[itemIdentifier]
	if not requiredSkill then
		return
	end
	local skillName = ns.GetLockpickingSkillName()
	if not skillName then
		return
	end
	-- A tooltip can be re-processed without being cleared; our header marks the block as added.
	local hasOurBlock, statesRequirement = ScanTooltipLines(tooltip, skillName)
	if hasOurBlock then
		return
	end

	local skill = ns.IsPlayerRogue() and ns.GetPlayerLockpickingSkill() or nil

	--[[
        Two shapes, never both. When the client already states the requirement,
        repeating it is noise, so the block adds the one thing the client won't:
        the player's own rank, colored by whether it clears the box. When the
        client says nothing, the requirement itself is the useful line.
    ]]
	local label, value, color
	if statesRequirement then
		if not skill then
			return
		end
		label, value = L["LOCKBOXES_TOOLTIP_YOUR_SKILL_RANK"]:format(skillName), skill
		color = skill >= requiredSkill and GetColor("ON") or GetColor("OFF")
	else
		label, value = ITEM_REQ_SKILL:format(skillName), requiredSkill
		color = GetColor("BODY")
		if skill then
			color = skill >= requiredSkill and GetColor("ON") or GetColor("OFF")
		end
	end

	tooltip:AddLine(" ")
	ns:AddTooltipHeader(tooltip, skillName)
	tooltip:AddDoubleLine(ns.TOOLTIP_INDENT .. color .. label .. "|r", color .. value .. "|r")
	tooltip:Show()
end

--------------------------------------------------------------------------------
-- Hook
--------------------------------------------------------------------------------

--[[
    THE BLOCK GOES LAST BY BEING LATE IN THE FRAME, NEVER BY BEING LATE TO IT.

    Where the block lands in a tooltip is decided by two things:

      - WHEN in the build it adds. A SetBagItem post-hook is about as late as a
        synchronous add can be: the client's lines are set, and every add-on that
        adds to the item tooltip while it is built has had its say.
      - WHERE it sits among other SetBagItem post-hooks, which run in the order
        they were registered. Hooking at PLAYER_LOGIN rather than while this file
        loads puts it behind every add-on that hooked while loading.

    A THIRD OPTION IS DELIBERATELY REJECTED. Deferring the add to the next frame
    with C_Timer.After(0) does put the block under everything, and it FLICKERS
    BADLY: a hovered bag button re-runs SetBagItem every frame, so the tooltip is
    rebuilt without the block, gets it a frame later, loses it again, and strobes
    for as long as the cursor rests on the item. Do not reintroduce it in any
    form that adds lines outside the build itself.

    So this is best effort by design: an add-on that hooks later, or rebuilds the
    tooltip on its own schedule, can still land below it. A row out of place
    beats a tooltip that strobes.

    SetBagItem is hooked unguarded: a widget method on every client GogoLoot
    ships for, firing for the carried bags and the bank's bags. The bank's own
    slots show through SetInventoryItem on clients where the bank is container
    -1; that is hooked too, and only a bank slot can hold a lockbox there. The
    block also goes wherever else a lockbox is weighed before it reaches the
    bags: the loot window (SetLootItem), both sides of the trade window
    (SetTradePlayerItem, SetTradeTargetItem), and a link clicked in chat
    (ItemRefTooltip's SetHyperlink). Those are hooked only where the client has
    them, each through the item link the slot holds.
]]
local hookInstalled = false

---@param itemLink string|nil
---@return number|nil
local function LinkItemIdentifier(itemLink)
	return itemLink and tonumber(string.match(itemLink, "item:(%d+)")) or nil
end

local LINK_HOOKS = {
	{ tooltip = "GameTooltip", method = "SetLootItem", link = GetLootSlotLink },
	{ tooltip = "GameTooltip", method = "SetTradePlayerItem", link = GetTradePlayerItemLink },
	{ tooltip = "GameTooltip", method = "SetTradeTargetItem", link = GetTradeTargetItemLink },
	{
		tooltip = "ItemRefTooltip",
		method = "SetHyperlink",
		link = function(itemLink)
			return itemLink
		end,
	},
}

local function OnPlayerLogin()
	if hookInstalled then
		return
	end
	hookInstalled = true
	hooksecurefunc(GameTooltip, "SetBagItem", function(tooltip, bagIndex, slotIndex)
		AddLockboxLine(tooltip, C_Container.GetContainerItemID(bagIndex, slotIndex))
	end)
	if GameTooltip.SetInventoryItem then
		hooksecurefunc(GameTooltip, "SetInventoryItem", function(tooltip, unitIdentifier, slotIndex)
			AddLockboxLine(tooltip, LinkItemIdentifier(GetInventoryItemLink(unitIdentifier, slotIndex)))
		end)
	end
	for _, hook in ipairs(LINK_HOOKS) do
		local tooltipFrame = _G[hook.tooltip]
		if tooltipFrame and tooltipFrame[hook.method] and hook.link then
			hooksecurefunc(tooltipFrame, hook.method, function(tooltip, argument)
				AddLockboxLine(tooltip, LinkItemIdentifier(hook.link(argument)))
			end)
		end
	end
end

ns:RegisterModuleEvent("PLAYER_LOGIN", OnPlayerLogin)
