local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local name = 'S&L Item Level'
local native = type(GetAverageItemLevel) == 'function'
local RequestItem = C_Item and C_Item.RequestLoadItemDataByID
local events = { 'LOADING_SCREEN_DISABLED', 'PLAYER_EQUIPMENT_CHANGED' }
local formats = { [0] = '%.0f', '%.1f', '%.2f' }

if native then
	events[#events + 1] = 'UNIT_INVENTORY_CHANGED'
	events[#events + 1] = 'PLAYER_AVG_ITEM_LEVEL_UPDATE'
else
	events[#events + 1] = 'GET_ITEM_INFO_RECEIVED'
	if RequestItem then
		events[#events + 1] = 'ITEM_DATA_LOAD_RESULT'
	end
end

local function Selected(panel)
	local data = DT.AssignedDatatexts and DT.AssignedDatatexts[panel]
	return data and data.name == name
end

local function ReadLevels(panel, retry)
	local equipped, overall, pending, pvp = SNL.ArmoryModel:AverageItemLevel()
	local levels = { equipped = equipped, overall = overall, pvp = pvp, pending = pending }
	panel.snlItemLevels = levels
	if pending and RequestItem and not retry then
		for id in pairs(pending) do
			RequestItem(id)
		end
	end
	return levels
end

local function Level(value, decimals)
	if value == nil then
		return '?'
	end
	return string.format(formats[decimals] or formats[0], value)
end

local function Render(panel, levels)
	local config = E.db.snl.dt.itemlevel
	local mode = native and config.display or 'equipped'
	local color = panel.snlItemLevelColor or ''
	local default, values
	if mode == 'both' then
		local equipped = Level(levels.equipped, config.decimals)
		local overall = Level(levels.overall, config.decimals)
		if not config.noLabel and config.label == '' then
			local left = L['SNL_DT_EQUIPPED'] .. ': ' .. color .. equipped .. '|r'
			local right = L['SNL_DT_OVERALL'] .. ': ' .. color .. overall .. '|r'
			panel.text:SetText(left .. ' / ' .. right)
			local clipped = panel.text:IsTruncated()
			if E:IsSecretValue(clipped) or not clipped then
				return
			end
			default = _G.ITEM_LEVEL_ABBR or L['Item Level']
		end
		values = equipped .. ' / ' .. overall
	else
		values = Level(levels[mode], config.decimals)
		default = mode == 'overall' and L['SNL_DT_OVERALL'] or L['SNL_DT_EQUIPPED']
	end
	panel.text:SetText(DTP:LabelPrefix(config, default) .. color .. values .. '|r')
end

local function OnEvent(panel, event, arg, success)
	if not Selected(panel) then
		return
	end
	if event == 'UNIT_INVENTORY_CHANGED' and (E:IsSecretValue(arg) or arg ~= 'player') then
		return
	end
	local retry = event == 'GET_ITEM_INFO_RECEIVED' or event == 'ITEM_DATA_LOAD_RESULT'
	if retry then
		local pending = panel.snlItemLevels and panel.snlItemLevels.pending
		if not pending or E:IsSecretValue(arg) or not pending[arg] or E:IsSecretValue(success) or success == false then
			return
		end
		pending[arg] = nil
		if next(pending) then
			return
		end
	end
	Render(panel, ReadLevels(panel, retry))
end

local warningOptions = { enabled = true, missingEnchants = true, emptySockets = true }
local enchantIcon = '|T136244:13:13:0:0:50:50:4:46:4:46|t'
local socketIcon = [[|TInterface\ItemSocketingFrame\UI-EmptySocket-Prismatic:14:14|t]]
SNL.Datatexts.itemLevelWarningKey = enchantIcon .. ' ' .. L['SNL_ARMORY_WARNING_INDICATOR_ENCHANT'] .. '\n' .. socketIcon .. ' ' .. L['SNL_ARMORY_WARNING_INDICATOR_EMPTY']

local function AddLevel(label, value, average, itemText)
	if not value then
		DT.tooltip:AddDoubleLine(label, L['SNL_DT_UNAVAILABLE'], 1, 1, 1, 0.6, 0.6, 0.6)
		return
	end
	local text = itemText or string.format('%.2f', value)
	if average then
		DT.tooltip:AddDoubleLine(label, text, 1, 1, 1, E:ColorizeItemLevel(value - average))
	else
		DT.tooltip:AddDoubleLine(label, text, 1, 1, 1, 1, 1, 1)
	end
end

local function ItemLevelText(level, warning)
	local text = tostring(level)
	if warning then
		local count = warning.emptySocketCount
		if count > 0 then
			local multiple = count > 1 and '|cffffd166x' .. count .. '|r' or ''
			text = socketIcon .. multiple .. ' ' .. text
		end
		if warning.missingEnchant then
			text = enchantIcon .. ' ' .. text
		end
	end
	return text
end

local function ItemLabel(slot)
	return slot.icon and string.format('|T%s:13:15:0:0:50:50:4:46:4:46|t %s', slot.icon, slot.link) or slot.link
end

local function EquippedGear(gear, average, warnings)
	local started = false
	for id, slot in ipairs(gear.slots) do
		if id ~= 4 and slot.state == 'ready' then
			if not started then
				DT.tooltip:AddLine(' ')
				DT.tooltip:AddLine(L['SNL_DT_GEAR_LIST'])
				started = true
			end
			local warning = warnings and warnings.slots[id]
			AddLevel(ItemLabel(slot), slot.itemLevel, average, ItemLevelText(slot.itemLevel, warning))
		end
	end
	if not started and gear.status ~= 'ready' then
		DT.tooltip:AddLine(' ')
		DT.tooltip:AddDoubleLine(L['SNL_DT_GEAR_LIST'], L['SNL_DT_UNAVAILABLE'], 1, 0.82, 0, 0.6, 0.6, 0.6)
	end
end

local function AddIssue(label, count, complete, icon, lowest)
	if count > 0 then
		local text = lowest and string.format(L['SNL_DT_GEAR_DAMAGED_VALUE'], count, math.floor(lowest)) or tostring(count)
		if icon then
			text = icon .. ' ' .. text
		end
		DT.tooltip:AddDoubleLine(label, text, 1, 1, 1, 1, lowest == 0 and 0.2 or 0.65, 0.2)
	elseif complete then
		DT.tooltip:AddDoubleLine(label, '0', 1, 1, 1, 0.3, 1, 0.3)
	else
		DT.tooltip:AddDoubleLine(label, L['SNL_DT_UNAVAILABLE'], 1, 1, 1, 0.6, 0.6, 0.6)
	end
end

local function IssueRow(slot, warning, damaged, showIcons)
	local issues = {}
	if warning.missingEnchant then
		issues[#issues + 1] = showIcons and enchantIcon or L['SNL_ARMORY_WARNING_INDICATOR_ENCHANT']
	end
	if warning.emptySocketCount > 0 then
		local label = showIcons and socketIcon or L['SNL_ARMORY_WARNING_INDICATOR_EMPTY']
		issues[#issues + 1] = label .. ' x' .. warning.emptySocketCount
	end
	if damaged then
		issues[#issues + 1] = string.format(L["SNL_DT_GEAR_REPAIR"], math.floor(slot.durability.percent))
	end
	DT.tooltip:AddDoubleLine(ItemLabel(slot), table.concat(issues, '  '), 1, 1, 1, 1, 0.7, 0.25)
end

local function GearChecks(gear, warnings, showIcons, issuesOnly, summary)
	DT.tooltip:AddLine(' ')
	if warnings.state ~= 'ready' then
		local label = issuesOnly and L["SNL_DT_GEAR_ISSUES_TITLE"] or L['SNL_DT_GEAR_SUMMARY']
		DT.tooltip:AddDoubleLine(label, L['SNL_DT_UNAVAILABLE'], 1, 0.82, 0, 0.6, 0.6, 0.6)
		return
	end

	if issuesOnly then DT.tooltip:AddLine(L["SNL_DT_GEAR_ISSUES_TITLE"]) end
	local enchants, sockets, damaged, lowest = 0, 0, 0, 100
	local complete = gear.status == 'ready'
	local enchantsKnown, socketsKnown, durabilityKnown = complete, complete, complete
	for id, slot in ipairs(gear.slots) do
		local durability = slot.durability
		local repair = durability.state == 'ready' and durability.current < durability.max
		if slot.state == 'ready' then
			local warning = warnings.slots[id]
			if issuesOnly and (repair or warning.missingEnchant or warning.emptySocketCount > 0) then
				IssueRow(slot, warning, repair, showIcons)
			end
			if warning.missingEnchant then
				enchants = enchants + 1
			end
			sockets = sockets + warning.emptySocketCount
			if slot.details.state ~= 'ready' or slot.enhancements.enchant.state == 'unknown' then
				enchantsKnown = false
			end
			if not slot.details.sockets or slot.details.sockets.state ~= 'ready' then
				socketsKnown = false
			end
		end
		if repair then
			damaged = damaged + 1
			lowest = math.min(lowest, durability.percent)
		elseif durability.state == 'unknown' then
			durabilityKnown = false
		end
	end
	if issuesOnly then
		if not (enchantsKnown and socketsKnown and durabilityKnown) then
			DT.tooltip:AddLine(L["SNL_DT_GEAR_INCOMPLETE"], 0.7, 0.8, 0.9)
		elseif enchants + sockets + damaged == 0 then
			DT.tooltip:AddLine(L["SNL_DT_GEAR_CLEAR"], 0.3, 1, 0.3)
		end
		if not summary then return end
		DT.tooltip:AddLine(' ')
	end
	DT.tooltip:AddLine(L['SNL_DT_GEAR_SUMMARY'])
	AddIssue(L['SNL_DT_GEAR_ENCHANTS'], enchants, enchantsKnown, showIcons and enchantIcon)
	AddIssue(L['SNL_ARMORY_WARNING_INDICATOR_EMPTY'], sockets, socketsKnown, showIcons and socketIcon)
	AddIssue(L['SNL_DT_GEAR_DAMAGED'], damaged, durabilityKnown, nil, lowest)
end

local function OnEnter(panel)
	if not Selected(panel) then
		return
	end
	local levels = panel.snlItemLevels or ReadLevels(panel)
	local config = E.db.snl.dt.itemlevel
	local average = levels.overall or levels.equipped
	DT:SetupTooltip(panel)
	DT.tooltip:AddLine(L['Item Level'])
	AddLevel(L['SNL_DT_EQUIPPED'], levels.equipped, average)
	if native then
		AddLevel(L['SNL_DT_OVERALL'], levels.overall, average)
		if levels.pvp and levels.pvp > 0 then
			AddLevel(_G.LFG_LIST_ITEM_LEVEL_INSTR_PVP_SHORT or L['SNL_DT_ITEMLEVEL_PVP'], levels.pvp, average)
		end
	end
	if config.gearList or config.gearSummary then
		local showIcons = config.gearList and config.warningIcons
		local issuesOnly = config.gearList and config.issuesOnly
		local checkGear = showIcons or config.gearSummary or issuesOnly
		local gear = SNL.ArmoryModel:Snapshot('player', checkGear and {
			enhancements = true,
			enchantEligibility = true,
			gemMetadata = false,
			tooltipDetails = true,
			tooltipSockets = true,
			durability = config.gearSummary or issuesOnly,
		})
		local warnings = checkGear and SNL.ArmoryWarningIndicatorModel:Evaluate(gear, warningOptions)
		if config.gearList and not issuesOnly then
			EquippedGear(gear, average, showIcons and warnings)
		end
		if config.gearSummary or issuesOnly then
			GearChecks(gear, warnings, showIcons, issuesOnly, config.gearSummary)
		end
	end
	DT.tooltip:Show()
end

local function ApplySettings(panel, hex)
	if not Selected(panel) then
		return
	end
	panel.snlItemLevelColor = not E:IsSecretValue(hex) and type(hex) == 'string' and hex:match('^|c%x%x%x%x%x%x%x%x$') and hex or ''
	if panel.snlItemLevels then
		Render(panel, panel.snlItemLevels)
	end
end

DT:RegisterDatatext(name, 'S&L', events, OnEvent, nil, nil, OnEnter, nil, nil, nil, ApplySettings)
