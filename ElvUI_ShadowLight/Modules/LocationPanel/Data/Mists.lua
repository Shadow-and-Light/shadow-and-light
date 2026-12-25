local SNL = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

LP:AddMageDestination(88342, 88345, 'Alliance', { mapID = 244 }) -- Tol Barad
LP:AddMageDestination(88344, 88346, 'Horde', { mapID = 244 }) -- Tol Barad
LP:AddMageDestination(132621, 132620, 'Alliance', { mapID = 390 }) -- Vale of Eternal Blossoms
LP:AddMageDestination(132627, 132626, 'Horde', { mapID = 390 }) -- Vale of Eternal Blossoms
LP:AddMageDestination(120145, 120146) -- Ancient Dalaran
LP.Spells.MONK = { 126892, 126895 } -- Zen Pilgrimage and Return
tinsert(LP.Spells.DRUID, 147420) -- One With Nature

LP.Spells.challenge = {
	131204, -- Temple of the Jade Serpent (Path of the Jade Serpent)
	131205, -- Stormstout Brewery (Path of the Stout Brew)
	131206, -- Shado-Pan Monastery (Path of the Shado-Pan)
	131222, -- Mogu'shan Palace (Path of the Mogu King)
	131225, -- Gate of the Setting Sun (Path of the Setting Sun)
	131231, -- Scarlet Halls (Path of the Scarlet Blade)
	131229, -- Scarlet Monastery (Path of the Scarlet Mitre)
	131232, -- Scholomance (Path of the Necromancer)
	131228, -- Siege of Niuzao (Path of the Black Ox)
}

tinsert(LP.Hearthstones, { id = 54452, toy = true }) -- Ethereal Portal
tinsert(LP.Hearthstones, { id = 64488, toy = true }) -- The Innkeeper's Daughter
tinsert(LP.Hearthstones, { id = 93672, toy = true }) -- Dark Portal
tinsert(LP.PortItems, { id = 58487 }) -- Potion of Deepholm
tinsert(LP.PortItems, { id = 64457 }) -- The Last Relic of Argus
tinsert(LP.PortItems, { id = 95567, toy = true }) -- Kirin Tor Beacon
tinsert(LP.PortItems, { id = 95568, toy = true }) -- Sunreaver Beacon
tinsert(LP.PortItems, { id = 87548 }) -- Pandaria Archaeology
tinsert(LP.EngineerItems, { id = 87215, toy = true, mapID = 424 }) -- Wormhole Generator: Pandaria
