local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local UnitClass = UnitClass
local View = {}
SNL.ArmoryModelStyleView = View
local pages = { character = {}, inspect = {} }
local function Page(which)
	if E:IsSecretValue(which) or type(which) ~= 'string' then
		return
	end
	which = which:lower()
	if pages[which] then
		return which
	end
end
local function Bound(value, fallback, low, high)
	if E:IsSecretValue(value) or type(value) ~= 'number' or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return math.max(low, math.min(high, value))
end
local function Query(frame, method, ...)
	if type(frame[method]) ~= 'function' then
		return
	end
	local ok, value = pcall(frame[method], frame, ...)
	if ok and not E:IsSecretValue(value) then
		return value
	end
end
local function Safe(frame)
	return not E:IsSecretValue(frame) and frame and Query(frame, 'IsForbidden') == false and Query(frame, 'IsProtected') == false
end
local function DescendsFrom(target, frame)
	local current = target
	for index = 1, 8 do
		if not Safe(current) then
			return false
		end
		if current == frame then
			return true
		end
		current = Query(current, 'GetParent')
		if not current then
			return false
		end
	end
	return false
end
function View:GetTarget(which, frame)
	local key = Page(which)
	if not key or E:IsSecretValue(frame) or not frame then
		return nil, 'model-unavailable'
	end
	local native = _G[key == 'character' and 'CharacterFrame' or 'InspectFrame']
	if frame ~= native or not Safe(frame) then
		return nil, 'model-unavailable'
	end
	local candidates = key == 'character' and {
		{ _G.CharacterModelScene, 'ModelScene' },
		{ _G.CharacterModelFrame, 'PlayerModel' },
	} or { { _G.InspectModelFrame, 'PlayerModel' } }
	for _, candidate in ipairs(candidates) do
		local target, kind = candidate[1], candidate[2]
		if Safe(target) and type(target.CreateTexture) == 'function' and Query(target, 'IsObjectType', kind) == true and DescendsFrom(target, frame) then
			return target, nil, kind
		end
	end
	return nil, 'model-unavailable'
end
local function BackgroundLayer(which, target)
	local overlay = target.BackgroundOverlay or _G[which == 'character' and 'CharacterModelFrameBackgroundOverlay' or 'InspectModelFrameBackgroundOverlay']
	if E:IsSecretValue(overlay) then
		return
	end
	if not overlay then
		-- Legacy Character/Era Inspect XML has no model-owned dimming texture. A
		-- PlayerModel can instead report the actual 3D actor's draw layer. BORDER7
		-- is usable only when that public actor layer is strictly above BORDER.
		-- Never set the actor layer or guess its default from the client identity.
		if Query(target, 'IsObjectType', 'PlayerModel') ~= true or type(target.GetModelDrawLayer) ~= 'function' then
			return
		end
		local ok, layer, sublevel = pcall(target.GetModelDrawLayer, target)
		if
			ok
			and not E:IsSecretValue(layer)
			and (layer == 'ARTWORK' or layer == 'OVERLAY' or layer == 'HIGHLIGHT')
			and not E:IsSecretValue(sublevel)
			and type(sublevel) == 'number'
			and sublevel == sublevel
			and sublevel >= -8
			and sublevel <= 7
		then
			return 'BORDER', 7, 'player-model-draw-layer'
		end
		return
	end
	if Query(overlay, 'IsForbidden') ~= false or Query(overlay, 'GetParent') ~= target or type(overlay.GetDrawLayer) ~= 'function' then
		return
	end
	local ok, layer, sublevel = pcall(overlay.GetDrawLayer, overlay)
	-- Native XML deliberately places this dimming layer behind the actor. Use
	-- its verified layer, above the existing dimmer, never above the 3D scene.
	if ok and not E:IsSecretValue(layer) and layer == 'BORDER' and not E:IsSecretValue(sublevel) and type(sublevel) == 'number' and sublevel >= -8 and sublevel < 7 then
		return 'BORDER', 7, 'canonical-overlay'
	end
end
local function Placed(config)
	local coverage = not E:IsSecretValue(config.coverage) and config.coverage or 'MODEL'
	return coverage ~= 'MODEL'
		or Bound(config.artWidth, 0, 0, 1200) > 0
		or Bound(config.artHeight, 0, 0, 1200) > 0
		or Bound(config.artX, 0, -600, 600) ~= 0
		or Bound(config.artY, 0, -600, 600) ~= 0
end

function View:GetCapabilities(which, frame)
	local target, reason = self:GetTarget(which, frame)
	if not target then
		return { available = false, background = false, reason = reason }
	end
	local layer, sublevel, source = BackgroundLayer(Page(which), target)
	local placement = SNL.ArmoryArtworkLayout and SNL.ArmoryArtworkLayout:GetCapabilities(which, frame, target) or {}
	local armory = E.db.snl.armory
	local config = armory[Page(which)] and armory[Page(which)].modelStyle or {}
	local layoutAvailable = true
	if Placed(config) then
		local layout = SNL.ArmoryArtworkLayout
		local left = layout and layout:Bounds(which, frame, target, config)
		layoutAvailable = left ~= nil and left ~= false
	end
	return {
		available = true,
		background = layer ~= nil,
		backgroundLayer = layer,
		backgroundSublevel = sublevel,
		backgroundSource = source,
		placement = placement.placement == true,
		equipment = placement.equipment == true,
		content = placement.content == true,
		frame = placement.frame == true,
		layoutAvailable = layoutAvailable,
		modelBackdrop = SNL.ArmoryModelBackdrop and SNL.ArmoryModelBackdrop:Available(target) or false,
		reason = not layer and 'model-background-unavailable' or nil,
	}
end
local function HideFades(entry)
	if entry.fades then
		for _, fade in pairs(entry.fades) do
			fade:Hide()
		end
	end
end
local function HideTrim(entry)
	if entry.divider then entry.divider:Hide() end
	if entry.trim then
		for _, line in ipairs(entry.trim) do line:Hide() end
	end
end
local function HideEntry(entry)
	HideFades(entry)
	HideTrim(entry)
	if entry.backing then
		entry.backing:Hide()
	end
	if entry.background then
		entry.background:Hide()
	end
	if entry.shade then
		entry.shade:Hide()
	end
	if entry.edges then
		for _, edge in ipairs(entry.edges) do
			edge:Hide()
		end
	end
end
function View:Hide(which)
	local page = pages[Page(which)]
	if not page then
		return false, 'invalid-page'
	end
	if page.entry then
		HideEntry(page.entry)
	end
	return true
end
function View:UsesFrame(coverage)
	return not E:IsSecretValue(coverage) and (coverage == 'FRAME' or coverage == 'CUSTOM' or coverage == 'CONTENT' or coverage == 'PAPERDOLL')
end

function View:HasWholeBackground(which, frame)
	local key = Page(which)
	local entry = key and pages[key].entry
	local armory = E.db.snl.armory
	local config = key and armory[key] and armory[key].modelStyle
	return config
			and config.enable
			and (self:UsesFrame(config.coverage) or config.coverage == 'EQUIPMENT')
			and entry
			and entry.target == frame
			and entry.background
			and Query(entry.background, 'IsShown') == true
		or false
end
local function Texture(target, layer, sublevel)
	local texture = target:CreateTexture(nil, layer, nil, sublevel)
	-- Texture regions have no click scripts. Do not create an overlay Frame or
	-- change input, clipping, native art, model actors or camera/control state.
	if type(texture.EnableMouse) == 'function' then
		texture:EnableMouse(false)
	end
	return texture
end
local function Palette(which)
	local theme = SNL.ArmoryItemLevelView and SNL.ArmoryItemLevelView:GetTheme(which)
	if theme == 'elvui' then
		local color = E.media and E.media.rgbvaluecolor or {}
		return Bound(color.r, 0.1, 0, 1), Bound(color.g, 0.6, 0, 1), Bound(color.b, 0.9, 0, 1)
	end
	-- Muted parchment/metal palette; does not sample or modify native textures.
	return 0.30, 0.24, 0.14
end
local backgroundFiles = {
	['Alliance-text'] = 'Factions/Alliance',
	ArcaneLibrary = 'Scenes/ArcaneLibrary',
	AstralSanctum = 'Scenes/AstralSanctum',
	Castle = 'Scenes/Castle',
	Cov_Kyrian = 'Covenants/Kyrian',
	Cov_Necrolords = 'Covenants/Necrolords',
	Cov_NightFae = 'Covenants/NightFae',
	Cov_Venthyr = 'Covenants/Venthyr',
	Cov_Venthyr2 = 'Covenants/VenthyrAlternate',
	DEATHKNIGHT = 'Classes/DEATHKNIGHT',
	DEMONHUNTER = 'Classes/DEMONHUNTER',
	DRUID = 'Classes/DRUID',
	EVOKER = 'Classes/EVOKER',
	Eclipse = 'Scenes/Eclipse',
	EmberCitadel = 'Scenes/EmberCitadel',
	FrostboundHall = 'Scenes/FrostboundHall',
	['Horde-text'] = 'Factions/Horde',
	HUNTER = 'Classes/HUNTER',
	MAGE = 'Classes/MAGE',
	MONK = 'Classes/MONK',
	MoonlitGrove = 'Scenes/MoonlitGrove',
	PALADIN = 'Classes/PALADIN',
	PRIEST = 'Classes/PRIEST',
	ROGUE = 'Classes/ROGUE',
	SHAMAN = 'Classes/SHAMAN',
	Space = 'Scenes/Space',
	SunlitSanctuary = 'Scenes/SunlitSanctuary',
	TheEmpire = 'Scenes/TheEmpire',
	Tidecaller = 'Scenes/Tidecaller',
	WARLOCK = 'Classes/WARLOCK',
	WARRIOR = 'Classes/WARRIOR',
}
local backgrounds = {}
for name, file in pairs(backgroundFiles) do
	backgrounds[name] = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Backgrounds\]] .. file:gsub('/', '\\')
end
local backgroundLabels = {
	AstralSanctum = 'Astral Sanctum',
	Eclipse = L and L["SNL_ARMORY_PRESET_ECLIPSE"],
	EmberCitadel = 'Ember Citadel',
	MoonlitGrove = 'Moonlit Grove',
	SunlitSanctuary = 'Sunlit Sanctuary',
	FrostboundHall = 'Frostbound Hall',
	ArcaneLibrary = 'Arcane Library',
	TheEmpire = 'The Empire',
	Tidecaller = L and L["SNL_ARMORY_PRESET_TIDECALLER"],
	['Alliance-text'] = _G.FACTION_ALLIANCE or 'Alliance',
	['Horde-text'] = _G.FACTION_HORDE or 'Horde',
	Cov_Kyrian = 'Kyrian',
	Cov_Venthyr = 'Venthyr',
	Cov_Venthyr2 = 'Venthyr (alternate)',
	Cov_NightFae = 'Night Fae',
	Cov_Necrolords = 'Necrolords',
	DEATHKNIGHT = 'Death Knight',
	DEMONHUNTER = 'Demon Hunter',
	DRUID = 'Druid',
	EVOKER = 'Evoker',
	HUNTER = 'Hunter',
	MAGE = 'Mage',
	MONK = 'Monk',
	PALADIN = 'Paladin',
	PRIEST = 'Priest',
	ROGUE = 'Rogue',
	SHAMAN = 'Shaman',
	WARLOCK = 'Warlock',
	WARRIOR = 'Warrior',
}
function View:GetBackgroundValues(which)
	local values = {
		NONE = L and L['SNL_ARMORY_SOLID_COLOR'] or 'Solid Color',
		CLASS = L and L['SNL_ARMORY_CLASS_BACKGROUND'] or 'Class Background',
		CUSTOM = _G.CUSTOM or 'Custom',
	}
	if Page(which) == 'inspect' then
		values.INSPECT_CLASS = L and L["SNL_ARMORY_INSPECT_CLASS_BACKGROUND"] or 'Inspected Class Background'
	end
	local classes = _G.LOCALIZED_CLASS_NAMES_MALE
	for name in pairs(backgroundFiles) do
		local class = not E:IsSecretValue(classes) and type(classes) == 'table' and classes[name]
		values[name] = not E:IsSecretValue(class) and type(class) == 'string' and class or backgroundLabels[name] or name
	end
	return values
end
local function Color(value, r, g, b, a)
	if not E:IsSecretValue(value) and type(value) == 'table' then
		return Bound(value.r, r, 0, 1), Bound(value.g, g, 0, 1), Bound(value.b, b, 0, 1), Bound(value.a, a, 0, 1)
	end
	return r, g, b, a
end
function View:DisplayClass(inspect)
	local class = E.myclass
	if inspect then
		local unit = inspect.unit
		if E:IsSecretValue(unit) or type(unit) ~= 'string' or unit == '' then return end
		class = select(2, UnitClass(unit))
	end
	if not E:IsSecretValue(class) and type(class) == 'string' then return class end
end

local function Image(config, inspect)
	local key = config.backgroundImage
	if E:IsSecretValue(key) or key == nil or key == 'NONE' then
		return false
	end
	if type(key) ~= 'string' then
		return nil
	end
	if key == 'CLASS' or key == 'INSPECT_CLASS' then
		local class = View:DisplayClass(key == 'INSPECT_CLASS' and inspect)
		return backgrounds[class] or backgrounds.AstralSanctum
	end
	if backgrounds[key] then
		return backgrounds[key]
	end
	if key == 'CUSTOM' then
		local path = config.customTexture
		if not E:IsSecretValue(path) and type(path) == 'string' and #path > 10 and #path <= 1024 and not path:find('[%c|]') and path:match('^Interface[\\/]') then
			return path
		end
	end
end

function View:GetBackgroundPreview(which)
	local key = Page(which)
	local armory = E.db.snl.armory
	local config = key and armory[key] and armory[key].modelStyle
	local inspect = key == 'inspect' and _G.InspectFrame
	return config and Image(config, inspect and Query(inspect, 'IsShown') and inspect) or nil
end

local function Bounds(which, root, target, config, model)
	local width, height = Query(target, 'GetWidth'), Query(target, 'GetHeight')
	width = Bound(width, 300, 1, 4096)
	height = Bound(height, 320, 1, 4096)
	local baseLeft, baseRight, baseTop, baseBottom = 0, 0, 0, 0
	local panel
	local layout = SNL.ArmoryArtworkLayout
	if Placed(config) then
		if not layout then
			return nil, 'artwork-geometry-unavailable'
		end
		baseLeft, baseRight, baseTop, baseBottom, width, height, panel = layout:Bounds(which, root, model or target, config)
		if baseLeft == nil then
			return nil, baseRight
		end
	elseif layout and layout.ModelBounds then
		local l, r, t, b, w, h = layout:ModelBounds(which, root, model or target)
		if l ~= nil then
			baseLeft, baseRight, baseTop, baseBottom, width, height = l, r, t, b, w, h
		end
	end
	if config.coverage == 'CUSTOM' then
		return baseLeft, baseRight, baseTop, baseBottom, width, height, panel
	end
	local left = Bound(config.insetLeft, 0, 0, math.min(64, width * 0.4))
	local right = Bound(config.insetRight, 0, 0, math.min(64, width * 0.4))
	local top = Bound(config.insetTop, 0, 0, math.min(64, height * 0.4))
	local bottom = Bound(config.insetBottom, 0, 0, math.min(64, height * 0.4))
	return baseLeft + left, baseRight + right, baseTop + top, baseBottom + bottom, width - left - right, height - top - bottom, panel
end

local function Anchor(texture, target, left, right, top, bottom)
	texture:ClearAllPoints()
	if left == 0 and right == 0 and top == 0 and bottom == 0 then
		texture:SetAllPoints(target)
	else
		texture:SetPoint('TOPLEFT', target, 'TOPLEFT', left, -top)
		texture:SetPoint('BOTTOMRIGHT', target, 'BOTTOMRIGHT', -right, bottom)
	end
end

local function FitImage(texture, target, config, left, right, top, bottom, width, height)
	local key = config.backgroundImage
	local aspect = (key == 'Space' or key == 'Alliance-text' or key == 'Horde-text') and 2 or 1
	if key == 'CUSTOM' then
		aspect = Bound(config.imageAspect, 1, 0.25, 4)
	end
	local mode = not E:IsSecretValue(config.imageFit) and type(config.imageFit) == 'string' and config.imageFit or 'CROP'
	local l, r, t, b = 0, 1, 0, 1
	if mode == 'FIT' then
		local fitWidth = math.min(width, height * aspect)
		width, height = fitWidth, fitWidth / aspect
		texture:ClearAllPoints()
		texture:SetPoint('CENTER', target, 'CENTER', (left - right) / 2, (bottom - top) / 2)
		texture:SetWidth(width)
		texture:SetHeight(height)
	elseif mode == 'CROP' then
		local targetAspect = width / height
		if aspect > targetAspect then
			local fraction = targetAspect / aspect
			l = (1 - fraction) * Bound(config.imagePanX, 0.5, 0, 1)
			r = l + fraction
		else
			local fraction = aspect / targetAspect
			t = (1 - fraction) * Bound(config.imagePanY, 0.5, 0, 1)
			b = t + fraction
		end
	end
	if type(texture.SetTexCoord) == 'function' then
		texture:SetTexCoord(l, r, t, b)
	end
	return width, height
end

local white, clear
local function FadeEdge(entry, layer, sublevel, side, opacity, size, r, g, b)
	local fade = entry.fades and entry.fades[side]
	if opacity == 0 then
		if fade then fade:Hide() end
		return
	end

	local horizontal = side == 'LEFT' or side == 'RIGHT'
	if not fade then
		entry.fades = entry.fades or {}
		fade = Texture(entry.target, layer, sublevel)
		entry.fades[side] = fade
		-- Anchor to the painted area, including letterboxing and custom offsets.
		local first = horizontal and 'TOP' .. side or side .. 'LEFT'
		local last = horizontal and 'BOTTOM' .. side or side .. 'RIGHT'
		fade:Point(first, entry.background, first)
		fade:Point(last, entry.background, last)
		if not white then
			white, clear = CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 0)
		end
		local reverse = side == 'RIGHT' or side == 'TOP'
		fade:SetGradient(horizontal and 'HORIZONTAL' or 'VERTICAL', reverse and clear or white, reverse and white or clear)
	end
	fade:SetColorTexture(r, g, b)
	-- The span is a fraction of the measured texture, already in frame units.
	if horizontal then
		fade:SetWidth(size)
	else
		fade:SetHeight(size)
	end
	fade:SetAlpha(opacity)
	fade:Show()
end

local function TrimLine(entry, index, whole)
	local line = entry.trim[index]
	if not line then
		line = Texture(entry.target, whole and 'BACKGROUND' or 'OVERLAY', whole and -5 or 0)
		entry.trim[index] = line
	end
	line:ClearAllPoints()
	line:SetColorTexture(1, 1, 1)
	line:Show()
	return line
end

local corners = { 'TOPLEFT', 'TOPRIGHT', 'BOTTOMLEFT', 'BOTTOMRIGHT' }
local function BorderTrim(entry, style, whole, inspect, r, g, b, a)
	if style ~= 'CORNERS' and style ~= 'CLASS' then return end
	entry.trim = entry.trim or {}
	if style == 'CLASS' then
		local class = View:DisplayClass(inspect)
		local color = class and E:ClassColor(class)
		if not color then return end
		local accent = CreateColor(color.r, color.g, color.b, a)
		local endColor = CreateColor(color.r, color.g, color.b, 0)
		-- The accent follows the portrait center, even with the stats pane open.
		for i = 1, 2 do
			local line = TrimLine(entry, i, whole)
			line:Point(i == 1 and 'TOPLEFT' or 'TOPRIGHT', entry.background)
			line:Point(i == 1 and 'TOPRIGHT' or 'TOPLEFT', entry.background, 'TOP')
			line:Height(2)
			line:SetGradient('HORIZONTAL', i == 1 and endColor or accent, i == 1 and accent or endColor)
		end
	else
		local endColor, accent = CreateColor(r, g, b, 0), CreateColor(r, g, b, a)
		for i, point in ipairs(corners) do
			local left, top = i % 2 == 1, i <= 2
			local edge = entry.edges[top and 1 or 2]
			local x, y = left and 4 or -4, top and -4 or 4
			local h = TrimLine(entry, i * 2 - 1, whole)
			h:Point(point, edge, point, x, y)
			h:Size(36, 1)
			h:SetGradient('HORIZONTAL', left and accent or endColor, left and endColor or accent)
			local v = TrimLine(entry, i * 2, whole)
			v:Point(point, edge, point, x, y)
			v:Size(1, 36)
			v:SetGradient('VERTICAL', top and endColor or accent, top and accent or endColor)
		end
	end
end

function View:Render(which, frame)
	local key = Page(which)
	if not key then
		return false, 'invalid-page'
	end
	local page = pages[key]
	local allowed, reason = SNL:GetArmoryElementStatus(which, 'modelStyle')
	if not allowed then
		self:Hide(key)
		return false, reason
	end
	local armory = E.db.snl.armory
	local config = armory[key] and armory[key].modelStyle
	if not config or config.enable ~= true then
		self:Hide(key)
		return false, 'disabled'
	end
	local target, unavailable = self:GetTarget(key, frame)
	if not target then
		self:Hide(key)
		return false, unavailable
	end
	local model = target
	local whole = self:UsesFrame(config.coverage)
	local left, right, top, bottom, width, height, panel = Bounds(which, frame, whole and frame or model, config, model)
	if left == nil then
		self:Hide(key)
		return false, right
	end
	whole = whole or panel ~= nil
	if whole then
		if Query(model, 'IsVisible') ~= true then
			self:Hide(key)
			return false, 'model-unavailable'
		end
		target = frame
		local paper = _G[key == 'character' and 'PaperDollFrame' or 'InspectPaperDollFrame']
		page.hooked = page.hooked or setmetatable({}, { __mode = 'k' })
		if paper and not page.hooked[paper] and type(paper.HookScript) == 'function' then
			page.hooked[paper] = true
			paper:HookScript('OnHide', function()
				if page.entry and (page.entry.target == frame or page.entry.target == paper) then
					HideEntry(page.entry)
				end
				if SNL.ArmoryModelBackdrop then
					SNL.ArmoryModelBackdrop:Sync()
				end
			end)
			paper:HookScript('OnShow', function()
				local current = E.db.snl.armory[key]
				local style = current and current.modelStyle
				if style and style.enable and (self:UsesFrame(style.coverage) or style.coverage == 'EQUIPMENT') and SNL:GetArmoryElementStatus(which, 'modelStyle') and SNL.Armory then
					SNL.Armory:ForUpdateAll()
				end
			end)
		end
	end
	-- Legacy paper dolls already paint stone at BACKGROUND -8. Draw on
	-- that same frame so the stone stays visible around and through the art.
	if panel and panel.paper then
		target = panel.paper
	end
	if not page.entry or page.entry.target ~= target then
		self:Hide(key)
		page.cache = page.cache or setmetatable({}, { __mode = 'k' })
		page.entry = page.cache[target] or { target = target }
		page.cache[target] = page.entry
	end
	local entry = page.entry
	local r, g, b = Palette(key)
	local alpha = Bound(config.alpha, 0.15, 0, 1)
	local fr, fg, fb, fa, br, bg, bb, ba = r, g, b, alpha, r, g, b, 0.4
	local theme = SNL.ArmoryItemLevelView and SNL.ArmoryItemLevelView:GetTheme(key)
	if theme == 'elvui' then
		local color = E.media and E.media.bordercolor
		br, bg, bb, ba = Color(color, br, bg, bb, 1)
	end
	if config.customColors == true then
		fr, fg, fb, fa = Color(config.fillColor, fr, fg, fb, fa)
		br, bg, bb, ba = Color(config.borderColor, br, bg, bb, ba)
	end
	local layer, sublevel = BackgroundLayer(key, model)
	if whole and layer then
		layer, sublevel = 'BACKGROUND', -7
	end
	if not layer then
		self:Hide(key)
		return false, 'model-background-unavailable'
	end
	local partial
	local hasImage
	if layer then
		if not entry.background then
			entry.background = Texture(target, layer, sublevel)
		end
		-- The canonical overlay may have moved layers after an external skin update.
		entry.background:SetDrawLayer(layer, sublevel)
		Anchor(entry.background, target, left, right, top, bottom)
		local image = Image(config, key == 'inspect' and frame)
		if image == false then
			if type(entry.background.SetTexCoord) == 'function' then
				entry.background:SetTexCoord(0, 1, 0, 1)
			end
			if type(entry.background.SetVertexColor) == 'function' then
				entry.background:SetVertexColor(1, 1, 1, 1)
			end
			entry.background:SetColorTexture(fr, fg, fb, fa)
			entry.background:Show()
		elseif image then
			local applied = entry.background:SetTexture(image)
			if not E:IsSecretValue(applied) and applied ~= false then
				entry.background:SetVertexColor(1, 1, 1, Bound(config.imageAlpha, 0.85, 0, 1))
				width, height = FitImage(entry.background, target, config, left, right, top, bottom, width, height)
				hasImage = true
				entry.background:Show()
			else
				entry.background:Hide()
				partial = 'model-texture-unavailable'
			end
		else
			entry.background:Hide()
			partial = 'model-texture-unavailable'
		end
	elseif entry.background then
		entry.background:Hide()
	end
	-- Placement changes only the artwork. Keep a separate full-panel backing
	-- beneath it so padding, offsets and custom bounds never punch panel holes.
	local painted = config.coverage == 'PAPERDOLL' and config.customColors and hasImage
	if panel and (painted or not panel.paper) and layer and not partial then
		entry.backing = entry.backing or Texture(target, 'BACKGROUND', -8)
		local backing = entry.backing
		Anchor(backing, target, panel.left, panel.right, panel.top, panel.bottom)
		backing:SetTexCoord(0, 1, 0, 1)
		backing:SetVertexColor(1, 1, 1, 1)
		backing:SetColorTexture(0, 0, 0, 1)
		if painted then
			backing:SetColorTexture(fr, fg, fb, fa)
		elseif theme == 'elvui' then
			local owner = frame.backdrop or frame
			local color = E.media and E.media.backdropfadecolor
			if owner.GetBackdropColor then
				local r, g, b, a = owner:GetBackdropColor()
				color = { r = r, g = g, b = b, a = a }
			end
			-- Replace the skin fill we hide, retaining its color and opacity.
			-- An opaque black replacement changes every translucent style and
			-- leaves a black header when artwork covers only the body.
			backing:SetColorTexture(Color(color, 0, 0, 0, 0.45))
		end
		local source = frame.Bg or _G[key == 'character' and 'CharacterFrameBg' or 'InspectFrameBg']
		-- Skins strip or replace native atlas textures. Copying their file alone
		-- loses the atlas crop and can paint unrelated strips across the panel.
		if not painted and theme ~= 'elvui' and not E:IsSecretValue(source) and source and Query(source, 'GetParent') == frame and Query(source, 'IsForbidden') == false then
			local file = Query(source, 'GetTexture')
			if not E:IsSecretValue(file) and (type(file) == 'number' or type(file) == 'string') then
				local applied = backing:SetTexture(file)
				if not E:IsSecretValue(applied) and applied ~= false then
					backing:SetVertexColor(1, 1, 1, 1)
					if source.GetTexCoord then
						local coords = { source:GetTexCoord() }
						local public = true
						for _, value in ipairs(coords) do
							if E:IsSecretValue(value) or type(value) ~= 'number' then public = false; break end
						end
						if public and (#coords == 4 or #coords == 8) then backing:SetTexCoord(unpack(coords)) end
					end
				else
					backing:SetColorTexture(0, 0, 0, 1)
				end
			end
		end
		backing:Show()
	elseif entry.backing then
		entry.backing:Hide()
	end
	HideTrim(entry)
	if config.border == true and not partial then
		local left, right, top, bottom = left, right, top, bottom
		if not entry.edges then
			entry.edges = {}
			for index = 1, 4 do
				entry.edges[index] = Texture(target, whole and 'BACKGROUND' or 'OVERLAY', whole and -5 or 0)
			end
		end
		local thickness = Bound(config.thickness, 1, 1, 8)
		if config.coverage == 'PAPERDOLL' then
			-- Frame the entire sheet. Separate the two backgrounds with one rule.
			if right > panel.right then
				local divider = entry.divider or Texture(target, 'BACKGROUND', -5)
				entry.divider = divider
				divider:ClearAllPoints()
				divider:SetPoint('TOPRIGHT', target, 'TOPRIGHT', -right, -top)
				divider:SetPoint('BOTTOMRIGHT', target, 'BOTTOMRIGHT', -right, bottom)
				divider:Width(1)
				divider:SetColorTexture(br, bg, bb, ba)
				divider:Show()
			end
			left, right, top, bottom = panel.left, panel.right, panel.top, panel.bottom
		end
		for index, edge in ipairs(entry.edges) do
			edge:ClearAllPoints()
			if index == 1 then
				edge:SetPoint('TOPLEFT', target, 'TOPLEFT', left, -top)
				edge:SetPoint('TOPRIGHT', target, 'TOPRIGHT', -right, -top)
				edge:Height(thickness)
			elseif index == 2 then
				edge:SetPoint('BOTTOMLEFT', target, 'BOTTOMLEFT', left, bottom)
				edge:SetPoint('BOTTOMRIGHT', target, 'BOTTOMRIGHT', -right, bottom)
				edge:Height(thickness)
			elseif index == 3 then
				edge:SetPoint('TOPLEFT', target, 'TOPLEFT', left, -top)
				edge:SetPoint('BOTTOMLEFT', target, 'BOTTOMLEFT', left, bottom)
				edge:Width(thickness)
			else
				edge:SetPoint('TOPRIGHT', target, 'TOPRIGHT', -right, -top)
				edge:SetPoint('BOTTOMRIGHT', target, 'BOTTOMRIGHT', -right, bottom)
				edge:Width(thickness)
			end
			edge:SetColorTexture(br, bg, bb, ba)
			edge:Show()
		end
		BorderTrim(entry, config.borderStyle, whole, key == 'inspect' and frame, br, bg, bb, ba)
	elseif entry.edges then
		for _, edge in ipairs(entry.edges) do
			edge:Hide()
		end
	end
	local dim = Bound(config.imageDim, 0.25, 0, 1)
	if hasImage and dim > 0 then
		entry.shade = entry.shade or Texture(target, layer, whole and -6 or sublevel)
		entry.shade:SetDrawLayer(layer, whole and -6 or sublevel)
		Anchor(entry.shade, target, left, right, top, bottom)
		entry.shade:SetColorTexture(0, 0, 0, dim)
		entry.shade:Show()
	elseif entry.shade then
		entry.shade:Hide()
	end
	if partial then
		HideFades(entry)
		return false, partial
	end
	local span = Bound(config.edgeWidth, 0.3, 0.01, 0.5)
	local sides = Bound(config.edgeSides, 0, 0, 1)
	local level = whole and -6 or sublevel
	if not painted then fr, fg, fb = 0, 0, 0 end
	FadeEdge(entry, layer, level, 'LEFT', sides, width * span, fr, fg, fb)
	FadeEdge(entry, layer, level, 'RIGHT', sides, width * span, fr, fg, fb)
	FadeEdge(entry, layer, level, 'TOP', Bound(config.edgeTop, 0, 0, 1), height * span, fr, fg, fb)
	FadeEdge(entry, layer, level, 'BOTTOM', Bound(config.edgeBottom, 0, 0, 1), height * span, fr, fg, fb)
	return true
end
