local SNL, _, E = unpack(ElvUI_ShadowLight)
local TT = E.Tooltip
local Faction = SNL:NewModule('TooltipFaction')
SNL.TooltipFaction = Faction

local tooltip, indicator, hooked, active
local state = 'disabled'
local iconPath = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\Factions\Logos\blizzard\]]
local icons = { Alliance = iconPath .. 'Alliance.tga', Horde = iconPath .. 'Horde.tga', Neutral = iconPath .. 'Neutral.tga' }

local function Read(callback, ...)
	if type(callback) ~= 'function' then
		return false, nil, 'unavailable'
	end
	local ok, value = pcall(callback, ...)
	if not ok then
		return false, nil, 'unavailable'
	end
	if E:IsSecretValue(value) then
		return false, nil, 'restricted'
	end
	return true, value
end

local function Enabled()
	local db = E.db.snl.tooltip
	local core = E.private.tooltip
	return active and SNL.initialized and core.enable and db.showFaction == true
end

local function Hide(reason)
	if indicator then
		indicator:Hide()
	end
	state = reason
end

local function Usable(frame)
	if E:IsSecretValue(frame) or frame ~= tooltip then
		return false
	end
	local ok, forbidden = Read(frame.IsForbidden, frame)
	return ok and forbidden == false
end

local function Present(frame, unit, isPlayerUnit)
	if not Enabled() or E:IsSecretValue(frame) or frame ~= tooltip then
		return
	end
	Hide('unavailable') -- release the previous unit before examining reused data
	if not Usable(frame) then
		return
	end
	if E:IsSecretValue(unit) or E:IsSecretValue(isPlayerUnit) then
		state = 'restricted'
		return
	end
	if type(isPlayerUnit) ~= 'boolean' or type(unit) ~= 'string' or unit == '' then
		return
	end
	if not isPlayerUnit then
		state = 'non-player'
		return
	end
	local ok, shown, reason = Read(frame.IsShown, frame)
	if not ok then
		state = reason
		return
	end
	if shown ~= true then
		state = 'hidden'
		return
	end
	local faction
	ok, faction, reason = Read(UnitFactionGroup, unit)
	if not ok then
		state = reason
		return
	end
	-- A genuine public nil is a neutral player. Secret/failed reads never become
	-- Neutral and never enter a filename or native-text concatenation.
	if faction == nil then
		faction = 'Neutral'
	end
	if type(faction) ~= 'string' or not icons[faction] then
		return
	end
	if not indicator then
		indicator = frame:CreateTexture(nil, 'OVERLAY')
		indicator:Hide()
		indicator:Size(16, 16)
		-- Add outside the tooltip edge. Native name text and its geometry remain
		-- completely owned by Blizzard/ElvUI/other tooltip addons.
		indicator:Point('TOPRIGHT', frame, 'TOPLEFT', -2, -6)
		indicator:SetTexCoord(28 / 128, 100 / 128, 28 / 128, 100 / 128)
	end
	indicator:SetTexture(icons[faction])
	indicator:Show()
	state = 'visible'
end

function Faction:RefreshCurrent()
	if not Enabled() then
		return
	end
	Hide('unavailable')
	if not Usable(tooltip) or type(tooltip.GetUnit) ~= 'function' then
		return
	end
	-- GetUnit's name return may be restricted. It is deliberately ignored: only
	-- the public current unit token is useful, and item/spell reuse returns nil.
	local _, unit = tooltip:GetUnit()
	if E:IsSecretValue(unit) then
		state = 'restricted'
		return
	end
	if type(unit) ~= 'string' or unit == '' then
		return
	end
	local success, player, reason = Read(UnitIsPlayer, unit)
	if not success then
		state = reason
		return
	end
	Present(tooltip, unit, player)
end

function Faction:IsSupported()
	local frame = _G.GameTooltip
	return TT and type(TT.SetUnitText) == 'function'
		and type(_G.UnitFactionGroup) == 'function' and type(_G.UnitIsPlayer) == 'function' and frame
		and type(frame.CreateTexture) == 'function' and type(frame.HookScript) == 'function' or false
end

function Faction:GetStatus()
	return state
end

function Faction:ForUpdateAll()
	local db = E.db.snl.tooltip
	local requested = db.showFaction == true
	tooltip = _G.GameTooltip
	local core = E.private.tooltip
	local available = SNL.initialized and core.enable and self:IsSupported()
	active = requested and available and true or false
	if not active then
		Hide(requested and 'unavailable' or 'disabled')
		return
	end
	if not Usable(tooltip) then
		Hide('unavailable')
		return
	end
	if not hooked then
		-- Current ElvUI signature: TT:SetUnitText(tooltip, unit, isPlayerUnit).
		hooksecurefunc(TT, 'SetUnitText', function(_, frame, unit, player)
			if Enabled() then
				Present(frame, unit, player)
			end
		end)
		tooltip:HookScript('OnTooltipCleared', function()
			if Enabled() then
				Hide('cleared')
			end
		end)
		tooltip:HookScript('OnHide', function()
			if Enabled() then
				Hide('hidden')
			end
		end)
		tooltip:HookScript('OnShow', function()
			if Enabled() then
				Faction:RefreshCurrent()
			end
		end)
		hooked = true
	end
	self:RefreshCurrent()
end

-- Comparison is a separate opt-in property lease. Native tooltip behavior and
-- other addons remain authoritative when this feature is off or loses ownership.
local Compare = SNL:NewModule('TooltipComparison', 'AceEvent-3.0')
SNL.TooltipComparison = Compare
local lease, blocked, refreshing, refreshAgain
local comparisonState = 'disabled'
local function CompareRequested()
	local db = E.db.snl.tooltip
	local core = E.private.tooltip
	return SNL.initialized and core.enable == true and not E:IsSecretValue(db.alwaysCompareItems) and db.alwaysCompareItems == true
end
local function ReadCompare()
	local api = _G.C_CVar
	local getter = api and api.GetCVar or _G.GetCVar
	local ok, value = Read(getter, 'alwaysCompareItems')
	if ok and type(value) == 'string' and (value == '0' or value == '1') then
		return value
	end
end
local function WriteCompare(value)
	local api = _G.C_CVar
	local setter = api and api.SetCVar or _G.SetCVar
	if type(setter) ~= 'function' then
		return false
	end
	local ok, success = pcall(setter, 'alwaysCompareItems', value)
	return ok and not E:IsSecretValue(success) and (success == nil or success == true)
end
local function RefreshCompare()
	Compare:UnregisterAllEvents()
	local requested = CompareRequested()
	if not requested and not lease then
		blocked = nil
		comparisonState = 'disabled'
		return
	end
	local current = ReadCompare()
	if lease then
		if current ~= lease.applied then
			-- Unknown reads cannot establish ownership either. Never restore
			-- or reassert after a different owner changed the current property.
			lease = nil
			blocked = 'yielded'
		elseif not requested then
			local original = lease.original
			local releasing = lease
			lease = nil -- detach before a synchronous CVAR_UPDATE callback
			if original ~= current then
				WriteCompare(original)
				local after = ReadCompare()
				if after == current then
					lease = releasing
					comparisonState = 'release-failed'
					return
				end
			end
		end
	end
	if not requested then
		blocked = nil
		comparisonState = 'disabled'
		return
	end
	if blocked then
		comparisonState = blocked
		return
	end
	if not current then
		comparisonState = 'unavailable'
		return
	end
	if not lease then
		local baseline = current
		if current ~= '1' then
			local ok = WriteCompare('1')
			current = ReadCompare()
			if not ok or current ~= '1' then
				blocked = 'write-failed'
				comparisonState = blocked
				return
			end
		end
		lease = { original = baseline, applied = current }
	end
	comparisonState = 'owned'
	Compare:RegisterEvent('CVAR_UPDATE', 'OnCVarUpdate')
	if not CompareRequested() then
		refreshAgain = true
	end
end
function Compare:IsSupported()
	local api = _G.C_CVar
	return type(api and api.GetCVar or _G.GetCVar) == 'function'
		and type(api and api.SetCVar or _G.SetCVar) == 'function'
end
function Compare:GetStatus()
	return comparisonState
end
function Compare:OnCVarUpdate(_, name)
	if E:IsSecretValue(name) or type(name) ~= 'string' or name:lower() ~= 'alwayscompareitems' then
		return
	end
	self:ForUpdateAll()
end
function Compare:ForUpdateAll()
	if refreshing then
		refreshAgain = true
		return
	end
	refreshing = true
	for attempt = 1, 2 do
		refreshAgain = false
		local ok = pcall(RefreshCompare)
		if not ok then
			comparisonState = 'unavailable'
			break
		end
		if not refreshAgain then
			break
		end
	end
	refreshing = false
end
function Compare:Initialize()
	self:ForUpdateAll()
end
SNL:RegisterModule(Compare:GetName())

function Faction:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(Faction:GetName())
