local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local B = SNL.BlizzRaid
local records, events = {}, {}
local hooked = false

local function Read(func, ...)
	if type(func) ~= 'function' then return end
	local ok, value = pcall(func, ...)
	if ok and not E:IsSecretValue(value) then return value end
end

function B:IsSupported()
	return type(_G.UnitGroupRolesAssigned) == 'function' and type(_G.IsInRaid) == 'function'
end

local function Requested()
	return SNL.initialized and E.db.snl.media.roleIcons.raidRoster and B:IsSupported()
end

local function Listen(event, enabled)
	if enabled and not events[event] then
		B:RegisterEvent(event, 'ForUpdateAll')
		events[event] = true
	elseif not enabled and events[event] then
		B:UnregisterEvent(event)
		events[event] = nil
	end
end

local function HideOwned()
	for _, icon in pairs(records) do
		icon:Hide()
	end
end

local function RowAvailable(row)
	if E:IsSecretValue(row) or (type(row) ~= 'table' and type(row) ~= 'userdata') or type(row.CreateTexture) ~= 'function' or type(row.IsShown) ~= 'function' then
		return false
	end
	if type(row.IsForbidden) == 'function' then
		local forbidden = Read(row.IsForbidden, row)
		if E:IsSecretValue(forbidden) or forbidden ~= false then
			return false
		end
	end
	local shown = Read(row.IsShown, row)
	return not E:IsSecretValue(shown) and shown == true
end

local function InstallHook()
	if hooked or type(_G.RaidGroupFrame_Update) ~= 'function' then
		return
	end
	hooksecurefunc('RaidGroupFrame_Update', function()
		B:RefreshRaidIcons()
	end)
	hooked = true
end

function B:RefreshRaidIcons()
	local requested = Requested()
	-- Owned texture operations are deferred too: parent rows may be protected.
	if InCombatLockdown() then
		Listen('PLAYER_REGEN_ENABLED', requested or next(records) ~= nil)
		return
	end
	Listen('PLAYER_REGEN_ENABLED', false)
	HideOwned()
	if not requested then
		return
	end
	InstallHook()
	local raid = Read(_G.IsInRaid)
	if E:IsSecretValue(raid) or raid ~= true then
		return
	end
	local count = Read(_G.GetNumGroupMembers)
	if E:IsSecretValue(count) or type(count) ~= 'number' or count ~= count or count < 1 or count > 40 or count % 1 ~= 0 then
		return
	end
	local style = E.db.snl.media.roleIcons.style
	local paths = SNL.rolePaths and (not E:IsSecretValue(style) and SNL.rolePaths[style] or SNL.rolePaths.ElvUI)
	if not paths then
		return
	end
	for index = 1, count do
		-- Blizzard maps RaidGroupButton<i> to raid<i>, even after subgroup moves.
		local row = _G['RaidGroupButton' .. index]
		if RowAvailable(row) then
			local role = Read(_G.UnitGroupRolesAssigned, 'raid' .. index)
			if not E:IsSecretValue(role) and (role == 'TANK' or role == 'HEALER' or role == 'DAMAGER') then
				local texture = paths[role]
				if not E:IsSecretValue(texture) and type(texture) == 'string' then
					local icon = records[row]
					if not icon then
						icon = row:CreateTexture(nil, 'OVERLAY')
						icon:Size(14, 14)
						icon:Point('RIGHT', row, 'LEFT', -2, 0)
						records[row] = icon
					end
					icon:SetTexture(texture)
					icon:Show()
				end
			end
		end
	end
end

-- Chat owns role detection and its name cache. Replace only its icon strings,
-- restoring our writes when disabled without overwriting another provider.
local chatIcons = {}
function B:RefreshChatIcons()
	local chat = E.Chat
	if not chat or type(chat.RoleIcons) ~= 'table' then return end
	local db = E.db.snl.media.roleIcons
	local paths = not E:IsSecretValue(db.style) and SNL.rolePaths and SNL.rolePaths[db.style]
	local enabled = db.chat and E.private.chat.enable
	local changed = false
	for _, role in ipairs({ 'TANK', 'HEALER', 'DAMAGER' }) do
		local current, lease = chat.RoleIcons[role], chatIcons[role]
		local path = enabled and paths and paths[role]
		local desired = not E:IsSecretValue(path) and type(path) == 'string' and ('|T' .. path .. ':15:15|t') or nil
		if E:IsSecretValue(current) then
			-- Restricted text cannot be inspected for ownership.
		elseif lease and current ~= lease.applied then
			-- Another addon has taken this slot. Leave it alone until released.
			if not desired then chatIcons[role] = nil end
		elseif desired then
			lease = lease or { baseline = current }
			if current ~= desired then chat.RoleIcons[role] = desired changed = true end
			lease.applied = desired
			chatIcons[role] = lease
		elseif lease then
			chat.RoleIcons[role] = lease.baseline
			chatIcons[role] = nil
			changed = true
		end
	end
	if changed and type(chat.CheckLFGRoles) == 'function' then chat:CheckLFGRoles() end
end

local utilityIcons = {}
local utilityHooked
local function Utility()
	if E.RaidUtility then return E.RaidUtility end
	if type(E.GetModule) == 'function' then
		local ok, module = pcall(E.GetModule, E, 'RaidUtility', true)
		if ok then return module end
	end
end
function B:SupportsUtilityIcons()
	local module = Utility()
	return module and type(module.CreateRoleIcons) == 'function' or false
end
local function Appearance(texture)
	local path = Read(texture.GetTexture, texture)
	if path == nil or type(texture.GetTexCoord) ~= 'function' then return end
	local coords = { pcall(texture.GetTexCoord, texture) }
	if not table.remove(coords, 1) or (#coords ~= 4 and #coords ~= 8) then return end
	for _, value in ipairs(coords) do
		if E:IsSecretValue(value) or type(value) ~= 'number' then return end
	end
	return { path = path, coords = coords }
end
local function Same(a, b)
	if not a or not b or a.path ~= b.path or #a.coords ~= #b.coords then return false end
	for index, value in ipairs(a.coords) do if value ~= b.coords[index] then return false end end
	return true
end
function B:RefreshUtilityIcons()
	local db = E.db.snl.media.roleIcons
	local enabled = db.raidUtility == true
	if not enabled and not next(utilityIcons) then return end
	if InCombatLockdown() then Listen('PLAYER_REGEN_ENABLED', true) return end
	local module = Utility()
	if enabled and not utilityHooked and module and type(module.CreateRoleIcons) == 'function' then
		hooksecurefunc(module, 'CreateRoleIcons', function() B:ForUpdateAll() end)
		utilityHooked = true
	end
	local style = db.style
	local paths = not E:IsSecretValue(style) and SNL.rolePaths and SNL.rolePaths[style]
	local panel = _G.RaidUtilityRoleIcons
	local targets = {}
	for role, frame in pairs(panel and panel.icons or {}) do
		local texture = not E:IsSecretValue(frame) and type(frame) == 'table' and frame.texture
		local path = enabled and paths and not E:IsSecretValue(role) and paths[role]
		if texture and not E:IsSecretValue(path) and type(path) == 'string' then targets[texture] = path end
	end
	for texture in pairs(utilityIcons) do if not targets[texture] then targets[texture] = false end end
	for texture, path in pairs(targets) do
		local current, lease = Appearance(texture), utilityIcons[texture]
		if lease and not Same(current, lease.applied) then
			-- A foreign texture or crop change ends ownership for this activation.
			lease.yielded = true
		end
		if path and current and (not lease or not lease.yielded) then
			lease = lease or { baseline = current }
			utilityIcons[texture] = lease
			if lease.path ~= path then
				local ok = pcall(texture.SetTexture, texture, path)
				if ok then pcall(texture.SetTexCoord, texture, 0, 1, 0, 1) end
				lease.applied, lease.path = Appearance(texture), path
			end
		elseif not path and lease then
			if not lease.yielded and Same(current, lease.applied) then
				pcall(texture.SetTexture, texture, lease.baseline.path)
				pcall(texture.SetTexCoord, texture, unpack(lease.baseline.coords))
			end
			utilityIcons[texture] = nil
		end
	end
end

function B:ForUpdateAll()
	self:RefreshChatIcons()
	local requested = Requested()
	for _, event in ipairs({ 'ADDON_LOADED', 'GROUP_ROSTER_UPDATE', 'PLAYER_ROLES_ASSIGNED', 'PLAYER_ENTERING_WORLD' }) do
		Listen(event, requested)
	end
	self:RefreshRaidIcons()
	self:RefreshUtilityIcons()
	if E.db.snl.media.roleIcons.raidUtility then Listen('ADDON_LOADED', true) end
end

-- Preserve the old refresh name for external callers without a second path.
function B:CreateAndUpdateIcons()
	self:ForUpdateAll()
end

function B:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(B:GetName())
