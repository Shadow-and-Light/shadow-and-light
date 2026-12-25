local SNL, _, E, _, _, P = unpack(ElvUI_ShadowLight)
local function Current()
	local data = E.data
	if not data or type(data.GetCurrentProfile) ~= 'function' then
		return
	end
	local ok, name = pcall(data.GetCurrentProfile, data)
	if ok and not E:IsSecretValue(name) and type(name) == 'string' and name ~= '' then
		return name
	end
end
function SNL:GetSettingsCopyProfiles(sourceOnly)
	local profiles = {}
	for name, profile in pairs(_G.ElvDB and ElvDB.profiles or {}) do
		if
			not E:IsSecretValue(name)
			and type(name) == 'string'
			and not E:IsSecretValue(profile)
			and type(profile) == 'table'
			and (not sourceOnly or type(profile.snl) == 'table' or name == Current())
		then
			profiles[name] = name
		end
	end
	return profiles
end
local function Clone(value, seen, budget, depth)
	if E:IsSecretValue(value) then
		error('restricted settings')
	end
	local kind = type(value)
	if kind == 'nil' or kind == 'boolean' or kind == 'string' then
		return value
	end
	if kind == 'number' and value == value and value > -math.huge and value < math.huge then
		return value
	end
	if kind ~= 'table' or depth > 32 or seen[value] then
		error('invalid settings tree')
	end
	seen[value] = true
	local copy = {}
	for key, child in pairs(value) do
		budget.count = budget.count + 1
		if budget.count > 50000 or E:IsSecretValue(key) or (type(key) ~= 'string' and type(key) ~= 'number') then
			error('invalid settings key')
		end
		if type(key) == 'number' and (key ~= key or key <= -math.huge or key >= math.huge) then
			error('invalid settings key')
		end
		copy[key] = Clone(child, seen, budget, depth + 1)
	end
	seen[value] = nil
	return copy
end
local function ValidateShape(defaults, source)
	for key, value in pairs(source) do
		local expected = defaults[key]
		if expected ~= nil then
			if type(expected) ~= type(value) then
				error('settings type mismatch')
			end
			if type(expected) == 'table' then
				ValidateShape(expected, value)
			end
		end
	end
end
local function Overlay(target, source)
	for key, value in pairs(source) do
		if type(value) == 'table' and type(target[key]) == 'table' then
			Overlay(target[key], value)
		else
			target[key] = value
		end
	end
	return target
end
local function Replace(target, source)
	if type(target) ~= 'table' then
		target = {}
	end
	for key in pairs(target) do
		if source[key] == nil then
			target[key] = nil
		end
	end
	for key, value in pairs(source) do
		target[key] = type(value) == 'table' and Replace(target[key], value) or value
	end
	return target
end
function SNL:CopyProfileSettings(sourceName, targetName, section)
	if InCombatLockdown() then
		return false, 'combat'
	end
	if
		E:IsSecretValue(sourceName)
		or E:IsSecretValue(targetName)
		or E:IsSecretValue(section)
		or type(sourceName) ~= 'string'
		or type(targetName) ~= 'string'
		or type(section) ~= 'string'
	then
		return false, 'invalid-selection'
	end
	local current = Current()
	if not current or sourceName == targetName then
		return false, 'invalid-selection'
	end
	local profiles = _G.ElvDB and ElvDB.profiles
	local source = profiles and profiles[sourceName]
	local target = profiles and profiles[targetName]
	if type(source) ~= 'table' or type(target) ~= 'table' then
		return false, 'profile-unavailable'
	end
	if sourceName == current then
		source = E.db
	end
	if targetName == current then
		target = E.db
	end
	if type(source) ~= 'table' or type(target) ~= 'table' or type(source.snl) ~= 'table' then
		return false, 'source-unavailable'
	end
	local defaults = P and P.snl
	if type(defaults) ~= 'table' or (section ~= 'all' and type(defaults[section]) ~= 'table') then
		return false, 'invalid-section'
	end
	local base = section == 'all' and defaults or defaults[section]
	local selected = section == 'all' and source.snl or source.snl[section]
	if selected ~= nil and type(selected) ~= 'table' then
		return false, 'invalid-source'
	end
	-- Build and validate the complete detached snapshot before changing the target.
	local ok, snapshot = pcall(function()
		local budget = { count = 0 }
		local copiedDefaults = Clone(base, {}, budget, 0)
		local copiedSource = Clone(selected or {}, {}, budget, 0)
		ValidateShape(copiedDefaults, copiedSource)
		return Overlay(copiedDefaults, copiedSource)
	end)
	if not ok then
		return false, 'invalid-source'
	end
	if type(target.snl) ~= 'table' then
		target.snl = {}
	end
	if section == 'all' then
		target.snl = Replace(target.snl, snapshot)
	else
		target.snl[section] = Replace(target.snl[section], snapshot)
	end
	if targetName == current then
		local refreshed = pcall(E.UpdateAll, E)
		if not refreshed then
			return true, 'refresh-failed'
		end
	end
	return true
end
