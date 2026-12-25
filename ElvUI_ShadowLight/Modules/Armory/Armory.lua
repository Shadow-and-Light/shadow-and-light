local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local GetAverageItemLevel = GetAverageItemLevel
local Armory = SNL:NewModule('Armory')
SNL.Armory = Armory

local listener, inspectSession, refreshStatsLayout
local bound, allowed, configured, dirty, registered = {}, {}, {}, {}, {}
local elementPolicy = { Character = {}, Inspect = {} }
local policyElements = { 'ilvl', 'enchant', 'gem', 'durability', 'quality', 'decoration', 'appearance', 'warningIndicator', 'modelStyle', 'stats', 'layout', 'controls' }
local rejectedEvents = {}
-- Retail and Forever have extra stat rows. Blizzard updates the legacy rows.
local statEvents = SNL.ArmoryStatsModel
	and {
		UNIT_LEVEL = true,
		UNIT_STATS = true,
		UNIT_RESISTANCES = true,
		UNIT_DAMAGE = true,
		UNIT_RANGEDDAMAGE = true,
		UNIT_ATTACK_SPEED = true,
		UNIT_ATTACK_POWER = true,
		UNIT_RANGED_ATTACK_POWER = true,
		UNIT_ATTACK = true,
		PLAYER_DAMAGE_DONE_MODS = true,
		COMBAT_RATING_UPDATE = true,
		UNIT_AURA = true,
		UNIT_MAXHEALTH = true,
		UNIT_POWER_UPDATE = true,
		UNIT_MAXPOWER = true,
		UNIT_DISPLAYPOWER = true,
		UNIT_SPELL_HASTE = true,
		MASTERY_UPDATE = true,
		PLAYER_TALENT_UPDATE = true,
		ACTIVE_TALENT_GROUP_CHANGED = true,
		SPELL_POWER_CHANGED = true,
		SPEED_UPDATE = true,
		LIFESTEAL_UPDATE = true,
		AVOIDANCE_UPDATE = true,
	}
local gearElements = { 'ilvl', 'enchant', 'gem', 'durability', 'quality', 'decoration', 'appearance', 'warningIndicator' }
local elapsed, policyElapsed = 0, 0
local SyncPolicy, Queue

local function UnitGUID(unit)
	if E:IsSecretValue(unit) or type(unit) ~= 'string' then
		return
	end
	local guid = _G.UnitGUID(unit)
	if not E:IsSecretValue(guid) and type(guid) == 'string' then
		return guid
	end
end

local function Frame(which)
	return _G[which .. 'Frame']
end

local function Visible(frame)
	if not frame or type(frame.IsShown) ~= 'function' then
		return false
	end
	local shown = frame:IsShown()
	return not E:IsSecretValue(shown) and shown == true
end

local function Hide(which, keepReady)
	dirty[which] = nil
	if Armory.preview == which then Armory:ClearGearPreview() end
	if which == 'Inspect' then
		if not keepReady then inspectSession = nil end
		if SNL.ArmoryInspectProgress then SNL.ArmoryInspectProgress:Hide() end
		if SNL.ArmoryInspectStatusView then SNL.ArmoryInspectStatusView:Hide() end
	end
	if SNL.ArmoryItemLevelView then
		SNL.ArmoryItemLevelView:Hide(which)
	end
	if SNL.ArmoryEnhancementView then
		SNL.ArmoryEnhancementView:Hide(which)
	end
	if SNL.ArmoryDurabilityView then
		SNL.ArmoryDurabilityView:Hide(which)
	end
	if SNL.ArmoryQualityView then
		SNL.ArmoryQualityView:Hide(which)
	end
	if SNL.ArmoryDecorationView then
		SNL.ArmoryDecorationView:Hide(which)
	end
	if SNL.ArmoryAppearanceView then
		SNL.ArmoryAppearanceView:Hide(which)
	end
	if SNL.ArmoryWarningIndicatorView then
		SNL.ArmoryWarningIndicatorView:Hide(which)
	end
	if SNL.ArmoryModelStyleView then
		SNL.ArmoryModelStyleView:Hide(which)
	end
	if which == 'Character' and SNL.ArmoryStatsStyle then
		SNL.ArmoryStatsStyle:HideLegacy()
	end
	if SNL.ArmoryStatsView then
		SNL.ArmoryStatsView:Hide(which)
	end
end

local function PageOptions(which)
	local armory = E.db.snl.armory
	return armory[which == 'Character' and 'character' or 'inspect']
end

local function NeedsGear(which)
	local policy = elementPolicy[which]
	if which == 'Character' and policy.stats and not GetAverageItemLevel and PageOptions(which).stats.averageItemLevel.enable then
		return true
	end
	for _, element in ipairs(gearElements) do
		if policy[element] then
			return true
		end
	end
	return false
end

local function PendingChanges()
	return (SNL.ArmoryStatsView and SNL.ArmoryStatsView:HasPending())
		or (SNL.ArmoryCharacterLayout and SNL.ArmoryCharacterLayout:HasPending())
		or (SNL.ArmoryInspectLayout and SNL.ArmoryInspectLayout:HasPending())
		or (SNL.ArmoryModelBackdrop and SNL.ArmoryModelBackdrop:HasPending())
		or (SNL.ArmoryModelControls and SNL.ArmoryModelControls:HasPending())
end

local function InspectMatches()
	local frame = Frame('Inspect')
	return inspectSession and not inspectSession.unavailable and frame and UnitGUID(frame.unit) == inspectSession.guid
end

local function CanPreview(which)
	local policy = elementPolicy[which]
	return policy.enchant or policy.gem or policy.warningIndicator or policy.durability
end

function Armory:PreviewGear(which, enabled)
	if self.preview then
		local previous = self.preview
		self:ClearGearPreview(true)
		Queue(previous)
	end
	if not enabled or InCombatLockdown() then return end
	local paper = which == 'Character' and _G.PaperDollFrame or _G.InspectPaperDollFrame
	if not allowed[which] or not Visible(Frame(which)) or not paper or not paper:IsVisible()
		or (which == 'Inspect' and not InspectMatches()) or not CanPreview(which) then
		SNL:Print(L["SNL_ARMORY_PREVIEW_OPEN"])
		return
	end
	self:ShowGearPreview(which, paper)
	Queue(which)
end

local function InspectDisconnected(unit)
	if not _G.UnitIsConnected then return false end
	local connected = _G.UnitIsConnected(unit)
	return not E:IsSecretValue(connected) and connected == false
end

local function SyncInspect()
	if not inspectSession then return end
	local frame = Frame('Inspect')
	local guid = frame and UnitGUID(frame.unit)
	if not frame or (guid and guid ~= inspectSession.guid) then
		Hide('Inspect')
		return
	end
	if not allowed.Inspect or not Visible(frame) then return end

	if not guid or InspectDisconnected(frame.unit) then
		if not inspectSession.unavailable then
			inspectSession.unavailable = true
			Hide('Inspect', true)
		end
		if SNL.ArmoryInspectStatusView and (not _G.InspectPaperDollFrame or Visible(_G.InspectPaperDollFrame)) then
			SNL.ArmoryInspectStatusView:Show(frame)
		end
	elseif inspectSession.unavailable then
		inspectSession.unavailable = nil
		if SNL.ArmoryInspectStatusView then SNL.ArmoryInspectStatusView:Hide() end
		Queue('Inspect')
	end
end

local function ObservingVisible()
	return (configured.Character and Visible(Frame('Character'))) or (configured.Inspect and Visible(Frame('Inspect')))
end

local function RenderGear(which, frame, snapshot, details, appearance, appearanceSnapshot, warningIndicator, indicatorSnapshot)
	if SNL.ArmoryItemLevelView then
		SNL.ArmoryItemLevelView:Render(which, frame, snapshot)
	end
	if SNL.ArmoryEnhancementView then
		SNL.ArmoryEnhancementView:Render(which, frame, details)
	end
	if SNL.ArmoryDurabilityView then
		SNL.ArmoryDurabilityView:Render(which, frame, details)
	end
	if SNL.ArmoryQualityView then
		SNL.ArmoryQualityView:Render(which, frame, snapshot)
	end
	if SNL.ArmoryDecorationView then
		SNL.ArmoryDecorationView:Render(which, frame, snapshot)
	end
	if SNL.ArmoryAppearanceView then
		if appearance then
			SNL.ArmoryAppearanceView:Render(which, frame, appearanceSnapshot)
		else
			SNL.ArmoryAppearanceView:Hide(which)
		end
	end
	if SNL.ArmoryWarningIndicatorView then
		if warningIndicator then
			SNL.ArmoryWarningIndicatorView:Render(which, frame, indicatorSnapshot)
		else
			SNL.ArmoryWarningIndicatorView:Hide(which)
		end
	end
	if SNL.ArmoryModelStyleView then
		SNL.ArmoryModelStyleView:Render(which, frame)
	end
	if SNL.ArmoryModelBackdrop then
		SNL.ArmoryModelBackdrop:Sync()
	end
end

function Armory:Render(which, statsOnly)
	-- Policy is checked immediately before every read and render, including hooks
	-- installed in a previous enabled session which cannot be removed later.
	SyncPolicy()
	local frame = Frame(which)
	if not allowed[which] or not Visible(frame) then
		Hide(which, configured[which] and Visible(frame))
		return
	end
	local unit, session = 'player'
	if which == 'Inspect' then
		if _G.InspectPaperDollFrame and not Visible(_G.InspectPaperDollFrame) then
			Hide(which, true)
			return
		end
		if not InspectMatches() then return end
		unit, session = frame.unit, inspectSession
	end
	if InCombatLockdown() and (not (E.Retail or E.Forever) or frame:IsProtected()) then
		return
	end
	local enchant = SNL:GetArmoryElementStatus(which, 'enchant')
	local gems = SNL:GetArmoryElementStatus(which, 'gem')
	local durability = SNL:GetArmoryElementStatus(which, 'durability')
	local appearance = SNL:GetArmoryElementStatus(which, 'appearance')
	local warningIndicator = SNL:GetArmoryElementStatus(which, 'warningIndicator')
	local stats = which == 'Character' and SNL:GetArmoryElementStatus(which, 'stats')
	if stats and SNL.ArmoryStatsView and type(SNL.ArmoryStatsView.ShouldRead) == 'function' then
		stats = SNL.ArmoryStatsView:ShouldRead(which, frame)
	end
	local options = PageOptions(which)
	local indicatorOptions = options.warningIndicator or {}
	local missingEnchantIndicator = warningIndicator and indicatorOptions.missingEnchants ~= false
	local missingGemIndicator = warningIndicator and indicatorOptions.emptySockets ~= false
	local missingText = enchant and options.enchant and options.enchant.showMissing == true
	local guid = UnitGUID(unit)
	if not guid then
		Hide(which)
		return
	end
	-- Only the equipped fallback needs gear on a statistics update.
	local showAverage = stats and options.stats.averageItemLevel.enable
	statsOnly = statsOnly and (not showAverage or GetAverageItemLevel ~= nil)
	local useCache = session and not session.bufferCurrent
	local snapshot = useCache and session.gear
	local appearanceSnapshot = useCache and session.appearance
	if not snapshot and not statsOnly and NeedsGear(which) then
		snapshot = SNL.ArmoryModel:Snapshot(unit, {
			enhancements = enchant or gems or warningIndicator,
			gemMetadata = gems,
			tooltipDetails = enchant or gems or warningIndicator,
			enchantNames = enchant,
			enchantEligibility = missingText or missingEnchantIndicator,
			tooltipSockets = gems or missingGemIndicator,
			durability = durability,
			cosmetics = appearance,
		})
		if session and elementPolicy.Inspect.average then
			snapshot.averageItemLevel = SNL.ArmoryModel:InspectItemLevel(snapshot)
		end
	elseif not snapshot then
		snapshot = { unit = unit, guid = guid, status = 'ready', slots = {} }
	end
	if not useCache and not statsOnly and appearance and SNL.ArmoryAppearanceModel then
		local appearanceOptions = options.appearance or {}
		local collectionOptions = appearanceOptions.collection or {}
		appearanceSnapshot = SNL.ArmoryAppearanceModel:Snapshot(snapshot, {
			enabled = true,
			which = which,
			readyGUID = session and session.guid,
			metadata = true,
			collection = which == 'Inspect' and collectionOptions.enable == true,
		})
	end
	local details = self.preview == which and self.previewGear or snapshot
	local indicatorSnapshot = not statsOnly and warningIndicator and SNL.ArmoryWarningIndicatorModel and SNL.ArmoryWarningIndicatorModel:Evaluate(details, {
		enabled = true,
		emptySockets = missingGemIndicator,
		missingEnchants = missingEnchantIndicator,
	})
	local statsSnapshot = stats and SNL.ArmoryStatsModel and SNL.ArmoryStatsModel:Snapshot('player', {
		enable = true,
		rows = options.stats.rows,
		useDefaults = true,
	})
	if snapshot.guid ~= guid or UnitGUID(unit) ~= guid or (statsSnapshot and statsSnapshot.guid and statsSnapshot.guid ~= guid) then
		Hide(which)
		return
	end
	if session and session ~= inspectSession then return end
	-- A model read or another addon may synchronously change settings/identity.
	local stillAllowed, _, stillConfigured = SNL:GetArmoryPageStatus(which)
	if not stillAllowed or not Visible(frame) or (which == 'Inspect' and not InspectMatches()) then
		Hide(which, stillConfigured and Visible(frame))
		return
	end
	if not statsOnly then
		if session then
			session.gear, session.appearance = snapshot, appearanceSnapshot
		end
		RenderGear(which, frame, snapshot, details, appearance, appearanceSnapshot, warningIndicator, indicatorSnapshot)
	end
	if which == 'Inspect' and SNL.ArmoryInspectProgress then
		SNL.ArmoryInspectProgress:Render(frame, guid)
	end
	if which == 'Character' and SNL.ArmoryStatsView then
		if stats then
			if showAverage then
				-- Mists uses Blizzard's rows and only needs our item level values.
				statsSnapshot = statsSnapshot or {}
				statsSnapshot.averageItemLevel, statsSnapshot.overallItemLevel = SNL.ArmoryModel:AverageItemLevel(snapshot)
			end
			-- Equipment and combat events can change values without changing the layout.
			if SNL.ArmoryStatsView:Render(which, frame, statsSnapshot, not refreshStatsLayout) then
				refreshStatsLayout = nil
			end
		else
			SNL.ArmoryStatsView:Hide(which)
		end
	elseif which == 'Character' and SNL.ArmoryStatsStyle then
		SNL.ArmoryStatsStyle:Legacy(snapshot)
	end
end

local function Update(_, seconds)
	policyElapsed = policyElapsed + seconds
	if policyElapsed >= 0.25 then
		policyElapsed = 0
		SyncPolicy()
	end
	if not configured.Character and not configured.Inspect then
		return
	end
	elapsed = elapsed + seconds
	if elapsed < 0.05 then
		return
	end
	elapsed = 0
	local character, inspect = dirty.Character, dirty.Inspect
	dirty.Character, dirty.Inspect = nil, nil
	if character then
		Armory:Render('Character', character == 'stats')
	end
	if inspect then
		Armory:Render('Inspect')
	end
	if not dirty.Character and not dirty.Inspect and not ObservingVisible() then
		listener:SetScript('OnUpdate', nil)
	end
end

Queue = function(which, reason)
	if not allowed[which] then
		return
	end
	-- A stat event must never downgrade a pending equipment or opening update.
	if reason == 'stats' then
		dirty[which] = dirty[which] or 'stats'
	else
		dirty[which] = true
	end
	-- Finish Blizzard's show handlers, then style before the next paint.
	-- Opening should not expose native rows for the normal 50ms event delay.
	if reason == 'show' then
		elapsed = 0.05
	end
	listener:SetScript('OnUpdate', Update)
end

function Armory:QueueStats()
	Queue('Character', 'stats')
	elapsed = 0.05
end

local function QueueInspectUpdate(event)
	if not inspectSession or not Visible(Frame('Inspect')) or not InspectMatches() then return end
	local gear = inspectSession.gear
	if not inspectSession.bufferCurrent and gear then
		-- Inventory reads take a unit. A change to this player's gear or an
		-- item finishing loading can refresh it independently of transmog.
		local itemLoaded = event == 'GET_ITEM_INFO_RECEIVED' or event == 'ITEM_DATA_LOAD_RESULT'
		if event ~= 'UNIT_INVENTORY_CHANGED' and not (itemLoaded and gear.loading) then return end
		inspectSession.gear = nil
	end
	Queue('Inspect')
end

local function OnEvent(_, event, arg)
	if event == 'PLAYER_AVG_ITEM_LEVEL_UPDATE' or (statEvents and statEvents[event]) then
		if event:sub(1, 5) == 'UNIT_' and (E:IsSecretValue(arg) or arg ~= 'player') then
			return
		end
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character', 'stats')
		end
		return
	end
	if event == 'PLAYER_REGEN_ENABLED' and SNL.ArmoryStatsView then
		SNL.ArmoryStatsView:Flush()
	end
	SyncPolicy()
	if not configured.Character and not configured.Inspect then
		return
	end
	if event == 'PLAYER_REGEN_ENABLED' then
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character')
		end
		QueueInspectUpdate()
	elseif event == 'TRANSMOG_COLLECTION_UPDATED' or event == 'TRANSMOGRIFY_SUCCESS' or event == 'TRANSMOG_OUTFITS_CHANGED' then
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character')
		end
		QueueInspectUpdate()
	elseif event == 'ADDON_LOADED' then
		-- SyncPolicy binds newly created native frames without loading Blizzard UI.
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character')
		end
	elseif event == 'INSPECT_READY' then
		local frame = Frame('Inspect')
		if configured.Inspect and frame and not E:IsSecretValue(arg) and type(arg) == 'string' and UnitGUID(frame.unit) == arg then
			inspectSession = inspectSession or { guid = arg }
			inspectSession.bufferCurrent = true
			Queue('Inspect') -- Blizzard may show the frame later in this event dispatch.
		elseif inspectSession then
			-- Another inspect owns the shared buffer. Restyle the open player's
			-- last verified gear without reading the other player's transmog.
			inspectSession.bufferCurrent = false
		end
	elseif event == 'PLAYER_ENTERING_WORLD' then
		if configured.Inspect then
			Hide('Inspect')
		end
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character')
		end
	elseif event == 'UNIT_INVENTORY_CHANGED' or event == 'UNIT_MODEL_CHANGED' or event == 'UNIT_CONNECTION' then
		if inspectSession and UnitGUID(arg) == inspectSession.guid then
			QueueInspectUpdate(event)
		end
	elseif event == 'PLAYER_EQUIPMENT_CHANGED' or event == 'UPDATE_INVENTORY_DURABILITY' then
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character')
		end
	elseif event == 'GET_ITEM_INFO_RECEIVED' or event == 'ITEM_DATA_LOAD_RESULT' then
		if allowed.Character and Visible(Frame('Character')) then
			Queue('Character')
		end
		QueueInspectUpdate(event)
	end
end

local function OnAmmoVisibility(ammo)
	if ammo == _G.CharacterAmmoSlot and Visible(_G.CharacterFrame) then
		Queue('Character', 'show')
	end
end

local function Bind(which, frame)
	if not frame or bound[which] == frame then
		return
	end
	bound[which] = frame
	local ammo = which == 'Character' and _G.CharacterAmmoSlot
	if ammo and not ammo:IsForbidden() then
		ammo:HookScript('OnShow', OnAmmoVisibility)
		ammo:HookScript('OnHide', OnAmmoVisibility)
	end
	frame:HookScript('OnShow', function()
		SyncPolicy()
		if bound[which] ~= frame or not configured[which] then
			return
		end
		if which == 'Character' or InspectMatches() then
			Queue(which, 'show')
		end
	end)
	frame:HookScript('OnHide', function()
		SyncPolicy()
		if bound[which] == frame then
			Hide(which)
		end
	end)
end

local function BindInspectPaperDoll(paper)
	if not paper or bound.InspectPaperDoll == paper then
		return
	end
	bound.InspectPaperDoll = paper
	paper:HookScript('OnShow', function()
		if bound.InspectPaperDoll ~= paper then
			return
		end
		SyncPolicy()
		if allowed.Inspect and InspectMatches() then
			Queue('Inspect')
		end
	end)
	paper:HookScript('OnHide', function()
		if bound.InspectPaperDoll ~= paper then
			return
		end
		SyncPolicy()
		Hide('Inspect', true)
	end)
end

SyncPolicy = function()
	if SNL.ArmoryInspectLayout then
		SNL.ArmoryInspectLayout:Update()
	end
	if SNL.ArmoryModelControls then
		SNL.ArmoryModelControls:Sync()
	end
	if SNL.ArmoryCharacterLayout then
		SNL.ArmoryCharacterLayout:Update()
	end
	if SNL.ArmoryModelBackdrop then
		SNL.ArmoryModelBackdrop:Sync()
	end
	local newlyAllowed, elementsChanged = {}, {}
	for _, which in ipairs({ 'Character', 'Inspect' }) do
		local active, _, requested = SNL:GetArmoryPageStatus(which)
		newlyAllowed[which] = active == true and not allowed[which]
		allowed[which] = active == true
		configured[which] = requested == nil and allowed[which] or requested == true
		-- A layout can keep the page active while another element changes
		-- provider. Refresh those leaves too, even if page policy is unchanged.
		for _, element in ipairs(policyElements) do
			local enabled = SNL:GetArmoryElementStatus(which, element) == true
			if elementPolicy[which][element] ~= enabled then
				elementsChanged[which] = true
				elementPolicy[which][element] = enabled
			end
		end
		if not allowed[which] then
			Hide(which, configured[which])
		end
	end
	-- ElvUI draws the Inspect average even when its per-slot labels are off.
	local inspect = elementPolicy.Inspect
	local average = inspect.ilvl and PageOptions('Inspect').ilvl.showAverage
	if average and not (E.Classic or E.TBC) then
		local info = E.db.general.itemLevel
		if info and info.displayInspectInfo then average = false end
	end
	if inspect.average ~= average then
		inspect.average = average
		elementsChanged.Inspect = true
	end
	if inspectSession and elementsChanged.Inspect then
		-- A preset can take over details that ElvUI was displaying before.
		inspectSession.gear = nil
	end
	local preview = Armory.preview
	if preview and (not CanPreview(preview) or InCombatLockdown() or GetTime() >= Armory.previewUntil or not Armory.previewPaper:IsVisible()) then
		Armory:ClearGearPreview()
		Queue(preview)
	end
	SyncInspect()
	if not configured.Character and not configured.Inspect and not PendingChanges() then
		if listener then
			listener:UnregisterAllEvents()
			registered = {}
			listener:SetScript('OnUpdate', nil)
		end
		return
	end
	if not listener then
		listener = CreateFrame('Frame')
		listener:SetScript('OnEvent', OnEvent)
	end
	-- Active pages and deferred releases both need the end-of-combat event.
	local desired = { PLAYER_REGEN_ENABLED = true }
	local characterGear = NeedsGear('Character')
	if characterGear or NeedsGear('Inspect') then
		desired.GET_ITEM_INFO_RECEIVED = true
		desired.ITEM_DATA_LOAD_RESULT = true
	end
	if configured.Character or configured.Inspect then
		desired.PLAYER_ENTERING_WORLD = true
	end
	if elementPolicy.Character.layout or elementPolicy.Inspect.layout then
		desired.ADDON_LOADED = true
	end
	if elementPolicy.Character.stats then
		if SNL.ArmoryStatsView and type(SNL.ArmoryStatsView.Observe) == 'function' then
			SNL.ArmoryStatsView:Observe()
			desired.ADDON_LOADED = true
		end
		if Visible(Frame('Character')) then
			if statEvents then
				for event in pairs(statEvents) do
					desired[event] = true
				end
			end
			if GetAverageItemLevel and E.db.snl.armory.character.stats.averageItemLevel.enable then
				desired.PLAYER_AVG_ITEM_LEVEL_UPDATE = true
			end
		end
	end
	if elementPolicy.Character.appearance or elementPolicy.Inspect.appearance then
		desired.TRANSMOG_COLLECTION_UPDATED = true
	end
	if elementPolicy.Character.appearance then
		desired.TRANSMOGRIFY_SUCCESS = true
		desired.TRANSMOG_OUTFITS_CHANGED = true
	end
	if configured.Character then
		if characterGear or elementPolicy.Character.stats then
			desired.PLAYER_EQUIPMENT_CHANGED = true
		end
		if elementPolicy.Character.durability then
			desired.UPDATE_INVENTORY_DURABILITY = true
		end
		Bind('Character', Frame('Character'))
	end
	if configured.Inspect then
		desired.INSPECT_READY = true
		desired.PLAYER_TARGET_CHANGED = true
		desired.GROUP_ROSTER_UPDATE = true
		desired.UNIT_INVENTORY_CHANGED = true
		desired.UNIT_MODEL_CHANGED = true
		desired.UNIT_CONNECTION = true
		Bind('Inspect', Frame('Inspect'))
		BindInspectPaperDoll(_G.InspectPaperDollFrame)
	end
	if (configured.Character and not Frame('Character')) or (configured.Inspect and not Frame('Inspect')) then
		desired.ADDON_LOADED = true
	end
	for name in pairs(registered) do
		if not desired[name] then
			listener:UnregisterEvent(name)
			registered[name] = nil
		end
	end
	for name in pairs(desired) do
		if not registered[name] and not rejectedEvents[name] then
			local ok = pcall(listener.RegisterEvent, listener, name)
			registered[name], rejectedEvents[name] = ok or nil, not ok or nil
		end
	end
	for _, which in ipairs({ 'Character', 'Inspect' }) do
		if allowed[which] and (newlyAllowed[which] or elementsChanged[which]) and Visible(Frame(which)) and (which == 'Character' or InspectMatches()) then
			Queue(which)
		end
	end
	if ObservingVisible() then
		listener:SetScript('OnUpdate', Update)
	end
end

function Armory:ForUpdateAll()
	refreshStatsLayout = true
	SyncPolicy()
	if allowed.Character and Visible(Frame('Character')) then
		Queue('Character')
	end
	if allowed.Inspect and Visible(Frame('Inspect')) and InspectMatches() then
		Queue('Inspect')
	end
end

function Armory:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(Armory:GetName())
