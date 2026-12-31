local SNL, _, E = unpack(ElvUI_ShadowLight)
local utf8sub = string.utf8sub
local Text = { MAX_RULES = 100 }
SNL.ArmoryEnchantText = Text
local clients = { retail = true, classic = true, tbc = true, wrath = true, cata = true, mists = true, forever = true }
local locales = {
	enUS = true,
	deDE = true,
	esES = true,
	esMX = true,
	frFR = true,
	itIT = true,
	koKR = true,
	ptBR = true,
	ruRU = true,
	trTR = true,
	zhCN = true,
	zhTW = true,
}
local qualityPattern = '|A:Professions%-[^|]-Quality[^|]-|a'
-- Locale-dependent Lua control and whitespace classes can match individual UTF-8 bytes.
local function String(value, maximum, empty)
	return not E:IsSecretValue(value) and type(value) == 'string' and #value <= maximum and (empty or value ~= '') and not value:find('[%z\1-\31\127]')
end
local function ID(value)
	if E:IsSecretValue(value) then
		return
	end
	if type(value) == 'string' then
		if #value > 10 or not value:match('^%d+$') then
			return
		end
		value = tonumber(value)
	end
	if type(value) == 'number' and value == value and value > 0 and value <= 2147483647 and value % 1 == 0 then
		return value
	end
end
function Text:ValidateRule(rule)
	if E:IsSecretValue(rule) or type(rule) ~= 'table' then
		return false, 'invalid-rule'
	end
	if E:IsSecretValue(rule.enabled) or (rule.enabled ~= nil and type(rule.enabled) ~= 'boolean') then
		return false, 'invalid-enabled'
	end
	if E:IsSecretValue(rule.kind) or (rule.kind ~= 'id' and rule.kind ~= 'exact' and rule.kind ~= 'contains') then
		return false, 'invalid-kind'
	end
	if rule.kind == 'id' then
		if not ID(rule.match) then
			return false, 'invalid-id'
		end
	elseif not String(rule.match, 256) then
		return false, 'invalid-match'
	end
	if not String(rule.replacement, 512, true) then
		return false, 'invalid-replacement'
	end
	if E:IsSecretValue(rule.locale) or (rule.locale ~= nil and rule.locale ~= '*' and not locales[rule.locale]) then
		return false, 'invalid-locale'
	end
	if E:IsSecretValue(rule.client) or (rule.client ~= nil and rule.client ~= '*' and not clients[rule.client]) then
		return false, 'invalid-client'
	end
	return true
end
local function Clean(value)
	return value:gsub(qualityPattern, ''):gsub('|cn[^|]-:', ''):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):match('^ *(.-) *$')
end
local function EffectName(value, locale)
	if locale == 'ptBR' then
		-- Brazilian Portuguese puts the slot last, e.g. "Encantamento das Raízes - Botas".
		local effect = value:match('^Encantamento d[aeo]s? (.+) %- .+$')
		if effect then
			return effect
		end
	elseif locale == 'esES' or locale == 'esMX' then
		local effect = value:match('^Encantar .-: *(.+)$')
		if effect then
			return effect
		end
	end
	return value:match('^.- +– +(.+)$') or value:match('^.- +%- +(.+)$') or value
end

local function ShortWord(word)
	return utf8sub(word, 1, 5)
end

local function Replace(value, find, replacement)
	local parts, start, length = {}, 1, 0
	while true do
		local first, last = value:find(find, start, true)
		if not first then
			local tail = value:sub(start)
			length = length + #tail
			if length > 2048 then
				return
			end
			parts[#parts + 1] = tail
			return table.concat(parts)
		end
		local before = value:sub(start, first - 1)
		length = length + #before + #replacement
		if length > 2048 then
			return
		end
		parts[#parts + 1] = before
		parts[#parts + 1] = replacement
		start = last + 1
	end
end
function Text:Format(original, enchantID, rules, options)
	local result = { state = 'unknown', matchedRules = {} }
	if E:IsSecretValue(original) then
		result.state = 'restricted'
		return result
	end
	if original ~= nil and not String(original, 4096, true) then
		return result
	end
	options = not E:IsSecretValue(options) and type(options) == 'table' and options or {}
	local showQuality = E:IsSecretValue(options.showQuality) or options.showQuality ~= false
	local enabled = not E:IsSecretValue(options.enabled) and options.enabled == true
	local locale = not E:IsSecretValue(options.locale) and options.locale or nil
	local client = not E:IsSecretValue(options.client) and options.client or nil
	if locale == nil then
		locale = _G.GetLocale() or 'enUS'
	end
	if client == nil then
		client = SNL.Client
	end
	if not String(locale, 16) then
		locale = 'unknown'
	end
	if not String(client, 16) then
		client = 'unknown'
	end
	local id = ID(enchantID)
	local quality = original and original:match(qualityPattern)
	local value = original and Clean(original)
	result.original = original
	if enabled and not E:IsSecretValue(rules) and type(rules) == 'table' then
		for index = 1, self.MAX_RULES do
			local rule = rules[index]
			if not E:IsSecretValue(rule) and rule == nil then
				break
			end
			if
				not E:IsSecretValue(rule)
				and type(rule) == 'table'
				and not E:IsSecretValue(rule.enabled)
				and rule.enabled ~= false
				and self:ValidateRule(rule)
				and (rule.locale == nil or rule.locale == '*' or rule.locale == locale)
				and (rule.client == nil or rule.client == '*' or rule.client == client)
			then
				local direct = (rule.kind == 'id' and id and id == ID(rule.match)) or (rule.kind == 'exact' and value and value == rule.match)
				if direct then
					value = rule.replacement
					result.ruleIndex = index
					result.matchedRules[#result.matchedRules + 1] = index
					break
				elseif rule.kind == 'contains' and value and value:find(rule.match, 1, true) then
					local replaced = Replace(value, rule.match, rule.replacement)
					if replaced then
						value = replaced
						result.ruleIndex = index
						result.matchedRules[#result.matchedRules + 1] = index
					else
						result.reason = 'output-too-long'
					end
				end
			end
		end
	end
	local mode = options.textFormat
	local changed = false
	if value and not result.ruleIndex and (mode == 'NO_PREFIX' or mode == 'ABBREVIATED') and not value:find('|', 1, true) then
		local name = EffectName(value, locale)
		if mode == 'ABBREVIATED' and locale ~= 'zhCN' and locale ~= 'zhTW' and locale ~= 'koKR' then
			name = name:gsub('[%a\128-\255]+', ShortWord)
		end
		changed = name ~= value
		value = name
	end
	if result.ruleIndex or changed then
		-- Preserve only an observed quality token, once. Never infer rank from
		-- enchant ID, item rarity, or a replacement string.
		value = value:gsub(qualityPattern, ''):gsub(' +$', '')
		if showQuality and quality and value ~= '' then
			value = value .. ' ' .. quality
		end
	elseif original ~= nil then
		value = showQuality and original or original:gsub(qualityPattern, ''):gsub(' +$', '')
	end
	if value ~= nil then
		result.state = 'ready'
		result.text = value
	end
	return result
end
