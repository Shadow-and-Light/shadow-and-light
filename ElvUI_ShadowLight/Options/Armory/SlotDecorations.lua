local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).decoration.enable
end

local function SideDisabled(info)
	return Disabled(info) or Armory.Page(info).decoration.sideSlots == false
end

local function WeaponsDisabled(info)
	return Disabled(info) or Armory.Page(info).decoration.weapons == false
end

local function Get(info)
	return Armory.Page(info).decoration[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).decoration[info[#info]] = value
	Armory.Refresh()
end

local function ColorDisabled(info)
	return Disabled(info) or Armory.Page(info).decoration.colorMode ~= 'CUSTOM'
end

local function GetColor(info)
	local c, d = Armory.Page(info).decoration.color, P.snl.armory[info[4]].decoration.color
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b
end

local function SetColor(info, r, g, b)
	local c = Armory.Page(info).decoration.color
	c.r, c.g, c.b = r, g, b
	Armory.Refresh()
end

function Armory.DecorationTextures(info)
	local trim = info[5] == 'identity'
	local values = {}
	if not trim then values.CUSTOM = L['Custom Texture'] end
	for key, asset in pairs(SNL.ArmorySlotLayout.DecorationTextures) do
		if not trim or key ~= 'GRADIENTVERTICAL' then
			values[key] = '|T' .. asset[2] .. ':20:80|t ' .. asset[1]
		end
	end
	return values
end

local function HideCustom(info)
	return Armory.Page(info).decoration.texture ~= 'CUSTOM'
end

local function HideWeaponCustom(info)
	return Armory.Page(info).decoration.weaponTexture ~= 'CUSTOM'
end

function Armory.SlotDecorations()
	local length = { min = 48, max = 240, step = 1 }
	local alpha = { min = 0, max = 1, step = 0.01 }
	local fits = { STRETCH = L['SNL_ARMORY_DECORATION_STRETCH'], FIT = L['SNL_ARMORY_DECORATION_FIT'] }
	local aspect = { min = 0.1, max = 20, step = 0.1 }
	local height = { min = 0.25, max = 2, step = 0.05, isPercent = true }
	local group = ACH:Group(L["SNL_ARMORY_DECORATION_TITLE"], L["SNL_ARMORY_DECORATION_DESC"], 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, 'full', nil, nil, Armory.PageDisabled)
	Armory.AddConflicts(group, 2)
	group.args.colorMode = ACH:Select(
		L['Color'],
		nil,
		3,
		{ ORIGINAL = L["SNL_ARMORY_DECORATION_ORIGINAL"], CLASS = L["Class Color"], CUSTOM = L['Custom Color'], QUALITY = L["Item Quality"] },
		nil,
		nil,
		nil,
		nil,
		Disabled
	)
	group.args.color = ACH:Color(L['Custom Color'], nil, 4, false, nil, GetColor, SetColor, ColorDisabled)

	local side = ACH:Group(L["SNL_ARMORY_SIDE_SLOTS"], nil, 5)
	group.args.sideSlots = side
	side.args.sideSlots = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, Disabled)
	side.args.textureRow = ACH:Spacer(1.5, 'full')
	side.args.alpha = ACH:Range(L['Alpha'], nil, 2, alpha, nil, nil, nil, SideDisabled)
	side.args.texture = ACH:Select(L['Texture'], nil, 3, Armory.DecorationTextures, nil, 1.25, nil, nil, SideDisabled)
	side.args.customTexture = ACH:Input(L['Custom Texture'], L["SNL_ARMORY_DECORATION_CUSTOM_DESC"], 4, nil, 'full', nil, nil, SideDisabled, HideCustom)
	side.args.sizeRow = ACH:Spacer(5, 'full')
	side.args.length = ACH:Range(L['Length'], nil, 6, length, nil, nil, nil, SideDisabled)
	side.args.height = ACH:Range(L['Height'], nil, 7, height, nil, nil, nil, SideDisabled)

	side.args.fit = ACH:Select(L['SNL_ARMORY_DECORATION_SIZING'], L['SNL_ARMORY_DECORATION_SIZING_DESC'], 8, fits, nil, nil, nil, nil, SideDisabled)
	side.args.aspect = ACH:Range(L['SNL_ARMORY_DECORATION_ASPECT'], L['SNL_ARMORY_DECORATION_ASPECT_DESC'], 9, aspect, nil, nil, nil, SideDisabled, function(info)
		return HideCustom(info) or Armory.Page(info).decoration.fit ~= 'FIT'
	end)

	local weapons = ACH:Group(L["SNL_ARMORY_DECORATION_WEAPONS"], nil, 6)
	group.args.weaponSlots = weapons
	weapons.args.weapons = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, Disabled)
	weapons.args.weaponOriginal = ACH:Toggle(L["SNL_ARMORY_DECORATION_ORIGINAL"], nil, 1.25, nil, nil, nil, nil, nil, WeaponsDisabled, function(info)
		return Armory.Page(info).decoration.colorMode == 'ORIGINAL'
	end)
	weapons.args.textureRow = ACH:Spacer(1.5, 'full')
	weapons.args.weaponAlpha = ACH:Range(L['Alpha'], nil, 2, alpha, nil, nil, nil, WeaponsDisabled)
	weapons.args.weaponTexture = ACH:Select(L['Texture'], nil, 3, Armory.DecorationTextures, nil, 1.25, nil, nil, WeaponsDisabled)
	weapons.args.weaponCustomTexture =
		ACH:Input(L['Custom Texture'], L["SNL_ARMORY_DECORATION_CUSTOM_DESC"], 4, nil, 'full', nil, nil, WeaponsDisabled, HideWeaponCustom)
	weapons.args.sizeRow = ACH:Spacer(5, 'full')
	weapons.args.weaponLength = ACH:Range(L['Length'], nil, 6, length, nil, nil, nil, WeaponsDisabled)
	weapons.args.weaponHeight = ACH:Range(L['Height'], nil, 7, height, nil, nil, nil, WeaponsDisabled)
	weapons.args.weaponFit = ACH:Select(L['SNL_ARMORY_DECORATION_SIZING'], L['SNL_ARMORY_DECORATION_SIZING_DESC'], 8, fits, nil, nil, nil, nil, WeaponsDisabled)
	weapons.args.weaponAspect = ACH:Range(L['SNL_ARMORY_DECORATION_ASPECT'], L['SNL_ARMORY_DECORATION_ASPECT_DESC'], 9, aspect, nil, nil, nil, WeaponsDisabled, function(info)
		return HideWeaponCustom(info) or Armory.Page(info).decoration.weaponFit ~= 'FIT'
	end)
	return group
end
