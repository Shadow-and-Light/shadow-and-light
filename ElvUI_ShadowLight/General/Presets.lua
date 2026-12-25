local SNL, _, E = unpack(ElvUI_ShadowLight)
local Presets = {}
SNL.AuthorPresets = Presets
local layouts, order = {}, {}
local authors = { darth = 'Darth', repooc = 'Repooc' }
local gameTypes = { retail = 'standard', classic = 'vanilla', tbc = 'tbc', wrath = 'wrath', mists = 'mists', forever = 'camelot' }

local function Copy(value, seen)
	local kind = type(value)
	if kind == 'table' then
		assert(not seen[value], 'Cyclic preset data')
		seen[value] = true
		local result = {}
		for key, child in pairs(value) do
			assert(type(key) == 'string' or type(key) == 'number', 'Invalid preset key')
			result[key] = Copy(child, seen)
		end
		seen[value] = nil
		return result
	end
	assert(kind == 'string' or kind == 'boolean' or kind == 'number', 'Preset must contain data only')
	if kind == 'number' then
		assert(value == value and value > -math.huge and value < math.huge, 'Invalid preset number')
	end
	return value
end

local function Merge(target, patch)
	for key, value in pairs(patch) do
		if type(value) == 'table' then
			if type(target[key]) ~= 'table' then
				target[key] = {}
			end
			Merge(target[key], value)
		else
			target[key] = value
		end
	end
end

function Presets:Register(definition)
	assert(type(definition) == 'table' and type(definition.id) == 'string' and not layouts[definition.id], 'Invalid or duplicate preset')
	assert(authors[definition.author] and type(definition.name) == 'string', 'Invalid preset author/name')
	assert(type(definition.profile) == 'table' and type(definition.gameTypes) == 'table', 'Missing preset data/client scope')
	assert(not definition.profile.sle and not definition.profile.private and not definition.profile.global, 'Invalid preset scope')
	layouts[definition.id] = Copy(definition, {})
	order[#order + 1] = definition.id
end

function Presets:Get(id)
	local layout = layouts[id]
	if not layout then
		return
	end
	return { id = id, author = layout.author, name = layout.name, available = layout.gameTypes[gameTypes[SNL.Client] or 'unknown'] == true }
end

function Presets:List(author)
	local result = {}
	for _, id in ipairs(order) do
		if layouts[id].author == author then
			result[#result + 1] = self:Get(id)
		end
	end
	return result
end

function Presets:CurrentProfile()
	if E.data and type(E.data.GetCurrentProfile) == 'function' then
		return E.data:GetCurrentProfile()
	end
end

function Presets:Apply(id)
	if InCombatLockdown() then
		return false, 'combat'
	end
	local info, layout = self:Get(id), layouts[id]
	if not info or not info.available then
		return false, 'unavailable'
	end
	local distributor = E.Distributor
	if
		not E.data
		or type(E.data.SetProfile) ~= 'function'
		or type(E.data.GetCurrentProfile) ~= 'function'
		or not distributor
		or type(distributor.SetImportedProfile) ~= 'function'
		or not ElvDB
		or type(ElvDB.profiles) ~= 'table'
	then
		return false, 'backend'
	end
	local previous = self:CurrentProfile()
	if type(previous) ~= 'string' or not ElvDB.profiles[previous] then
		return false, 'backend'
	end
	local profile = Copy(layout.profile, {})
	local role = E.db.layoutSet
	profile.layoutSet = type(role) == 'string' and role ~= '' and role or 'dpsCaster'
	local patch = layout.roleProfiles and layout.roleProfiles[role]
	if patch then
		Merge(profile, Copy(patch, {}))
	end
	local base = 'S&L - ' .. authors[layout.author]
	local name, index = base, 1
	while ElvDB.profiles[name] do
		index = index + 1
		name = base .. ' (' .. index .. ')'
	end
	-- Use ElvUI's own import path: stage the complete profile before SetProfile
	-- fires OnProfileChanged. Private/global settings and other profiles stay intact.
	local ok = pcall(distributor.SetImportedProfile, distributor, 'profile', name, profile)
	if not ok or self:CurrentProfile() ~= name or not ElvDB.profiles[name] then
		if self:CurrentProfile() == name then
			pcall(E.data.SetProfile, E.data, previous)
		end
		if self:CurrentProfile() ~= name then
			-- AceDB also removes that profile's child-namespace data.
			if type(E.data.DeleteProfile) == 'function' then
				pcall(E.data.DeleteProfile, E.data, name, true)
			else
				ElvDB.profiles[name] = nil
			end
		end
		return false, 'failed'
	end
	return true, name
end
