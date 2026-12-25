local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local M = SNL:NewModule('MerchantCompanion', 'AceEvent-3.0')
SNL.MerchantCompanion = M

-- Validate merchant data once, before passing it to the catalog UI.
local Integer, Text = T.IsPublicInteger, T.PublicText

function M:GetItemCount()
	if not GetMerchantNumItems then
		return
	end
	local count = GetMerchantNumItems()
	if Integer(count, 0, 1000000) then
		return count
	end
end

function M:GetItem(index)
	if not Integer(index, 1, 1000000) then
		return
	end
	local item = { index = index, state = 'unknown' }
	local name, texture, price, stack, available, purchasable, usable, extended
	if C_MerchantFrame and type(C_MerchantFrame.GetItemInfo) == 'function' then
		local data = C_MerchantFrame.GetItemInfo(index)
		if E:IsSecretValue(data) or type(data) ~= 'table' then
			return item
		end
		name, texture, price = data.name, data.texture, data.price
		stack, available = data.stackCount, data.numAvailable
		purchasable, usable, extended = data.isPurchasable, data.isUsable, data.hasExtendedCost
	elseif type(GetMerchantItemInfo) == 'function' then
		name, texture, price, stack, available, purchasable, usable, extended = GetMerchantItemInfo(index)
	end
	item.name = Text(name)
	-- Struct defaults do not prove a loading item is free or in stock.
	if not item.name then
		return item
	end
	item.state = 'ready'
	if Integer(texture, 1, 2147483647) or Text(texture) then
		item.texture = texture
	end
	if Integer(price, 0, 1000000000000) then
		item.price = price
	end
	if Integer(stack, 1, 1000000) then
		item.stack = stack
	end
	if Integer(available, -1, 1000000) then
		item.available = available
	end
	if not E:IsSecretValue(purchasable) and type(purchasable) == 'boolean' then
		item.purchasable = purchasable
	end
	if not E:IsSecretValue(usable) and type(usable) == 'boolean' then
		item.usable = usable
	end
	if not E:IsSecretValue(extended) and type(extended) == 'boolean' then
		item.extended = extended
	end
	if GetMerchantItemLink then
		item.link = Text(GetMerchantItemLink(index))
	end
	if GetMerchantItemID then
		local id = GetMerchantItemID(index)
		if Integer(id, 1, 2147483647) then
			item.id = id
		end
	end

	item.costs = {}
	item.costState = item.extended == false and 'ready' or 'unknown'
	if item.extended and GetMerchantItemCostInfo and GetMerchantItemCostItem then
		local count = GetMerchantItemCostInfo(index)
		if Integer(count, 1, 10) then
			item.costState = 'ready'
			for costIndex = 1, count do
				local _, amount, link, currency = GetMerchantItemCostItem(index, costIndex)
				link, currency = Text(link), Text(currency)
				if Integer(amount, 1, 1000000000) and (link or currency) then
					item.costs[#item.costs + 1] = { amount = amount, link = link, name = currency }
				else
					item.costState = 'unknown'
				end
			end
		end
	end

	local info = C_Item and C_Item.GetItemInfo or GetItemInfo
	if item.link and info then
		local _, _, quality, level, _, kind, subtype = info(item.link)
		if Integer(quality, 0, 8) then
			item.quality = quality
		end
		if Integer(level, 0, 100000) then
			item.baseLevel = level
		end
		item.kind, item.subtype = Text(kind), Text(subtype)
	end
	return item
end

function M:GetCatalog()
	local count = self:GetItemCount()
	local result = { items = {}, state = 'unknown', unknown = 0 }
	if not count then
		return result
	end
	result.total, result.state = count, 'ready'
	for index = 1, math.min(count, 1000) do
		local item = self:GetItem(index)
		result.items[#result.items + 1] = item
		if item.state ~= 'ready' then
			result.unknown = result.unknown + 1
		elseif (item.id and not item.link) or (item.link and not item.quality) or (item.extended and item.costState ~= 'ready') then
			result.pendingInfo = true
		end
	end
	result.truncated = count > #result.items
	return result
end

function M:FilterCatalog(snapshot, query)
	query = Text(query) or ''
	if #query > 512 then
		return {}
	end
	query = string.lower(query)
	local result = {}
	for _, item in ipairs(snapshot.items) do
		local text = (item.name or '') .. ' ' .. (item.kind or '') .. ' ' .. (item.subtype or '') .. ' ' .. (item.id and tostring(item.id) or '')
		if query == '' or string.find(string.lower(text), query, 1, true) then
			result[#result + 1] = item
		end
	end
	return result
end
-- Catalog visibility, refresh events, and native merchant navigation.
function M:Enabled()
	return E.db.snl.skins.merchant.enable == true
end

function M:IsSupported()
	return type(_G.GetMerchantNumItems) == 'function' and ((C_MerchantFrame and type(C_MerchantFrame.GetItemInfo) == 'function') or type(_G.GetMerchantItemInfo) == 'function')
end

function M:Visible()
	local frame = MerchantFrame
	if self.closed then
		return false
	end
	if not frame or E:IsSecretValue(frame.selectedTab) or frame.selectedTab ~= 1 then
		return false
	end
	return frame:IsShown()
end

function M:Hide()
	self:UnregisterEvent('GET_ITEM_INFO_RECEIVED')
	if self.panel then
		self.panel:Hide()
		self.panel:SetScript('OnUpdate', nil)
		self.panel.search:ClearFocus()
		self:HideTooltip()
	end
end

local function RefreshPanel(panel)
	panel:SetScript('OnUpdate', nil)
	M:Refresh()
end

function M:QueueRefresh()
	if not self:Enabled() then
		return
	end
	self.revision = (self.revision or 0) + 1
	self:HideTooltip()
	if InCombatLockdown() then
		self:Hide()
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		return
	end
	if not self:Visible() then
		self:Hide()
		return
	end
	self:CreatePanel()
	self.panel:Show()
	self.panel:SetScript('OnUpdate', RefreshPanel)
end

local function ResetSearch()
	if M.panel and M.query then
		M.panel.search:SetText('')
	end
	M.query, M.listPage = nil, 1
end

function M:MerchantShow()
	self.closed = false
	ResetSearch()
	self:QueueRefresh()
end

function M:MerchantClosed()
	self.closed = true
	self.snapshot = nil
	self.revision = (self.revision or 0) + 1
	self:Hide()
end

function M:InstallHooks()
	if not self.updateHook and type(MerchantFrame_Update) == 'function' then
		hooksecurefunc('MerchantFrame_Update', function()
			if self:Enabled() then
				self:QueueRefresh()
			end
		end)
		self.updateHook = true
	end
	if MerchantFrame and not self.frameHook then
		MerchantFrame:HookScript('OnHide', function()
			if self:Enabled() then
				self:MerchantClosed()
			end
		end)
		self.frameHook = true
	end
end

function M:ForUpdateAll(event, addon)
	if event == 'ADDON_LOADED' and addon ~= 'Blizzard_UIPanels_Game' then
		return
	end
	self.revision = (self.revision or 0) + 1
	if not self:Enabled() or not self:IsSupported() then
		self:UnregisterAllEvents()
		-- A different merchant may open before this profile is enabled again.
		self.closed = nil
		self.snapshot = nil
		ResetSearch()
		self:Hide()
		return
	end
	if InCombatLockdown() then
		self:Hide()
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		return
	end
	self:UnregisterEvent('PLAYER_REGEN_ENABLED')
	self:RegisterEvent('MERCHANT_SHOW', 'MerchantShow')
	self:RegisterEvent('MERCHANT_CLOSED', 'MerchantClosed')
	self:RegisterEvent('MERCHANT_UPDATE', 'QueueRefresh')
	self:RegisterEvent('MERCHANT_FILTER_ITEM_UPDATE', 'QueueRefresh')
	self:RegisterEvent('PLAYER_REGEN_DISABLED', 'QueueRefresh')
	self:InstallHooks()
	if self.frameHook and self.updateHook then
		self:UnregisterEvent('ADDON_LOADED')
	else
		self:RegisterEvent('ADDON_LOADED', 'ForUpdateAll')
	end
	self:QueueRefresh()
end

function M:Refresh()
	if not self:Enabled() or InCombatLockdown() or not self:Visible() then
		self:Hide()
		return
	end
	self.snapshot = self:GetCatalog()
	-- Unnamed entries may not have an item ID yet. Stop listening once the catalog is complete.
	if self.snapshot.unknown > 0 or self.snapshot.pendingInfo then
		self:RegisterEvent('GET_ITEM_INFO_RECEIVED', 'QueueRefresh')
	else
		self:UnregisterEvent('GET_ITEM_INFO_RECEIVED')
	end
	self:Render()
end

function M:Valid(item)
	if not item or not self:Enabled() or InCombatLockdown() or not self:Visible() then
		return false
	end
	if item.revision ~= self.revision then
		return false
	end
	local count = self:GetItemCount()
	if not count or item.index > count then
		return false
	end
	local current = self:GetItem(item.index)
	if not current or current.state ~= 'ready' then
		return false
	end
	if item.link then
		return current.link ~= nil and item.link == current.link
	end
	return item.id ~= nil and current.id ~= nil and item.id == current.id
end

function M:Navigate(item)
	if not self:Valid(item) then
		self:QueueRefresh()
		return false
	end
	local size = MERCHANT_ITEMS_PER_PAGE
	if not Integer(size, 1, 1000) or type(MerchantFrame_Update) ~= 'function' or type(MerchantFrame_CloseStackSplitFrame) ~= 'function' then
		return false
	end
	MerchantFrame_CloseStackSplitFrame()
	MerchantFrame.page = math.ceil(item.index / size)
	MerchantFrame_Update()
	return true
end

function M:Initialize()
	self.revision, self.listPage = 0, 1
	self:ForUpdateAll()
end
SNL:RegisterModule(M:GetName())
