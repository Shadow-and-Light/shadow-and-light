local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver

S.MaxAFKPanels = 16
S.MaxAFKGraphics = 64

function S:GetAFKElements(kind)
	local values, count = {}, 0
	local limit = kind == 'panels' and self.MaxAFKPanels or self.MaxAFKGraphics
	for index = 1, limit do
		local entry = E.db.snl.afk[kind][index]
		if entry and not entry.deleted then
			values[index] = entry.name and entry.name ~= '' and entry.name or (kind == 'panels' and L['SNL_AFK_PANEL'] or L['SNL_AFK_SLOT']):format(index)
			count = count + 1
		end
	end
	return values, count
end

function S:AddAFKElement(kind)
	local limit = kind == 'panels' and self.MaxAFKPanels or self.MaxAFKGraphics
	local entries = E.db.snl.afk[kind]
	for index = 1, limit do
		if not entries[index] or entries[index].deleted then
			local entry = CopyTable(P.snl.afk[kind][1])
			entry.name = (kind == 'panels' and L['SNL_AFK_PANEL'] or L['SNL_AFK_SLOT']):format(index)
			entry.point, entry.relativePoint = 'CENTER', 'CENTER'
			entry.xOffset, entry.yOffset = 0, 0
			if kind == 'panels' then
				entry.fullWidth, entry.fullHeight = false, false
				entry.width, entry.height = 320, 480
				entry.slide = 'LEFT'
			else
				entry.kind, entry.parent, entry.path = 'custom', 0, ''
			end
			entries[index] = entry
			self:ForUpdateAll()
			return index
		end
	end
end

function S:RemoveAFKElement(kind, index)
	local entry = E.db.snl.afk[kind][index]
	if not entry or entry.deleted then
		return
	end
	entry.deleted, entry.enable = true, false
	if kind == 'panels' then
		for _, graphic in pairs(E.db.snl.afk.graphics) do
			if graphic.parent == index then
				graphic.parent = 0
			end
		end
		for _, key in ipairs({ 'name', 'realm', 'guild', 'rank', 'title' }) do
			local entry = E.db.snl.afk.identity[key]
			if entry.parent == index then
				entry.parent = 0
			end
		end
		if E.db.snl.afk.model.parent == index then
			E.db.snl.afk.model.parent = 0
		end
		for _, config in pairs(E.db.snl.afk.text) do
			if config.parent == index then
				config.parent = 0
			end
		end
	end
	self:ForUpdateAll()
end

function S:GetAFKParents()
	local values = self:GetAFKElements('panels')
	values[0] = L['SNL_AFK_SCREEN']
	return values
end

-- Register bundled backgrounds in the same picker as other SharedMedia assets.
E.Libs.LSM:Register('background', 'S&L Solid', [[Interface\Buttons\WHITE8x8]])
E.Libs.LSM:Register('background', 'S&L Blizzard Dialog', [[Interface\DialogFrame\UI-DialogBox-Background]])
E.Libs.LSM:Register('background', 'S&L Blizzard Tooltip', [[Interface\Tooltips\UI-Tooltip-Background]])
E.Libs.LSM:Register('background', 'S&L Circuit', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\AFK\Themes\Circuit.tga]])
E.Libs.LSM:Register('background', 'S&L Astral', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\AFK\Themes\Astral.tga]])
E.Libs.LSM:Register('background', 'S&L Linen', [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\AFK\Themes\Linen.tga]])

function S:PrepareAFKAppearance(appearance)
	-- Extra user-created records have no fixed numeric AceDB default entry.
	-- Supply new appearance fields there without replacing their custom values.
	for key, value in pairs(P.snl.afk.text.clock.backdrop) do
		if key ~= 'alpha' and appearance[key] == nil then
			appearance[key] = type(value) == 'table' and CopyTable(value) or value
		end
	end
	return appearance
end

function S:SetAFKBorderStyle(appearance, style)
	local values = { PIXEL = { 1, 0 }, DIALOG = { 24, 6 }, TOOLTIP = { 16, 3 }, NONE = { 1, 0 } }
	local selected = values[style]
	if not selected then
		return
	end
	appearance.borderStyle, appearance.borderSize, appearance.backgroundInset = style, selected[1], selected[2]
end

function S:StyleAFKFrame(frame, appearance, alpha)
	self:PrepareAFKAppearance(appearance)
	local edge, size
	if appearance.borderStyle == 'PIXEL' then
		edge, size = E.media.blankTex, E.mult * appearance.borderSize
	elseif appearance.borderStyle == 'DIALOG' then
		edge, size = [[Interface\DialogFrame\UI-DialogBox-Border]], E:Scale(appearance.borderSize)
	elseif appearance.borderStyle == 'TOOLTIP' then
		edge, size = [[Interface\Tooltips\UI-Tooltip-Border]], E:Scale(appearance.borderSize)
	end
	local inset = E:Scale(appearance.backgroundInset)
	frame:SetBackdrop({
		bgFile = E.Libs.LSM:Fetch('background', appearance.background),
		edgeFile = edge,
		edgeSize = size,
		tile = appearance.backgroundTile,
		tileSize = appearance.tileSize,
		insets = { left = inset, right = inset, top = inset, bottom = inset },
	})
	local opacity = alpha or 1
	if appearance.useTheme then
		local bg, border = E.media.backdropfadecolor, E.media.bordercolor
		frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] * appearance.backgroundAlpha * opacity)
		frame:SetBackdropBorderColor(border[1], border[2], border[3], appearance.borderAlpha * opacity)
	else
		local bg, border = appearance.color, appearance.borderColor
		frame:SetBackdropColor(bg.r, bg.g, bg.b, bg.a * appearance.backgroundAlpha * opacity)
		frame:SetBackdropBorderColor(border.r, border.g, border.b, border.a * appearance.borderAlpha * opacity)
	end
end

function S:ApplyAFKPreset(name)
	local profile = self:BuildAFKPreset(name)
	if not profile then
		return false
	end
	profile.enable = E.db.snl.afk.enable
	E.db.snl.afk = profile
	self:ForUpdateAll()
	return true
end
