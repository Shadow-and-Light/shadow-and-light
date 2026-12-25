local SNL = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

LP:AddMageDestination(32271, 32266, 'Alliance', { areaID = 3557 }) -- Exodar
LP:AddMageDestination(49359, 49360, 'Alliance', { areaID = 513 }) -- Theramore
LP:AddMageDestination(33690, 33691, 'Alliance', { areaID = 3703 }) -- Shattrath
LP:AddMageDestination(32272, 32267, 'Horde', { areaID = 3487 }) -- Silvermoon
LP:AddMageDestination(49358, 49361, 'Horde', { areaID = 75 }) -- Stonard
LP:AddMageDestination(35715, 35717, 'Horde', { areaID = 3703 }) -- Shattrath

tinsert(LP.PortItems, { id = 37863 }) -- Direbrew's Remote
tinsert(LP.EngineerItems, { id = 30542, toy = true, areaID = 3712 }) -- Area 52
tinsert(LP.EngineerItems, { id = 30544, toy = true, areaID = 3918 }) -- Toshley's Station
