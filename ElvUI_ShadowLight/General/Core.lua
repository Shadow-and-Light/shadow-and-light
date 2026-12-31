local E, _, V, P, G = unpack(ElvUI)
local L = E.Libs.ACL:GetLocale('ElvUI', E.global.general.locale)
local EP = LibStub('LibElvUIPlugin-1.0')
local AddOnName, Engine = ...

local _G = _G
local format, tonumber = format, tonumber
local GetAddOnMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata

--GLOBALS: hooksecurefunc, LibStub, GetAddOnMetadata, CreateFrame, BINDING_HEADER_SLE

local SNL = LibStub('AceAddon-3.0'):NewAddon(AddOnName, 'AceConsole-3.0')

SNL.version = GetAddOnMetadata(AddOnName, 'Version')
if not SNL.version or SNL.version:find('@', 1, true) then
	SNL.version = (GetAddOnMetadata(AddOnName, 'X-PreviousVersion') or '4.92') .. '-git'
end
SNL.Title = format('|cff9482c9%s|r', 'Shadow & Light')

_G.ElvDB = ElvDB or {}
_G.ElvDB.SNLAlpha = false
--@alpha@
_G.ElvDB.SNLAlpha = true
--@end-alpha@

SNL.elvV = tonumber(E.version)
SNL.elvR = tonumber(GetAddOnMetadata(AddOnName, 'X-ElvVersion'))

-- Keep the engine slots in the same order for every module.
Engine[1] = SNL
Engine[2] = {} -- Toolkit
Engine[3] = E
Engine[4] = L
Engine[5] = V
Engine[6] = P
Engine[7] = G
_G[AddOnName] = Engine

SNL.Actionbars = SNL:NewModule('Actionbars', 'AceEvent-3.0')
SNL.Backgrounds = SNL:NewModule('Backgrounds', 'AceEvent-3.0')
SNL.BagInfo = SNL:NewModule('BagInfo', 'AceEvent-3.0')
SNL.BlizzRaid = SNL:NewModule('BlizzRaid', 'AceEvent-3.0')
SNL.Chat = SNL:NewModule('Chat', 'AceEvent-3.0')
SNL.DataBars = SNL:NewModule('DataBars', 'AceEvent-3.0')
SNL.Datatexts = SNL:NewModule('Datatexts')
SNL.DedicatedVehicleBar = SNL:NewModule('DedicatedVehicleBar', 'AceEvent-3.0')
SNL.Dropdowns = SNL:NewModule('Dropdowns', 'AceEvent-3.0', 'AceHook-3.0')
SNL.Fishing = SNL:NewModule('Fishing')
SNL.FriendsList = SNL:NewModule('FriendsList', 'AceEvent-3.0')
SNL.InstDif = SNL:NewModule('InstDif')
SNL.LocationPanel = SNL:NewModule('LocationPanel', 'AceTimer-3.0', 'AceEvent-3.0')
SNL.Loot = SNL:NewModule('Loot', 'AceEvent-3.0')
SNL.Media = SNL:NewModule('Media')
SNL.Minimap = SNL:NewModule('Minimap')
SNL.Movers = SNL:NewModule('Movers')
SNL.Nameplates = SNL:NewModule('Nameplates', 'AceEvent-3.0', 'AceTimer-3.0')
SNL.ObjectiveTracker = SNL:NewModule('ObjectiveTracker', 'AceEvent-3.0')
SNL.Professions = SNL:NewModule('Professions', 'AceEvent-3.0')
SNL.PVP = SNL:NewModule('PVP', 'AceEvent-3.0')
SNL.Quests = SNL:NewModule('Quests', 'AceEvent-3.0')
SNL.RaidMarkers = SNL:NewModule('RaidMarkers')
SNL.RectangleMinimap = SNL:NewModule('RectangleMinimap', 'AceEvent-3.0')
SNL.Screensaver = SNL:NewModule('Screensaver', 'AceEvent-3.0')
SNL.Skins = SNL:NewModule('Skins')
SNL.UIButtons = SNL:NewModule('UIButtons', 'AceEvent-3.0')
SNL.UnitFrames = SNL:NewModule('UnitFrames', 'AceEvent-3.0', 'AceTimer-3.0')
SNL.Viewport = SNL:NewModule('Viewport', 'AceEvent-3.0')

if E.Retail then
	SNL.GarrisonToolbar = SNL:NewModule('GarrisonToolbar', 'AceEvent-3.0')
	SNL.WorkOrders = SNL:NewModule('WorkOrders', 'AceEvent-3.0')
end

local function GetOptions()
	for index, func in ipairs(SNL.Configs) do
		local success, message = pcall(func)
		if not success then
			local found, handler = pcall(geterrorhandler)
			if found and type(handler) == 'function' then
				pcall(handler, 'Shadow & Light: options callback ' .. index .. ' failed: ' .. tostring(message))
			end
		end
	end
end

function SNL:ConfigCats() --Additional mover groups
	E:ConfigMode_AddGroup('S&L', L['S&L: All'])
	E:ConfigMode_AddGroup('S&L BG', L['S&L: Backgrounds'])
	E:ConfigMode_AddGroup('S&L MISC', L['S&L: Misc'])
end

--ElvUI's version check
if SNL.elvV < 11 or (SNL.elvV < SNL.elvR) then
	E:Delay(2, function()
		E:StaticPopup_Show('SNL_VERSION_MISMATCH')
	end) --Delay cause if I try to show it right away, then it wouldn't really show up
	return --Not loading shit if version is too old, prevents shit from being broken
end

function SNL:UpdateMedia()
	local db = E.db.snl
	if not db then
		return
	end

	local equipment = db.bags and db.bags.equipmentmanager and db.bags.equipmentmanager.color
	if type(equipment) == 'table' then
		E:UpdateClassColor(equipment)
	end
	-- Core media changes can recolor registered backdrops. Reapply the current
	-- armory theme/custom style; native orchestration coalesces visible refreshes.
	if SNL.initialized and SNL.Armory then
		SNL.Armory:ForUpdateAll()
	end
end

function SNL:Initialize()
	if SNL.initialized then
		return
	end
	local D = E:GetModule('Distributor')
	-- Keep local BattleTags, character GUIDs and group names out of exports.
	if D.blacklistedKeys then
		local global = D.blacklistedKeys.global
		global.snl = global.snl or {}
		global.snl.friendsList = true
	end
	D.GeneratedKeys.global.snl = {
		armory = { enchantText = { rules = true } },
		locationPanel = { custom = true },
		uibuttons = { shortcuts = true },
		customCurrencies = true,
		professions = { excludedItems = true },
	}
	D.GeneratedKeys.profile.snl = {
		actionbar = { checkedBars = true },
		armory = { character = { stats = { rows = true } } },
		equip = { rules = true },
		locationPanel = { travel = { lists = true, hidden = true, labels = true, categoryOrder = true, customOrder = true, favorites = true } },
		backgrounds = true,
		afk = { text = true, panels = true, graphics = true },
		dt = { currency = { ids = true, settings = true, tooltip = { ids = true } } },
		tooltip = { raidProgress = { raids = true } },
		uibuttons = { layout = true },
	}
	for _, page in ipairs({ 'character', 'inspect' }) do
		local armory = D.GeneratedKeys.profile.snl.armory
		armory[page] = armory[page] or {}
		for _, element in ipairs({ 'ilvl', 'enchant', 'gem', 'quality', 'durability', 'warningIndicator' }) do
			armory[page][element] = { weapons = true }
		end
		armory[page].warningIndicator.bar = { weapons = true }
	end
	D.GeneratedKeys.private.snl = { install_complete = true }

	SNL:ConfigCats()
	SNL.initialized = true
	SNL:InitializeModules()

	hooksecurefunc(E, 'UpdateAll', function()
		SNL:UpdateAll()
	end)
	hooksecurefunc(E, 'UpdateMedia', function()
		SNL:UpdateMedia()
	end)
	--Here goes installation script

	--Annoying message
	if E.db.general.loginmessage then
		SNL:Print(format(L['SLE_LOGIN_MSG'], E['media'].hexvaluecolor, SNL.version), 'info')
	end

	if ElvDB.SNLAlpha then
		SNL:Print(L['SNL_ALPHA_NOTICE'], 'info')
	end

	SNL:CyrillicsInit()
	SNL:LoadCommands()

	if not E.private.snl.install_complete then
		E.PluginInstaller:Queue(SNL.installTable)
	end

	EP:RegisterPlugin(AddOnName, GetOptions) --Registering as plugin
end

E.Libs.EP:HookInitialize(SNL, SNL.Initialize)
