local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local UB = SNL.UIButtons
local SendChatMessage = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
local LoadAddOn = C_AddOns and C_AddOns.LoadAddOn or UIParentLoadAddOn or LoadAddOn
local categories = { Config = 'SNL_UIBUTTONS_CONFIG', Addon = 'SNL_UIBUTTONS_ADDONS', Status = 'Status', Roll = 'SNL_UIBUTTONS_ROLL' }

function UB:RollBounds()
	local db = E.db.snl.uibuttons.customroll
	if E:IsSecretValue(db.min) or E:IsSecretValue(db.max) then
		return
	end
	local minimum, maximum = tonumber(db.min), tonumber(db.max)
	if not minimum or not maximum or minimum ~= minimum or maximum ~= maximum or minimum < 0 or maximum > 1000000 or minimum > maximum or minimum ~= math.floor(minimum) or maximum ~= math.floor(maximum) then
		return
	end
	return minimum, maximum
end

local function ManagerAvailable()
	if GameRulesUtil and type(GameRulesUtil.ShouldShowAddOns) == 'function' then
		local permitted = GameRulesUtil.ShouldShowAddOns()
		if E:IsSecretValue(permitted) or permitted ~= true then
			return false
		end
	end
	return (_G.AddonList and type(ShowUIPanel) == 'function' and type(HideUIPanel) == 'function') or (type(LoadAddOn) == 'function' and type(ShowUIPanel) == 'function' and type(HideUIPanel) == 'function')
end

local function Manager()
	if not _G.AddonList then
		if type(LoadAddOn) ~= 'function' then
			return false
		end
		pcall(LoadAddOn, 'Blizzard_AddOnList')
	end
	local frame = _G.AddonList
	if not frame then
		return false
	end
	if frame:IsShown() then
		HideUIPanel(frame)
	else
		ShowUIPanel(frame)
	end
	return true
end

local function BrokerLibrary()
	if E.Libs.LDB then
		return E.Libs.LDB
	end
	local stub = _G.LibStub
	if type(stub) == 'table' and type(stub.GetLibrary) == 'function' then
		return stub:GetLibrary('LibDataBroker-1.1', true)
	end
end

local brokerEvents = { 'LibDataBroker_DataObjectCreated', 'LibDataBroker_AttributeChanged__OnClick', 'LibDataBroker_AttributeChanged__type', 'LibDataBroker_AttributeChanged__icon', 'LibDataBroker_AttributeChanged__iconCoords' }
local watching

function UB:WatchLaunchers(enabled)
	local lib = enabled and BrokerLibrary() or nil
	if lib == watching then
		return
	end
	if watching then
		for _, event in ipairs(brokerEvents) do
			watching.UnregisterCallback(self, event)
		end
		watching = nil
	end
	if lib and lib.RegisterCallback and lib.UnregisterCallback then
		watching = lib
		for _, event in ipairs(brokerEvents) do
			lib.RegisterCallback(self, event, 'OnLauncherChanged')
		end
	end
end

local function IsLauncher(obj)
	return not E:IsSecretValue(obj) and type(obj) == 'table' and not E:IsSecretValue(obj.type) and obj.type == 'launcher' and not E:IsSecretValue(obj.OnClick) and type(obj.OnClick) == 'function'
end

-- Some addons publish their launcher after ADDON_LOADED or assign OnClick later.
function UB:OnLauncherChanged(event, name, obj, _, launcher)
	if event == 'LibDataBroker_AttributeChanged__icon' or event == 'LibDataBroker_AttributeChanged__iconCoords' then
		if E.db.snl.uibuttons.useIcons and not E:IsSecretValue(launcher) and launcher then
			self:RefreshLauncherIcons(launcher)
		end
		return
	end
	if not T.PublicText(name) then
		return
	end
	-- An unpinned launcher can add or remove the entire AddOns menu.
	local dropdown = E.db.snl.uibuttons.style == 'dropdown'
	if name == 'BigWigs' or (dropdown and (event ~= 'LibDataBroker_DataObjectCreated' or IsLauncher(obj))) then
		self:ForUpdateAll()
		return
	end
	for _, shortcut in ipairs(E.global.snl.uibuttons.shortcuts) do
		if shortcut.action == 'ldb:' .. name then
			self:ForUpdateAll()
			return
		end
	end
end

-- Only unprotected aliases registered by an addon. Never feed saved text to chat or macros.
local function RegisteredAlias(key, command)
	if type(key) ~= 'string' then
		return
	end
	local prefix, i = 'SLASH_' .. key, 1
	while _G[prefix .. i] do
		local alias = T.PublicText(_G[prefix .. i])
		if alias and alias:upper() == command then
			local secure, owner = issecurevariable(_G, prefix .. i)
			if not secure and T.PublicText(owner) and not owner:match('^Blizzard_') and type(SlashCmdList[key]) == 'function' then
				return SlashCmdList[key]
			end
			return
		end
		i = i + 1
	end
end

function UB:GetAddonCommand(text)
	if not T.PublicText(text) or not text:match('^/[%w_-]+$') or not SlashCmdList or not issecurevariable then
		return
	end
	local command = text:upper()
	if IsSecureCmd and IsSecureCmd(command) then
		return
	end
	local key = hash_ChatTypeInfoList and hash_ChatTypeInfoList[command]
	if key then
		return RegisteredAlias(key, command)
	end
	-- Blizzard moves registrations into the lookup table on first chat use.
	for name in pairs(SlashCmdList) do
		local callback = RegisteredAlias(name, command)
		if callback then
			return callback
		end
	end
end

function UB:IconTexture(value)
	if E:IsSecretValue(value) then
		return
	end
	if type(value) == 'string' then
		value = value:match('^%s*(.-)%s*$')
		if value:match('^%d+$') then
			value = tonumber(value)
		elseif #value <= 255 and value:lower():match('^interface[/\\].+') and not value:find('[%c|:]') then
			return value
		end
	end
	if T.IsPublicInteger(value, 1, 2147483647) then
		return value
	end
end

local function SortLaunchers(a, b)
	if a.label == b.label then
		return a.id < b.id
	end
	return a.label < b.label
end

local function AddLaunchers(actions, lib)
	if not lib or not lib.DataObjectIterator then
		return
	end

	local known, launchers = {}, {}
	for _, action in ipairs(actions) do
		known[action.id:lower()] = action
		known[action.label:lower()] = action
	end
	for name, obj in lib:DataObjectIterator() do
		if T.PublicText(name) and IsLauncher(obj) then
			local label = T.PublicText(obj.label) or name
			local existing = known[name:lower()] or known[label:lower()]
			if existing then
				existing.launcher = existing.launcher or obj
			else
				launchers[#launchers + 1] = { id = 'ldb:' .. name, label = label, run = obj.OnClick, combat = true, launcher = obj }
			end
		end
	end
	table.sort(launchers, SortLaunchers)
	for _, action in ipairs(launchers) do
		actions[#actions + 1] = action
	end
end

function UB:GetCategoryLabel(category)
	return L[categories[category]]
end

local function Add(actions, id, label, available, callback, blocked, launcher)
	if available then
		actions[#actions + 1] = { id = id, label = label, run = callback, combat = blocked, launcher = launcher }
	end
end

-- Newly available actions follow the saved order. Missing addons keep their place.
local function Ordered(items, layout, includeHidden)
	if #layout.order == 0 and (includeHidden or not next(layout.hidden)) then
		return items
	end
	local byID, result = {}, {}
	for _, item in ipairs(items) do
		if includeHidden or not layout.hidden[item.id] then
			byID[item.id] = item
		end
	end
	for _, id in ipairs(layout.order) do
		if byID[id] then
			result[#result + 1] = byID[id]
			byID[id] = nil
		end
	end
	for _, item in ipairs(items) do
		if byID[item.id] then
			result[#result + 1] = item
		end
	end
	return result
end

local function AddClassicAddons(actions, lib)
	Add(actions, 'Manager', L['AddOn Manager'], ManagerAvailable(), Manager, true)
	local dbm = lib and lib.GetDataObjectByName and lib:GetDataObjectByName('DBM')
	Add(actions, 'DBM', 'Deadly Boss Mods', DBM and type(DBM.LoadGUI) == 'function', function()
		DBM:LoadGUI()
	end, true, dbm)
	local broker = lib and lib.GetDataObjectByName and lib:GetDataObjectByName('BigWigs')
	Add(actions, 'BigWigs', 'BigWigs', broker and type(broker.OnClick) == 'function', function(button)
		broker.OnClick(button, 'RightButton')
	end, true, broker)
end

function UB:GetActions(category, includeHidden)
	local actions = {}
	if category == 'Config' then
		Add(actions, 'Elv', L['ElvUI Config'], type(E.ToggleOptions) == 'function', function()
			E:ToggleOptions()
		end, true)
		local dialog = E.Libs.AceConfigDialog
		Add(actions, 'SNL', L['S&L Config'], type(E.ToggleOptions) == 'function' and dialog and type(dialog.SelectGroup) == 'function', function()
			E:ToggleOptions()
			E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'snl')
		end, true)
		Add(actions, 'Reload', L['Reload UI'], type(ReloadUI) == 'function', function()
			ReloadUI()
		end, true)
		Add(actions, 'MoveUI', L['Move UI'], type(E.ToggleMoveMode) == 'function', function()
			E:ToggleMoveMode()
		end, true)
	elseif category == 'Addon' then
		local lib = BrokerLibrary()
		AddClassicAddons(actions, lib)
		Add(actions, 'Altoholic', 'Altoholic', AltoholicFrame and type(AltoholicFrame.ToggleUI) == 'function', function()
			AltoholicFrame:ToggleUI()
		end, true)
		Add(actions, 'AtlasLoot', 'AtlasLoot', AtlasLoot and AtlasLoot.GUI and type(AtlasLoot.GUI.Toggle) == 'function', function()
			AtlasLoot.GUI:Toggle()
		end, true)
		Add(actions, 'WeakAuras', 'WeakAuras', SlashCmdList and type(SlashCmdList.WEAKAURAS) == 'function', function()
			SlashCmdList.WEAKAURAS('')
		end, true)
		Add(actions, 'xCT', 'xCT+', xCT_Plus and xCT_Plus.engine and type(xCT_Plus.engine.ToggleConfigTool) == 'function', function()
			xCT_Plus.engine:ToggleConfigTool()
		end, true)
		Add(actions, 'Swatter', 'Swatter', Swatter and type(Swatter.ErrorShow) == 'function', function()
			Swatter.ErrorShow()
		end, true)
		Add(actions, 'WowLua', 'WowLua', SlashCmdList and type(SlashCmdList.WOWLUA) == 'function', function()
			SlashCmdList.WOWLUA('')
		end, true)
		AddLaunchers(actions, lib)
		local icons = {}
		for _, shortcut in ipairs(E.global.snl.uibuttons.shortcuts) do
			icons[shortcut.action] = shortcut.icon
			local callback = self:GetAddonCommand(shortcut.action)
			if callback then
				Add(actions, shortcut.action, shortcut.label or shortcut.action, true, function()
					callback('')
				end, true)
			end
		end
		for _, action in ipairs(actions) do
			action.icon = icons[action.id]
		end
		return Ordered(actions, E.db.snl.uibuttons.layout.addons, includeHidden)
	elseif category == 'Status' then
		Add(actions, 'AFK', L['AFK'], type(SendChatMessage) == 'function', function()
			SendChatMessage('', 'AFK')
		end)
		Add(actions, 'DND', L['DND'], type(SendChatMessage) == 'function', function()
			SendChatMessage('', 'DND')
		end)
	elseif category == 'Roll' then
		for _, pair in ipairs({ { 'Ten', 10 }, { 'Twenty', 20 }, { 'Thirty', 30 }, { 'Forty', 40 }, { 'Hundred', 100 } }) do
			local maximum = pair[2]
			Add(actions, pair[1], '1-' .. maximum, type(RandomRoll) == 'function', function()
				RandomRoll(1, maximum)
			end)
		end
		local minimum, maximum = self:RollBounds()
		Add(actions, 'Custom', CUSTOM, minimum and type(RandomRoll) == 'function', function()
			RandomRoll(minimum, maximum)
		end)
	end
	return actions
end

local dropdown = { { 'Config', 'C' }, { 'Addon', 'A' }, { 'Status', 'S' }, { 'Roll', 'R' } }
local classic = { { 'Elv', 'C' }, { 'Reload', 'R' }, { 'MoveUI', 'M' } }

function UB:GetButtons(includeHidden)
	local db = E.db.snl.uibuttons
	local items, available = {}, {}
	local addons
	if db.style == 'classic' and #E.global.snl.uibuttons.shortcuts == 0 then
		addons = {}
		AddClassicAddons(addons, BrokerLibrary())
	else
		addons = self:GetActions('Addon', true)
	end
	local showAddons, boss = false, nil
	for _, action in ipairs(addons) do
		available[action.id] = action
		if not boss and (action.id == 'DBM' or action.id == 'BigWigs') then
			boss = action
		end
		if not db.layout.addons.hidden[action.id] then
			showAddons = true
		end
	end
	if db.style == 'dropdown' then
		for _, item in ipairs(dropdown) do
			local category = item[1]
			if (category == 'Addon' and showAddons) or (category ~= 'Addon' and #self:GetActions(category) > 0) then
				items[#items + 1] = { id = category, category = category, text = item[2], label = self:GetCategoryLabel(category) }
			end
		end
	else
		for _, action in ipairs(self:GetActions('Config')) do
			available[action.id] = action
		end
		for _, item in ipairs(classic) do
			local id = item[1]
			if available[id] then
				items[#items + 1] = { id = id, category = 'Config', action = id, text = item[2], label = available[id].label }
			end
		end
		if boss then
			items[#items + 1] = { id = 'Boss', category = 'Addon', action = 'Boss', text = 'B', label = L['Boss Mod'], launcher = boss.launcher, icon = boss.icon }
		end
		if available.Manager then
			items[#items + 1] = { id = 'Manager', category = 'Addon', action = 'Manager', text = 'A', label = available.Manager.label, icon = available.Manager.icon }
		end
	end
	for _, shortcut in ipairs(E.global.snl.uibuttons.shortcuts) do
		local id = shortcut.action
		local action = available[id]
		if action then
			local label = shortcut.label or action.label
			items[#items + 1] = { id = 'shortcut:' .. id, category = 'Addon', action = id, text = label:gsub('|c%x%x%x%x%x%x%x%x', ''):match('^/?(.[\128-\191]*)'), label = label, shortcut = true, launcher = action.launcher, icon = shortcut.icon }
		end
	end
	return Ordered(items, db.layout[db.style], includeHidden)
end
