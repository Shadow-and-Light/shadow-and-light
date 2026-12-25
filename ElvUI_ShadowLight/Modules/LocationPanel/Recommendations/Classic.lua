local SNL = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

-- Pre-Cataclysm UI map IDs. Use these ranges when the client has no levels
-- for a zone. Factions filter recommendations only, never the current location.
LP.ClassicZones = {
	[1411] = { 1, 10, 'Horde' }, -- Durotar
	[1412] = { 1, 10, 'Horde' }, -- Mulgore
	[1413] = { 10, 25, 'Horde' }, -- The Barrens
	[1416] = { 30, 40 }, -- Alterac Mountains
	[1417] = { 30, 40 }, -- Arathi Highlands
	[1418] = { 35, 45 }, -- Badlands
	[1419] = { 45, 55 }, -- Blasted Lands
	[1420] = { 1, 10, 'Horde' }, -- Tirisfal Glades
	[1421] = { 10, 20, 'Horde' }, -- Silverpine Forest
	[1422] = { 50, 60 }, -- Western Plaguelands
	[1423] = { 53, 60 }, -- Eastern Plaguelands
	[1424] = { 20, 30 }, -- Hillsbrad Foothills
	[1425] = { 40, 50 }, -- The Hinterlands
	[1426] = { 1, 10, 'Alliance' }, -- Dun Morogh
	[1427] = { 43, 50 }, -- Searing Gorge
	[1428] = { 50, 58 }, -- Burning Steppes
	[1429] = { 1, 10, 'Alliance' }, -- Elwynn Forest
	[1430] = { 55, 60 }, -- Deadwind Pass
	[1431] = { 18, 30, 'Alliance' }, -- Duskwood
	[1432] = { 10, 20, 'Alliance' }, -- Loch Modan
	[1433] = { 15, 25, 'Alliance' }, -- Redridge Mountains
	[1434] = { 30, 45 }, -- Stranglethorn Vale
	[1435] = { 35, 45 }, -- Swamp of Sorrows
	[1436] = { 10, 20, 'Alliance' }, -- Westfall
	[1437] = { 20, 30, 'Alliance' }, -- Wetlands
	[1438] = { 1, 10, 'Alliance' }, -- Teldrassil
	[1439] = { 10, 20, 'Alliance' }, -- Darkshore
	[1440] = { 18, 30 }, -- Ashenvale
	[1441] = { 25, 35 }, -- Thousand Needles
	[1442] = { 15, 27 }, -- Stonetalon Mountains
	[1443] = { 30, 40 }, -- Desolace
	[1444] = { 40, 50 }, -- Feralas
	[1445] = { 35, 45 }, -- Dustwallow Marsh
	[1446] = { 40, 50 }, -- Tanaris
	[1447] = { 45, 55 }, -- Azshara
	[1448] = { 48, 55 }, -- Felwood
	[1449] = { 48, 55 }, -- Un'Goro Crater
	[1451] = { 55, 60 }, -- Silithus
	[1452] = { 55, 60 }, -- Winterspring
}

-- Instance ID -> suggested levels, outdoor UI map ID, entrance X/Y, faction.
-- For multi-wing complexes the coordinates lead to the shared approach.
LP.ClassicDungeons = {
	[389] = { 13, 18, 1454, 53, 50, 'Horde' }, -- Ragefire Chasm
	[36] = { 17, 24, 1436, 42, 72 }, -- The Deadmines
	[43] = { 17, 24, 1413, 46, 36 }, -- Wailing Caverns
	[33] = { 22, 30, 1421, 45, 68 }, -- Shadowfang Keep
	[48] = { 24, 32, 1440, 15, 15 }, -- Blackfathom Deeps
	[34] = { 24, 32, 1453, 42, 58, 'Alliance' }, -- The Stockade
	[189] = { 26, 45, 1420, 83, 32 }, -- Scarlet Monastery
	[90] = { 29, 38, 1426, 24, 40 }, -- Gnomeregan
	[47] = { 29, 38, 1413, 43, 90 }, -- Razorfen Kraul
	[129] = { 37, 46, 1413, 49, 94 }, -- Razorfen Downs
	[70] = { 41, 51, 1418, 44, 12 }, -- Uldaman
	[209] = { 44, 54, 1446, 39, 18 }, -- Zul'Farrak
	[349] = { 46, 55, 1443, 30, 62 }, -- Maraudon
	[109] = { 50, 56, 1435, 70, 53 }, -- Sunken Temple
	[230] = { 52, 60, 1427, 35, 84 }, -- Blackrock Depths
	[229] = { 55, 60, 1427, 35, 84 }, -- Blackrock Spire
	[429] = { 55, 60, 1444, 59, 44 }, -- Dire Maul
	[289] = { 58, 60, 1422, 69, 73 }, -- Scholomance
	[329] = { 58, 60, 1423, 30, 14 }, -- Stratholme
}
