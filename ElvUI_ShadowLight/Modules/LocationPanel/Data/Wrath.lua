local SNL = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

LP:AddMageDestination(53140, 53142) -- Dalaran
LP.Spells.DEATHKNIGHT = { 50977 } -- Death Gate

tinsert(LP.PortItems, { id = 52251 }) -- Jaina's Locket
tinsert(LP.PortItems, { id = 43824, toy = true }) -- The Schools of Arcane Magic - Mastery
tinsert(LP.EngineerItems, { id = 48933, toy = true, mapID = 113 }) -- Wormhole Generator: Northrend
