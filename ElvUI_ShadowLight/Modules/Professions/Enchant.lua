local SNL, _, E = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local milling = { wrath = true, cata = true, mists = true }
local prospecting = { tbc = true, wrath = true, cata = true, mists = true }

-- Modern crafting owns reagent/target allocation, quality and concentration.
-- Exposing that route is not a claim that a legacy spell can replace it.
function Pr:GetCraftingRoute(action)
	if action == 'enchant' then
		return 'native-profession-ui'
	end
	if action == 'mill' or action == 'prospect' then
		if (action == 'mill' and milling[SNL.Client]) or (action == 'prospect' and prospecting[SNL.Client]) then
			return 'learned-spell-cursor'
		end
		return (E.Retail or E.Forever) and 'native-profession-ui' or 'unsupported'
	end
	if action == 'disenchant' or action == 'lockpick' then
		return 'learned-spell-cursor'
	end
end
