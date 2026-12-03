--------------------------------------------------------------------------------
-- GogoLoot Options — Automated Roll Preview Tooltips
--------------------------------------------------------------------------------

local _, ns = ...
local L = ns.L
local Kit = ns.OptionsKit

--------------------------------------------------------------------------------
-- Options Table Builder
--------------------------------------------------------------------------------

---@return table
function ns.BuildTooltipRollPreviewOptions()
	local args = {
		description = Kit.Desc(L["TOOLTIP_ROLL_PREVIEW_DESCRIPTION"], 1),
		spacerAfterDesc = Kit.Spacer(2),
	}
	local order = ns.AddFeatureOffLine(args, 3, "autoGreed")
	args.tooltipRollPreview = ns.FeatureSwitch("tooltipRollPreview", order)

	return {
		type = "group",
		name = L["TAB_TOOLTIP_ROLL_PREVIEW"],
		args = args,
	}
end
