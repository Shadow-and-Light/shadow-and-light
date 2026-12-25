local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local GetContainerItemEquipmentSetInfo = C_Container and C_Container.GetContainerItemEquipmentSetInfo or GetContainerItemEquipmentSetInfo
local BI = SNL.BagInfo
local records, hooked, waiting = {}, false, false
local watched = {}
local fullCoords = { 0, 1, 0, 1 }
local equipmentCoords = { 0.015625, 0.53125, 0.46875, 0.60546875 }

BI.equipmentmanager = {
	icons = { CHECKMARK = L['SNL_BAG_CHECKMARK'], EQUIPMGR = L['Equipment Manager'], EQUIPLOCK = L['Lock'], CUSTOM = _G.CUSTOM or L['Custom'] },
	iconLocations = {
		EQUIPLOCK = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Bags\EquipmentLock]],
		CHECKMARK = [[Interface\Buttons\UI-CheckBox-Check]],
	},
}

function BI:IsSupported()
	return type(GetContainerItemEquipmentSetInfo) == 'function'
end

-- Recycled slots can briefly be invalid. Unknown membership should never mark an item as safe to disenchant.
function BI:IsItemInEquipmentSet(bagID, slotID)
	local ok, inSet = pcall(GetContainerItemEquipmentSetInfo, bagID, slotID)
	if ok and not E:IsSecretValue(inSet) and type(inSet) == 'boolean' then
		return inSet
	end
end

local function Requested()
	local db = E.db.snl.bags.equipmentmanager
	return SNL.initialized and db.enable == true and BI:IsSupported()
end

local function Number(value, fallback, minimum, maximum)
	return type(value) == 'number' and value == value and value >= minimum and value <= maximum and value or fallback
end

function BI:GetIndicatorIcon(db)
	if db.icon == 'EQUIPMGR' then
		return [[Interface\PaperDollInfoFrame\PaperDollSidebarTabs]], equipmentCoords
	end
	local icon = self.equipmentmanager.iconLocations[db.icon]
	if db.icon == 'CUSTOM' then
		icon = tonumber(db.customTexture:match('^iconFileID:%s*(%d+)$')) or tonumber(db.customTexture) or db.customTexture
		if icon == '' then
			icon = nil
		end
	end
	return icon or self.equipmentmanager.iconLocations.CHECKMARK, fullCoords
end
function BI:IndicatorPreview(settings, size)
	local icon, coords = self:GetIndicatorIcon(settings)
	local c = settings.color
	return string.format('|T%s:%d:%d:0:0:256:256:%d:%d:%d:%d:%d:%d:%d|t', icon, size, size, coords[1] * 256, coords[2] * 256, coords[3] * 256, coords[4] * 256, c.r * 255, c.g * 255, c.b * 255)
end
function BI:IndicatorChoices()
	local values = {}
	local settings = E.db.snl.bags.equipmentmanager
	for key, label in pairs(self.equipmentmanager.icons) do
		local example = { icon = key, customTexture = settings.customTexture, color = settings.color }
		values[key] = self:IndicatorPreview(example, 16) .. ' ' .. label
	end
	return values
end
local anchors = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local function SetColor(texture, color)
	texture:SetVertexColor(Number(color.r, 1, 0, 1), Number(color.g, 0.82, 0, 1), Number(color.b, 0, 0, 1), Number(color.a, 1, 0, 1))
end

local function Style(texture, slot)
	local db = E.db.snl.bags.equipmentmanager
	local size = Number(db.size, 14, 8, 64)
	texture:Size(size, size)
	texture:ClearAllPoints()
	local point = anchors[db.point] and db.point or 'TOPRIGHT'
	texture:Point(point, slot, point, Number(db.xOffset, -1, -64, 64), Number(db.yOffset, -1, -64, 64))
	local icon, coords = BI:GetIndicatorIcon(db)
	texture:SetTexCoord(unpack(coords))
	texture:SetTexture(icon)
	SetColor(texture, db.color)
end

function BI:UpdateSlot(frame, bagID, slotID)
	if not E.private.bags.enable or not Requested() then
		return
	end
	if E:IsSecretValue(bagID) or E:IsSecretValue(slotID) or type(bagID) ~= 'number' or type(slotID) ~= 'number' or slotID < 1 then
		return
	end
	local slot = frame and frame.Bags and frame.Bags[bagID] and frame.Bags[bagID][slotID]
	if slot then
		self:UpdateItemButton(slot, bagID, slotID)
	end
end

function BI:UpdateItemButton(slot, bagID, slotID, container)
	local texture = records[slot]
	if texture and (not container or texture.snlContainer ~= container) then
		texture:Hide()
	end
	if E:IsSecretValue(bagID) or E:IsSecretValue(slotID) or type(bagID) ~= 'number' or type(slotID) ~= 'number' or slotID < 1 then
		return
	end
	if type(slot.IsForbidden) == 'function' then
		local forbidden = slot:IsForbidden()
		if E:IsSecretValue(forbidden) or forbidden ~= false then
			return
		end
	end
	if not self:IsItemInEquipmentSet(bagID, slotID) then
		return
	end
	if not texture then
		if InCombatLockdown() then
			if not waiting then
				self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
				waiting = true
			end
			return
		end
		if not container then
			texture = slot:CreateTexture(nil, 'OVERLAY', nil, 3)
		else
			-- Keep the badge out of the item's regions, which bag skins clear.
			local holder = CreateFrame('Frame', nil, slot)
			holder:EnableMouse(false)
			holder:SetAllPoints(slot)
			texture = holder:CreateTexture(nil, 'OVERLAY', nil, 3)
			texture.snlHolder = holder
		end
		records[slot] = texture
	end
	if container then
		watched[container][texture] = true
		texture.snlContainer = container
		texture.snlHolder:SetFrameStrata('DIALOG')
		texture.snlHolder:SetFrameLevel(math.max(slot:GetFrameLevel(), container:GetFrameLevel()) + 10)
	end
	Style(texture, slot)
	texture:Show()
end

-- Blizzard can replace the button pool while the bag is still open.
local function ClearContainer(container)
	local markers = watched[container]
	for texture in pairs(markers) do
		if texture.snlContainer == container then
			texture:Hide()
		end
		markers[texture] = nil
	end
end

local function RefreshContainer(container)
	if E.private.bags.enable or not Requested() or not container:IsShown() then
		return
	end
	ClearContainer(container)
	if container.EnumerateValidItems then
		for _, button in container:EnumerateValidItems() do
			if button then
				BI:UpdateItemButton(button, button:GetBagID(), button:GetID(), container)
			end
		end
	else
		local prefix, bagID = container:GetName() .. 'Item', container:GetID()
		for index = 1, container.size or _G.MAX_CONTAINER_ITEMS or _G.NUM_CONTAINER_ITEMS or 36 do
			local button = _G[prefix .. index]
			if button then
				BI:UpdateItemButton(button, bagID, button:GetID(), container)
			end
		end
	end
end

function BI:UpdateContainer(container)
	if not watched[container] then
		watched[container] = {}
		container:HookScript('OnShow', RefreshContainer)
		container:HookScript('OnHide', ClearContainer)
		if container.UpdateItemSlots then
			hooksecurefunc(container, 'UpdateItemSlots', RefreshContainer)
		end
	end
	RefreshContainer(container)
end

function BI:RefreshBags()
	if not Requested() then
		return
	end
	if E.private.bags.enable then
		for _, frame in pairs(E.Bags.BagFrames or {}) do
			for bagID, bag in pairs(frame.Bags or {}) do
				for slotID, slot in ipairs(bag) do
					self:UpdateItemButton(slot, bagID, slotID)
				end
			end
		end
	else
		if _G.ContainerFrameCombinedBags then
			self:UpdateContainer(_G.ContainerFrameCombinedBags)
		end
		for index = 1, _G.NUM_CONTAINER_FRAMES or 13 do
			local container = _G['ContainerFrame' .. index]
			if container then
				self:UpdateContainer(container)
			end
		end
	end
end

function BI:ADDON_LOADED(_, addon)
	if addon == 'Blizzard_UIPanels_Game' or addon == 'ElvUI' then
		self:ForUpdateAll()
	end
end

function BI:ForUpdateAll()
	self:UnregisterAllEvents()
	waiting = false
	for _, texture in pairs(records) do
		texture:Hide()
	end
	if not Requested() then
		return
	end
	if E.private.bags.enable then
		local B = E.Bags
		if not B or not B.UpdateSlot then
			self:RegisterEvent('ADDON_LOADED', 'ADDON_LOADED')
			return
		end
		-- ElvUI already forwards changed bags through UpdateSlot on BAG_UPDATE_DELAYED.
		if hooked ~= B then
			hooksecurefunc(B, 'UpdateSlot', function(_, frame, bagID, slotID)
				BI:UpdateSlot(frame, bagID, slotID)
			end)
			hooked = B
		end
	else
		if not _G.ContainerFrame1 and not _G.ContainerFrameCombinedBags then
			self:RegisterEvent('ADDON_LOADED', 'ADDON_LOADED')
			return
		end
		self:RegisterEvent('BAG_UPDATE_DELAYED', 'RefreshBags')
	end
	self:RegisterEvent('EQUIPMENT_SETS_CHANGED', 'RefreshBags')
	self:RefreshBags()
end

function BI:UpdateItemDisplay()
	if not Requested() then
		return
	end
	local color = E.db.snl.bags.equipmentmanager.color
	for _, texture in pairs(records) do
		SetColor(texture, color)
	end
end

function BI:Initialize()
	self:ForUpdateAll()
end
SNL:RegisterModule(BI:GetName())
