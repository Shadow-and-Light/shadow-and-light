local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local Model = {}
SNL.ArmoryStatsModel = Model
local UnitHasPowerType = UnitHasPowerType

-- Only supplement what the native pane already displays.
local defaultRows = E.Retail and { health = true, power = true, runSpeed = true } or E.Forever and { manaRegen = true }

local function Finite(value)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value > -math.huge and value < math.huge
end
local function Read(fn, index, ...)
	if type(fn) ~= 'function' then
		return nil, 'unsupported'
	end
	local ok, value, second = pcall(fn, ...)
	if not ok then
		return nil, 'unknown'
	end
	if index == 2 then
		value = second
	end
	-- Only direct readings can be passed through to a secret-aware display API.
	-- Keep them out of the numeric values used by sums and school comparisons.
	if E:IsSecretValue(value) then
		return nil, 'unknown', value
	end
	if not Finite(value) then
		return nil, 'unknown'
	end
	return value, 'ready'
end
local function Direct(fn, index, ...)
	local args = { ... }
	return function()
		return Read(_G[fn], index or 1, unpack(args))
	end
end
local function Sum(fn)
	return function()
		if type(_G[fn]) ~= 'function' then
			return nil, 'unsupported'
		end
		local ok, base, positive, negative = pcall(_G[fn], 'player')
		if not ok or not Finite(base) or not Finite(positive) or not Finite(negative) then
			return nil, 'unknown'
		end
		local total = base + positive + negative
		if not Finite(total) then
			return nil, 'unknown'
		end
		return math.max(0, total), 'ready'
	end
end
local function SchoolMinimum(fn)
	return function()
		local schools = _G.MAX_SPELL_SCHOOLS
		if not Finite(schools) or schools < 2 or schools > 16 or schools ~= math.floor(schools) then
			return nil, 'unsupported'
		end
		local minimum
		for school = 2, schools do
			local value, state = Read(_G[fn], 1, school)
			if state ~= 'ready' then
				return nil, state
			end
			minimum = minimum and math.min(minimum, value) or value
		end
		return minimum, 'ready'
	end
end
local catalog = {}
local function Add(id, label, unit, api, read, constant)
	catalog[#catalog + 1] = {
		id = id,
		label = label,
		unit = unit,
		api = api,
		read = read or Direct(api),
		constant = constant,
		defaultVisible = defaultRows and defaultRows[id] == true or false,
	}
end
for i, id in ipairs({ 'strength', 'agility', 'stamina', 'intellect', 'spirit' }) do
	Add(id, 'SPELL_STAT' .. i .. '_NAME', 'points', 'UnitStat', Direct('UnitStat', 2, 'player', i))
end
Add('health', 'Health', 'points', 'UnitHealthMax', Direct('UnitHealthMax', 1, 'player'))
Add('power', 'Power', 'points', 'UnitPowerMax', Direct('UnitPowerMax', 1, 'player'))
Add('armor', 'SNL_STATS_EFFECTIVE_ARMOR', 'points', 'UnitArmor', Direct('UnitArmor', 2, 'player'))
Add('attackPower', 'SNL_STATS_MELEE_AP', 'points', 'UnitAttackPower', Sum('UnitAttackPower'))
Add('rangedAttackPower', 'SNL_STATS_RANGED_AP', 'points', 'UnitRangedAttackPower', Sum('UnitRangedAttackPower'))
Add('spellBonus', 'Spell Power', 'points', 'GetSpellBonusDamage', SchoolMinimum('GetSpellBonusDamage'), 'MAX_SPELL_SCHOOLS')
Add('healingBonus', 'SNL_STATS_HEALING_BONUS', 'points', 'GetSpellBonusHealing')
Add('meleeCrit', 'SNL_STATS_MELEE_CRIT', 'percent', 'GetCritChance')
Add('rangedCrit', 'SNL_STATS_RANGED_CRIT', 'percent', 'GetRangedCritChance')
Add('spellCrit', 'Spell Crit', 'percent', 'GetSpellCritChance', SchoolMinimum('GetSpellCritChance'), 'MAX_SPELL_SCHOOLS')
Add('haste', 'SNL_STATS_HASTE', 'percent', 'GetHaste')
for _, kind in ipairs({ 'MELEE', 'RANGED', 'SPELL' }) do
	local constant = 'CR_HASTE_' .. kind
	Add('hasteRating' .. kind, 'SNL_STATS_' .. kind .. '_HASTE_RATING', 'rating', 'GetCombatRating', function()
		return Read(_G.GetCombatRating, 1, _G[constant])
	end, constant)
end
Add('mastery', 'STAT_MASTERY', 'percent', 'GetMasteryEffect')
Add('versatility', 'SNL_STATS_VERSATILITY', 'percent', 'GetCombatRatingBonus', function()
	local a, aState = Read(_G.GetCombatRatingBonus, 1, _G.CR_VERSATILITY_DAMAGE_DONE)
	local b, bState = Read(_G.GetVersatilityBonus, 1, _G.CR_VERSATILITY_DAMAGE_DONE)
	if aState ~= 'ready' then
		return nil, aState
	end
	if bState ~= 'ready' then
		return nil, bState
	end
	local value = a + b
	return Finite(value) and value or nil, Finite(value) and 'ready' or 'unknown'
end, 'CR_VERSATILITY_DAMAGE_DONE')
Add('leech', 'STAT_LIFESTEAL', 'percent', 'GetLifesteal')
Add('avoidance', 'STAT_AVOIDANCE', 'percent', 'GetAvoidance')
Add('speedBonus', 'SNL_STATS_SPEED_BONUS', 'percent', 'GetSpeed')
Add('dodge', 'DODGE', 'percent', 'GetDodgeChance')
Add('parry', 'PARRY', 'percent', 'GetParryChance')
Add('block', 'BLOCK', 'percent', 'GetBlockChance')
Add('manaRegen', 'SNL_STATS_MANA_REGEN', 'perSecond', 'GetManaRegen', function()
	if not UnitHasPowerType('player', Enum.PowerType.Mana) then
		return nil, 'unsupported'
	end
	return Read(_G.GetManaRegen, 2)
end)
Add('runSpeed', 'SNL_STATS_RUN_SPEED', 'percent', 'GetUnitSpeed', function()
	local base = _G.BASE_MOVEMENT_SPEED
	if not Finite(base) or base <= 0 then
		return nil, 'unsupported'
	end
	local speed, state, displayValue = Read(_G.GetUnitSpeed, 2, 'player')
	if state ~= 'ready' then
		return nil, state, displayValue
	end
	local value = speed / base * 100
	return Finite(value) and value or nil, Finite(value) and 'ready' or 'unknown'
end, 'BASE_MOVEMENT_SPEED')
local function Supported(entry)
	-- Keep Spirit's catalog position stable. Forever already supplies that row.
	if not defaultRows or entry.id == 'spirit' then
		return false, 'client'
	end
	if type(_G[entry.api]) ~= 'function' then
		return false, 'api'
	end
	if entry.id == 'versatility' and type(_G.GetVersatilityBonus) ~= 'function' then
		return false, 'api'
	end
	if entry.constant and not Finite(_G[entry.constant]) then
		return false, 'constant'
	end
	if entry.constant == 'MAX_SPELL_SCHOOLS' then
		local value = _G.MAX_SPELL_SCHOOLS
		if value < 2 or value > 16 or value ~= math.floor(value) then
			return false, 'constant'
		end
	elseif entry.constant == 'BASE_MOVEMENT_SPEED' and _G.BASE_MOVEMENT_SPEED <= 0 then
		return false, 'constant'
	elseif entry.constant and entry.constant:match('^CR_') then
		local value = _G[entry.constant]
		if value < 0 or value > 1000 or value ~= math.floor(value) then
			return false, 'constant'
		end
	end
	return true
end
local function Label(entry)
	-- These shared labels live in load-on-demand ElvUI Options. Blizzard's
	-- localized globals keep runtime rows translated before Options is opened.
	local native = entry.label == 'Health' and 'HEALTH' or entry.label == 'Power' and 'POWER' or entry.label
	local value = _G[native]
	if E:IsSecretValue(value) or type(value) ~= 'string' then
		value = L and L[entry.label]
	end
	if E:IsSecretValue(value) or type(value) ~= 'string' then
		return entry.id
	end
	return value:gsub('[%c]', ' '):gsub('|', '||')
end
local descriptions = {
	runSpeed = 'SNL_STATS_RUN_SPEED_DESC',
	manaRegen = 'SNL_STATS_MANA_REGEN_DESC',
	spellBonus = 'SNL_STATS_SPELL_BONUS_DESC',
	spellCrit = 'SNL_STATS_SPELL_CRIT_DESC',
	versatility = 'SNL_STATS_VERSATILITY_DESC',
	hasteRatingMELEE = 'SNL_STATS_MELEE_HASTE_RATING_DESC',
	hasteRatingRANGED = 'SNL_STATS_RANGED_HASTE_RATING_DESC',
	hasteRatingSPELL = 'SNL_STATS_SPELL_HASTE_RATING_DESC',
}
local function Description(entry)
	local key = descriptions[entry.id]
	if not key then
		return
	end
	local value = L and L[key]
	if not E:IsSecretValue(value) and type(value) == 'string' and value ~= key then
		return value:gsub('[%c]', ' '):gsub('|', '||')
	end
end
local function PowerLabel(fallback)
	if type(_G.UnitPowerType) ~= 'function' then
		return fallback
	end
	local ok, _, token = pcall(_G.UnitPowerType, 'player')
	if not ok or E:IsSecretValue(token) or type(token) ~= 'string' or not token:match('^[A-Z_]+$') then
		return fallback
	end
	local label = _G[token]
	if E:IsSecretValue(label) or type(label) ~= 'string' or label == '' then
		return fallback
	end
	return label:gsub('[%c]', ' '):gsub('|', '||')
end
function Model:GetCatalog()
	local rows = {}
	for order, entry in ipairs(catalog) do
		local supported, reason = Supported(entry)
		rows[#rows + 1] = {
			id = entry.id,
			label = Label(entry),
			description = Description(entry),
			unit = entry.unit,
			order = order,
			supported = supported,
			reason = reason,
			defaultVisible = entry.defaultVisible,
		}
	end
	return rows
end
local function SortRows(a, b)
	return a.order == b.order and a.catalogOrder < b.catalogOrder or a.order < b.order
end
function Model:Snapshot(unit, options)
	local snapshot = { status = 'disabled', rows = {}, byID = {} }
	if E:IsSecretValue(options) or type(options) ~= 'table' or E:IsSecretValue(options.enable) or options.enable ~= true then
		return snapshot
	end
	snapshot.status, snapshot.scope, snapshot.client = 'unavailable', 'player', SNL.Client
	if E:IsSecretValue(unit) or unit ~= 'player' then
		snapshot.reason = 'unsupported-unit'
		return snapshot
	end
	if not defaultRows then
		snapshot.reason = 'unsupported-client'
		return snapshot
	end
	local guid = _G.UnitGUID('player')
	if E:IsSecretValue(guid) or type(guid) ~= 'string' or guid == '' then
		snapshot.reason = 'unit-unavailable'
		return snapshot
	end
	local settings = not E:IsSecretValue(options.rows) and type(options.rows) == 'table' and options.rows or {}
	local useDefaults = not E:IsSecretValue(options.useDefaults) and options.useDefaults == true
	local partial = false
	for order, entry in ipairs(catalog) do
		local config = settings[entry.id]
		if E:IsSecretValue(config) or type(config) ~= 'table' then
			config = nil
		end
		local hidden = config and config.hidden
		if E:IsSecretValue(hidden) or type(hidden) ~= 'boolean' then
			hidden = nil
		end
		if hidden == false or (hidden ~= true and (not useDefaults or entry.defaultVisible)) then
			local supported, reason = Supported(entry)
			local value, state, displayValue
			if supported then
				value, state, displayValue = entry.read()
			else
				state = 'unsupported'
			end
			local requestedOrder = config and config.order
			if not Finite(requestedOrder) or requestedOrder < 1 or requestedOrder > 1000 then
				requestedOrder = order
			end
			local label = Label(entry)
			if entry.id == 'power' then
				label = PowerLabel(label)
			end
			local row = {
				id = entry.id,
				label = label,
				unit = entry.unit,
				order = requestedOrder,
				catalogOrder = order,
				state = state,
				value = value,
				displayValue = displayValue,
				reason = reason,
				description = Description(entry),
			}
			if state == 'unknown' then
				partial = true
			end
			-- Keep diagnostics separate from the visible list. Inapplicable stats
			-- such as Retail Spirit never become an "Unsupported" character row.
			if state ~= 'unsupported' then
				snapshot.rows[#snapshot.rows + 1] = row
			end
			snapshot.byID[entry.id] = row
		end
	end
	local final = _G.UnitGUID('player')
	if E:IsSecretValue(final) or final ~= guid then
		snapshot.rows, snapshot.byID = {}, {}
		snapshot.reason = 'unit-changed'
		return snapshot
	end
	table.sort(snapshot.rows, SortRows)
	snapshot.guid, snapshot.status = guid, partial and 'partial' or 'ready'
	return snapshot
end
