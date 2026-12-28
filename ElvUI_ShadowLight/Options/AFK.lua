local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local S = SNL.Screensaver
local selectedPanel, selectedGraphic = 1, 1
local customPresetName, selectedCustomPreset = '', nil

local function Selection(kind, index)
	local entries = E.db.snl.afk[kind]
	if index and entries[index] and not entries[index].deleted then return entries[index], index end
	local limit = kind == 'panels' and S.MaxAFKPanels or S.MaxAFKGraphics
	for id = 1, limit do
		if entries[id] and not entries[id].deleted then return entries[id], id end
	end
end

local function configTable()
	if not SNL.initialized then return end

	local points = { TOPLEFT = L['Top Left'], TOP = L['Top'], TOPRIGHT = L['Top Right'], LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'], BOTTOMLEFT = L['Bottom Left'], BOTTOM = L['Bottom'], BOTTOMRIGHT = L['Bottom Right'] }

	local function Disabled() return not E.db.snl.afk.enable end
	local function GetOption(info) return E.db.snl.afk[info[#info]] end
	local function SetOption(info, value)
		E.db.snl.afk[info[#info]] = value
		S:ForUpdateAll()
	end
	local function GetColor(info)
		local c, d = E.db.snl.afk[info[#info]], P.snl.afk[info[#info]]
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end
	local function SetColor(info, r, g, b, a)
		local color = E.db.snl.afk[info[#info]]
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end

	E.Options.args.snl.args.modules.args.afk = ACH:Group(L['AFK Mode'], nil, 1, 'tab')
	E.Options.args.snl.args.modules.args.afk.args.requiresCore = ACH:Description(L['SNL_AFK_CORE_REQUIRED'], 2, nil, nil, nil, nil, nil, nil, function() return E.db.general.afk end)
	E.Options.args.snl.args.modules.args.afk.args.enableCore = ACH:Execute(L['SNL_AFK_ENABLE_CORE'], nil, 3, function()
		E.db.general.afk = true
		E.AFK:Toggle()
		S:ForUpdateAll()
	end, nil, nil, nil, nil, nil, nil, function() return E.db.general.afk end)
	E.Options.args.snl.args.modules.args.afk.args.enable = ACH:Toggle(L['Enable'], nil, 4, nil, nil, nil, GetOption, SetOption)
	E.Options.args.snl.args.modules.args.afk.args.general = ACH:Group(L['General'], nil, 5, nil, GetOption, SetOption, Disabled)
	E.Options.args.snl.args.modules.args.afk.args.general.args.dim = ACH:Range(L['SNL_AFK_DIM'], L['SNL_AFK_DIM_DESC'], 1, { min = 0, max = 0.9, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text = ACH:Group(L["Text"], nil, 5.5, 'tab', nil, nil, Disabled)
	local borders = { PIXEL = L['SNL_AFK_BORDER_PIXEL'], DIALOG = L['SNL_AFK_BORDER_DIALOG'], TOOLTIP = L['SNL_AFK_BORDER_TOOLTIP'], NONE = L['None'] }

	E.Options.args.snl.args.modules.args.afk.args.text.args.clock = ACH:Group(L['SNL_AFK_CLOCK'], nil, 1, 'tab', function(info) return E.db.snl.afk.text.clock[info[#info]] end, function(info, value)
		E.db.snl.afk.text.clock[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.showDate = ACH:Toggle(L['SNL_AFK_SHOW_DATE'], nil, 1.2, nil, nil, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.clock.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.showTime = ACH:Toggle(L['SNL_AFK_SHOW_TIME'], nil, 1.3, nil, nil, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.clock.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.hour24 = ACH:Toggle(L['24-Hour Time'], nil, 1.4, nil, nil, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.clock.enable or not E.db.snl.afk.text.clock.showTime end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.clock.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.clock.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 64, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.style.args.color = ACH:Color(L['Text Color'], nil, 5, true, nil, function()
		local c, d = E.db.snl.afk.text.clock.color, P.snl.afk.text.clock.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.clock.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.sizeRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.width = ACH:Range(L['Width'], nil, 6, { min = 20, max = 1600, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.layout.args.height = ACH:Range(L['Height'], nil, 7, { min = 16, max = 240, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop = ACH:Group(L['SNL_AFK_BACKDROP'], nil, 4, nil, function(info) return E.db.snl.afk.text.clock.backdrop[info[#info]] end, function(info, value)
		local appearance = E.db.snl.afk.text.clock.backdrop
		if info[#info] == 'borderStyle' then S:SetAFKBorderStyle(appearance, value) else appearance[info[#info]] = value end
		S:ForUpdateAll()
	end, function() return Disabled() or not E.db.snl.afk.text.clock.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.alpha = ACH:Range(L['SNL_AFK_CARD_ALPHA'], nil, 1, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.backgroundHeader = ACH:Header(L['SNL_AFK_BACKGROUND_GROUP'], 2)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.background = ACH:SharedMediaBackground(L['SNL_AFK_BACKGROUND_TEXTURE'], nil, 3)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.backgroundAlpha = ACH:Range(L['SNL_AFK_BACKGROUND_OPACITY'], nil, 4, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.backgroundInset = ACH:Range(L['SNL_AFK_BACKGROUND_INSET'], nil, 5, { min = 0, max = 32, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.tileRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.backgroundTile = ACH:Toggle(L['SNL_AFK_BACKGROUND_TILE'], nil, 6)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.tileSize = ACH:Range(L['SNL_AFK_TILE_SIZE'], nil, 7, { min = 8, max = 128, step = 1 }, nil, nil, nil, function() return not E.db.snl.afk.text.clock.backdrop.backgroundTile end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.borderHeader = ACH:Header(L['Border'], 8)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.borderStyle = ACH:Select(L['SNL_AFK_BORDER_STYLE'], L['SNL_AFK_BORDER_STYLE_DESC'], 9, borders)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.borderSize = ACH:Range(L['SNL_AFK_BORDER_SIZE'], nil, 10, { min = 1, max = 32, step = 1 }, nil, nil, nil, function() return E.db.snl.afk.text.clock.backdrop.borderStyle == 'NONE' end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.borderAlpha = ACH:Range(L['SNL_AFK_BORDER_OPACITY'], nil, 11, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.colorsHeader = ACH:Header(L['Colors'], 12)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.useTheme = ACH:Toggle(L['SNL_AFK_THEME_COLORS'], nil, 13)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.colorsRow = ACH:Spacer(13.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.color = ACH:Color(L['Backdrop Color'], nil, 14, true, nil, function()
		local c, d = E.db.snl.afk.text.clock.backdrop.color, P.snl.afk.text.clock.backdrop.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.clock.backdrop.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end, function() return E.db.snl.afk.text.clock.backdrop.useTheme end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.clock.args.backdrop.args.borderColor = ACH:Color(L['Border Color'], nil, 15, true, nil, function()
		local c, d = E.db.snl.afk.text.clock.backdrop.borderColor, P.snl.afk.text.clock.backdrop.borderColor
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.clock.backdrop.borderColor
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end, function() return E.db.snl.afk.text.clock.backdrop.useTheme end)

	E.Options.args.snl.args.modules.args.afk.args.text.args.timer = ACH:Group(L['SNL_AFK_TIMER'], nil, 2, 'tab', function(info) return E.db.snl.afk.text.timer[info[#info]] end, function(info, value)
		E.db.snl.afk.text.timer[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.timer.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.timer.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 64, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.style.args.color = ACH:Color(L['Text Color'], nil, 5, true, nil, function()
		local c, d = E.db.snl.afk.text.timer.color, P.snl.afk.text.timer.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.timer.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.sizeRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.width = ACH:Range(L['Width'], nil, 6, { min = 20, max = 1600, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.layout.args.height = ACH:Range(L['Height'], nil, 7, { min = 16, max = 240, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop = ACH:Group(L['SNL_AFK_BACKDROP'], nil, 4, nil, function(info) return E.db.snl.afk.text.timer.backdrop[info[#info]] end, function(info, value)
		local appearance = E.db.snl.afk.text.timer.backdrop
		if info[#info] == 'borderStyle' then S:SetAFKBorderStyle(appearance, value) else appearance[info[#info]] = value end
		S:ForUpdateAll()
	end, function() return Disabled() or not E.db.snl.afk.text.timer.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.alpha = ACH:Range(L['SNL_AFK_CARD_ALPHA'], nil, 1, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.backgroundHeader = ACH:Header(L['SNL_AFK_BACKGROUND_GROUP'], 2)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.background = ACH:SharedMediaBackground(L['SNL_AFK_BACKGROUND_TEXTURE'], nil, 3)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.backgroundAlpha = ACH:Range(L['SNL_AFK_BACKGROUND_OPACITY'], nil, 4, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.backgroundInset = ACH:Range(L['SNL_AFK_BACKGROUND_INSET'], nil, 5, { min = 0, max = 32, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.tileRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.backgroundTile = ACH:Toggle(L['SNL_AFK_BACKGROUND_TILE'], nil, 6)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.tileSize = ACH:Range(L['SNL_AFK_TILE_SIZE'], nil, 7, { min = 8, max = 128, step = 1 }, nil, nil, nil, function() return not E.db.snl.afk.text.timer.backdrop.backgroundTile end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.borderHeader = ACH:Header(L['Border'], 8)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.borderStyle = ACH:Select(L['SNL_AFK_BORDER_STYLE'], L['SNL_AFK_BORDER_STYLE_DESC'], 9, borders)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.borderSize = ACH:Range(L['SNL_AFK_BORDER_SIZE'], nil, 10, { min = 1, max = 32, step = 1 }, nil, nil, nil, function() return E.db.snl.afk.text.timer.backdrop.borderStyle == 'NONE' end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.borderAlpha = ACH:Range(L['SNL_AFK_BORDER_OPACITY'], nil, 11, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.colorsHeader = ACH:Header(L['Colors'], 12)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.useTheme = ACH:Toggle(L['SNL_AFK_THEME_COLORS'], nil, 13)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.colorsRow = ACH:Spacer(13.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.color = ACH:Color(L['Backdrop Color'], nil, 14, true, nil, function()
		local c, d = E.db.snl.afk.text.timer.backdrop.color, P.snl.afk.text.timer.backdrop.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.timer.backdrop.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end, function() return E.db.snl.afk.text.timer.backdrop.useTheme end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.timer.args.backdrop.args.borderColor = ACH:Color(L['Border Color'], nil, 15, true, nil, function()
		local c, d = E.db.snl.afk.text.timer.backdrop.borderColor, P.snl.afk.text.timer.backdrop.borderColor
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.timer.backdrop.borderColor
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end, function() return E.db.snl.afk.text.timer.backdrop.useTheme end)

	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders = ACH:Group(L['SNL_AFK_REMINDERS'], nil, 3, 'tab', function(info) return E.db.snl.afk.text.reminders[info[#info]] end, function(info, value)
		E.db.snl.afk.text.reminders[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.interval = ACH:Range(L['SNL_AFK_INTERVAL'], nil, 1.5, { min = 5, max = 120, step = 1 }, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.reminders.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.reminders.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.text.reminders.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 64, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.style.args.color = ACH:Color(L['Text Color'], nil, 5, true, nil, function()
		local c, d = E.db.snl.afk.text.reminders.color, P.snl.afk.text.reminders.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.reminders.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.sizeRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.width = ACH:Range(L['Width'], nil, 6, { min = 20, max = 1600, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.layout.args.height = ACH:Range(L['Height'], nil, 7, { min = 16, max = 240, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop = ACH:Group(L['SNL_AFK_BACKDROP'], nil, 4, nil, function(info) return E.db.snl.afk.text.reminders.backdrop[info[#info]] end, function(info, value)
		local appearance = E.db.snl.afk.text.reminders.backdrop
		if info[#info] == 'borderStyle' then S:SetAFKBorderStyle(appearance, value) else appearance[info[#info]] = value end
		S:ForUpdateAll()
	end, function() return Disabled() or not E.db.snl.afk.text.reminders.enable end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.alpha = ACH:Range(L['SNL_AFK_CARD_ALPHA'], nil, 1, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.backgroundHeader = ACH:Header(L['SNL_AFK_BACKGROUND_GROUP'], 2)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.background = ACH:SharedMediaBackground(L['SNL_AFK_BACKGROUND_TEXTURE'], nil, 3)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.backgroundAlpha = ACH:Range(L['SNL_AFK_BACKGROUND_OPACITY'], nil, 4, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.backgroundInset = ACH:Range(L['SNL_AFK_BACKGROUND_INSET'], nil, 5, { min = 0, max = 32, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.tileRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.backgroundTile = ACH:Toggle(L['SNL_AFK_BACKGROUND_TILE'], nil, 6)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.tileSize = ACH:Range(L['SNL_AFK_TILE_SIZE'], nil, 7, { min = 8, max = 128, step = 1 }, nil, nil, nil, function() return not E.db.snl.afk.text.reminders.backdrop.backgroundTile end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.borderHeader = ACH:Header(L['Border'], 8)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.borderStyle = ACH:Select(L['SNL_AFK_BORDER_STYLE'], L['SNL_AFK_BORDER_STYLE_DESC'], 9, borders)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.borderSize = ACH:Range(L['SNL_AFK_BORDER_SIZE'], nil, 10, { min = 1, max = 32, step = 1 }, nil, nil, nil, function() return E.db.snl.afk.text.reminders.backdrop.borderStyle == 'NONE' end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.borderAlpha = ACH:Range(L['SNL_AFK_BORDER_OPACITY'], nil, 11, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.colorsHeader = ACH:Header(L['Colors'], 12)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.useTheme = ACH:Toggle(L['SNL_AFK_THEME_COLORS'], nil, 13)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.colorsRow = ACH:Spacer(13.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.color = ACH:Color(L['Backdrop Color'], nil, 14, true, nil, function()
		local c, d = E.db.snl.afk.text.reminders.backdrop.color, P.snl.afk.text.reminders.backdrop.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.reminders.backdrop.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end, function() return E.db.snl.afk.text.reminders.backdrop.useTheme end)
	E.Options.args.snl.args.modules.args.afk.args.text.args.reminders.args.backdrop.args.borderColor = ACH:Color(L['Border Color'], nil, 15, true, nil, function()
		local c, d = E.db.snl.afk.text.reminders.backdrop.borderColor, P.snl.afk.text.reminders.backdrop.borderColor
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.text.reminders.backdrop.borderColor
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end, function() return E.db.snl.afk.text.reminders.backdrop.useTheme end)

	local function CurrentPanel()
		local panel, id = Selection('panels', selectedPanel)
		selectedPanel = id
		return panel and S:PrepareAFKAppearance(panel)
	end
	local function GetPanel(info)
		local panel = CurrentPanel()
		if panel then return panel[info[#info]] end
	end
	local function SetPanel(info, value)
		local panel = CurrentPanel()
		if not panel then return end
		if info[#info] == 'borderStyle' then S:SetAFKBorderStyle(panel, value) else panel[info[#info]] = value end
		S:ForUpdateAll()
	end
	local function GetPanelColor(info)
		local panel = CurrentPanel()
		local key = info[#info]
		local defaults = P.snl.afk.panels
		local d = (defaults[selectedPanel] or defaults[1])[key]
		local c = panel and panel[key] or d
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end
	local function SetPanelColor(info, r, g, b, a)
		local panel = CurrentPanel()
		if not panel then return end
		local color = panel[info[#info]]
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end

	E.Options.args.snl.args.modules.args.afk.args.panels = ACH:Group(L['Panels'], nil, 6, 'tab', GetPanel, SetPanel, Disabled)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.editorRow = ACH:Spacer(6.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.toolbarRow = ACH:Spacer(4.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.description = ACH:Description(L['SNL_AFK_PANELS_DESC'], 1)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.select = ACH:Select(L['SNL_AFK_PANEL_SELECT'], nil, 2, function() return S:GetAFKElements('panels') end, nil, nil, function()
		CurrentPanel()
		return selectedPanel
	end, function(_, value) selectedPanel = value end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.add = ACH:Execute(L['Add'], nil, 3, function() selectedPanel = S:AddAFKElement('panels') end, nil, nil, nil, nil, nil, function()
		local _, count = S:GetAFKElements('panels')
		return count >= S.MaxAFKPanels
	end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.remove = ACH:Execute(L['Delete'], nil, 4, function()
		if CurrentPanel() then S:RemoveAFKElement('panels', selectedPanel) end
		selectedPanel = nil
	end, nil, L['SNL_AFK_PANEL_DELETE'], nil, nil, nil, function() return not CurrentPanel() end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.name = ACH:Input(L['Name'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.name.hidden = function() return not CurrentPanel() end
	E.Options.args.snl.args.modules.args.afk.args.panels.args.enable = ACH:Toggle(L['Enable'], nil, 6)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.enable.hidden = function() return not CurrentPanel() end
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout = ACH:Group(L["Layout"], nil, 7, nil, nil, nil, nil, function() return not CurrentPanel() end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.offsetRow = ACH:Spacer(7.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.anchorRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.sizeRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.preset = ACH:Select(L['SNL_AFK_PANEL_PRESET'], nil, 1, { TOP = L['Top'], BOTTOM = L['Bottom'], LEFT = L['Left'], RIGHT = L['Right'], CENTER = L['Center'], CUSTOM = L['Custom'] }, nil, nil, function()
		local panel = CurrentPanel()
		if not panel then return end
		return panel.point == panel.relativePoint and (panel.point == 'TOP' or panel.point == 'BOTTOM' or panel.point == 'LEFT' or panel.point == 'RIGHT' or panel.point == 'CENTER') and panel.point or 'CUSTOM'
	end, function(_, value)
		if value == 'CUSTOM' then return end
		local panel = CurrentPanel()
		if not panel then return end
		panel.point, panel.relativePoint = value, value
		panel.xOffset, panel.yOffset = 0, 0
		panel.fullWidth = value == 'TOP' or value == 'BOTTOM'
		panel.fullHeight = value == 'LEFT' or value == 'RIGHT'
		panel.width, panel.height = panel.fullHeight and 240 or 400, panel.fullWidth and 160 or 480
		panel.slide = value == 'CENTER' and 'LEFT' or value
		panel.accentEdge = value == 'TOP' and 'BOTTOM' or value == 'LEFT' and 'RIGHT' or value == 'RIGHT' and 'LEFT' or 'TOP'
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.fullWidth = ACH:Toggle(L['SNL_AFK_FULL_WIDTH'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.fullHeight = ACH:Toggle(L['SNL_AFK_FULL_HEIGHT'], nil, 3)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.width = ACH:Range(L['Width'], nil, 4, { min = 32, max = 2000, step = 1 }, nil, nil, nil, function() local panel = CurrentPanel(); return not panel or panel.fullWidth end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.height = ACH:Range(L['Height'], nil, 5, { min = 32, max = 2000, step = 1 }, nil, nil, nil, function() local panel = CurrentPanel(); return not panel or panel.fullHeight end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.point = ACH:Select(L['Anchor Point'], nil, 6, points)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 7, points)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.xOffset = ACH:Range(L['X-Offset'], nil, 8, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.layout.args.yOffset = ACH:Range(L['Y-Offset'], nil, 9, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance = ACH:Group(L['SNL_AFK_APPEARANCE'], nil, 8, nil, nil, nil, nil, function() return not CurrentPanel() end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents = ACH:Group(L['SNL_AFK_PANEL_ACCENT'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.args.sharedRow = ACH:Spacer(2.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.inline = true
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.args.shared = ACH:Description(L['SNL_AFK_SHARED_ACCENTS_DESC'], 2.75)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.args.classColor = ACH:Toggle(L['Class Color'], nil, 3, nil, nil, nil, GetOption, SetOption)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.args.accentColor = ACH:Color(L['SNL_AFK_ACCENT'], nil, 4, true, nil, GetColor, SetColor)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings = ACH:Group(L['SNL_AFK_BACKGROUND_GROUP'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.args.tileRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.inline = true
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.borderSettings = ACH:Group(L['Border'], nil, 3)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.borderSettings.inline = true
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.colorSettings = ACH:Group(L['Colors'], nil, 4)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.colorSettings.args.colorRow = ACH:Spacer(1.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.colorSettings.inline = true
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.borderSettings.args.borderStyle = ACH:Select(L['SNL_AFK_BORDER_STYLE'], L['SNL_AFK_BORDER_STYLE_DESC'], 1, borders)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.borderSettings.args.borderSize = ACH:Range(L['SNL_AFK_BORDER_SIZE'], nil, 2, { min = 1, max = 32, step = 1 }, nil, nil, nil, function() local panel = CurrentPanel(); return not panel or panel.borderStyle == 'NONE' end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.args.background = ACH:SharedMediaBackground(L['SNL_AFK_BACKGROUND_TEXTURE'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.args.backgroundTile = ACH:Toggle(L['SNL_AFK_BACKGROUND_TILE'], nil, 4)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.args.tileSize = ACH:Range(L['SNL_AFK_TILE_SIZE'], nil, 5, { min = 8, max = 128, step = 1 }, nil, nil, nil, function() local panel = CurrentPanel(); return not panel or not panel.backgroundTile end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.args.backgroundInset = ACH:Range(L['SNL_AFK_BACKGROUND_INSET'], nil, 3, { min = 0, max = 32, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.backgroundSettings.args.backgroundAlpha = ACH:Range(L['SNL_AFK_BACKGROUND_OPACITY'], nil, 2, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.borderSettings.args.borderAlpha = ACH:Range(L['SNL_AFK_BORDER_OPACITY'], nil, 3, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.colorSettings.args.useTheme = ACH:Toggle(L['SNL_AFK_THEME_COLORS'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.colorSettings.args.color = ACH:Color(L['Backdrop Color'], nil, 2, true, nil, GetPanelColor, SetPanelColor, function() local panel = CurrentPanel(); return not panel or panel.useTheme end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.colorSettings.args.borderColor = ACH:Color(L['Border Color'], nil, 3, true, nil, GetPanelColor, SetPanelColor, function() local panel = CurrentPanel(); return not panel or panel.useTheme end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.args.accent = ACH:Toggle(L['SNL_AFK_PANEL_ACCENT'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.appearance.args.accents.args.accentEdge = ACH:Select(L['SNL_AFK_ACCENT_EDGE'], nil, 2, { TOP = L['Top'], BOTTOM = L['Bottom'], LEFT = L['Left'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation = ACH:Group(L['Animation'], nil, 9, nil, nil, nil, nil, function() return not CurrentPanel() end)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation.args.timingRow = ACH:Spacer(2.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation.args.fade = ACH:Toggle(L['SNL_AFK_FADE'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation.args.slide = ACH:Select(L['SNL_AFK_SLIDE'], nil, 2, { NONE = L['None'], TOP = L['Top'], BOTTOM = L['Bottom'], LEFT = L['Left'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation.args.duration = ACH:Range(L['Duration'], L['SNL_AFK_ANIMATION_DURATION_DESC'], 3, { min = 0, max = 3, step = 0.05 })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation.args.delay = ACH:Range(L['SNL_AFK_DELAY'], nil, 4, { min = 0, max = 3, step = 0.05 })
	E.Options.args.snl.args.modules.args.afk.args.panels.args.animation.args.distance = ACH:Range(L['SNL_AFK_DISTANCE'], nil, 5, { min = 0, max = 1000, step = 1 })

	local function CurrentGraphic()
		local graphic, id = Selection('graphics', selectedGraphic)
		selectedGraphic = id
		return graphic and S:PrepareAFKGraphic(graphic)
	end
	local function GetGraphic(info)
		local graphic = CurrentGraphic()
		if graphic then return graphic[info[#info]] end
	end
	local function SetGraphic(info, value)
		local graphic = CurrentGraphic()
		if not graphic then return end
		graphic[info[#info]] = value
		if info[#info] == 'kind' then
			local available = S:GetArtworkStyles(value)
			if not available[graphic.style] then graphic.style = available.sltheme and 'sltheme' or available.original and 'original' or 'blizzard' end
		end
		S:ForUpdateAll()
	end
	local kinds = { class = L['Class'], race = L['Race'], faction = L['SNL_AFK_FACTION_LOGO'], crest = L['SNL_AFK_FACTION_CREST'], expansion = L['Expansion'], slLogo = 'Shadow & Light', elvuiLogo = 'ElvUI', benikuiLogo = 'BenikUI', merauiLogo = 'MerathilisUI', custom = L['Custom'] }
	local expansions = { classic = 'Classic', tbc = 'The Burning Crusade', wotlk = 'Wrath of the Lich King', cata = 'Cataclysm', mop = 'Mists of Pandaria', wod = 'Warlords of Draenor', legion = 'Legion', bfa = 'Battle for Azeroth', sl = 'Shadowlands', df = 'Dragonflight' }
	local styles = { original = L['Default'], alternative = L['Alternative'], sltheme = 'S&L', ['releaf-flat'] = 'Releaf Flat', blizzard = 'Blizzard', stylized = 'Stylized', benikui = 'BenikUI', elvui = 'ElvUI', elvuiTop = L['SNL_AFK_ELVUI_LOGO_TOP'], elvuiBottom = L['SNL_AFK_ELVUI_LOGO_BOTTOM'] }
	E.Options.args.snl.args.modules.args.afk.args.graphics = ACH:Group(L['SNL_AFK_ARTWORK'], L['SNL_AFK_ARTWORK_DESC'], 7, 'tab', GetGraphic, SetGraphic, Disabled)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.editorRow = ACH:Spacer(6.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.toolbarRow = ACH:Spacer(4.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.description = ACH:Description(L['SNL_AFK_ARTWORK_DESC'], 1)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.select = ACH:Select(L['SNL_AFK_ARTWORK_SELECT'], nil, 2, function() return S:GetAFKElements('graphics') end, nil, nil, function()
		CurrentGraphic()
		return selectedGraphic
	end, function(_, value) selectedGraphic = value end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.add = ACH:Execute(L['Add'], nil, 3, function() selectedGraphic = S:AddAFKElement('graphics') end, nil, nil, nil, nil, nil, function()
		local _, count = S:GetAFKElements('graphics')
		return count >= S.MaxAFKGraphics
	end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.remove = ACH:Execute(L['Delete'], nil, 4, function()
		if CurrentGraphic() then S:RemoveAFKElement('graphics', selectedGraphic) end
		selectedGraphic = nil
	end, nil, true, nil, nil, nil, function() return not CurrentGraphic() end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.name = ACH:Input(L['Name'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.name.hidden = function() return not CurrentGraphic() end
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source = ACH:Group(L['SNL_AFK_SOURCE'], nil, 7, nil, nil, nil, nil, function() return not CurrentGraphic() end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.pathRow = ACH:Spacer(4.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout = ACH:Group(L["Layout"], nil, 8, nil, nil, nil, nil, function() return not CurrentGraphic() end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.fitRow = ACH:Spacer(8.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.sizeRow = ACH:Spacer(6.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.offsetRow = ACH:Spacer(4.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.anchorRow = ACH:Spacer(2.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance = ACH:Group(L['SNL_AFK_APPEARANCE'], nil, 9, nil, nil, nil, nil, function() return not CurrentGraphic() end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance.args.mirrorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.enable = ACH:Toggle(L['Enable'], nil, 6)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.enable.hidden = function() return not CurrentGraphic() end
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.kind = ACH:Select(L['Type'], nil, 1, kinds)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.style = ACH:Select(L['Style'], nil, 2, function()
		local graphic = CurrentGraphic()
		local available = graphic and S:GetArtworkStyles(graphic.kind) or {}
		for key in pairs(available) do available[key] = styles[key] end
		return available
	end, nil, nil, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.kind == 'custom' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.faction = ACH:Select(L['Faction'], nil, 3, { PLAYER = L['SNL_AFK_PLAYER_FACTION'], Alliance = L['Alliance'], Horde = L['Horde'], Neutral = L['Neutral'] }, nil, nil, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or (graphic.kind ~= 'faction' and graphic.kind ~= 'crest') end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.expansion = ACH:Select(L['Expansion'], nil, 4, expansions, nil, nil, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.kind ~= 'expansion' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.path = ACH:Input(L['File Path'], L['SNL_AFK_IMAGE_PATH_DESC'], 5, nil, 'full', nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.kind ~= 'custom' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.source.args.unavailable = ACH:Description(L['SNL_AFK_ART_UNAVAILABLE'], 6, nil, nil, nil, nil, nil, nil, function()
		local graphic = CurrentGraphic()
		return not graphic or not graphic.enable or S:GetArtworkTexture(graphic) ~= nil
	end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.point = ACH:Select(L['Anchor Point'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 4, points, nil, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit ~= 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.xOffset = ACH:Range(L['X-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit ~= 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.yOffset = ACH:Range(L['Y-Offset'], nil, 6, { min = -2000, max = 2000, step = 1 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit ~= 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.width = ACH:Range(L['Width'], nil, 7, { min = 8, max = 1600, step = 1 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit ~= 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.height = ACH:Range(L['Height'], nil, 8, { min = 8, max = 1000, step = 1 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit ~= 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance.args.rotation = ACH:Range(L['Rotation'], nil, 3, { min = -180, max = 180, step = 1 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit ~= 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance.args.color = ACH:Color(L['Color'], nil, 2, true, nil, function()
		local graphic = CurrentGraphic()
		local defaults = P.snl.afk.graphics
		local d = (defaults[selectedGraphic] or defaults[1]).color
		local c = graphic and graphic.color or d
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local graphic = CurrentGraphic()
		if not graphic then return end
		local color = graphic.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)

	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.fit = ACH:Select(L['SNL_AFK_IMAGE_FIT'], L['SNL_AFK_IMAGE_FIT_DESC'], 2, { FREE = L['SNL_AFK_IMAGE_FREE'], FIT = L['SNL_AFK_IMAGE_FIT_INSIDE'], FILL = L['SNL_AFK_IMAGE_FILL'], STRETCH = L['SNL_AFK_IMAGE_STRETCH'] })
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance.args.layer = ACH:Select(L['SNL_AFK_IMAGE_LAYER'], L['SNL_AFK_IMAGE_LAYER_DESC'], 1, { BACKGROUND = L['SNL_AFK_IMAGE_BACKGROUND'], ARTWORK = L['SNL_AFK_IMAGE_ARTWORK'], OVERLAY = L["Overlay"] })
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.aspect = ACH:Range(L['SNL_AFK_IMAGE_ASPECT'], L['SNL_AFK_IMAGE_ASPECT_DESC'], 9, { min = 0.1, max = 8, step = 0.05 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.kind ~= 'custom' or graphic.fit == 'FREE' or graphic.fit == 'STRETCH' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.layout.args.inset = ACH:Range(L['SNL_AFK_BACKGROUND_INSET'], nil, 10, { min = 0, max = 64, step = 1 }, nil, nil, nil, function() local graphic = CurrentGraphic(); return not graphic or graphic.fit == 'FREE' end)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance.args.mirrorX = ACH:Toggle(L['SNL_AFK_IMAGE_MIRROR_X'], nil, 4)
	E.Options.args.snl.args.modules.args.afk.args.graphics.args.appearance.args.mirrorY = ACH:Toggle(L['SNL_AFK_IMAGE_MIRROR_Y'], nil, 5)

	E.Options.args.snl.args.modules.args.afk.args.identity = ACH:Group(L['SNL_AFK_IDENTITY'], nil, 6.5, 'tab', nil, nil, Disabled)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name = ACH:Group(L['SNL_AFK_CHARACTER_NAME'], nil, 1, 'tab', function(info) return E.db.snl.afk.identity.name[info[#info]] end, function(info, value)
		E.db.snl.afk.identity.name[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.format = ACH:Select(L['SNL_AFK_NAME_FORMAT'], L['SNL_AFK_NAME_FORMAT_DESC'], 1.5, function()
		local values = { FULL = E.Forever and L['SNL_AFK_NAME_FULL'] or L['Name'], REALM = L['SNL_AFK_NAME_REALM'] }
		if E.Forever then values.FIRST = L['SNL_AFK_NAME_FIRST'] end
		if type(_G.UnitPVPName) == 'function' then values.TITLE = L['SNL_AFK_NAME_TITLE'] end
		return values
	end, nil, nil, function() return S:GetAFKNameFormat() end, nil, function() return Disabled() or not E.db.snl.afk.identity.name.enable end)

	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.name.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.name.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.widthRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 48, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.classColor = ACH:Toggle(L['Class Color'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.style.args.color = ACH:Color(L['Text Color'], nil, 6, true, nil, function()
		local c, d = E.db.snl.afk.identity.name.color, P.snl.afk.identity.name.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.identity.name.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.name.args.position.args.width = ACH:Range(L['Width'], nil, 6, { min = 100, max = 1000, step = 1 })

	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm = ACH:Group(L['SNL_AFK_REALM_NAME'], nil, 2, 'tab', function(info) return E.db.snl.afk.identity.realm[info[#info]] end, function(info, value)
		E.db.snl.afk.identity.realm[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.realm.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.realm.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.widthRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 48, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.classColor = ACH:Toggle(L['Class Color'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.style.args.color = ACH:Color(L['Text Color'], nil, 6, true, nil, function()
		local c, d = E.db.snl.afk.identity.realm.color, P.snl.afk.identity.realm.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.identity.realm.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.realm.args.position.args.width = ACH:Range(L['Width'], nil, 6, { min = 100, max = 1000, step = 1 })

	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild = ACH:Group(L['SNL_AFK_GUILD_NAME'], nil, 3, 'tab', function(info) return E.db.snl.afk.identity.guild[info[#info]] end, function(info, value)
		E.db.snl.afk.identity.guild[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.guild.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.guild.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.widthRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 48, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.classColor = ACH:Toggle(L['Class Color'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.style.args.color = ACH:Color(L['Text Color'], nil, 6, true, nil, function()
		local c, d = E.db.snl.afk.identity.guild.color, P.snl.afk.identity.guild.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.identity.guild.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.showNoGuild = ACH:Toggle(L['SNL_AFK_NO_GUILD'], nil, 1.5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.guild.args.position.args.width = ACH:Range(L['Width'], nil, 6, { min = 100, max = 1000, step = 1 })

	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank = ACH:Group(L['SNL_AFK_GUILD_RANK'], nil, 4, 'tab', function(info) return E.db.snl.afk.identity.rank[info[#info]] end, function(info, value)
		E.db.snl.afk.identity.rank[info[#info]] = value
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.rank.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.rank.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.widthRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 48, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.classColor = ACH:Toggle(L['Class Color'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.style.args.color = ACH:Color(L['Text Color'], nil, 6, true, nil, function()
		local c, d = E.db.snl.afk.identity.rank.color, P.snl.afk.identity.rank.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.identity.rank.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.rank.args.position.args.width = ACH:Range(L['Width'], nil, 6, { min = 100, max = 1000, step = 1 })

	E.Options.args.snl.args.modules.args.afk.args.identity.args.title = ACH:Group(L['SNL_AFK_TITLE'], nil, 1.5, 'tab', function(info) return E.db.snl.afk.identity.title[info[#info]] end, function(info, value)
		E.db.snl.afk.identity.title[info[#info]] = value
		S:ForUpdateAll()
	end, nil, function() return not S:HasAFKTitle() end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.description = ACH:Description(L['SNL_AFK_TITLE_DESC'], 1.5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style = ACH:Group(L['Style'], nil, 2, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.title.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.colorRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, function() return Disabled() or not E.db.snl.afk.identity.title.enable end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.widthRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.fontSize = ACH:Range(L['Font Size'], nil, 3, { min = 8, max = 48, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.align = ACH:Select(L['SNL_AFK_TEXT_ALIGN'], nil, 4, { LEFT = L['Left'], CENTER = L['Center'], RIGHT = L['Right'] })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.classColor = ACH:Toggle(L['Class Color'], nil, 5)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.style.args.color = ACH:Color(L['Text Color'], nil, 6, true, nil, function()
		local c, d = E.db.snl.afk.identity.title.color, P.snl.afk.identity.title.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.afk.identity.title.color
		color.r, color.g, color.b, color.a = r, g, b, a
		S:ForUpdateAll()
	end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.identity.args.title.args.position.args.width = ACH:Range(L['Width'], nil, 6, { min = 100, max = 1000, step = 1 })

	local function GetModel(info) return E.db.snl.afk.model[info[#info]] end
	local function SetModel(info, value)
		E.db.snl.afk.model[info[#info]] = value
		S:ForUpdateAll()
	end
	local function ModelDisabled() return Disabled() or not E.db.snl.afk.model.enable end
	E.Options.args.snl.args.modules.args.afk.args.model = ACH:Group(L['SNL_AFK_MODEL'], nil, 7.5, 'tab', GetModel, SetModel, Disabled)
	E.Options.args.snl.args.modules.args.afk.args.model.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose = ACH:Group(L['SNL_AFK_MODEL_POSE'], nil, 2, nil, nil, nil, ModelDisabled)
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose.args.cameraRow = ACH:Spacer(2.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.model.args.position = ACH:Group(L["Layout"], nil, 3, nil, nil, nil, ModelDisabled)
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.sizeRow = ACH:Spacer(5.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.offsetRow = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose.args.pose = ACH:Select(L['SNL_AFK_MODEL_POSE'], nil, 1, { STAND = L['SNL_AFK_POSE_STAND'], DANCE = L['Dance'], WAVE = L['Wave'], SALUTE = L['Salute'], TALK = L['Talk'], SHY = L['Shy'], ROAR = L['Roar'], SIT = L['SNL_AFK_POSE_SIT'] })
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose.args.loop = ACH:Toggle(L['SNL_AFK_MODEL_LOOP'], nil, 2)
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose.args.rotation = ACH:Range(L['Rotation'], nil, 3, { min = 0, max = 360, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose.args.zoom = ACH:Range(L['SNL_AFK_MODEL_ZOOM'], nil, 4, { min = 0.5, max = 2, step = 0.05 })
	E.Options.args.snl.args.modules.args.afk.args.model.args.pose.args.alpha = ACH:Range(L['Alpha'], nil, 5, { min = 0, max = 1, step = 0.01, isPercent = true })
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.parent = ACH:Select(L["Parent"], L['SNL_AFK_PARENT_DESC'], 1, function() return S:GetAFKParents() end)
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.point = ACH:Select(L['Anchor Point'], nil, 2, points)
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.relativePoint = ACH:Select(L['SNL_AFK_SCREEN_ANCHOR'], nil, 3, points)
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.xOffset = ACH:Range(L['X-Offset'], nil, 4, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 5, { min = -2000, max = 2000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.width = ACH:Range(L['Width'], nil, 6, { min = 100, max = 1000, step = 1 })
	E.Options.args.snl.args.modules.args.afk.args.model.args.position.args.height = ACH:Range(L['Height'], nil, 7, { min = 100, max = 1200, step = 1 })

	E.Options.args.snl.args.modules.args.afk.args.presets = ACH:Group(L['SNL_AFK_PRESETS'], nil, 8)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.description = ACH:Description(L['SNL_AFK_PRESETS_DESC'], 1)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.bundled = ACH:Header(L['SNL_AFK_PRESETS_BUNDLED'], 1.5)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.elvui = ACH:Execute('ElvUI', L['SNL_AFK_PRESET_ELVUI_DESC'], 2, function()
		if S:ApplyAFKPreset('ELVUI') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('ElvUI'))
	E.Options.args.snl.args.modules.args.afk.args.presets.args.blizzard = ACH:Execute('Blizzard', L['SNL_AFK_PRESET_BLIZZARD_DESC'], 3, function()
		if S:ApplyAFKPreset('BLIZZARD') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('Blizzard'))

	E.Options.args.snl.args.modules.args.afk.args.presets.args.obsidian = ACH:Execute('Obsidian', L['SNL_AFK_PRESET_OBSIDIAN_DESC'], 4, function()
		if S:ApplyAFKPreset('OBSIDIAN') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('Obsidian'))
	E.Options.args.snl.args.modules.args.afk.args.presets.args.astral = ACH:Execute('Astral', L['SNL_AFK_PRESET_ASTRAL_DESC'], 5, function()
		if S:ApplyAFKPreset('ASTRAL') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('Astral'))
	E.Options.args.snl.args.modules.args.afk.args.presets.args.ember = ACH:Execute('Ember', L['SNL_AFK_PRESET_EMBER_DESC'], 6, function()
		if S:ApplyAFKPreset('EMBER') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('Ember'))

	E.Options.args.snl.args.modules.args.afk.args.presets.args.vanguard = ACH:Execute('Vanguard', L['SNL_AFK_PRESET_VANGUARD_DESC'], 7, function()
		if S:ApplyAFKPreset('VANGUARD') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('Vanguard'))
	E.Options.args.snl.args.modules.args.afk.args.presets.args.banners = ACH:Execute('Two Banners', L['SNL_AFK_PRESET_BANNERS_DESC'], 8, function()
		if S:ApplyAFKPreset('BANNERS') then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, L['SNL_AFK_PRESET_CONFIRM']:format('Two Banners'))

	local function NoCustomPreset()
		return not selectedCustomPreset or not E.global.snl.afkPresets[selectedCustomPreset]
	end
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom = ACH:Group(L['SNL_AFK_PRESETS_CUSTOM'], nil, 9)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.inline = true
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.description = ACH:Description(L['SNL_AFK_PRESETS_CUSTOM_DESC'], 1)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.name = ACH:Input(L['Name'], L['SNL_AFK_PRESET_NAME_DESC'], 2, nil, nil, function() return customPresetName end, function(_, value)
		customPresetName = value:match('^%s*(.-)%s*$')
	end)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.save = ACH:Execute(L['SNL_AFK_PRESET_SAVE'], L['SNL_AFK_PRESET_SAVE_DESC'], 3, function()
		if S:SaveCustomAFKPreset(customPresetName) then
			selectedCustomPreset, customPresetName = customPresetName, ''
		end
	end, nil, nil, nil, nil, nil, function() return customPresetName == '' or E.global.snl.afkPresets[customPresetName] ~= nil end)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.spacer = ACH:Spacer(3.5, 'full')
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.select = ACH:Select(L['SNL_AFK_PRESET_SELECTED'], nil, 4, function() return S:GetCustomAFKPresets() end, nil, nil, function()
		return not NoCustomPreset() and selectedCustomPreset or nil
	end, function(_, value) selectedCustomPreset = value end)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.apply = ACH:Execute(L['Apply'], nil, 5, function()
		if S:ApplyCustomAFKPreset(selectedCustomPreset) then selectedPanel, selectedGraphic = 1, 1 end
	end, nil, function() return L['SNL_AFK_PRESET_CONFIRM']:format(selectedCustomPreset or '') end, nil, nil, nil, NoCustomPreset)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.update = ACH:Execute(L['SNL_AFK_PRESET_UPDATE'], L['SNL_AFK_PRESET_UPDATE_DESC'], 6, function()
		S:SaveCustomAFKPreset(selectedCustomPreset, true)
	end, nil, function() return L['SNL_AFK_PRESET_UPDATE_CONFIRM']:format(selectedCustomPreset or '') end, nil, nil, nil, NoCustomPreset)
	E.Options.args.snl.args.modules.args.afk.args.presets.args.custom.args.delete = ACH:Execute(L['Delete'], nil, 7, function()
		if S:DeleteCustomAFKPreset(selectedCustomPreset) then selectedCustomPreset = nil end
	end, nil, function() return L['SNL_AFK_PRESET_DELETE_CONFIRM']:format(selectedCustomPreset or '') end, nil, nil, nil, NoCustomPreset)

end

tinsert(SNL.Configs, configTable)
