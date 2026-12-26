local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local Armory = SNL.Armory
local GetTime, UnitGUID = GetTime, UnitGUID
local markers = {}

-- Only the enhancement, warning and durability views receive these examples.
-- Never replace the inventory snapshot used by averages, gear checks or Inspect.
local function SampleSlot(percent, enchant, sockets)
	local slot = {
		state = 'ready',
		details = { state = 'ready' },
		durability = { state = 'ready', current = percent, max = 100, percent = percent },
	}
	if enchant then
		slot.details.enchant = { state = 'ready', text = enchant }
	elseif enchant == false then
		slot.enhancements = { enchant = { state = 'none', eligible = true } }
		slot.details.enchant = { state = 'unknown' }
	end
	if sockets then
		slot.details.sockets = { state = 'ready', count = #sockets, entries = sockets }
	end
	return slot
end

function Armory:ShowGearPreview(which, paper)
	local unit = which == 'Character' and 'player' or _G.InspectFrame.unit
	if E:IsSecretValue(unit) or not unit then return end
	local guid = UnitGUID(unit)
	if E:IsSecretValue(guid) or not guid then return end
	local red = { state = 'filled', icon = 'Interface\\Icons\\INV_Misc_Gem_Ruby_02' }
	local blue = { state = 'filled', icon = 'Interface\\Icons\\INV_Misc_Gem_Sapphire_02' }
	local empty = { state = 'empty', socketType = 'Red' }
	local strength = '+15 ' .. _G.ITEM_MOD_STRENGTH_SHORT
	local agility = '+12 ' .. _G.ITEM_MOD_AGILITY_SHORT
	self.previewGear = {
		unit = unit, guid = guid, status = 'ready',
		durabilityScope = which == 'Character' and 'player' or nil,
		slots = {
			[1] = SampleSlot(97, nil, { red, empty }),
			[3] = SampleSlot(72, strength, { blue }),
			[5] = SampleSlot(45, false, { red, blue }),
			[7] = SampleSlot(82, agility, { empty }),
			[8] = SampleSlot(12, false),
			[10] = SampleSlot(61, strength, { red, blue }),
			[16] = SampleSlot(88, agility, { red }),
			[17] = SampleSlot(34, false, { empty }),
			[18] = SampleSlot(65, agility, { blue }),
		},
	}
	local label = markers[paper]
	if not label then
		label = paper:CreateFontString(nil, 'OVERLAY')
		label:FontTemplate()
		label:Point('TOPLEFT', paper, 'TOPLEFT', 12, -28)
		label:SetTextColor(1, 0.82, 0)
		label:SetText(L["SNL_ARMORY_PREVIEW"])
		markers[paper] = label
	end
	label:Show()
	self.preview, self.previewPaper, self.previewUntil = which, paper, GetTime() + 45
end

function Armory:ClearGearPreview(fromOptions)
	local which = self.preview
	markers[self.previewPaper]:Hide()
	self.preview, self.previewPaper, self.previewUntil, self.previewGear = nil, nil, nil, nil
	SNL.ArmoryEnhancementView:Hide(which)
	SNL.ArmoryDurabilityView:Hide(which)
	SNL.ArmoryWarningIndicatorView:Hide(which)

	-- A timeout or a closed equipment window also clears the options toggle.
	local dialog = E.Libs.AceConfigDialog
	if not fromOptions and not InCombatLockdown() and dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI then
		E.Libs.AceConfigRegistry:NotifyChange('ElvUI')
	end
end
