local _, ns = ...

-- { statKey }
ns.CHARACTER_RULE_STAT_KEYS = {
	"STRENGTH",
	"AGILITY",
	"STAMINA",
	"INTELLECT",
	"SPIRIT",
	"SPELL_POWER",
	"HEALING_POWER",
	"ATTACK_POWER",
	"CRIT",
	"HIT",
	"MP5",
}

-- { [spellId] = { statKey, ... } }
ns.CHARACTER_RULE_EQUIP_SPELLS = {}

--[[
How We Got the Data

Last Validated
	2026-12-18, wago.tools, WoW Forever 1.60.1.71542

Notes
	- The stat keys Character Rules offers on this client, from ns.CHARACTER_RULE_STATS (Data/Data.lua); Features/Character-Rule-Stats.lua drops the rest, and any section left empty, at load.
	- Every key: this client's items carry their secondary stats as item stats GetItemStats reports.
	- CHARACTER_RULE_EQUIP_SPELLS is empty on purpose: this client reports every secondary stat through GetItemStats, so no "Equip:" line needs matching.
	- Rechecked against this client's tables at build 1.60.1.71542: ItemSparse carries hit (stat 31) on 191 items, crit (32) on 536, attack power (38) on 285, healing (41) on 396, mana per 5 (43) on 244 and spell power (45) on 1,078.

SQL (CMaNGOS)
	TODO: Add SQL Query

Wowhead
	None.

wago.tools
	https://wago.tools/db2/ItemSparse?build=1.60.1.71542

QuestieDB
	None.
]]
