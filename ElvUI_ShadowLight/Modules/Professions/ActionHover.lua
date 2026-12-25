local SNL, _, E = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local GetMouseFoci, GetMouseFocus = GetMouseFoci, GetMouseFocus
local SpellIsTargeting = SpellIsTargeting
local GetTargetSpellID = C_Spell and C_Spell.GetTargetSpellID
local TargetSpellIsEnchanting = C_Spell and C_Spell.TargetSpellIsEnchanting
local TargetSpellChecksItemCondition = C_Spell and C_Spell.TargetSpellChecksItemCondition
local DoesItemMatchTargetEnchantingSpell = C_Item and C_Item.DoesItemMatchTargetEnchantingSpell
local DoesItemMatchSpellItemCondition = C_Item and C_Item.DoesItemMatchSpellItemCondition
local GetBagItem = C_TooltipInfo and C_TooltipInfo.GetBagItem
local GetContainerItemInfo = C_Container and C_Container.GetContainerItemInfo
local tooltipFields = { 'leftText', 'rightText' }
local tooltipActions = { disenchant = 'ITEM_DISENCHANT_ANY_SKILL', mill = 'ITEM_MILLABLE', prospect = 'ITEM_PROSPECTABLE' }

local function TooltipText(text)
	if E:IsSecretValue(text) or type(text) ~= 'string' then
		return
	end
	return text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):match('^%s*(.-)%s*$')
end

function Pr:ClearActionHover()
	self.highlightCount = 0
	self.hoverDirty = true
	self.pendingActionItems = nil
	if not self.actionHighlights then
		return
	end
	for _, highlight in ipairs(self.actionHighlights) do
		self:StopProcessingGlow(highlight)
	end
end

function Pr:StopActionHover()
	self:ClearActionHover()
	self.selectedAction = nil
	self.selectedSpell = nil
	self.hoverDirty = nil
	if self.activeActionGlow then
		self:StopProcessingGlow(self.activeActionGlow)
	end
	if self.actionHover then
		self.actionHover:SetScript('OnUpdate', nil)
		self.actionHover:UnregisterAllEvents()
	end
end

local function Slot(focus)
	for _ = 1, 4 do
		if E:IsSecretValue(focus) or not focus or focus.IsForbidden and focus:IsForbidden() then
			return
		end
		local bag = focus.BagID
		local slot = focus.SlotID
		if not bag and focus.GetBagID then
			bag = focus:GetBagID()
			slot = focus:GetID()
		end
		if not bag and focus.GetID and focus:GetParent() then
			local parent = focus:GetParent()
			if parent.GetName and parent:GetName() and parent:GetName():match('^ContainerFrame%d+$') then
				bag, slot = parent:GetID(), focus:GetID()
			end
		end
		if not E:IsSecretValue(bag) and not E:IsSecretValue(slot) and type(bag) == 'number' and bag >= 0 and bag <= 5 and type(slot) == 'number' and slot > 0 then
			return focus, bag, slot
		end
		focus = focus:GetParent()
	end
end

function Pr:UpdateActionHover(fromTimer)
	if InCombatLockdown() or not self.actionHolder or not self.actionHolder:IsShown() or not SpellIsTargeting() then
		self:StopActionHover()
		return
	end
	if GetTargetSpellID then
		local id = GetTargetSpellID()
		if E:IsSecretValue(id) then
			self:ClearActionHover()
			return
		end
		if self.selectedSpell and id ~= self.selectedSpell then
			self:StopActionHover()
			return
		end
		self.selectedSpell = id
	end
	local db = self:GetProcessingConfig()
	local mode = db.highlight
	-- Keep checking the targeting cursor, but only revisit the bags when something changed.
	local hover = mode == 'HOVER' and db.slotGlow.enable
	if fromTimer and not self.hoverDirty and not hover then
		return
	end
	if self.hoverDirty or not fromTimer then
		self:UpdateActiveActionGlow()
	end
	self.hoverDirty = false
	self.pendingActionItems = nil
	if mode == 'NONE' or not db.slotGlow.enable then
		self:ClearActionHover()
		self.hoverDirty = false
		return
	end
	local query
	local enchanting = TargetSpellIsEnchanting and TargetSpellIsEnchanting()
	local condition = TargetSpellChecksItemCondition and TargetSpellChecksItemCondition()
	if E:IsSecretValue(enchanting) or E:IsSecretValue(condition) then
		self:ClearActionHover()
		return
	end
	if enchanting then
		query = DoesItemMatchTargetEnchantingSpell
	elseif condition then
		query = DoesItemMatchSpellItemCondition
	end
	if not query and not tooltipActions[self.selectedAction] and self.selectedAction ~= 'lockpick' and self.selectedAction ~= 'key' then
		self:ClearActionHover()
		return
	end
	self.hoverQuery = query
	self.highlightCount = 0
	if mode == 'ALL' then
		local ranks = {}
		local bag = E.private.bags.enable and E.Bags.BagFrame
		if bag and bag:IsShown() then
			for _, container in pairs(bag.Bags) do
				for _, button in ipairs(container) do
					if button:IsShown() then
						self:HighlightActionSlot(button, ranks)
					end
				end
			end
		else
			local combined = _G.ContainerFrameCombinedBags
			if combined and combined:IsShown() then
				self:HighlightContainer(combined, ranks)
			else
				for index = 1, _G.NUM_CONTAINER_FRAMES or 13 do
					local container = _G['ContainerFrame' .. index]
					if container and container:IsShown() then
						self:HighlightContainer(container, ranks)
					end
				end
			end
		end
	else
		local focus
		if GetMouseFoci then
			focus = GetMouseFoci()[1]
		elseif GetMouseFocus then
			focus = GetMouseFocus()
		end
		self:HighlightActionSlot(focus)
	end
	self:FinishActionHighlights()
end

local function TooltipMatch(self, bag, slot)
	-- Processing markers describe the selected action; applying an enchant
	-- uses a different predicate from destroying or processing an item.
	if not tooltipActions[self.selectedAction] or not GetBagItem then
		if self.hoverQuery and ItemLocation then
			return self.hoverQuery(ItemLocation:CreateFromBagAndSlot(bag, slot))
		end
		return
	end
	local marker = TooltipText(_G[tooltipActions[self.selectedAction]])
	if E:IsSecretValue(marker) or type(marker) ~= 'string' or marker == '' then
		return
	end
	local data = GetBagItem(bag, slot)
	if E:IsSecretValue(data) or type(data) ~= 'table' then
		return
	end
	local lines = data.lines
	if E:IsSecretValue(lines) or type(lines) ~= 'table' then
		return
	end
	local matches = false
	local blocked = self.selectedAction == 'disenchant' and TooltipText(_G.ITEM_DISENCHANT_NOT_DISENCHANTABLE)
	for _, line in ipairs(lines) do
		if not E:IsSecretValue(line) and type(line) == 'table' then
			for _, field in ipairs(tooltipFields) do
				local text = TooltipText(line[field])
				if text then
					if blocked and text == blocked then
						return false
					end
					if text == marker then
						local color = line[field == 'leftText' and 'leftColor' or 'rightColor']
						if not E:IsSecretValue(color) and type(color) == 'table' then
							local r, g = color.r, color.g
							if not E:IsSecretValue(r) and not E:IsSecretValue(g) and type(r) == 'number' and type(g) == 'number' and r > 0.8 and g < 0.2 then
								return false
							end
						end
						matches = true
					end
				end
			end
		end
	end
	if matches and (self.selectedAction == 'mill' or self.selectedAction == 'prospect') then
		if not GetContainerItemInfo then
			return
		end
		local info = GetContainerItemInfo(bag, slot)
		if E:IsSecretValue(info) or type(info) ~= 'table' or E:IsSecretValue(info.stackCount) then
			return
		end
		return type(info.stackCount) == 'number' and info.stackCount >= 5
	end
	return matches
end

function Pr:GetActionItemMatch(bag, slot, ranks)
	local matches = self:GetProcessingDataMatch(bag, slot, ranks)
	if matches == nil then
		matches = TooltipMatch(self, bag, slot)
	end
	if E:IsSecretValue(matches) or matches ~= true then
		return false
	end
	if self.selectedAction == 'disenchant' and self:GetProcessingConfig().excludeSets and SNL.BagInfo:IsSupported() then
		return SNL.BagInfo:IsItemInEquipmentSet(bag, slot) == false
	end
	return true
end

function Pr:HighlightActionSlot(focus, ranks)
	local button, bag, slot = Slot(focus)
	if not button then
		return
	end
	if not self:GetActionItemMatch(bag, slot, ranks) then
		return
	end
	self.actionHighlights = self.actionHighlights or {}
	self.highlightCount = self.highlightCount + 1
	local highlight = self.actionHighlights[self.highlightCount]
	if not highlight then
		highlight = CreateFrame('Frame', nil, UIParent)
		highlight:EnableMouse(false)
		highlight.fill = highlight:CreateTexture(nil, 'OVERLAY')
		highlight.fill:SetAllPoints()
		highlight.fill:SetColorTexture(0.1, 1, 0.3, 0.3)
		self.actionHighlights[self.highlightCount] = highlight
	end
	highlight:ClearAllPoints()
	highlight:SetAllPoints(button)
	-- Independent overlays need a higher strata than Blizzard's bag window.
	local bagFrame = E.private.bags.enable and E.Bags.BagFrame or button:GetParent() or button
	highlight:SetFrameStrata(E.private.bags.enable and bagFrame:GetFrameStrata() or 'DIALOG')
	highlight:SetFrameLevel(math.max(button:GetFrameLevel(), bagFrame:GetFrameLevel()) + 10)
	self:ShowProcessingGlow(highlight, self:GetProcessingConfig().slotGlow)
end

function Pr:HighlightContainer(container, ranks)
	if container.EnumerateValidItems then
		for _, button in container:EnumerateValidItems() do
			if button:IsShown() then
				self:HighlightActionSlot(button, ranks)
			end
		end
	else
		for index = 1, _G.NUM_CONTAINER_ITEMS or 36 do
			local button = _G[container:GetName() .. 'Item' .. index]
			if button and button:IsShown() then
				self:HighlightActionSlot(button, ranks)
			end
		end
	end
end

local function OnEvent(_, event, id, success)
	if event == 'GET_ITEM_INFO_RECEIVED' then
		if not Pr.pendingActionItems or E:IsSecretValue(id) or not Pr.pendingActionItems[id] or E:IsSecretValue(success) or not success then
			return
		end
	elseif event == 'EQUIPMENT_SETS_CHANGED' and not Pr:GetProcessingConfig().excludeSets then
		return
	end
	Pr.hoverDirty = true
end

local function Update(_, elapsed)
	Pr.hoverElapsed = Pr.hoverElapsed + elapsed
	if Pr.hoverElapsed < 0.05 then
		return
	end
	Pr.hoverElapsed = 0
	Pr:UpdateActionHover(true)
end

function Pr:StartActionHover(key)
	self:StopActionHover()
	self.selectedAction = key
	self.hoverElapsed = 0
	self.hoverDirty = true
	for _, action in ipairs(self.ProcessingActions) do
		if action.key == key then
			self.selectedSpell = action.id
			break
		end
	end
	if not self.actionHover then
		self.actionHover = CreateFrame('Frame')
		self.actionHover:SetScript('OnEvent', OnEvent)
	end
	if key == 'disenchant' then
		self.actionHover:RegisterEvent('GET_ITEM_INFO_RECEIVED')
		if SNL.BagInfo:IsSupported() then
			self.actionHover:RegisterEvent('EQUIPMENT_SETS_CHANGED')
		end
	elseif key == 'lockpick' or key == 'key' then
		self.actionHover:RegisterEvent('PLAYER_LEVEL_UP')
	end
	self.actionHover:SetScript('OnUpdate', Update)
end
