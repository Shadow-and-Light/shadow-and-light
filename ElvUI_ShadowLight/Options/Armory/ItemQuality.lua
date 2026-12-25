local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).quality.enable
end

local function Get(info)
	return Armory.Page(info).quality[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).quality[info[#info]] = value
	Armory.Refresh()
end

local function Slot(info)
	local config, slotID = Armory.Page(info).quality, Armory.SlotID(info)
	return slotID and config.weapons[slotID] or config.sideSlots
end

local function GetSlot(info)
	local key = info[#info]
	local slot = Slot(info)
	return slot[key]
end

local function SetSlot(info, value)
	Slot(info)[info[#info]] = value
	Armory.Refresh()
end

local function Anchor(info)
	local slotID = Armory.SlotID(info)
	local anchor = Slot(info).anchor
	if slotID then
		return SNL.ArmorySlotLayout:Resolve(slotID, anchor or 'BOTTOM')
	end
	return anchor or 'OUTSIDE'
end

local function MirrorX(info)
	local slot = Slot(info)
	return SNL.ArmorySlotLayout:MirrorX(slot.anchor or 'OUTSIDE', slot.mirrorX)
end

function Armory.ItemQuality()
	local group = ACH:Group(L["SNL_ARMORY_QUALITY_TITLE"], L["SNL_ARMORY_QUALITY_DESC"], 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_QUALITY_DESC"], 1, nil, nil, nil, nil, nil, Armory.PageDisabled)
	group.args.alpha = ACH:Range(L['Alpha'], nil, 2, { min = 0, max = 1, step = 0.05 }, nil, nil, nil, Disabled)
	Armory.AddConflicts(group, 3)

	for key, slot in pairs(Armory.Slots) do
		local tab = ACH:Group(slot.name, nil, slot.id or 5, nil, GetSlot, SetSlot, nil, slot.hidden)
		group.args[key] = tab

		local desc = not slot.id and L["SNL_ARMORY_EDGE_DESC"] or nil
		tab.args.anchor = ACH:Select(L['Anchor Point'], desc, 1, Armory.EdgeValues, nil, nil, Anchor, nil, Disabled)
		tab.args.gap = ACH:Range(L["SNL_ARMORY_GAP"], L["SNL_ARMORY_EDGE_GAP_DESC"], 1.5, { min = -20, max = 20, step = 1 }, nil, nil, nil, Disabled)
		tab.args.offsetRow = ACH:Spacer(1.75, 'full')
		tab.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled)
		tab.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled)
		tab.args.sizeRow = ACH:Spacer(3.5, 'full')
		tab.args.thickness = ACH:Range(L["SNL_ARMORY_THICKNESS"], nil, 4, { min = 1, max = 42, step = 1 }, nil, nil, nil, Disabled)
		tab.args.length = ACH:Range(L['Length'], L["SNL_ARMORY_EDGE_LENGTH_DESC"], 6, { min = 0, max = 160, step = 1 }, nil, nil, nil, Disabled)
		if not slot.id then
			tab.args.mirrorRow = ACH:Spacer(6.5, 'full')
			tab.args.mirrorX = ACH:Toggle(L["SNL_ARMORY_MIRROR_X"], L["SNL_ARMORY_MIRROR_X_DESC"], 7, nil, nil, nil, MirrorX, nil, Disabled)
		end
	end
	return group
end
