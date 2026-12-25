local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local Tools = SNL.GarrisonToolbar
local Number, Integer, Text = T.IsPublicNumber, T.IsPublicInteger, T.PublicText
local zoneEvents = { 'PLAYER_ENTERING_WORLD', 'ZONE_CHANGED', 'ZONE_CHANGED_NEW_AREA', 'ZONE_CHANGED_INDOORS', 'PLAYER_REGEN_ENABLED' }
local itemEvents = { 'BAG_UPDATE_DELAYED', 'BAG_UPDATE_COOLDOWN', 'GET_ITEM_INFO_RECEIVED' }
local items = { 114116, 114119, 114120, 139593, 140590, 118903, 118897 }
local itemSet = {}
for _, id in ipairs(items) do
	itemSet[id] = true
end

local function Config()
	return E.db.snl.legacy.garrison.toolbar
end

local function Context()
	local api = _G.C_Garrison
	if not api then
		return
	end
	local inside = api.IsPlayerInGarrison and api.IsPlayerInGarrison(2)
	if not E:IsSecretValue(inside) and inside == true then
		return true
	end
	local ship = api.IsOnShipyardMap and api.IsOnShipyardMap()
	if not E:IsSecretValue(ship) and ship == true then
		return true
	end
	if not E:IsSecretValue(inside) and inside == false and not E:IsSecretValue(ship) and ship == false then
		return false
	end
end

local function Clear(button)
	button:SetAttribute('type', nil)
	button:SetAttribute('item', nil)
	button:Hide()
end

local function Release()
	if not Tools.holder then
		return
	end
	for _, button in pairs(Tools.buttons) do
		Clear(button)
	end
	if Tools.driver then
		UnregisterStateDriver(Tools.holder, 'visibility')
		Tools.driver = nil
	end
	Tools.holder:Hide()
	E:DisableMover('SNL_GarrisonToolsMover')
end

local function Metadata(id)
	local api = _G.C_Item
	local getInfo = api and api.GetItemInfo or _G.GetItemInfo
	if not getInfo then
		return
	end
	local name, _, _, _, _, _, _, _, _, icon = getInfo(id)
	if E:IsSecretValue(name) or E:IsSecretValue(icon) then
		return
	end
	if Text(name) and Integer(icon, 1, 2147483647) then
		return name, icon
	end
	if (name ~= nil and not Text(name)) or (icon ~= nil and not Integer(icon, 1, 2147483647)) then
		return
	end
	Tools.requested = Tools.requested or {}
	if not Tools.requested[id] and api and type(api.RequestLoadItemDataByID) == 'function' then
		Tools.requested[id] = true
		api.RequestLoadItemDataByID(id)
	end
end

function Tools:GetStatus()
	return { state = self.state or 'disabled', pending = self.pending == true }
end

function Tools:RefreshCooldowns()
	if not Config().enable or self.state ~= 'ready' or not Context() then
		return
	end
	local item, container = _G.C_Item, _G.C_Container
	local current = item and item.GetItemCooldown
	local getCooldown = current or (container and container.GetItemCooldown) or _G.GetItemCooldown
	for id, button in pairs(self.buttons) do
		local start, duration, enabled
		if getCooldown then
			start, duration, enabled = getCooldown(id)
		end
		if Number(start, 0, 1e15) and Number(duration, 0, 1e15) and not E:IsSecretValue(enabled) and ((current and type(enabled) == 'boolean') or (not current and (enabled == 0 or enabled == 1))) then
			local active = enabled == true or enabled == 1
			button.cooldown:SetCooldown(active and start or 0, active and duration or 0)
			button.cooldownState = 'ready'
		else
			button.cooldown:SetCooldown(0, 0)
			button.cooldownState = 'unavailable'
		end
	end
end

local function OnEnter(button)
	if not Config().enable or Tools.state ~= 'ready' or not Context() then
		return
	end
	local tooltip = _G.GameTooltip
	if not tooltip or type(tooltip.SetItemByID) ~= 'function' then
		return
	end
	tooltip:SetOwner(button, 'ANCHOR_TOPLEFT')
	tooltip:SetItemByID(button.itemID)
	if button.cooldownState == 'unavailable' then
		tooltip:AddLine(L['SNL_TOOLBAR_COOLDOWN_UNKNOWN'])
	end
	tooltip:Show()
end

local function OnLeave(button)
	local tooltip = _G.GameTooltip
	if tooltip and type(tooltip.IsOwned) == 'function' and tooltip:IsOwned(button) then
		tooltip:Hide()
	end
end

local function CreateHolder()
	if Tools.holder then
		return
	end
	Tools.holder = CreateFrame('Frame', 'SNL_GarrisonTools', _G.UIParent, 'SecureHandlerStateTemplate')
	Tools.holder:Point('LEFT', _G.UIParent, 'LEFT', 24, 0)
	Tools.buttons = {}
	E:CreateMover(Tools.holder, 'SNL_GarrisonToolsMover', L['S&L: Garrison Tools Bar'], nil, nil, nil, 'ALL,S&L')
end

local function Button(id)
	local button = Tools.buttons[id]
	if button then
		return button
	end
	button = CreateFrame('Button', nil, Tools.holder, 'SecureActionButtonTemplate')
	button.itemID = id
	button:RegisterForClicks('LeftButtonUp')
	button:SetAttribute('useOnKeyDown', false)
	button.icon = button:CreateTexture(nil, 'ARTWORK')
	button.icon:SetAllPoints(button)
	button.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
	button.count = button:CreateFontString(nil, 'OVERLAY')
	button.count:FontTemplate(nil, 12, 'OUTLINE')
	button.count:Point('BOTTOMRIGHT', button, 'BOTTOMRIGHT', 0, 1)
	button.cooldown = CreateFrame('Cooldown', nil, button, 'CooldownFrameTemplate')
	button.cooldown:SetAllPoints(button)
	button:SetScript('OnEnter', OnEnter)
	button:SetScript('OnLeave', OnLeave)
	Tools.buttons[id] = button
	return button
end

local function Refresh()
	Tools:UnregisterAllEvents()
	local config = Config()
	if not config.enable and not Tools.holder then
		Tools.state = 'disabled'
		Tools.pending = false
		Tools.requested = {}
		return
	end
	if not E.Retail or type(_G.RegisterStateDriver) ~= 'function' or type(_G.UnregisterStateDriver) ~= 'function' then
		Tools.state = config.enable and 'unsupported' or 'disabled'
		return
	end
	if config.enable then
		for _, event in ipairs(zoneEvents) do
			Tools:RegisterEvent(event, 'OnToolbarEvent')
		end
	end
	local combat = InCombatLockdown()
	if combat then
		Tools.pending = true
		Tools.state = 'pending-combat'
		if not config.enable then
			Tools:RegisterEvent('PLAYER_REGEN_ENABLED', 'OnToolbarEvent')
		end
		return
	end
	Tools.pending = false
	if not config.enable then
		Release()
		Tools.requested = {}
		Tools.state = 'disabled'
		return
	end
	local context = Context()
	if context ~= true then
		Release()
		Tools.state = context == false and 'outside' or 'unavailable'
		return
	end
	for _, event in ipairs(itemEvents) do
		Tools:RegisterEvent(event, 'OnToolbarEvent')
	end
	local api = _G.C_Item
	local countAPI = api and api.GetItemCount or _G.GetItemCount
	local rows = {}
	for _, id in ipairs(items) do
		local count = countAPI and countAPI(id, false, false, false, false)
		local known = Integer(count, 0, 2147483647)
		if config.active == false or (known and count > 0) then
			local name, icon = Metadata(id)
			rows[#rows + 1] = { id = id, count = known and count or nil, name = name, icon = icon }
		end
	end
	-- Metadata APIs may dispatch synchronous callbacks. Recheck policy/combat
	-- before touching protected objects after those calls return.
	if InCombatLockdown() then
		Tools.pending = true
		Tools.state = 'pending-combat'
		return
	end
	local latest = Config()
	if not latest.enable then
		Tools:UnregisterAllEvents()
		Release()
		Tools.state = 'disabled'
		return
	end
	local currentContext = Context()
	if currentContext ~= true then
		Release()
		Tools.state = currentContext == false and 'outside' or 'unavailable'
		return
	end
	if latest ~= config then
		Tools.refreshAgain = true
		return
	end
	if #rows == 0 then
		Release()
		Tools.state = 'empty'
		return
	end
	CreateHolder()
	for _, button in pairs(Tools.buttons) do
		Clear(button)
	end
	local size = Integer(config.buttonsize, 15, 60) and config.buttonsize or 30
	for index, row in ipairs(rows) do
		local button = Button(row.id)
		button:ClearAllPoints()
		button:Point('LEFT', Tools.holder, 'LEFT', (index - 1) * (size + 2), 0)
		button:Size(size, size)
		button.icon:SetTexture(row.icon)
		button.count:SetText(row.count ~= nil and tostring(row.count) or '?')
		local usable = row.name and row.icon and row.count and row.count > 0
		button:SetAttribute('type', usable and 'item' or nil)
		button:SetAttribute('item', usable and 'item:' .. row.id or nil)
		button:Show()
	end
	Tools.holder:Size(#rows * (size + 2) - 2, size)
	E:EnableMover('SNL_GarrisonToolsMover')
	if not Tools.driver then
		RegisterStateDriver(Tools.holder, 'visibility', '[combat] hide; show')
		Tools.driver = true
	end
	Tools.state = 'ready'
	Tools:RefreshCooldowns()
end

function Tools:ForUpdateAll()
	if self.refreshing then
		self.refreshAgain = true
		return
	end
	self.refreshing = true
	for _ = 1, 2 do
		self.refreshAgain = false
		local ok, err = pcall(Refresh)
		if not ok then
			self.refreshing = false
			error(err)
		end
		if not self.refreshAgain then
			break
		end
	end
	self.refreshing = false
end

function Tools:OnToolbarEvent(event, id)
	if event == 'BAG_UPDATE_COOLDOWN' then
		self:RefreshCooldowns()
	elseif event ~= 'GET_ITEM_INFO_RECEIVED' or (not E:IsSecretValue(id) and itemSet[id]) then
		self:ForUpdateAll()
	end
end

function Tools:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule('GarrisonToolbar')
