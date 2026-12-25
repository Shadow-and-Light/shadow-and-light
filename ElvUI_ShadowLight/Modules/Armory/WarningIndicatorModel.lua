local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local Model = {}
SNL.ArmoryWarningIndicatorModel = Model
local function Table(value)
	return not E:IsSecretValue(value) and type(value) == 'table' and value
end
local function Text(value)
	return not E:IsSecretValue(value) and type(value) == 'string' and #value > 0 and #value <= 4096 and value
end
local function Number(value, low, high)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= low and value <= high and value
end
local function State(value, state)
	return not E:IsSecretValue(value) and value == state
end
local function EmptySockets(details)
	if not details or not State(details.state, 'ready') then
		return 0
	end
	local sockets = Table(details.sockets)
	if not sockets or not State(sockets.state, 'ready') then
		return 0
	end
	local count = Number(sockets.count, 0, 32)
	local entries = Table(sockets.entries)
	if not count or count ~= math.floor(count) or not entries then
		return 0
	end
	-- A complete declaration has exactly the declared integer array keys.
	local actual = 0
	for key in pairs(entries) do
		local index = Number(key, 1, count)
		if not index or index ~= math.floor(index) then
			return 0
		end
		actual = actual + 1
	end
	if actual ~= count then
		return 0
	end
	local empty = 0
	for index = 1, count do
		local entry = Table(entries[index])
		if not entry then
			return 0
		end
		if State(entry.state, 'empty') then
			if not Text(entry.socketType) or E:IsSecretValue(entry.icon) or entry.icon ~= nil then
				return 0
			end
			empty = empty + 1
		elseif State(entry.state, 'filled') then
			if not Number(entry.icon, 1, 2147483647) and not Text(entry.icon) then
				return 0
			end
		else
			return 0
		end
	end
	return empty
end
-- Both the inline label and the warning indicator require the same evidence.
function Model:IsEnchantMissing(slot)
	if not Table(slot) or not State(slot.state, 'ready') then
		return false
	end
	local enhancements = Table(slot.enhancements)
	local raw = enhancements and Table(enhancements.enchant)
	if not raw or not State(raw.eligible, true) or not State(raw.state, 'none') then
		return false
	end
	local id = raw.id
	if E:IsSecretValue(id) or (id ~= nil and id ~= 0) then
		return false
	end
	local details = Table(slot.details)
	if not details or not State(details.state, 'ready') then
		return false
	end
	-- A completed tooltip without a permanent enchant line leaves this
	-- detail unknown. A positive observation always overrides the link.
	local permanent = Table(details.enchant)
	if not permanent or not State(permanent.present, nil) then
		return false
	end
	return State(permanent.state, 'unknown') and State(permanent.text, nil) and State(permanent.sourceText, nil) and State(permanent.enchantID, nil)
end

-- Pure evaluation: every fact comes from the caller's validated observation.
function Model:Evaluate(gear, options)
	local result = { state = 'disabled', slots = {} }
	if not Table(options) or not State(options.enabled, true) then
		return result
	end
	result.state = 'unavailable'
	if
		not Table(gear)
		or not Text(gear.unit)
		or not Text(gear.guid)
		or not Table(gear.slots)
		or (not State(gear.status, 'ready') and not State(gear.status, 'partial') and not State(gear.status, 'loading'))
	then
		result.reason = 'invalid-snapshot'
		return result
	end
	result.unit, result.guid = gear.unit, gear.guid
	local enchants = State(options.missingEnchants, true)
	local sockets = State(options.emptySockets, true)
	for slotID = 1, 19 do
		local slot = Table(gear.slots[slotID])
		if slot then
			local fact = { missingEnchant = false, emptySocketCount = 0 }
			if State(slot.state, 'ready') then
				local details = Table(slot.details)
				if sockets then
					fact.emptySocketCount = EmptySockets(details)
				end
				if enchants then
					fact.missingEnchant = self:IsEnchantMissing(slot)
				end
			end
			result.slots[slotID] = fact
		end
	end
	result.state = 'ready'
	return result
end
