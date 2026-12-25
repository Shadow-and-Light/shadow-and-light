local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local Orders = SNL.WorkOrders
local Number, Integer, Text = T.IsPublicNumber, T.IsPublicInteger, T.PublicText

local buildingFlags = {
	[8] = 'autoWar',
	[9] = 'autoWar',
	[10] = 'autoWar',
	[111] = 'autoTrade',
	[144] = 'autoTrade',
	[145] = 'autoTrade',
	[205] = 'autoShip',
	[206] = 'autoShip',
	[207] = 'autoShip',
}
local function Config(key)
	return E.db.snl.legacy[key].autoOrder
end

function Orders:Enabled()
	return Config('garrison').enable or Config('orderhall').enable or Config('warcampaign').enable
end

function Orders:IsSupported()
	local api = _G.C_Garrison
	return E.Retail == true and type(api) == 'table' and type(api.RequestShipmentCreation) == 'function'
end

function Orders:GetStatus()
	return { state = self.state or 'disabled', context = self.context, count = self.count, reason = self.reason }
end

local function State(state, reason, context, count)
	Orders.state, Orders.reason, Orders.context, Orders.count = state, reason, context, count
	if Orders.session and Orders.session.attempted and (state == 'requested' or state == 'failed' or state == 'shipment-started') then
		Orders.session.state, Orders.session.reason, Orders.session.context, Orders.session.count = state, reason, context, count
	end
end

local function Scope(container, plot, followerID)
	if container == 239 then
		return Config('warcampaign').enable and 'warcampaign' or false
	end
	local api = _G.C_Garrison
	local ship = api.IsOnShipyardMap and api.IsOnShipyardMap()
	local inside = api.IsPlayerInGarrison and api.IsPlayerInGarrison(2)
	local shipKnown = not E:IsSecretValue(ship) and type(ship) == 'boolean'
	if (shipKnown and ship) or (not E:IsSecretValue(inside) and inside == true) then
		local config = Config('garrison')
		if not config.enable then
			return false
		end
		-- A missing shipyard result must not bypass the player's autoShip choice.
		if not shipKnown then
			return
		end
		if ship then
			return config.autoShip and 'garrison' or false, 'autoShip'
		end
		local building = api.GetOwnedBuildingInfo and api.GetOwnedBuildingInfo(plot)
		if not Integer(building, 1, 2147483647) then
			return
		end
		local flag = buildingFlags[building]
		return (not flag or config[flag] == true) and 'garrison' or false, flag
	end
	local hall = api.IsPlayerInGarrison and api.IsPlayerInGarrison(3)
	if not E:IsSecretValue(hall) and hall == true then
		local config = Config('orderhall')
		if not config.enable then
			return false
		end
		if followerID ~= nil then
			return 'orderhall'
		end
		return config.autoEquip == true and 'orderhall' or false, 'autoEquip'
	end
	if not shipKnown or E:IsSecretValue(inside) or E:IsSecretValue(hall) or type(inside) ~= 'boolean' or type(hall) ~= 'boolean' then
		return
	end
	return false
end

local function VerifyCosts(available, maximum, owned)
	local api = _G.C_Garrison
	local pending = api.GetNumPendingShipments and api.GetNumPendingShipments()
	if not Integer(pending, 0, 10000) or available > maximum - owned - pending then
		return false
	end
	local quest = api.IsOnShipmentQuestForNPC and api.IsOnShipmentQuestForNPC()
	if E:IsSecretValue(quest) or quest ~= false then
		return false
	end
	local reagents = api.GetNumShipmentReagents and api.GetNumShipmentReagents()
	local currencies = api.GetNumShipmentCurrencies and api.GetNumShipmentCurrencies()
	if not Integer(reagents, 0, 20) or not Integer(currencies, 0, 20) then
		return false
	end
	if reagents > 0 and not api.GetShipmentReagentInfo then
		return false
	end
	if currencies > 0 and not (api.GetShipmentReagentCurrencyInfo and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo) then
		return false
	end

	for index = 1, reagents do
		local name, _, _, needed, quantity = api.GetShipmentReagentInfo(index)
		if not Text(name) or not Integer(needed, 1, 9007199254740991) or not Integer(quantity, 0, 9007199254740991) or available > math.floor(quantity / needed) then
			return false
		end
	end
	for index = 1, currencies do
		local id, needed = api.GetShipmentReagentCurrencyInfo(index)
		if not Integer(id, 1, 2147483647) or not Integer(needed, 1, 9007199254740991) then
			return false
		end
		local info = C_CurrencyInfo.GetCurrencyInfo(id)
		if E:IsSecretValue(info) or type(info) ~= 'table' or not Text(info.name) or not Number(info.quantity, 0, 9007199254740991) or available > math.floor(info.quantity / needed) then
			return false
		end
		local returnedID = info.currencyID
		if E:IsSecretValue(returnedID) or (returnedID ~= nil and (not Integer(returnedID, 1, 2147483647) or returnedID ~= id)) then
			return false
		end
	end
	return true
end

local function MatchesShipment(frame, maximum, owned, plot)
	return not E:IsSecretValue(frame.maxShipments) and frame.maxShipments == maximum and not E:IsSecretValue(frame.ownedShipments) and frame.ownedShipments == owned and not E:IsSecretValue(frame.plotID) and frame.plotID == plot
end

local function Observe(self, frame, success, maximum, owned, plot)
	if not E.Retail or not frame or frame ~= _G.GarrisonCapacitiveDisplayFrame then
		return
	end
	if E:IsSecretValue(success) or not (success == true or Integer(success, 1, 2147483647)) then
		return
	end
	local visible = frame:IsVisible()
	if E:IsSecretValue(visible) or visible ~= true then
		return
	end
	local container = frame.containerID
	if not Integer(container, 1, 2147483647) then
		return
	end
	local initialSession = self.session
	if self.session and self.session.container ~= container then
		State('unknown', 'session-changed')
		return
	end
	if self.session and self.session.attempted then
		return
	end
	if not Integer(maximum, 1, 10000) or not Integer(owned, 0, 10000) or not Integer(plot, 0, 2147483647) or not MatchesShipment(frame, maximum, owned, plot) then
		State('unknown', 'stale-frame')
		return
	end
	local available = frame.available
	if not Integer(available, 1, 10000) then
		State('waiting', 'no-available-orders')
		return
	end
	if InCombatLockdown() or IsShiftKeyDown() then
		State('paused', 'combat-or-modifier')
		return
	end
	local api = _G.C_Garrison
	if type(api) ~= 'table' or type(api.RequestShipmentCreation) ~= 'function' or not VerifyCosts(available, maximum, owned) then
		State('unknown', 'cost-data-unavailable')
		return
	end
	if not api.GetShipmentItemInfo then
		State('unknown', 'shipment-data-unavailable')
		return
	end
	local name, _, _, itemID, followerID = api.GetShipmentItemInfo()
	if not Text(name) or E:IsSecretValue(itemID) or E:IsSecretValue(followerID) or (itemID ~= nil and not Integer(itemID, 1, 2147483647)) or (followerID ~= nil and not Integer(followerID, 1, 2147483647)) or (itemID == nil and followerID == nil) then
		State('unknown', 'shipment-data-unavailable')
		return
	end
	local context, requiredFlag = Scope(container, plot, followerID)
	if context == nil then
		State('unknown', 'context-unavailable')
		return
	end
	if context == false then
		State('unmatched')
		return
	end
	local finalVisible = frame:IsVisible()
	local currentPolicy = Config(context)
	if
		not self:Enabled()
		or self.session ~= initialSession
		or frame ~= _G.GarrisonCapacitiveDisplayFrame
		or currentPolicy.enable ~= true
		or (requiredFlag and currentPolicy[requiredFlag] ~= true)
		or E:IsSecretValue(finalVisible)
		or finalVisible ~= true
		or InCombatLockdown()
		or IsShiftKeyDown()
		or E:IsSecretValue(frame.containerID)
		or frame.containerID ~= container
		or E:IsSecretValue(frame.available)
		or frame.available ~= available
		or not MatchesShipment(frame, maximum, owned, plot)
	then
		return
	end
	self.session = self.session or { container = container }
	-- Deduplication and reentrancy ownership precede the server/native call.
	self.session.attempted = true
	local session = self.session
	State('requested', nil, context, available)
	self.requesting = true
	local ok, result = pcall(api.RequestShipmentCreation, available)
	self.requesting = false
	if self.session ~= session or not self:Enabled() then
		return
	end
	if not ok or E:IsSecretValue(result) or result == false then
		State('failed', 'native-request-rejected', context, available)
		E:Print(L['SNL_WORKORDER_FAILED'])
	end
end

function Orders:Observe(...)
	if not self:Enabled() or self.observing or self.requesting then
		return
	end
	self.observing = true
	local ok, err = pcall(Observe, self, ...)
	self.observing = false
	if not ok then
		error(err)
	end
end

function Orders:OnNativeEvent(frame, event, ...)
	if frame ~= _G.GarrisonCapacitiveDisplayFrame then
		return
	end
	if event == 'SHIPMENT_CRAFTER_CLOSED' then
		self:ResetWorkOrderSession()
	elseif not self:Enabled() then
		return
	elseif event == 'SHIPMENT_CRAFTER_OPENED' then
		local container = ...
		if Integer(container, 1, 2147483647) then
			self.session = { container = container }
			State('waiting')
		end
	elseif event == 'SHIPMENT_UPDATE' and self.session and self.session.attempted then
		local started = ...
		if not E:IsSecretValue(started) and started == true and not E:IsSecretValue(frame.containerID) and frame.containerID == self.session.container then
			State('shipment-started', nil, self.context, self.count)
		end
	end
end

function Orders:Bind()
	local frame = _G.GarrisonCapacitiveDisplayFrame
	if type(_G.GarrisonCapacitiveDisplayFrame_Update) ~= 'function' or not frame or type(frame.HookScript) ~= 'function' then
		return false
	end
	self.frames = self.frames or {}
	if not self.frames[frame] then
		frame:HookScript('OnEvent', function(owner, event, ...)
			Orders:OnNativeEvent(owner, event, ...)
		end)
		frame:HookScript('OnHide', function(owner)
			if owner == _G.GarrisonCapacitiveDisplayFrame then
				Orders:ResetWorkOrderSession()
			end
		end)
		self.frames[frame] = true
	end
	if not self.hooked then
		hooksecurefunc('GarrisonCapacitiveDisplayFrame_Update', function(...)
			Orders:Observe(...)
		end)
		self.hooked = true
	end
	return true
end

function Orders:ForUpdateAll(event, addon)
	if event == 'ADDON_LOADED' and addon ~= 'Blizzard_GarrisonUI' then
		return
	end

	self:UnregisterAllEvents()
	if not self:Enabled() then
		State('disabled')
		return
	end
	if not self:IsSupported() then
		State('unsupported')
		return
	end
	self:RegisterEvent('PLAYER_ENTERING_WORLD', 'ResetWorkOrderSession')
	if not self:Bind() then
		self:RegisterEvent('ADDON_LOADED', 'ForUpdateAll')
		State('waiting-for-native-ui')
	elseif self.session and self.session.state then
		State(self.session.state, self.session.reason, self.session.context, self.session.count)
	else
		State('waiting')
	end
end

function Orders:ResetWorkOrderSession()
	self.session = nil
	State(self:Enabled() and 'waiting' or 'disabled')
end

function Orders:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule('WorkOrders')
