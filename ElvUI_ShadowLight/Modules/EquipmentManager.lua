local SNL, T, E = unpack(ElvUI_ShadowLight)
local EM = SNL:NewModule('EquipManager', 'AceEvent-3.0')
SNL.EquipManager = EM

EM.MAX_RULES = 5
local clients = { retail = true, wrath = true, cata = true, mists = true, forever = true }
local contexts = { any = true, world = true, party = true, raid = true, scenario = true, pvp = true, arena = true }
local Integer = T.IsPublicInteger

function EM:IsSupported()
	local api = _G.C_EquipmentSet
	return clients[SNL.Client] == true and type(api) == 'table' and type(api.GetEquipmentSetIDs) == 'function' and type(api.GetEquipmentSetInfo) == 'function' and type(api.UseEquipmentSet) == 'function'
end

-- Options and rule evaluation use the same native capabilities.
function EM:SupportsCondition(key)
	local spec = _G.C_SpecializationInfo or {}
	if key == 'specID' then
		return type(spec.GetSpecialization or _G.GetSpecialization) == 'function' and type(spec.GetSpecializationInfo or _G.GetSpecializationInfo) == 'function' and type(spec.GetNumSpecializations or _G.GetNumSpecializations) == 'function'
	elseif key == 'talentGroup' then
		return (E.Wrath or E.Cata) and type(spec.GetActiveSpecGroup or _G.GetActiveTalentGroup) == 'function' or false
	elseif key == 'mapID' then
		return _G.C_Map and type(C_Map.GetBestMapForUnit) == 'function' or false
	elseif key == 'spellID' then
		local book, enums = _G.C_SpellBook, _G.Enum
		return (book and type(book.IsSpellKnown) == 'function' and enums and enums.SpellBookSpellBank and enums.SpellBookSpellBank.Player ~= nil) or type(_G.IsPlayerSpell or _G.IsSpellKnown) == 'function' or false
	end
	return false
end

-- IDs are returned by the native API, never synthesized from array indices.
function EM:GetSets()
	if not self:IsSupported() then
		return nil, 'unsupported'
	end
	local api = _G.C_EquipmentSet
	local ids = api.GetEquipmentSetIDs()
	if E:IsSecretValue(ids) or type(ids) ~= 'table' or #ids > 200 then
		return nil, 'sets-unavailable'
	end
	local sets, seen = {}, 0
	for key, id in pairs(ids) do
		if not Integer(key, 1, #ids) or not Integer(id, 0, 2147483647) then
			return nil, 'sets-unavailable'
		end
		local name, _, returnedID, equipped, numItems, numEquipped, numInventory, numLost, numIgnored = api.GetEquipmentSetInfo(id)
		if
			E:IsSecretValue(name)
			or type(name) ~= 'string'
			or name == ''
			or not Integer(returnedID, 0, 2147483647)
			or returnedID ~= id
			or E:IsSecretValue(equipped)
			or type(equipped) ~= 'boolean'
			or not Integer(numItems, 0, 255)
			or not Integer(numEquipped, 0, 255)
			or not Integer(numInventory, 0, 255)
			or not Integer(numLost, 0, 255)
			or not Integer(numIgnored, 0, 255)
		then
			return nil, 'sets-unavailable'
		end
		if sets[id] then
			return nil, 'sets-unavailable'
		end
		sets[id] = { id = id, name = name, equipped = equipped, numItems = numItems, missing = numLost }
		seen = seen + 1
	end
	if seen ~= #ids then
		return nil, 'sets-unavailable'
	end
	return sets
end

function EM:CurrentMap()
	if C_Map and C_Map.GetBestMapForUnit then
		local id = C_Map.GetBestMapForUnit('player')
		if Integer(id, 1, 2147483647) then
			return id
		end
	end
end

function EM:GetContext()
	local result = {}
	local inside, kind = IsInInstance()
	if not E:IsSecretValue(inside) and type(inside) == 'boolean' and not E:IsSecretValue(kind) and type(kind) == 'string' then
		if inside == false then
			result.context = 'world'
		elseif contexts[kind] and kind ~= 'any' and kind ~= 'world' then
			result.context = kind
		end
	end
	result.mapID = self:CurrentMap()
	local spec = _G.C_SpecializationInfo
	local getSpec = spec and spec.GetSpecialization or _G.GetSpecialization
	local getInfo = spec and spec.GetSpecializationInfo or _G.GetSpecializationInfo
	local index = getSpec and getSpec()
	if getInfo and Integer(index, 1, 10) then
		local specID = getInfo(index)
		if Integer(specID, 1, 2147483647) then
			result.specID = specID
		end
	end
	if E.Wrath or E.Cata then
		local getGroup = spec and spec.GetActiveSpecGroup or _G.GetActiveTalentGroup
		local group = getGroup and getGroup()
		if Integer(group, 1, 2) then
			result.talentGroup = group
		end
	end
	return result
end
function EM:GetSpecializations()
	local choices = {}
	if not self:IsSupported() then
		return choices
	end
	local spec = _G.C_SpecializationInfo
	local getCount = spec and spec.GetNumSpecializations or _G.GetNumSpecializations
	local getInfo = spec and spec.GetSpecializationInfo or _G.GetSpecializationInfo
	local count = getCount and getCount()
	if not getInfo or not Integer(count, 1, 10) then
		return choices
	end
	for index = 1, count do
		local id, name = getInfo(index)
		if Integer(id, 1, 2147483647) and not E:IsSecretValue(name) and type(name) == 'string' and name ~= '' then
			choices[id] = name
		end
	end
	return choices
end
local function Known(id)
	local book = _G.C_SpellBook
	local enums = _G.Enum
	local bank = enums and enums.SpellBookSpellBank and enums.SpellBookSpellBank.Player
	local value
	if book and type(book.IsSpellKnown) == 'function' and bank ~= nil then
		value = book.IsSpellKnown(id, bank)
	else
		local known = _G.IsPlayerSpell or _G.IsSpellKnown
		value = known and known(id)
	end
	if not E:IsSecretValue(value) and type(value) == 'boolean' then
		return value
	end
end
local conditions = { 'specID', 'talentGroup', 'mapID' }
local function Match(rule, context)
	local kind = rule.context or 'any'
	if E:IsSecretValue(kind) or type(kind) ~= 'string' or not contexts[kind] then
		return nil, 'context'
	end
	if kind ~= 'any' then
		if not context.context then
			return nil, 'context'
		end
		if kind ~= context.context then
			return false, 'context'
		end
	end
	for _, key in ipairs(conditions) do
		local wanted = rule[key]
		if E:IsSecretValue(wanted) then
			return nil, key
		end
		if wanted ~= nil then
			if not Integer(wanted, 1, 2147483647) or not context[key] then
				return nil, key
			end
			if wanted ~= context[key] then
				return false, key
			end
		end
	end
	if E:IsSecretValue(rule.spellID) then
		return nil, 'spellID'
	end
	if rule.spellID ~= nil then
		if not Integer(rule.spellID, 1, 2147483647) then
			return nil, 'spellID'
		end
		local known = Known(rule.spellID)
		if known == nil then
			return nil, 'spellID'
		end
		if not known then
			return false, 'spellID'
		end
	end
	return true
end

-- The live path stops at the first match or unknown condition. Only the
-- tester checks the lower priorities to explain overlaps.
local function FirstRule(rules, context, report)
	local first, reason
	for index = 1, EM.MAX_RULES do
		local rule = rules[index]
		if type(rule) == 'table' and rule.enable == true then
			local matches, field = Match(rule, context)
			if report then report[index] = { matches = matches, field = field } end
			if not first and matches ~= false then
				first = index
				if matches == nil then reason = 'context-unavailable' end
				if not report then break end
			end
		end
	end
	return first, reason
end

local function ResolveSet(rule)
	local id = rule.setID
	if not Integer(id, 0, 2147483647) then return nil, 'set-unconfigured' end
	local sets, reason = EM:GetSets()
	if not sets then return nil, reason end
	local set = sets[id]
	if not set then return nil, 'set-missing' end
	if E:IsSecretValue(rule.setName) or rule.setName ~= nil and rule.setName ~= set.name then return nil, 'set-changed' end
	if set.missing > 0 or set.numItems == 0 then return nil, 'set-incomplete' end
	return set
end

local function Blocked(id)
	local checkLock = C_EquipmentSet.EquipmentSetContainsLockedItems
	local locked = checkLock and checkLock(id)
	if E:IsSecretValue(locked) or type(locked) ~= 'boolean' or locked then return 'set-locked' end
	local casting = UnitCastingInfo and UnitCastingInfo('player')
	local channel = UnitChannelInfo and UnitChannelInfo('player')
	if not UnitCastingInfo or not UnitChannelInfo or E:IsSecretValue(casting) or E:IsSecretValue(channel) or casting ~= nil or channel ~= nil then
		return 'player-busy'
	end
end

function EM:TestRules(overrides)
	local rules = E.db.snl.equip.rules
	local context = self:GetContext()
	if overrides then
		for key, value in pairs(overrides) do context[key] = value end
	end
	local report = {}
	local first, reason = FirstRule(rules, context, report)
	if first and not reason then
		local set
		set, reason = ResolveSet(rules[first])
		if set then
			report.equipped = set.equipped
			if not set.equipped then reason = Blocked(set.id) end
		end
	end
	report.first, report.reason = first, reason
	return report
end

function EM:GetStatus()
	return { state = self.state or 'disabled', reason = self.reason, setID = self.setID, rule = self.rule, pending = self.pending == true }
end
local function State(state, reason, id, index)
	EM.state, EM.reason, EM.setID, EM.rule = state, reason, id, index
end
function EM:Evaluate()
	if self.applying then
		return
	end
	local db = E.db.snl.equip
	if not db.enable then
		self.pending = false
		self.lastKey = nil
		State('disabled')
		return
	end
	if db.paused then
		self.pending = false
		State('paused')
		return
	end
	if not self:IsSupported() then
		self.pending = false
		State('unsupported')
		return
	end
	local combat = InCombatLockdown()
	if combat then
		self.pending = true
		State('pending-combat')
		return
	end
	self.pending = false
	local context = self:GetContext()
	local rules = db.rules
	if type(rules) ~= 'table' then
		State('unknown', 'invalid-rules')
		return
	end
	local index, reason = FirstRule(rules, context)
	if not index then
		self.lastKey = 'unmatched'
		State('unmatched')
		return
	end
	if reason then
		State('unknown', reason, nil, index)
		return
	end
	local rule = rules[index]
	local set, problem = ResolveSet(rule)
	if not set then
		local id = Integer(rule.setID, 0, 2147483647) and rule.setID or nil
		State('unknown', problem, id, index)
		return
	end
	local id = set.id
	local key = table.concat({ index, id, rule.context or 'any', rule.specID or '', rule.talentGroup or '', rule.mapID or '', rule.spellID or '' }, ':')
	if set.equipped then
		self.lastKey, self.lastState = key, 'ready'
		State('ready', 'already-equipped', id, index)
		return
	end
	if key == self.lastKey then
		State(self.lastState, self.lastState ~= 'failed' and 'state-already-handled' or nil, id, index)
		return
	end
	local blocked = Blocked(id)
	if blocked then
		State('unknown', blocked, id, index)
		return
	end
	-- Mark before native calls: native events can be synchronous.
	self.lastKey = key
	self.applying = true
	local applied, result = pcall(C_EquipmentSet.UseEquipmentSet, id)
	self.applying = false
	self.lastState = applied and not E:IsSecretValue(result) and result == true and 'applied' or 'failed'
	State(self.lastState, nil, id, index)
end
local modulePath = { 'snl', 'modules' }
function EM:OnContextEvent()
	local state, reason, rule, setID = self.state, self.reason, self.rule, self.setID
	self:Evaluate()
	if state == self.state and reason == self.reason and rule == self.rule and setID == self.setID then
		return
	end

	local dialog = E.Libs.AceConfigDialog
	if dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI then
		local root = dialog:GetStatusTable('ElvUI').groups
		local modules = dialog:GetStatusTable('ElvUI', modulePath).groups
		if root and root.selected == 'snl' and modules and modules.selected == 'equipmanager' then
			E.Libs.AceConfigRegistry:NotifyChange('ElvUI')
		end
	end
end
function EM:ApplyNow()
	self.lastKey = nil
	self:Evaluate()
end
function EM:ForUpdateAll()
	self:UnregisterAllEvents()
	local db = E.db.snl.equip
	if self.db ~= db then
		self.lastKey = nil
		self.pending = false
		self.db = db
	end
	if not db.enable or db.paused or not self:IsSupported() then
		self:Evaluate()
		return
	end
	for _, event in ipairs({
		'PLAYER_ENTERING_WORLD',
		'ZONE_CHANGED_NEW_AREA',
		'ZONE_CHANGED',
		'ZONE_CHANGED_INDOORS',
		'PLAYER_SPECIALIZATION_CHANGED',
		'ACTIVE_TALENT_GROUP_CHANGED',
		'SPELLS_CHANGED',
		'EQUIPMENT_SETS_CHANGED',
		'PLAYER_REGEN_ENABLED',
	}) do
		self:RegisterEvent(event, 'OnContextEvent')
	end
	self:Evaluate()
end
EM.UpdateTags = EM.ForUpdateAll
function EM:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule('EquipManager')
