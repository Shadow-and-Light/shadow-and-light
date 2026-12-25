local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local ACH = E.Libs.ACH

local DoesItemExist = C_Item and C_Item.DoesItemExistByID
local DoesSpellExist = C_Spell and C_Spell.DoesSpellExist
local IsSpellPassive = C_Spell and C_Spell.IsSpellPassive
local tinsert, tremove = table.insert, table.remove

local selected

local function CustomID(kind, value)
	if not T.PublicText(value) then
		return
	end

	local digits = value:match('^%s*(%d+)%s*$')
	if not digits then
		-- Accept one WoW link, including the named quality colors on newer clients.
		local link = value:gsub('^%s*|c%x%x%x%x%x%x%x%x', ''):gsub('^%s*|cn[%w_]+:', ''):gsub('|r%s*$', '')
		local tag, id, fields = link:match('^%s*|H(%a+):(%d+)([^|]*)|h[^|]*|h%s*$')
		if tag ~= kind and not (kind == 'item' and tag == 'toy') then
			return
		end
		if fields ~= '' and fields:sub(1, 1) ~= ':' then
			return
		end
		digits = id
	end

	local id = tonumber(digits)
	if not T.IsPublicInteger(id, 1, 2147483647) then
		return
	end
	local exists = kind == 'spell' and DoesSpellExist or kind == 'item' and DoesItemExist
	if exists then
		local valid = exists(id)
		if E:IsSecretValue(valid) or not valid then
			return
		end
	end
	if kind == 'spell' and IsSpellPassive then
		local passive = IsSpellPassive(id)
		if E:IsSecretValue(passive) or passive then
			return
		end
	end
	for _, entry in ipairs(E.global.snl.locationPanel.custom) do
		if type(entry) == 'table' and entry.kind == kind and entry.id == id then
			return nil, L['SNL_LOCATION_DUPLICATE']
		end
	end
	return id
end

local function AddDestination(kind, label, order)
	local input = ACH:Input(label, nil, order)
	input.get = function()
		return ''
	end
	input.validate = function(_, value)
		local id, err = CustomID(kind, value)
		return id and true or err or L['SNL_LOCATION_INVALID']
	end
	input.set = function(_, value)
		local id = CustomID(kind, value)
		if id then
			local entries = E.global.snl.locationPanel.custom
			tinsert(entries, { kind = kind, id = id })
			selected = kind .. ':' .. id
			LP:ForUpdateAll()
		end
	end
	return input
end

local function SavedIndex()
	for i, entry in ipairs(E.global.snl.locationPanel.custom) do
		if type(entry) == 'table' and (entry.kind == 'spell' or entry.kind == 'item') and T.IsPublicInteger(entry.id, 1, 2147483647) and entry.kind .. ':' .. entry.id == selected then
			return i
		end
	end
end

local function CustomOrder()
	local keys
	return SNL:OrderList(L['SNL_LOCATION_SAVED'], 8, function()
		keys = {}
		local values = {}
		for i, entry in ipairs(LP:CustomTravelEntries()) do
			local key = entry.kind .. ':' .. entry.id
			keys[i] = key
			local label = LP:TravelOptionName(key)
			values[i] = E.db.snl.locationPanel.travel.hidden[key] and ('|cff888888' .. label .. '|r') or label
		end
		return values
	end, function(from, to)
		if keys[from] and keys[to] then
			tinsert(keys, to, tremove(keys, from))
			E.db.snl.locationPanel.travel.customOrder = keys
			LP:ForUpdateAll()
		end
	end, function(index)
		selected = keys[index]
	end)
end

function LP:CustomTravelOptions()
	local group = ACH:Group(L['SNL_LOCATION_CUSTOM'], nil, 70)
	local args = group.args
	args.description = ACH:Description(L['SNL_LOCATION_CUSTOM_DESC'], 1)
	args.spell = AddDestination('spell', L['SNL_LOCATION_ADD_SPELL'], 2)
	args.item = AddDestination('item', LP.hasToys and L['SNL_LOCATION_ADD_TOY'] or L['SNL_LOCATION_ADD_ITEM'], 3)
	args.order = CustomOrder()
	args.order.hidden = function() return #E.global.snl.locationPanel.custom == 0 end
	args.saved = ACH:Select(L['SNL_LOCATION_DESTINATION'], nil, 9, function()
		local values = {}
		for _, entry in ipairs(LP:CustomTravelEntries()) do
			local key = entry.kind .. ':' .. entry.id
			local kind = entry.kind == 'item' and L['SNL_LOCATION_ITEM'] or L['SNL_LOCATION_SPELL']
			values[key] = format('%s  |cffaaaaaa%s %d|r', LP:TravelOptionName(key, true), kind, entry.id)
		end
		return values
	end, nil, 'double', function()
		return SavedIndex() and selected
	end, function(_, key)
		selected = key
	end, function()
		return #E.global.snl.locationPanel.custom == 0
	end)
	args.remove = ACH:Execute(L['SNL_LOCATION_REMOVE_BUTTON'], nil, 10, function()
		local index = SavedIndex()
		if index then
			tremove(E.global.snl.locationPanel.custom, index)
			selected = nil
			LP:ForUpdateAll()
		end
	end, nil, L['SNL_LOCATION_REMOVE'])
	args.remove.disabled = function() return not SavedIndex() end
	LP:TravelEntryControls(args, function() return SavedIndex() and selected end)
	return group
end
