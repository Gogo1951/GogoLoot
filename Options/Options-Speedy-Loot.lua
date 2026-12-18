--------------------------------------------------------------------------------
-- GogoLoot Options — Speedy Loot
--------------------------------------------------------------------------------

-- One switch, but a panel like every other feature, so the tree reads in the Features section's order.
local _, ns = ...
local L = ns.L
local Kit = ns.OptionsKit

local function SpeedyLootOff()
	return not ns.db.global.speedyLoot
end

-- The line Speedy Loot prints when bags fill mid-loot, with the client's own reason.
local function LeftBehindExample()
	return ns.OptionsPrintedLine(L["MESSAGE_LOOT_LEFT_ON_CORPSE"]:format(ERR_INV_FULL))
end

--------------------------------------------------------------------------------
-- Options Table Builder
--------------------------------------------------------------------------------

---@return table
function ns.BuildSpeedyLootOptions()
	return {
		type = "group",
		name = L["TAB_SPEEDY_LOOT"],
		args = {
			description = Kit.Desc(L["SPEEDY_LOOT_DESCRIPTION"], 1),
			spacerAfterDesc = Kit.Spacer(2),
			speedyLoot = ns.FeatureSwitch("speedyLoot", 3),
			speedyLootExampleRow = Kit.Example(4, SpeedyLootOff, LeftBehindExample),
		},
	}
end
