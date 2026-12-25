local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local View = {}
SNL.ArmoryWarningIndicatorView = View

local layout = SNL.ArmorySlotLayout
local pages = { character = {}, inspect = {} }
local titles = { character = 'Character', inspect = 'Inspect' }
local slots = {
	[1] = 'HeadSlot',
	[2] = 'NeckSlot',
	[3] = 'ShoulderSlot',
	[5] = 'ChestSlot',
	[6] = 'WaistSlot',
	[7] = 'LegsSlot',
	[8] = 'FeetSlot',
	[9] = 'WristSlot',
	[10] = 'HandsSlot',
	[11] = 'Finger0Slot',
	[12] = 'Finger1Slot',
	[13] = 'Trinket0Slot',
	[14] = 'Trinket1Slot',
	[15] = 'BackSlot',
	[16] = 'MainHandSlot',
	[17] = 'SecondaryHandSlot',
	[18] = 'RangedSlot',
}

local textures = {
	CLEAR = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\ClearMarker]],
	LEGENDARY = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\LegendaryQuest]],
	PORTAL_BLUE = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\PortalBlue]],
	PORTAL_RED = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\PortalRed]],
	WARNING = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\Warning]],
	CROSS = [[Interface\RAIDFRAME\ReadyCheck-NotReady]],
	SKULL = [[Interface\TargetingFrame\UI-RaidTargetingIcon_8]],
	JOURNAL = [[Interface\EncounterJournal\UI-EJ-WarningTextIcon]],
	QUEST = [[Interface\GossipFrame\AvailableQuestIcon]],
	PASS = [[Interface\Buttons\UI-GroupLoot-Pass-Up]],
	STAR = [[Interface\TargetingFrame\UI-RaidTargetingIcon_1]],
	RUBY = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\RubyAlert]],
	SHIELD = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\WarningIndicators\SplitShield]],
}

function View:TextureValues()
	local values = {}
	for key, path in pairs(textures) do
		values[key] = '|T' .. path .. ':16:16|t ' .. L['SNL_ARMORY_WARNING_INDICATOR_' .. key]
	end
	return values
end

local function Table(value)
	return layout:Public(value) and type(value) == 'table' and value
end
local function Text(value)
	return layout:Public(value) and type(value) == 'string' and value ~= '' and value
end

function View:TextureKey(value)
	return textures[Text(value)] and value or 'WARNING'
end

local function Page(which)
	local key = Text(which) and which:lower()
	return pages[key] and key
end
local function OwnsTooltip(hit)
	return _G.GameTooltip and GameTooltip:IsOwned(hit)
end
local function HideTooltip(hit)
	if OwnsTooltip(hit) then
		GameTooltip:Hide()
	end
end
local function ShowTooltip(hit)
	if not _G.GameTooltip or not hit.unit or not SNL:GetArmoryElementStatus(hit.page, 'warningIndicator') then
		HideTooltip(hit)
		return
	end
	-- The Inspect unit token may have changed since the last gear update.
	local guid = _G.UnitGUID(hit.unit)
	if not layout:Public(guid) or guid ~= hit.guid then
		HideTooltip(hit)
		return
	end
	GameTooltip:SetOwner(hit, 'ANCHOR_RIGHT')
	GameTooltip:SetText(L["SNL_ARMORY_WARNING_INDICATOR_TITLE"])
	if hit.missingEnchant then
		GameTooltip:AddLine(L["SNL_ARMORY_WARNING_INDICATOR_ENCHANT"], 1, 1, 1)
	end
	if hit.emptySocketCount == 1 then
		GameTooltip:AddLine(L["SNL_ARMORY_WARNING_INDICATOR_GEM"], 1, 1, 1)
	elseif hit.emptySocketCount > 1 then
		GameTooltip:AddLine(string.format(L["SNL_ARMORY_WARNING_INDICATOR_GEMS"], hit.emptySocketCount), 1, 1, 1)
	end
	GameTooltip:Show()
end

local function StopPulse(hit)
	if hit.pulseCycle then
		hit.pulse:Stop()
		hit.pulseCycle = nil
		hit:SetAlpha(1)
	end
end

local function UpdatePulse(hit, cycle)
	if not cycle or not hit.CreateAnimationGroup then
		StopPulse(hit)
		return
	end
	if hit.pulseCycle == cycle and hit.pulse:IsPlaying() then
		return
	end
	StopPulse(hit)
	if not hit.pulse then
		-- Fade the frame so an edge bar keeps its own texture alpha.
		hit.pulse = hit:CreateAnimationGroup()
		hit.pulse:SetLooping('BOUNCE')
		hit.fade = hit.pulse:CreateAnimation('Alpha')
		hit.fade:SetSmoothing('IN_OUT')
		hit.fade:SetFromAlpha(1)
		hit.fade:SetToAlpha(0.4)
	end
	hit.pulseCycle = cycle
	hit.fade:SetDuration(cycle / 2)
	hit.pulse:Play()
end

local function OnHide(hit)
	StopPulse(hit)
	HideTooltip(hit)
end

local function CreateIndicator(button, title)
	if InCombatLockdown() and button:IsProtected() then
		return -- Native refreshes visible pages on PLAYER_REGEN_ENABLED.
	end
	local hit = CreateFrame('Frame', nil, button)
	hit:Hide()
	hit.page = title
	hit.texture = hit:CreateTexture(nil, 'OVERLAY')
	hit.texture:SetAllPoints()
	hit:SetFrameLevel(button:GetFrameLevel() + 6)
	hit:SetScript('OnEnter', ShowTooltip)
	hit:SetScript('OnLeave', HideTooltip)
	hit:SetScript('OnHide', OnHide)
	-- Receive hover only. Equipment clicks and drags stay on the slot.
	hit:SetMouseMotionEnabled(true)
	hit:SetMouseClickEnabled(false)
	return hit
end

local function HideIndicator(hit)
	hit.unit, hit.guid = nil, nil
	hit:Hide()
end

function View:Hide(which)
	local page = pages[Page(which)]
	if not page then
		return false, 'invalid-page'
	end
	for _, hit in pairs(page) do
		HideIndicator(hit)
	end
	return true
end

local emptyLayout = {}
local sideBarDefaults = { anchor = 'INSIDE', thickness = 4, offsetsOnly = true }
local weaponBarDefaults = { anchor = 'TOP', thickness = 4, offsetsOnly = true }
local function Style(hit, button, slotID, config, bar, alpha)
	local settings = bar or config
	local weapon = slotID >= 16
	if weapon then
		local weapons = Table(settings.weapons)
		settings = weapons and Table(weapons[slotID]) or emptyLayout
	end
	if bar then
		local color = Table(bar.color) or {}
		layout:Apply(hit, button, slotID, settings, weapon and weaponBarDefaults or sideBarDefaults)
		hit.texture:SetColorTexture(layout:Number(color.r, 1, 0, 1), layout:Number(color.g, 0.25, 0, 1), layout:Number(color.b, 0.1, 0, 1), alpha)
	else
		local anchor = layout.Points[Text(settings.anchor)] and settings.anchor or 'BOTTOMLEFT'
		if not weapon and not layout.LeftSlots[slotID] and settings.mirrorAnchor then
			anchor = layout.OppositePoints[anchor] or anchor
		end
		local size = layout:Number(settings.size, 16, 8, 48)
		local x = layout:OffsetX(slotID, layout:Number(settings.xOffset, 1, -100, 100), anchor, settings.mirrorX)
		hit:ClearAllPoints()
		hit:Size(size, size)
		hit:Point(anchor, button, anchor, x, layout:Number(settings.yOffset, 1, -100, 100))
		local path = textures[View:TextureKey(settings.texture)]
		if hit.texture:SetTexture(path) == false then
			hit.texture:SetTexture(textures.WARNING)
		end
	end
end

function View:Render(which, frame, snapshot)
	local key = Page(which)
	if not key then
		return false, 'invalid-page'
	end
	local title = titles[key]
	local allowed, reason = SNL:GetArmoryElementStatus(title, 'warningIndicator')
	local armory = E.db.snl.armory
	local config = armory[key] and Table(armory[key].warningIndicator)
	if not allowed or not config or not layout:Public(config.enable) or config.enable ~= true then
		self:Hide(key)
		return false, not allowed and reason or 'disabled'
	end
	local data = Table(snapshot)
	if not frame or not data or Text(data.state) ~= 'ready' or not Table(data.slots) or not Text(data.unit) or not Text(data.guid) then
		self:Hide(key)
		return false, 'snapshot-unavailable'
	end
	local bar = Text(config.style) == 'BAR' and (Table(config.bar) or {})
	local alpha = bar and layout:Number(bar.alpha, 1, 0, 1)
	-- A transparent bar should leave the slot's normal tooltip accessible.
	if alpha == 0 then
		return self:Hide(key)
	end
	local cycle = layout:Public(config.pulse) and config.pulse == true and layout:Number(config.pulseCycle, 2, 0.8, 5)
	local page = pages[key]
	for slotID, suffix in pairs(slots) do
		local button = _G[title .. suffix]
		local hit = page[slotID]
		if hit and hit:GetParent() ~= button then
			HideIndicator(hit)
			page[slotID], hit = nil, nil
		end
		local fact = Table(data.slots[slotID])
		local enchant = fact and layout:Public(fact.missingEnchant) and fact.missingEnchant == true
		local count = fact and layout:Number(fact.emptySocketCount, 0, 0, 32) or 0
		if count ~= math.floor(count) then
			count = 0
		end
		if button and (enchant or count > 0) and not (button.IsForbidden and button:IsForbidden()) then
			if not hit then
				hit = CreateIndicator(button, title)
				page[slotID] = hit
			end
			if hit then
				hit.unit, hit.guid = data.unit, data.guid
				hit.missingEnchant, hit.emptySocketCount = enchant, count
				Style(hit, button, slotID, config, bar, alpha)
				hit:Show()
				UpdatePulse(hit, cycle)
				if OwnsTooltip(hit) then
					ShowTooltip(hit)
				end
			end
		elseif hit then
			HideIndicator(hit)
		end
	end
	return true
end
