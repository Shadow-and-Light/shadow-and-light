local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local RM = SNL.RaidMarkers
local moverName = 'SNL_RaidMarkerBarMover'
local listener, pending, tooltipOwner
local status = 'disabled'
local modifiers = { 'shift-', 'ctrl-', 'alt-' }
local worldOrder = { 5, 6, 3, 2, 7, 1, 4, 8 }

local function Number(value, fallback, minimum, maximum)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= minimum and value <= maximum and value or fallback
end
function RM:CanUpdate()
	return not InCombatLockdown()
end
function RM:IsSupported()
	return self:GetCapabilities().targetMarkers
		and type(_G.RegisterStateDriver) == 'function' and type(_G.UnregisterStateDriver) == 'function'
		and type(E.CreateMover) == 'function'
end

function RM:GetCapabilities()
	local count = Number(_G.NUM_WORLD_RAID_MARKERS, 0, 0, 8)
	local targets = type(_G.SetRaidTarget) == 'function' and type(_G.GetRaidTargetIndex) == 'function'
	return {
		targetMarkers = targets,
		worldMarkers = targets and count > 0 and type(_G.PlaceRaidMarker) == 'function' and type(_G.ClearRaidMarker) == 'function' and type(
			_G.IsRaidMarkerActive
		) == 'function',
		worldMarkerCount = count,
		petBattles = _G.C_PetBattles and type(_G.C_PetBattles.IsInBattle) == 'function' or false,
	}
end

function RM:GetStatus()
	return pending and 'pending-combat' or status
end

function RM:ValidateVisibility(value)
	if E:IsSecretValue(value) or type(value) ~= 'string' or #value > 1024 or value:find('[%c]') or not value:find('%S') then
		return false, 'invalid-visibility'
	end
	if not self:GetCapabilities().petBattles and value:lower():find('petbattle', 1, true) then
		return false, 'unsupported-petbattle-condition'
	end
	return true
end

local function Visibility(db, capabilities)
	local states = {
		DEFAULT = '[@target,noexists,nogroup] hide; show',
		INPARTY = '[group] show; hide',
		ALWAYS = 'show',
	}
	if E:IsSecretValue(db.visibility) or type(db.visibility) ~= 'string' then return nil, 'invalid-visibility' end
	local value = db.visibility == 'CUSTOM' and db.customVisibility or states[db.visibility]
	local valid, reason = RM:ValidateVisibility(value)
	if not valid then
		return nil, reason
	end
	if capabilities.petBattles then
		value = '[petbattle] hide; ' .. value
	end
	return value
end

local function Mouseover()
	if RM.frame and RM.db then
		RM.frame:SetAlpha(RM.db.mouseover and 0 or 1)
	end
end

local function HideTooltip()
	if tooltipOwner and _G.GameTooltip and GameTooltip:IsOwned(tooltipOwner) then
		GameTooltip:Hide()
	end
	tooltipOwner = nil
end

local function Tooltip(button)
	RM.frame:SetAlpha(1)
	if not RM.db or RM.db.notooltip or not _G.GameTooltip then
		return
	end
	GameTooltip:SetOwner(button, 'ANCHOR_BOTTOM')
	tooltipOwner = button
	GameTooltip:SetText(L['Raid Markers'])
	GameTooltip:AddLine(button.index == 9 and L['Click to clear the mark.'] or L['Click to mark the target.'], 1, 1, 1)
	if button.worldModifier then
		GameTooltip:AddLine(
			string.format(button.index == 9 and L['%sClick to remove all worldmarkers.'] or L['%sClick to place a worldmarker.'], button.worldModifier:upper()),
			1,
			1,
			1
		)
	end
	GameTooltip:Show()
end

local function ClearActions(button)
	for _, prefix in ipairs({ '', 'shift-', 'ctrl-', 'alt-' }) do
		for _, attribute in ipairs({ 'type1', 'macrotext1', 'marker1', 'action1' }) do
			button:SetAttribute(prefix .. attribute, nil)
		end
	end
	button.worldModifier = nil
end

local function Disable()
	if not RM.frame then
		return
	end
	if type(_G.UnregisterStateDriver) == 'function' then UnregisterStateDriver(RM.frame, 'visibility') end
	RM.frame:Hide()
	for _, button in ipairs(RM.frame.buttons) do
		ClearActions(button)
	end
	if E.CreatedMovers[moverName] then
		E:DisableMover(moverName)
	end
	HideTooltip()
end

local function Create()
	local frame = CreateFrame('Frame', 'SNL_RaidMarkerBar', E.UIParent, 'SecureHandlerStateTemplate,BackdropTemplate')
	RM.frame = frame
	frame:Hide()
	frame:SetClampedToScreen(true)
	frame:SetFrameStrata('LOW')
	frame:Point('BOTTOMRIGHT', E.UIParent, 'BOTTOMRIGHT', -1, 200)
	frame:CreateBackdrop('Transparent')
	frame:SetScript('OnEnter', function()
		frame:SetAlpha(1)
	end)
	frame:SetScript('OnLeave', Mouseover)
	frame.buttons = {}
	for index = 1, 9 do
		local button = CreateFrame('Button', 'SNL_RaidMarkerButton' .. index, frame, 'SecureActionButtonTemplate,BackdropTemplate')
		button.index = index
		button:SetTemplate('Transparent')
		-- One release action on both old Classic and modern secure templates,
		-- independent of ActionButtonUseKeyDown. No hidden keybinding buttons.
		button:RegisterForClicks('AnyUp')
		button:SetAttribute('useOnKeyDown', false)
		button:SetAttribute('unit1', 'target')
		button.icon = button:CreateTexture(nil, 'ARTWORK')
		button.icon:Point('TOPLEFT', button, 'TOPLEFT', 2, -2)
		button.icon:Point('BOTTOMRIGHT', button, 'BOTTOMRIGHT', -2, 2)
		button.icon:SetTexture(index == 9 and [[Interface\Buttons\UI-GroupLoot-Pass-Up]] or [[Interface\TargetingFrame\UI-RaidTargetingIcon_]] .. index)
		button:SetScript('OnEnter', Tooltip)
		button:SetScript('OnLeave', function()
			HideTooltip()
			Mouseover()
		end)
		frame.buttons[index] = button
	end
	E:CreateMover(frame, moverName, L['Raid Marker Bar'], nil, nil, nil, 'ALL,S&L,S&L MISC', nil, 'snl, modules, raidmarkerbars')
end

local function ConfigureActions(button, capabilities, modifier)
	ClearActions(button)
	local index = button.index
	local marker = index == 9 and 0 or index
	-- New clients provide native secure raidtarget actions. Older Era/Mists
	-- templates provide secure macrotext instead (see docs/raidmarkers.md).
	if E.Retail or E.Forever or E.TBC or E.Wrath then
		button:SetAttribute('type1', 'raidtarget')
		button:SetAttribute('marker1', marker)
		button:SetAttribute('action1', index == 9 and 'clear' or 'set')
	else
		button:SetAttribute('type1', 'macro')
		button:SetAttribute('macrotext1', (_G.SLASH_TARGET_MARKER1 or '/tm') .. ' ' .. marker)
	end
	local world = worldOrder[index]
	if capabilities.worldMarkers and modifier and (index == 9 or world <= capabilities.worldMarkerCount) then
		button:SetAttribute(modifier .. 'type1', 'worldmarker')
		-- A truthy nonnumeric value prevents fallback to marker1; tonumber yields nil for clear-all.
		button:SetAttribute(modifier .. 'marker1', index == 9 and 'all' or world)
		button:SetAttribute(modifier .. 'action1', index == 9 and 'clear' or 'set')
		button.worldModifier = modifier
	end
end

local function Apply(db, capabilities, visibility)
	if not RM.frame then
		Create()
	end
	RM.db = {}
	for key, value in pairs(db) do
		RM.db[key] = value
	end
	local modifier
	for _, value in ipairs(modifiers) do
		if not E:IsSecretValue(db.modifier) and db.modifier == value then
			modifier = value
		end
	end
	local size = Number(db.buttonSize, 22, 16, 40)
	local spacing = Number(db.spacing, 2, -4, 10)
	local vertical = not E:IsSecretValue(db.orientation) and db.orientation == 'VERTICAL'
	RM.frame:Size(vertical and size + 4 or size * 9 + spacing * 8 + 4, vertical and size * 9 + spacing * 8 + 4 or size + 4)
	for index, button in ipairs(RM.frame.buttons) do
		button:ClearAllPoints()
		button:Size(size, size)
		local position = (not E:IsSecretValue(db.reverse) and db.reverse == true) and (9 - index) or (index - 1)
		button:Point('TOPLEFT', RM.frame, 'TOPLEFT', 2 + (vertical and 0 or position * (size + spacing)), -2 - (vertical and position * (size + spacing) or 0))
		ConfigureActions(button, capabilities, modifier)
	end
	RM.frame.backdrop:SetShown(db.backdrop == true)
	Mouseover()
	-- Invalid custom syntax is contained at the user-input boundary. Do not
	-- leave an old visible/actionable bar behind when a driver is rejected.
	local ok = pcall(RegisterStateDriver, RM.frame, 'visibility', visibility)
	if not ok then
		Disable()
		status = 'invalid-visibility'
		return
	end
	if E.DisabledMovers and E.DisabledMovers[moverName] then
		E:EnableMover(moverName)
	end
	status = 'active'
end

function RM:ForUpdateAll()
	local db = E.db.snl.raidmarkers
	if not self:CanUpdate() then
		if not db.enable and not self.frame then
			pending, status = nil, 'disabled'
			if listener then
				listener:UnregisterEvent('PLAYER_REGEN_ENABLED')
			end
			return
		end
		pending = true
		if not listener then
			listener = CreateFrame('Frame')
			listener:SetScript('OnEvent', function()
				RM:ForUpdateAll()
			end)
		end
		listener:RegisterEvent('PLAYER_REGEN_ENABLED')
		return
	end
	pending = nil
	if listener then
		listener:UnregisterEvent('PLAYER_REGEN_ENABLED')
	end
	if not db.enable then
		Disable()
		status = 'disabled'
		return
	end
	local capabilities = self:GetCapabilities()
	if not self:IsSupported() then
		Disable()
		status = 'target-unavailable'
		return
	end
	local visibility, reason = Visibility(db, capabilities)
	if not visibility then
		Disable()
		status = reason
		return
	end
	Apply(db, capabilities, visibility)
end

-- Older callers use these entry points. Every path shares the combat boundary.
RM.Visibility = RM.ForUpdateAll
RM.UpdateBar = RM.ForUpdateAll
RM.Backdrop = RM.ForUpdateAll
RM.UpdateMouseover = RM.ForUpdateAll
RM.UpdateWorldMarkersAndTooltips = RM.ForUpdateAll

function RM:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end

SNL:RegisterModule(RM:GetName())
