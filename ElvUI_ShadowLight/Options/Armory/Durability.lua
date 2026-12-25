local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local formats = { PERCENT = '60%', CURRENT = '24', CURRENT_MAX = '24 / 40', CURRENT_MAX_PERCENT = '24 / 40 (60%)', PERCENT_CURRENT_MAX = '60% (24 / 40)' }

local function PageDisabled()
	return not E.db.snl.armory.character.enable
end

local function Disabled()
	return PageDisabled() or not E.db.snl.armory.character.durability.enable
end

local function TextOnly()
	return E.db.snl.armory.character.durability.style ~= 'BAR'
end

local function Get(info)
	return E.db.snl.armory.character.durability[info[#info]]
end

local function Set(info, value)
	E.db.snl.armory.character.durability[info[#info]] = value
	Armory.Refresh()
end

-- Side slots use the durability table itself. Each weapon has its own bar and text.
local function Slot(info, create)
	return Armory.SlotSettings(E.db.snl.armory.character.durability, Armory.SlotID(info), create)
end

local function GetBar(info)
	local bar = Slot(info).bar
	local key = info[#info]
	if key == 'anchor' then
		local slotID = Armory.SlotID(info)
		if slotID then
			return SNL.ArmorySlotLayout:Resolve(slotID, bar.anchor)
		end
		return bar.anchor
	end
	return bar[key]
end

local function SetBar(info, value)
	local slot = Slot(info, true)
	slot.bar[info[#info]] = value
	Armory.Refresh()
end

local function BarDisabled()
	return Disabled() or TextOnly()
end

local function GetText(info)
	local slot = Slot(info)
	local key = info[#info]
	if key == 'enable' then
		return slot.showText == true
	end
	return slot[key]
end

local function SetText(info, value)
	local key = info[#info]
	Slot(info, true)[key == 'enable' and 'showText' or key] = value
	Armory.Refresh()
end

local function TextDisabled(info)
	return Disabled() or (not TextOnly() and Slot(info).showText ~= true)
end

local function DecimalsDisabled(info)
	local format = Slot(info).format
	return TextDisabled(info) or format == 'CURRENT' or format == 'CURRENT_MAX'
end

-- Keep the text-only position separate from the position on the bar.

local function GetPosition(info)
	local slot = Slot(info)
	local key = info[#info]
	if TextOnly() then
		return slot.textOnly[key]
	end
	return slot.barText[key]
end

local function SetPosition(info, value)
	local slot = Slot(info, true)
	local style = TextOnly() and 'textOnly' or 'barText'
	slot[style][info[#info]] = value
	Armory.Refresh()
end

local function GetFont()
	return SNL.ArmorySlotLayout:TextFont(E.db.snl.armory.character.durability)
end

local function GetOutline()
	return SNL.ArmorySlotLayout:TextOutline(E.db.snl.armory.character.durability)
end

local function GetColor(info)
	local key = info[#info]
	local c, d = E.db.snl.armory.character.durability.colors[key], P.snl.armory.character.durability.colors[key]
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b
end

local function SetColor(info, r, g, b)
	local c = E.db.snl.armory.character.durability.colors[info[#info]]
	c.r, c.g, c.b = r, g, b
	Armory.Refresh()
end

local function ColorsDisabled()
	return Disabled() or (TextOnly() and not E.db.snl.armory.character.durability.colorText)
end

local function Texture()
	local name = SNL.ArmoryDurabilityView:BarTexture(E.db.snl.armory.character.durability.barTexture)
	return name
end

local function SetTexture(_, value)
	E.db.snl.armory.character.durability.barTexture = value
	Armory.Refresh()
end

function Armory.Durability()
	local group = ACH:Group(_G.DURABILITY or L['Durability'], L["SNL_ARMORY_DURABILITY_DESC"], 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_DURABILITY_DESC"], 1, nil, nil, nil, nil, nil, PageDisabled)
	group.args.style = ACH:Select(L['Style'], nil, 2, { TEXT = L["SNL_DURABILITY_TEXT_ONLY"], BAR = L['Status Bar'] }, nil, nil, nil, nil, Disabled)
	group.args.threshold = ACH:Range(L["SNL_DURABILITY_THRESHOLD"], L["SNL_DURABILITY_THRESHOLD_DESC"], 2.5, { min = 0, max = 100, step = 1 }, nil, nil, nil, Disabled)
	Armory.AddConflicts(group, 3)

	for key, slot in pairs(Armory.Slots) do
		local tab = ACH:Group(slot.name, nil, slot.id or 5, 'tab', nil, nil, nil, slot.hidden)
		group.args[key] = tab

		local bar = ACH:Group(L['Status Bar'], nil, 2, nil, GetBar, SetBar, nil, TextOnly)
		tab.args.bar = bar
		local desc = not slot.id and L["SNL_ARMORY_EDGE_DESC"] or nil
		bar.args.anchor = ACH:Select(L['Anchor Point'], desc, 1, Armory.EdgeValues, nil, nil, nil, nil, BarDisabled)
		bar.args.gap = ACH:Range(L["SNL_ARMORY_GAP"], L["SNL_ARMORY_EDGE_GAP_DESC"], 1.5, { min = -20, max = 20, step = 1 }, nil, nil, nil, BarDisabled)
		bar.args.offsetRow = ACH:Spacer(1.75, 'full')
		bar.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -300, max = 300, step = 1 }, nil, nil, nil, BarDisabled)
		bar.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -300, max = 300, step = 1 }, nil, nil, nil, BarDisabled)
		bar.args.sizeRow = ACH:Spacer(3.5, 'full')
		bar.args.thickness = ACH:Range(L["SNL_ARMORY_THICKNESS"], nil, 4, { min = 1, max = 42, step = 1 }, nil, nil, nil, BarDisabled)
		bar.args.length = ACH:Range(L['Length'], L["SNL_ARMORY_EDGE_LENGTH_DESC"], 6, { min = 0, max = 160, step = 1 }, nil, nil, nil, BarDisabled)
		bar.args.fillRow = ACH:Spacer(6.5, 'full')
		bar.args.reverse = ACH:Toggle(L['Reverse Fill'], nil, 7, nil, nil, nil, nil, nil, BarDisabled)
		bar.args.mouseover = ACH:Toggle(L['Mouseover'], L["SNL_DURABILITY_BAR_MOUSEOVER_DESC"], 8, nil, nil, nil, nil, nil, BarDisabled)

		local text = ACH:Group(L['Text'], nil, 3, nil, GetText, SetText)
		tab.args.text = text
		text.args.enable = ACH:Toggle(L['Enable'], nil, 0, nil, nil, nil, nil, nil, Disabled, TextOnly)
		text.args.mouseover = ACH:Toggle(L['Mouseover'], L["SNL_DURABILITY_MOUSEOVER_DESC"], 0.5, nil, nil, nil, nil, nil, TextDisabled)
		text.args.formatRow = ACH:Spacer(0.75, 'full')
		text.args.format = ACH:Select(L['Format'], L["SNL_DURABILITY_FORMAT_DESC"], 1, formats, nil, nil, nil, nil, TextDisabled)
		text.args.decimals = ACH:Range(L["SNL_ARMORY_DECIMALS"], nil, 2, { min = 0, max = 2, step = 1 }, nil, nil, nil, DecimalsDisabled)
		text.args.sizeRow = ACH:Spacer(2.5, 'full')
		text.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 6, max = 32, step = 1 }, nil, nil, nil, TextDisabled)
		text.args.textWidth = ACH:Range(L['Width'], nil, 4, { min = 20, max = 240, step = 1 }, nil, nil, nil, TextDisabled)
		text.args.positionRow = ACH:Spacer(4.5, 'full')
		text.args.anchor = ACH:Select(L['Anchor Point'], nil, 5, Armory.AnchorPoints(), nil, nil, GetPosition, SetPosition, TextDisabled)
		text.args.rotation = ACH:Range(L['Rotation'], nil, 6, { min = -180, max = 180, step = 1 }, nil, GetPosition, SetPosition, TextDisabled)
		text.args.offsetRow = ACH:Spacer(6.5, 'full')
		text.args.xOffset = ACH:Range(L['X-Offset'], nil, 7, { min = -300, max = 300, step = 1 }, nil, GetPosition, SetPosition, TextDisabled)
		text.args.yOffset = ACH:Range(L['Y-Offset'], nil, 8, { min = -300, max = 300, step = 1 }, nil, GetPosition, SetPosition, TextDisabled)
	end

	local formatting = ACH:Group(L["SNL_ARMORY_FORMATTING"], nil, 20)
	group.args.formatting = formatting
	formatting.args.font = ACH:SharedMediaFont(L['Font'], nil, 1, nil, GetFont, nil, Disabled)
	formatting.args.fontStyle = ACH:FontFlags(L['Font Outline'], nil, 2, nil, GetOutline, nil, Disabled)
	formatting.args.colorRow = ACH:Spacer(2.5, 'full')
	formatting.args.colorText = ACH:Toggle(L["SNL_DURABILITY_COLOR_TEXT"], L["SNL_DURABILITY_GRADIENT_DESC"], 3, nil, nil, 'full', nil, nil, Disabled)
	formatting.args.bad = ACH:Color(L['Bad Color'], L["SNL_DURABILITY_GRADIENT_DESC"], 4, false, 0.7, GetColor, SetColor, ColorsDisabled)
	formatting.args.neutral = ACH:Color(L["SNL_DURABILITY_NEUTRAL_COLOR"], L["SNL_DURABILITY_GRADIENT_DESC"], 5, false, 0.7, GetColor, SetColor, ColorsDisabled)
	formatting.args.good = ACH:Color(L['Good Color'], L["SNL_DURABILITY_GRADIENT_DESC"], 6, false, 0.7, GetColor, SetColor, ColorsDisabled)
	formatting.args.barHeader = ACH:Header(L['Status Bar'], 7, nil, nil, TextOnly)
	formatting.args.texture = ACH:SharedMediaStatusbar(L['Texture'], nil, 8, nil, Texture, SetTexture, Disabled, TextOnly)
	formatting.args.backgroundAlpha = ACH:Range(L["SNL_DURABILITY_BACKGROUND_ALPHA"], nil, 9, { min = 0, max = 1, step = 0.05 }, nil, nil, nil, Disabled, TextOnly)
	return group
end
