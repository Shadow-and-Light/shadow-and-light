local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local BG = SNL.Backgrounds
BG.MAX_PANELS = 20
BG.PanelDefaults = {
	enabled = false, texture = '', width = 400, height = 200,
	pethide = true, template = 'Transparent', alpha = 1,
	clickthrough = true, visibility = 'show',
}
local entries, states = {}, {}
local refreshing, again = false, false
local function Table(value)
	return not E:IsSecretValue(value) and type(value) == 'table' and value
end
local function Number(value, fallback, low, high)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= low and value <= high and value or fallback
end
local function Text(value, maximum)
	return not E:IsSecretValue(value) and type(value) == 'string' and #value <= maximum and not value:find('[%c]') and value
end
local function Change(object, method, ...)
	if InCombatLockdown() then
		error('background-combat')
	end
	return object[method](object, ...)
end
local function DriverCall(func, ...)
	if InCombatLockdown() then
		error('background-combat')
	end
	return func(...)
end
-- Accept only visibility results and balanced condition groups. Conditions are
-- evaluated by the client's secure macro parser, never by addon Lua.
function BG:ValidateVisibility(value)
	value = Text(value, 1024)
	if not value or value == '' then
		return false
	end
	local last
	for clause in (value .. ';'):gmatch('(.-);') do
		clause = clause:match('^%s*(.-)%s*$')
		if clause == '' then
			return false
		end
		local condition, action
		if clause == 'show' or clause == 'hide' then
			condition, action = '', clause
		else
			condition, action = clause:match('^(.-)(%a+)$')
		end
		if not condition or (action ~= 'show' and action ~= 'hide') then
			return false
		end
		local rest = condition
		for group in condition:gmatch('%b[]') do
			if not group:sub(2, -2):match('^[%w%s_:@,/%-!]+$') then
				return false
			end
			rest = rest:gsub('%b[]', '', 1)
		end
		if rest:find('%S') then
			return false
		end
		last = condition == ''
	end
	return last == true
end
local function Holder(name)
	return E.CreatedMovers and E.CreatedMovers[name] or E.DisabledMovers and E.DisabledMovers[name]
end
local function MoverOwned(entry)
	local holder = Holder(entry.name)
	return holder and holder.parent == entry.frame
end
local function Release(entry)
	if not entry then
		return
	end
	if entry.driver then
		DriverCall(_G.UnregisterStateDriver, entry.frame, 'visibility')
		entry.driver = nil
		entry.driverReady = nil
	end
	Change(entry.frame, 'Hide')
	Change(entry.frame, 'EnableMouse', false)
	if MoverOwned(entry) then
		Change(E, 'DisableMover', entry.name)
	end
end
local function Position(frame)
	Change(frame, 'Point', 'CENTER', E.UIParent, 'CENTER', 0, 0)
end
local function Create(id)
	local name = 'SLE_BG_' .. id
	local mover = name .. '_Mover'
	local entry = entries[id]
	if not entry then
		if _G[name] or _G[mover] or Holder(mover) then
			return nil, 'conflict'
		end
		local frame = DriverCall(_G.CreateFrame, 'Frame', name, E.UIParent, 'BackdropTemplate')
		entry = { frame = frame, name = mover }
		entries[id] = entry
		BG['Frame_' .. id] = frame
	end
	local frame = entry.frame
	if _G[name] ~= frame or (not MoverOwned(entry) and (_G[mover] or Holder(mover))) then
		return nil, 'conflict'
	end
	Change(frame, 'Hide')
	Change(frame, 'SetFrameStrata', 'BACKGROUND')
	if not entry.texture then
		entry.texture = Change(frame, 'CreateTexture', nil, 'OVERLAY')
		frame.texture = entry.texture
	end
	Change(frame.texture, 'Point', 'TOPLEFT', frame, 'TOPLEFT', 2, -2)
	Change(frame.texture, 'Point', 'BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -2, 2)
	if not entry.positioned then
		Position(frame)
		entry.positioned = true
	end
	if not MoverOwned(entry) then
		Change(E, 'CreateMover', frame, mover, BG:GetPanelName(id), nil, nil, nil, 'S&L,S&L BG')
	end
	if not MoverOwned(entry) then
		Release(entry)
		return nil, 'conflict'
	end
	entry.initialized = true
	return entry
end
local function Settings(id)
	local db = Table(E.db.snl.backgrounds)
	return db and Table(db['bg' .. id])
end
function BG:GetPanel(id)
	return Settings(id)
end
function BG:GetPanelName(id)
	local config = Settings(id)
	local name = config and Text(config.name, 64)
	return name and name ~= '' and name or L['Background'] .. ' ' .. id
end
function BG:NextPanelID()
	for id = 1, self.MAX_PANELS do
		if not Settings(id) then return id end
	end
end

function BG:AddPanel(name, copyID)
	local id = self:NextPanelID()
	if not id then return end

	local config = {}
	local source = copyID and Settings(copyID)
	if copyID and not source then return end
	for key, default in pairs(self.PanelDefaults) do
		local value = source and source[key]
		if E:IsSecretValue(value) or value == nil then value = default end
		config[key] = value
	end
	if copyID then
		name = string.format(L['SNL_BG_DUPLICATE_NAME'], self:GetPanelName(copyID), id)
	end
	config.enabled = false
	config.name = Text(name, 64) or ''
	E.db.snl.backgrounds['bg' .. id] = config
	self:ForUpdateAll()
	return id
end

function BG:PanelSize(config)
	return Number(config.width, self.PanelDefaults.width, 1, 8192), Number(config.height, self.PanelDefaults.height, 1, 8192)
end

function BG:PanelTexture(value)
	local path = Text(value, 1024)
	if not path or path:find('|', 1, true) then return end
	path = path:match('^%s*(.-)%s*$')
	if path:match('^%d+$') then
		return Number(tonumber(path), nil, 1, 2147483647)
	elseif path ~= '' then
		return path
	end
end

function BG:RemovePanel(id)
	if not Settings(id) then return end
	E.db.snl.backgrounds['bg' .. id] = nil
	self:ForUpdateAll()
end
local function Enabled(config)
	return config and not E:IsSecretValue(config.enabled) and config.enabled == true
end
local function Update(id, config)
	local entry = entries[id]
	if not Enabled(config) then
		Release(entry)
		states[id] = 'disabled'
		return
	end
	if
		type(_G.RegisterStateDriver) ~= 'function'
		or type(_G.UnregisterStateDriver) ~= 'function'
		or type(_G.SecureCmdOptionParse) ~= 'function'
		or not E.CreatedMovers
		or not E.DisabledMovers
	then
		Release(entry)
		states[id] = 'unavailable'
		return
	end
	local visibility = Text(config.visibility, 1024)
	if not BG:ValidateVisibility(visibility) then
		Release(entry)
		states[id] = 'invalid-visibility'
		return
	end
	local ok, resolved = pcall(_G.SecureCmdOptionParse, visibility)
	if not ok or E:IsSecretValue(resolved) or (resolved ~= 'show' and resolved ~= 'hide') then
		Release(entry)
		states[id] = 'invalid-visibility'
		return
	end
	if entry and ((entry.initialized and not MoverOwned(entry)) or _G['SLE_BG_' .. id] ~= entry.frame) then
		Release(entry)
		states[id] = 'conflict'
		return
	end
	if not entry or not entry.initialized then
		local reason
		entry, reason = Create(id)
		if not entry then
			states[id] = reason
			return
		end
	end
	-- Mover creation can call third-party callbacks. Resolve new intent again
	-- before applying the remainder of this snapshot.
	if Settings(id) ~= config or not Enabled(Settings(id)) then
		again = true
		return
	end
	Change(entry.frame, 'Size', BG:PanelSize(config))
	local template = Text(config.template, 32)
	if template ~= 'Default' and template ~= 'Transparent' then
		template = BG.PanelDefaults.template
	end
	Change(entry.frame, 'SetTemplate', template, true)
	Change(entry.frame, 'SetAlpha', Number(config.alpha, 1, 0, 1))
	local general = E.db.general
	local fade = Table(general.backdropfadecolor)
	Change(entry.frame.texture, 'SetAlpha', Number(fade and fade.a, 0.5, 0, 1))
	Change(entry.frame.texture, 'SetTexture', BG:PanelTexture(config.texture) or '')
	local through = E:IsSecretValue(config.clickthrough) or config.clickthrough ~= false
	Change(entry.frame, 'EnableMouse', not through)
	local pet = _G.C_PetBattles
	if not E:IsSecretValue(config.pethide) and config.pethide == true and pet and type(pet.IsInBattle) == 'function' then
		visibility = '[petbattle] hide; ' .. visibility
	end
	local mover = Holder(entry.name).mover
	if mover and mover.text then
		mover.textString = BG:GetPanelName(id)
		Change(mover.text, 'SetText', mover.textString)
	end
	Change(E, 'EnableMover', entry.name)
	if entry.driver ~= visibility or not entry.driverReady then
		-- Mark the attempted owned registration first. A wrapped/native setter
		-- may apply its side effect before throwing; release must still clear it.
		entry.driver = visibility
		entry.driverReady = false
		DriverCall(_G.RegisterStateDriver, entry.frame, 'visibility', visibility)
		entry.driverReady = true
	end
	states[id] = 'ready'
end
function BG:GetStatus(id)
	return states[id] or 'disabled', self.pending == true
end
function BG:ForUpdateAll()
	if self.RefreshOptions then self:RefreshOptions() end
	if refreshing then
		again = true
		return
	end
	refreshing = true
	for attempt = 1, 2 do
		again = false
		self:UnregisterAllEvents()
		local needed = next(entries) ~= nil
		for id = 1, self.MAX_PANELS do
			needed = needed or Enabled(Settings(id))
		end
		if not needed then
			self.pending = false
			break
		end
		if InCombatLockdown() then
			self.pending = true
			self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
			break
		end
		self.pending = false
		local ok, err = pcall(function()
			for id = 1, self.MAX_PANELS do
				Update(id, Settings(id))
			end
		end)
		if not ok then
			if InCombatLockdown() then
				self.pending = true
				self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
			else
				local handlerOK, handler = pcall(_G.geterrorhandler)
				if handlerOK and type(handler) == 'function' then
					pcall(handler, err)
				end
			end
			break
		end
		if not again then
			break
		end
	end
	refreshing = false
end
function BG:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule(BG:GetName())
