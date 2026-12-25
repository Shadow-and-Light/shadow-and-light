local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local IsRangedSlotShown = C_PaperDollInfo and C_PaperDollInfo.IsRangedSlotShown
local Layout = {}
SNL.ArmorySlotLayout = Layout

-- White vertex color preserves the painted colors of these textures.
local fullStrip = { left = 0, right = 1, top = 0, bottom = 1, aspect = 4 }
Layout.DecorationTextures = {
	INSETPANEL = { 'Inset Panel', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\InsetPanel]], fullStrip },
	DIAGONALFADE = { 'Diagonal Fade', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\DiagonalFade]], fullStrip },
	SEGMENTS = { 'Segments', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Segments]], fullStrip },
	SLATE = { 'Slate', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Slate]], fullStrip },
	EDGELINE = { 'Edge Line', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\EdgeLine]], fullStrip },
	GRADIENT = { 'Gradient', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Gradient]], fullStrip },
	GRADIENTVERTICAL = { 'Vertical Gradient', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Gradient]], { left = 0, right = 1, top = 0, bottom = 1, aspect = 0.25000000 } },
	DRAGON = { 'Ohi Dragon', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\StatusBars\OhiDragon]], fullStrip },
	DRAGON2 = { 'Ohi Dragon 2', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\StatusBars\OhiDragon02]], fullStrip },
	TRIBAL = { 'Ohi Tribal', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\StatusBars\OhiTribal04]], fullStrip },
	METAL = { 'Ohi Metal Sheet', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\StatusBars\OhiMetalSheet]], fullStrip },
	GILDEDFADE = { 'Gilded Fade', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\GildedFade]], fullStrip },
	SILVERTHREAD = { 'Silver Thread', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\SilverThread]], fullStrip },
	STARLIGHT = { 'Starlight', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Starlight]], fullStrip },
	SUNSPIRE = { 'Sunspire', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Sunspire]], fullStrip },
	GILTEDGE = { 'Gilt Edge', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\GiltEdge]], fullStrip },
	ROYALSILK = { 'Royal Silk', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\RoyalSilk]], { left = 0.00000000, right = 0.98046875, top = 0.04687500, bottom = 0.90625000, aspect = 4.56363636 } },
	RUNEFORGED = { 'Runeforged', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Runeforged]], { left = 0.00000000, right = 0.98242188, top = 0.10937500, bottom = 0.89843750, aspect = 4.98019802 } },
	STARFALL = { 'Starfall', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Starfall]], fullStrip },
	LAUREL = { 'Laurel', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Laurel]], fullStrip },
	MOONCREST = { 'Mooncrest', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Mooncrest]], fullStrip },
	CHEVRON = { 'Chevron', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Chevron]], fullStrip },
}
Layout.LeftSlots = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [9] = true, [15] = true }
Layout.Edges = {
	LEFT = { 'TOPRIGHT', 'TOPLEFT', 'BOTTOMRIGHT', 'BOTTOMLEFT', -1, 0, 'VERTICAL' },
	RIGHT = { 'TOPLEFT', 'TOPRIGHT', 'BOTTOMLEFT', 'BOTTOMRIGHT', 1, 0, 'VERTICAL' },
	TOP = { 'BOTTOMLEFT', 'TOPLEFT', 'BOTTOMRIGHT', 'TOPRIGHT', 0, 1, 'HORIZONTAL' },
	BOTTOM = { 'TOPLEFT', 'BOTTOMLEFT', 'TOPRIGHT', 'BOTTOMRIGHT', 0, -1, 'HORIZONTAL' },
}
Layout.Points = { TOP = true, BOTTOM = true, LEFT = true, RIGHT = true, CENTER = true, TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
Layout.OppositePoints = {
	LEFT = 'RIGHT',
	RIGHT = 'LEFT',
	TOPLEFT = 'TOPRIGHT',
	TOPRIGHT = 'TOPLEFT',
	BOTTOMLEFT = 'BOTTOMRIGHT',
	BOTTOMRIGHT = 'BOTTOMLEFT',
}
function Layout:Public(value)
	return not E:IsSecretValue(value)
end
function Layout:Number(value, fallback, minimum, maximum)
	return self:Public(value) and type(value) == 'number' and value == value and value >= minimum and value <= maximum and value or fallback
end
local function Table(value)
	return Layout:Public(value) and type(value) == 'table' and value
end
local function Text(value)
	return Layout:Public(value) and type(value) == 'string' and value ~= '' and value or nil
end

local fontStyles = {
	NONE = '',
	OUTLINE = 'OUTLINE',
	THICKOUTLINE = 'THICKOUTLINE',
	SHADOW = 'SHADOW',
	SHADOWOUTLINE = 'SHADOWOUTLINE',
	SHADOWTHICKOUTLINE = 'SHADOWTHICKOUTLINE',
	MONOCHROME = 'MONOCHROME',
	MONOCHROMEOUTLINE = 'MONOCHROMEOUTLINE',
	MONOCHROMETHICKOUTLINE = 'MONOCHROMETHICKOUTLINE',
}

function Layout:ApplyTextRotation(label, degrees, mirrored)
	if type(label.SetRotation) == 'function' then
		local angle = self:Number(degrees, 0, -180, 180)
		local radians = math.rad(mirrored and -angle or angle)
		label:SetRotation(radians)
		return radians
	end
	return 0
end

function Layout:TextFont(config)
	local name = Text(config.font)
	return name and name ~= 'THEME' and name or 'PT Sans Narrow'
end

function Layout:TextOutline(config)
	local style = self:Public(config.fontStyle) and config.fontStyle
	if style == '' then
		return 'NONE'
	end
	return fontStyles[style] and style or 'OUTLINE'
end

-- Only socket placeholders follow the frame skin.
function Layout:ApplyTextFont(label, config, size, theme)
	local useTemplate = not theme or theme == 'elvui'
	local font = E.media and E.media.normFont
	local flags = 'OUTLINE'
	local name = useTemplate and self:TextFont(config) or Text(config.font)
	local style = useTemplate and self:TextOutline(config) or Text(config.fontStyle)
	if not useTemplate then
		font, flags = _G.STANDARD_TEXT_FONT or font, ''
		local native = _G.GameFontNormalSmall
		if native and type(native.GetFont) == 'function' then
			local path, _, outline = native:GetFont()
			if Text(path) then
				font, flags = path, Text(outline) or ''
			end
		end
	end
	flags = fontStyles[style] or flags
	local media = E.LSM or (E.Libs and E.Libs.LSM)
	local path
	if name and name ~= 'THEME' and media and type(media.Fetch) == 'function' then
		local ok, file = pcall(media.Fetch, media, 'font', name, true)
		path = ok and Text(file)
	end
	-- FontTemplate resolves a media name. Blizzard's SetFont takes the file path.
	if useTemplate and type(label.FontTemplate) == 'function' then
		label:FontTemplate(path and name or nil, size, flags)
	elseif path or font then
		local shadow = flags:sub(1, 6) == 'SHADOW'
		local outline = shadow and flags:sub(7) or flags
		label:SetFont(path or font, size, outline)
		if not theme and E.SetFontShadow then
			E:SetFontShadow(label, outline, shadow)
		end
	end
end

function Layout:QualityColor(slot)
	if not Table(slot) or Text(slot.state) ~= 'ready' then
		return
	end
	local quality = self:Number(slot.quality, nil, 0, 64)
	if not quality or quality ~= math.floor(quality) then
		return
	end
	local colors = E.QualityColors or _G.ITEM_QUALITY_COLORS
	local color = colors and Table(colors[quality])
	if color then
		local r, g, b = self:Number(color.r, nil, 0, 1), self:Number(color.g, nil, 0, 1), self:Number(color.b, nil, 0, 1)
		if r and g and b then
			return r, g, b
		end
	end
end

function Layout:ItemLevelColor(config, slot)
	if slot and Text(config.colorType) == 'QUALITY' then
		local r, g, b = self:QualityColor(slot)
		if r then
			return r, g, b
		end
	end
	local color = Table(config.color)
	if not color then
		return 1, 1, 1
	end
	return self:Number(color.r, 1, 0, 1), self:Number(color.g, 1, 0, 1), self:Number(color.b, 1, 0, 1)
end

function Layout:AnchorValues(weapon)
	local values = { TOP = L['Top'], BOTTOM = L['Bottom'], LEFT = L['Left'], RIGHT = L['Right'] }
	if not weapon then
		values.INSIDE = L["SNL_ARMORY_EDGE_INSIDE"]
		values.OUTSIDE = L["SNL_ARMORY_EDGE_OUTSIDE"]
	end
	return values
end

-- Item levels, gem sockets and quality accents each have one side row and three weapon tabs.
function Layout:SlotPlacement(config, slotID, create)
	config = Table(config) or {}
	local parent, key = config, 'sideSlots'
	if self:Number(slotID, nil, 16, 18) then
		parent, key = Table(config.weapons) or {}, slotID
		if create then
			config.weapons = parent
		end
	end

	local slot = Table(parent[key])
	if not slot and create then
		slot = {}
		parent[key] = slot
	end
	return slot or {}
end

-- Attach the region to the slot edge facing the model.
function Layout:AnchorInner(region, button, slotID, anchor, x, y, mirrorX)
	local left = self.LeftSlots[slotID]
	local from, to = left and 'LEFT' or 'RIGHT', left and 'RIGHT' or 'LEFT'
	local edge = anchor == 'TOP' and 'TOP' or anchor == 'BOTTOM' and 'BOTTOM' or ''
	region:Point(edge .. from, button, edge .. to, (left or mirrorX == false) and x or -x, y)
	return from
end

function Layout:AnchorInnerText(label, button, slotID, anchor, x, y, mirrorX)
	local justify = self:AnchorInner(label, button, slotID, anchor, x, y, mirrorX)
	label:SetJustifyH(justify)
end

-- Ammo extends the ranged slot visually. Blizzard decides when the button is visible.
function Layout:AmmoSlot(ranged)
	if not ranged then return end
	local ammo
	if ranged == _G.CharacterRangedSlot then
		ammo = _G.CharacterAmmoSlot
	elseif ranged == _G.InspectRangedSlot then
		ammo = _G.InspectAmmoSlot
	end
	if not ammo or ammo:IsForbidden() or not ammo:IsVisible() then return end
	-- Leave a button moved out of the weapon row by another addon alone.
	local point, relative, edge = ammo:GetPoint()
	if point == 'LEFT' and relative == ranged and edge == 'RIGHT' then return ammo end
end

-- Mists still creates the old ranged button, then hides it on both paper dolls.
function Layout:HasRangedSlot()
	if IsRangedSlotShown then return IsRangedSlotShown() end
	return not (E.Retail or E.Mists)
end

-- Only the outer weapons have room for a horizontal label.
function Layout:WeaponOuterEdge(slotID)
	if slotID == 16 then
		return 'LEFT'
	elseif slotID == 18 or (slotID == 17 and not self:HasRangedSlot()) then
		return 'RIGHT'
	end
end

function Layout:Resolve(slotID, anchor)
	slotID = self:Number(slotID, 0, 0, 19)
	if not self:Public(anchor) or type(anchor) ~= 'string' then
		anchor = 'OUTSIDE'
	end
	if anchor == 'INSIDE' or anchor == 'OUTSIDE' then
		if slotID >= 16 then
			anchor = anchor == 'INSIDE' and 'TOP' or 'BOTTOM'
		else
			local inside = anchor == 'INSIDE'
			local left = self.LeftSlots[slotID]
			anchor = (inside and left or not inside and not left) and 'RIGHT' or 'LEFT'
		end
	end
	return self.Edges[anchor] and anchor or 'LEFT'
end

function Layout:MirrorX(anchor, setting)
	if self:Public(setting) and type(setting) == 'boolean' then
		return setting
	end
	-- Relative edges mirror by default. Absolute points use screen coordinates.
	return anchor == 'INSIDE' or anchor == 'OUTSIDE' or anchor == 'INNER_TOP' or anchor == 'INNER_CENTER' or anchor == 'INNER_BOTTOM'
end

function Layout:OffsetX(slotID, x, anchor, setting)
	slotID = self:Number(slotID, 0, 0, 19)
	if slotID > 0 and slotID < 16 and not self.LeftSlots[slotID] and self:MirrorX(anchor, setting) then
		return -x
	end
	return x
end

function Layout:Apply(region, button, slotID, config, defaults)
	config = Table(config) or {}
	defaults = defaults or {}
	local requested = self:Public(config.anchor) and config.anchor or defaults.anchor or 'OUTSIDE'
	local edge = self:Resolve(slotID, requested)
	local spec = self.Edges[edge]
	local thickness = self:Number(config.thickness, defaults.thickness or 2, 1, 42)
	local gap = defaults.offsetsOnly and 0 or self:Number(config.gap, defaults.gap or 2, -20, 20)
	local x = self:OffsetX(slotID, self:Number(config.xOffset, 0, -300, 300), requested, config.mirrorX)
	local y = self:Number(config.yOffset, 0, -300, 300)
	local length = self:Number(config.length, 0, 0, 160)
	x, y = x + spec[5] * gap, y + spec[6] * gap
	region:ClearAllPoints()
	if length > 0 then
		region:Point(({ LEFT = 'RIGHT', RIGHT = 'LEFT', TOP = 'BOTTOM', BOTTOM = 'TOP' })[edge], button, edge, x, y)
		region:Size(spec[7] == 'HORIZONTAL' and length or thickness, spec[7] == 'HORIZONTAL' and thickness or length)
	else
		region:Point(spec[1], button, spec[2], x, y)
		region:Point(spec[3], button, spec[4], x, y)
		if spec[7] == 'HORIZONTAL' then
			region:Height(thickness)
		else
			region:Width(thickness)
		end
	end
	return spec[7], edge
end
local defaults = { bad = { 1, 0.2, 0.2 }, neutral = { 1, 0.82, 0 }, good = { 0.2, 1, 0.2 } }
local function GradientColor(layout, colors, name)
	local value = Table(colors[name]) or {}
	local fallback = defaults[name]
	return { layout:Number(value.r, fallback[1], 0, 1), layout:Number(value.g, fallback[2], 0, 1), layout:Number(value.b, fallback[3], 0, 1) }
end

function Layout:Gradient(percent, colors)
	colors = Table(colors) or {}

	local ratio = self:Number(percent, 0, 0, 100) / 50
	local first, second = GradientColor(self, colors, ratio <= 1 and 'bad' or 'neutral'), GradientColor(self, colors, ratio <= 1 and 'neutral' or 'good')
	if ratio > 1 then
		ratio = ratio - 1
	end
	return first[1] + (second[1] - first[1]) * ratio, first[2] + (second[2] - first[2]) * ratio, first[3] + (second[3] - first[3]) * ratio
end
function Layout:DurabilityText(fact, config)
	if not Table(fact) then
		return
	end
	config = Table(config) or {}
	local percent = self:Number(fact.percent, nil, 0, 100)
	if not percent then
		return
	end
	local decimals = math.floor(self:Number(config.decimals, 0, 0, 2))
	local ratio = string.format('%.' .. decimals .. 'f%%', percent)
	local format = self:Public(config.format) and config.format
	if format == nil or format == 'PERCENT' then
		return ratio
	end
	local current = self:Number(fact.current, nil, 0, 2147483647)
	local maximum = self:Number(fact.max, nil, 1, 2147483647)
	if not current or not maximum or current > maximum or current ~= math.floor(current) or maximum ~= math.floor(maximum) then
		return
	end
	local counts = string.format('%d / %d', current, maximum)
	if format == 'CURRENT' then
		return string.format('%d', current)
	elseif format == 'CURRENT_MAX' then
		return counts
	elseif format == 'CURRENT_MAX_PERCENT' then
		return counts .. ' (' .. ratio .. ')'
	elseif format == 'PERCENT_CURRENT_MAX' then
		return ratio .. ' (' .. counts .. ')'
	end
	return ratio
end
