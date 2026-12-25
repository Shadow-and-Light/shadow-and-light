local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Capabilities(which)
	local model = SNL.ArmoryAppearanceModel
	return model and type(model.GetCapabilities) == 'function' and model:GetCapabilities(which) or {}
end

local function Corners()
	return { TOPLEFT = L['Top Left'], TOPRIGHT = L['Top Right'], BOTTOMLEFT = L['Bottom Left'], BOTTOMRIGHT = L['Bottom Right'] }
end

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).appearance.enable
end

local function Get(info)
	return Armory.Page(info).appearance[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).appearance[info[#info]] = value
	Armory.Refresh()
end

local function GetColor(info)
	local key = info[#info]
	local c, d = Armory.Page(info).appearance[key], P.snl.armory[info[4]].appearance[key]
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
end

local function SetColor(info, r, g, b, a)
	local c = Armory.Page(info).appearance[info[#info]]
	c.r, c.g, c.b, c.a = r, g, b, a
	Armory.Refresh()
end

local function HideTransmog()
	return E.TBC or SNL.Client == 'tbc'
end

local function Available(info)
	return Capabilities(Armory.PageName(info)).available == true
end

local function IsIcon(info)
	return (Armory.Page(info).appearance.style or 'ICON') == 'ICON'
end

local function IsBar(info)
	return Armory.Page(info).appearance.style == 'BAR'
end

local function HideTexture(info)
	return not IsIcon(info)
end

local function HideCustomTexture(info)
	return not IsIcon(info) or Armory.Page(info).appearance.texture ~= 'CUSTOM'
end

local function HideLength(info)
	return not IsBar(info)
end

local function HiddenColorDisabled(info)
	return Disabled(info) or Armory.Page(info).appearance.showHidden == false
end

local function IllusionsDisabled(info)
	return Disabled(info) or Armory.Page(info).appearance.showIllusions == false
end

-- Inspect can also mark appearances missing from the player's collection.

local function Collection(info)
	return Armory.Page(info).appearance.collection
end

local function CollectionDisabled(info)
	return Disabled(info) or Collection(info).enable ~= true
end

local function CollectionAvailable()
	return Capabilities('Inspect').collection == true
end

local function GetCollection(info)
	return Collection(info)[info[#info]]
end

local function SetCollection(info, value)
	Collection(info, true)[info[#info]] = value
	Armory.Refresh()
end

local function GetCollectionColor(info)
	local key = info[#info]
	local c, d = Collection(info)[key], P.snl.armory.inspect.appearance.collection[key]
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
end

local function SetCollectionColor(info, r, g, b, a)
	local c = Collection(info)[info[#info]]
	c.r, c.g, c.b, c.a = r, g, b, a
	Armory.Refresh()
end

local function CollectionOptions()
	local collection = ACH:Group(L["SNL_TRANSMOG_COLLECTION"], nil, 6, nil, GetCollection, SetCollection)
	collection.args.description = ACH:Description(L["SNL_TRANSMOG_COLLECTION_DESC"], 1)
	collection.args.enable = ACH:Toggle(L['Enable'], nil, 2, nil, nil, nil, nil, nil, Disabled)
	collection.args.onlyUncollected = ACH:Toggle(L["SNL_TRANSMOG_COLLECTION_ONLY"], nil, 3, nil, nil, nil, nil, nil, CollectionDisabled)
	collection.args.showTooltip = ACH:Toggle(L['Tooltip'], nil, 3.5, nil, nil, nil, nil, nil, CollectionDisabled)
	collection.args.capability = ACH:Description(L["SNL_TRANSMOG_COLLECTION_UNAVAILABLE"], 4, nil, nil, nil, nil, nil, nil, CollectionAvailable)
	collection.args.size = ACH:Range(L['Size'], nil, 5, { min = 4, max = 20, step = 1 }, nil, nil, nil, CollectionDisabled)
	collection.args.anchor = ACH:Select(L["SNL_TRANSMOG_CORNER"], nil, 6, Corners(), nil, nil, nil, nil, CollectionDisabled)
	collection.args.xOffset = ACH:Range(L['X-Offset'], nil, 7, { min = -40, max = 40, step = 1 }, nil, nil, nil, CollectionDisabled)
	collection.args.yOffset = ACH:Range(L['Y-Offset'], nil, 8, { min = -40, max = 40, step = 1 }, nil, nil, nil, CollectionDisabled)
	collection.args.color = ACH:Color(L["SNL_TRANSMOG_UNCOLLECTED_COLOR"], nil, 9, true, nil, GetCollectionColor, SetCollectionColor, CollectionDisabled)
	collection.args.collectedColor = ACH:Color(L["SNL_TRANSMOG_COLLECTED_COLOR"], nil, 10, true, nil, GetCollectionColor, SetCollectionColor, CollectionDisabled)
	return collection
end

function Armory.Transmog(which)
	local group = ACH:Group(L["SNL_TRANSMOG_TITLE"], L["SNL_TRANSMOG_DESC"], 10, 'tab', Get, Set, nil, HideTransmog)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_TRANSMOG_DESC"], 2, nil, nil, nil, nil, nil, Armory.PageDisabled)
	Armory.AddConflicts(group, 3)
	group.args.capability = ACH:Description(L["SNL_TRANSMOG_UNAVAILABLE"], 3, nil, nil, nil, nil, nil, nil, Available)

	local styles = { ICON = L['Icon'], BRACKET = L["SNL_TRANSMOG_BRACKET"], BAR = L["SNL_TRANSMOG_BAR"] }
	local textures = {
		ANCHOR = L["SNL_TRANSMOG_ANCHOR_TEXTURE"],
		ARROW = L["SNL_TRANSMOG_ARROW_TEXTURE"],
		CHECK = L["SNL_TRANSMOG_CHECK_TEXTURE"],
		ILLUSION = L["SNL_TRANSMOG_ILLUSION_TEXTURE"],
		CUSTOM = L['Custom'],
	}
	local marker = ACH:Group(L["SNL_TRANSMOG_MARKER"], nil, 4)
	group.args.marker = marker
	marker.args.style = ACH:Select(L['Style'], nil, 1, styles, nil, nil, nil, nil, Disabled)
	marker.args.texture = ACH:Select(L['Texture'], nil, 2, textures, nil, nil, nil, nil, Disabled, HideTexture)
	marker.args.customTexture = ACH:Input(L['Custom Texture'], L["SNL_TRANSMOG_CUSTOM_DESC"], 3, nil, 'full', nil, nil, Disabled, HideCustomTexture)
	marker.args.size = ACH:Range(L['Size'], nil, 4, { min = 6, max = 40, step = 1 }, nil, nil, nil, Disabled, IsBar)
	marker.args.thickness = ACH:Range(L["SNL_ARMORY_THICKNESS"], nil, 5, { min = 1, max = 6, step = 1 }, nil, nil, nil, Disabled, IsIcon)
	marker.args.barLength = ACH:Range(L["SNL_TRANSMOG_BAR_LENGTH"], nil, 6, { min = 6, max = 60, step = 1 }, nil, nil, nil, Disabled, HideLength)
	marker.args.anchor = ACH:Select(L["SNL_TRANSMOG_CORNER"], nil, 7, Corners(), nil, nil, nil, nil, Disabled)
	marker.args.xOffset = ACH:Range(L['X-Offset'], nil, 8, { min = -40, max = 40, step = 1 }, nil, nil, nil, Disabled)
	marker.args.yOffset = ACH:Range(L['Y-Offset'], nil, 9, { min = -40, max = 40, step = 1 }, nil, nil, nil, Disabled)
	marker.args.color = ACH:Color(L['Color'], nil, 10, true, nil, GetColor, SetColor, Disabled)
	marker.args.showHidden = ACH:Toggle(L["SNL_TRANSMOG_SHOW_HIDDEN"], nil, 11, nil, nil, nil, nil, nil, Disabled)
	marker.args.hiddenColor = ACH:Color(L["SNL_TRANSMOG_HIDDEN_COLOR"], nil, 12, true, nil, GetColor, SetColor, HiddenColorDisabled)
	marker.args.showTooltip = ACH:Toggle(L['Tooltip'], nil, 13, nil, nil, nil, nil, nil, Disabled)

	local illusions = ACH:Group(L["SNL_TRANSMOG_ILLUSIONS"], nil, 5)
	group.args.illusions = illusions
	illusions.args.showIllusions = ACH:Toggle(L["SNL_TRANSMOG_SHOW_ILLUSIONS"], nil, 1, nil, nil, nil, nil, nil, Disabled)
	illusions.args.illusionSize = ACH:Range(L['Size'], nil, 2, { min = 6, max = 40, step = 1 }, nil, nil, nil, IllusionsDisabled)
	illusions.args.illusionAnchor = ACH:Select(L["SNL_TRANSMOG_CORNER"], nil, 3, Corners(), nil, nil, nil, nil, IllusionsDisabled)
	illusions.args.illusionXOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -40, max = 40, step = 1 }, nil, nil, nil, IllusionsDisabled)
	illusions.args.illusionYOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -40, max = 40, step = 1 }, nil, nil, nil, IllusionsDisabled)
	illusions.args.illusionColor = ACH:Color(L['Color'], nil, 6, true, nil, GetColor, SetColor, IllusionsDisabled)

	if which == 'Inspect' then
		group.args.collection = CollectionOptions()
	end
	return group
end
