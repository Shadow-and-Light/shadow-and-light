local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver
local builders = {}

function builders.ELVUI() end

function builders.BLIZZARD(profile)
	profile.classColor = false
	profile.accentColor = { r = 0.8, g = 0.65, b = 0.3, a = 1 }
	profile.dim = 0.2
	profile.panels[1].height, profile.panels[2].height = 180, 144
	for _, appearance in ipairs({
		profile.panels[1],
		profile.panels[2],
		profile.text.clock.backdrop,
		profile.text.timer.backdrop,
		profile.text.reminders.backdrop,
	}) do
		appearance.borderStyle, appearance.borderSize = 'DIALOG', 24
		appearance.background, appearance.backgroundTile, appearance.backgroundInset = 'S&L Blizzard Dialog', true, 6
		appearance.useTheme = false
		appearance.color = { r = 1, g = 1, b = 1, a = 0.9 }
		appearance.borderColor = { r = 1, g = 1, b = 1, a = 1 }
	end
	for _, panel in ipairs(profile.panels) do
		panel.accent, panel.slide, panel.duration = false, 'NONE', 0.8
	end
	profile.graphics[1].color = { r = 1, g = 0.82, b = 0.42, a = 1 }
	profile.graphics[1].width, profile.graphics[1].height = 216, 108
	profile.graphics[2].kind, profile.graphics[2].style = 'crest', 'blizzard'
	profile.graphics[3].style = 'blizzard'
	profile.graphics[2].width, profile.graphics[2].height = 112, 112
	profile.graphics[3].width, profile.graphics[3].height = 112, 112
	for _, text in pairs(profile.text) do
		text.font, text.fontOutline, text.align = 'Friz Quadrata TT', 'NONE', 'CENTER'
		text.color = { r = 1, g = 0.82, b = 0.32, a = 1 }
	end
	profile.text.clock.showDate = true
	profile.text.clock.fontSize, profile.text.timer.fontSize, profile.text.reminders.fontSize = 27, 18, 16
	profile.text.clock.parent, profile.text.clock.point, profile.text.clock.relativePoint = 1, 'TOP', 'TOP'
	profile.text.clock.xOffset, profile.text.clock.yOffset, profile.text.clock.width, profile.text.clock.height = 0, -26, 584, 39
	profile.text.timer.parent, profile.text.timer.point, profile.text.timer.relativePoint = 1, 'TOP', 'TOP'
	profile.text.timer.xOffset, profile.text.timer.yOffset, profile.text.timer.width, profile.text.timer.height = 0, -63, 584, 30
	profile.text.reminders.parent, profile.text.reminders.point, profile.text.reminders.relativePoint = 1, 'BOTTOM', 'TOP'
	profile.text.reminders.xOffset, profile.text.reminders.yOffset, profile.text.reminders.width, profile.text.reminders.height = 0, -150, 584, 48
end

function builders.OBSIDIAN(profile)
	profile.dim = 0.18
	profile.classColor = false
	profile.accentColor = { r = 0.12, g = 0.8, b = 0.95, a = 1 }
	local rail = profile.panels[1]
	rail.name = L['SNL_AFK_PANEL_RAIL']
	rail.point, rail.relativePoint = 'LEFT', 'LEFT'
	rail.fullWidth, rail.fullHeight, rail.width = false, true, 340
	rail.background, rail.backgroundTile, rail.tileSize = 'S&L Circuit', true, 128
	rail.borderStyle, rail.useTheme = 'NONE', false
	rail.color = { r = 0.055, g = 0.075, b = 0.1, a = 0.97 }
	rail.accentEdge, rail.slide, rail.duration = 'RIGHT', 'LEFT', 0.75
	profile.panels[2].enable, profile.panels[2].deleted = false, true
	local logo, class, race = profile.graphics[1], profile.graphics[2], profile.graphics[3]
	logo.parent, logo.point, logo.relativePoint = 1, 'TOP', 'TOP'
	logo.width, logo.height, logo.yOffset = 240, 120, -232
	logo.style = 'releaf-flat'
	logo.color = { r = 0.4, g = 0.85, b = 1, a = 1 }
	class.point, class.relativePoint, class.xOffset, class.yOffset = 'BOTTOM', 'BOTTOM', 0, 144
	class.width, class.height, class.style = 96, 96, 'releaf-flat'
	class.color = { r = 0.4, g = 0.85, b = 1, a = 0.8 }
	race.enable = false
	local image = CopyTable(P.snl.afk.graphics[1])
	image.name, image.parent, image.kind, image.style = L['SNL_AFK_BANNER_IMAGE']:format(L[E.myfaction]), 1, 'crest', 'blizzard'
	image.fit, image.layer, image.inset = 'FIT', 'BACKGROUND', 30
	image.color = { r = 1, g = 1, b = 1, a = 0.18 }
	profile.graphics[4] = image
	for _, text in pairs(profile.text) do
		text.font, text.fontOutline, text.align = 'RussoOne', 'NONE', 'LEFT'
		text.color = { r = 0.76, g = 0.94, b = 1, a = 1 }
	end
	profile.text.clock.showDate = false
	profile.text.clock.fontSize, profile.text.timer.fontSize, profile.text.reminders.fontSize = 30, 18, 14
	profile.text.clock.parent, profile.text.clock.point, profile.text.clock.relativePoint = 1, 'TOP', 'TOPLEFT'
	profile.text.clock.xOffset, profile.text.clock.yOffset, profile.text.clock.width, profile.text.clock.height = 162, -390, 288, 42
	profile.text.timer.parent, profile.text.timer.point, profile.text.timer.relativePoint = 1, 'TOP', 'TOPLEFT'
	profile.text.timer.xOffset, profile.text.timer.yOffset, profile.text.timer.width, profile.text.timer.height = 162, -430, 288, 30
	profile.text.reminders.parent, profile.text.reminders.point, profile.text.reminders.relativePoint = 1, 'BOTTOM', 'TOPLEFT'
	profile.text.reminders.xOffset, profile.text.reminders.yOffset, profile.text.reminders.width, profile.text.reminders.height = 162, -524, 288, 44
end

function builders.ASTRAL(profile)
	profile.dim, profile.classColor = 0.08, false
	profile.accentColor = { r = 0.69, g = 0.54, b = 0.93, a = 1 }
	for _, panel in ipairs(profile.panels) do
		panel.fullWidth, panel.fullHeight = false, false
		panel.background, panel.backgroundTile, panel.tileSize = 'S&L Astral', true, 256
		panel.useTheme, panel.accent = false, false
		panel.color = { r = 0.16, g = 0.08, b = 0.25, a = 0.94 }
		panel.borderColor = { r = 0.53, g = 0.38, b = 0.73, a = 0.7 }
		panel.slide, panel.duration = 'NONE', 1.2
	end
	profile.panels[1].name = L['SNL_AFK_PANEL_HEADER']
	profile.panels[2].name = L['SNL_AFK_PANEL_BRAND']
	profile.panels[1].width, profile.panels[1].height, profile.panels[1].yOffset = 760, 190, -40
	profile.panels[2].width, profile.panels[2].height, profile.panels[2].yOffset = 360, 104, 32
	profile.panels[2].delay = 0.2
	local logo, class, race = profile.graphics[1], profile.graphics[2], profile.graphics[3]
	logo.width, logo.height = 192, 96
	logo.style = 'releaf-flat'
	logo.color = { r = 0.82, g = 0.69, b = 1, a = 1 }
	for _, graphic in ipairs({ class, race }) do
		graphic.width, graphic.height, graphic.style = 88, 88, 'releaf-flat'
		graphic.color = { r = 0.82, g = 0.69, b = 1, a = 0.85 }
	end
	class.xOffset, race.xOffset = 18, -18
	for _, text in pairs(profile.text) do
		text.font, text.fontOutline, text.align = 'KellySlab', 'OUTLINE', 'CENTER'
		text.color = { r = 0.9, g = 0.85, b = 1, a = 1 }
	end
	profile.text.clock.showDate = false
	profile.text.clock.fontSize, profile.text.timer.fontSize, profile.text.reminders.fontSize = 28, 18, 15
	profile.text.clock.parent, profile.text.clock.point, profile.text.clock.relativePoint = 1, 'TOP', 'CENTER'
	profile.text.clock.xOffset, profile.text.clock.yOffset, profile.text.clock.width, profile.text.clock.height = 0, 67, 464, 40
	profile.text.timer.parent, profile.text.timer.point, profile.text.timer.relativePoint = 1, 'TOP', 'CENTER'
	profile.text.timer.xOffset, profile.text.timer.yOffset, profile.text.timer.width, profile.text.timer.height = 0, 29, 464, 30
	profile.text.reminders.parent, profile.text.reminders.point, profile.text.reminders.relativePoint = 1, 'BOTTOM', 'CENTER'
	profile.text.reminders.xOffset, profile.text.reminders.yOffset, profile.text.reminders.width, profile.text.reminders.height = 0, -67, 464, 46
end

function builders.EMBER(profile)
	profile.classColor, profile.dim = false, 0.12
	profile.accentColor = { r = 0.94, g = 0.56, b = 0.22, a = 1 }
	for _, panel in ipairs(profile.panels) do
		panel.background, panel.backgroundTile, panel.tileSize = 'S&L Linen', true, 128
		panel.borderStyle, panel.useTheme = 'NONE', false
		panel.color = { r = 0.17, g = 0.1, b = 0.065, a = 0.97 }
		panel.duration = 0.9
	end
	local footer, plaque = profile.panels[1], profile.panels[2]
	footer.name, plaque.name = L['SNL_AFK_PANEL_FOOTER'], L['SNL_AFK_PANEL_BRAND']
	footer.point, footer.relativePoint, footer.height = 'BOTTOM', 'BOTTOM', 208
	footer.slide, footer.accentEdge = 'BOTTOM', 'TOP'
	plaque.point, plaque.relativePoint = 'TOPLEFT', 'TOPLEFT'
	plaque.fullWidth, plaque.width, plaque.height = false, 280, 112
	plaque.xOffset, plaque.yOffset, plaque.delay = 28, -248, 0.2
	plaque.slide, plaque.accentEdge = 'LEFT', 'BOTTOM'
	local logo, class, crest = profile.graphics[1], profile.graphics[2], profile.graphics[3]
	logo.width, logo.height = 208, 104
	logo.style = 'releaf-flat'
	logo.color = { r = 1, g = 0.76, b = 0.4, a = 1 }
	class.point, class.relativePoint, class.xOffset, class.yOffset = 'CENTER', 'CENTER', -440, 0
	class.width, class.height, class.style = 96, 96, 'releaf-flat'
	class.color = { r = 1, g = 0.7, b = 0.4, a = 0.9 }
	crest.parent, crest.kind, crest.style = 1, 'crest', 'blizzard'
	crest.point, crest.relativePoint, crest.xOffset, crest.yOffset = 'CENTER', 'CENTER', 440, 0
	crest.width, crest.height = 96, 96
	for _, text in pairs(profile.text) do
		text.font, text.fontOutline, text.align = 'Univers', 'NONE', 'CENTER'
		text.color = { r = 1, g = 0.89, b = 0.72, a = 1 }
	end
	profile.text.clock.showDate = true
	profile.text.clock.fontSize, profile.text.timer.fontSize, profile.text.reminders.fontSize = 30, 20, 16
	profile.text.clock.parent, profile.text.clock.point, profile.text.clock.relativePoint = 1, 'TOP', 'CENTER'
	profile.text.clock.xOffset, profile.text.clock.yOffset, profile.text.clock.width, profile.text.clock.height = 0, 83, 624, 42
	profile.text.timer.parent, profile.text.timer.point, profile.text.timer.relativePoint = 1, 'TOP', 'CENTER'
	profile.text.timer.xOffset, profile.text.timer.yOffset, profile.text.timer.width, profile.text.timer.height = 0, 43, 624, 32
	profile.text.reminders.parent, profile.text.reminders.point, profile.text.reminders.relativePoint = 1, 'BOTTOM', 'CENTER'
	profile.text.reminders.xOffset, profile.text.reminders.yOffset, profile.text.reminders.width, profile.text.reminders.height = 0, -51, 624, 48
end

function builders.VANGUARD(profile)
	local horde, neutral = E.myfaction == 'Horde', E.myfaction == 'Neutral'
	profile.classColor = false
	profile.accentColor = { r = 0.85, g = 0.66, b = 0.31, a = 1 }
	profile.dim = 0.22
	local rail, footer = profile.panels[1], profile.panels[2]
	rail.name, footer.name = L['Left'], L['SNL_AFK_PANEL_FOOTER']
	rail.point, rail.relativePoint = 'LEFT', 'LEFT'
	rail.fullWidth, rail.fullHeight, rail.width = false, true, 380
	rail.slide, rail.accentEdge = 'LEFT', 'RIGHT'
	rail.background, rail.backgroundTile, rail.useTheme = 'S&L Linen', true, false
	rail.color = horde and { r = 0.16, g = 0.035, b = 0.025, a = 0.98 }
		or neutral and { r = 0.025, g = 0.12, b = 0.1, a = 0.98 }
		or { r = 0.025, g = 0.06, b = 0.15, a = 0.98 }
	rail.borderStyle, rail.duration = 'NONE', 1
	footer.height, footer.slide, footer.delay = 104, 'BOTTOM', 0.2
	footer.useTheme, footer.borderStyle = false, 'NONE'
	footer.color = { r = 0.035, g = 0.03, b = 0.02, a = 0.93 }
	local logo, crest, race = profile.graphics[1], profile.graphics[2], profile.graphics[3]
	logo.parent, logo.width, logo.height = 2, 180, 90
	logo.style = 'releaf-flat'
	logo.color = { r = 1, g = 0.83, b = 0.45, a = 1 }
	crest.parent, crest.kind, crest.style = 1, 'crest', 'blizzard'
	crest.point, crest.relativePoint, crest.xOffset, crest.yOffset = 'TOP', 'TOP', 0, -104
	crest.width, crest.height = 112, 112
	race.enable = false
	local image = CopyTable(P.snl.afk.graphics[1])
	image.name, image.parent, image.kind, image.style = L['SNL_AFK_BANNER_IMAGE']:format(L[E.myfaction]), 1, 'crest', 'blizzard'
	image.fit, image.layer, image.inset = 'FIT', 'BACKGROUND', 30
	image.color = { r = 1, g = 1, b = 1, a = 0.18 }
	profile.graphics[4] = image
	for _, text in pairs(profile.text) do
		text.font, text.fontOutline, text.align = 'Friz Quadrata TT', 'NONE', 'LEFT'
		text.color = { r = 1, g = 0.9, b = 0.69, a = 1 }
	end
	profile.text.clock.showDate = false
	profile.text.clock.fontSize, profile.text.timer.fontSize, profile.text.reminders.fontSize = 30, 20, 16
	profile.text.clock.parent, profile.text.clock.point, profile.text.clock.relativePoint = 1, 'TOP', 'TOPLEFT'
	profile.text.clock.xOffset, profile.text.clock.yOffset, profile.text.clock.width, profile.text.clock.height = 184, -260, 328, 42
	profile.text.timer.parent, profile.text.timer.point, profile.text.timer.relativePoint = 1, 'TOP', 'TOPLEFT'
	profile.text.timer.xOffset, profile.text.timer.yOffset, profile.text.timer.width, profile.text.timer.height = 184, -300, 328, 32
	profile.text.reminders.parent, profile.text.reminders.point, profile.text.reminders.relativePoint = 1, 'BOTTOM', 'TOPLEFT'
	profile.text.reminders.xOffset, profile.text.reminders.yOffset, profile.text.reminders.width, profile.text.reminders.height = 184, -384, 328, 48
end

function builders.BANNERS(profile)
	profile.classColor = false
	profile.dim = 0.25
	profile.accentColor = { r = 0.86, g = 0.68, b = 0.35, a = 1 }
	for index, panel in ipairs(profile.panels) do
		local alliance = index == 1
		panel.name = alliance and L['Alliance'] or L['Horde']
		panel.point, panel.relativePoint = alliance and 'LEFT' or 'RIGHT', alliance and 'LEFT' or 'RIGHT'
		panel.fullWidth, panel.fullHeight, panel.width = false, true, 300
		panel.slide, panel.accentEdge = panel.point, alliance and 'RIGHT' or 'LEFT'
		panel.duration, panel.delay = 1.1, alliance and 0 or 0.2
		panel.useTheme, panel.borderStyle = false, 'NONE'
		panel.background, panel.backgroundTile = 'S&L Linen', true
		panel.color = alliance and { r = 0.02, g = 0.055, b = 0.16, a = 0.98 } or { r = 0.16, g = 0.025, b = 0.035, a = 0.98 }
	end
	profile.graphics[1].parent, profile.graphics[1].point, profile.graphics[1].relativePoint = 0, 'BOTTOM', 'BOTTOM'
	profile.graphics[1].width, profile.graphics[1].height, profile.graphics[1].yOffset = 180, 90, 20
	profile.graphics[1].style = 'releaf-flat'
	profile.graphics[1].color = { r = 1, g = 0.85, b = 0.53, a = 1 }
	for index = 2, 3 do
		local graphic = profile.graphics[index]
		graphic.parent, graphic.kind, graphic.style = index - 1, 'crest', 'blizzard'
		graphic.faction = index == 2 and 'Alliance' or 'Horde'
		graphic.point, graphic.relativePoint = 'TOP', 'TOP'
		graphic.xOffset, graphic.yOffset, graphic.width, graphic.height = 0, -104, 120, 120
	end
	for index = 4, 5 do
		local image = CopyTable(P.snl.afk.graphics[1])
		image.parent, image.kind, image.style = index - 3, 'crest', 'blizzard'
		image.faction = index == 4 and 'Alliance' or 'Horde'
		image.name = L['SNL_AFK_BANNER_IMAGE']:format(L[image.faction])
		image.fit, image.layer, image.inset = 'FIT', 'BACKGROUND', 16
		image.color = { r = 1, g = 1, b = 1, a = 0.18 }
		profile.graphics[index] = image
	end
	profile.model.enable, profile.model.parent = true, 0
	profile.model.point, profile.model.relativePoint = 'CENTER', 'CENTER'
	profile.model.xOffset, profile.model.yOffset = 0, 0
	profile.model.width, profile.model.height = 400, 620
	for _, text in pairs(profile.text) do
		text.font, text.fontOutline, text.align = 'KellySlab', 'OUTLINE', 'CENTER'
		text.color = { r = 1, g = 0.92, b = 0.76, a = 1 }
	end
	profile.text.clock.showDate = false
	profile.text.clock.fontSize, profile.text.timer.fontSize, profile.text.reminders.fontSize = 32, 20, 16
	profile.text.clock.parent, profile.text.clock.point, profile.text.clock.relativePoint = 0, 'TOP', 'TOP'
	profile.text.clock.xOffset, profile.text.clock.yOffset, profile.text.clock.width, profile.text.clock.height = 0, -72, 484, 44
	profile.text.timer.parent, profile.text.timer.point, profile.text.timer.relativePoint = 0, 'TOP', 'TOP'
	profile.text.timer.xOffset, profile.text.timer.yOffset, profile.text.timer.width, profile.text.timer.height = 0, -114, 484, 32
	profile.text.reminders.parent, profile.text.reminders.point, profile.text.reminders.relativePoint = 0, 'BOTTOM', 'TOP'
	profile.text.reminders.xOffset, profile.text.reminders.yOffset, profile.text.reminders.width, profile.text.reminders.height = 0, -196, 484, 48
end

function S:BuildAFKPreset(name)
	local build = builders[name]
	if not build then
		return
	end
	local profile = CopyTable(P.snl.afk)
	build(profile)
	for _, text in pairs(profile.text) do
		if not E.Libs.LSM:Fetch('font', text.font, true) then
			text.font = E.Libs.LSM:GetDefault('font')
		end
	end
	for key, entry in pairs(profile.identity) do
		entry.font, entry.fontOutline = profile.text.clock.font, profile.text.clock.fontOutline
		entry.color, entry.classColor = CopyTable(profile.text.clock.color), false
		local row = key == 'title' and -1 or key == 'name' and 0 or key == 'guild' and 1 or key == 'realm' and 2 or 3
		if name == 'VANGUARD' then
			entry.parent, entry.point, entry.relativePoint = 1, 'TOPLEFT', 'TOPLEFT'
			entry.xOffset, entry.yOffset, entry.width = 24, -700 - row * 26, 332
			entry.fontSize = key == 'name' and 20 or 16
		elseif name == 'BANNERS' then
			entry.parent, entry.point, entry.relativePoint = 0, 'BOTTOM', 'BOTTOM'
			entry.xOffset, entry.yOffset, entry.width = 0, 220 - row * 26, 500
			entry.align = 'CENTER'
		elseif name == 'OBSIDIAN' then
			entry.parent, entry.point, entry.relativePoint = 1, 'TOPLEFT', 'TOPLEFT'
			entry.xOffset, entry.yOffset, entry.width = 24, -566 - row * 26, 292
			entry.fontSize = key == 'name' and 18 or 14
		elseif name == 'ASTRAL' then
			entry.parent, entry.point, entry.relativePoint = 0, 'BOTTOM', 'BOTTOM'
			entry.xOffset, entry.yOffset, entry.width = 0, 242 - row * 26, 500
			entry.align = 'CENTER'
		elseif name == 'EMBER' then
			entry.parent, entry.point, entry.relativePoint = 1, 'LEFT', 'LEFT'
			entry.width, entry.fontSize, entry.yOffset = 340, key == 'name' and 18 or 14, 28 - row * 26
		end
		if not E.Libs.LSM:Fetch('font', entry.font, true) then
			entry.font = E.Libs.LSM:GetDefault('font')
		end
	end
	if not E.Libs.LSM:Fetch('font', profile.text.clock.font, true) then
		profile.text.clock.font = E.Libs.LSM:GetDefault('font')
	end
	return profile
end
