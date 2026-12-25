local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local GetMoney, GetTime = GetMoney, GetTime
local format, sort = string.format, table.sort
local lastMoney, nextPriceRequest
local earned, spent = 0, 0

local function ValidMoney(value)
	return T.IsPublicInteger(value, 0, 9007199254740991)
end

local function Money(amount, gold)
	local style = gold.tooltipFormat == 'panel' and gold.format or gold.tooltipFormat
	return ValidMoney(amount) and E:FormatMoney(amount, style, not gold.coins) or L['SNL_DT_UNAVAILABLE']
end

local function RealmKey()
	return E.Forever and E.myRuleset or E.myrealm
end

-- Gold reads its previous balance to calculate session changes. A released
-- panel can remain in AssignedDatatexts after its events are unregistered.
local function GoldActive()
	for panel, data in pairs(DT.AssignedDatatexts) do
		if data.name == 'Gold' and panel:IsEventRegistered('PLAYER_MONEY') then
			return true
		end
	end
end

local function SaveBalance(balance)
	local realm, name = RealmKey(), E.mynameFull
	if not T.PublicText(realm) or not T.PublicText(name) or GoldActive() then
		return
	end
	if not ElvDB.gold or not ElvDB.gold[realm] then
		DT:BuildTables()
	end
	ElvDB.gold[realm][name] = balance
end

function DTP:UpdateCurrencyGold(gold, event)
	local balance = GetMoney()
	if not ValidMoney(balance) then
		lastMoney = nil
		return
	end
	-- Reassignment and profile changes establish a baseline. Several panels
	-- may receive the same PLAYER_MONEY event, but only the first sees a delta.
	if lastMoney and event == 'PLAYER_MONEY' and gold.enable and gold.session then
		local delta = balance - lastMoney
		if delta > 0 then
			earned = earned + delta
		else
			spent = spent - delta
		end
	end
	lastMoney = balance
	SaveBalance(balance)
	return balance
end

function DTP:ResetCurrencySession()
	earned, spent = 0, 0
end

local function Session(gold)
	DT.tooltip:AddLine(' ')
	DT.tooltip:AddLine(L['Session:'])
	DT.tooltip:AddDoubleLine(L['Earned:'], Money(earned, gold), 1, 1, 1, 1, 1, 1)
	DT.tooltip:AddDoubleLine(L['Spent:'], Money(spent, gold), 1, 1, 1, 1, 1, 1)
	local net = earned - spent
	if net ~= 0 then
		DT.tooltip:AddDoubleLine(net > 0 and L['Profit:'] or L['Deficit:'], Money(math.abs(net), gold), net > 0 and 0.4 or 1, net > 0 and 1 or 0.3, 0.3, 1, 1, 1)
	end
end

local function ByName(a, b)
	if a.name == b.name then
		return a.realm < b.realm
	end
	return a.name < b.name
end

local function ByGold(a, b)
	if a.amount == b.amount then
		return ByName(a, b)
	end
	return a.amount > b.amount
end

local function AddCharacter(roster, realm, name, amount, current)
	if not ValidMoney(amount) or not T.PublicText(name) then
		return
	end
	local factions = ElvDB.faction and ElvDB.faction[realm]
	local faction = current and E.myfaction or factions and factions[name]
	if faction == 'Alliance' or faction == 'Horde' then
		roster[faction] = roster[faction] + amount
	else
		faction = nil
	end
	roster.total = roster.total + amount
	roster[#roster + 1] = { name = name, realm = realm, amount = amount, faction = faction, current = current }
end

local function ConnectedRealms()
	return not E.Forever and ElvDB.serverID and ElvDB.serverID[E.serverID]
end

local function AddRealm(roster, realm)
	local balances = ElvDB.gold and ElvDB.gold[realm]
	if balances then
		for name, amount in pairs(balances) do
			if realm ~= roster.realm or name ~= E.mynameFull then
				AddCharacter(roster, realm, name, amount)
			end
		end
	end
end

function DTP:GetCurrencyGoldRoster(balance)
	local realm = RealmKey()
	if not T.PublicText(realm) or not T.PublicText(E.mynameFull) then
		return {}
	end
	local roster = { realm = realm, total = 0, Horde = 0, Alliance = 0 }
	-- Only the tooltip includes the current character and their live balance.
	if balance then
		AddCharacter(roster, realm, E.mynameFull, balance, true)
	end
	AddRealm(roster, realm)
	local connected = ConnectedRealms()
	if connected then
		for key, enabled in pairs(connected) do
			if enabled and key ~= realm then
				AddRealm(roster, key)
			end
		end
	end
	return roster
end

local function CanResetGold(realm, name)
	local current = realm == RealmKey()
	local connected = ConnectedRealms()
	local balances = ElvDB.gold and ElvDB.gold[realm]
	if not balances or (not current and not (connected and connected[realm])) then
		return false
	end
	return not name or ((not current or name ~= E.mynameFull) and ValidMoney(balances[name]))
end

local function ResetGold(_, target)
	local realm, name = target.realm, target.name
	if not CanResetGold(realm, name) then
		return
	end
	local current = realm == RealmKey()

	-- Match ElvUI's roster cleanup, keeping the logged-in character intact.
	for _, field in ipairs({ 'gold', 'class', 'faction' }) do
		local records = ElvDB[field] and ElvDB[field][realm]
		if records then
			if name then
				records[name] = nil
			else
				local player = current and records[E.mynameFull]
				wipe(records)
				if current then
					records[E.mynameFull] = player
				end
			end
		end
	end
	if not name and not current then
		ElvDB.serverID[E.serverID][realm] = nil
	end
	if GoldActive() then
		DT:ForceUpdate_DataText('Gold')
	end
	DT:ForceUpdate_DataText('S&L Currencies')
	local dialog = E.Libs.AceConfigDialog
	if dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI then
		E.Libs.AceConfigRegistry:NotifyChange('ElvUI')
	end
end

function DTP:ConfirmCurrencyGoldReset(realm, name)
	if not CanResetGold(realm, name) then
		return
	end
	E.PopupDialogs.SNL_CURRENCY_RESET = E.PopupDialogs.SNL_CURRENCY_RESET or {
		text = '%s',
		button1 = YES,
		button2 = NO,
		OnAccept = ResetGold,
		timeout = 0,
		whileDead = 1,
		hideOnEscape = true,
	}
	local message = name and format(L['SNL_DT_CURRENCY_RESET_CHARACTER'], name, realm) or format(L['SNL_DT_CURRENCY_RESET_REALM'], realm)
	E:StaticPopup_Show('SNL_CURRENCY_RESET', message, nil, { realm = realm, name = name })
end

local function ByRealm(a, b)
	if a.realm == b.realm then
		return a.name < b.name
	end
	return a.realm < b.realm
end

function DTP:ShowCurrencyGoldMenu(panel)
	local roster = self:GetCurrencyGoldRoster()
	sort(roster, ByRealm)
	local menu = { { text = L['SNL_DT_CURRENCY_RESET'], isTitle = true, notCheckable = true } }
	local realm, list
	for _, entry in ipairs(roster) do
		if realm ~= entry.realm then
			realm = entry.realm
			list = { { text = format(L['SNL_DT_CURRENCY_RESET_ALL'], realm), notCheckable = true, func = DTP.ConfirmCurrencyGoldReset, arg1 = realm } }
			menu[#menu + 1] = { text = realm, hasArrow = true, notCheckable = true, menuList = list }
		end
		list[#list + 1] = { text = entry.name, notCheckable = true, func = DTP.ConfirmCurrencyGoldReset, arg1 = realm, arg2 = entry.name }
	end
	if #roster == 0 then
		menu[#menu + 1] = { text = L['SNL_DT_CURRENCY_RESET_EMPTY'], isTitle = true, notCheckable = true }
	end
	E:SetEasyMenuAnchor(E.EasyMenu, panel)
	E:ComplicatedMenu(menu, E.EasyMenu, nil, nil, nil, 'MENU')
end

local function RealmGold(gold, balance, expanded)
	local roster = DTP:GetCurrencyGoldRoster(balance)
	-- The only known balance is already shown at the top of the tooltip.
	if #roster <= 1 then
		return
	end
	if gold.characters then
		sort(roster, gold.sort == 'name' and ByName or ByGold)
		DT.tooltip:AddLine(' ')
		DT.tooltip:AddLine(L['SNL_DT_CURRENCY_CHARACTERS'])
		for index, entry in ipairs(roster) do
			if not expanded and gold.limit > 0 and index > gold.limit then
				DT.tooltip:AddLine(format(L['SNL_DT_CURRENCY_MORE'], #roster - gold.limit), 0.65, 0.8, 1)
				break
			end
			local classes = ElvDB.class and ElvDB.class[entry.realm]
			local class = entry.current and E.myclass or classes and classes[entry.name]
			local color = class and E:ClassColor(class)
			local icon = entry.faction and format([[|TInterface\FriendsFrame\PlusManz-%s:14|t ]], entry.faction) or ''
			local suffix = entry.realm ~= roster.realm and ' - ' .. entry.realm or ''
			local marker = entry.current and [[ |TInterface\COMMON\Indicator-Green:14|t]] or ''
			DT.tooltip:AddDoubleLine(icon .. entry.name .. suffix .. marker, Money(entry.amount, gold), color and color.r or 1, color and color.g or 1, color and color.b or 1, 1, 1, 1)
		end
	end
	if gold.totals then
		DT.tooltip:AddLine(' ')
		if gold.factions and roster.Alliance > 0 and roster.Horde > 0 then
			DT.tooltip:AddDoubleLine(L['Alliance: '], Money(roster.Alliance, gold), 0.3, 0.65, 1, 1, 1, 1)
			DT.tooltip:AddDoubleLine(L['Horde: '], Money(roster.Horde, gold), 1, 0.3, 0.3, 1, 1, 1)
		end
		DT.tooltip:AddDoubleLine(L['SNL_DT_CURRENCY_REALM'], Money(roster.total, gold), 1, 0.82, 0, 1, 1, 1)
	end
end

function DTP:CurrencyGoldTooltip(gold, balance, expanded)
	DT.tooltip:AddDoubleLine(L['Gold'], Money(balance, gold), 1, 0.82, 0, 1, 1, 1)
	if gold.warband and E.Retail and C_Bank and C_Bank.FetchDepositedMoney and Enum.BankType and Enum.BankType.Account then
		DT.tooltip:AddDoubleLine(L['SNL_DT_CURRENCY_BANK'], Money(C_Bank.FetchDepositedMoney(Enum.BankType.Account), gold), 1, 0.82, 0, 1, 1, 1)
	end
	local token = C_WowTokenPublic
	if gold.token and (E.Retail or E.Mists) and token and token.GetCurrentMarketPrice then
		local now = GetTime()
		if token.UpdateMarketPrice and (not nextPriceRequest or now >= nextPriceRequest) then
			nextPriceRequest = now + 60
			token.UpdateMarketPrice()
		end
		local price = token.GetCurrentMarketPrice()
		DT.tooltip:AddDoubleLine(L['SNL_DT_CURRENCY_TOKEN'], Money(ValidMoney(price) and price > 0 and price or nil, gold), 0.2, 0.8, 1, 1, 1, 1)
	end
	if gold.grays and E.Bags and E.Bags.GetGraysValue then
		local value = E.Bags:GetGraysValue()
		if ValidMoney(value) and value > 0 then
			DT.tooltip:AddDoubleLine(L['Grays'], Money(value, gold), 0.7, 0.7, 0.7, 1, 1, 1)
		end
	end
	if gold.session then
		Session(gold)
	end
	if balance and (gold.characters or gold.totals) then
		RealmGold(gold, balance, expanded)
	end
end
