local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local LP, ACH = SNL.LocationPanel, E.Libs.ACH
local tinsert, tremove = table.insert, table.remove

-- Keep mouse shortcuts consistent across the travel lists.
function LP:TravelOrderList(name, order, values, move, toggle, selectEntry)
	return SNL:OrderList(name, order, values, move, function(index, mouse)
		if mouse == 'RightButton' and IsShiftKeyDown() then
			if move and index ~= 1 then move(index, 1) end
		elseif mouse == 'RightButton' then
			toggle(index)
		elseif mouse == 'LeftButton' and selectEntry then
			selectEntry(index)
		end
	end)
end

local function AddItems(rows, items, toysOnly)
	for _, item in ipairs(items) do
		if not toysOnly or item.toy then
			local key = 'item:' .. item.id
			tinsert(rows, { key = key, text = LP:TravelOptionName(key), areaID = item.areaID, mapID = item.mapID })
		end
	end
end

local function DestinationRows(category, categories)
	local rows = {}
	if category == 'items' then
		-- All Hearthstone toys share this position in the Items section.
		rows[1] = { key = 'hearthstone', text = LP:TravelOptionName('item:6948', true) }
		AddItems(rows, LP.PortItems)
	elseif category == 'hearthstones' then
		AddItems(rows, LP.Hearthstones, true)
	elseif category == 'engineering' then
		AddItems(rows, LP.EngineerItems)
	else
		local flyouts, learned
		if LP.GetTravelFlyouts then
			flyouts, learned = LP:GetTravelFlyouts(true)
		end
		rows = LP:TravelSpellRows(category, flyouts, learned)
		if category == 'spells' then
			for _, key in ipairs({ 'challenge', 'teleports', 'portals' }) do
				if categories[key] then tinsert(rows, { key = key, text = categories[key] }) end
			end
		end
	end
	return rows
end

-- Preserve the positions of spells known only by other characters on this profile.
local function MoveDestination(order, rows, from, to)
	if not rows[from] or not rows[to] or from == to then return end
	local positions = {}
	for i, key in ipairs(order) do
		positions[key] = i
	end
	for _, row in ipairs(rows) do
		if not positions[row.key] then
			tinsert(order, row.key)
			positions[row.key] = #order
		end
	end
	tinsert(order, positions[rows[to].key], tremove(order, positions[rows[from].key]))
	LP:ForUpdateAll()
end

local function OrderCategories()
	local categories = { engineering = L['SNL_LOCATION_ENGINEERING'] }
	if #LP.PortItems > 0 then categories.items = ITEMS end
	if LP.hasToys and #LP.Hearthstones > 1 then
		categories.hearthstones = L['SNL_LOCATION_HEARTHSTONES']
	end
	if LP.Spells[E.myclass] or LP.Spells.racials[E.myrace] or E.myclass == 'MAGE' then
		categories.spells = SPELLS
	end
	if LP.Spells.challenge then
		categories.challenge = E.Retail and L['SNL_LOCATION_PATHS'] or CHALLENGE_MODE
	end
	if E.myclass == 'MAGE' then
		categories.teleports, categories.portals = L['Teleports'], L['Portals']
	end
	return categories
end

function LP:DestinationOrderOptions()
	local categories = OrderCategories()
	local category = categories.challenge and 'challenge' or categories.items and 'items' or 'engineering'
	local group = ACH:Group(L['SNL_LOCATION_DESTINATION_ORDER'], nil, 23)
	group.inline = true
	local args = group.args

	local function CurrentList()
		return E.db.snl.locationPanel.travel.lists[category]
	end
	local function SortModes()
		local modes = { DEFAULT = DEFAULT, NAME = L['Name'], CUSTOM = CUSTOM }
		if E.Retail and category == 'challenge' then modes.SEASON = L['SNL_LOCATION_SEASON_FIRST'] end
		return modes
	end
	args.category = ACH:Select(L['SNL_LOCATION_CATEGORY'], nil, 1, categories, nil, 'double', function()
		return category
	end, function(_, value)
		category = value
	end)
	args.sort = ACH:Select(L['Sort By'], L['SNL_LOCATION_SORT_DESC'], 2, SortModes, nil, nil, function()
		return CurrentList().sort
	end, function(_, value)
		CurrentList().sort = value
		LP:ForUpdateAll()
	end)
	if categories.hearthstones then
		local function HideToys()
			return category ~= 'hearthstones'
		end
		args.randomHearthstone = ACH:Toggle(L['SNL_LOCATION_RANDOM'], L['SNL_LOCATION_RANDOM_DESC'], 3)
		args.randomHearthstone.hidden = HideToys
		args.hearthstoneHelp = ACH:Description(L['SNL_LOCATION_HEARTHSTONES_DESC'], 4)
		args.hearthstoneHelp.hidden = HideToys
	end
	if E.Retail then
		args.seasonHelp = ACH:Description(L['SNL_LOCATION_SEASON_FIRST_DESC'], 5)
		args.seasonHelp.hidden = function()
			return category ~= 'challenge' or CurrentList().sort ~= 'SEASON'
		end
	end

	local rows, order, mode
	local function IsCustom()
		return CurrentList().sort == 'CUSTOM'
	end
	local function OrderName()
		return category == 'hearthstones' and L['HS Toys Order'] or categories[category]
	end
	local function OrderLabels()
		local list = CurrentList()
		local values = {}
		order, mode = list.order, list.sort
		rows = DestinationRows(category, categories)
		if mode == 'NAME' then
			for _, row in ipairs(rows) do
				row.text = LP:TravelLabel(row)
			end
		end
		rows = LP:OrderTravelRows(category, rows)
		for i, row in ipairs(rows) do
			values[i] = LP:TravelOrderLabel(row.key, row.text)
		end
		return values
	end
	local function IsCurrent()
		local list = CurrentList()
		return order == list.order and mode == list.sort
	end
	local function Reorder(from, to)
		if mode == 'CUSTOM' and IsCurrent() then
			MoveDestination(order, rows, from, to)
		end
	end
	local function Toggle(index)
		if IsCurrent() and rows[index] then
			LP:ToggleTravelDestination(rows[index].key)
		end
	end
	args.help = ACH:Description(L['SNL_LOCATION_DESTINATION_ORDER_DESC'], 6)
	args.order = LP:TravelOrderList(OrderName, 7, OrderLabels, Reorder, Toggle)
	args.order.hidden = function() return not IsCustom() end
	args.automaticOrder = LP:TravelOrderList(OrderName, 8, OrderLabels, nil, Toggle)
	args.automaticOrder.hidden = IsCustom
	return group
end
