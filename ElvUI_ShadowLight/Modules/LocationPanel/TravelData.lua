local SNL = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

-- Base destinations are shared. The TOC adds travel introduced by later expansions.
LP.Hearthstones = { { id = 6948 } }
LP.PortItems = {}
LP.EngineerItems = {
	{ id = 18984, toy = true, areaID = 2255 }, -- Dimensional Ripper - Everlook
	{ id = 18986, toy = true, areaID = 976 }, -- Ultrasafe Transporter: Gadgetzan
}

LP.Spells = {
	DRUID = { 18960 }, -- Teleport: Moonglade
	SHAMAN = { 556 }, -- Astral Recall
	teleports = { Alliance = {}, Horde = {} },
	portals = { Alliance = {}, Horde = {} },
	racials = {},
}

LP.SpellDestinations = {}

function LP:AddMageDestination(teleport, portal, faction, destination)
	self.SpellDestinations[teleport] = destination
	self.SpellDestinations[portal] = destination
	for side, spells in pairs(self.Spells.teleports) do
		if not faction or side == faction then
			tinsert(spells, teleport)
			tinsert(self.Spells.portals[side], portal)
		end
	end
end

LP:AddMageDestination(3561, 10059, 'Alliance', { areaID = 1519 }) -- Stormwind
LP:AddMageDestination(3562, 11416, 'Alliance', { areaID = 1537 }) -- Ironforge
LP:AddMageDestination(3565, 11419, 'Alliance', { areaID = 1657 }) -- Darnassus
LP:AddMageDestination(3563, 11418, 'Horde', { areaID = 1497 }) -- Undercity
LP:AddMageDestination(3566, 11420, 'Horde', { areaID = 1638 }) -- Thunder Bluff
LP:AddMageDestination(3567, 11417, 'Horde', { areaID = 1637 }) -- Orgrimmar
