local SNL, T, E, L, V, P, G = unpack(ElvUI_ShadowLight)

local function ItemLevelDefaults(showAverage)
	return {
		enable = true,
		showAverage = showAverage,
		font = 'PT Sans Narrow',
		fontStyle = 'OUTLINE',
		colorType = 'NONE',
		color = { r = 1, g = 1, b = 1 },
		weapons = {},
	}
end

local function EnchantDefaults()
	return {
		enable = false,
		showMissing = false,
		missingAnimation = 'NONE',
		missingCycle = 2,
		textFormat = 'NO_PREFIX',
		useTextRules = false,
		showQuality = true,
		width = 200,
		anchor = 'TOP',
		rotation = 0,
		mirrorRotation = false,
		alignTextStarts = false,
		weapons = {},
		xOffset = 0,
		yOffset = 0,
		font = 'PT Sans Narrow',
		fontSize = 10,
		fontStyle = 'OUTLINE',
		color = { r = 1, g = 1, b = 1 },
		missingColor = { r = 1, g = 0.2, b = 0 },
	}
end

local function GemDefaults()
	return { enable = false, maxSockets = 8, weapons = {} }
end

local function IdentityDefaults()
	return {
		enable = false,
		name = {
			anchor = 'DEFAULT', x = 0, y = 0, font = 'THEME', fontSize = 14, fontStyle = 'THEME',
			customColor = false, color = { r = 1, g = 1, b = 1, a = 1 },
		},
		details = {
			anchor = 'DEFAULT', x = 0, y = 0, font = 'THEME', fontSize = 12, fontStyle = 'THEME',
			customColor = false, color = { r = 1, g = 0.82, b = 0, a = 1 },
		},
		trim = { enable = false, texture = 'GILTEDGE', length = 120, alpha = 0.9 },
	}
end

local function SlotDecorationDefaults()
	return {
		enable = true,
		texture = 'GILTEDGE',
		customTexture = '',
		weaponCustomTexture = '',
		weaponTexture = 'ROYALSILK',
		weaponOriginal = false,
		height = 1,
		weaponHeight = 1,
		fit = 'STRETCH',
		weaponFit = 'STRETCH',
		aspect = 4,
		weaponAspect = 4,
		sideSlots = true,
		weapons = true,
		length = 132,
		alpha = 0.82,
		weaponLength = 132,
		weaponAlpha = 0.82,
		colorMode = 'ORIGINAL',
		color = { r = 0.41, g = 0.83, b = 1 },
	}
end

local function WarningIndicatorDefaults()
	return {
		enable = false,
		emptySockets = true,
		missingEnchants = true,
		style = 'ICON',
		pulse = false,
		pulseCycle = 2,
		texture = 'WARNING',
		anchor = 'BOTTOMLEFT',
		size = 16,
		xOffset = 1,
		yOffset = 1,
		mirrorAnchor = false,
		mirrorX = false,
		weapons = {},
		bar = {
			anchor = 'INSIDE',
			thickness = 4,
			length = 0,
			xOffset = 0,
			yOffset = 0,
			color = { r = 1, g = 0.25, b = 0.1 },
			alpha = 1,
			weapons = {},
		},
	}
end

local sharedIndicatorOptions = {
	enable = false,
	keepSizeRatio = true,
	size = 36,
	height = 36,
	anchorPoint = 'CENTER',
	xOffset = 0,
	yOffset = 0,
	texture = 'SKULL',
	custom = '',
}

P.snl = {
	equip = { enable = false, paused = false, rules = {} },
	--Actionbar
	actionbar = {
		checkedtexture = false,
		checkedTargeting = false,
		checkedColor = { r = 0, g = 1, b = 0, a = 0.3 },
		checkedWidth = 2,
		checkedInset = 0,
		checkedClassColor = false,
		checkedBars = {},
		vehicle = {
			enable = false,
			buttonSize = 40,
			buttonSpacing = 2,
			buttonsPerRow = 7,
			hotkeytext = true,
			hotkeyFont = 'Homespun',
			hotkeyFontSize = 10,
			hotkeyFontOutline = 'MONOCHROMEOUTLINE',
			useHotkeyColor = true,
			hotkeyColor = { r = 1, g = 1, b = 1, a = 1 },
			hotkeyTextPosition = 'TOPRIGHT',
			hotkeyTextXOffset = 0,
			hotkeyTextYOffset = -3,
		},
	},
	--Armory
	armory = {
		character = {
			appearance = {
				enable = false,
				style = 'ICON',
				texture = 'ANCHOR',
				customTexture = '',
				size = 14,
				anchor = 'TOPLEFT',
				xOffset = 1,
				yOffset = -1,
				thickness = 2,
				barLength = 24,
				color = { r = 1, g = 0.3, b = 1, a = 1 },
				hiddenColor = { r = 0.6, g = 0.6, b = 0.6, a = 1 },
				showTooltip = true,
				showHidden = true,
				showIllusions = true,
				illusionSize = 12,
				illusionAnchor = 'TOPRIGHT',
				illusionXOffset = -1,
				illusionYOffset = -1,
				illusionColor = { r = 1, g = 1, b = 1, a = 1 },
			},
			warningIndicator = WarningIndicatorDefaults(),
			controls = { enable = false, anchor = 'DEFAULT', x = 0, y = 0, visibility = 'ALWAYS' },
			modelStyle = {
				hideStatsPanel = false,
				statsPanelHeight = 'DEFAULT',
				enable = true,
				border = false,
				borderStyle = 'DEFAULT',
				alpha = 0.15,
				thickness = 1,
				customColors = false,
				borderColor = { r = 0.3, g = 0.3, b = 0.3, a = 1 },
				fillColor = { r = 0.1, g = 0.6, b = 0.9, a = 0.15 },
				backgroundImage = 'CLASS',
				customTexture = '',
				imageAlpha = 0.85,
				imageDim = 0.25,
				edgeSides = 0,
				edgeTop = 0,
				edgeBottom = 0,
				edgeWidth = 0.3,
				imageFit = 'CROP',
				imageAspect = 1,
				imagePanX = 0.5,
				imagePanY = 0.5,
				insetLeft = 0,
				insetRight = 0,
				insetTop = 0,
				insetBottom = 0,
				hideModelBackdrop = false,
				coverage = 'MODEL',
				areaLeft = 0,
				areaRight = 0,
				areaTop = 0,
				areaBottom = 0,
				artAnchor = 'CENTER',
				artWidth = 0,
				artHeight = 0,
				artX = 0,
				artY = 0,
			},
			stats = {
				enable = false,
				rows = {},
				decimals = 1,
				rowShading = true,
				shadingOpacity = 1,
				headerStyle = 'DEFAULT',
				categorySpacing = 0,
				font = 'PT Sans Narrow',
				fontSize = 12,
				fontStyle = 'OUTLINE',
				resistances = { font = 'PT Sans Narrow', fontSize = 12, fontStyle = 'OUTLINE', spacing = 1 },
				headers = { enable = false, font = 'PT Sans Narrow', fontSize = 12, fontStyle = 'OUTLINE', classColor = false, classLightness = 0, color = { r = 1, g = 1, b = 1, a = 1 } },
				labels = { enable = false, font = 'PT Sans Narrow', fontSize = 12, fontStyle = 'OUTLINE', color = { r = 1, g = 0.82, b = 0, a = 1 } },
				values = { enable = false, font = 'PT Sans Narrow', fontSize = 12, fontStyle = 'OUTLINE', color = { r = 1, g = 1, b = 1, a = 1 } },
				averageItemLevel = {
					enable = true, display = E.Mists and 'ROW' or 'LARGE', mode = 'both', hideDuplicates = true, labeledColumns = false, decimals = 2,
					font = 'PT Sans Narrow', fontSize = E.Mists and 12 or 20, fontStyle = 'OUTLINE', alpha = 1,
					equippedColorMode = 'CUSTOM', color = { r = 1, g = 1, b = 1 },
					overallColorMode = 'CUSTOM', overallColor = { r = 1, g = 1, b = 1 },
					paddingTop = 0, paddingBottom = 0,
					gradient = true, gradientWidth = 160, gradientHeight = 29, gradientColor = { r = 1, g = 1, b = 1, a = 0.15 },
				},
			},
			identity = IdentityDefaults(),
			quality = { enable = false, alpha = 0.8, weapons = {} },
			decoration = SlotDecorationDefaults(),
			durability = {
				enable = false,
				style = 'TEXT',
				threshold = 100,
				format = 'PERCENT',
				decimals = 0,
				showText = false,
				mouseover = false,
				font = 'PT Sans Narrow',
				fontSize = 10,
				fontStyle = 'OUTLINE',
				textWidth = 96,
				colorText = false,
				textOnly = { anchor = 'TOP', xOffset = 0, yOffset = -2, rotation = 0 },
				barText = { anchor = 'CENTER', xOffset = 0, yOffset = 0, rotation = 0 },
				bar = { anchor = 'INSIDE', thickness = 5, gap = 2, length = 0, xOffset = 0, yOffset = 0, reverse = false, mouseover = false },
				barTexture = 'ElvUI Norm',
				backgroundAlpha = 0.35,
				colors = { bad = { r = 1, g = 0.2, b = 0.2 }, neutral = { r = 1, g = 0.82, b = 0 }, good = { r = 0.2, g = 1, b = 0.2 } },
				weapons = {},
			},
			enable = false,
			ilvl = ItemLevelDefaults(),
			enchant = EnchantDefaults(),
			gem = GemDefaults(),
		},
		inspect = {
			identity = IdentityDefaults(),
			raidProgress = { enable = false },
			appearance = {
				enable = false,
				style = 'ICON',
				texture = 'ANCHOR',
				customTexture = '',
				size = 14,
				anchor = 'TOPLEFT',
				xOffset = 1,
				yOffset = -1,
				thickness = 2,
				barLength = 24,
				color = { r = 1, g = 0.3, b = 1, a = 1 },
				hiddenColor = { r = 0.6, g = 0.6, b = 0.6, a = 1 },
				showTooltip = true,
				showHidden = true,
				showIllusions = true,
				illusionSize = 12,
				illusionAnchor = 'TOPRIGHT',
				illusionXOffset = -1,
				illusionYOffset = -1,
				illusionColor = { r = 1, g = 1, b = 1, a = 1 },
				collection = {
					enable = false,
					showTooltip = true,
					onlyUncollected = true,
					size = 6,
					anchor = 'BOTTOMRIGHT',
					xOffset = -1,
					yOffset = 1,
					color = { r = 1, g = 0.5, b = 0, a = 1 },
					collectedColor = { r = 0.2, g = 1, b = 0.2, a = 1 },
				},
			},
			warningIndicator = WarningIndicatorDefaults(),
			controls = { enable = false, anchor = 'DEFAULT', x = 0, y = 0, visibility = 'ALWAYS' },
			modelStyle = {
				enable = false,
				border = true,
				borderStyle = 'DEFAULT',
				alpha = 0.15,
				thickness = 1,
				customColors = false,
				borderColor = { r = 0.3, g = 0.3, b = 0.3, a = 1 },
				fillColor = { r = 0.1, g = 0.6, b = 0.9, a = 0.15 },
				backgroundImage = 'NONE',
				customTexture = '',
				imageAlpha = 0.85,
				imageDim = 0.25,
				edgeSides = 0,
				edgeTop = 0,
				edgeBottom = 0,
				edgeWidth = 0.3,
				imageFit = 'CROP',
				imageAspect = 1,
				imagePanX = 0.5,
				imagePanY = 0.5,
				insetLeft = 0,
				insetRight = 0,
				insetTop = 0,
				insetBottom = 0,
				hideModelBackdrop = false,
				coverage = 'MODEL',
				areaLeft = 0,
				areaRight = 0,
				areaTop = 0,
				areaBottom = 0,
				artAnchor = 'CENTER',
				artWidth = 0,
				artHeight = 0,
				artX = 0,
				artY = 0,
			},
			quality = { enable = false, alpha = 0.8, weapons = {} },
			decoration = SlotDecorationDefaults(),
			enable = false,
			ilvl = ItemLevelDefaults(true),
			enchant = EnchantDefaults(),
			gem = GemDefaults(),
		},
	},
	--Backgrounds
	backgrounds = {},
	bags = {
		equipmentmanager = {
			enable = false,
			size = 14,
			point = 'TOPRIGHT',
			xOffset = -1,
			yOffset = -1,
			icon = 'CHECKMARK',
			customTexture = '',
			color = {
				r = 1,
				g = 0.82,
				b = 0,
				a = 1,
			},
		},
	},
	--Chat
	chat = {
		guildmaster = false,
		dpsSpam = false,
		textureAlpha = {
			enable = false,
			alpha = 0.5,
		},
		combathide = 'NONE',
		petbattlehide = 'NONE',
		justify = {
			enable = false,
			frame1 = 'LEFT',
			frame2 = 'LEFT',
			frame3 = 'LEFT',
			frame4 = 'LEFT',
			frame5 = 'LEFT',
			frame6 = 'LEFT',
			frame7 = 'LEFT',
			frame8 = 'LEFT',
			frame9 = 'LEFT',
			frame10 = 'LEFT',
		},
		invite = {
			altInv = false,
			invLinks = false,
			keys = 'invite',
		},
	},
	--Databars
	databars = {
		experience = {
			longtext = false,
			chatfilter = {
				enable = false,
				iconsize = 12,
			},
		},
		reputation = {
			chatfilter = {
				enable = false,
				iconsize = 12,
			},
			longtext = false,
		},
		honor = {
			longtext = false,
			chatfilter = {
				enable = false,
				iconsize = 12,
			},
		},
		azerite = {
			longtext = false,
		},
	},
	--SNL Datatexts
	dt = {
		currency = {
			label = '',
			noLabel = false,
			mode = 'gold',
			ids = {},
			settings = {},
			goals = {},
			goalBar = true,
			goalRemaining = true,
			goalPanel = false,
			goalColor = { r = 0.3, g = 0.75, b = 1 },
			goalCompleteColor = { r = 0.35, g = 1, b = 0.4 },
			showIcons = true,
			showGold = false,
			short = false,
			hideHints = false,
			gold = {
				format = 'BLIZZARD',
				tooltipFormat = 'panel',
				coins = true,
				enable = true,
				session = true,
				characters = true,
				sort = 'balance',
				limit = 5,
				totals = true,
				factions = true,
				warband = true,
				token = true,
				grays = false,
			},
			tooltip = {
				enable = true,
				ids = {},
				panel = true,
				watched = true,
				elvui = true,
				hideZero = true,
				headers = true,
				icons = true,
				caps = true,
				details = false,
				limit = 12,
			},
		},
		friends = {
			--*  General Settings
			label = '',
			noLabel = false,
			useIcon = false,
			totals = false,
			onePerAccount = false,
			favorites = true,
			groups = true,
			nicknames = true,
			hideRealID = false,
			hideNotes = false,
			hide_hintline = false,
			combat = false,
			hide_titleline = false,
			--*  Hide By Clients
			hideWoW = false, --WoW Retail
			hideWoWClassic = false, --WoW Classic
			hideApp = false, --Launcher
			hideBSAp = false, --Mobile
			hideD3 = false, --Diablo 3
			hideWTCG = false, --Hearthstone
			hideHero = false, --Heros of the Storm
			hidePro = false, --Overwatch
			hideS1 = false, --Starcraft
			hideS2 = false, --Starcraft 2
			hideVIPR = false, --COD: Black Ops 4
			hideODIN = false, --COD: Modern Warfare
			hideLAZR = false, --COD: Modern Warfare 2
			--*  Hide By Status
			hideAFK = false,
			hideDND = false,
		},
		guild = {
			label = '',
			noLabel = false,
			useIcon = false,
			combat = false,
			hide_gmotd = false,
			hide_guild_onotes = false,
			hide_guildname = false,
			hide_hintline = false,
			hide_titleline = false,
			sortGuild = 'TOONNAME',
			totals = false,
			onoteColor = { r = 0, g = 1, b = 0 },
			noteColor = { r = 1, g = 1, b = 0 },
		},
		itemlevel = {
			label = '',
			noLabel = false,
			display = 'both',
			decimals = 0,
			gearList = true,
			issuesOnly = false,
			warningIcons = true,
			gearSummary = false,
		},
		raidprogress = {
			label = '',
			noLabel = false,
			raid = 0,
			difficulty = 0,
			allDifficulties = true,
			hideHints = false,
		},
		regen = { label = '', noLabel = false, short = false },
		time = { localTime = true, hour24 = true },
		version = { label = '', noLabel = false },
	},
	friendsList = {
		enable = false,
		nameMode = 'CHARACTER_FIRST',
		classColor = true,
		levelColor = true,
		zoneColor = true,
		showRealm = true,
		showProject = true,
		gameIcon = 'BLIZZARD',
		factionIcon = 'sltheme',
		showLastOnline = true,
		hideRealID = true,
		notes = 'TOOLTIP',
		noteColor = { r = 1, g = 0.84, b = 0.45 },
		highlightZone = true,
		highlightGroup = true,
		statusStyle = 'STRIPE',
		online = { r = 0.35, g = 0.85, b = 0.50 },
		away = { r = 1, g = 0.74, b = 0.24 },
		busy = { r = 1, g = 0.32, b = 0.32 },
		offline = { r = 0.52, g = 0.55, b = 0.60 },
		name = { font = 'PT Sans Narrow', fontSize = 14, fontOutline = 'OUTLINE' },
		info = { font = 'PT Sans Narrow', fontSize = 12, fontOutline = 'NONE' },
	},
	--Legacy
	legacy = {
		garrison = {
			autoOrder = {
				enable = false,
				autoWar = false,
				autoTrade = false,
				autoShip = false,
			},
			toolbar = {
				buttonsize = 30,
				active = true,
				enable = false,
			},
		},
		orderhall = {
			autoOrder = {
				enable = false,
				autoEquip = false,
			},
		},
		warcampaign = {
			autoOrder = {
				enable = false,
			},
		},
	},
	--LFR options
	lfr = { enabled = false, showBosses = false, maxRows = 12 },
	--Loot
	loot = {
		enable = false,
		autoroll = {
			enable = true,
			autode = false,
			autogreed = false,
			autoqlty = 2,
		},
		looticons = {
			enable = false,
			position = 'LEFT',
			size = 12,
			channels = {
				CHAT_MSG_BN_WHISPER = false,
				CHAT_MSG_BN_WHISPER_INFORM = false,
				CHAT_MSG_CHANNEL = false,
				CHAT_MSG_EMOTE = false,
				CHAT_MSG_GUILD = false,
				CHAT_MSG_INSTANCE_CHAT = false,
				CHAT_MSG_INSTANCE_CHAT_LEADER = false,
				CHAT_MSG_LOOT = true,
				CHAT_MSG_OFFICER = false,
				CHAT_MSG_PARTY = false,
				CHAT_MSG_PARTY_LEADER = false,
				CHAT_MSG_RAID = false,
				CHAT_MSG_RAID_LEADER = false,
				CHAT_MSG_RAID_WARNING = false,
				CHAT_MSG_SAY = false,
				CHAT_MSG_SYSTEM = true,
				CHAT_MSG_WHISPER = false,
				CHAT_MSG_WHISPER_INFORM = false,
				CHAT_MSG_YELL = false,
			},
		},
	},
	-- Media
	media = {
		roleIcons = {
			style = 'ElvUI',
			unitframe = false,
			chat = false,
			raidUtility = false,
			raidRoster = false,
		},
	},
	--Minimap Module
	minimap = {
		rectangle = false,
		coords = {
			enable = false,
			mouseover = false,
			xOffset = 0,
			yOffset = 0,
			format = '%.0f',
			font = 'PT Sans Narrow',
			fontSize = 12,
			fontOutline = 'OUTLINE',
			throttle = 0.2,
			color = { r = 1, g = 1, b = 1, a = 1 },
		},
		instance = {
			enable = false,
			xoffset = -10,
			yoffset = 0,
			onlyNumber = false,
			font = 'PT Sans Narrow',
			fontSize = 12,
			fontOutline = 'OUTLINE',
		},
	},
	locationPanel = {
		enable = false,
		autowidth = false,
		width = 200,
		height = 21,
		bindings = {
			map = 'LeftButton',
			travel = 'RightButton',
			link = 'SHIFT-LeftButton',
			options = 'MiddleButton',
			waypoint = 'NONE',
		},
		template = 'Transparent',
		font = 'PT Sans Narrow',
		fontSize = 12,
		fontOutline = 'OUTLINE',
		throttle = 0.2,
		display = 'ZONE_SUBZONE',
		separator = ': ',
		customSeparator = ' • ',
		colorType = 'REACTION',
		customColor = { r = 1, g = 1, b = 1 },
		subzoneColorType = 'DEFAULT',
		subzoneCustomColor = { r = 1, g = 1, b = 1 },
		showLevels = false,
		showInstance = true,
		compact = false,
		combathide = false,
		orderhallhide = false,
		mouseover = false,
		coords = {
			format = '%.0f',
			enable = true,
			labels = false,
			font = 'PT Sans Narrow',
			fontSize = 12,
			fontOutline = 'OUTLINE',
			colorType = 'DEFAULT',
			customColor = { r = 1, g = 1, b = 1 },
		},
		tooltip = {
			enable = true,
			zone = true,
			subzone = true,
			continent = true,
			levels = true,
			territory = true,
			coordinates = true,
			hearthstone = true,
			zones = true,
			dungeons = true,
			entrances = true,
			limit = 5,
			hideHints = false,
		},
		travel = {
			enable = true,
			waypointProvider = 'AUTO',
			showBind = true,
			widthMode = 'AUTO',
			customWidthValue = 200,
			direction = 'AUTO',
			justify = 'LEFT',
			nameMode = 'AUTO',
			cooldownMode = 'DIM',
			cdFormat = 'TIME',
			font = 'PT Sans Narrow',
			fontSize = 12,
			fontOutline = 'OUTLINE',
			headerFont = 'PT Sans Narrow',
			headerFontSize = 12,
			headerFontOutline = 'OUTLINE',
			iconSize = 16,
			cropIcons = true,
			colorType = 'DEFAULT',
			customColor = { r = 1, g = 1, b = 1 },
			headerColor = { r = 1, g = 0.82, b = 0 },
			cooldownColor = { r = 1, g = 0.55, b = 0.2 },
			categoryOrder = {},
			customOrder = {},
			lists = {
				items = { sort = 'DEFAULT', order = {} },
				hearthstones = { sort = 'CUSTOM', order = {} },
				engineering = { sort = 'DEFAULT', order = {} },
				spells = { sort = 'DEFAULT', order = {} },
				challenge = { sort = E.Retail and 'SEASON' or 'DEFAULT', order = {} },
				teleports = { sort = 'DEFAULT', order = {} },
				portals = { sort = 'DEFAULT', order = {} },
			},
			collapsed = {},
			favorites = {},
			hidden = {},
			labels = {},
			showHearthstones = true,
			randomHearthstone = false,
			showItems = true,
			showToys = true,
			showSpells = true,
			showTeleports = true,
			showPortals = true,
			showDungeons = true,
			showEngineer = true,
			showCustom = true,
		},
	},
	--Misc
	misc = {
		viewport = {
			enable = false,
			left = 0,
			right = 0,
			top = 0,
			bottom = 0,
		},
	},
	--Nameplate Options
	nameplates = {
		threat = {
			enable = false,
			font = 'PT Sans Narrow',
			fontOutline = 'OUTLINE',
			size = 12,
			xoffset = 1,
			yoffset = 2,
		},
		targetcount = {
			enable = false,
			font = 'PT Sans Narrow',
			fontOutline = 'OUTLINE',
			size = 12,
			xoffset = 1,
			yoffset = 2,
		},
	},
	objectiveTracker = {
		accents = { enable = false, color = { r = 0.58, g = 0.31, b = 0.84, a = 0.8 }, height = 1 },
	},
	professions = {
		processing = {
			enable = false,
			highlight = 'HOVER',
			excludeSets = false,
			useExclusions = true,
			actionColors = {
				disenchant = { 0.6, 0.4, 1, 1 },
				mill = { 0.2, 1, 0.3, 1 },
				prospect = { 1, 0.65, 0.15, 1 },
				lockpick = { 0.1, 0.8, 1, 1 },
				key = { 0.1, 0.8, 1, 1 },
			},
			slotGlow = { enable = true, style = 'Pixel Glow', useColor = true, useActionColor = true, color = { 0.1, 1, 0.3, 1 }, lines = 8, speed = 0.25, size = 2, duration = 1, startAnimation = false, frameLevel = 8 },
			actionGlow = { enable = true, style = 'Autocast Shine', useColor = true, useActionColor = true, color = { 1, 0.82, 0, 1 }, lines = 8, speed = 0.25, size = 2, duration = 1, startAnimation = false, frameLevel = 8 },
		},
		fishing = {
			easyCast = false,
			autoLoot = false,
			useLure = false,
		},
	},
	--Quests
	quests = {
		rewardHint = false,
	},
	--PvP
	pvp = {
		autorelease = false,
		rebirth = true,
		duels = {
			regular = false,
			pet = false,
			announce = false,
		},
	},
	--Raid Markers
	raidmarkers = {
		enable = false,
		visibility = 'DEFAULT',
		customVisibility = '[noexists, nogroup] hide; show',
		backdrop = false,
		buttonSize = 22,
		spacing = 2,
		orientation = 'HORIZONTAL',
		modifier = 'shift-',
		reverse = false,
		mouseover = false,
		notooltip = false,
	},
	--AFK
	afk = {
		enable = false,
		dim = 0.15,
		text = {},
		panels = {},
		classColor = true,
		accentColor = { r = 0.62, g = 0.82, b = 0.17, a = 1 },
		graphics = {},
		identity = {
			name = {
				enable = true,
				format = 'FULL',
				font = 'PT Sans Narrow',
				fontSize = 20,
				fontOutline = 'OUTLINE',
				color = { r = 1, g = 1, b = 1, a = 1 },
				classColor = true,
				align = 'LEFT',
				parent = 2,
				point = 'LEFT',
				relativePoint = 'LEFT',
				xOffset = 24,
				yOffset = 28,
				width = 400,
			},
			realm = {
				enable = false,
				font = 'PT Sans Narrow',
				fontSize = 14,
				fontOutline = 'OUTLINE',
				color = { r = 1, g = 1, b = 1, a = 1 },
				classColor = false,
				align = 'LEFT',
				parent = 2,
				point = 'LEFT',
				relativePoint = 'LEFT',
				xOffset = 24,
				yOffset = -18,
				width = 400,
			},
			guild = {
				enable = true,
				font = 'PT Sans Narrow',
				fontSize = 16,
				fontOutline = 'OUTLINE',
				color = { r = 1, g = 1, b = 1, a = 1 },
				classColor = false,
				align = 'LEFT',
				parent = 2,
				point = 'LEFT',
				relativePoint = 'LEFT',
				xOffset = 24,
				yOffset = 4,
				width = 400,
				showNoGuild = false,
			},
			rank = {
				enable = false,
				font = 'PT Sans Narrow',
				fontSize = 14,
				fontOutline = 'OUTLINE',
				color = { r = 1, g = 1, b = 1, a = 1 },
				classColor = false,
				align = 'LEFT',
				parent = 2,
				point = 'LEFT',
				relativePoint = 'LEFT',
				xOffset = 24,
				yOffset = -44,
				width = 400,
			},
			title = {
				enable = false,
				font = 'PT Sans Narrow',
				fontSize = 14,
				fontOutline = 'OUTLINE',
				color = { r = 1, g = 1, b = 1, a = 1 },
				classColor = false,
				align = 'LEFT',
				parent = 2,
				point = 'LEFT',
				relativePoint = 'LEFT',
				xOffset = 24,
				yOffset = 50,
				width = 400,
			},
		},
		model = {
			enable = true,
			pose = 'STAND',
			loop = true,
			rotation = 340,
			zoom = 1,
			alpha = 1,
			parent = 0,
			point = 'BOTTOMRIGHT',
			relativePoint = 'BOTTOMRIGHT',
			xOffset = -32,
			yOffset = 0,
			width = 400,
			height = 620,
		},
	},
	--Skins
	skins = {
		petbattles = {
			enable = false,
		},
		merchant = {
			enable = false,
			rows = 8,
			width = 420,
			list = {
				nameFont = 'PT Sans Narrow',
				nameSize = 13,
				nameOutline = 'OUTLINE',
				subFont = 'PT Sans Narrow',
				subSize = 12,
				subOutline = 'OUTLINE',
			},
		},
		questguru = {
			enable = false,
		},
		talkinghead = {
			hide = false,
		},
	},
	--Tooltip
	tooltip = {
		showFaction = false,
		alwaysCompareItems = false,
		raidProgress = {
			enable = false,
			modifier = 'SHIFT',
			allDifficulties = false,
			hideZero = true,
			shortNames = false,
			scope = 'DEFAULT',
			raids = {},
		},
	},
	--UI Buttons
	uibuttons = {
		enable = false,
		useIcons = true,
		style = 'classic',
		strata = 'MEDIUM',
		level = 5,
		transparent = 'Default',
		layout = {
			classic = { order = {}, hidden = {} },
			dropdown = { order = {}, hidden = {} },
			addons = { order = {}, hidden = {} },
		},
		size = 17,
		mouse = false,
		menuBackdrop = false,
		dropdownBackdrop = false,
		orientation = 'vertical',
		spacing = 3,
		point = 'TOPLEFT',
		anchor = 'TOPRIGHT',
		xoffset = 0,
		yoffset = 0,
		customroll = {
			min = '1',
			max = '50',
		},
		Config = {
			enabled = false,
			called = 'Reload',
		},
		Addon = {
			enabled = false,
			called = 'Manager',
		},
		Status = {
			enabled = false,
			called = 'AFK',
		},
		Roll = {
			enabled = false,
			called = 'Hundred',
		},
	},
	-- Unit frames
	unitframe = {
		statusbarTextures = {
			aurabar = {
				enable = false,
				texture = 'ElvUI Norm',
			},
			castbar = {
				enable = false,
				texture = 'ElvUI Norm',
			},
			classbar = {
				enable = false,
				texture = 'ElvUI Norm',
			},
			powerbar = {
				enable = false,
				texture = 'ElvUI Norm',
			},
		},
		units = {
			--* Individual Units
			player = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				pvpicontext = {
					level = {
						enable = false,
						anchorPoint = 'TOP',
						xOffset = 1,
						yOffset = 5,
						font = 'PT Sans Narrow',
						fontSize = 12,
						fontOutline = 'THICKOUTLINE',
					},
					timer = {
						enable = false,
						anchorPoint = 'BOTTOM',
						xOffset = 1,
						yOffset = -6,
						font = 'PT Sans Narrow',
						fontSize = 13,
						fontOutline = 'THICKOUTLINE',
					},
				},
			},
			target = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
				pvpicontext = {
					level = {
						enable = false,
						anchorPoint = 'TOP',
						xOffset = 1,
						yOffset = 5,
						font = 'PT Sans Narrow',
						fontSize = 12,
						fontOutline = 'THICKOUTLINE',
					},
				},
			},
			targettarget = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			targettargettarget = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			focus = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			focustarget = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			pet = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
			},
			--* Group Units
			party = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			raid1 = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			raid2 = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			raid3 = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			tank = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			assist = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
			arena = {
				deathIndicator = CopyTable(sharedIndicatorOptions),
				offlineIndicator = CopyTable(sharedIndicatorOptions),
			},
		},
	},
}

-- Fixed equipment slots belong to the registered profile schema.
local weaponAnchors = { [16] = 'LEFT', [17] = (E.Retail or E.Mists) and 'RIGHT' or 'TOP', [18] = 'RIGHT' }
for _, page in pairs(P.snl.armory) do
	page.ilvl.sideSlots = { anchor = 'INNER_CENTER', xOffset = 0, yOffset = 0, fontSize = 12, rotation = 0, mirrorAnchor = false, mirrorRotation = false }
	page.gem.sideSlots = { anchor = 'BOTTOM', xOffset = 0, yOffset = 0, size = 12, spacing = 2 }
	page.quality.sideSlots = { anchor = 'OUTSIDE', gap = 2, xOffset = 0, yOffset = 0, thickness = 2, length = 0 }
	for slotID = 16, 18 do
		page.ilvl.weapons[slotID] = CopyTable(page.ilvl.sideSlots)
		page.ilvl.weapons[slotID].anchor = 'BELOW'
		page.gem.weapons[slotID] = CopyTable(page.gem.sideSlots)
		page.quality.weapons[slotID] = CopyTable(page.quality.sideSlots)
		page.quality.weapons[slotID].anchor = 'BOTTOM'
		page.enchant.weapons[slotID] = { anchor = weaponAnchors[slotID], rotation = 0, mirrorRotation = false, alignTextStarts = false, xOffset = 0, yOffset = 0, fontSize = 10, width = 200 }
		page.warningIndicator.weapons[slotID] = { anchor = 'BOTTOMLEFT', size = 16, texture = 'WARNING', xOffset = 1, yOffset = 1, mirrorX = false }
		page.warningIndicator.bar.weapons[slotID] = { anchor = 'TOP', thickness = 4, length = 0, xOffset = 0, yOffset = 0 }
	end
end
for slotID = 16, 18 do
	local durability = P.snl.armory.character.durability
	local slot = { bar = CopyTable(durability.bar), textOnly = CopyTable(durability.textOnly), barText = CopyTable(durability.barText) }
	for _, key in ipairs({ 'showText', 'mouseover', 'format', 'decimals', 'fontSize', 'textWidth' }) do slot[key] = durability[key] end
	slot.bar.anchor = 'TOP'
	durability.weapons[slotID] = slot
end

-- Appearance defaults also seed user-created panel records.
local AFKAppearanceDefaults = {
	borderStyle = 'PIXEL',
	borderSize = 1,
	background = 'S&L Solid',
	backgroundTile = false,
	tileSize = 32,
	backgroundInset = 0,
	backgroundAlpha = 1,
	borderAlpha = 1,
	useTheme = true,
	color = { r = 0.06, g = 0.07, b = 0.09, a = 0.8 },
	borderColor = { r = 0.2, g = 0.2, b = 0.2, a = 1 },
}
for _, key in ipairs({ 'clock', 'timer', 'reminders' }) do
	local config = {
		enable = true,
		font = 'PT Sans Narrow',
		fontOutline = 'OUTLINE',
		fontSize = key == 'clock' and 28 or key == 'timer' and 20 or 17,
		color = { r = 1, g = 1, b = 1, a = 1 },
		align = 'CENTER',
		parent = 1,
		point = key == 'reminders' and 'BOTTOM' or 'TOP',
		relativePoint = key == 'reminders' and 'BOTTOM' or 'TOP',
		xOffset = 0,
		yOffset = key == 'clock' and -22 or key == 'timer' and -60 or 14,
		width = 584,
		height = key == 'reminders' and 50 or key == 'timer' and 32 or 40,
		backdrop = CopyTable(AFKAppearanceDefaults),
	}
	config.backdrop.alpha = 0
	if key == 'clock' then
		config.showDate, config.showTime, config.hour24 = true, true, true
	end
	if key == 'reminders' then
		config.interval = 15
	end
	P.snl.afk.text[key] = config
end

-- Default layout. User-created records use complete copies of these templates.
-- Deleted default records keep a tombstone so AceDB cannot recreate them.
for index = 1, 2 do
	P.snl.afk.panels[index] = {
		name = index == 1 and L['Top'] or L['Bottom'],
		enable = true,
		deleted = false,
		point = index == 1 and 'TOP' or 'BOTTOM',
		relativePoint = index == 1 and 'TOP' or 'BOTTOM',
		xOffset = 0,
		yOffset = 0,
		fullWidth = true,
		fullHeight = false,
		width = 400,
		height = index == 1 and 160 or 120,
		accent = true,
		accentEdge = index == 1 and 'BOTTOM' or 'TOP',
		fade = true,
		slide = index == 1 and 'TOP' or 'BOTTOM',
		duration = 0.6,
		delay = 0,
		distance = 160,
	}
	for key, value in pairs(AFKAppearanceDefaults) do
		P.snl.afk.panels[index][key] = type(value) == 'table' and CopyTable(value) or value
	end
end

for index = 1, 3 do
	P.snl.afk.graphics[index] = {
		name = '',
		enable = true,
		deleted = false,
		parent = index == 1 and 2 or 1,
		kind = index == 1 and 'slLogo' or index == 2 and 'class' or 'race',
		style = index == 1 and 'original' or 'sltheme',
		expansion = 'df',
		faction = 'PLAYER',
		path = '',
		point = index == 1 and 'CENTER' or index == 2 and 'LEFT' or 'RIGHT',
		relativePoint = index == 1 and 'CENTER' or index == 2 and 'LEFT' or 'RIGHT',
		xOffset = index == 2 and 40 or index == 3 and -40 or 0,
		yOffset = 0,
		width = index == 1 and 240 or 128,
		height = 128,
		rotation = 0,
		fit = 'FREE',
		layer = 'OVERLAY',
		aspect = 1,
		inset = 0,
		mirrorX = false,
		mirrorY = false,
		color = { r = 1, g = 1, b = 1, a = 1 },
	}
end
