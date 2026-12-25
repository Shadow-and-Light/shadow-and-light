local SNL, T, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH, DT = E.Libs.ACH, E.DataTexts
local GetCurrencyInfo = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo
local GetBackpackInfo = C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo or GetBackpackCurrencyInfo
local lower = strlower or string.lower
local selected, search = nil, ''

local function Refresh()
	DT:ForceUpdate_DataText('S&L Currencies')
end

local function IndexOf(ids, id)
	for i, value in ipairs(ids) do
		if id == value then
			return i
		end
	end
end

local function Track(id)
	local ids = E.db.snl.dt.currency.ids
	if not T.IsPublicInteger(id, 1, 2147483647) then
		return
	end
	selected, search = id, ''
	if #ids < 5 and not IndexOf(ids, id) then
		ids[#ids + 1] = id
		Refresh()
	end
end

local function CurrencyInfo(id)
	if not GetCurrencyInfo or not T.IsPublicInteger(id, 1, 2147483647) then
		return
	end
	local info = GetCurrencyInfo(id)
	if E:IsSecretValue(info) or type(info) ~= 'table' or E:IsSecretValue(info.isHeader) or info.isHeader or E:IsSecretValue(info.currencyID) then
		return
	end
	if (not info.currencyID or info.currencyID == id) and T.PublicText(info.name) then
		return info
	end
end

local function ParseID(value)
	if not T.PublicText(value) then
		return
	end
	local id = tonumber(value:match('^%s*(%d+)%s*$') or value:match('|Hcurrency:(%d+)[|:]') or '')
	if CurrencyInfo(id) then
		return id
	end
end

local function CurrencyName(id)
	local info = CurrencyInfo(id)
	return info and info.name or string.format(L['SNL_DT_CURRENCY_ID'], id)
end

-- Use ElvUI's localized names without expanding Blizzard's currency headers.
local function Catalog()
	local values = {}
	-- Some clients load the currency API without ElvUI's Currencies datatext.
	if DT.CurrencyList then
		for key, name in pairs(DT.CurrencyList) do
			local id = not E:IsSecretValue(key) and tonumber(key)
			if T.IsPublicInteger(id, 1, 2147483647) and T.PublicText(name) then
				values[id] = name
			end
		end
	end
	for key, entry in pairs(E.global.datatexts.customCurrencies) do
		if type(entry) == 'table' and not E:IsSecretValue(key) and not E:IsSecretValue(entry.ID) then
			local id = tonumber(entry.ID or key)
			if T.IsPublicInteger(id, 1, 2147483647) and T.PublicText(entry.name) then
				values[id] = values[id] or entry.name
			end
		end
	end
	for id in pairs(E.global.snl.customCurrencies) do
		values[id] = values[id] or CurrencyName(id)
	end
	for _, id in ipairs(E.db.snl.dt.currency.ids) do
		values[id] = values[id] or CurrencyName(id)
	end
	for _, id in ipairs(E.db.snl.dt.currency.tooltip.ids) do
		values[id] = values[id] or CurrencyName(id)
	end
	for id in pairs(E.db.snl.dt.currency.goals) do
		if T.IsPublicInteger(id, 1, 2147483647) then values[id] = values[id] or CurrencyName(id) end
	end
	local term = lower(search)
	for id, name in pairs(values) do
		if term == '' or lower(name):find(term, 1, true) or tostring(id):find(term, 1, true) then
			values[id] = name .. '  |cff888888' .. id .. '|r'
		else
			values[id] = nil
		end
	end
	return values
end

local function HideCustom()
	return E.db.snl.dt.currency.mode ~= 'custom'
end

local function Pin(id)
	local ids = E.db.snl.dt.currency.tooltip.ids
	if T.IsPublicInteger(id, 1, 2147483647) and not IndexOf(ids, id) then
		ids[#ids + 1] = id
		Refresh()
	end
end

local function CurrencyPicker(args)
	args.search = ACH:Input(SEARCH or L['Search'], nil, 1, false, nil, function()
		return search
	end, function(_, value)
		search, selected = value:match('^%s*(.-)%s*$'), nil
	end)
	args.pick = ACH:Select(CURRENCY or L['Currency'], nil, 2, Catalog, nil, 'double', function()
		return selected
	end, function(_, id)
		selected = id
	end, nil, nil, true)
end

local function CatalogOptions()
	local group = ACH:Group(L['SNL_DT_CURRENCY_CATALOG'], nil, 10)
	local args = group.args
	args.help = ACH:Description(L['SNL_DT_CURRENCY_CATALOG_DESC'], 0)
	CurrencyPicker(args)
	args.track = ACH:Execute(L['SNL_DT_CURRENCY_TRACK'], nil, 4, function()
		Track(selected)
	end)
	args.track.hidden = HideCustom
	args.track.disabled = function()
		return not selected or IndexOf(E.db.snl.dt.currency.ids, selected) ~= nil or #E.db.snl.dt.currency.ids >= 5
	end
	args.pin = ACH:Execute(L['SNL_DT_CURRENCY_PIN'], nil, 5, function()
		Pin(selected)
	end)
	args.pin.disabled = function()
		return not selected or IndexOf(E.db.snl.dt.currency.tooltip.ids, selected) ~= nil
	end
	args.addID = ACH:Input(
		L['SNL_DT_CURRENCY_IDS'],
		L['SNL_DT_CURRENCY_IDS_DESC'],
		3,
		false,
		nil,
		function()
			return ''
		end,
		function(_, value)
			local id = ParseID(value)
			if id then
				E.global.snl.customCurrencies[id] = true
				selected, search = id, ''
				if E.db.snl.dt.currency.mode == 'custom' then
					Track(id)
				else
					Pin(id)
				end
			end
		end,
		nil,
		nil,
		function(_, value)
			return ParseID(value) and true or L['SNL_DT_CURRENCY_INVALID']
		end
	)
	args.forget = ACH:Execute(L['SNL_DT_CURRENCY_FORGET'], nil, 6, function()
		if selected then
			E.global.snl.customCurrencies[selected] = nil
			selected = nil
		end
	end, nil, L['SNL_DT_CURRENCY_FORGET_CONFIRM'])
	args.forget.hidden = function()
		return not selected or not E.global.snl.customCurrencies[selected]
	end
	return group
end

local function CurrencyLabels(ids)
	local labels = {}
	for i, id in ipairs(ids) do
		local info = CurrencyInfo(id)
		local settings = E.db.snl.dt.currency.settings[id]
		local icon = settings and settings.icon or info and info.iconFileID
		local name = info and info.name or string.format(L['SNL_DT_CURRENCY_ID'], id)
		if T.IsPublicInteger(icon, 1, 2147483647) then
			name = string.format('|T%d:14:14|t %s', icon, name)
		end
		labels[i] = id == selected and '|cff88dd66' .. name .. '|r' or name
	end
	return labels
end

local function MoveCurrency(ids, from, to)
	if ids[from] and ids[to] then
		table.insert(ids, to, table.remove(ids, from))
		Refresh()
	end
end

local function PinnedOptions()
	local group = ACH:Group(L['SNL_DT_CURRENCY_PINNED'], nil, 20)
	group.inline = true
	group.args.help = ACH:Description(L['SNL_DT_CURRENCY_PINNED_DESC'], 1)
	group.args.order = SNL:OrderList(L['SNL_DT_CURRENCY_ORDER'], 2, function()
		return CurrencyLabels(E.db.snl.dt.currency.tooltip.ids)
	end, function(from, to)
		MoveCurrency(E.db.snl.dt.currency.tooltip.ids, from, to)
	end, function(index, mouse)
		local ids = E.db.snl.dt.currency.tooltip.ids
		if mouse == 'RightButton' and ids[index] then
			table.remove(ids, index)
			Refresh()
		elseif mouse == 'LeftButton' then
			selected, search = ids[index], ''
		end
	end)
	group.args.order.hidden = function()
		return #E.db.snl.dt.currency.tooltip.ids == 0
	end
	return group
end

local function Setting(key)
	local settings = E.db.snl.dt.currency.settings[selected]
	return settings and settings[key]
end

local function SetSetting(key, value)
	if not IndexOf(E.db.snl.dt.currency.ids, selected) then
		return
	end
	local settings = E.db.snl.dt.currency.settings
	local entry = settings[selected] or {}
	entry[key] = value
	settings[selected] = next(entry) and entry or nil
	Refresh()
end

local function NoSelection()
	return not IndexOf(E.db.snl.dt.currency.ids, selected)
end

local function TrackedOptions()
	local group = ACH:Group(L['SNL_DT_CURRENCY_TRACKED'], nil, 10, nil, nil, nil, nil, HideCustom)
	group.inline = true
	local args = group.args
	args.help = ACH:Description(L['SNL_DT_CURRENCY_ORDER_DESC'], 1)
	args.order = SNL:OrderList(L['SNL_DT_CURRENCY_ORDER'], 2, function()
		return CurrencyLabels(E.db.snl.dt.currency.ids)
	end, function(from, to)
		MoveCurrency(E.db.snl.dt.currency.ids, from, to)
	end, function(index, mouse)
		if mouse == 'LeftButton' then
			selected, search = E.db.snl.dt.currency.ids[index], ''
		end
	end)
	args.order.hidden = function()
		return #E.db.snl.dt.currency.ids == 0
	end
	args.style = ACH:Select(
		L['Display Mode'],
		nil,
		3,
		{
			default = L['DEFAULT'],
			name = L['SNL_DT_CURRENCY_NAME'],
			icon = L['SNL_DT_CURRENCY_ICON'],
			both = L['SNL_DT_CURRENCY_BOTH'],
			amount = L['SNL_DT_CURRENCY_AMOUNT'],
		},
		nil,
		nil,
		function()
			return Setting('style') or 'default'
		end,
		function(_, value)
			SetSetting('style', value ~= 'default' and value or nil)
		end,
		NoSelection
	)
	args.cap = ACH:Toggle(L['SNL_DT_CURRENCY_CAP'], L['SNL_DT_CURRENCY_CAP_DESC'], 4, nil, nil, nil, function()
		return Setting('cap') == true
	end, function(_, value)
		SetSetting('cap', value or nil)
	end, NoSelection)
	args.icon = ACH:Input(
		L['SNL_DT_CURRENCY_ICON_ID'],
		L['SNL_DT_CURRENCY_ICON_DESC'],
		5,
		false,
		nil,
		function()
			local icon = Setting('icon')
			return icon and tostring(icon) or ''
		end,
		function(_, value)
			SetSetting('icon', tonumber(value))
		end,
		NoSelection,
		nil,
		function(_, value)
			return value == '' or T.IsPublicInteger(tonumber(value), 1, 2147483647) or L['SNL_DT_CURRENCY_ICON_DESC']
		end
	)
	args.remove = ACH:Execute(L['SNL_DT_CURRENCY_UNTRACK'], nil, 6, function()
		local index = IndexOf(E.db.snl.dt.currency.ids, selected)
		if index then
			local db = E.db.snl.dt.currency
			table.remove(db.ids, index)
			db.settings[selected] = nil
			selected = db.ids[index] or db.ids[index - 1]
			Refresh()
		end
	end)
	args.remove.disabled = NoSelection
	return group
end

local function GetGoalColor(info)
	local key = info[#info]
	local c, d = E.db.snl.dt.currency[key], P.snl.dt.currency[key]
	return c.r, c.g, c.b, nil, d.r, d.g, d.b
end

local function SetGoalColor(info, r, g, b)
	local color = E.db.snl.dt.currency[info[#info]]
	color.r, color.g, color.b = r, g, b
	Refresh()
end

local function GoalOptions()
	local group = ACH:Group(L["SNL_DT_CURRENCY_GOALS"], nil, 15)
	local args = group.args
	args.help = ACH:Description(L["SNL_DT_CURRENCY_GOALS_DESC"], 0)
	CurrencyPicker(args)
	args.target = ACH:Input(L["SNL_DT_CURRENCY_GOAL_TARGET"], L["SNL_DT_CURRENCY_GOAL_TARGET_DESC"], 3, false, nil, function()
		local target = E.db.snl.dt.currency.goals[selected]
		return target and tostring(target) or ''
	end, function(_, value)
		if not selected then return end
		local amount = tonumber(value)
		E.db.snl.dt.currency.goals[selected] = amount and amount > 0 and amount or nil
		Refresh()
	end, function() return not selected end, nil, function(_, value)
		return value:match('^%s*$') and true or T.IsPublicInteger(tonumber(value), 0, 2147483647) or L["SNL_DT_CURRENCY_GOAL_TARGET_DESC"]
	end)
	args.active = ACH:Select(L["SNL_DT_CURRENCY_GOAL_ACTIVE"], nil, 4, function()
		local values = {}
		for id, target in pairs(E.db.snl.dt.currency.goals) do
			if T.IsPublicInteger(id, 1, 2147483647) and T.IsPublicInteger(target, 1, 2147483647) then
				values[id] = CurrencyName(id) .. '  |cffaaaaaa' .. BreakUpLargeNumbers(target) .. '|r'
			end
		end
		return values
	end, nil, 'double', function()
		if E.db.snl.dt.currency.goals[selected] then return selected end
	end, function(_, value)
		selected, search = value, ''
	end, nil, function() return not next(E.db.snl.dt.currency.goals) end, true)
	args.remove = ACH:Execute(L["SNL_DT_CURRENCY_GOAL_REMOVE"], nil, 5, function()
		if selected then
			E.db.snl.dt.currency.goals[selected] = nil
			Refresh()
		end
	end, nil, nil, nil, nil, nil, function() return not E.db.snl.dt.currency.goals[selected] end)
	args.display = ACH:Header(L['Display'], 6)
	args.goalBar = ACH:Toggle(L["SNL_DT_CURRENCY_GOAL_BAR"], nil, 7)
	args.goalRemaining = ACH:Toggle(L["SNL_DT_CURRENCY_GOAL_REMAINING"], nil, 8)
	args.goalPanel = ACH:Toggle(L["SNL_DT_CURRENCY_GOAL_PANEL"], L["SNL_DT_CURRENCY_GOAL_PANEL_DESC"], 9)
	args.colors = ACH:Spacer(10, 'full')
	args.goalColor = ACH:Color(L["SNL_DT_CURRENCY_GOAL_PROGRESS"], nil, 11, nil, nil, GetGoalColor, SetGoalColor)
	args.goalCompleteColor = ACH:Color(L["SNL_DT_CURRENCY_GOAL_COMPLETE"], nil, 12, nil, nil, GetGoalColor, SetGoalColor)
	return group
end

local function GoldLabel(name, amount)
	return name .. '    ' .. E:FormatMoney(amount, 'BLIZZARD', not E.db.snl.dt.currency.gold.coins)
end

local function GoldRecordsOptions()
	local group = ACH:Group(L['SNL_DT_CURRENCY_RECORDS'], nil, 6)
	group.inline = true
	local args = group.args
	local realm, character

	local function Realms()
		local roster = SNL.Datatexts:GetCurrencyGoldRoster()
		local totals, values, first = {}, {}
		for _, entry in ipairs(roster) do
			local key = entry.realm
			totals[key] = (totals[key] or 0) + entry.amount
		end
		for key, amount in pairs(totals) do
			values[key] = GoldLabel(key, amount)
			if not first or key < first then
				first = key
			end
		end
		if not totals[realm] then
			realm = totals[roster.realm] and roster.realm or first
			character = nil
		end
		if not realm then
			values[''] = L['SNL_DT_CURRENCY_RESET_EMPTY']
		end
		return values
	end

	local function Characters()
		local values = {}
		for _, entry in ipairs(SNL.Datatexts:GetCurrencyGoldRoster()) do
			if entry.realm == realm then
				values[entry.name] = GoldLabel(entry.name, entry.amount)
			end
		end
		if not values[character] then
			character = nil
		end
		return values
	end

	local function NoRealm()
		return not realm
	end

	args.help = ACH:Description(L['SNL_DT_CURRENCY_RECORDS_DESC'], 1)
	args.realm = ACH:Select(E.Forever and L['SNL_DT_CURRENCY_RECORDS_RULESET'] or L['SNL_DT_CURRENCY_RECORDS_REALM'], nil, 2, Realms, nil, 'relative', function()
		return realm or ''
	end, function(_, value)
		realm, character = value, nil
	end, NoRealm)
	args.clear = ACH:Execute(E.Forever and L['SNL_DT_CURRENCY_RECORDS_CLEAR_RULESET'] or L['SNL_DT_CURRENCY_RECORDS_CLEAR'], nil, 3, function()
		if realm then
			SNL.Datatexts:ConfirmCurrencyGoldReset(realm)
		end
	end, nil, nil, 'relative')
	args.clear.disabled = NoRealm
	args.character = ACH:Select(L['SNL_DT_CURRENCY_RECORDS_CHARACTER'], nil, 4, Characters, nil, 'relative', function()
		return character
	end, function(_, value)
		character = value
	end, nil, NoRealm)
	args.remove = ACH:Execute(L['SNL_DT_CURRENCY_RECORDS_REMOVE'], nil, 5, function()
		if character then
			SNL.Datatexts:ConfirmCurrencyGoldReset(realm, character)
		end
	end, nil, nil, 'relative')
	args.remove.hidden = NoRealm
	args.remove.disabled = function()
		return not character
	end
	args.realm.relWidth, args.character.relWidth = 0.625, 0.625
	args.clear.relWidth, args.remove.relWidth = 0.375, 0.375
	return group
end

local function GoldOptions()
	local group = ACH:Group(L['Gold'], nil, 20, nil, function(info)
		return E.db.snl.dt.currency.gold[info[#info]]
	end, function(info, value)
		E.db.snl.dt.currency.gold[info[#info]] = value
		Refresh()
	end)
	local args = group.args
	local formats = {
		SMART = L['Smart'],
		FULL = L['Full'],
		SHORT = L['SHORT'],
		SHORTINT = L['Short (Whole Numbers)'],
		SHORTSPACED = L['Short (Whole Numbers Spaced)'],
		CONDENSED = L['Condensed'],
		CONDENSED_SPACED = L['Condensed (Spaced)'],
		BLIZZARD = L['Blizzard Style'],
		BLIZZARD2 = L['Blizzard Style'] .. ' 2',
	}
	args.format = ACH:Select(L['Gold Format'], nil, 1, formats)
	local tooltipFormats = CopyTable(formats)
	tooltipFormats.panel = L['SNL_DT_CURRENCY_MATCH']
	args.tooltipFormat = ACH:Select(L['SNL_DT_CURRENCY_TOOLTIP_FORMAT'], nil, 2, tooltipFormats, nil, nil, nil, nil, function()
		return not E.db.snl.dt.currency.gold.enable
	end)
	args.coins = ACH:Toggle(L['Show Coins'], L['Use coin icons instead of colored text.'], 3, nil, nil, nil, nil, nil, function()
		local gold = E.db.snl.dt.currency.gold
		return (gold.format == 'CONDENSED' or gold.format == 'CONDENSED_SPACED') and (not gold.enable or gold.tooltipFormat == 'panel' or gold.tooltipFormat == 'CONDENSED' or gold.tooltipFormat == 'CONDENSED_SPACED')
	end)
	args.enable = ACH:Toggle(L['SNL_DT_CURRENCY_GOLD_TOOLTIP'], nil, 4)
	local wallet = ACH:Group(L['Tooltip'], nil, 5, nil, nil, nil, function()
		return not E.db.snl.dt.currency.gold.enable
	end)
	wallet.inline = true
	args.wallet = wallet
	local options = wallet.args
	options.session = ACH:Toggle(L['SNL_DT_CURRENCY_SESSION'], L['Reset Session Data: Hold Ctrl + Right Click'], 1)
	options.grays = ACH:Toggle(L['SNL_DT_CURRENCY_GRAYS'], nil, 3)
	if E.Retail and C_Bank then
		options.warband = ACH:Toggle(L['SNL_DT_CURRENCY_BANK'], nil, 4)
	end
	if (E.Retail or E.Mists) and C_WowTokenPublic then
		options.token = ACH:Toggle(L['SNL_DT_CURRENCY_TOKEN'], nil, 5)
	end
	options.realm = ACH:Header(L['SNL_DT_CURRENCY_CHARACTERS'], 10)
	options.characters = ACH:Toggle(L['SNL_DT_CURRENCY_BALANCES'], L['SNL_DT_CURRENCY_BALANCES_DESC'], 11)
	options.totals = ACH:Toggle(L['SNL_DT_CURRENCY_REALM'], L['SNL_DT_CURRENCY_BALANCES_DESC'], 12)
	options.factions = ACH:Toggle(L['SNL_DT_CURRENCY_FACTIONS'], nil, 13, nil, nil, nil, nil, nil, function()
		return not E.db.snl.dt.currency.gold.totals
	end)
	options.sort = ACH:Select(L['Sort By'], nil, 14, { balance = L['Gold'], name = L['Name'] }, nil, nil, nil, nil, function()
		return not E.db.snl.dt.currency.gold.characters
	end)
	options.limit = ACH:Range(L['Max Limit'], L['SNL_DT_CURRENCY_LIMIT_DESC'], 15, { min = 0, max = 60, step = 1 }, nil, nil, nil, function()
		return not E.db.snl.dt.currency.gold.characters
	end)
	args.records = GoldRecordsOptions()
	return group
end

local function TooltipOptions()
	local group = ACH:Group(L['SNL_DT_CURRENCY_TOOLTIP'], nil, 30, nil, function(info)
		return E.db.snl.dt.currency.tooltip[info[#info]]
	end, function(info, value)
		E.db.snl.dt.currency.tooltip[info[#info]] = value
		Refresh()
	end)
	group.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	local sources = ACH:Group(L['SNL_DT_CURRENCY_SOURCES'], nil, 2, nil, nil, nil, function()
		return not E.db.snl.dt.currency.tooltip.enable
	end)
	group.args.sources = sources
	sources.inline = true
	local args = sources.args
	args.help = ACH:Description(L['SNL_DT_CURRENCY_SOURCES_DESC'], 1)
	args.panel = ACH:Toggle(L['SNL_DT_CURRENCY_PANEL'], nil, 2)
	if GetBackpackInfo then
		args.watched = ACH:Toggle(L['SNL_DT_WATCHED_CURRENCIES'], nil, 3)
	end
	if GetCurrencyInfo then
		args.elvui = ACH:Toggle(L['SNL_DT_CURRENCY_ELVUI'], L['SNL_DT_CURRENCY_ELVUI_DESC'], 4)
		args.hideZero = ACH:Toggle(L['SNL_DT_CURRENCY_HIDE_ZERO'], L['SNL_DT_CURRENCY_HIDE_ZERO_DESC'], 5, nil, nil, nil, nil, nil, function()
			return not E.db.snl.dt.currency.tooltip.elvui
		end)
	end
	args.display = ACH:Header(L['Display'], 10)
	args.headers = ACH:Toggle(L['Headers'], nil, 11)
	args.icons = ACH:Toggle(L['Use Icons'], nil, 12)
	if GetCurrencyInfo then
		args.caps = ACH:Toggle(L['SNL_DT_CURRENCY_CAP'], L['SNL_DT_CURRENCY_CAP_DESC'], 13)
		args.details = ACH:Toggle(L['SNL_DT_CURRENCY_DETAILS'], L['SNL_DT_CURRENCY_DETAILS_DESC'], 14)
	end
	args.limit = ACH:Range(L['Max Limit'], L['SNL_DT_CURRENCY_LIMIT_DESC'], 15, { min = 0, max = 60, step = 1 })
	return group
end

local function configTable()
	if not SNL.initialized then
		return
	end
	local root = E.Options.args.snl.args.modules.args.datatext.args
	root.currency = ACH:Group(_G.CURRENCY or L['Currency'], nil, 1, 'tab', function(info)
		return E.db.snl.dt.currency[info[#info]]
	end, function(info, value)
		E.db.snl.dt.currency[info[#info]] = value
		Refresh()
	end)
	local currency = root.currency.args
	SNL.Datatexts:LabelOptions(currency, 'currency', Refresh)
	currency.label.desc = L['SNL_DT_CURRENCY_LABEL_DESC']
	currency.mode = ACH:Select(
		L['SNL_DT_CURRENCY_MODE'],
		L['SNL_DT_CURRENCY_DESC'],
		3,
		function()
			local values = { gold = L['Gold'] }
			if GetBackpackInfo then
				values.watched = L['SNL_DT_WATCHED_CURRENCIES']
			end
			if GetCurrencyInfo then
				values.custom = _G.CUSTOM or L['CUSTOM']
			end
			return values
		end,
		nil,
		nil,
		function()
			return E.db.snl.dt.currency.mode
		end,
		function(_, value)
			E.db.snl.dt.currency.mode = value
			Refresh()
		end
	)
	currency.showIcons = ACH:Toggle(L['Use Icons'], nil, 4, nil, nil, nil, function()
		return E.db.snl.dt.currency.showIcons
	end, function(_, value)
		E.db.snl.dt.currency.showIcons = value
		Refresh()
	end)
	currency.showIcons.hidden = function()
		return E.db.snl.dt.currency.mode == 'gold'
	end
	currency.showGold = ACH:Toggle(L['SNL_DT_CURRENCY_INCLUDE_GOLD'], nil, 5, nil, nil, nil, nil, nil, nil, currency.showIcons.hidden)
	currency.short = ACH:Toggle(L['Short Values'], nil, 6, nil, nil, nil, nil, nil, nil, currency.showIcons.hidden)
	currency.hideHints = ACH:Toggle(L['Hide Hints'], nil, 7)
	if GetCurrencyInfo then
		currency.catalog = CatalogOptions()
		currency.catalog.args.tracked = TrackedOptions()
		currency.catalog.args.pinned = PinnedOptions()
		currency.goals = GoalOptions()
	end
	currency.gold = GoldOptions()
	if GetCurrencyInfo or GetBackpackInfo then
		currency.tooltip = TooltipOptions()
	end
end

tinsert(SNL.Configs, configTable)
