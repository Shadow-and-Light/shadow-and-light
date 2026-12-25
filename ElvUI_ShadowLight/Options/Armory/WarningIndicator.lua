local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).warningIndicator.enable
end

local function PulseDisabled(info)
	return Disabled(info) or not Armory.Page(info).warningIndicator.pulse
end

local function Get(info)
	return Armory.Page(info).warningIndicator[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).warningIndicator[info[#info]] = value
	Armory.Refresh()
end

local function IsBar(info)
	return Armory.Page(info).warningIndicator.style == 'BAR'
end

local function IsIcon(info)
	return not IsBar(info)
end

local function Display(info)
	return IsBar(info) and 'BAR' or 'ICON'
end

local function Bar(info)
	return Armory.Page(info).warningIndicator.bar
end

local function GetBarColor(info)
	local c, d = Bar(info).color, P.snl.armory[info[4]].warningIndicator.bar.color
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b
end

local function SetBarColor(info, r, g, b)
	local c = Bar(info).color
	c.r, c.g, c.b = r, g, b
	Armory.Refresh()
end

local function GetAlpha(info)
	return Bar(info).alpha
end

local function SetAlpha(info, value)
	Bar(info).alpha = value
	Armory.Refresh()
end

local function Slot(info, create)
	local config = IsBar(info) and Bar(info) or Armory.Page(info).warningIndicator
	return Armory.SlotSettings(config, Armory.SlotID(info), create)
end

-- Both styles have their own settings, but their controls share one tab.
local iconKeys = { iconAnchor = 'anchor', iconXOffset = 'xOffset', iconYOffset = 'yOffset' }

local function GetSlot(info)
	local key = info[#info]
	local slot = Slot(info)
	if key == 'texture' then
		return SNL.ArmoryWarningIndicatorView:TextureKey(slot.texture)
	end
	return slot[iconKeys[key] or key]
end

local function SetSlot(info, value)
	local key = info[#info]
	Slot(info, true)[iconKeys[key] or key] = value
	Armory.Refresh()
end

local function BarAnchor(info)
	local slotID = Armory.SlotID(info)
	local anchor = Slot(info).anchor
	if slotID then
		return SNL.ArmorySlotLayout:Resolve(slotID, anchor)
	end
	return anchor
end

local function MirrorX(info)
	local slot = Slot(info)
	local anchor = slot.anchor or (IsBar(info) and 'INSIDE' or 'BOTTOMLEFT')
	return SNL.ArmorySlotLayout:MirrorX(anchor, slot.mirrorX)
end

local function Textures()
	return SNL.ArmoryWarningIndicatorView:TextureValues()
end

function Armory.WarningIndicator()
	local group = ACH:Group(L["SNL_ARMORY_WARNING_INDICATOR_TITLE"], L["SNL_ARMORY_WARNING_INDICATOR_DESC"], 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_WARNING_INDICATOR_DESC"], 2, nil, nil, nil, nil, nil, Armory.PageDisabled)
	Armory.AddConflicts(group, 3)
	group.args.emptySockets = ACH:Toggle(L["SNL_ARMORY_WARNING_INDICATOR_EMPTY"], nil, 4, nil, nil, nil, nil, nil, Disabled)
	group.args.missingEnchants = ACH:Toggle(L["Missing Enchants"], L["SNL_ARMORY_WARNING_INDICATOR_DESC"], 5, nil, nil, nil, nil, nil, Disabled)
	group.args.displayRow = ACH:Spacer(5.5, 'full')
	group.args.style = ACH:Select(L['Display'], nil, 6, { ICON = L['Icon'], BAR = L["SNL_ARMORY_WARNING_INDICATOR_BAR"] }, nil, nil, Display, nil, Disabled)
	group.args.pulse = ACH:Toggle(L["SNL_ARMORY_PULSE"], L["SNL_ARMORY_WARNING_INDICATOR_PULSE_DESC"], 7, nil, nil, nil, nil, nil, Disabled)
	group.args.pulseCycle = ACH:Range(L["SNL_ARMORY_CYCLE_TIME"], nil, 8, { min = 0.8, max = 5, step = 0.1 }, nil, nil, nil, PulseDisabled)
	group.args.colorRow = ACH:Spacer(8.5, 'full', IsIcon)
	group.args.color = ACH:Color(L['Color'], nil, 9, false, nil, GetBarColor, SetBarColor, Disabled, IsIcon)
	group.args.alpha = ACH:Range(L['Alpha'], nil, 10, { min = 0, max = 1, step = 0.05 }, nil, GetAlpha, SetAlpha, Disabled, IsIcon)

	for key, slot in pairs(Armory.Slots) do
		local tab = ACH:Group(slot.name, nil, slot.id or 5, nil, GetSlot, SetSlot, nil, slot.hidden)
		group.args[key] = tab
		tab.args.sizeRow = ACH:Spacer(3.5, 'full')

		local desc = not slot.id and L["SNL_ARMORY_EDGE_DESC"] or nil
		tab.args.anchor = ACH:Select(L['Anchor Point'], desc, 1, Armory.EdgeValues, nil, nil, BarAnchor, nil, Disabled, IsIcon)
		tab.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled, IsIcon)
		tab.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled, IsIcon)
		tab.args.thickness = ACH:Range(L["SNL_ARMORY_THICKNESS"], nil, 4, { min = 1, max = 42, step = 1 }, nil, nil, nil, Disabled, IsIcon)
		tab.args.length = ACH:Range(L['Length'], L["SNL_ARMORY_EDGE_LENGTH_DESC"], 6, { min = 0, max = 160, step = 1 }, nil, nil, nil, Disabled, IsIcon)

		tab.args.iconAnchor = ACH:Select(L['Anchor Point'], nil, 1, Armory.AnchorPoints(), nil, nil, nil, nil, Disabled, IsBar)
		tab.args.iconXOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled, IsBar)
		tab.args.iconYOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled, IsBar)
		tab.args.texture = ACH:Select(L['Texture'], nil, 4, Textures, nil, nil, nil, nil, Disabled, IsBar)
		tab.args.size = ACH:Range(L['Size'], nil, 5, { min = 8, max = 48, step = 1 }, nil, nil, nil, Disabled, IsBar)
		if not slot.id then
			tab.args.mirrorAnchor = ACH:Toggle(L["SNL_ARMORY_ITEMLEVEL_MIRROR_ANCHOR"], L["SNL_ARMORY_ITEMLEVEL_MIRROR_ANCHOR_DESC"], 6, nil, nil, nil, nil, nil, Disabled, IsBar)
			tab.args.mirrorX = ACH:Toggle(L["SNL_ARMORY_MIRROR_X"], L["SNL_ARMORY_MIRROR_X_DESC"], 7, nil, nil, nil, MirrorX, nil, Disabled)
		end
	end
	return group
end
