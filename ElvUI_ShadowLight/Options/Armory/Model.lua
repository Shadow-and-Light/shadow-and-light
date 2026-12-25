local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).controls.enable
end

local function Get(info)
	return Armory.Page(info).controls[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).controls[info[#info]] = value
	Armory.Refresh()
end

local function Capabilities(info)
	return SNL.ArmoryModelControls and SNL.ArmoryModelControls:GetCapabilities(Armory.PageName(info)) or {}
end

local function Available(info)
	return Capabilities(info).available
end

local function Anchors()
	local values = Armory.AnchorPoints()
	values.DEFAULT = L['Default']
	return values
end

local function Visibility(info)
	local values = { ALWAYS = L["Always"] }
	if Capabilities(info).hover then
		values.MODEL = L["SNL_ARMORY_CONTROLS_MODEL_HOVER"]
		values.CONTROLS = L["SNL_ARMORY_CONTROLS_BUTTON_HOVER"]
	end
	return values
end

function Armory.Model()
	local group = ACH:Group(L["SNL_ARMORY_CONTROLS_TITLE"], nil, 10, nil, Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, Armory.PageDisabled)
	group.args.description = ACH:Description(L["SNL_ARMORY_CONTROLS_DESC"], 2)
	group.args.unavailable = ACH:Description(L["SNL_ARMORY_CONTROLS_UNAVAILABLE"], 3, nil, nil, nil, nil, nil, nil, Available)
	group.args.anchor = ACH:Select(L['Anchor Point'], nil, 4, Anchors, nil, nil, nil, nil, Disabled)
	group.args.x = ACH:Range(L['X-Offset'], nil, 5, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled)
	group.args.y = ACH:Range(L['Y-Offset'], nil, 6, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled)
	group.args.visibility = ACH:Select(L["SNL_ARMORY_CONTROLS_VISIBILITY"], nil, 7, Visibility, nil, nil, nil, nil, Disabled)
	return group
end
