local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local fractionRange = { min = 0, max = 1, step = 0.01 }

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).modelStyle.enable
end

local function Get(info)
	return Armory.Page(info).modelStyle[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).modelStyle[info[#info]] = value
	Armory.Refresh()
end

local function StatsPanelDisabled(info)
	local backdrop, category = SNL.ArmoryCharacterLayout:GetStatsPanels()
	return Armory.PageDisabled(info) or not (backdrop or category)
end

local function StatsHeightHidden()
	return not SNL.ArmoryCharacterLayout:GetStatsPanels()
end

local function StatsPanelHidden(info)
	return Armory.PageName(info) ~= 'Character'
end

local function Capabilities(info)
	local view = SNL.ArmoryModelStyleView
	local which = Armory.PageName(info)
	return view and type(view.GetCapabilities) == 'function' and view:GetCapabilities(which, _G[which .. 'Frame']) or {}
end

local function Unavailable(info)
	if Disabled(info) then return true end
	-- Inspect is loaded on demand. Its artwork can be chosen before opening it.
	if Armory.PageName(info) == 'Inspect' and not _G.InspectFrame then return not SNL.ArmoryModelStyleView end
	return Capabilities(info).background ~= true
end

local function SolidColor(info)
	return Armory.Page(info).modelStyle.backgroundImage == 'NONE'
end

-- Artwork
local function ImageDisabled(info)
	return Unavailable(info) or SolidColor(info)
end

local function HideCrop(info)
	return SolidColor(info) or Armory.Page(info).modelStyle.imageFit ~= 'CROP'
end

local function HideTexture(info)
	return Armory.Page(info).modelStyle.backgroundImage ~= 'CUSTOM'
end

local function TextureDisabled(info)
	return Unavailable(info) or HideTexture(info)
end

local function HasImage(info)
	return not SolidColor(info)
end

local function HideAspect(info)
	return HideTexture(info) or Armory.Page(info).modelStyle.imageFit == 'STRETCH'
end

local function Images(info)
	local view = SNL.ArmoryModelStyleView
	return view and type(view.GetBackgroundValues) == 'function' and view:GetBackgroundValues(Armory.PageName(info)) or { NONE = L["SNL_ARMORY_SOLID_COLOR"] }
end

local function SetImage(info, value)
	local config = Armory.Page(info).modelStyle
	config.backgroundImage = value
	Armory.Refresh()
end

local function Preview(info)
	local view = SNL.ArmoryModelStyleView
	return view and type(view.GetBackgroundPreview) == 'function' and view:GetBackgroundPreview(Armory.PageName(info)) or nil
end

local function ArtworkOptions()
	local fit = { CROP = L["SNL_ARMORY_IMAGE_CROP"], FIT = L["SNL_ARMORY_IMAGE_CONTAIN"], STRETCH = L["SNL_ARMORY_IMAGE_STRETCH"] }
	local artwork = ACH:Group(L["SNL_ARMORY_ARTWORK"], L["SNL_ARMORY_ARTWORK_DESC"], 4)
	artwork.args.backgroundImage = ACH:Select(L["SNL_ARMORY_BACKGROUND_IMAGE"], L["SNL_ARMORY_ARTWORK_DESC"], 2, Images, nil, nil, nil, SetImage, Unavailable)
	artwork.args.customTexture = ACH:Input(L['Custom Texture'], L["SNL_ARMORY_CUSTOM_TEXTURE_DESC"], 3, nil, 'full', nil, nil, TextureDisabled, HideTexture)
	artwork.args.solidHint = ACH:Description(L["SNL_ARMORY_MODEL_FILL_LIMIT"], 3.5, nil, nil, nil, nil, nil, 'full', HasImage)
	artwork.args.preview = ACH:Description('', 4, nil, Preview, nil, 120, 120, 'full', ImageDisabled)
	artwork.args.imageAlpha = ACH:Range(L["SNL_ARMORY_IMAGE_OPACITY"], nil, 5, fractionRange, nil, nil, nil, ImageDisabled, SolidColor)
	artwork.args.imageDim = ACH:Range(L["SNL_ARMORY_IMAGE_DIM"], L["SNL_ARMORY_IMAGE_DIM_DESC"], 6, fractionRange, nil, nil, nil, ImageDisabled, SolidColor)
	artwork.args.fitRow = ACH:Spacer(6.5, 'full', SolidColor)
	artwork.args.imageFit = ACH:Select(L["SNL_ARMORY_IMAGE_FIT"], nil, 7, fit, nil, nil, nil, nil, ImageDisabled, SolidColor)
	artwork.args.imageAspect =
		ACH:Range(L["SNL_ARMORY_IMAGE_ASPECT"], L["SNL_ARMORY_IMAGE_ASPECT_DESC"], 8, { min = 0.25, max = 4, step = 0.01 }, nil, nil, nil, ImageDisabled, HideAspect)
	artwork.args.cropRow = ACH:Spacer(8.5, 'full', HideCrop)
	artwork.args.imagePanX = ACH:Range(L["SNL_ARMORY_IMAGE_PAN_X"], L["SNL_ARMORY_IMAGE_PAN_DESC"], 9, fractionRange, nil, nil, nil, ImageDisabled, HideCrop)
	artwork.args.imagePanY = ACH:Range(L["SNL_ARMORY_IMAGE_PAN_Y"], L["SNL_ARMORY_IMAGE_PAN_DESC"], 10, fractionRange, nil, nil, nil, ImageDisabled, HideCrop)
	return artwork
end

local function ShadingOptions()
	local shading = ACH:Group(L["SNL_ARMORY_EDGE_SHADING"], nil, 4.5)
	local opacity = { min = 0, max = 1, step = 0.01, isPercent = true }
	shading.args.edgeSides = ACH:Range(L["SNL_ARMORY_EDGE_SIDES"], nil, 1, opacity, nil, nil, nil, Unavailable)
	shading.args.edgeWidth = ACH:Range(L["SNL_ARMORY_EDGE_WIDTH"], L["SNL_ARMORY_EDGE_WIDTH_DESC"], 2, { min = 0.01, max = 0.5, step = 0.01, isPercent = true }, nil, nil, nil, Unavailable)
	shading.args.verticalRow = ACH:Spacer(3, 'full')
	shading.args.edgeTop = ACH:Range(L['Top'], nil, 4, opacity, nil, nil, nil, Unavailable)
	shading.args.edgeBottom = ACH:Range(L['Bottom'], nil, 5, opacity, nil, nil, nil, Unavailable)
	return shading
end

-- Frame and colors
local function BackdropDisabled(info)
	return Disabled(info) or Capabilities(info).modelBackdrop ~= true
end

local function BorderDisabled(info)
	return Disabled(info) or Armory.Page(info).modelStyle.border == false
end

local function BorderColorDisabled(info)
	return BorderDisabled(info) or Armory.Page(info).modelStyle.customColors ~= true
end

local function AlphaDisabled(info)
	return Unavailable(info) or Armory.Page(info).modelStyle.customColors == true or HasImage(info)
end

local function HideFill(info)
	return HasImage(info) and Armory.Page(info).modelStyle.coverage ~= 'PAPERDOLL'
end

local function FillDisabled(info)
	return Unavailable(info) or Armory.Page(info).modelStyle.customColors ~= true or HideFill(info)
end

local function GetColor(info)
	local key = info[#info]
	local c, d = Armory.Page(info).modelStyle[key], P.snl.armory[info[4]].modelStyle[key]
	return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
end

local function SetColor(info, r, g, b, a)
	local c = Armory.Page(info).modelStyle[info[#info]]
	c.r, c.g, c.b, c.a = r, g, b, a
	Armory.Refresh()
end

local function FrameOptions()
	local frame = ACH:Group(L["SNL_ARMORY_FRAME_STYLE"], nil, 5)
	frame.args.hideModelBackdrop =
		ACH:Toggle(L["SNL_ARMORY_HIDE_MODEL_BACKDROP"], L["SNL_ARMORY_HIDE_MODEL_BACKDROP_DESC"], 0, nil, nil, 'full', nil, nil, BackdropDisabled)
	frame.args.borderRow = ACH:Spacer(0.5, 'full')
	frame.args.border = ACH:Toggle(L['Border'], nil, 1, nil, nil, nil, nil, nil, Disabled)
	frame.args.customColors = ACH:Toggle(L["Custom Color"], nil, 2, nil, nil, nil, nil, nil, Disabled)
	frame.args.styleRow = ACH:Spacer(2.5, 'full')
	frame.args.borderStyle = ACH:Select(L['Style'], nil, 3, {
		DEFAULT = L['Default'],
		CORNERS = L["SNL_ARMORY_BORDER_CORNERS"],
		CLASS = L["SNL_ARMORY_BORDER_CLASS"],
	}, nil, nil, nil, nil, BorderDisabled)
	frame.args.thickness = ACH:Range(L["SNL_ARMORY_THICKNESS"], nil, 4, { min = 1, max = 8, step = 1 }, nil, nil, nil, BorderDisabled)
	frame.args.colorRow = ACH:Spacer(4.5, 'full')
	frame.args.borderColor = ACH:Color(L["SNL_ARMORY_BORDER_COLOR"], nil, 5, true, nil, GetColor, SetColor, BorderColorDisabled)
	frame.args.fillColor = ACH:Color(L["SNL_ARMORY_FILL_COLOR"], L["SNL_ARMORY_MODEL_FILL_LIMIT"], 6, true, nil, GetColor, SetColor, FillDisabled, HideFill)
	frame.args.fillRow = ACH:Spacer(6.5, 'full', HasImage)
	frame.args.alpha = ACH:Range(L["SNL_ARMORY_FILL_OPACITY"], L["SNL_ARMORY_MODEL_FILL_LIMIT"], 7, fractionRange, nil, nil, nil, AlphaDisabled, HasImage)
	return frame
end

-- Sizing
local function CustomArea(info)
	return Armory.Page(info).modelStyle.coverage == 'CUSTOM'
end

local function StandardArea(info)
	return not CustomArea(info)
end

local function PlacementDisabled(info)
	return Disabled(info) or Capabilities(info).placement ~= true
end

local function FrameDisabled(info)
	return Disabled(info) or Capabilities(info).frame ~= true
end

local function PresetDisabled(info)
	return FrameDisabled(info) or Capabilities(info).placement ~= true
end

local function SupportsCoverage(caps, coverage)
	return (coverage == 'EQUIPMENT' and caps.equipment == true)
		or ((coverage == 'CONTENT' or coverage == 'PAPERDOLL') and caps.content == true)
		or ((coverage == 'FRAME' or coverage == 'CUSTOM') and caps.frame == true)
end

local function Coverage(info)
	return Armory.Page(info).modelStyle.coverage or 'MODEL'
end

local function LayoutAvailable(info)
	local caps = Capabilities(info)
	if caps.layoutAvailable ~= nil then
		return caps.layoutAvailable
	end
	return Coverage(info) == 'MODEL' or SupportsCoverage(caps, Coverage(info))
end

local function SetCoverage(info, value)
	local config = Armory.Page(info).modelStyle
	if SupportsCoverage(Capabilities(info), value) then
		config.hideModelBackdrop = true
	end
	config.coverage = value
	Armory.Refresh()
end

local function EquipmentBottom(info)
	local which = Armory.PageName(info)
	local root = _G[which .. 'Frame']
	local view, layout = SNL.ArmoryModelStyleView, SNL.ArmoryArtworkLayout
	local model = view and view:GetTarget(which, root)
	local preset = layout and model and layout:GetCustomPreset(which, root, model)
	if not preset then
		return
	end

	local config = Armory.Page(info).modelStyle
	for field, value in pairs(preset) do
		config[field] = value
	end
	config.hideModelBackdrop = true
	config.coverage = 'CUSTOM'
	Armory.Refresh()
end

local function ResetPlacement(info)
	local config = Armory.Page(info).modelStyle
	for _, field in ipairs({ 'areaLeft', 'areaRight', 'areaTop', 'areaBottom', 'artAnchor', 'artWidth', 'artHeight', 'artX', 'artY', 'insetLeft', 'insetRight', 'insetTop', 'insetBottom', 'imagePanX', 'imagePanY' }) do
		config[field] = P.snl.armory[info[4]].modelStyle[field]
	end
	Armory.Refresh()
end

local function SizingOptions()
	local coverage = {
		MODEL = L["SNL_ARMORY_COVER_MODEL"],
		EQUIPMENT = L["SNL_ARMORY_COVER_EQUIPMENT"],
		PAPERDOLL = L["SNL_ARMORY_COVER_PAPERDOLL"],
		CONTENT = L["SNL_ARMORY_COVER_CONTENT"],
		FRAME = L["SNL_ARMORY_COVER_FRAME"],
		CUSTOM = L["SNL_ARMORY_COVER_CUSTOM"],
	}
	local sizing = ACH:Group(L["SNL_ARMORY_BACKGROUND_SIZING"], L["SNL_ARMORY_BACKGROUND_SIZING_DESC"], 6)
	sizing.args.coverage = ACH:Select(L["SNL_ARMORY_COVERAGE"], L["SNL_ARMORY_COVERAGE_DESC"], 1, coverage, nil, nil, Coverage, SetCoverage, Disabled)
	sizing.args.artAnchor = ACH:Select(L['Anchor Point'], nil, 2, Armory.AnchorPoints(), nil, nil, nil, nil, PlacementDisabled, CustomArea)
	sizing.args.placementUnavailable = ACH:Description(L["SNL_ARMORY_PLACEMENT_UNAVAILABLE"], 3, nil, nil, nil, nil, nil, nil, LayoutAvailable)
	sizing.args.description = ACH:Description(L["SNL_ARMORY_BACKGROUND_SIZING_DESC"], 4, nil, nil, nil, nil, nil, 'full', CustomArea)
	sizing.args.customDescription = ACH:Description(L["SNL_ARMORY_CUSTOM_AREA_DESC"], 4, nil, nil, nil, nil, nil, 'full', StandardArea)

	local dimensions = { min = 0, max = 1200, step = 1 }
	local offsets = { min = -600, max = 600, step = 1 }
	local padding = { min = 0, max = 64, step = 1 }
	sizing.args.artWidth = ACH:Range(L['Width'], L["SNL_ARMORY_PLACEMENT_DESC"], 5, dimensions, nil, nil, nil, PlacementDisabled, CustomArea)
	sizing.args.artHeight = ACH:Range(L['Height'], L["SNL_ARMORY_PLACEMENT_DESC"], 6, dimensions, nil, nil, nil, PlacementDisabled, CustomArea)
	sizing.args.offsetRow = ACH:Spacer(7, 'full', CustomArea)
	sizing.args.artX = ACH:Range(L['X-Offset'], L["SNL_ARMORY_PLACEMENT_DESC"], 8, offsets, nil, nil, nil, PlacementDisabled, CustomArea)
	sizing.args.artY = ACH:Range(L['Y-Offset'], L["SNL_ARMORY_PLACEMENT_DESC"], 9, offsets, nil, nil, nil, PlacementDisabled, CustomArea)

	-- Custom edge insets replace padding in the same two rows.
	sizing.args.paddingRow = ACH:Spacer(10, 'full', CustomArea)
	sizing.args.insetLeft = ACH:Range(L["SNL_ARMORY_PADDING_LEFT"], nil, 11, padding, nil, nil, nil, Disabled, CustomArea)
	sizing.args.insetRight = ACH:Range(L["SNL_ARMORY_PADDING_RIGHT"], nil, 12, padding, nil, nil, nil, Disabled, CustomArea)
	sizing.args.areaLeft = ACH:Range(L["SNL_ARMORY_AREA_LEFT"], L["SNL_ARMORY_CUSTOM_AREA_DESC"], 11, dimensions, nil, nil, nil, FrameDisabled, StandardArea)
	sizing.args.areaRight = ACH:Range(L["SNL_ARMORY_AREA_RIGHT"], L["SNL_ARMORY_CUSTOM_AREA_DESC"], 12, dimensions, nil, nil, nil, FrameDisabled, StandardArea)
	sizing.args.verticalRow = ACH:Spacer(13, 'full')
	sizing.args.insetTop = ACH:Range(L["SNL_ARMORY_PADDING_TOP"], nil, 14, padding, nil, nil, nil, Disabled, CustomArea)
	sizing.args.insetBottom = ACH:Range(L["SNL_ARMORY_PADDING_BOTTOM"], nil, 15, padding, nil, nil, nil, Disabled, CustomArea)
	sizing.args.areaTop = ACH:Range(L["SNL_ARMORY_AREA_TOP"], L["SNL_ARMORY_CUSTOM_AREA_DESC"], 14, dimensions, nil, nil, nil, FrameDisabled, StandardArea)
	sizing.args.areaBottom = ACH:Range(L["SNL_ARMORY_AREA_BOTTOM"], L["SNL_ARMORY_CUSTOM_AREA_DESC"], 15, dimensions, nil, nil, nil, FrameDisabled, StandardArea)
	sizing.args.actionsRow = ACH:Spacer(16, 'full')
	sizing.args.equipmentBottom =
		ACH:Execute(L["SNL_ARMORY_EQUIPMENT_BOTTOM"], L["SNL_ARMORY_EQUIPMENT_BOTTOM_DESC"], 17, EquipmentBottom, nil, nil, nil, nil, nil, PresetDisabled)
	sizing.args.resetPlacement = ACH:Execute(L['Reset'], L["SNL_ARMORY_RESET_PLACEMENT_DESC"], 18, ResetPlacement, nil, nil, nil, nil, nil, Disabled)
	return sizing
end

function Armory.Background()
	local group = ACH:Group(L["SNL_ARMORY_MODEL_STYLE_TITLE"], L["SNL_ARMORY_MODEL_STYLE_DESC"], 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_MODEL_STYLE_DESC"], 1, nil, nil, nil, nil, nil, Armory.PageDisabled)
	Armory.AddConflicts(group, 2)
	group.args.artwork = ArtworkOptions()
	group.args.shading = ShadingOptions()
	group.args.frame = FrameOptions()
	group.args.sizing = SizingOptions()
	local stats = ACH:Group(L['Stats'], nil, 7, nil, Get, Set)
	stats.hidden = StatsPanelHidden
	stats.disabled = StatsPanelDisabled
	stats.args.description = ACH:Description(L["SNL_ARMORY_STATS_PANEL_DESC"], 1)
	stats.args.hideStatsPanel = ACH:Toggle(L["SNL_ARMORY_HIDE_STATS_PANEL"], nil, 2)
	stats.args.spacer = ACH:Spacer(3, 'full', StatsHeightHidden)
	stats.args.statsPanelHeight = ACH:Select(L['Height'], nil, 4, { DEFAULT = L['Default'], FULL = L["SNL_ARMORY_FULL_HEIGHT"] })
	stats.args.statsPanelHeight.hidden = StatsHeightHidden
	group.args.stats = stats
	return group
end
