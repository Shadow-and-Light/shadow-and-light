local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local Names = {}
SNL.ArmoryEnchantNames = Names

-- Read-only lookup into the attributed private bundle, then optional installed
-- providers. No mutable database alias is exposed to armory consumers.
local providers = {
	{ major = 'LibGetEnchant-1.0-ShadowLight', locale = 'enUS' },
	{ major = 'LibGetEnchant-1.0-ReforgedArmory', locale = 'enUS' },
	{ major = 'LibGetEnchant-1.0', locale = 'unknown' },
}
local function Text(value, maximum)
	return not E:IsSecretValue(value) and type(value) == 'string' and #value > 0 and #value <= maximum and not value:find('[%z\1-\31\127|]') and value
end
local function ID(value)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value > 0 and value <= 9007199254740991 and value == math.floor(value) and value
end
local function Library(major)
	local stub = _G.LibStub
	local ok, lib
	if type(stub) == 'table' and type(stub.GetLibrary) == 'function' then
		ok, lib = pcall(stub.GetLibrary, stub, major, true)
	elseif type(stub) == 'function' then
		ok, lib = pcall(stub, major, true)
	else
		return
	end
	if ok and not E:IsSecretValue(lib) and type(lib) == 'table' and type(lib.GetEnchant) == 'function' then
		return lib
	end
end
local function Unknown(reason)
	return { state = 'unknown', reason = reason or 'not-in-database' }
end
function Names:GetCapabilities()
	local result = { available = false, localized = false, source = 'optional-installed-library' }
	for _, provider in ipairs(providers) do
		if Library(provider.major) then
			result.available, result.source, result.locale = true, provider.major, provider.locale
			return result
		end
	end
	return result
end
function Names:Resolve(enchantID, options)
	if E:IsSecretValue(enchantID) or E:IsSecretValue(options) then
		return { state = 'restricted' }
	end
	if not ID(enchantID) then
		return Unknown('invalid-enchant-id')
	end
	if type(options) ~= 'table' or E:IsSecretValue(options.detailsState) then
		return Unknown('invalid-context')
	end
	local state = options.detailsState
	if state == 'restricted' then
		return { state = 'restricted' }
	end
	if state == 'loading' then
		return { state = 'loading' }
	end
	-- An absent/unrecognized tooltip API does not invalidate an independently
	-- public serialized enchant ID. No scanner or alternate native read occurs.
	if state ~= 'ready' and state ~= 'unavailable' then
		return Unknown('invalid-context')
	end
	local available = false
	for _, provider in ipairs(providers) do
		local lib = Library(provider.major)
		if lib then
			available = true
			local ok, text = pcall(lib.GetEnchant, enchantID)
			if ok and E:IsSecretValue(text) then
				return { state = 'restricted' }
			end
			if ok and Text(text, 512) then
				return {
					state = 'ready',
					text = text,
					enchantID = enchantID,
					source = provider.major,
					locale = provider.locale,
					localized = false,
					fallback = true,
				}
			end
		end
	end
	return Unknown(available and 'not-in-database' or 'provider-unavailable')
end
function Names:ResolveLink(link, details)
	if E:IsSecretValue(link) or E:IsSecretValue(details) then
		return { state = 'restricted' }
	end
	if type(link) ~= 'string' or #link > 4096 or type(details) ~= 'table' then
		return Unknown('invalid-context')
	end
	if E:IsSecretValue(details.state) then
		return { state = 'restricted' }
	end
	local enchant = details.enchant
	if E:IsSecretValue(enchant) then
		return { state = 'restricted' }
	end
	if type(enchant) == 'table' then
		if E:IsSecretValue(enchant.state) or E:IsSecretValue(enchant.text) or E:IsSecretValue(enchant.sourceText) then
			return { state = 'restricted' }
		end
		if enchant.state == 'ready' and type(enchant.text) == 'string' and enchant.text ~= '' then
			return Unknown('tooltip-name-present')
		end
	end
	if link:find('[%z\1-\31\127]') then
		return Unknown('invalid-link')
	end
	local payload = link:match('^|c%x%x%x%x%x%x%x%x|H(item:[^|]+)|h[^|]*|h|r$') or link:match('^|H(item:[^|]+)|h[^|]*|h$') or link:match('^(item:[^|]+)$')
	if not payload then
		return Unknown('invalid-link')
	end
	local fields = {}
	for field in (payload:sub(6) .. ':'):gmatch('(.-):') do
		if #fields >= 128 or (field ~= '' and not field:match('^%-?%d+$')) then
			return Unknown('invalid-link')
		end
		fields[#fields + 1] = field
	end
	local item, raw = fields[1], fields[2]
	if not item or not ID(tonumber(item)) or not raw or not raw:match('^%d+$') then
		return Unknown('invalid-link')
	end
	return self:Resolve(tonumber(raw), { detailsState = details.state })
end
