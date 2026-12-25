local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP, ACH = SNL.LocationPanel, E.Libs.ACH
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local tinsert, tremove = table.insert, table.remove

local function Settings()
	return E.db.snl.locationPanel.travel
end

function LP:TravelOptionName(key, original)
	if not T.PublicText(key) then return UNKNOWN end
	local kind, value = key:match('^(%a+):(%d+)$')
	local id = tonumber(value)
	if not T.IsPublicInteger(id, 1, 2147483647) then return UNKNOWN end
	local name = not original and T.PublicText(Settings().labels[key])
	if not name then
		if kind == 'spell' then
			name = LP:GetTravelSpellInfo(id)
		elseif GetItemInfo then
			name = T.PublicText(GetItemInfo(id))
		end
	end
	return name or (kind == 'spell' and L['SNL_LOCATION_SPELL'] or L['SNL_LOCATION_ITEM']) .. ' ' .. id
end

local function Move(entries, from, to)
	if entries[from] and entries[to] then
		tinsert(entries, to, tremove(entries, from))
		LP:ForUpdateAll()
	end
end

local function FavoriteIndex(key)
	for i, saved in ipairs(Settings().favorites) do
		if key == saved then return i end
	end
end

local function SetFavorite(key, enabled)
	local favorites, index = Settings().favorites, FavoriteIndex(key)
	if enabled and not index then
		tinsert(favorites, key)
	elseif not enabled and index then
		tremove(favorites, index)
	end
	LP:ForUpdateAll()
end

-- Keys include the action type so an item and a spell can share a numeric ID.
function LP:TravelEntryControls(args, selected)
	local function Disabled()
		return not selected()
	end
	args.alias = ACH:Input(L['SNL_LOCATION_LABEL'], L['SNL_LOCATION_LABEL_DESC'], 11, nil, nil, function()
		return Settings().labels[selected()] or ''
	end, function(_, value)
		local key = selected()
		if not key then return end
		local name = value:match('^%s*(.-)%s*$')
		Settings().labels[key] = name ~= '' and name or nil
		LP:ForUpdateAll()
	end, Disabled, nil, function(_, value)
		return not value:find('[|%c]') or L['SNL_LOCATION_PLAIN_TEXT']
	end)
	args.favorite = ACH:Toggle(L['SNL_LOCATION_FAVORITE'], nil, 12, nil, nil, nil, function()
		return FavoriteIndex(selected()) ~= nil
	end, function(_, value)
		local key = selected()
		if key then SetFavorite(key, value) end
	end, Disabled)
	args.visible = ACH:Toggle(L['SNL_LOCATION_VISIBLE'], nil, 13, nil, nil, nil, function()
		return not Settings().hidden[selected()]
	end, function(_, value)
		local key = selected()
		if key then
			Settings().hidden[key] = not value or nil
			LP:ForUpdateAll()
		end
	end, Disabled)
end

local function CategoryLabels()
	return {
		items = ITEMS,
		engineering = L['SNL_LOCATION_ENGINEERING'],
		spells = SPELLS,
		custom = L['SNL_LOCATION_CUSTOM'],
	}
end

-- Items and spells contain several independently configurable sources.
-- A category switch leaves those choices alone.
local function CategoryVisible(key)
	local settings = Settings()
	if key == 'engineering' then return settings.showEngineer end
	if key == 'custom' then return settings.showCustom end
	return not settings.hidden[key]
end

local function CategoryOrder()
	local order
	return SNL:OrderList(L['SNL_LOCATION_ORDER'], 21, function()
		local names, values = CategoryLabels(), {}
		order = LP:TravelCategoryOrder()
		for i, key in ipairs(order) do
			values[i] = CategoryVisible(key) and names[key] or ('|cff888888' .. names[key] .. '|r')
		end
		return values
	end, function(from, to)
		Settings().categoryOrder = order
		Move(order, from, to)
	end, function(index, mouse)
		local key = order[index]
		if mouse ~= 'RightButton' or not key then return end
		local settings = Settings()
		if key == 'engineering' then
			settings.showEngineer = not settings.showEngineer
		elseif key == 'custom' then
			settings.showCustom = not settings.showCustom
		else
			settings.hidden[key] = not settings.hidden[key] or nil
		end
		LP:ForUpdateAll()
	end)
end

local function FavoriteOrder()
	local list = SNL:OrderList(L['SNL_LOCATION_FAVORITES'], 31, function()
		local values = {}
		for i, key in ipairs(Settings().favorites) do
			local name = LP:TravelOptionName(key)
			values[i] = Settings().hidden[key] and ('|cff888888' .. name .. '|r') or name
		end
		return values
	end, function(from, to)
		Move(Settings().favorites, from, to)
	end, function(index, mouse)
		if mouse == 'RightButton' then
			SetFavorite(Settings().favorites[index], false)
		end
	end)
	list.hidden = function() return #Settings().favorites == 0 end
	return list
end

local function HearthstoneOrder()
	local order, owner
	local list = SNL:OrderList(L['HS Toys Order'], 43, function()
		owner = Settings().hearthstoneOrder
		local values = {}
		order = LP:TravelToyOrder()
		for i, id in ipairs(order) do
			local key = 'item:' .. id
			local name = LP:TravelOptionName(key)
			values[i] = Settings().hidden[key] and ('|cff888888' .. name .. '|r') or name
		end
		return values
	end, function(from, to)
		if owner == Settings().hearthstoneOrder and order[from] and order[to] then
			Settings().hearthstoneOrder = order
			Move(order, from, to)
		end
	end, function(index, mouse)
		if mouse == 'RightButton' and order[index] then
			local key = 'item:' .. order[index]
			local hidden = Settings().hidden
			hidden[key] = not hidden[key] or nil
			LP:ForUpdateAll()
		end
	end)
	return list
end

local function AddItems(values, items)
	for _, item in ipairs(items) do
		local key = 'item:' .. item.id
		values[key] = LP:TravelOptionName(key, true)
	end
end

local function AddSpells(values, ids)
	for _, id in ipairs(ids or {}) do
		local name = LP:GetTravelSpellInfo(id)
		if name then values['spell:' .. id] = name end
	end
end

local function ManageDestinations()
	local category, selected = 'items'
	local group = ACH:Group(L['SNL_LOCATION_MANAGE'], nil, 25)
	group.inline = true
	local args = group.args
	local categories = CategoryLabels()
	categories.custom = nil
	if not LP.Spells[E.myclass] and not LP.Spells.racials[E.myrace] and E.myclass ~= 'MAGE' and not LP.Spells.challenge then
		categories.spells = nil
	end
	args.category = ACH:Select(L['SNL_LOCATION_CATEGORY'], nil, 1, categories, nil, nil, function()
		return category
	end, function(_, value)
		category, selected = value, nil
	end)
	args.destination = ACH:Select(L['SNL_LOCATION_DESTINATION'], L['SNL_LOCATION_MANAGE_DESC'], 2, function()
		local values = {}
		if category == 'items' then
			AddItems(values, LP.Hearthstones)
			AddItems(values, LP.PortItems)
		elseif category == 'engineering' then
			AddItems(values, LP.EngineerItems)
		else
			local flyouts = LP.GetTravelFlyouts and LP:GetTravelFlyouts(true)
			AddSpells(values, LP.Spells[E.myclass])
			AddSpells(values, LP.Spells.racials[E.myrace])
			AddSpells(values, flyouts and flyouts.challenge or LP.Spells.challenge)
			if E.myclass == 'MAGE' then
				AddSpells(values, flyouts and flyouts.teleports or LP.Spells.teleports[E.myfaction])
				AddSpells(values, flyouts and flyouts.portals or LP.Spells.portals[E.myfaction])
			end
		end
		return values
	end, nil, 'double', function() return selected end, function(_, value) selected = value end)
	args.spacer = ACH:Spacer(3, 'full')
	LP:TravelEntryControls(args, function() return selected end)
	return group
end

local function Disabled(info)
	local config = Settings()
	local key = info[#info]
	if not E.db.snl.locationPanel.enable or not config.enable then return true end
	if key == 'showHearthstones' or key == 'showItems' then return config.hidden.items end
	if key == 'randomHearthstone' or key == 'hearthstoneOrder' then
		return config.hidden.items or not config.showHearthstones or not config.showToys
	end
	if key == 'showSpells' or key == 'showDungeons' then return config.hidden.spells end
	if key == 'showPortals' or key == 'showTeleports' then
		return config.hidden.spells or not config.showSpells
	end
end

function LP:DestinationOptions(get, set)
	local group = ACH:Group(L['SNL_LOCATION_SOURCES'], nil, 60, nil, get, set, Disabled)
	local args = group.args
	args.showHearthstones = ACH:Toggle(L['Show hearthstones'], L['Show hearthstone type items in the list.'], 1)
	if #LP.PortItems > 0 then
		args.showItems = ACH:Toggle(L['SNL_LOCATION_ITEMS'], nil, 2)
	end
	if LP.hasToys then
		args.showToys = ACH:Toggle(L['Show Toys'], L['Show toys in the list. This option will affect all other display options as well.'], 3)
	end
	args.showEngineer = ACH:Toggle(L['Show engineer gadgets'], L['Show items used only by engineers when the profession is learned.'], 4)
	if E.myclass == 'MAGE' or LP.Spells[E.myclass] or LP.Spells.racials[E.myrace] then
		args.showSpells = ACH:Toggle(L['Show spells'], L['Show relocation spells in the list.'], 5)
	end
	if E.myclass == 'MAGE' then
		args.showTeleports = ACH:Toggle(L['Teleports'], nil, 6)
		args.showPortals = ACH:Toggle(L['Portals'], nil, 7)
	end
	if LP.Spells.challenge then
		args.showDungeons = ACH:Toggle(E.Retail and L['SNL_LOCATION_PATHS'] or CHALLENGE_MODE, E.Retail and L['SNL_LOCATION_PATHS_DESC'] or nil, 8)
	end
	args.showCustom = ACH:Toggle(L['SNL_LOCATION_CUSTOM'], L['SNL_LOCATION_SHOW_CUSTOM'], 9)
	args.orderHelp = ACH:Description(L['SNL_LOCATION_ORDER_DESC'], 20)
	args.categoryOrder = CategoryOrder()
	args.manage = ManageDestinations()
	args.favoriteHelp = ACH:Description(L['SNL_LOCATION_FAVORITES_DESC'], 30)
	args.favorites = FavoriteOrder()
	if LP.hasToys and #LP.Hearthstones > 1 then
		args.hearthstones = ACH:Header(L['SNL_LOCATION_HEARTHSTONES'], 40)
		args.randomHearthstone = ACH:Toggle(L['SNL_LOCATION_RANDOM'], L['SNL_LOCATION_RANDOM_DESC'], 41, nil, nil, 'full')
		args.hearthstoneHelp = ACH:Description(L['SNL_LOCATION_HEARTHSTONES_DESC'], 42)
		args.hearthstoneOrder = HearthstoneOrder()
	end
	return group
end
