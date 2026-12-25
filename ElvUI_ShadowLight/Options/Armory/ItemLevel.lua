local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).ilvl.enable
end

local function Get(info)
	return Armory.Page(info).ilvl[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).ilvl[info[#info]] = value
	Armory.Refresh()
end

local function Slot(info)
	local config, slotID = Armory.Page(info).ilvl, Armory.SlotID(info)
	return slotID and config.weapons[slotID] or config.sideSlots
end

local function GetSlot(info)
	local key = info[#info]
	return Slot(info)[key]
end

local function SetSlot(info, value)
	Slot(info)[info[#info]] = value
	Armory.Refresh()
end

local sideAnchors = Armory.AnchorPoints()
sideAnchors.INNER_TOP = L["SNL_ARMORY_INNER_TOP"]
sideAnchors.INNER_CENTER = L["SNL_ARMORY_INNER_CENTER"]
sideAnchors.INNER_BOTTOM = L["SNL_ARMORY_INNER_BOTTOM"]

local weaponAnchors = Armory.AnchorPoints()
weaponAnchors.BELOW = L["SNL_ARMORY_BELOW_SLOT"]
weaponAnchors.OUTER = L["SNL_ARMORY_WEAPON_OUTER"]

local function Anchor(info)
	local anchor = Slot(info).anchor
	local anchors = Armory.SlotID(info) and weaponAnchors or sideAnchors
	if anchors[anchor] then
		return anchor
	end
	return Armory.SlotID(info) and 'BELOW' or 'INNER_CENTER'
end

local function MirrorX(info)
	return SNL.ArmorySlotLayout:MirrorX(Anchor(info), Slot(info).mirrorX)
end

local function MirrorDisabled(info)
	return Disabled(info) or not SNL.ArmorySlotLayout.OppositePoints[Anchor(info)]
end

local function GetFont(info)
	return SNL.ArmorySlotLayout:TextFont(Armory.Page(info).ilvl)
end

local function GetOutline(info)
	return SNL.ArmorySlotLayout:TextOutline(Armory.Page(info).ilvl)
end

local function QualityColor(info)
	return Armory.Page(info).ilvl.colorType == 'QUALITY'
end

local function ColorLabel(info)
	return QualityColor(info) and L["SNL_ARMORY_ITEMLEVEL_FALLBACK_COLOR"] or L["SNL_ARMORY_ITEMLEVEL_COLOR"]
end

local function GetColor(info)
	local c, d = Armory.Page(info).ilvl.color, P.snl.armory[info[4]].ilvl.color
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b
end

local function SetColor(info, r, g, b)
	local c = Armory.Page(info).ilvl.color
	c.r, c.g, c.b = r, g, b
	Armory.Refresh()
end

local function SetQualityColor(info, value)
	Armory.Page(info).ilvl.colorType = value and 'QUALITY' or 'NONE'
	Armory.Refresh()
end

function Armory.ItemLevel(which)
	local group = ACH:Group(L['Item Level'], nil, 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_ITEMLEVEL_DESC"], 1, nil, nil, nil, nil, nil, Armory.PageDisabled)
	if which == 'Inspect' then
		group.args.showAverage = ACH:Toggle(L["SNL_STATS_AVERAGE_TITLE"], L["SNL_ARMORY_INSPECT_AVERAGE_DESC"], 1.5, nil, nil, nil, nil, nil, Disabled)
	end
	Armory.AddConflicts(group, 2, 'itemLevel', L["SNL_ARMORY_RESOLVE_ELVUI"])

	for key, slot in pairs(Armory.Slots) do
		local tab = ACH:Group(slot.name, nil, slot.id or 4, nil, GetSlot, SetSlot, nil, slot.hidden)
		group.args[key] = tab

		local anchors = slot.id and weaponAnchors or sideAnchors
		local description = slot.id and L["SNL_ARMORY_ITEMLEVEL_WEAPON_DESC"] or L["SNL_ARMORY_ITEMLEVEL_ANCHOR_DESC"]
		tab.args.anchor = ACH:Select(L['Anchor Point'], description, 1, anchors, nil, nil, Anchor, nil, Disabled)
		tab.args.offsetRow = ACH:Spacer(1.5, 'full')
		tab.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled)
		tab.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled)
		tab.args.textRow = ACH:Spacer(3.5, 'full')
		tab.args.fontSize = ACH:Range(L['Font Size'], nil, 4, { min = 8, max = 24, step = 1 }, nil, nil, nil, Disabled)
		tab.args.rotation = ACH:Range(L['Rotation'], nil, 5, { min = -180, max = 180, step = 1 }, nil, nil, nil, Disabled)

		if not slot.id then
			tab.args.mirrorHeader = ACH:Header(L["SNL_ARMORY_ITEMLEVEL_RIGHT_COLUMN"], 6)
			tab.args.mirrorAnchor =
				ACH:Toggle(L["SNL_ARMORY_ITEMLEVEL_MIRROR_ANCHOR"], L["SNL_ARMORY_ITEMLEVEL_MIRROR_ANCHOR_DESC"], 7, nil, nil, 0.7, nil, nil, MirrorDisabled)
			tab.args.mirrorX = ACH:Toggle(L["SNL_ARMORY_MIRROR_X"], L["SNL_ARMORY_MIRROR_X_DESC"], 8, nil, nil, 0.7, MirrorX, nil, Disabled)
			tab.args.mirrorRotation =
				ACH:Toggle(L["SNL_ARMORY_MIRROR_ROTATION"], L["SNL_ARMORY_ITEMLEVEL_MIRROR_ROTATION_DESC"], 9, nil, nil, 0.7, nil, nil, Disabled)
		end
	end

	local formatting = ACH:Group(L["SNL_ARMORY_FORMATTING"], nil, 20)
	group.args.formatting = formatting
	formatting.args.font = ACH:SharedMediaFont(L['Font'], nil, 1, nil, GetFont, nil, Disabled)
	formatting.args.fontStyle = ACH:FontFlags(L['Font Outline'], nil, 2, nil, GetOutline, nil, Disabled)
	formatting.args.colorRow = ACH:Spacer(2.5, 'full')
	formatting.args.color = ACH:Color(ColorLabel, L["SNL_ARMORY_ITEMLEVEL_QUALITY_DESC"], 3, false, nil, GetColor, SetColor, Disabled)
	formatting.args.qualityColor =
		ACH:Toggle(L["SNL_ARMORY_ITEMLEVEL_QUALITY"], L["SNL_ARMORY_ITEMLEVEL_QUALITY_DESC"], 4, nil, nil, nil, QualityColor, SetQualityColor, Disabled)
	return group
end
