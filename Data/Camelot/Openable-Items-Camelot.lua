local _, ns = ...

-- { [itemId] = defaultAction }
ns.OPENABLE_ITEMS = {
	[10456] = ns.OPENING_OPEN, -- A Bulging Coin Purse
	[15902] = ns.OPENING_OPEN, -- A Crazy Grab Bag
	[11883] = ns.OPENING_OPEN, -- A Dingy Fanny Pack
	[5335] = ns.OPENING_OPEN, -- A Sack of Coins
	[6755] = ns.OPENING_OPEN, -- A Small Container of Gems
	[11107] = ns.OPENING_OPEN, -- A Small Pack
	[286210] = ns.OPENING_OPEN, -- A Winter Veil Gift
	[21509] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21510] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21511] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21512] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21513] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[22152] = ns.OPENING_OPEN, -- Anthion's Pouch
	[20231] = ns.OPENING_OPEN, -- Arathor Advanced Care Package
	[20233] = ns.OPENING_OPEN, -- Arathor Basic Care Package
	[20236] = ns.OPENING_OPEN, -- Arathor Standard Care Package
	[277534] = ns.OPENING_OPEN, -- Arena Spoils
	[11955] = ns.OPENING_OPEN, -- Bag of Empty Ooze Containers
	[20603] = ns.OPENING_OPEN, -- Bag of Spoils
	[6356] = ns.OPENING_OPEN, -- Battered Chest
	[16882] = ns.OPENING_UNLOCKED, -- Battered Junkbox
	[243299] = ns.OPENING_OPEN, -- Big Bag o' Gold
	[7973] = ns.OPENING_OPEN, -- Big-mouth Clam
	[6646] = ns.OPENING_OPEN, -- Bloated Albacore
	[6643] = ns.OPENING_OPEN, -- Bloated Brilliant Smallfish
	[6647] = ns.OPENING_OPEN, -- Bloated Bristle Whisker Catfish
	[21163] = ns.OPENING_OPEN, -- Bloated Firefin Snapper
	[21243] = ns.OPENING_OPEN, -- Bloated Glossy Mightfish
	[6644] = ns.OPENING_OPEN, -- Bloated Mackerel
	[8366] = ns.OPENING_OPEN, -- Bloated Mithril Head Trout
	[6645] = ns.OPENING_OPEN, -- Bloated Mud Snapper
	[21162] = ns.OPENING_OPEN, -- Bloated Oily Blackmouth
	[13881] = ns.OPENING_OPEN, -- Bloated Redgill
	[21164] = ns.OPENING_OPEN, -- Bloated Rockscale Cod
	[13891] = ns.OPENING_OPEN, -- Bloated Whitescale Salmon
	[17962] = ns.OPENING_IGNORE_RAID, -- Blue Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[21812] = ns.OPENING_OPEN, -- Box of Chocolates
	[10695] = ns.OPENING_OPEN, -- Box of Empty Vials
	[9541] = ns.OPENING_OPEN, -- Box of Goodies
	[9539] = ns.OPENING_OPEN, -- Box of Rations
	[9540] = ns.OPENING_OPEN, -- Box of Spells
	[6827] = ns.OPENING_OPEN, -- Box of Supplies
	[8502] = ns.OPENING_OPEN, -- Bronze Lotterybox
	[22746] = ns.OPENING_OPEN, -- Buccaneer's Uniform
	[16783] = ns.OPENING_OPEN, -- Bundle of Reports
	[277651] = ns.OPENING_OPEN, -- Bundle of Scrolls
	[270257] = ns.OPENING_OPEN, -- Captain Sander's Locker
	[21191] = ns.OPENING_OPEN, -- Carefully Wrapped Present
	[11887] = ns.OPENING_OPEN, -- Cenarion Circle Cache
	[20602] = ns.OPENING_OPEN, -- Chest of Spoils
	[284583] = ns.OPENING_OPEN, -- Coin Pouch
	[284584] = ns.OPENING_OPEN, -- Coin Pouch
	[284585] = ns.OPENING_OPEN, -- Coin Pouch
	[284586] = ns.OPENING_OPEN, -- Coin Pouch
	[21528] = ns.OPENING_OPEN, -- Colossal Bag of Loot
	[20808] = ns.OPENING_OPEN, -- Combat Assignment
	[15103] = ns.OPENING_OPEN, -- Corrupt Tested Sample
	[5738] = ns.OPENING_OPEN, -- Covert Ops Pack
	[9265] = ns.OPENING_IGNORE_UNIQUE, -- Cuergo's Hidden Treasure (unique: Cuergo's Gold)
	[23022] = ns.OPENING_OPEN, -- Curmudgeon's Payoff
	[281680] = ns.OPENING_OPEN, -- Customer Service Care Package
	[272151] = ns.OPENING_OPEN, -- Damaged Undermine Supply Crate
	[293714] = ns.OPENING_OPEN, -- Damaged Undermine Supply Crate
	[276785] = ns.OPENING_OPEN, -- Danitha's Satchel
	[19422] = ns.OPENING_OPEN, -- Darkmoon Faire Fortune
	[285173] = ns.OPENING_OPEN, -- Darkspear Advanced Care Package
	[285171] = ns.OPENING_OPEN, -- Darkspear Basic Care Package
	[285172] = ns.OPENING_OPEN, -- Darkspear Standard Care Package
	[191656] = ns.OPENING_OPEN, -- Death's Essence
	[20469] = ns.OPENING_OPEN, -- Decoded True Believer Clippings
	[20228] = ns.OPENING_OPEN, -- Defiler's Advanced Care Package
	[20229] = ns.OPENING_OPEN, -- Defiler's Basic Care Package
	[20230] = ns.OPENING_OPEN, -- Defiler's Standard Care Package
	[12849] = ns.OPENING_OPEN, -- Demon Kissed Sack
	[6351] = ns.OPENING_OPEN, -- Dented Crate
	[8647] = ns.OPENING_OPEN, -- Egg Crate
	[10752] = ns.OPENING_OPEN, -- Emerald Encrusted Chest
	[284271] = ns.OPENING_OPEN, -- Emergency Cache
	[11617] = ns.OPENING_OPEN, -- Eridan's Supplies
	[5760] = ns.OPENING_UNLOCKED, -- Eternium Lockbox
	[11024] = ns.OPENING_OPEN, -- Evergreen Herb Casing
	[11937] = ns.OPENING_IGNORE, -- Fat Sack of Coins (Bind on Pickup: Fire Opal Necklace)
	[10834] = ns.OPENING_OPEN, -- Felhound Tracker Kit
	[21363] = ns.OPENING_OPEN, -- Festive Gift
	[189421] = ns.OPENING_OPEN, -- Fire Resist Leather Gear
	[189419] = ns.OPENING_OPEN, -- Fire Resist Plate Gear
	[189420] = ns.OPENING_OPEN, -- Fire Resist Plate Gear
	[21131] = ns.OPENING_OPEN, -- Followup Combat Assignment
	[20805] = ns.OPENING_OPEN, -- Followup Logistics Assignment
	[21386] = ns.OPENING_OPEN, -- Followup Logistics Assignment
	[21133] = ns.OPENING_OPEN, -- Followup Tactical Assignment
	[8484] = ns.OPENING_OPEN, -- Gadgetzan Water Co. Care Package
	[21310] = ns.OPENING_OPEN, -- Gaily Wrapped Present
	[21270] = ns.OPENING_OPEN, -- Gently Shaken Gift
	[21979] = ns.OPENING_IGNORE, -- Gift of Adoration: Darnassus (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[21980] = ns.OPENING_IGNORE, -- Gift of Adoration: Ironforge (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22164] = ns.OPENING_IGNORE, -- Gift of Adoration: Orgrimmar (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[21981] = ns.OPENING_IGNORE, -- Gift of Adoration: Stormwind (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22165] = ns.OPENING_IGNORE, -- Gift of Adoration: Thunder Bluff (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22166] = ns.OPENING_IGNORE, -- Gift of Adoration: Undercity (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22167] = ns.OPENING_OPEN, -- Gift of Friendship: Darnassus
	[22168] = ns.OPENING_OPEN, -- Gift of Friendship: Ironforge
	[22169] = ns.OPENING_OPEN, -- Gift of Friendship: Orgrimmar
	[22170] = ns.OPENING_OPEN, -- Gift of Friendship: Stormwind
	[22171] = ns.OPENING_OPEN, -- Gift of Friendship: Thunder Bluff
	[22172] = ns.OPENING_OPEN, -- Gift of Friendship: Undercity
	[8049] = ns.OPENING_IGNORE_UNIQUE, -- Gnarlpine Necklace (unique: Tallonkai's Jewel)
	[5857] = ns.OPENING_OPEN, -- Gnome Prize Box
	[5858] = ns.OPENING_OPEN, -- Goblin Prize Box
	[17964] = ns.OPENING_IGNORE_RAID, -- Gray Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[19296] = ns.OPENING_OPEN, -- Greater Darkmoon Prize
	[17963] = ns.OPENING_IGNORE_RAID, -- Green Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[10773] = ns.OPENING_OPEN, -- Hakkari Urn
	[276278] = ns.OPENING_OPEN, -- Handful of Coins
	[4633] = ns.OPENING_UNLOCKED, -- Heavy Bronze Lockbox
	[8503] = ns.OPENING_OPEN, -- Heavy Bronze Lotterybox
	[13874] = ns.OPENING_OPEN, -- Heavy Crate
	[8505] = ns.OPENING_OPEN, -- Heavy Iron Lotterybox
	[16885] = ns.OPENING_UNLOCKED, -- Heavy Junkbox
	[8507] = ns.OPENING_OPEN, -- Heavy Mithril Lotterybox
	[276280] = ns.OPENING_OPEN, -- Hefty Sack of Coins
	[22648] = ns.OPENING_OPEN, -- Hive'Ashi Dossier
	[22649] = ns.OPENING_OPEN, -- Hive'Regal Dossier
	[22650] = ns.OPENING_OPEN, -- Hive'Zora Dossier
	[10569] = ns.OPENING_OPEN, -- Hoard of the Black Dragonflight
	[20367] = ns.OPENING_OPEN, -- Hunting Gear
	[9529] = ns.OPENING_OPEN, -- Internal Warrior Equipment Kit L25
	[9532] = ns.OPENING_OPEN, -- Internal Warrior Equipment Kit L30
	[21150] = ns.OPENING_OPEN, -- Iron Bound Trunk
	[4634] = ns.OPENING_UNLOCKED, -- Iron Lockbox
	[8504] = ns.OPENING_OPEN, -- Iron Lotterybox
	[13875] = ns.OPENING_UNLOCKED, -- Ironbound Locked Chest
	[10479] = ns.OPENING_OPEN, -- Kovic's Trading Satchel
	[10595] = ns.OPENING_OPEN, -- Kum'isha's Junk
	[12122] = ns.OPENING_OPEN, -- Kum'isha's Junk
	[19035] = ns.OPENING_OPEN, -- Lard's Special Picnic Basket
	[19297] = ns.OPENING_OPEN, -- Lesser Darkmoon Prize
	[21132] = ns.OPENING_OPEN, -- Logistics Assignment
	[21266] = ns.OPENING_OPEN, -- Logistics Assignment
	[18804] = ns.OPENING_OPEN, -- Lord Grayson's Satchel
	[21746] = ns.OPENING_OPEN, -- Lucky Red Envelope
	[21640] = ns.OPENING_OPEN, -- Lunar Festival Fireworks Pack
	[6307] = ns.OPENING_IGNORE, -- Message in a Bottle (Bind on Pickup: Formula: Enchant Cloak - Minor Agility)
	[274974] = ns.OPENING_OPEN, -- Message in a Bottle
	[19298] = ns.OPENING_OPEN, -- Minor Darkmoon Prize
	[21228] = ns.OPENING_OPEN, -- Mithril Bound Trunk
	[5758] = ns.OPENING_UNLOCKED, -- Mithril Lockbox
	[8506] = ns.OPENING_OPEN, -- Mithril Lotterybox
	[189427] = ns.OPENING_OPEN, -- More Raid Consumables
	[22320] = ns.OPENING_OPEN, -- Mux's Quality Goods
	[19425] = ns.OPENING_OPEN, -- Mysterious Lockbox
	[21042] = ns.OPENING_OPEN, -- Narain's Special Kit
	[15876] = ns.OPENING_OPEN, -- Nathanos' Chest
	[9537] = ns.OPENING_OPEN, -- Neatly Wrapped Box
	[20768] = ns.OPENING_IGNORE_UNIQUE, -- Oozing Bag (unique: Disgusting Oozeling)
	[4632] = ns.OPENING_UNLOCKED, -- Ornate Bronze Lockbox
	[19153] = ns.OPENING_OPEN, -- Outrider Advanced Care Package
	[19154] = ns.OPENING_OPEN, -- Outrider Basic Care Package
	[19155] = ns.OPENING_OPEN, -- Outrider Standard Care Package
	[273319] = ns.OPENING_OPEN, -- Pack of Apprentice Supplies
	[273321] = ns.OPENING_OPEN, -- Pack of Artisan Supplies
	[273320] = ns.OPENING_OPEN, -- Pack of Expert Supplies
	[273318] = ns.OPENING_OPEN, -- Pack of Journeyman Supplies
	[11912] = ns.OPENING_OPEN, -- Package of Empty Ooze Containers
	[9276] = ns.OPENING_IGNORE_UNIQUE, -- Pirate's Footlocker (unique: Captain's Key, Ship Schedule)
	[22155] = ns.OPENING_IGNORE, -- Pledge of Adoration: Darnassus (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22154] = ns.OPENING_IGNORE, -- Pledge of Adoration: Ironforge (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22156] = ns.OPENING_IGNORE, -- Pledge of Adoration: Orgrimmar (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[21975] = ns.OPENING_IGNORE, -- Pledge of Adoration: Stormwind (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22158] = ns.OPENING_IGNORE, -- Pledge of Adoration: Thunder Bluff (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22157] = ns.OPENING_IGNORE, -- Pledge of Adoration: Undercity (Bind on Pickup: Box of Chocolates, Bag of Candies, Silver Shafted Arrow, ...)
	[22159] = ns.OPENING_OPEN, -- Pledge of Friendship: Darnassus
	[22160] = ns.OPENING_OPEN, -- Pledge of Friendship: Ironforge
	[22161] = ns.OPENING_OPEN, -- Pledge of Friendship: Orgrimmar
	[22178] = ns.OPENING_OPEN, -- Pledge of Friendship: Stormwind
	[22162] = ns.OPENING_OPEN, -- Pledge of Friendship: Thunder Bluff
	[22163] = ns.OPENING_OPEN, -- Pledge of Friendship: Undercity
	[13247] = ns.OPENING_OPEN, -- Quartermaster Zigris' Footlocker
	[189426] = ns.OPENING_OPEN, -- Raid Consumables
	[17969] = ns.OPENING_IGNORE_RAID, -- Red Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[249900] = ns.OPENING_OPEN, -- Regurgitated Seed Pod
	[13918] = ns.OPENING_UNLOCKED, -- Reinforced Locked Chest
	[4638] = ns.OPENING_UNLOCKED, -- Reinforced Steel Lockbox
	[6715] = ns.OPENING_OPEN, -- Ruined Jumper Cables
	[18636] = ns.OPENING_OPEN, -- Ruined Jumper Cables XL
	[11938] = ns.OPENING_OPEN, -- Sack of Gems
	[20601] = ns.OPENING_OPEN, -- Sack of Spoils
	[21156] = ns.OPENING_OPEN, -- Scarab Bag
	[7190] = ns.OPENING_OPEN, -- Scorched Rocket Boots
	[20767] = ns.OPENING_IGNORE, -- Scum Covered Bag (Bind on Pickup: Plans: Wicked Mithril Blade, Pattern: Turtle Scale Gloves)
	[22568] = ns.OPENING_OPEN, -- Sealed Craftsman's Writ
	[6357] = ns.OPENING_OPEN, -- Sealed Crate
	[19152] = ns.OPENING_OPEN, -- Sentinel Advanced Care Package
	[19150] = ns.OPENING_OPEN, -- Sentinel Basic Care Package
	[19151] = ns.OPENING_OPEN, -- Sentinel Standard Care Package
	[20766] = ns.OPENING_OPEN, -- Slimy Bag
	[276279] = ns.OPENING_OPEN, -- Small Bag of Coins
	[5523] = ns.OPENING_OPEN, -- Small Barnacled Clam
	[15699] = ns.OPENING_OPEN, -- Small Brown-wrapped Package
	[6353] = ns.OPENING_OPEN, -- Small Chest
	[6354] = ns.OPENING_UNLOCKED, -- Small Locked Chest
	[11966] = ns.OPENING_OPEN, -- Small Sack of Coins
	[280567] = ns.OPENING_OPEN, -- Small Sack of Gems
	[21216] = ns.OPENING_OPEN, -- Smokywood Pastures Extra-Special Gift
	[17727] = ns.OPENING_OPEN, -- Smokywood Pastures Gift Pack
	[17685] = ns.OPENING_OPEN, -- Smokywood Pastures Sampler
	[17726] = ns.OPENING_OPEN, -- Smokywood Pastures Special Gift
	[21315] = ns.OPENING_OPEN, -- Smokywood Satchel
	[15874] = ns.OPENING_OPEN, -- Soft-shelled Clam
	[9363] = ns.OPENING_OPEN, -- Sparklematic-Wrapped Box
	[4637] = ns.OPENING_UNLOCKED, -- Steel Lockbox
	[11442] = ns.OPENING_OPEN, -- Stormwind Deputy Kit
	[4636] = ns.OPENING_UNLOCKED, -- Strong Iron Lockbox
	[16884] = ns.OPENING_UNLOCKED, -- Sturdy Junkbox
	[6355] = ns.OPENING_UNLOCKED, -- Sturdy Locked Chest
	[23224] = ns.OPENING_OPEN, -- Summer Gift Package
	[20809] = ns.OPENING_OPEN, -- Tactical Assignment
	[7209] = ns.OPENING_UNLOCKED, -- Tazan's Satchel
	[7870] = ns.OPENING_OPEN, -- Thaumaturgy Vessel Lockbox
	[12033] = ns.OPENING_UNLOCKED, -- Thaurissan Family Jewels
	[285170] = ns.OPENING_OPEN, -- Theramore Advanced Care Package
	[285168] = ns.OPENING_OPEN, -- Theramore Basic Care Package
	[285169] = ns.OPENING_OPEN, -- Theramore Standard Care Package
	[5524] = ns.OPENING_OPEN, -- Thick-shelled Clam
	[7868] = ns.OPENING_UNLOCKED, -- Thieven' Kit
	[5759] = ns.OPENING_UNLOCKED, -- Thorium Lockbox
	[21327] = ns.OPENING_OPEN, -- Ticking Present
	[20708] = ns.OPENING_OPEN, -- Tightly Sealed Trunk
	[280943] = ns.OPENING_OPEN, -- Tome of Tremayne Family Blacksmithing Techniques
	[11568] = ns.OPENING_OPEN, -- Torwa's Pouch
	[20393] = ns.OPENING_OPEN, -- Treat Bag
	[15102] = ns.OPENING_OPEN, -- Un'Goro Tested Sample
	[271994] = ns.OPENING_OPEN, -- Undermine Satchel
	[12339] = ns.OPENING_OPEN, -- Vaelan's Gift
	[6352] = ns.OPENING_IGNORE, -- Waterlogged Crate (Bind on Pickup: Hammer of the Vesper)
	[21113] = ns.OPENING_OPEN, -- Watertight Trunk
	[285366] = ns.OPENING_OPEN, -- Whirleygig's Supply Stash
	[16883] = ns.OPENING_UNLOCKED, -- Worn Junkbox
	[17965] = ns.OPENING_IGNORE_RAID, -- Yellow Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[22137] = ns.OPENING_OPEN, -- Ysida's Satchel
}

-- { [itemId] = requiredLevel }: the rows above whose item has a level requirement, from ItemSparse.RequiredLevel.
ns.OPENABLE_ITEM_LEVELS = {
	[6646] = 5, -- Bloated Albacore
	[19296] = 45, -- Greater Darkmoon Prize
	[19297] = 30, -- Lesser Darkmoon Prize
	[19298] = 15, -- Minor Darkmoon Prize
}

--[[
How We Got the Data

Last Validated
	2026-12-18, wago.tools, WoW Forever 1.60.1.71542

Notes
	- Every item this client can open, and what Automated Opening does with each by default. The player's own changes, and the items they added or removed, live in ns.db.global.openingActions (Features/Openable-Items.lua).
	- The rows are every item this client flags Openable (Flags_0 & 0x4, the flag behind "<Right Click to Open>"), less bags and equippable items (InventoryType set), and less test and placeholder items named "Test", "QATest", "[DNT]", "[PH]", "[NYI]", "(TEMP)" or "Deprecated".
	- Every row is one of Forever's own, from its tables at build 1.60.1.70009. Forever's ItemSparse ships without most of its rows, which the server streams in, and filling those gaps from Classic Era build 1.15.9.69722 (the two agree on every item both carry) brought in items this server doesn't know, so no row may rest on Classic Era's alone.
	- Season of Discovery's items, the Classic Era IDs first seen after build 1.14.4.51829, are left out.
	- The "Level N" gear and supply boxes are never on the list (maintainer, 2026-10-04): this client's data flags them openable (items 274559-278066, Level 23, 38, 57 and 60 gear and the tradeskill supplies), but no player can get one, and a regenerated list must leave them out on every flavor.
	- Rechecked against Forever's tables at build 1.60.1.70862, which flag every row here but 285366 (Whirleygig's Supply Stash, which its ItemSparse still lacks). Every other openable item in them is a test or placeholder item, a Season of Discovery item or a "Level N" box, except Scorched Rocket Boots (7190), added then: Goblin Rocket Boots can turn into it through their Rocket Boots Malfunction spell (8893). It has no lock and isn't Bind on Pickup, and no source here says what it holds, so it sits on ns.OPENING_OPEN.
	- Rechecked against Forever's tables at build 1.60.1.70938, which flag the same openable items as build 1.60.1.70862, with the same names.
	- Each row's default follows the maintainer's rules, in this order: ns.OPENING_IGNORE_RAID for a tradeable container that drops only from raid or world bosses; ns.OPENING_UNLOCKED for one with a lock; ns.OPENING_IGNORE_UNIQUE for a tradeable one holding a Unique item that isn't gear; ns.OPENING_IGNORE for a tradeable one holding a Bind on Pickup item; ns.OPENING_OPEN for the rest. Because the lock rule comes first, a lockbox stays on ns.OPENING_UNLOCKED even where its random loot can include Unique or Bind on Pickup items. Tradeable means the container isn't itself Bind on Pickup or a quest item (ItemSparse's Bonding is not 1 or 4): a container that can't be sold gains nothing from staying sealed, so it opens (maintainer, 2026-11-03).
	- No client table records what a container holds or drops from, so those come from the CMaNGOS Classic world DB (ClassicDB_1_12_1_z2815), and where it can't tell, the maintainer's earlier call stands. A note after a row's name gives the evidence for an Ignore: the Unique items it can hold, the raid bosses it drops from, or the Bind on Pickup items inside.
	- Gnarlpine Necklace (8049) stays on ns.OPENING_IGNORE_UNIQUE by hand (maintainer, 2026-11-03). It's a quest item, so the tradeable rule would open it, but it is left for the player to open, and a regenerated list must keep it on Ignore.
	- Rechecked against this client's tables at build 1.60.1.71542: every row is still flagged Openable, every lock agrees with its row's default, and every level in ns.OPENABLE_ITEM_LEVELS is ItemSparse's RequiredLevel (level 1, which every player meets, is never stored). ItemSparse still lacks 285366. Every flagged item not listed is a Season of Discovery item (90) or a "Level N" box (39), all left out above, except Goblin Engineer's Renewal Gift (11422) and Gnome Engineer's Renewal Gift (11423), which this build's ItemSparse carries for the first time. Neither QuestieDB's Classic tables nor its Forever corrections name a drop, vendor or quest source for either, and no spell in this client's tables creates one, so both are likely unobtainable here and stay off the list, though every other flavor lists them. QuestieDB's Forever corrections name no drop, vendor or quest source for 21 of the 32 rows only Forever has (243299, 249900, 273318-273321, 276785, 277651, 280943, 281680, 284271, 284583, 284585, 284586, 285168-285173, 286210); they stay, since the client still has them, and are likely granted by events or the game itself.
	- Damaged Undermine Supply Crate (293714), first flagged at build 1.60.1.71542, is a second item under the name 272151 has. QuestieDB's Forever corrections don't carry it and no spell in this client's tables creates it, but Wowhead lists it as sold by Pix Xizzix, the Undermine Trader in Stranglethorn Vale (read 2026-12-18), so it's obtainable. It's Bind on Pickup, so it opens.

SQL (CMaNGOS)
	TODO: Add SQL Query

Wowhead
	https://www.wowhead.com/forever/item=293714

wago.tools
	https://wago.tools/db2/ItemSparse?build=1.60.1.70009
	https://wago.tools/db2/Item?build=1.60.1.70205
	https://wago.tools/hotfixes?search=285366
	https://wago.tools/db2/ItemSparse?build=1.60.1.70753
	https://wago.tools/db2/ItemSparse?build=1.60.1.70862
	https://wago.tools/db2/Item?build=1.60.1.70862
	https://wago.tools/db2/SpellEffect?build=1.60.1.70862
	https://wago.tools/db2/SpellName?build=1.60.1.70862
	https://wago.tools/db2/ItemSparse?build=1.60.1.70938
	https://wago.tools/db2/Item?build=1.60.1.70938
	https://wago.tools/db2/ItemSparse?build=1.60.1.70959
	https://wago.tools/db2/Item?build=1.60.1.70959
	https://wago.tools/db2/Lock?build=1.60.1.70959
	https://wago.tools/db2/ItemSparse?build=1.60.1.71139
	https://wago.tools/db2/Item?build=1.60.1.71139
	https://wago.tools/db2/Lock?build=1.60.1.71139
	https://wago.tools/db2/SpellEffect?build=1.60.1.71139
	https://wago.tools/db2/ItemSparse?build=1.60.1.71542
	https://wago.tools/db2/Item?build=1.60.1.71542
	https://wago.tools/db2/Lock?build=1.60.1.71542
	https://wago.tools/db2/SpellEffect?build=1.60.1.71542

QuestieDB
	https://raw.githubusercontent.com/Questie/QuestieDB/master/data/Forever/foreverItemDB.lua
	https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Forever/generated/foreverBaseItem.lua
	https://raw.githubusercontent.com/Questie/QuestieDB/master/data/Classic/classicItemDB.lua
	https://raw.githubusercontent.com/Questie/QuestieDB/master/data/Classic/classicQuestDB.lua
	https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Forever/generated/foreverBaseQuest.lua
]]
