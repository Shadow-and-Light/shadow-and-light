local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local C, CH = SNL.Chat, E.Chat
local leases = { alpha = {}, justify = {}, visibility = {} }
local hooks = {}
local petOpening = false
local leader = [[|TInterface\GroupFrame\UI-Group-LeaderIcon:12:12|t]]

function C:Public(value)
	return not E:IsSecretValue(value)
end

local function Enabled()
	return E.private.chat.enable == true and E.db.snl.chat
end

-- Conditional property leases: never restore a baseline after an external
-- writer changed the last value. A yielded property waits for off/on.
local function Apply(kind, object, getter, setter, value, enabled)
	if not object or type(object[getter]) ~= 'function' or type(object[setter]) ~= 'function' then
		return
	end
	local bucket = leases[kind]
	local entry = bucket[object]
	if not enabled then
		if entry then
			local current = object[getter](object)
			if entry.owns and C:Public(current) and current == entry.last then
				object[setter](object, entry.before)
			end
			bucket[object] = nil
		end
		return
	end
	if entry and entry.yielded then
		return
	end
	local current = object[getter](object)
	if not C:Public(current) then
		return
	end
	if entry and entry.owns and current ~= entry.last then
		entry.owns, entry.yielded = false, true
		return
	end
	if not entry then
		entry = { before = current }
		bucket[object] = entry
	end
	if current ~= value then
		object[setter](object, value)
	end
	entry.owns, entry.last = true, value
end

local function ReleaseMissing(kind, present, getter, setter)
	for object in pairs(leases[kind]) do
		if not present[object] then
			Apply(kind, object, getter, setter, nil, false)
		end
	end
end

function C:ApplyTextures()
	local db = Enabled()
	local enabled = db and db.textureAlpha and db.textureAlpha.enable
	local alpha = enabled and db.textureAlpha.alpha
	if not C:Public(alpha) or type(alpha) ~= 'number' or alpha ~= alpha then
		alpha = 0.5
	end
	alpha = math.max(0, math.min(1, alpha))
	local present = {}
	for _, name in ipairs({ 'LeftChatPanel', 'RightChatPanel' }) do
		local panel = _G[name]
		local texture = panel and panel.tex
		if texture then
			present[texture] = true
			Apply('alpha', texture, 'GetAlpha', 'SetAlpha', alpha, enabled)
		end
	end
	ReleaseMissing('alpha', present, 'GetAlpha', 'SetAlpha')
	if enabled and not hooks.texture and E.Layout and type(E.Layout.UpdatePanelTextures) == 'function' then
		hooks.texture = true
		hooksecurefunc(E.Layout, 'UpdatePanelTextures', function()
			C:ApplyTextures()
		end)
	end
end

function C:JustifyChat()
	local db = Enabled()
	local config = db and db.justify
	local enabled = config and config.enable == true
	local present = {}
	for i = 1, (_G.NUM_CHAT_WINDOWS or 10) do
		local frame = _G['ChatFrame' .. i]
		if frame then
			present[frame] = true
			local value = config and config['frame' .. i]
			if value ~= 'LEFT' and value ~= 'RIGHT' and value ~= 'CENTER' then
				value = 'LEFT'
			end
			Apply('justify', frame, 'GetJustifyH', 'SetJustifyH', value, enabled)
		end
	end
	ReleaseMissing('justify', present, 'GetJustifyH', 'SetJustifyH')
	if enabled and not hooks.chat and type(CH.StyleChat) == 'function' then
		hooks.chat = true
		hooksecurefunc(CH, 'StyleChat', function()
			C:JustifyChat()
		end)
	end
end

function C:IdentifyChatFrames()
	for i = 1, (_G.NUM_CHAT_WINDOWS or 10) do
		local frame = _G['ChatFrame' .. i]
		if frame then
			frame:AddMessage(string.format(L['This is %sFrame %s|r'], E.media.hexvaluecolor, i), 1, 1, 0)
		end
	end
end

local function Mode(value, side)
	return value == 'BOTH' or value == side
end

function C:UpdateVisibility(event)
	local db = Enabled()
	local petRequested = db and (Mode(db.petbattlehide, 'LEFT') or Mode(db.petbattlehide, 'RIGHT'))
	if not petRequested then
		petOpening = false
	elseif event == 'PET_BATTLE_OPENING_START' then
		petOpening = true
	elseif event == 'PET_BATTLE_CLOSE' then
		petOpening = false
	end
	local requested = db and (Mode(db.combathide, 'LEFT') or Mode(db.combathide, 'RIGHT') or Mode(db.petbattlehide, 'LEFT') or Mode(db.petbattlehide, 'RIGHT'))
	if not requested and not next(leases.visibility) then
		return
	end
	local combat = InCombatLockdown()
	local pet = false
	if db and db.petbattlehide ~= 'NONE' and C_PetBattles and type(C_PetBattles.IsInBattle) == 'function' then
		local ok, value = pcall(C_PetBattles.IsInBattle)
		pet = petOpening or (ok and C:Public(value) and value == true)
	end
	for _, side in ipairs({ 'LEFT', 'RIGHT' }) do
		local hide = db and ((combat and Mode(db.combathide, side)) or (pet and Mode(db.petbattlehide, side)))
		local prefix = side == 'LEFT' and 'Left' or 'Right'
		for _, suffix in ipairs({ 'ChatPanel', 'ChatToggleButton' }) do
			local object = _G[prefix .. suffix]
			local protected = object and type(object.IsProtected) == 'function' and object:IsProtected()
			if not (combat and protected) then
				Apply('visibility', object, 'IsShown', 'SetShown', false, hide)
			end
		end
	end
end

function C:GMCheck()
	self.GuildMaster = nil
	local db = Enabled()
	if not db or not db.guildmaster or type(IsInGuild) ~= 'function' or type(GetNumGuildMembers) ~= 'function' or type(GetGuildRosterInfo) ~= 'function' then
		return
	end
	local inGuild = IsInGuild()
	if not self:Public(inGuild) or inGuild ~= true then
		return
	end
	local count = GetNumGuildMembers()
	if not self:Public(count) or type(count) ~= 'number' or count < 0 or count > 1000 then
		return
	end
	for i = 1, count do
		local _, _, rank, _, _, _, _, _, _, _, _, _, _, _, _, _, guid = GetGuildRosterInfo(i)
		if self:Public(rank) and rank == 0 and self:Public(guid) and type(guid) == 'string' then
			self.GuildMaster = guid
			return
		end
	end
end

function C:GMIconUpdate()
	local db = Enabled()
	if db and db.guildmaster then
		self:RegisterEvent('GUILD_ROSTER_UPDATE', 'GMCheck')
		self:RegisterEvent('PLAYER_GUILD_UPDATE', 'GMCheck')
		self:GMCheck()
		if not hooks.icon and type(CH.AddPluginIcons) == 'function' then
			hooks.icon = true
			CH:AddPluginIcons(function(identity)
				local current = Enabled()
				if current and current.guildmaster and C:Public(identity) and C.GuildMaster and identity == C.GuildMaster then
					return leader
				end
			end)
		end
	else
		self:UnregisterEvent('GUILD_ROSTER_UPDATE')
		self:UnregisterEvent('PLAYER_GUILD_UPDATE')
		self.GuildMaster = nil
	end
end

function C:ForUpdateAll()
	local db = Enabled()
	self:GMIconUpdate()
	self:ApplyTextures()
	self:JustifyChat()
	self:InitLinks()
	self:UpdateVisibility()
	local combat = db and (db.combathide == 'BOTH' or db.combathide == 'LEFT' or db.combathide == 'RIGHT')
	local pet = db and (db.petbattlehide == 'BOTH' or db.petbattlehide == 'LEFT' or db.petbattlehide == 'RIGHT')
	if combat or pet or next(leases.visibility) then
		self:RegisterEvent('PLAYER_REGEN_DISABLED', 'UpdateVisibility')
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
	else
		self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
	end
	if pet and C_PetBattles and type(C_PetBattles.IsInBattle) == 'function' then
		self:RegisterEvent('PET_BATTLE_OPENING_START', 'UpdateVisibility')
		self:RegisterEvent('PET_BATTLE_CLOSE', 'UpdateVisibility')
	else
		self:UnregisterEvent('PET_BATTLE_OPENING_START')
		self:UnregisterEvent('PET_BATTLE_CLOSE')
	end
end

function C:Initialize()
	if not SNL.initialized then
		return
	end
	self:ForUpdateAll()
end

SNL:RegisterModule(C:GetName())
