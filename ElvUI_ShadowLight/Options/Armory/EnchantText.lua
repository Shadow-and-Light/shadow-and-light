local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function EditRules()
	local dialog = E.Libs.AceConfigDialog
	if dialog and type(dialog.SelectGroup) == 'function' then
		dialog:SelectGroup('ElvUI', 'snl', 'modules', 'armory', 'enchantText', 'rules')
	end
end

local function Anchors(slotID)
	if not slotID then
		return { TOP = L["SNL_ARMORY_INNER_TOP"], CENTER = L["SNL_ARMORY_INNER_CENTER"], BOTTOM = L["SNL_ARMORY_INNER_BOTTOM"] }
	end
	local outer = SNL.ArmorySlotLayout:WeaponOuterEdge(slotID)
	local values = { TOP = L["SNL_ARMORY_ABOVE_SLOT"], BOTTOM = L["SNL_ARMORY_BELOW_SLOT"] }
	if outer then
		values[outer] = outer == 'LEFT' and L["SNL_ARMORY_LEFT_OF_SLOT"] or L["SNL_ARMORY_RIGHT_OF_SLOT"]
	end
	return values
end

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).enchant.enable
end

local function Get(info)
	return Armory.Page(info).enchant[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).enchant[info[#info]] = value
	Armory.Refresh()
end

local function Slot(info, create)
	return Armory.SlotSettings(Armory.Page(info).enchant, Armory.SlotID(info), create)
end

local function GetSlot(info)
	local key = info[#info]
	return Slot(info)[key]
end

local function SetSlot(info, value)
	Slot(info, true)[info[#info]] = value
	Armory.Refresh()
end

local function Anchor(info)
	local anchor = Slot(info).anchor
	if info.option.values[anchor] then
		return anchor
	end
	return SNL.ArmorySlotLayout:WeaponOuterEdge(Armory.SlotID(info)) or 'TOP'
end

local function AlignDisabled(info)
	return Disabled(info) or Armory.Page(info).enchant.mirrorRotation == true
end

local function GetFont(info)
	return SNL.ArmorySlotLayout:TextFont(Armory.Page(info).enchant)
end

local function GetOutline(info)
	return SNL.ArmorySlotLayout:TextOutline(Armory.Page(info).enchant)
end

local function GetColor(info)
	local key = info[#info]
	local c, d = Armory.Page(info).enchant[key], P.snl.armory[info[4]].enchant[key]
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b
end

local function SetColor(info, r, g, b)
	local c = Armory.Page(info).enchant[info[#info]]
	c.r, c.g, c.b = r, g, b
	Armory.Refresh()
end

local function MissingDisabled(info)
	return Disabled(info) or not Armory.Page(info).enchant.showMissing
end

local function AnimationDisabled(info)
	return MissingDisabled(info) or (Armory.Page(info).enchant.missingAnimation or 'NONE') == 'NONE'
end

function Armory.EnchantText()
	local group = ACH:Group(L["SNL_ARMORY_ENCHANT_LABEL"], nil, 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, Armory.PageDisabled)
	group.args.showMissing = ACH:Toggle(L["SNL_ARMORY_ENCHANT_SHOW_MISSING"], L["SNL_ARMORY_ENCHANT_SHOW_MISSING_DESC"], 1.5, nil, nil, nil, nil, nil, Disabled)
	Armory.AddConflicts(group, 2, 'enchant', L["SNL_ARMORY_ENCHANT_RESOLVE_ELVUI"])

	for key, slot in pairs(Armory.Slots) do
		local tab = ACH:Group(slot.name, nil, slot.id or 4, nil, GetSlot, SetSlot, nil, slot.hidden)
		group.args[key] = tab

		local anchors = Anchors(slot.id)
		tab.args.anchor = ACH:Select(L['Anchor Point'], not slot.id and L["SNL_ARMORY_ENCHANT_ANCHOR_DESC"] or nil, 1, anchors, nil, nil, Anchor, nil, Disabled)
		tab.args.rotation = ACH:Range(L['Rotation'], nil, 1.25, { min = -180, max = 180, step = 1 }, nil, nil, nil, Disabled)
		if not slot.id then
			tab.args.rotationRow = ACH:Spacer(1.35, 'full')
			tab.args.mirrorRotation =
				ACH:Toggle(L["SNL_ARMORY_MIRROR_ROTATION"], L["SNL_ARMORY_ENCHANT_MIRROR_ROTATION_DESC"], 1.4, nil, nil, nil, nil, nil, Disabled)
			tab.args.alignTextStarts =
				ACH:Toggle(L["SNL_ARMORY_ENCHANT_ALIGN_STARTS"], L["SNL_ARMORY_ENCHANT_ALIGN_STARTS_DESC"], 1.45, nil, nil, nil, nil, nil, AlignDisabled)
		end
		tab.args.offsetRow = ACH:Spacer(1.5, 'full')
		tab.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled)
		tab.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled)
		tab.args.sizeRow = ACH:Spacer(3.5, 'full')
		tab.args.fontSize = ACH:Range(L['Font Size'], nil, 4, { min = 8, max = 24, step = 1 }, nil, nil, nil, Disabled)
		tab.args.width = ACH:Range(L['Width'], L["SNL_ARMORY_ENCHANT_WIDTH_DESC"], 5, { min = 40, max = 300, step = 1 }, nil, nil, nil, Disabled)
	end

	local animations = { NONE = L['None'], PULSE = L["SNL_ARMORY_PULSE"], BOUNCE = L["SNL_ARMORY_ENCHANT_BOUNCE"], ROCK = L["SNL_ARMORY_ENCHANT_ROCK"] }

	local formatting = ACH:Group(L["SNL_ARMORY_FORMATTING"], nil, 20)
	group.args.formatting = formatting
	formatting.args.font = ACH:SharedMediaFont(L['Font'], nil, 1, nil, GetFont, nil, Disabled)
	formatting.args.fontStyle = ACH:FontFlags(L['Font Outline'], nil, 2, nil, GetOutline, nil, Disabled)
	formatting.args.colorRow = ACH:Spacer(2.5, 'full')
	formatting.args.color = ACH:Color(L["SNL_ARMORY_ENCHANT_COLOR"], nil, 3, false, nil, GetColor, SetColor, Disabled)
	formatting.args.missingColor =
		ACH:Color(L["SNL_ARMORY_ENCHANT_MISSING_COLOR"], L["SNL_ARMORY_ENCHANT_SHOW_MISSING_DESC"], 4, false, nil, GetColor, SetColor, MissingDisabled)
	formatting.args.animationRow = ACH:Spacer(4.5, 'full')
	formatting.args.missingAnimation =
		ACH:Select(L["SNL_ARMORY_ENCHANT_MISSING_ANIMATION"], L["SNL_ARMORY_ENCHANT_MISSING_ANIMATION_DESC"], 5, animations, nil, nil, nil, nil, MissingDisabled)
	formatting.args.missingCycle = ACH:Range(L["SNL_ARMORY_CYCLE_TIME"], nil, 6, { min = 0.8, max = 5, step = 0.1 }, nil, nil, nil, AnimationDisabled)
	local formats = {
		FULL = L["SNL_ARMORY_ENCHANT_FORMAT_FULL"],
		NO_PREFIX = L["SNL_ARMORY_ENCHANT_FORMAT_NO_PREFIX"],
		ABBREVIATED = L["SNL_ARMORY_ENCHANT_FORMAT_ABBREVIATED"],
	}
	formatting.args.textFormat =
		ACH:Select(L["SNL_ARMORY_ENCHANT_FORMAT"], L["SNL_ARMORY_ENCHANT_FORMAT_DESC"], 6.5, formats, nil, nil, nil, nil, Disabled)
	formatting.args.showQuality = ACH:Toggle(L["SNL_ARMORY_RULES_QUALITY"], nil, 7, nil, nil, 'full', nil, nil, Disabled)

	formatting.args.rulesRow = ACH:Spacer(7.5, 'full')
	formatting.args.rulesHeader = ACH:Header(L["SNL_ARMORY_RULES_TITLE"], 8)
	formatting.args.scope = ACH:Description(L["SNL_ARMORY_RULES_SCOPE"], 9)
	formatting.args.useTextRules = ACH:Toggle(L["SNL_ARMORY_RULES_USE"], L["SNL_ARMORY_RULES_DESC"], 10, nil, nil, nil, nil, nil, Disabled)
	formatting.args.edit = ACH:Execute(L["SNL_ARMORY_RULES_EDIT"], nil, 11, EditRules)
	return group
end
