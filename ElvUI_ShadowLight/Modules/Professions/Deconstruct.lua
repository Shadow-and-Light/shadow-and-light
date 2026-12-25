local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local GetItemCount = C_Item and C_Item.GetItemCount or GetItemCount

function Pr:IsProcessingSupported()
	return RegisterStateDriver ~= nil and UnregisterStateDriver ~= nil
end

local function Clear(button)
	button:SetAttribute('type', nil)
	button:SetAttribute('spell', nil)
	button:SetAttribute('item', nil)
	button:Hide()
end
local function Release()
	Pr:StopActionHover()
	if not Pr.actionHolder then
		return
	end
	for _, button in pairs(Pr.actionButtons) do
		Clear(button)
	end
	if Pr.actionDriver then
		UnregisterStateDriver(Pr.actionHolder, 'bagcombat')
		Pr.actionDriver = nil
	end
	Pr.actionHolder:Hide()
	Pr:ReleaseActionBag()
end
local function PrepareActions()
	local actions = {}
	for _, action in ipairs(Pr.ProcessingActions) do
		local name = Pr[action.field]
		if name and Pr:GetCraftingRoute(action.key) == 'learned-spell-cursor' then
			actions[#actions + 1] = { key = action.key, id = action.id, name = name, kind = 'spell' }
		end
	end
	local id = Pr:GetProcessingConfig().keyItemID
	if not E:IsSecretValue(id) and type(id) == 'number' and id > 0 and id <= 2147483647 and id % 1 == 0 and GetItemCount then
		local count = GetItemCount(id, false, false, false, false)
		if not E:IsSecretValue(count) and type(count) == 'number' and count > 0 then
			actions[#actions + 1] = { key = 'key', id = id, name = L['SNL_PROCESSING_KEY_BUTTON'], kind = 'item' }
		end
	end
	return actions
end
function Pr:GetProcessingStatus()
	return { state = self.processingState or 'disabled', pending = self.processingPending == true, actions = self.preparedActions or {} }
end
function Pr:CreateActionHolder()
	if self.actionHolder then
		return
	end
	self.actionHolder = CreateFrame('Frame', 'SNL_ProfessionActions', _G.UIParent, 'SecureHandlerStateTemplate')
	self.actionHolder:SetAttribute(
		'_onstate-bagcombat',
		[[
		local bag = self:GetFrameRef('bag')
		if newstate == 'show' and bag and bag:IsShown() then self:Show() else self:Hide() end
	]]
	)
	self.actionButtons = {}
end

function Pr:ForUpdateAll(event, addon)
	if event == 'ADDON_LOADED' and addon ~= 'Blizzard_UIPanels_Game' and addon ~= 'ElvUI' then
		return
	end

	local config = self:GetProcessingConfig()
	if self.selectedAction then
		self.hoverDirty = true
	end
	-- Only the optional key button depends on bag contents.
	if event == 'BAG_UPDATE_DELAYED' and self.processingState == 'ready' and not config.keyItemID then
		return
	end

	self:UnregisterAllEvents()
	if not config.enable and not self.actionHolder then
		self:UpdateSkills()
		self.preparedActions = {}
		self.processingPending = false
		self.processingState = 'disabled'
		return
	end
	if not self:IsProcessingSupported() then
		self.processingState = config.enable and 'unavailable' or 'disabled'
		return
	end
	if config.enable then
		self:WatchActionBags()
		for _, event in ipairs({ 'SPELLS_CHANGED', 'SKILL_LINES_CHANGED', 'BAG_UPDATE_DELAYED', 'PLAYER_ENTERING_WORLD', 'PLAYER_REGEN_ENABLED', 'ADDON_LOADED' }) do
			self:RegisterEvent(event, 'ForUpdateAll')
		end
	end
	local combat = InCombatLockdown()
	if combat then
		self.processingPending = true
		self.processingState = 'pending-combat'
		if not config.enable then
			self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		end
		return
	end
	self.processingPending = false
	if self.processingGlowSettings ~= config then
		self:ClearActionHover()
		if self.activeActionGlow then
			self:StopProcessingGlow(self.activeActionGlow)
		end
		self.processingGlowSettings = config
	end
	self:UpdateSkills()
	if not config.enable then
		Release()
		self.preparedActions = {}
		self.processingState = 'disabled'
		return
	end
	local actions = PrepareActions()
	self.preparedActions = actions
	if #actions == 0 then
		Release()
		self.processingState = 'unavailable'
		return
	end
	local bag, elvui = self:GetActionBag()
	if not bag then
		Release()
		self.processingState = 'waiting-bags'
		return
	end
	self:CreateActionHolder()
	for _, button in pairs(self.actionButtons) do
		Clear(button)
	end
	for index, action in ipairs(actions) do
		local button = self.actionButtons[action.key]
		if not button then
			button = CreateFrame('Button', nil, self.actionHolder, 'SecureActionButtonTemplate,BackdropTemplate')
			button:RegisterForClicks('LeftButtonUp')
			button:SetAttribute('useOnKeyDown', false)

			self.actionButtons[action.key] = button
		end
		button:ClearAllPoints()
		button:Point('LEFT', self.actionHolder, 'LEFT', (index - 1) * 24, 0)
		self:StyleActionButton(button, action)
		button:SetAttribute('type', action.kind)
		button:SetAttribute(action.kind, action.kind == 'spell' and action.id or 'item:' .. action.id)
		button:Show()
	end
	if self.selectedAction then
		local selected = self.actionButtons[self.selectedAction]
		if not selected or not selected:IsShown() then
			self:StopActionHover()
		end
	end
	self.actionHolder:Size(#actions * 24 - 4, 20)
	self:PlaceActionBag(bag, elvui)
	if not self.actionDriver then
		RegisterStateDriver(self.actionHolder, 'bagcombat', '[combat] hide; show')
		self.actionDriver = true
	end
	self.processingState = 'ready'
end
