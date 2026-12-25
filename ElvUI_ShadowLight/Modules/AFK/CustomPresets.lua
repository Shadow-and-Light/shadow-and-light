local SNL, _, E, _, _, P = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver

local function PresetName(name)
	if type(name) ~= 'string' then
		return
	end
	name = name:match('^%s*(.-)%s*$')
	if name ~= '' then
		return name
	end
end

local function FillDefaults(target, defaults)
	for key, value in pairs(defaults) do
		if target[key] == nil then
			target[key] = type(value) == 'table' and CopyTable(value) or value
		elseif type(value) == 'table' and type(target[key]) == 'table' then
			FillDefaults(target[key], value)
		end
	end
end

function S:GetCustomAFKPresets()
	local values = {}
	for name in pairs(E.global.snl.afkPresets) do
		values[name] = name
	end
	return values
end

function S:SaveCustomAFKPreset(name, overwrite)
	name = PresetName(name)
	if not name then
		return false
	end
	local presets = E.global.snl.afkPresets
	if overwrite and not presets[name] or not overwrite and presets[name] then
		return false
	end
	local snapshot = CopyTable(E.db.snl.afk)
	-- Presets describe appearance/layout; applying preserves the module's current enable state.
	snapshot.enable = nil
	presets[name] = snapshot
	return true
end

function S:DeleteCustomAFKPreset(name)
	name = PresetName(name)
	local presets = E.global.snl.afkPresets
	if not name or not presets[name] then
		return false
	end
	presets[name] = nil
	return true
end

function S:ApplyCustomAFKPreset(name)
	name = PresetName(name)
	local saved = name and E.global.snl.afkPresets[name]
	if not saved then
		return false
	end
	local profile = CopyTable(saved)
	-- Supply settings introduced after a snapshot was saved, without changing the stored preset.
	FillDefaults(profile, P.snl.afk)
	profile.enable = E.db.snl.afk.enable
	E.db.snl.afk = profile
	self:ForUpdateAll()
	return true
end
