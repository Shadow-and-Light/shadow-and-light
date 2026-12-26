local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local name = 'S&L Currencies'
local Number, Text = T.IsPublicNumber, T.PublicText
local format = string.format
local GetCurrencyInfo = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo
local structured = C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo
local GetBackpackInfo = structured or GetBackpackCurrencyInfo

local function Selected(panel)
	local data = DT.AssignedDatatexts and DT.AssignedDatatexts[panel]
	return data and data.name == name
end

local function ID(value)
	return T.IsPublicInteger(value, 1, 2147483647)
end

local function Flag(value, query, id)
	if not DTP:IsPublic(value) then
		return
	end
	if value == nil and query then
		value = query(id)
	end
	if DTP:IsPublic(value) and type(value) == 'boolean' then
		return value
	end
end

local function FormatNumber(value)
	local text = BreakUpLargeNumbers(value)
	return Text(text) and text or tostring(value)
end

local function Progress(value, maximum)
	if Number(maximum, 1, 9007199254740991) and Number(value, 0, 9007199254740991) then
		return FormatNumber(value) .. ' / ' .. FormatNumber(maximum)
	end
end

local function Currency(id)
	local row = { id = id, state = 'unavailable' }
	local info = GetCurrencyInfo and GetCurrencyInfo(id)
	if not DTP:IsPublic(info) or type(info) ~= 'table' then
		return row
	end
	if Text(info.name) then
		row.name = info.name
	end
	if ID(info.iconFileID) then
		row.icon = info.iconFileID
	end
	if not row.name or not Number(info.quantity, 0, 9007199254740991) then
		return row
	end
	if not DTP:IsPublic(info.isHeader) or info.isHeader == true then
		return row
	end
	local returnedID = info.currencyID
	if not DTP:IsPublic(returnedID) or (returnedID ~= nil and (not ID(returnedID) or returnedID ~= id)) then
		return row
	end
	row.state, row.quantity, row.info = 'ready', info.quantity, info
	if DTP:IsPublic(info.useTotalEarnedForMaxQty) then
		if info.useTotalEarnedForMaxQty then
			row.earned = Progress(info.totalEarned, info.maxQuantity)
			row.progress = row.earned and info.totalEarned > 0
		elseif Number(info.maxQuantity, 1, 9007199254740991) then
			row.maximum = info.maxQuantity
		end
	end
	row.weekly = Progress(info.quantityEarnedThisWeek, info.maxWeeklyQuantity)
	row.progress = row.progress or (row.weekly and info.quantityEarnedThisWeek > 0)
	return row
end

local function Watched(index, cache)
	local info, quantity, icon = GetBackpackInfo(index)
	if not DTP:IsPublic(info) then
		return { state = 'unavailable' }
	end
	if info == nil then
		return
	end
	local row = { state = 'unavailable' }
	if type(info) == 'table' then
		if Text(info.name) then
			row.name = info.name
		end
		if ID(info.iconFileID) then
			row.icon = info.iconFileID
		end
		local id = info.currencyTypesID
		quantity = info.quantity
		if ID(id) then
			row.id = id
			local metadata = cache and cache[id] or Currency(id)
			row.icon = row.icon or metadata.icon
			row.info, row.maximum = metadata.info, metadata.maximum
			row.earned, row.weekly = metadata.earned, metadata.weekly
		end
	elseif not structured and Text(info) then
		-- Native Wrath/Mists/Era watched-currency globals return four values.
		-- Their fourth value is not repurposed as an account-roster identity.
		row.name = info
		if ID(icon) then
			row.icon = icon
		end
	else
		return row
	end
	if row.name and Number(quantity, 0, 9007199254740991) then
		row.state, row.quantity = 'ready', quantity
	end
	return row
end

local function PanelRows(config)
	local rows = {}
	if config.mode == 'watched' and GetBackpackInfo then
		for index = 1, MAX_WATCHED_TOKENS or 3 do
			local row = Watched(index)
			if row then
				rows[#rows + 1] = row
			end
		end
	elseif config.mode == 'custom' then
		local seen = {}
		for index = 1, 5 do
			local id = config.ids[index]
			if ID(id) and not seen[id] then
				rows[#rows + 1] = Currency(id)
				seen[id] = true
			end
		end
	elseif config.mode ~= 'gold' then
		rows[1] = { state = 'unavailable' }
	end
	return rows
end

local function Snapshot(config, event)
	local data = { config = config, mode = config.mode, rows = PanelRows(config) }
	if config.mode == 'gold' or config.showGold or config.gold.enable then
		data.money = DTP:UpdateCurrencyGold(config.gold, event)
	end
	return data
end

local function Amount(row, showCap, tooltip, short)
	if row.state ~= 'ready' then
		return L['SNL_DT_UNAVAILABLE']
	end
	local amount = short and E:ShortValue(row.quantity) or FormatNumber(row.quantity)
	if showCap and row.maximum then
		amount = amount .. ' / ' .. FormatNumber(row.maximum)
	end
	if showCap and not tooltip then
		if row.earned then
			amount = amount .. ' (' .. L['SNL_DT_CURRENCY_EARNED'] .. ' ' .. row.earned .. ')'
		end
		if row.weekly then
			amount = amount .. ' (' .. L['SNL_DT_CURRENCY_WEEKLY'] .. ' ' .. row.weekly .. ')'
		end
	end
	return amount
end

local function Label(row, config, settings, display)
	local tooltip = display == 'tooltip'
	local label = row.name or (row.id and format(L['SNL_DT_CURRENCY_ID'], row.id)) or _G.CURRENCY or L['Currency']
	local icon = settings and settings.icon or row.icon
	local style = settings and settings.style
	local showName = tooltip or (not config.noLabel and config.label == '' and style ~= 'amount')
	local showIcon = style == 'icon' or style == 'both' or (not style and config.showIcons)
	if tooltip then
		showIcon = config.tooltip.icons
	end
	if icon and showIcon then
		local size = tooltip and 16 or 12
		local image = format('|T%d:%d:%d:0:0:64:64:4:60:4:60|t ', icon, size, size)
		if not showName or (not tooltip and style == 'icon') or (display == 'compact' and not style) then
			return image
		end
		label = image .. label
	end
	if not showName then
		return ''
	end
	return tooltip and label or label .. ': '
end

local function GoalColor(config, row, target)
	return row.quantity >= target and config.goalCompleteColor or config.goalColor
end

local function PanelText(data, compact)
	local config, text = data.config, {}
	if config.mode == 'gold' or config.showGold then
		local prefix = not compact and not config.noLabel and config.label == '' and L['Gold'] .. ': ' or ''
		local gold = config.gold
		text[1] = prefix .. (data.money and E:FormatMoney(data.money, gold.format, not gold.coins) or L['SNL_DT_UNAVAILABLE'])
	end
	for _, row in ipairs(data.rows) do
		local settings = config.mode == 'custom' and config.settings[row.id]
		local target = config.goalPanel and config.goals[row.id]
		local short = config.short or compact
		local amount
		if row.state == 'ready' and ID(target) then
			local color = GoalColor(config, row, target)
			local total = short and E:ShortValue(target) or FormatNumber(target)
			amount = E:RGBToHex(color.r, color.g, color.b) .. Amount(row, false, false, short) .. ' / ' .. total .. '|r'
		else
			amount = Amount(row, settings and settings.cap, false, short)
		end
		text[#text + 1] = Label(row, config, settings, compact and 'compact') .. amount
	end
	return #text > 0 and DTP:LabelPrefix(config) .. table.concat(text, ' / ') or L['SNL_DT_NO_CURRENCIES']
end

local function Render(panel, data)
	panel.text:SetText(PanelText(data))
	if #data.rows > 0 then
		local clipped = panel.text:IsTruncated()
		if DTP:IsPublic(clipped) and clipped then
			panel.text:SetText(PanelText(data, true))
		end
	end
end

-- The first source wins. Never change ElvUI's selections or expand Blizzard's
-- currency headers to build a tooltip.
local function AddRow(list, header, row)
	if not row or (row.id and list.seen[row.id]) then
		return
	end
	-- Legacy backpack entries have no currency ID. Match their public name and
	-- icon only when one source lacks an ID. Distinct IDs can share a name.
	if row.name and row.icon then
		local previous = list.names[row.name]
		if previous and previous.icon == row.icon and (not previous.id or not row.id) then
			return
		end
		list.names[row.name] = row
	end
	if row.id then
		list.seen[row.id] = true
		list.cache[row.id] = row
	end
	list[#list + 1] = { header = header, row = row }
end

local function AddElvUIRow(list, header, id)
	if not ID(id) or list.seen[id] then
		return
	end
	local row = list.cache[id] or Currency(id)
	if row.state == 'ready' and (not list.hideZero or row.quantity > 0 or row.progress) then
		AddRow(list, header, row)
	end
end

local function ElvUIRows(list)
	local db = E.global.datatexts
	local options = db.settings.Currencies
	if options then
		for _, entry in ipairs(options.tooltipData) do
			if #list > list.limit then
				return
			end
			local id = DTP:IsPublic(entry[2]) and tonumber(entry[2])
			if ID(id) and (options.idEnable[id] or options.idEnable[entry[2]]) then
				local header = options.tooltipData[entry[3]]
				AddElvUIRow(list, header and Text(header[1]) or _G.CURRENCY or L['Currency'], id)
			end
		end
	end
	local custom = {}
	for key, entry in pairs(db.customCurrencies) do
		if type(entry) == 'table' and entry.currencyTooltip and DTP:IsPublic(entry.ID) and DTP:IsPublic(key) then
			local id = tonumber(entry.ID or key)
			if ID(id) and not list.seen[id] then
				custom[#custom + 1] = id
			end
		end
	end
	table.sort(custom)
	for _, id in ipairs(custom) do
		if #list > list.limit then
			break
		end
		AddElvUIRow(list, _G.CUSTOM or L['Custom'], id)
	end
end

local function TooltipRows(data, options, expanded)
	-- One extra eligible row tells us when to offer Shift without reading the entire catalog.
	local limit = not expanded and options.limit > 0 and options.limit or math.huge
	local list = { cache = {}, seen = {}, names = {}, hideZero = options.hideZero, limit = limit }
	for _, row in ipairs(data.rows) do
		if row.id then
			list.cache[row.id] = row
		end
	end
	if GetCurrencyInfo then
		for _, id in ipairs(options.ids) do
			if #list > limit then
				return list
			end
			if ID(id) and not list.seen[id] then
				AddRow(list, L['SNL_DT_CURRENCY_PINNED'], list.cache[id] or Currency(id))
			end
		end
		-- A goal is a tooltip source of its own, including at zero balance.
		-- Reuse panel data and retain a pinned currency's position.
		if next(data.config.goals) then
			local goals = {}
			for id, target in pairs(data.config.goals) do
				if ID(id) and ID(target) and not list.seen[id] then goals[#goals + 1] = id end
			end
			table.sort(goals)
			for _, id in ipairs(goals) do
				if #list > limit then return list end
				AddRow(list, L["SNL_DT_CURRENCY_GOALS"], list.cache[id] or Currency(id))
			end
		end
	end
	if options.panel or (options.watched and data.mode == 'watched') then
		local header = data.mode == 'watched' and L['SNL_DT_WATCHED_CURRENCIES'] or _G.CURRENCY or L['Currency']
		for _, row in ipairs(data.rows) do
			AddRow(list, header, row)
		end
	end
	if options.watched and data.mode ~= 'watched' and GetBackpackInfo then
		for index = 1, MAX_WATCHED_TOKENS or 3 do
			if #list > limit then
				return list
			end
			AddRow(list, L['SNL_DT_WATCHED_CURRENCIES'], Watched(index, list.cache))
		end
	end
	if options.elvui and GetCurrencyInfo and #list <= limit then
		ElvUIRows(list)
	end
	return list
end

local function AccountDetails(row)
	local wide = Flag(row.info.isAccountWide, C_CurrencyInfo.IsAccountWideCurrency, row.id)
	local transferable = Flag(row.info.isAccountTransferable, C_CurrencyInfo.IsAccountTransferableCurrency, row.id)
	if wide ~= nil then
		DT.tooltip:AddDoubleLine('  ' .. L['SNL_DT_ACCOUNT_WIDE'], wide and _G.YES or _G.NO, 0.7, 0.8, 0.9, 1, 1, 1)
	end
	if transferable ~= nil then
		DT.tooltip:AddDoubleLine('  ' .. L['SNL_DT_TRANSFERABLE'], transferable and _G.YES or _G.NO, 0.7, 0.8, 0.9, 1, 1, 1)
	end
end

-- Inline swatches follow the tooltip's text scale and need no extra frames.
local barTexture = [[|TInterface\Buttons\WHITE8X8:6:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t]]
local function GoalRow(config, row, target)
	local color = GoalColor(config, row, target)
	local label = '  ' .. L["SNL_DT_CURRENCY_GOAL"]
	if config.goalBar then
		local width = math.min(80, math.floor(80 * row.quantity / target))
		local filled = width > 0 and format(barTexture, width, color.r * 255, color.g * 255, color.b * 255) or ''
		local empty = width < 80 and format(barTexture, 80 - width, 64, 64, 64) or ''
		label = label .. '  ' .. filled .. empty
	end
	local text = Progress(row.quantity, target)
	if row.quantity >= target then
		text = text .. '  ' .. L["SNL_DT_CURRENCY_GOAL_MET"]
	elseif config.goalRemaining then
		text = text .. '  ' .. format(L["SNL_DT_CURRENCY_GOAL_LEFT"], FormatNumber(target - row.quantity))
	end
	DT.tooltip:AddDoubleLine(label, text, 0.7, 0.8, 0.9, color.r, color.g, color.b)
end

local function CurrencyRows(config, rows)
	local options, header = config.tooltip
	for i, entry in ipairs(rows) do
		if i > rows.limit then
			DT.tooltip:AddLine(L['SNL_DT_CURRENCY_MORE_ROWS'], 0.65, 0.8, 1)
			break
		end
		local section = options.headers and entry.header or _G.CURRENCY or L['Currency']
		if section ~= header then
			if header or config.gold.enable then
				DT.tooltip:AddLine(' ')
			end
			DT.tooltip:AddLine(section)
			header = section
		end
		local row = entry.row
		local capped = options.caps and row.state == 'ready' and row.maximum and row.quantity >= row.maximum
		DT.tooltip:AddDoubleLine(Label(row, config, config.settings[row.id], 'tooltip'), Amount(row, options.caps, true), 1, 1, 1, capped and 0.4 or 1, 1, capped and 0.4 or 1)
		local target = config.goals[row.id]
		if row.state == 'ready' and ID(target) then GoalRow(config, row, target) end
		if options.caps and row.earned then
			DT.tooltip:AddDoubleLine('  ' .. L['SNL_DT_CURRENCY_EARNED'], row.earned, 0.7, 0.8, 0.9, 1, 1, 1)
		end
		if options.caps and row.weekly then
			DT.tooltip:AddDoubleLine('  ' .. L['SNL_DT_CURRENCY_WEEKLY'], row.weekly, 0.7, 0.8, 0.9, 1, 1, 1)
		end
		if options.details and row.info then
			AccountDetails(row)
		end
	end
end

local function Current(panel, config)
	local data = panel.snlCurrencies
	if data and data.config == config and data.mode == config.mode then
		return data
	end
end

local function CanOpenCurrencyTab()
	return (GetCurrencyInfo or GetBackpackInfo) and _G.ToggleCharacter
end

local function Hint(shortcut, action)
	local color = E.media.rgbvaluecolor
	DT.tooltip:AddDoubleLine(shortcut, action, color.r, color.g, color.b, 1, 1, 1)
end

local function OnEnter(panel)
	if not Selected(panel) then
		return
	end
	local config = E.db.snl.dt.currency
	local gold, options = config.gold, config.tooltip
	if not gold.enable and not options.enable then
		return
	end
	local data = Current(panel, config) or Snapshot(config)
	local expanded = IsShiftKeyDown()
	DT:SetupTooltip(panel)
	DT.tooltip:ClearLines()
	if gold.enable then
		DTP:CurrencyGoldTooltip(gold, data.money, expanded)
	end
	if options.enable then
		local rows = TooltipRows(data, options, expanded)
		if #rows > 0 then
			CurrencyRows(config, rows)
		elseif not gold.enable then
			DT.tooltip:AddLine(L['SNL_DT_NO_CURRENCIES'])
		end
	end
	if not config.hideHints then
		DT.tooltip:AddLine(' ')
		if CanOpenCurrencyTab() then
			Hint(L['SNL_DT_CURRENCY_HINT_LEFT'], L['SNL_DT_CURRENCY_HINT_CURRENCY'])
		elseif _G.ToggleAllBags then
			Hint(L['SNL_DT_CURRENCY_HINT_LEFT'], L['SNL_DT_CURRENCY_HINT_BAGS'])
		end
		Hint(L['SNL_DT_CURRENCY_HINT_RIGHT'], L['SNL_DT_CURRENCY_HINT_OPTIONS'])
		if gold.enable then
			Hint(L['SNL_DT_CURRENCY_HINT_SHIFT'], L['SNL_DT_CURRENCY_RESET'])
			if gold.session then
				Hint(L['SNL_DT_CURRENCY_HINT_CTRL'], L['SNL_DT_CURRENCY_HINT_SESSION'])
			end
		end
	end
	DT.tooltip:Show()
end

local function RefreshTooltip(panel)
	if DT.SelectedDatatext == panel and DT.tooltip:IsOwned(panel) and DT.tooltip:IsShown() then
		OnEnter(panel)
	end
end

local function OnEvent(panel, event, id)
	if not Selected(panel) then
		return
	end
	local config = E.db.snl.dt.currency
	if event == 'MODIFIER_STATE_CHANGED' then
		if id == 'LSHIFT' or id == 'RSHIFT' then
			RefreshTooltip(panel)
		end
		return
	elseif event == 'TOKEN_MARKET_PRICE_UPDATED' or event == 'ACCOUNT_MONEY' then
		local gold = config.gold
		if gold.enable and ((event == 'TOKEN_MARKET_PRICE_UPDATED' and gold.token) or (event == 'ACCOUNT_MONEY' and gold.warband)) then
			RefreshTooltip(panel)
		end
		return
	end
	local data = Current(panel, config)
	if data and event == 'PLAYER_MONEY' then
		local display = config.mode == 'gold' or config.showGold
		if display or config.gold.enable then
			data.money = DTP:UpdateCurrencyGold(config.gold, event)
			if display then
				Render(panel, data)
			end
		end
	elseif data and event == 'CURRENCY_DISPLAY_UPDATE' then
		if config.mode == 'custom' and ID(id) then
			for index, row in ipairs(data.rows) do
				if row.id == id then
					data.rows[index] = Currency(id)
					Render(panel, data)
					break
				end
			end
		elseif config.mode ~= 'gold' then
			data.rows = PanelRows(config)
			Render(panel, data)
		end
	else
		data = Snapshot(config, event)
		panel.snlCurrencies = data
		Render(panel, data)
	end
	if (event == 'PLAYER_MONEY' and not config.gold.enable) or (event == 'CURRENCY_DISPLAY_UPDATE' and not config.tooltip.enable) then
		return
	end
	RefreshTooltip(panel)
end

local function OnClick(panel, button)
	if not Selected(panel) or not DTP:IsPublic(button) then
		return
	end
	local gold = E.db.snl.dt.currency.gold
	if button == 'RightButton' then
		if IsShiftKeyDown() then
			DTP:ShowCurrencyGoldMenu(panel)
		elseif not IsControlKeyDown() then
			E:ToggleOptions('snl,modules,datatext,currency')
		elseif gold.enable and gold.session then
			DTP:ResetCurrencySession()
			RefreshTooltip(panel)
		end
	elseif button == 'LeftButton' then
		if CanOpenCurrencyTab() then
			ToggleCharacter('TokenFrame')
		elseif _G.ToggleAllBags then
			ToggleAllBags()
		end
	end
end

local events = { 'PLAYER_MONEY', 'CURRENCY_DISPLAY_UPDATE', 'LOADING_SCREEN_DISABLED', 'MODIFIER_STATE_CHANGED' }
if E.Retail then
	events[#events + 1] = 'ACCOUNT_MONEY'
end
if E.Retail or E.Mists then
	events[#events + 1] = 'TOKEN_MARKET_PRICE_UPDATED'
end
DT:RegisterDatatext(name, 'S&L', events, OnEvent, nil, OnClick, OnEnter, nil, 'S&L ' .. (_G.CURRENCY or L['Currency']))
