local SNL, _, E = unpack(ElvUI_ShadowLight)

local pages = { Character = 'character', Inspect = 'inspect' }
local AceAddon = LibStub('AceAddon-3.0')
local leaves = {
	ilvl = 'showItemLevel',
	enchant = 'showEnchants',
	gem = 'showGems',
	durability = false,
	quality = false,
	decoration = false,
	appearance = false,
	warningIndicator = false,
	modelStyle = false,
	stats = false,
	layout = false,
	controls = false,
}

-- ReforgedArmory owns an enabled Character/Inspect customization section.
-- ElvUI conflicts require an explicit user action; status checks never mutate.
function SNL:GetArmoryElementStatus(which, element)
	local page = pages[which]
	if not page then
		return false, 'unsupported-page', false
	end
	local elvuiLeaf = leaves[element]
	if elvuiLeaf == nil or ((element == 'durability' or element == 'stats') and which ~= 'Character') then
		return false, 'unsupported-element', false
	end
	local db = E.db
	local armory = db and db.snl and db.snl.armory
	local options = armory and armory[page]
	if not options or not options.enable then
		return false, 'disabled', false
	end
	-- Character layout belongs to the page master, not an optional feature.
	if element ~= 'layout' and (not options[element] or not options[element].enable) then
		return false, 'disabled', false
	end

	-- Current ReforgedArmory is a standalone AceDB addon. Inspect its active
	-- profile, never an ElvUI saved profile or a guessed global database profile.
	local addon = AceAddon.GetAddon and AceAddon:GetAddon('ReforgedArmory', true)
	local active = addon and addon.Initialized and (not addon.IsEnabled or addon:IsEnabled())
	local profile = active and addon.Database and addon.Database.profile
	local other = profile and profile[page]
	if other and other.enable then
		return false, 'reforgedarmory', true
	end
	-- ElvUI's ToggleItemLevelInfo skips Era and TBC even with its defaults enabled.
	local itemLevel = not (E.Classic or E.TBC) and db.general and db.general.itemLevel
	local display = which == 'Character' and 'displayCharacterInfo' or 'displayInspectInfo'
	if elvuiLeaf and itemLevel and itemLevel[display] and itemLevel[elvuiLeaf] then
		return false, 'elvui', true
	end
	return true, 'active', true
end

function SNL:GetArmoryItemLevelStatus(which)
	return self:GetArmoryElementStatus(which, 'ilvl')
end

function SNL:GetArmoryPageStatus(which)
	local requested, firstReason = false, 'disabled'
	for _, element in ipairs({
		'ilvl',
		'enchant',
		'gem',
		'durability',
		'quality',
		'decoration',
		'appearance',
		'warningIndicator',
		'modelStyle',
		'stats',
		'layout',
		'controls',
	}) do
		local active, reason, configured = self:GetArmoryElementStatus(which, element)
		if active then
			return true, 'active', true
		end
		if configured then
			requested, firstReason = true, reason
		end
	end
	return false, firstReason, requested
end

function SNL:ResolveArmoryElvUIConflict(which, element)
	element = element or 'ilvl'
	local _, reason = self:GetArmoryElementStatus(which, element)
	if reason ~= 'elvui' then
		return false, reason
	end
	local misc = E.Misc
	if not misc or type(misc.ToggleItemLevelInfo) ~= 'function' then
		return false, 'refresh-unavailable'
	end
	-- Each leaf is shared between pages. The explicit options action discloses
	-- that scope; other leaves, page masters and providers remain unchanged.
	E.db.general.itemLevel[leaves[element]] = false
	misc:ToggleItemLevelInfo(nil, true) -- same refresh used by ElvUI's own setter
	self.Armory:ForUpdateAll()
	return true
end
