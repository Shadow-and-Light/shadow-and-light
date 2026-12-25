local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local EM = SNL.EquipManager
local GetSpellName = C_Spell and C_Spell.GetSpellName or GetSpellInfo
local GetMapInfo = C_Map and C_Map.GetMapInfo
local kinds = {
	any = _G.ALL or L['All'],
	world = _G.WORLD or L['World'],
	party = _G.DUNGEONS or L['Dungeons'],
	raid = _G.RAIDS or L['Raids'],
	scenario = _G.SCENARIOS or L['Scenarios'],
	pvp = _G.BATTLEGROUNDS or L['Battlegrounds'],
	arena = _G.ARENA or L['Arena'],
}

local function ConditionName(key, id)
	if not T.IsPublicInteger(id, 1, 2147483647) then
		return
	end
	if key == 'mapID' and GetMapInfo then
		local info = GetMapInfo(id)
		if not E:IsSecretValue(info) and type(info) == 'table' then
			return T.PublicText(info.name)
		end
	elseif key == 'spellID' and GetSpellName then
		return T.PublicText(GetSpellName(id))
	end
end

local function ParseID(value)
	local id = tonumber(value:match('^%s*(%d+)%s*$') or '')
	return T.IsPublicInteger(id, 1, 2147483647) and id or nil
end

local function RuleName(index)
	local rule = E.db.snl.equip.rules[index]
	local name = rule and T.PublicText(rule.setName)
	return name and string.format('%d. %s', index, name) or string.format(L['SNL_EQUIP_RULE'], index)
end

local messages = {
	paused = L['SNL_EQUIP_PAUSED'],
	['pending-combat'] = L['SNL_EQUIP_PENDING'],
	unmatched = L['SNL_EQUIP_NO_MATCH'],
	['context-unavailable'] = L['SNL_EQUIP_NO_CONTEXT'],
	['set-unconfigured'] = L['SNL_EQUIP_UNCONFIGURED'],
	['set-missing'] = L['SNL_EQUIP_MISSING'],
	['set-changed'] = L['SNL_EQUIP_CHANGED'],
	['set-incomplete'] = L['SNL_EQUIP_INCOMPLETE'],
	['set-locked'] = L['SNL_EQUIP_LOCKED'],
	['player-busy'] = L['SNL_EQUIP_BUSY'],
	['state-already-handled'] = L['SNL_EQUIP_HANDLED'],
	ready = L['SNL_EQUIP_READY'],
	applied = L['SNL_EQUIP_APPLIED'],
	failed = L['SNL_EQUIP_FAILED'],
}

local function StatusText()
	local status = EM:GetStatus()
	local message = messages[status.reason] or messages[status.state] or L['SNL_EQUIP_UNAVAILABLE']
	if status.rule then
		return '|cffffd100' .. RuleName(status.rule) .. '|r  ' .. message
	end
	return message
end

local function PriorityLabels()
	local values = {}
	for i = 1, EM.MAX_RULES do
		local rule = E.db.snl.equip.rules[i]
		local name = rule and T.PublicText(rule.setName) or string.format(L['SNL_EQUIP_RULE'], i)
		values[i] = rule and rule.enable and name or string.format('|cff888888%s|r', name)
	end
	return values
end

local function MoveRule(from, to)
	if not T.IsPublicInteger(from, 1, EM.MAX_RULES) or not T.IsPublicInteger(to, 1, EM.MAX_RULES) then
		return
	end
	-- Rule slots can be empty, so shifting cannot depend on the array length.
	local rules = E.db.snl.equip.rules
	local moved, step = rules[from], from < to and 1 or -1
	for i = from, to - step, step do
		rules[i] = rules[i + step]
	end
	rules[to] = moved
	EM:Evaluate()
end

local test = {}
local fields = {
	context = L['SNL_EQUIP_CONTEXT'],
	specID = L['SNL_EQUIP_SPEC_ID'],
	talentGroup = L['SNL_EQUIP_TALENT_GROUP'],
	mapID = L['SNL_EQUIP_MAP_ID'],
	spellID = L['SNL_EQUIP_KNOWN_SPELL'],
}

local function TestResult(report, index)
	local result = report[index]
	if not result then return '|cff888888', L["SNL_EQUIP_TEST_OFF"] end
	if result.matches == nil then
		return '|cffff8733', string.format(L["SNL_EQUIP_TEST_UNKNOWN"], fields[result.field])
	end
	if not result.matches then
		local key = result.field
		local id = E.db.snl.equip.rules[index][key]
		local name
		if key == 'context' then
			name = kinds[id]
		elseif key == 'specID' then
			name = EM:GetSpecializations()[id]
		else
			name = ConditionName(key, id)
		end
		return '|cffaaaaaa', string.format(L["SNL_EQUIP_TEST_MISMATCH"], fields[key], name or id)
	end
	if index ~= report.first then
		local message = report.reason and L["SNL_EQUIP_TEST_BLOCKED"] or L["SNL_EQUIP_TEST_OVERLAP"]
		return '|cffffd100', string.format(message, RuleName(report.first))
	end
	if report.reason then return '|cffff8733', messages[report.reason] or L['SNL_EQUIP_UNAVAILABLE'] end
	return '|cff44ff77', report.equipped and L["SNL_EQUIP_TEST_EQUIPPED"] or L["SNL_EQUIP_TEST_WINNER"]
end

local function TestReport()
	local report = EM:TestRules(test)
	local lines = {}
	if not report.first then lines[1] = L['SNL_EQUIP_NO_MATCH'] end
	for index = 1, EM.MAX_RULES do
		local color, message = TestResult(report, index)
		lines[#lines + 1] = color .. RuleName(index) .. '|r  ' .. message
	end
	return table.concat(lines, '\n\n')
end

local function RuleTester(ACH)
	local tab = ACH:Group(L["SNL_EQUIP_TEST"], nil, 10.5)
	local args = tab.args
	args.info = ACH:Description(L["SNL_EQUIP_TEST_DESC"], 1)
	local choices = CopyTable(kinds)
	choices.any = L["SNL_EQUIP_TEST_CURRENT"]
	args.context = ACH:Select(L['SNL_EQUIP_CONTEXT'], nil, 2, choices, nil, nil, function()
		return test.context or 'any'
	end, function(_, value)
		test.context = value ~= 'any' and value or nil
	end)
	if EM:SupportsCondition('specID') then
		args.specID = ACH:Select(L['SNL_EQUIP_SPEC_ID'], nil, 3, function()
			local values = EM:GetSpecializations()
			values[-1] = L["SNL_EQUIP_TEST_CURRENT"]
			return values
		end, nil, nil, function() return test.specID or -1 end, function(_, value)
			test.specID = value ~= -1 and value or nil
		end)
	end
	if EM:SupportsCondition('talentGroup') then
		args.talentGroup = ACH:Select(L['SNL_EQUIP_TALENT_GROUP'], nil, 3.5, { [-1] = L["SNL_EQUIP_TEST_CURRENT"], [1] = '1', [2] = '2' }, nil, nil,
			function() return test.talentGroup or -1 end, function(_, value) test.talentGroup = value ~= -1 and value or nil end)
	end
	if EM:SupportsCondition('mapID') then
		args.mapID = ACH:Input(L['SNL_EQUIP_MAP_ID'], L["SNL_EQUIP_TEST_MAP"], 4, false, nil, function()
			return test.mapID and tostring(test.mapID) or ''
		end, function(_, value)
			test.mapID = ParseID(value)
		end, nil, nil, function(_, value)
			return (value:match('^%s*$') or ParseID(value)) and true or L["SNL_EQUIP_MAP_ID"]
		end)
	end
	args.reset = ACH:Execute(L["SNL_EQUIP_TEST_RESET"], nil, 5, function() wipe(test) end)
	args.report = ACH:Description(TestReport, 6)
	return tab
end

local function configTable()
	if not SNL.initialized then
		return
	end
	local ACH = E.Libs.ACH
	local function Rule(index, create)
		local rules = E.db.snl.equip.rules
		if not rules[index] and create then
			rules[index] = { enable = false, context = 'any' }
		end
		return rules[index] or {}
	end
	E.Options.args.snl.args.modules.args.equipmanager = ACH:Group(L['Equipment Manager'], nil, 1, 'tab', nil, nil, nil, function()
		return not EM:IsSupported()
	end)
	local args = E.Options.args.snl.args.modules.args.equipmanager.args
	args.info = ACH:Description(L['SNL_EQUIP_RULES_DESC'], 0)

	args.enable = ACH:Toggle(L['Enable'], nil, 2, nil, nil, nil, function()
		return E.db.snl.equip.enable
	end, function(_, value)
		E.db.snl.equip.enable = value
		EM:ForUpdateAll()
	end, function()
		return not EM:IsSupported()
	end)
	args.paused = ACH:Toggle(L['SNL_EQUIP_PAUSE'], nil, 3, nil, nil, nil, function()
		return E.db.snl.equip.paused
	end, function(_, value)
		E.db.snl.equip.paused = value
		EM:ForUpdateAll()
	end)
	args.apply = ACH:Execute(
		L['SNL_EQUIP_APPLY_NOW'],
		nil,
		4,
		function()
			EM:ApplyNow()
		end,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			return not E.db.snl.equip.enable or E.db.snl.equip.paused or not EM:IsSupported()
		end
	)
	args.status = ACH:Description(StatusText, 5, nil, nil, nil, nil, nil, 'full', function()
		return not E.db.snl.equip.enable
	end)
	local priority = ACH:Group(L['SNL_EQUIP_PRIORITY'], nil, 10, nil, nil, nil, function()
		return not E.db.snl.equip.enable
	end)
	args.priority = priority
	priority.args.info = ACH:Description(L['SNL_EQUIP_PRIORITY_DESC'], 1)
	priority.args.rules = SNL:OrderList(L['SNL_EQUIP_PRIORITY'], 2, PriorityLabels, MoveRule)
	args.tester = RuleTester(ACH)
	for index = 1, EM.MAX_RULES do
		local ruleIndex = index
		local group = ACH:Group(
			function()
				return RuleName(ruleIndex)
			end,
			nil,
			10 + index,
			nil,
			nil,
			nil,
			function()
				return not E.db.snl.equip.enable or not EM:IsSupported()
			end
		)
		args['rule' .. index] = group
		local rule = group.args
		rule.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, function()
			return Rule(ruleIndex).enable == true
		end, function(_, value)
			Rule(ruleIndex, true).enable = value
			EM:Evaluate()
		end)
		rule.setID = ACH:Select(
			_G.PAPERDOLL_EQUIPMENTMANAGER or L['Equipment Manager'],
			nil,
			2,
			function()
				local values = { [-1] = _G.NONE or L['None'] }
				for id, set in pairs(EM:GetSets() or {}) do
					values[id] = set.name
				end
				return values
			end,
			nil,
			nil,
			function()
				return Rule(ruleIndex).setID or -1
			end,
			function(_, id)
				local current = Rule(ruleIndex, true)
				local sets = EM:GetSets()
				current.setID = sets and sets[id] and id or nil
				current.setName = sets and sets[id] and sets[id].name or nil
				EM:Evaluate()
			end
		)
		rule.context = ACH:Select(L['SNL_EQUIP_CONTEXT'], nil, 3, kinds, nil, nil, function()
			return Rule(ruleIndex).context or 'any'
		end, function(_, value)
			if kinds[value] then
				Rule(ruleIndex, true).context = value
				EM:Evaluate()
			end
		end)
		rule.specID = ACH:Select(
			L['SNL_EQUIP_SPEC_ID'],
			nil,
			4,
			function()
				local values = EM:GetSpecializations()
				values[-1] = _G.ALL or L['All']
				return values
			end,
			nil,
			nil,
			function()
				return Rule(ruleIndex).specID or -1
			end,
			function(_, id)
				Rule(ruleIndex, true).specID = EM:GetSpecializations()[id] and id or nil
				EM:Evaluate()
			end,
			nil,
			function()
				return not EM:SupportsCondition('specID')
			end
		)
		rule.talentGroup = ACH:Select(
			L['SNL_EQUIP_TALENT_GROUP'],
			nil,
			5,
			{ [-1] = _G.ALL or L['All'], [1] = '1', [2] = '2' },
			nil,
			nil,
			function()
				return Rule(ruleIndex).talentGroup or -1
			end,
			function(_, value)
				if value == -1 or value == 1 or value == 2 then
					Rule(ruleIndex, true).talentGroup = value ~= -1 and value or nil
					EM:Evaluate()
				end
			end,
			nil,
			function()
				return not EM:SupportsCondition('talentGroup')
			end
		)
		local function IDInput(key, label, order)
			local function FieldName()
				local name = ConditionName(key, Rule(ruleIndex)[key])
				return name and label .. '  |cffffffff' .. name .. '|r' or label
			end
			return ACH:Input(
				FieldName,
				FieldName,
				order,
				false,
				'double',
				function()
					local value = Rule(ruleIndex)[key]
					return T.IsPublicInteger(value, 1, 2147483647) and tostring(value) or ''
				end,
				function(_, value)
					Rule(ruleIndex, true)[key] = ParseID(value)
					EM:Evaluate()
				end,
				nil,
				function()
					return not EM:SupportsCondition(key)
				end,
				function(_, value)
					return (value:match('^%s*$') or ParseID(value)) and true or label
				end
			)
		end
		rule.spellID = IDInput('spellID', L['SNL_EQUIP_KNOWN_SPELL'], 6)
		rule.mapID = IDInput('mapID', L['SNL_EQUIP_MAP_ID'], 7)
		rule.useZone = ACH:Execute(L['SNL_EQUIP_USE_ZONE'], nil, 8, function()
			local id = EM:CurrentMap()
			if id then
				Rule(ruleIndex, true).mapID = id
				EM:Evaluate()
			end
		end)
		rule.useZone.hidden = rule.mapID.hidden
		rule.useZone.disabled = function()
			return not Rule(ruleIndex).enable or not EM:CurrentMap()
		end
		for key, option in pairs(rule) do
			if key ~= 'enable' and not option.disabled then
				option.disabled = function()
					return not Rule(ruleIndex).enable
				end
			end
		end
	end
end
tinsert(SNL.Configs, configTable)
