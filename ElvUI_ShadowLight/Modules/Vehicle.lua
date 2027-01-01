local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local GetVehicleBarIndex = C_ActionBar and C_ActionBar.GetVehicleBarIndex or GetVehicleBarIndex
local GetOverrideBarIndex = C_ActionBar and C_ActionBar.GetOverrideBarIndex or GetOverrideBarIndex

local DVB = SNL.DedicatedVehicleBar
local AB = E.ActionBars
local waiting = false
local PAGE_DRIVER = '[overridebar] override; [vehicleui][possessbar] vehicle; none'
local PAGE_SNIPPET = [[
	local page = 0
	if newstate == 'vehicle' then
		if HasVehicleActionBar() then page = GetVehicleBarIndex()
		elseif HasOverrideActionBar() then page = GetOverrideBarIndex() end
	elseif newstate == 'override' then
		page = GetOverrideBarIndex()
	end
	if page < 1 or page > self:GetAttribute('max-page') then page = 0 end
	self:SetAttribute('state', page)
	control:ChildUpdate('state', page)
]]
local RESET = [[self:SetAttribute('state', 0); control:ChildUpdate('state', 0)]]

local function BarIndex(api)
	if type(api) ~= 'function' then
		return
	end
	local ok, value = pcall(api)
	if ok and not E:IsSecretValue(value) and type(value) == 'number' and value > 0 and value <= 128 and value % 1 == 0 then
		return value
	end
end

local function Config()
	local snl = E.db.snl
	return snl.actionbar and snl.actionbar.vehicle
end

function DVB:GetStatus()
	local LAB = E.Libs and E.Libs.LAB
	local vehiclePage, overridePage = BarIndex(GetVehicleBarIndex), BarIndex(GetOverrideBarIndex)
	local supported = type(_G.RegisterStateDriver) == 'function'
			and type(_G.UnregisterStateDriver) == 'function'
			and LAB
			and type(LAB.CreateButton) == 'function'
			and vehiclePage
			and overridePage
			and type(_G.VehicleExit) == 'function'
		or false
	return {
		supported = supported ~= false and supported ~= nil,
		pending = self.pending == true,
		enabled = self.active == true,
		bindings = 'native-unchanged',
		vehiclePage = vehiclePage,
		overridePage = overridePage,
	}
end

local function Wait(enabled)
	if enabled and not waiting then
		DVB:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		waiting = true
	elseif not enabled and waiting then
		DVB:UnregisterEvent('PLAYER_REGEN_ENABLED')
		waiting = false
	end
end

local function Number(value, default, minimum, maximum)
	return type(value) == 'number' and value == value and value >= minimum and value <= maximum and value or default
end

function DVB:UpdateHotkeys()
	local source = AB.handledBars.bar1
	local enabled, font, size, flags, slug, anchor, x, y, justify, color = AB:GetHotkeyConfig(E.db.snl.actionbar.vehicle)
	local config = {
		hideElements = { hotkey = not enabled or not AB.db.bar1.enabled, macro = true },
		text = {
			hotkey = {
				font = { font = E.Libs.LSM:Fetch('font', font), size = size, flags = flags, slug = slug },
				position = { anchor = anchor, relAnchor = false, offsetX = x, offsetY = y },
				justifyH = justify,
				color = color,
			},
		},
		showGrid = true,
		clickOnDown = false,
		handleOverlay = false,
	}
	for index, button in ipairs(self.bar.buttons) do
		-- ElvUI uses the twelfth Bar 1 button for Exit. LAB only needs its binding name for the label.
		config.keyBoundTarget = source.buttons[index == 7 and 12 or index].keyBoundTarget
		button:UpdateConfig(config)
	end
	if self.bar.MasqueGroup then
		AB:UpdateMasque(self.bar)
	end
end

function DVB:CreateBar()
	if self.bar then
		return
	end
	local bar = CreateFrame('Frame', 'SNL_DedicatedVehicleBar', E.UIParent or _G.UIParent, 'SecureHandlerStateTemplate')
	bar:Point('CENTER', E.UIParent or _G.UIParent, 'CENTER', 0, -180)
	bar:Hide()
	bar:SetAttribute('_onstate-page', PAGE_SNIPPET)
	bar:SetAttribute('max-page', 18)
	bar.buttons = {}
	local useMasque = self.MasqueGroup and E.private.actionbar.masque.actionbars
	if useMasque then
		bar.MasqueGroup = self.MasqueGroup
	end
	for index = 1, 7 do
		local name = index == 7 and 'SNL_DedicatedVehicleExitButton' or 'SNL_DedicatedVehicleBarButton' .. index
		local button = E.Libs.LAB:CreateButton(index, name, bar)
		button.postKeybind = AB.FixKeybindText
		button:RegisterForClicks('LeftButtonUp')
		button:SetAttribute('LABdisableDragNDrop', true)
		button:SetState(0, 'empty')
		button.MasqueSkinned = true -- Keep LAB from restoring default textures over either skin.
		if useMasque then
			button:AddToMasque(bar.MasqueGroup)
		end
		AB:StyleButton(button, nil, useMasque)
		bar.buttons[index] = button
	end
	self.bar, self.exitButton = bar, bar.buttons[7]
	hooksecurefunc(AB, 'UpdateButtonConfig', function(_, barName)
		if barName == 'bar1' and self.active and not InCombatLockdown() then
			self:UpdateHotkeys()
		end
	end)
	E:CreateMover(bar, 'SNL_DedicatedVehicleBarMover', L['Dedicated Vehicle Bar'], nil, nil, nil, 'ALL,ACTIONBARS,S&L')
end

function DVB:ForUpdateAll()
	local db = Config()
	local requested = SNL.initialized and db and db.enable == true and E.private.actionbar.enable
	local status = self:GetStatus()
	local supported = status.supported
	if not requested and not self.bar then
		self.pending = false
		Wait(false)
		return
	end
	local combat = InCombatLockdown()
	if combat then
		self.pending = self.bar ~= nil or (requested and supported) or false
		Wait(self.pending)
		return
	end
	self.pending = false
	Wait(false)
	if not requested or not supported then
		self.active = false
		if self.bar then
			if self.drivers then
				UnregisterStateDriver(self.bar, 'page')
				UnregisterStateDriver(self.bar, 'visibility')
				UnregisterStateDriver(self.exitButton, 'visibility')
				self.drivers = nil
			end
			self.bar:SetAttribute('state-page', nil)
			self.bar:Execute(RESET)
			for index = 1, 6 do
				self.bar.buttons[index]:SetAttribute('action', nil)
			end
			self.exitButton:Hide()
			self.bar:Hide()
			E:DisableMover('SNL_DedicatedVehicleBarMover')
		end
		return
	end
	self:CreateBar()
	local bar = self.bar
	local maximum = math.max(18, status.vehiclePage, status.overridePage)
	bar:SetAttribute('max-page', maximum)
	for page = 1, maximum do
		for index = 1, 6 do
			bar.buttons[index]:SetState(page, 'action', (page - 1) * 12 + index)
		end
		self.exitButton:SetState(page, 'custom', AB.customExitButton)
	end
	local size = Number(db.buttonSize, 40, 12, 128)
	local spacing = Number(db.buttonSpacing, 2, 0, 20)
	local columns = math.floor(Number(db.buttonsPerRow, 7, 1, 7))
	local rows = math.ceil(7 / columns)
	bar:Size(columns * size + (columns - 1) * spacing, rows * size + (rows - 1) * spacing)
	for index, button in ipairs(bar.buttons) do
		button:ClearAllPoints()
		button:Size(size, size)
		button:Point('TOPLEFT', bar, 'TOPLEFT', ((index - 1) % columns) * (size + spacing), -math.floor((index - 1) / columns) * (size + spacing))
	end
	self:UpdateHotkeys()
	-- Secure state transitions resolve current indices in combat, then LAB's
	-- existing _childupdate-state snippet selects these owned button states.
	RegisterStateDriver(bar, 'page', PAGE_DRIVER)
	RegisterStateDriver(bar, 'visibility', '[overridebar][vehicleui][possessbar] show; hide')
	RegisterStateDriver(self.exitButton, 'visibility', '[overridebar] hide; [vehicleui] show; hide')
	self.drivers, self.active = true, true
	E:EnableMover('SNL_DedicatedVehicleBarMover')
end

DVB.PositionAndSizeBar = DVB.ForUpdateAll
DVB.UpdateButtonSettings = DVB.ForUpdateAll
function DVB:Initialize()
	self.MasqueGroup = E.Masque and E.Masque:Group('ElvUI', 'Dedicated Vehicle Bar')
	self:ForUpdateAll()
end

SNL:RegisterModule(DVB:GetName())
