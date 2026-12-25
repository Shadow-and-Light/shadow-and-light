local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP, DD = SNL.LocationPanel, SNL.Dropdowns
local tinsert, wipe = table.insert, wipe
local GetScreenHeight, GetBindLocation = GetScreenHeight, GetBindLocation
local RequestItem = C_Item and C_Item.RequestLoadItemDataByID
local ITEMS, SPELLS, CLOSE, BACK, CHALLENGE_MODE = ITEMS, SPELLS, CLOSE, BACK, CHALLENGE_MODE

LP.MainMenu = {}
LP.SecondaryMenu = {}

local function GetDirection(mode)
	local y = select(2, LP.frame:GetCenter())
	local above = mode == 'UP' or (mode == 'AUTO' and T.IsPublicNumber(y, 0, 100000) and y < GetScreenHeight() / 2)
	if above then
		return 'BOTTOM', 'TOP', 1
	end
	return 'TOP', 'BOTTOM', -1
end

local function ShowMenu(list, frame)
	local config = LP.db.travel
	local width = 'auto'
	if config.widthMode == 'CUSTOM' then
		width = E:Scale(config.customWidthValue)
	elseif config.widthMode == 'PANEL' then
		width = LP.frame:GetWidth()
	end
	if frame:IsShown() then
		frame.snlDropdownGeneration = frame.snlDropdownGeneration + 1
		SNL:DropdownList(list, frame, width, config.justify, frame.snlDropdownPage)
	else
		local anchor, point, y = GetDirection(config.direction)
		-- Share the mover so secure travel buttons never anchor to the resizing panel.
		SNL:DropDown(list, frame, anchor, point, 0, y, LP.frame.mover, width, config.justify)
	end
end

local function StopWatchingItems()
	LP:UnregisterEvent('GET_ITEM_INFO_RECEIVED')
	if RequestItem then
		LP:UnregisterEvent('ITEM_DATA_LOAD_RESULT')
	end
	LP.pendingItems = nil
end

function LP:CancelMenuUpdate()
	if LP.pendingItems then
		StopWatchingItems()
	end
	if LP.refreshTimer then
		LP:CancelTimer(LP.refreshTimer)
		LP.refreshTimer = nil
	end
	if LP.cooldownTimer then
		LP:CancelTimer(LP.cooldownTimer)
		LP.cooldownTimer = nil
	end
end

local function RefreshMenu()
	LP.refreshTimer = nil
	if InCombatLockdown() or not (LP.Menu1:IsShown() or LP.Menu2:IsShown()) then
		return
	end
	-- A late item response must never change the action between press and release.
	if IsMouseButtonDown('LeftButton') then
		LP.refreshTimer = LP:ScheduleTimer(RefreshMenu, 0.2)
		return
	end
	if LP.Menu2:IsShown() then
		if LP.Menu2.spells then LP:ShowSpellMenu(LP.Menu2.title, LP.Menu2.spells) end
	else
		LP:PopulateDropdown()
	end
end

local function CooldownReady()
	LP.cooldownTimer = nil
	if not LP.refreshTimer then
		RefreshMenu()
	end
end

function LP:TravelItemLoaded(_, id, success)
	if not self.pendingItems or not T.IsPublicInteger(id, 1, 2147483647) or not self.pendingItems[id] then
		return
	end
	self.pendingItems[id] = nil
	if not next(self.pendingItems) then
		StopWatchingItems()
	end
	if not self.refreshTimer and not E:IsSecretValue(success) and success ~= false then
		self.refreshTimer = self:ScheduleTimer(RefreshMenu, 0.15)
	end
end

local function WatchItems(pending)
	if not next(pending) then
		return
	end
	LP.pendingItems = pending
	LP:RegisterEvent('GET_ITEM_INFO_RECEIVED', 'TravelItemLoaded')
	if RequestItem then
		LP:RegisterEvent('ITEM_DATA_LOAD_RESULT', 'TravelItemLoaded')
		for id in pairs(pending) do
			if not LP.requestedItems[id] then
				LP.requestedItems[id] = true
				RequestItem(id)
			end
		end
	end
end

function LP:CreateTravelMenus()
	self.requestedItems = {}
	self.Menu1 = CreateFrame('Frame', 'SLE_LocationPanel_RightClickMenu1', E.UIParent, 'BackdropTemplate')
	self.Menu2 = CreateFrame('Frame', 'SLE_LocationPanel_RightClickMenu2', E.UIParent, 'BackdropTemplate')
	for _, menu in ipairs({ self.Menu1, self.Menu2 }) do
		menu:SetTemplate('Transparent', true)
		DD:RegisterMenu(menu)
		menu:Hide()
	end
	self.Menu1:SetScript('OnHide', function()
		if not LP.Menu2:IsShown() then LP:CancelMenuUpdate() end
		wipe(LP.MainMenu)
	end)
	self.Menu2:SetScript('OnHide', function(frame)
		if frame.spells then LP:CancelMenuUpdate() end
		frame.title, frame.spells = nil, nil
		wipe(LP.SecondaryMenu)
	end)
end

local function CloseMainMenu()
	LP.Menu1:Hide()
end

local function CloseSubmenu()
	LP.Menu2:Hide()
end

local function BackToMainMenu()
	CloseSubmenu()
	LP:PopulateDropdown()
end

local function Cooldown(action)
	return DD:GetCooldownSeconds(action.buttonType == 'item' and 'Item' or 'Spell', action.ID)
end

local function BeginSubmenu(title, spells)
	LP:CancelMenuUpdate()
	local menu = LP.SecondaryMenu
	LP.Menu2.title, LP.Menu2.spells = title, spells
	wipe(menu)
	tinsert(menu, { text = BACK, arrow = 'LEFT', back = true, func = BackToMainMenu })
	tinsert(menu, { text = title, title = true, nohighlight = true })
	return menu
end

local function ShowSubmenu(menu)
	tinsert(menu, { text = CLOSE, title = true, ending = true, func = CloseSubmenu })
	ShowMenu(menu, LP.Menu2)
end

local function ShowWaypoints()
	local menu = BeginSubmenu(L['SNL_LOCATION_WAYPOINTS'])
	LP:AddWaypointRows(menu)
	ShowSubmenu(menu)
end

-- Retain hidden spells so they can return on this page as their cooldowns end.
function LP:ShowSpellMenu(title, spells)
	local menu, nextReady = BeginSubmenu(title, spells)
	for _, row in ipairs(spells) do
		local remaining = Cooldown(row.secure)
		if remaining and self.db.travel.cooldownMode == 'HIDE' then
			nextReady = math.min(nextReady or remaining, remaining)
		else
			row.cooldown = remaining
			tinsert(menu, row)
		end
	end
	ShowSubmenu(menu)
	if nextReady then
		self.cooldownTimer = self:ScheduleTimer(CooldownReady, nextReady + 0.15)
	end
end

local function AddSpellMenu(list, title, spells)
	local first
	for _, row in ipairs(spells) do
		if not row.cooldown or LP.db.travel.cooldownMode ~= 'HIDE' then
			first = row
			break
		end
	end
	if not first then return end
	tinsert(list, {
		text = title,
		spells = spells,
		icon = first.icon or 134400,
		arrow = 'RIGHT',
		func = function()
			LP:ShowSpellMenu(title, spells)
		end,
	})
end

local function AddCategory(key, title, rows)
	if #rows == 0 then
		return
	end
	local collapsed = LP.db.travel.collapsed
	tinsert(LP.MainMenu, {
		text = title, title = true, arrow = collapsed[key] and 'RIGHT' or 'DOWN',
		func = function()
			collapsed[key] = not collapsed[key] or nil
			LP:PopulateDropdown()
		end,
	})
	if not collapsed[key] then
		for _, row in ipairs(rows) do
			tinsert(LP.MainMenu, row)
		end
	end
end

local function AddEntry(menu, list, data, submenu)
	if not data.text or menu.seen[data.key] then
		return
	end
	menu.seen[data.key] = true
	local settings = LP.db.travel
	if settings.hidden[data.key] then
		return
	end
	local pinned = menu.pins[data.key]
	local cooldown = Cooldown(data.secure)
	if cooldown and settings.cooldownMode == 'HIDE' then
		menu.nextReady = math.min(menu.nextReady or cooldown, cooldown)
		if pinned or not submenu then return end
	end
	local row = {
		text = LP:TravelLabel(data, pinned),
		icon = data.icon,
		quality = data.quality,
		UseTooltip = true,
		secure = data.secure,
		-- Don't redraw between a secure click and the dropdown's delayed close.
		func = LP.CancelMenuUpdate,
		cooldown = cooldown,
	}
	if pinned then
		menu.pins[data.key] = row
	else
		tinsert(list, row)
	end
end

local function AddHearthstone(menu)
	local settings, priority = LP.db.travel, {}
	for i, id in ipairs(settings.hearthstoneOrder) do
		priority[id] = i
	end
	local chosen, rank, toys = nil, math.huge, {}
	for _, item in ipairs(LP.Hearthstones) do
		if item.text then
			if menu.pins[item.key] then
				AddEntry(menu, menu.items, item)
			end
			if item.secure.isToy then
				tinsert(toys, item)
				local index = priority[item.id] or math.huge
				if not chosen or not chosen.secure.isToy or index < rank then
					chosen, rank = item, index
				end
			elseif not chosen then
				chosen = item
			end
		end
	end
	if settings.randomHearthstone and #toys > 0 then
		-- Keep the roll stable when a category is collapsed or an item loads.
		chosen = nil
		for _, toy in ipairs(toys) do
			if toy.id == LP.randomToy then
				chosen = toy
				break
			end
		end
		chosen = chosen or toys[math.random(#toys)]
		LP.randomToy = chosen.id
	end
	if chosen then
		AddEntry(menu, menu.items, chosen)
	end
end

local function AddSpells(menu, ids, learned, title)
	local spells = {}
	LP:SpellList(ids, spells, learned, not title)
	local rows = title and {} or menu.spells
	for _, spell in ipairs(spells) do
		AddEntry(menu, rows, spell, title)
	end
	if title then
		AddSpellMenu(menu.spells, title, rows)
	end
end

local function AddTravelSpells(menu, config)
	local flyouts, learned
	if LP.GetTravelFlyouts then
		flyouts, learned = LP:GetTravelFlyouts()
	end
	if config.showSpells then
		AddSpells(menu, LP.Spells[E.myclass], learned)
		AddSpells(menu, LP.Spells.racials[E.myrace], learned)
	end
	if config.showDungeons and LP.Spells.challenge then
		AddSpells(menu, flyouts and flyouts.challenge or LP.Spells.challenge, learned, E.Retail and L['SNL_LOCATION_PATHS'] or CHALLENGE_MODE)
	end
	if config.showSpells and E.myclass == 'MAGE' then
		if config.showTeleports then
			AddSpells(menu, flyouts and flyouts.teleports or LP.Spells.teleports[E.myfaction], learned, L['Teleports'])
		end
		if config.showPortals then
			AddSpells(menu, flyouts and flyouts.portals or LP.Spells.portals[E.myfaction], learned, L['Portals'])
		end
	end
	return learned
end

local function BuildMenu()
	local config, pending = LP.db.travel, LP:PopulateItems()
	local menu = { items = {}, engineering = {}, spells = {}, custom = {}, seen = {}, pins = {} }
	for _, key in ipairs(config.favorites) do
		menu.pins[key] = true
	end
	AddHearthstone(menu)
	for _, item in ipairs(LP.PortItems) do
		AddEntry(menu, menu.items, item)
	end
	for _, item in ipairs(LP.EngineerItems) do
		AddEntry(menu, menu.engineering, item)
	end
	local learned = not config.hidden.spells and AddTravelSpells(menu, config)
	if config.showCustom then
		for _, item in ipairs(LP:CustomTravelList(menu.seen, learned, pending)) do
			AddEntry(menu, menu.custom, item)
		end
	end

	local list = LP.MainMenu
	wipe(list)
	local home = config.showBind and GetBindLocation and T.PublicText(GetBindLocation())
	if home then
		tinsert(list, { text = L['SNL_LOCATION_HOME'], detail = home, title = true, nohighlight = true })
	end
	local favorites = {}
	for _, key in ipairs(config.favorites) do
		local row = menu.pins[key]
		if type(row) == 'table' then
			tinsert(favorites, row)
			menu.pins[key] = nil
		end
	end
	AddCategory('favorites', L['SNL_LOCATION_FAVORITES'], favorites)
	local titles = { items = ITEMS, engineering = LP.EngineerName, spells = SPELLS, custom = L['SNL_LOCATION_CUSTOM'] }
	for _, key in ipairs(LP:TravelCategoryOrder()) do
		if titles[key] then
			AddCategory(key, titles[key], menu[key])
		end
	end
	if LP:HasWaypointProvider(config.waypointProvider) then
		tinsert(list, { text = L['SNL_LOCATION_WAYPOINTS'], arrow = 'RIGHT', func = ShowWaypoints })
	end
	if #list == 0 then
		tinsert(list, { text = NONE or L['None'], title = true, nohighlight = true })
	end
	tinsert(list, { text = CLOSE, title = true, ending = true, func = CloseMainMenu })
	return pending, menu.nextReady
end

function LP:PopulateDropdown(click)
	if not self.db.enable or not self.db.travel.enable or InCombatLockdown() then
		self:CancelMenuUpdate()
		return
	end
	if not self.Menu1 then
		self:CreateTravelMenus()
	end
	if click then
		if self.Menu1:IsShown() or self.Menu2:IsShown() then
			CloseMainMenu()
			CloseSubmenu()
			return
		end
		self.randomToy = nil
		wipe(self.requestedItems)
	end
	self:CancelMenuUpdate()
	local pending, nextReady = BuildMenu()
	ShowMenu(self.MainMenu, self.Menu1)
	WatchItems(pending)
	if nextReady then
		self.cooldownTimer = self:ScheduleTimer(CooldownReady, nextReady + 0.15)
	end
end
