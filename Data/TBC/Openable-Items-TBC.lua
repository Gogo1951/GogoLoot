local _, ns = ...

-- { [itemId] = defaultAction }
ns.OPENABLE_ITEMS = {
	[10456] = ns.OPENING_OPEN, -- A Bulging Coin Purse
	[15902] = ns.OPENING_OPEN, -- A Crazy Grab Bag
	[11883] = ns.OPENING_OPEN, -- A Dingy Fanny Pack
	[5335] = ns.OPENING_OPEN, -- A Sack of Coins
	[6755] = ns.OPENING_OPEN, -- A Small Container of Gems
	[11107] = ns.OPENING_OPEN, -- A Small Pack
	[21509] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21510] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21511] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21512] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[21513] = ns.OPENING_OPEN, -- Ahn'Qiraj War Effort Supplies
	[34583] = ns.OPENING_OPEN, -- Aldor Supplies Package
	[34587] = ns.OPENING_OPEN, -- Aldor Supplies Package
	[34592] = ns.OPENING_OPEN, -- Aldor Supplies Package
	[34595] = ns.OPENING_OPEN, -- Aldor Supplies Package
	[22152] = ns.OPENING_OPEN, -- Anthion's Pouch
	[28499] = ns.OPENING_OPEN, -- Arakkoa Hunter's Supplies
	[20231] = ns.OPENING_OPEN, -- Arathor Advanced Care Package
	[20233] = ns.OPENING_OPEN, -- Arathor Basic Care Package
	[20236] = ns.OPENING_OPEN, -- Arathor Standard Care Package
	[31955] = ns.OPENING_OPEN, -- Arelion's Knapsack
	[11955] = ns.OPENING_OPEN, -- Bag of Empty Ooze Containers
	[34863] = ns.OPENING_OPEN, -- Bag of Fishing Treasures
	[35348] = ns.OPENING_OPEN, -- Bag of Fishing Treasures
	[25423] = ns.OPENING_OPEN, -- Bag of Premium Gems
	[20603] = ns.OPENING_OPEN, -- Bag of Spoils
	[33844] = ns.OPENING_OPEN, -- Barrel of Fish
	[6356] = ns.OPENING_OPEN, -- Battered Chest
	[16882] = ns.OPENING_UNLOCKED, -- Battered Junkbox
	[7973] = ns.OPENING_OPEN, -- Big-mouth Clam
	[34846] = ns.OPENING_IGNORE_RAID, -- Black Sack of Gems (raid bosses: Magtheridon)
	[191060] = ns.OPENING_IGNORE_RAID, -- Black Sack of Gems (Magtheridon)
	[34156] = ns.OPENING_OPEN, -- BLB - Kit
	[6646] = ns.OPENING_OPEN, -- Bloated Albacore
	[35313] = ns.OPENING_OPEN, -- Bloated Barbed Gill Trout
	[6647] = ns.OPENING_OPEN, -- Bloated Catfish
	[21163] = ns.OPENING_OPEN, -- Bloated Firefin
	[35286] = ns.OPENING_OPEN, -- Bloated Giant Sunfish
	[6644] = ns.OPENING_OPEN, -- Bloated Mackerel
	[21243] = ns.OPENING_OPEN, -- Bloated Mightfish
	[6645] = ns.OPENING_OPEN, -- Bloated Mud Snapper
	[21162] = ns.OPENING_OPEN, -- Bloated Oily Blackmouth
	[13881] = ns.OPENING_OPEN, -- Bloated Redgill
	[21164] = ns.OPENING_OPEN, -- Bloated Rockscale Cod
	[13891] = ns.OPENING_OPEN, -- Bloated Salmon
	[6643] = ns.OPENING_OPEN, -- Bloated Smallfish
	[8366] = ns.OPENING_IGNORE, -- Bloated Trout (Bind on Pickup: Pendant of Myzrael)
	[17962] = ns.OPENING_IGNORE_RAID, -- Blue Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[28135] = ns.OPENING_OPEN, -- Bomb Crate
	[34503] = ns.OPENING_OPEN, -- Box of Adamantite Shells
	[21812] = ns.OPENING_OPEN, -- Box of Chocolates
	[10695] = ns.OPENING_OPEN, -- Box of Empty Vials
	[9541] = ns.OPENING_OPEN, -- Box of Goodies
	[9539] = ns.OPENING_OPEN, -- Box of Rations
	[9540] = ns.OPENING_OPEN, -- Box of Spells
	[6827] = ns.OPENING_OPEN, -- Box of Supplies
	[35945] = ns.OPENING_OPEN, -- Brilliant Glass
	[191061] = ns.OPENING_OPEN, -- Brilliant Glass
	[8502] = ns.OPENING_OPEN, -- Bronze Lotterybox
	[22746] = ns.OPENING_OPEN, -- Buccaneer's Uniform
	[25422] = ns.OPENING_OPEN, -- Bulging Sack of Gems
	[23921] = ns.OPENING_OPEN, -- Bulging Sack of Silver
	[30320] = ns.OPENING_OPEN, -- Bundle of Nether Spikes
	[16783] = ns.OPENING_OPEN, -- Bundle of Reports
	[34548] = ns.OPENING_IGNORE, -- Cache of the Shattered Sun (Bind on Pickup: Design: Loop of Forged Power, Design: Ring of Flowing Life, Design: Hard Khorium Band, ...)
	[21191] = ns.OPENING_OPEN, -- Carefully Wrapped Present
	[11887] = ns.OPENING_OPEN, -- Cenarion Circle Cache
	[20602] = ns.OPENING_OPEN, -- Chest of Spoils
	[21741] = ns.OPENING_OPEN, -- Cluster Rocket Recipes
	[21528] = ns.OPENING_OPEN, -- Colossal Bag of Loot
	[20808] = ns.OPENING_OPEN, -- Combat Assignment
	[265846] = ns.OPENING_OPEN, -- Communal Auchenai Pouch
	[265829] = ns.OPENING_OPEN, -- Communal Flamewrought Pouch (Thrallmar)
	[265842] = ns.OPENING_OPEN, -- Communal Flamewrought Pouch (Honor Hold)
	[265844] = ns.OPENING_OPEN, -- Communal Reservoir Pouch
	[265850] = ns.OPENING_OPEN, -- Communal Time Pouch
	[265848] = ns.OPENING_OPEN, -- Communal Warpforged Pouch
	[15103] = ns.OPENING_OPEN, -- Corrupt Tested Sample
	[5738] = ns.OPENING_OPEN, -- Covert Ops Pack
	[33857] = ns.OPENING_OPEN, -- Crate of Meat
	[34077] = ns.OPENING_OPEN, -- Crudely Wrapped Gift
	[9265] = ns.OPENING_IGNORE_UNIQUE, -- Cuergo's Hidden Treasure (unique: Cuergo's Gold, Cuergo's Gold with Worm)
	[27513] = ns.OPENING_IGNORE, -- Curious Crate (Bind on Pickup: Weather-Beaten Journal)
	[23022] = ns.OPENING_OPEN, -- Curmudgeon's Payoff
	[19422] = ns.OPENING_OPEN, -- Darkmoon Faire Fortune
	[20469] = ns.OPENING_OPEN, -- Decoded True Believer Clippings
	[20228] = ns.OPENING_OPEN, -- Defiler's Advanced Care Package
	[20229] = ns.OPENING_OPEN, -- Defiler's Basic Care Package
	[20230] = ns.OPENING_OPEN, -- Defiler's Standard Care Package
	[12849] = ns.OPENING_OPEN, -- Demon Kissed Sack
	[6351] = ns.OPENING_OPEN, -- Dented Crate
	[30650] = ns.OPENING_OPEN, -- Dertrok's Wand Case
	[8647] = ns.OPENING_OPEN, -- Egg Crate
	[10752] = ns.OPENING_OPEN, -- Emerald Encrusted Chest
	[187714] = ns.OPENING_OPEN, -- Enlistment Bonus
	[187799] = ns.OPENING_OPEN, -- Enlistment Bonus
	[11617] = ns.OPENING_OPEN, -- Eridan's Supplies
	[5760] = ns.OPENING_UNLOCKED, -- Eternium Lockbox
	[11024] = ns.OPENING_OPEN, -- Evergreen Herb Casing
	[11937] = ns.OPENING_IGNORE, -- Fat Sack of Coins (Bind on Pickup: Fire Opal Necklace)
	[10834] = ns.OPENING_OPEN, -- Felhound Tracker Kit
	[21363] = ns.OPENING_OPEN, -- Festive Gift
	[24336] = ns.OPENING_OPEN, -- Fireproof Satchel
	[21131] = ns.OPENING_OPEN, -- Followup Combat Assignment
	[20805] = ns.OPENING_OPEN, -- Followup Logistics Assignment
	[21386] = ns.OPENING_OPEN, -- Followup Logistics Assignment
	[21133] = ns.OPENING_OPEN, -- Followup Tactical Assignment
	[8484] = ns.OPENING_OPEN, -- Gadgetzan Water Co. Care Package
	[21310] = ns.OPENING_OPEN, -- Gaily Wrapped Present
	[25424] = ns.OPENING_OPEN, -- Gem-Stuffed Envelope
	[21270] = ns.OPENING_OPEN, -- Gently Shaken Gift
	[21271] = ns.OPENING_OPEN, -- Gently Shaken Gift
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
	[11423] = ns.OPENING_OPEN, -- Gnome Engineer's Renewal Gift
	[5857] = ns.OPENING_OPEN, -- Gnome Prize Box
	[11422] = ns.OPENING_OPEN, -- Goblin Engineer's Renewal Gift
	[5858] = ns.OPENING_OPEN, -- Goblin Prize Box
	[17964] = ns.OPENING_IGNORE_RAID, -- Gray Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[19296] = ns.OPENING_OPEN, -- Greater Darkmoon Prize
	[17963] = ns.OPENING_IGNORE_RAID, -- Green Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[10773] = ns.OPENING_OPEN, -- Hakkari Urn
	[37586] = ns.OPENING_OPEN, -- Handful of Candy
	[4633] = ns.OPENING_UNLOCKED, -- Heavy Bronze Lockbox
	[8503] = ns.OPENING_OPEN, -- Heavy Bronze Lotterybox
	[13874] = ns.OPENING_OPEN, -- Heavy Crate
	[8505] = ns.OPENING_OPEN, -- Heavy Iron Lotterybox
	[16885] = ns.OPENING_UNLOCKED, -- Heavy Junkbox
	[8507] = ns.OPENING_OPEN, -- Heavy Mithril Lotterybox
	[27481] = ns.OPENING_IGNORE, -- Heavy Supply Crate (Bind on Pickup: Weather-Beaten Journal)
	[22648] = ns.OPENING_OPEN, -- Hive'Ashi Dossier
	[22649] = ns.OPENING_OPEN, -- Hive'Regal Dossier
	[22650] = ns.OPENING_OPEN, -- Hive'Zora Dossier
	[10569] = ns.OPENING_OPEN, -- Hoard of the Black Dragonflight
	[33928] = ns.OPENING_OPEN, -- Hollowed Bone Decanter
	[29886] = ns.OPENING_OPEN, -- Hunter 105 Epic Ammo Box
	[29887] = ns.OPENING_OPEN, -- Hunter 150 Epic Ammo Box
	[20367] = ns.OPENING_OPEN, -- Hunting Gear
	[27511] = ns.OPENING_OPEN, -- Inscribed Scrollcase
	[9529] = ns.OPENING_OPEN, -- Internal Warrior Equipment Kit L25
	[9532] = ns.OPENING_OPEN, -- Internal Warrior Equipment Kit L30
	[21150] = ns.OPENING_IGNORE, -- Iron Bound Trunk (Bind on Pickup: Weather-Beaten Journal)
	[4634] = ns.OPENING_UNLOCKED, -- Iron Lockbox
	[8504] = ns.OPENING_OPEN, -- Iron Lotterybox
	[13875] = ns.OPENING_UNLOCKED, -- Ironbound Locked Chest
	[24476] = ns.OPENING_OPEN, -- Jaggal Clam
	[31952] = ns.OPENING_UNLOCKED, -- Khorium Lockbox
	[10479] = ns.OPENING_OPEN, -- Kovic's Trading Satchel
	[32777] = ns.OPENING_OPEN, -- Kronk's Grab Bag
	[10595] = ns.OPENING_OPEN, -- Kum'isha's Junk
	[12122] = ns.OPENING_OPEN, -- Kum'isha's Junk
	[19035] = ns.OPENING_OPEN, -- Lard's Special Picnic Basket
	[21743] = ns.OPENING_OPEN, -- Large Cluster Rocket Recipes
	[32626] = ns.OPENING_OPEN, -- Large Copper Metamorphosis Geode
	[32629] = ns.OPENING_OPEN, -- Large Gold Metamorphosis Geode
	[32624] = ns.OPENING_OPEN, -- Large Iron Metamorphosis Geode
	[21742] = ns.OPENING_OPEN, -- Large Rocket Recipes
	[32628] = ns.OPENING_OPEN, -- Large Silver Metamorphosis Geode
	[19297] = ns.OPENING_OPEN, -- Lesser Darkmoon Prize
	[21132] = ns.OPENING_OPEN, -- Logistics Assignment
	[21266] = ns.OPENING_OPEN, -- Logistics Assignment
	[18804] = ns.OPENING_OPEN, -- Lord Grayson's Satchel
	[21746] = ns.OPENING_OPEN, -- Lucky Red Envelope
	[21640] = ns.OPENING_OPEN, -- Lunar Festival Fireworks Pack
	[6307] = ns.OPENING_OPEN, -- Message in a Bottle
	[19298] = ns.OPENING_OPEN, -- Minor Darkmoon Prize
	[21228] = ns.OPENING_IGNORE, -- Mithril Bound Trunk (Bind on Pickup: Weather-Beaten Journal)
	[5758] = ns.OPENING_UNLOCKED, -- Mithril Lockbox
	[8506] = ns.OPENING_OPEN, -- Mithril Lotterybox
	[32462] = ns.OPENING_OPEN, -- Morthis' Materials
	[27446] = ns.OPENING_OPEN, -- Mr. Pinchy's Gift
	[22320] = ns.OPENING_OPEN, -- Mux's Quality Goods
	[19425] = ns.OPENING_OPEN, -- Mysterious Lockbox
	[21042] = ns.OPENING_OPEN, -- Narain's Special Kit
	[15876] = ns.OPENING_OPEN, -- Nathanos' Chest
	[9537] = ns.OPENING_OPEN, -- Neatly Wrapped Box
	[23895] = ns.OPENING_OPEN, -- Netted Goods
	[23846] = ns.OPENING_OPEN, -- Nolkai's Box
	[31408] = ns.OPENING_OPEN, -- Offering of the Sha'tar
	[32835] = ns.OPENING_OPEN, -- Ogri'la Care Package
	[20768] = ns.OPENING_IGNORE_UNIQUE, -- Oozing Bag (unique: Disgusting Oozeling)
	[4632] = ns.OPENING_UNLOCKED, -- Ornate Bronze Lockbox
	[31800] = ns.OPENING_OPEN, -- Outcast's Cache
	[19153] = ns.OPENING_OPEN, -- Outrider Advanced Care Package
	[19154] = ns.OPENING_OPEN, -- Outrider Basic Care Package
	[19155] = ns.OPENING_OPEN, -- Outrider Standard Care Package
	[11912] = ns.OPENING_OPEN, -- Package of Empty Ooze Containers
	[24402] = ns.OPENING_OPEN, -- Package of Identified Plants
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
	[35512] = ns.OPENING_OPEN, -- Pocket Full of Snow
	[37605] = ns.OPENING_OPEN, -- Pouch of Pennies
	[31522] = ns.OPENING_OPEN, -- Primal Mooncloth Supplies
	[32064] = ns.OPENING_OPEN, -- Protectorate Treasure Cache
	[13247] = ns.OPENING_OPEN, -- Quartermaster Zigris' Footlocker
	[17969] = ns.OPENING_IGNORE_RAID, -- Red Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[13918] = ns.OPENING_UNLOCKED, -- Reinforced Locked Chest
	[4638] = ns.OPENING_UNLOCKED, -- Reinforced Steel Lockbox
	[33045] = ns.OPENING_OPEN, -- Renn's Supplies
	[6715] = ns.OPENING_OPEN, -- Ruined Jumper Cables
	[18636] = ns.OPENING_OPEN, -- Ruined Jumper Cables XL
	[11938] = ns.OPENING_OPEN, -- Sack of Gems
	[20601] = ns.OPENING_OPEN, -- Sack of Spoils
	[21156] = ns.OPENING_OPEN, -- Scarab Bag
	[7190] = ns.OPENING_OPEN, -- Scorched Rocket Boots
	[34584] = ns.OPENING_OPEN, -- Scryer Supplies Package
	[34585] = ns.OPENING_OPEN, -- Scryer Supplies Package
	[34593] = ns.OPENING_OPEN, -- Scryer Supplies Package
	[34594] = ns.OPENING_OPEN, -- Scryer Supplies Package
	[20767] = ns.OPENING_IGNORE, -- Scum Covered Bag (Bind on Pickup: Plans: Wicked Mithril Blade)
	[22568] = ns.OPENING_OPEN, -- Sealed Craftsman's Writ
	[6357] = ns.OPENING_OPEN, -- Sealed Crate
	[33926] = ns.OPENING_OPEN, -- Sealed Scroll Case
	[19152] = ns.OPENING_OPEN, -- Sentinel Advanced Care Package
	[19150] = ns.OPENING_OPEN, -- Sentinel Basic Care Package
	[19151] = ns.OPENING_OPEN, -- Sentinel Standard Care Package
	[35232] = ns.OPENING_OPEN, -- Shattered Sun Supplies
	[20766] = ns.OPENING_OPEN, -- Slimy Bag
	[32724] = ns.OPENING_OPEN, -- Sludge-covered Object
	[5523] = ns.OPENING_OPEN, -- Small Barnacled Clam
	[15699] = ns.OPENING_OPEN, -- Small Brown-wrapped Package
	[6353] = ns.OPENING_OPEN, -- Small Chest
	[32627] = ns.OPENING_OPEN, -- Small Copper Metamorphosis Geode
	[32630] = ns.OPENING_OPEN, -- Small Gold Metamorphosis Geode
	[32625] = ns.OPENING_OPEN, -- Small Iron Metamorphosis Geode
	[6354] = ns.OPENING_UNLOCKED, -- Small Locked Chest
	[21740] = ns.OPENING_OPEN, -- Small Rocket Recipes
	[11966] = ns.OPENING_OPEN, -- Small Sack of Coins
	[32631] = ns.OPENING_OPEN, -- Small Silver Metamorphosis Geode
	[21216] = ns.OPENING_OPEN, -- Smokywood Pastures Extra-Special Gift
	[17727] = ns.OPENING_OPEN, -- Smokywood Pastures Gift Pack
	[17685] = ns.OPENING_OPEN, -- Smokywood Pastures Sampler
	[17726] = ns.OPENING_OPEN, -- Smokywood Pastures Special Gift
	[21315] = ns.OPENING_OPEN, -- Smokywood Satchel
	[15874] = ns.OPENING_OPEN, -- Soft-shelled Clam
	[9363] = ns.OPENING_OPEN, -- Sparklematic-Wrapped Box
	[4637] = ns.OPENING_UNLOCKED, -- Steel Lockbox
	[4636] = ns.OPENING_UNLOCKED, -- Strong Iron Lockbox
	[29569] = ns.OPENING_UNLOCKED, -- Strong Junkbox
	[16884] = ns.OPENING_UNLOCKED, -- Sturdy Junkbox
	[6355] = ns.OPENING_UNLOCKED, -- Sturdy Locked Chest
	[23224] = ns.OPENING_OPEN, -- Summer Gift Package
	[20809] = ns.OPENING_OPEN, -- Tactical Assignment
	[7209] = ns.OPENING_UNLOCKED, -- Tazan's Satchel
	[7870] = ns.OPENING_OPEN, -- Thaumaturgy Vessel Lockbox
	[12033] = ns.OPENING_UNLOCKED, -- Thaurissan Family Jewels
	[5524] = ns.OPENING_OPEN, -- Thick-shelled Clam
	[7868] = ns.OPENING_UNLOCKED, -- Thieven' Kit
	[5759] = ns.OPENING_UNLOCKED, -- Thorium Lockbox
	[21327] = ns.OPENING_OPEN, -- Ticking Present
	[32561] = ns.OPENING_OPEN, -- Tier 5 Arrow Box
	[20708] = ns.OPENING_IGNORE, -- Tightly Sealed Trunk (Bind on Pickup: Weather-Beaten Journal)
	[11568] = ns.OPENING_OPEN, -- Torwa's Pouch
	[20393] = ns.OPENING_OPEN, -- Treat Bag
	[15102] = ns.OPENING_OPEN, -- Un'Goro Tested Sample
	[273162] = ns.OPENING_OPEN, -- Unexpected Gift
	[25419] = ns.OPENING_OPEN, -- Unmarked Bag of Gems
	[12339] = ns.OPENING_OPEN, -- Vaelan's Gift
	[30260] = ns.OPENING_OPEN, -- Voren'thal's Package
	[6352] = ns.OPENING_IGNORE, -- Waterlogged Crate (Bind on Pickup: Hammer of the Vesper)
	[21113] = ns.OPENING_IGNORE, -- Watertight Trunk (Bind on Pickup: Weather-Beaten Journal)
	[34426] = ns.OPENING_OPEN, -- Winter Veil Gift
	[16883] = ns.OPENING_UNLOCKED, -- Worn Junkbox
	[17965] = ns.OPENING_IGNORE_RAID, -- Yellow Sack of Gems (raid bosses: Azuregos, Onyxia, Nefarian, Lord Kazzak, ...)
	[22137] = ns.OPENING_OPEN, -- Ysida's Satchel
}

-- { [itemId] = requiredLevel }: the rows above whose item has a level requirement, from ItemSparse.RequiredLevel.
ns.OPENABLE_ITEM_LEVELS = {
	[6646] = 5, -- Bloated Albacore
	[6647] = 15, -- Bloated Catfish
	[21163] = 15, -- Bloated Firefin
	[6645] = 5, -- Bloated Mud Snapper
	[21162] = 5, -- Bloated Oily Blackmouth
	[21164] = 25, -- Bloated Rockscale Cod
	[8366] = 25, -- Bloated Trout
	[28135] = 60, -- Bomb Crate
	[30320] = 70, -- Bundle of Nether Spikes
	[19296] = 45, -- Greater Darkmoon Prize
	[19297] = 30, -- Lesser Darkmoon Prize
	[19298] = 15, -- Minor Darkmoon Prize
}

--[[
How We Got the Data

Last Validated
	2026-12-18, wago.tools, TBC Anniversary 2.5.6.71321

Notes
	- Every item this client can open, and what Automated Opening does with each by default. The player's own changes, and the items they added or removed, live in ns.db.global.openingActions (Features/Openable-Items.lua).
	- The rows are every item this client flags Openable (Flags_0 & 0x4, the flag behind "<Right Click to Open>"), less bags and equippable items (InventoryType set), and less test and placeholder items named "Test", "QATest", "[DNT]", "[PH]", "[NYI]", "(TEMP)" or "Deprecated". They come from this client's own tables, never from a private-server database or Wowhead listings.
	- Pulled from this client's own tables at build 2.5.6.69795.
	- Each row's default follows the maintainer's rules, in this order: ns.OPENING_IGNORE_RAID for a tradeable container that drops only from raid or world bosses; ns.OPENING_UNLOCKED for one with a lock; ns.OPENING_IGNORE_UNIQUE for a tradeable one holding a Unique item that isn't gear; ns.OPENING_IGNORE for a tradeable one holding a Bind on Pickup item; ns.OPENING_OPEN for the rest. Because the lock rule comes first, a lockbox stays on ns.OPENING_UNLOCKED even where its random loot can include Unique or Bind on Pickup items. Tradeable means the container isn't itself Bind on Pickup or a quest item (ItemSparse's Bonding is not 1 or 4): a container that can't be sold gains nothing from staying sealed, so it opens (maintainer, 2026-11-03).
	- No client table records what a container holds or drops from, so those come from the CMaNGOS TBC world DB (TBCDB_1.11.0), and where it can't tell, the maintainer's earlier call stands. A note after a row's name gives the evidence for an Ignore: the Unique items it can hold, the raid bosses it drops from, or the Bind on Pickup items inside.
	- Gnarlpine Necklace (8049) stays on ns.OPENING_IGNORE_UNIQUE by hand (maintainer, 2026-11-03). It's a quest item, so the tradeable rule would open it, but it is left for the player to open, and a regenerated list must keep it on Ignore.
	- The "Level N" gear and supply boxes are never on the list (maintainer, 2026-10-04): WoW Forever's data flags them openable (items 274559-278066, Level 23, 38, 57 and 60 gear and the tradeskill supplies), but no player can get one, and a regenerated list must leave them out on every flavor.
	- Rechecked against this client's tables at build 2.5.6.71321: every row is still flagged Openable, every lock agrees with its row's default, and every level in ns.OPENABLE_ITEM_LEVELS is ItemSparse's RequiredLevel (level 1, which every player meets, is never stored). Every flagged item is listed except the 289487-289492 pouches below.
	- The six Communal pouches (265829, 265842, 265844, 265846, 265848, 265850) were first flagged here at build 2.5.6.71321. Each holds a Battle.net-account key to one wing's Heroic dungeons, and Wowhead's tooltip asks Revered with that wing's faction. QuestieDB and this client's spells name no source, but Wowhead shows players have opened every one (read 2026-12-18), so they're obtainable. They're Bind on Pickup, so they open.
	- A second set of the same six pouches, 289487-289492, is left out: QuestieDB has no source for any of them, no spell in this client's tables creates one, and Wowhead lists neither 289487 nor 289488. Wowhead refused the reads for 289489-289492, so those four are left out on QuestieDB's word alone.

SQL (CMaNGOS)
	TODO: Add SQL Query

Wowhead
	https://www.wowhead.com/tbc/item=265829
	https://www.wowhead.com/tbc/item=265842
	https://www.wowhead.com/tbc/item=265844
	https://www.wowhead.com/tbc/item=265846
	https://www.wowhead.com/tbc/item=265848
	https://www.wowhead.com/tbc/item=265850
	https://www.wowhead.com/tbc/item=289487
	https://www.wowhead.com/tbc/item=289488

wago.tools
	https://wago.tools/db2/ItemSparse?build=2.5.6.69795
	https://wago.tools/db2/ItemSparse?build=2.5.6.70577
	https://wago.tools/db2/Item?build=2.5.6.70577
	https://wago.tools/db2/Lock?build=2.5.6.70577
	https://wago.tools/db2/ItemSparse?build=2.5.6.71321
	https://wago.tools/db2/Item?build=2.5.6.71321
	https://wago.tools/db2/Lock?build=2.5.6.71321
	https://wago.tools/db2/SpellEffect?build=2.5.6.71321

QuestieDB
	https://raw.githubusercontent.com/Questie/QuestieDB/master/data/TBC/tbcItemDB.lua
	https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Tbc/tbcItemFixes.lua
	https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Tbc/tbcQuestFixes.lua
]]
