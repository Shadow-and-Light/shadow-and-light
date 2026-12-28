local SNL, _, E = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver
local artwork, canvas
local panels = {}
local presenting = false
local hiddenLogos = {}
local nativeSurface
local textureRoot = 'Interface\\AddOns\\ElvUI_ShadowLight\\Media\\Textures\\'
local assets = {
	['Shared/Logos/BenikUI/original'] = { ['BenikUI'] = 'BenikUI.tga' },
	['Shared/Logos/BenikUI/releaf-flat'] = { ['BenikUI'] = 'BenikUI.tga' },
	['Shared/Logos/BenikUI/sltheme'] = { ['BenikUI'] = 'BenikUI.tga' },
	['Shared/Logos/ElvUI/releaf-flat'] = { ['ElvUI'] = 'ElvUI.tga' },
	['Shared/Logos/ElvUI/sltheme'] = { ['ElvUI'] = 'ElvUI.tga' },
	['Shared/Logos/MerathilisUI/original'] = { ['MerathilisUI'] = 'MerathilisUI.tga' },
	['Shared/Logos/MerathilisUI/releaf-flat'] = { ['MerathilisUI'] = 'MerathilisUI.tga' },
	['Shared/Logos/MerathilisUI/sltheme'] = { ['MerathilisUI'] = 'MerathilisUI.tga' },
	['Shared/Logos/ShadowLight/alternative'] = { ['S&L'] = 'ShadowLight.tga' },
	['Shared/Logos/ShadowLight/original'] = { ['S&L'] = 'ShadowLight.tga' },
	['Shared/Logos/ShadowLight/releaf-flat'] = { ['S&L'] = 'ShadowLight.tga' },
	['AFK/Classes/benikui'] = {
		['DEATHKNIGHT'] = 'DEATHKNIGHT.tga',
		['DEMONHUNTER'] = 'DEMONHUNTER.tga',
		['DRUID'] = 'DRUID.tga',
		['EVOKER'] = 'EVOKER.tga',
		['HUNTER'] = 'HUNTER.tga',
		['MAGE'] = 'MAGE.tga',
		['MONK'] = 'MONK.tga',
		['PALADIN'] = 'PALADIN.tga',
		['PRIEST'] = 'PRIEST.tga',
		['ROGUE'] = 'ROGUE.tga',
		['SHAMAN'] = 'SHAMAN.tga',
		['WARLOCK'] = 'WARLOCK.tga',
		['WARRIOR'] = 'WARRIOR.tga',
	},
	['AFK/Classes/blizzard'] = {
		['DEATHKNIGHT'] = 'DEATHKNIGHT.tga',
		['DEMONHUNTER'] = 'DEMONHUNTER.tga',
		['DRUID'] = 'DRUID.tga',
		['EVOKER'] = 'EVOKER.tga',
		['HUNTER'] = 'HUNTER.tga',
		['MAGE'] = 'MAGE.tga',
		['MONK'] = 'MONK.tga',
		['PALADIN'] = 'PALADIN.tga',
		['PRIEST'] = 'PRIEST.tga',
		['ROGUE'] = 'ROGUE.tga',
		['SHAMAN'] = 'SHAMAN.tga',
		['WARLOCK'] = 'WARLOCK.tga',
		['WARRIOR'] = 'WARRIOR.tga',
	},
	['AFK/Classes/releaf-flat'] = {
		['DEATHKNIGHT'] = 'DEATHKNIGHT.tga',
		['DEMONHUNTER'] = 'DEMONHUNTER.tga',
		['DRUID'] = 'DRUID.tga',
		['EVOKER'] = 'EVOKER.tga',
		['HUNTER'] = 'HUNTER.tga',
		['MAGE'] = 'MAGE.tga',
		['MONK'] = 'MONK.tga',
		['PALADIN'] = 'PALADIN.tga',
		['PRIEST'] = 'PRIEST.tga',
		['ROGUE'] = 'ROGUE.tga',
		['SHAMAN'] = 'SHAMAN.tga',
		['WARLOCK'] = 'WARLOCK.tga',
		['WARRIOR'] = 'WARRIOR.tga',
	},
	['AFK/Classes/sltheme'] = {
		['DEATHKNIGHT'] = 'DEATHKNIGHT.tga',
		['DEMONHUNTER'] = 'DEMONHUNTER.tga',
		['DRUID'] = 'DRUID.tga',
		['EVOKER'] = 'EVOKER.tga',
		['HUNTER'] = 'HUNTER.tga',
		['MAGE'] = 'MAGE.tga',
		['MONK'] = 'MONK.tga',
		['PALADIN'] = 'PALADIN.tga',
		['PRIEST'] = 'PRIEST.tga',
		['ROGUE'] = 'ROGUE.tga',
		['SHAMAN'] = 'SHAMAN.tga',
		['WARLOCK'] = 'WARLOCK.tga',
		['WARRIOR'] = 'WARRIOR.tga',
	},
	['AFK/Classes/stylized'] = {
		['DEATHKNIGHT'] = 'DEATHKNIGHT.tga',
		['DEMONHUNTER'] = 'DEMONHUNTER.tga',
		['DRUID'] = 'DRUID.tga',
		['EVOKER'] = 'EVOKER.tga',
		['HUNTER'] = 'HUNTER.tga',
		['MAGE'] = 'MAGE.tga',
		['MONK'] = 'MONK.tga',
		['PALADIN'] = 'PALADIN.tga',
		['PRIEST'] = 'PRIEST.tga',
		['ROGUE'] = 'ROGUE.tga',
		['SHAMAN'] = 'SHAMAN.tga',
		['WARLOCK'] = 'WARLOCK.tga',
		['WARRIOR'] = 'WARRIOR.tga',
	},
	['AFK/Expansions/blizzard'] = {
		['bfa'] = 'BattleForAzeroth.tga',
		['cata'] = 'Cataclysm.tga',
		['classic'] = 'Classic.tga',
		['df'] = 'Dragonflight.tga',
		['legion'] = 'Legion.tga',
		['mop'] = 'MistsOfPandaria.tga',
		['sl'] = 'Shadowlands.tga',
		['tbc'] = 'BurningCrusade.tga',
		['wod'] = 'WarlordsOfDraenor.tga',
		['wotlk'] = 'WrathOfTheLichKing.tga',
	},
	['AFK/Expansions/releaf-flat'] = { ['sl'] = 'Shadowlands.tga' },
	['AFK/Expansions/sltheme'] = { ['sl'] = 'Shadowlands.tga' },
	['Shared/Factions/Crests/blizzard'] = { ['Alliance'] = 'Alliance.blp', ['Horde'] = 'Horde.blp', ['Neutral'] = 'Neutral.blp' },
	['Shared/Factions/Crests/releaf-flat'] = { ['Alliance'] = 'Alliance.tga', ['Horde'] = 'Horde.tga', ['Neutral'] = 'Neutral.tga' },
	['Shared/Factions/Crests/sltheme'] = { ['Alliance'] = 'Alliance.tga', ['Horde'] = 'Horde.tga', ['Neutral'] = 'Neutral.tga' },
	['Shared/Factions/Logos/blizzard'] = { ['Alliance'] = 'Alliance.tga', ['Horde'] = 'Horde.tga', ['Neutral'] = 'Neutral.tga' },
	['Shared/Factions/Logos/releaf-flat'] = { ['Alliance'] = 'Alliance.tga', ['Horde'] = 'Horde.tga', ['Neutral'] = 'Neutral.tga' },
	['Shared/Factions/Logos/sltheme'] = { ['Alliance'] = 'Alliance.tga', ['Horde'] = 'Horde.tga', ['Neutral'] = 'Neutral.tga' },
	['AFK/Races/blizzard'] = {
		['BloodElf'] = 'BloodElf.tga',
		['DarkIronDwarf'] = 'DarkIronDwarf.tga',
		['Dracthyr'] = 'Dracthyr.tga',
		['Draenei'] = 'Draenei.tga',
		['Dwarf'] = 'Dwarf.tga',
		['EarthenDwarf'] = 'EarthenDwarf.tga',
		['Gnome'] = 'Gnome.tga',
		['Goblin'] = 'Goblin.tga',
		['Harronir'] = 'Harronir.tga',
		['HighmountainTauren'] = 'HighmountainTauren.tga',
		['Human'] = 'Human.tga',
		['KulTiran'] = 'KulTiran.tga',
		['LightforgedDraenei'] = 'LightforgedDraenei.tga',
		['MagharOrc'] = 'MagharOrc.tga',
		['Mechagnome'] = 'MechaGnome.tga',
		['Neutral'] = 'Neutral.tga',
		['Nightborne'] = 'Nightborne.tga',
		['NightElf'] = 'NightElf.tga',
		['Orc'] = 'Orc.tga',
		['Pandaren'] = 'Pandaren.tga',
		['Scourge'] = 'Scourge.tga',
		['Tauren'] = 'Tauren.tga',
		['Troll'] = 'Troll.tga',
		['VoidElf'] = 'VoidElf.tga',
		['Vulpera'] = 'Vulpera.tga',
		['Worgen'] = 'Worgen.tga',
		['ZandalariTroll'] = 'ZandalariTroll.tga',
	},
	['AFK/Races/stylized'] = {
		['BloodElf'] = 'BloodElf.tga',
		['DarkIronDwarf'] = 'DarkIronDwarf.tga',
		['Dracthyr'] = 'Dracthyr.tga',
		['Draenei'] = 'Draenei.tga',
		['Dwarf'] = 'Dwarf.tga',
		['EarthenDwarf'] = 'EarthenDwarf.tga',
		['Gnome'] = 'Gnome.tga',
		['Goblin'] = 'Goblin.tga',
		['Harronir'] = 'Harronir.tga',
		['HighmountainTauren'] = 'HighmountainTauren.tga',
		['Human'] = 'Human.tga',
		['KulTiran'] = 'KulTiran.tga',
		['LightforgedDraenei'] = 'LightforgedDraenei.tga',
		['MagharOrc'] = 'MagharOrc.tga',
		['Mechagnome'] = 'MechaGnome.tga',
		['Neutral'] = 'Neutral.tga',
		['Nightborne'] = 'Nightborne.tga',
		['NightElf'] = 'NightElf.tga',
		['Orc'] = 'Orc.tga',
		['Pandaren'] = 'Pandaren.tga',
		['Scourge'] = 'Scourge.tga',
		['Tauren'] = 'Tauren.tga',
		['Troll'] = 'Troll.tga',
		['VoidElf'] = 'VoidElf.tga',
		['Vulpera'] = 'Vulpera.tga',
		['Worgen'] = 'Worgen.tga',
		['ZandalariTroll'] = 'ZandalariTroll.tga',
	},
	['AFK/Races/releaf-flat'] = {
		['BloodElf'] = 'BloodElf.tga',
		['DarkIronDwarf'] = 'DarkIronDwarf.tga',
		['Dracthyr'] = 'Dracthyr.tga',
		['Draenei'] = 'Draenei.tga',
		['Dwarf'] = 'Dwarf.tga',
		['EarthenDwarf'] = 'EarthenDwarf.tga',
		['Gnome'] = 'Gnome.tga',
		['Goblin'] = 'Goblin.tga',
		['Harronir'] = 'Harronir.tga',
		['HighmountainTauren'] = 'HighmountainTauren.tga',
		['Human'] = 'Human.tga',
		['KulTiran'] = 'KulTiran.tga',
		['LightforgedDraenei'] = 'LightforgedDraenei.tga',
		['MagharOrc'] = 'MagharOrc.tga',
		['Mechagnome'] = 'MechaGnome.tga',
		['Neutral'] = 'Neutral.tga',
		['Nightborne'] = 'Nightborne.tga',
		['NightElf'] = 'NightElf.tga',
		['Orc'] = 'Orc.tga',
		['Pandaren'] = 'Pandaren.tga',
		['Scourge'] = 'Scourge.tga',
		['Tauren'] = 'Tauren.tga',
		['Troll'] = 'Troll.tga',
		['VoidElf'] = 'VoidElf.tga',
		['Vulpera'] = 'Vulpera.tga',
		['Worgen'] = 'Worgen.tga',
		['ZandalariTroll'] = 'ZandalariTroll.tga',
	},
	['AFK/Races/sltheme'] = {
		['BloodElf'] = 'BloodElf.tga',
		['DarkIronDwarf'] = 'DarkIronDwarf.tga',
		['Dracthyr'] = 'Dracthyr.tga',
		['Draenei'] = 'Draenei.tga',
		['Dwarf'] = 'Dwarf.tga',
		['EarthenDwarf'] = 'EarthenDwarf.tga',
		['Gnome'] = 'Gnome.tga',
		['Goblin'] = 'Goblin.tga',
		['Harronir'] = 'Harronir.tga',
		['HighmountainTauren'] = 'HighmountainTauren.tga',
		['Human'] = 'Human.tga',
		['KulTiran'] = 'KulTiran.tga',
		['LightforgedDraenei'] = 'LightforgedDraenei.tga',
		['MagharOrc'] = 'MagharOrc.tga',
		['Mechagnome'] = 'MechaGnome.tga',
		['Neutral'] = 'Neutral.tga',
		['Nightborne'] = 'Nightborne.tga',
		['NightElf'] = 'NightElf.tga',
		['Orc'] = 'Orc.tga',
		['Pandaren'] = 'Pandaren.tga',
		['Scourge'] = 'Scourge.tga',
		['Tauren'] = 'Tauren.tga',
		['Troll'] = 'Troll.tga',
		['VoidElf'] = 'VoidElf.tga',
		['Vulpera'] = 'Vulpera.tga',
		['Worgen'] = 'Worgen.tga',
		['ZandalariTroll'] = 'ZandalariTroll.tga',
	},
}

local folders = {
	class = 'AFK/Classes',
	race = 'AFK/Races',
	faction = 'Shared/Factions/Logos',
	crest = 'Shared/Factions/Crests',
	expansion = 'AFK/Expansions',
	slLogo = 'Shared/Logos/ShadowLight',
	elvuiLogo = 'Shared/Logos/ElvUI',
	benikuiLogo = 'Shared/Logos/BenikUI',
	merauiLogo = 'Shared/Logos/MerathilisUI',
}
local filenames = { slLogo = 'S&L', elvuiLogo = 'ElvUI', benikuiLogo = 'BenikUI', merauiLogo = 'MerathilisUI' }

function S:GetArtworkStyles(kind)
	local styles = {}
	if kind == 'faction' then
		styles.elvui = 'ElvUI'
	elseif kind == 'elvuiLogo' and E.Media and E.Media.Textures then
		if E.Media.Textures.LogoTop then
			styles.elvuiTop = 'elvuiTop'
		end
		if E.Media.Textures.LogoBottom then
			styles.elvuiBottom = 'elvuiBottom'
		end
	end
	local folder = folders[kind]
	if folder then
		for _, style in ipairs({ 'original', 'alternative', 'sltheme', 'releaf-flat', 'blizzard', 'stylized', 'benikui' }) do
			if assets[folder .. '/' .. style] then
				styles[style] = style
			end
		end
	end
	return styles
end

function S:GetArtworkTexture(db)
	if db.kind == 'elvuiLogo' and (db.style == 'elvuiTop' or db.style == 'elvuiBottom') then
		local textures = E.Media and E.Media.Textures
		return textures and textures[db.style == 'elvuiTop' and 'LogoTop' or 'LogoBottom']
	end
	local faction = db.faction
	if not faction or faction == 'PLAYER' then
		faction = E.myfaction
	end
	if db.kind == 'faction' and db.style == 'elvui' then
		faction = faction == 'Neutral' and 'Panda' or faction
		if faction == 'Alliance' or faction == 'Horde' or faction == 'Panda' then
			return [[Interface\Timer\]] .. faction .. '-Logo'
		end
		return
	end
	if db.kind == 'custom' then
		return db.path ~= '' and (tonumber(db.path) or db.path) or nil
	end

	local folder = folders[db.kind]
	if not folder then
		return
	end
	local filename = filenames[db.kind]
	if db.kind == 'class' then
		filename = E.myclass
	elseif db.kind == 'race' then
		filename = E.myrace
	elseif db.kind == 'faction' or db.kind == 'crest' then
		filename = faction
	elseif db.kind == 'expansion' then
		filename = db.expansion
	end
	local style = db.style
	if not assets[folder .. '/' .. style] then
		style = assets[folder .. '/original'] and 'original' or 'blizzard'
	end
	local files = assets[folder .. '/' .. style]
	if files and files[filename] then
		return textureRoot .. folder:gsub('/', '\\') .. '\\' .. style .. '\\' .. files[filename]
	end
	-- New races/classes may have no bundled crest yet. Never fabricate a path.
end

-- Keep native text, chat and model above the decorative canvas. The original
-- bottom frame owns its backdrop and frame level; restore both on release.
local function RestoreSurface()
	if not nativeSurface then
		return
	end
	local saved = nativeSurface
	local frame = saved.frame
	if frame:GetFrameLevel() == saved.ownedLevel then
		frame:SetFrameLevel(saved.level)
	end
	for method, color in pairs(saved.colors) do
		local r, g, b, a = frame['Get' .. method](frame)
		if r == 0 and g == 0 and b == 0 and a == 0 then
			frame['Set' .. method](frame, unpack(color))
		end
	end
	nativeSurface = nil
end

local function StyleSurface(frame)
	if not frame or type(frame.GetFrameLevel) ~= 'function' then
		return
	end
	if nativeSurface and nativeSurface.frame ~= frame then
		RestoreSurface()
	end
	if not nativeSurface then
		nativeSurface = { frame = frame, level = frame:GetFrameLevel(), colors = {} }
		nativeSurface.ownedLevel = math.max(1, nativeSurface.level)
		for _, method in ipairs({ 'BackdropColor', 'BackdropBorderColor' }) do
			if type(frame['Get' .. method]) == 'function' and type(frame['Set' .. method]) == 'function' then
				nativeSurface.colors[method] = { frame['Get' .. method](frame) }
				frame['Set' .. method](frame, 0, 0, 0, 0)
			end
		end
		frame:SetFrameLevel(nativeSurface.ownedLevel)
	end
end

function S:RestoreAFKLogo()
	for region, alpha in pairs(hiddenLogos) do
		if region:GetAlpha() == 0 then
			region:SetAlpha(alpha)
		end
		hiddenLogos[region] = nil
	end
end

local function PlacePanel(frame, x, y)
	local target = frame.target
	frame:ClearAllPoints()
	-- Base offsets are scaled once; animation remains continuous between pixels.
	frame:SetPoint(target.point, canvas, target.relativePoint, target.x + x, target.y + y)
end

local function StopPanel(frame)
	frame:SetScript('OnUpdate', nil)
	frame:SetAlpha(1)
	if frame.target then
		PlacePanel(frame, 0, 0)
	end
end

local function AnimatePanel(frame, panel)
	local duration, delay = panel.duration, panel.delay
	if duration <= 0 or (not panel.fade and panel.slide == 'NONE') then
		return
	end

	local distance = E:Scale(panel.distance)
	local offsets =
		{ LEFT = { -distance, 0 }, RIGHT = { distance, 0 }, TOP = { 0, distance }, BOTTOM = { 0, -distance }, NONE = { 0, 0 } }
	local offset = offsets[panel.slide] or offsets.NONE
	local elapsed = 0
	PlacePanel(frame, offset[1], offset[2])
	frame:SetAlpha(panel.fade and 0 or 1)
	frame:SetScript('OnUpdate', function(self, delta)
		elapsed = elapsed + delta
		local progress = math.max(0, math.min(1, (elapsed - delay) / duration))
		local eased = 1 - (1 - progress) ^ 3
		PlacePanel(self, offset[1] * (1 - eased), offset[2] * (1 - eased))
		self:SetAlpha(panel.fade and eased or 1)
		if progress >= 1 then
			StopPanel(self)
		end
	end)
end

function S:GetAFKParent(index)
	local panel = index and E.db.snl.afk.panels[index]
	return panel and not panel.deleted and panels[index] or canvas
end

function S:HideArtwork()
	if canvas then
		canvas:Hide()
	end
	for _, frame in pairs(panels) do
		StopPanel(frame)
		frame:Hide()
	end
	presenting = false
	self:RestoreAFKLogo()
	RestoreSurface()
end

function S:StyleArtwork(parent, db)
	local entering = not presenting
	if not canvas then
		canvas = CreateFrame('Frame', nil, parent)
		canvas:SetAllPoints(parent)
		canvas:EnableMouse(false)
		canvas:SetFrameLevel(0)
		canvas.dim = canvas:CreateTexture(nil, 'BACKGROUND')
		canvas.dim:SetAllPoints(canvas)
		canvas:SetScript('OnSizeChanged', function()
			S:Refresh()
		end)
		artwork = {}
	end
	StyleSurface(parent.bottom)
	canvas:SetParent(parent)
	canvas:SetAllPoints(parent)
	canvas.dim:SetColorTexture(0, 0, 0, db.dim)
	local accent, class = db.accentColor, E.myClassColor
	local r, g, b = accent.r, accent.g, accent.b
	if db.classColor then
		r, g, b = class.r, class.g, class.b
	end
	for index = 1, self.MaxAFKPanels do
		local panel, frame = db.panels[index], panels[index]
		if panel and not panel.deleted then
			if not frame then
				frame = CreateFrame('Frame', nil, canvas, 'BackdropTemplate')
				frame:EnableMouse(false)
				frame:SetFrameLevel(0)
				frame.accent = frame:CreateTexture(nil, 'OVERLAY')
				panels[index] = frame
			end
			self:StyleAFKFrame(frame, panel)
			frame.target = { point = panel.point, relativePoint = panel.relativePoint, x = E:Scale(panel.xOffset), y = E:Scale(panel.yOffset) }
			frame:SetSize(panel.fullWidth and canvas:GetWidth() or E:Scale(panel.width), panel.fullHeight and canvas:GetHeight() or E:Scale(panel.height))
			-- A regular settings refresh preserves an entry animation already running.
			if not frame:GetScript('OnUpdate') then
				StopPanel(frame)
			end
			frame.accent:ClearAllPoints()
			local edge = panel.accentEdge
			if edge == 'TOP' or edge == 'BOTTOM' then
				frame.accent:Point(edge .. 'LEFT', frame, edge .. 'LEFT')
				frame.accent:Point(edge .. 'RIGHT', frame, edge .. 'RIGHT')
				frame.accent:Height(2)
			else
				frame.accent:Point('TOP' .. edge, frame, 'TOP' .. edge)
				frame.accent:Point('BOTTOM' .. edge, frame, 'BOTTOM' .. edge)
				frame.accent:Width(2)
			end
			frame.accent:SetColorTexture(r, g, b, accent.a)
			frame.accent:SetShown(panel.accent)
			frame:SetShown(panel.enable)
			if not panel.enable then
				StopPanel(frame)
			elseif entering then
				AnimatePanel(frame, panel)
			end
		elseif frame then
			StopPanel(frame)
			frame:Hide()
		end
	end
	for index = 1, self.MaxAFKGraphics do
		local graphic, region = db.graphics[index], artwork[index]
		if graphic and not graphic.deleted then
			self:PrepareAFKGraphic(graphic)
		end
		local path = graphic and not graphic.deleted and graphic.enable and self:GetArtworkTexture(graphic)
		if path then
			local anchor = self:GetAFKParent(graphic.parent)
			if not region then
				region = anchor:CreateTexture(nil, 'OVERLAY')
				artwork[index] = region
			end
			region:SetParent(anchor)
			region:SetTexture(path)
			self:StyleAFKImage(region, anchor, graphic)
			region:SetDrawLayer(graphic.layer, 1)
			region:SetRotation(graphic.fit == 'FREE' and math.rad(graphic.rotation) or 0)
			local color = graphic.color
			region:SetVertexColor(color.r, color.g, color.b, color.a)
			region:Show()
		elseif region then
			region:Hide()
		end
	end
	if parent.bottom then
		for _, key in ipairs({ 'LogoTop', 'LogoBottom' }) do
			local region = parent.bottom[key]
			if region then
				if hiddenLogos[region] == nil then
					hiddenLogos[region] = region:GetAlpha()
				end
				region:SetAlpha(0)
			end
		end
	else
		self:RestoreAFKLogo()
	end
	canvas:Show()
	presenting = true
end
