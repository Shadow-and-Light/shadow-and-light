local SNL, _, E = unpack(ElvUI_ShadowLight)

local type, pairs, next = type, pairs, next
local lower, wipe = string.lower, wipe

local DisableAddOn = C_AddOns and C_AddOns.DisableAddOn or DisableAddOn
local EnableAddOn = C_AddOns and C_AddOns.EnableAddOn or EnableAddOn
local GetAddOnInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
local GetNumAddOns = C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns
local ReloadUI = ReloadUI

local protectedAddons = {
	ElvUI = true,
	ElvUI_Libraries = true,
	ElvUI_Options = true,
	ElvUI_ShadowLight = true,
	ElvUI_SLE_Dev = true,
}

function SNL:LuaError(msg)
	local switch = type(msg) == 'string' and lower(msg) or ''
	ElvDB.SNLErrorDisabledAddOns = ElvDB.SNLErrorDisabledAddOns or {}
	local disabledAddOns = ElvDB.SNLErrorDisabledAddOns

	if switch == 'on' or switch == '1' then
		if not DisableAddOn or not GetAddOnInfo or not GetNumAddOns then
			self:Print('Addon error mode is unavailable on this client.')
			return false
		end

		local addons = E.Status_Addons or {}
		local bugsack = E.Status_Bugsack or {}

		for index = 1, GetNumAddOns() do
			local name = GetAddOnInfo(index)
			if name and not protectedAddons[name] and not addons[name] and not name:match('^Blizzard_')
				and (switch == '1' or not bugsack[name]) and E:IsAddOnEnabled(name) then
				DisableAddOn(name, E.myguid)
				disabledAddOns[name] = index
			end
		end

		E:SetCVar('scriptErrors', 1)
		ReloadUI()
	elseif switch == 'off' or switch == 'devoff' or switch == '0' then
		if switch == 'off' then
			E:SetCVar('scriptProfile', 0)
			E:SetCVar('scriptErrors', 0)
			self:Print('Lua errors off.')
		end

		if next(disabledAddOns) then
			if not EnableAddOn then
				self:Print('Addon error mode is unavailable on this client.')
				return false
			end

			for name in pairs(disabledAddOns) do
				EnableAddOn(name, E.myguid)
			end

			wipe(disabledAddOns)
			ReloadUI()
		end
	else
		self:Print('/slerror on - /slerror off', 'info')
		return false
	end

	return true
end

function SNL:LoadCommands()
	self:RegisterChatCommand('slerror', 'LuaError')
end
