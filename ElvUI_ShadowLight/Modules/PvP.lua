local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local GetSelfResurrectOptions = C_DeathInfo and C_DeathInfo.GetSelfResurrectOptions or GetSortedSelfResurrectOptions
local PvP = SNL.PVP
local events = {}

function PvP:GetCapabilities()
	local db = E.db.snl.pvp
	local rebirth = type(GetSelfResurrectOptions) == 'function'
	return {
		autorelease = type(_G.RepopMe) == 'function' and type(_G.IsInInstance) == 'function'
			and (not db.rebirth or rebirth),
		rebirth = rebirth,
		regular = type(_G.CancelDuel) == 'function',
		pet = C_PetBattles and type(C_PetBattles.CancelPVPDuel) == 'function' or false,
		killBanner = false,
	}
end

function PvP:Dead()
	local db = E.db.snl.pvp
	if not SNL.initialized or not db.autorelease or not self:GetCapabilities().autorelease then
		return
	end
	local ok, inside, kind = pcall(_G.IsInInstance)
	if not ok or E:IsSecretValue(inside) or E:IsSecretValue(kind) or inside ~= true or kind ~= 'pvp' then
		return
	end
	-- An unknown self-resurrection result is not permission to release.
	if db.rebirth then
		if type(GetSelfResurrectOptions) ~= 'function' then
			return
		end
		local ok, options = pcall(GetSelfResurrectOptions)
		if not ok or E:IsSecretValue(options) then
			return
		end
		if options ~= nil then
			if type(options) ~= 'table' then
				return
			end
			for _, option in pairs(options) do
				if E:IsSecretValue(option) or type(option) ~= 'table' then
					return
				end
				local usable = option.canUse
				if E:IsSecretValue(usable) or type(usable) ~= 'boolean' or usable then
					return
				end
			end
		end
	end
	pcall(_G.RepopMe)
end

function PvP:Duels(event)
	local db = E.db.snl.pvp
	local duels = db.duels
	if not SNL.initialized or not duels then
		return
	end
	local capabilities = self:GetCapabilities()
	local label
	if event == 'DUEL_REQUESTED' and duels.regular and capabilities.regular then
		if not pcall(_G.CancelDuel) then return end
		label = _G.DUEL
	elseif event == 'PET_BATTLE_PVP_DUEL_REQUESTED' and duels.pet and capabilities.pet then
		if not pcall(C_PetBattles.CancelPVPDuel) then return end
		label = _G.PET_BATTLE_PVP_DUEL
	else
		return
	end
	if type(_G.StaticPopup_Hide) == 'function' then
		pcall(_G.StaticPopup_Hide, event)
	end
	-- Do not concatenate, format or inspect the requesting player's name.
	if duels.announce and type(label) == 'string' and type(_G.DECLINE) == 'string' then
		SNL:Print(label .. ': ' .. DECLINE)
	end
end

local function Listen(event, enabled, callback)
	if enabled and not events[event] then
		PvP:RegisterEvent(event, callback)
		events[event] = true
	elseif not enabled and events[event] then
		PvP:UnregisterEvent(event)
		events[event] = nil
	end
end

function PvP:ForUpdateAll()
	local db, caps = E.db.snl.pvp, self:GetCapabilities()
	self.db = db
	local active = SNL.initialized and db
	local duels = active and db.duels
	Listen('PLAYER_DEAD', active and db.autorelease and caps.autorelease, 'Dead')
	Listen('DUEL_REQUESTED', duels and duels.regular and caps.regular, 'Duels')
	Listen('PET_BATTLE_PVP_DUEL_REQUESTED', duels and duels.pet and caps.pet, 'Duels')
end

function PvP:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(PvP:GetName())
