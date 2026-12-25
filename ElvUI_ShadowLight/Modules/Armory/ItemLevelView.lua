local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local View = {}
SNL.ArmoryItemLevelView = View

local slots = {
	[1] = 'HeadSlot',
	[2] = 'NeckSlot',
	[3] = 'ShoulderSlot',
	[5] = 'ChestSlot',
	[6] = 'WaistSlot',
	[7] = 'LegsSlot',
	[8] = 'FeetSlot',
	[9] = 'WristSlot',
	[10] = 'HandsSlot',
	[11] = 'Finger0Slot',
	[12] = 'Finger1Slot',
	[13] = 'Trinket0Slot',
	[14] = 'Trinket1Slot',
	[15] = 'BackSlot',
	[16] = 'MainHandSlot',
	[17] = 'SecondaryHandSlot',
	[18] = 'RangedSlot',
}
local innerAnchors = { INNER_TOP = 'TOP', INNER_CENTER = 'CENTER', INNER_BOTTOM = 'BOTTOM' }
local pages = { character = {}, inspect = {} }
local prefixes = { character = 'Character', inspect = 'Inspect' }
local inspectAverage

local function Page(which)
	if type(which) ~= 'string' then
		return
	end
	which = which:lower()
	if pages[which] then
		return which
	end
end

function View:Hide(which)
	local page = pages[Page(which)]
	if not page then
		return false, 'invalid-page'
	end
	if page == pages.inspect and inspectAverage then inspectAverage:Hide() end
	for _, entry in pairs(page) do
		entry.label:Hide()
	end
	return true
end

local function ShowInspectAverage(config, level)
	local paper = _G.InspectPaperDollItemsFrame or _G.InspectPaperDollFrame
	if not paper or not config.showAverage or not level then
		if inspectAverage then inspectAverage:Hide() end
		return
	end
	if not inspectAverage or inspectAverage:GetParent() ~= paper then
		if inspectAverage then inspectAverage:Hide() end
		inspectAverage = paper:CreateFontString(nil, 'OVERLAY')
		inspectAverage:Point('TOPRIGHT', paper, 'TOPRIGHT', -10, -32)
	end
	local layout = SNL.ArmorySlotLayout
	layout:ApplyTextFont(inspectAverage, config, config.sideSlots.fontSize + 4)
	inspectAverage:SetTextColor(layout:ItemLevelColor(config))
	inspectAverage:SetText(E:Round(level, 2))
	inspectAverage:Show()
end

local function Text(slot)
	if not slot or slot.state == 'empty' then
		return
	end
	if slot.state == 'unavailable' and slot.link == nil and slot.itemID == nil then
		return
	end
	if slot.state == 'loading' then
		return '…'
	end
	if slot.state == 'ready' and type(slot.itemLevel) == 'number' then
		return string.format('%d', slot.itemLevel)
	end
	return '—'
end

function View:GetTheme(which)
	local key = Page(which)
	if not key then
		return
	end
	local skins = E.private.skins.blizzard
	return skins.enable == true and skins[key] == true and 'elvui' or 'blizzard'
end

local function Position(label, button, slotID, config)
	local layout = SNL.ArmorySlotLayout
	local weapon = slotID >= 16
	local right = not weapon and not layout.LeftSlots[slotID]
	local anchor = layout:Public(config.anchor) and type(config.anchor) == 'string' and config.anchor or (weapon and 'BELOW' or 'INNER_CENTER')
	local x = layout:Number(config.xOffset, 0, -100, 100)
	local y = layout:Number(config.yOffset, 0, -100, 100)
	label:ClearAllPoints()
	if layout.Points[anchor] then
		if right and layout:Public(config.mirrorAnchor) and config.mirrorAnchor == true then
			anchor = layout.OppositePoints[anchor] or anchor
		end
		x = layout:OffsetX(slotID, x, anchor, config.mirrorX)
		label:Point(anchor, button, anchor, x, y)
		label:SetJustifyH('CENTER')
	elseif weapon and anchor == 'OUTER' then
		local side = layout:WeaponOuterEdge(slotID)
		if side then
			local point = layout.OppositePoints[side]
			local edge = slotID == 18 and layout:AmmoSlot(button) or button
			label:Point(point, edge, side, side == 'LEFT' and -x or x, y)
			label:SetJustifyH(point)
		else
			-- Only the middle weapon has no space on either side. Keep
			-- enchants above and leave the row below free for sockets.
			label:Point('TOP', button, 'TOP', 0, -1)
			label:SetJustifyH('CENTER')
		end
	elseif weapon then
		label:Point('TOP', button, 'BOTTOM', x, y)
		label:SetJustifyH('CENTER')
	else
		local mirrorX = layout:MirrorX(innerAnchors[anchor] and anchor or 'INNER_CENTER', config.mirrorX)
		layout:AnchorInnerText(label, button, slotID, innerAnchors[anchor] or 'CENTER', x, y, mirrorX)
	end
	layout:ApplyTextRotation(label, config.rotation, right and layout:Public(config.mirrorRotation) and config.mirrorRotation == true)
end

local function Style(label, button, slotID, config, slot)
	local layout = SNL.ArmorySlotLayout
	local placement = layout:SlotPlacement(config, slotID)
	layout:ApplyTextFont(label, config, layout:Number(placement.fontSize, 12, 8, 24))
	label:SetTextColor(layout:ItemLevelColor(config, type(slot.itemLevel) == 'number' and slot or nil))
	Position(label, button, slotID, placement)
end

-- These unnamed regions are the only presentation objects this renderer owns.
-- Native buttons, their labels, anchors, scripts, model and style are untouched.
-- Render consumes public, detached snapshots from ArmoryModel/Controller.
function View:Render(which, frame, snapshot)
	local key = Page(which)
	if not key then
		return false, 'invalid-page'
	end
	local allowed, reason = SNL:GetArmoryItemLevelStatus(which)
	if not allowed then
		self:Hide(key)
		return false, reason
	end
	local armory = E.db.snl.armory
	local config = armory[key] and armory[key].ilvl
	if not config or not config.enable then
		self:Hide(key)
		return false, 'disabled'
	end
	if not frame or type(snapshot) ~= 'table' or type(snapshot.slots) ~= 'table' then
		self:Hide(key)
		return false, 'snapshot-unavailable'
	end

	if key == 'inspect' then ShowInspectAverage(config, snapshot.averageItemLevel) end
	for slotID, suffix in pairs(slots) do
		local button = _G[prefixes[key] .. suffix]
		local entry = pages[key][slotID]
		local slot = snapshot.slots[slotID]
		local text = Text(slot)
		if entry and entry.button ~= button then
			entry.label:Hide()
			pages[key][slotID], entry = nil, nil
		end
		if button and text then
			if not entry then
				local label = button:CreateFontString(nil, 'OVERLAY')
				if type(label.EnableMouse) == 'function' then
					label:EnableMouse(false)
				end
				entry = { button = button, label = label }
				pages[key][slotID] = entry
			end
			Style(entry.label, button, slotID, config, slot)
			entry.label:SetText(text)
			entry.label:Show()
		elseif entry then
			entry.label:Hide()
		end
	end
	return true
end
