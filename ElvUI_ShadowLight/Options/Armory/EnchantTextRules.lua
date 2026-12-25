local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local slotNames = {
	[1] = 'HEADSLOT',
	[2] = 'NECKSLOT',
	[3] = 'SHOULDERSLOT',
	[5] = 'CHESTSLOT',
	[6] = 'WAISTSLOT',
	[7] = 'LEGSSLOT',
	[8] = 'FEETSLOT',
	[9] = 'WRISTSLOT',
	[10] = 'HANDSSLOT',
	[11] = 'FINGER0SLOT',
	[12] = 'FINGER1SLOT',
	[13] = 'TRINKET0SLOT',
	[14] = 'TRINKET1SLOT',
	[15] = 'BACKSLOT',
	[16] = 'MAINHANDSLOT',
	[17] = 'SECONDARYHANDSLOT',
	[18] = 'RANGEDSLOT',
}

local function EquipmentSlots()
	local result = {}
	for id, label in pairs(slotNames) do
		if id ~= 18 or SNL.ArmorySlotLayout:HasRangedSlot() then
			local text = _G[label] or string.format(L["SNL_ARMORY_SLOT"], id)
			if id == 11 or id == 13 then
				text = text .. ' 1'
			elseif id == 12 or id == 14 then
				text = text .. ' 2'
			end
			result[id] = text
		end
	end
	return result
end

local function Table(value)
	return not E:IsSecretValue(value) and type(value) == 'table' and value
end

local function Ready(value)
	return Table(value) and not E:IsSecretValue(value.state) and value.state == 'ready'
end

local function Locale()
	return GetLocale() or 'enUS'
end

local function CannotSample()
	return InCombatLockdown() or not SNL.ArmoryModel or type(SNL.ArmoryModel.Snapshot) ~= 'function'
end

local function Rules()
	local config = E.global.snl.armory.enchantText
	return config.rules
end

local function RuleNames()
	local result = {}
	for index, rule in ipairs(Rules()) do
		result[index] = type(rule.name) == 'string' and rule.name ~= '' and rule.name or string.format(L["SNL_ARMORY_RULE_NUMBER"], index)
	end
	return result
end

local selected, sampleText, sampleID, sampleSlot, sampleStatus

local function Index()
	local count = #Rules()
	if count == 0 then
		return
	end
	selected = math.max(1, math.min(selected, count))
	return selected
end

local function Rule()
	local index = Index()
	return index and Rules()[index]
end

local function Empty()
	return Rule() == nil
end

local function SelectRule(_, value)
	if type(value) == 'number' and Rules()[value] then
		selected = value
	end
end

local function AddRule()
	if #Rules() >= 100 then
		return
	end
	local rules = Rules()
	selected = #rules + 1
	rules[selected] = {
		name = string.format(L["SNL_ARMORY_RULE_NUMBER"], selected),
		enabled = false,
		kind = 'exact',
		match = '',
		replacement = '',
		locale = Locale(),
		client = '*',
	}
	Armory.Refresh()
end

local function DeleteRule()
	local index = Index()
	if not index then
		return
	end
	table.remove(Rules(), index)
	selected = math.max(1, index - 1)
	Armory.Refresh()
end

local function Move(delta)
	local index = Index()
	if not index then
		return
	end
	local target = index + delta
	if target < 1 or target > #Rules() then
		return
	end
	Rules()[index], Rules()[target] = Rules()[target], Rules()[index]
	selected = target
	Armory.Refresh()
end

local function MoveUp()
	Move(-1)
end

local function MoveDown()
	Move(1)
end

local function AtLimit()
	return #Rules() >= 100
end

local function AtStart()
	return not Index() or Index() == 1
end

local function AtEnd()
	return not Index() or Index() >= #Rules()
end

local defaults = { name = '', match = '', replacement = '', kind = 'exact', locale = '*', client = '*' }
local function Get(info)
	local rule = Rule()
	local key = info[#info]
	if key == 'enabled' then
		return rule and rule.enabled ~= false or false
	end
	return rule and rule[key] or defaults[key]
end

local function Set(info, value)
	local rule = Rule()
	if not rule then
		return
	end
	local key = info[#info]
	rule[key] = value
	if key == 'kind' then
		rule.locale = value == 'id' and '*' or Locale()
	end
	Armory.Refresh()
end

local function HideValidation()
	local formatter = SNL.ArmoryEnchantText
	return Empty() or (formatter and type(formatter.ValidateRule) == 'function' and formatter:ValidateRule(Rule()) == true) or false
end

-- Read only the selected player item. A failed read must clear the previous sample.
local function SampleEquipped()
	if CannotSample() then
		return
	end
	sampleText, sampleID = '', ''
	sampleStatus = L["SNL_ARMORY_RULES_EQUIPPED_UNAVAILABLE"]
	local ok, snapshot = pcall(SNL.ArmoryModel.Snapshot, SNL.ArmoryModel, 'player', {
		enhancements = true,
		tooltipDetails = true,
		enchantNames = true,
		gemMetadata = false,
		tooltipSockets = false,
	})
	local slots = ok and Table(snapshot) and Table(snapshot.slots)
	local slot = slots and Table(slots[sampleSlot])
	if not slot then
		return
	end
	local details = Table(slot.details)
	local enchant = details and Table(details.enchant)
	if Ready(enchant) and not E:IsSecretValue(enchant.text) and type(enchant.text) == 'string' and #enchant.text > 0 then
		sampleText = enchant.text
	end
	local raw = Table(slot.enhancements)
	raw = raw and Table(raw.enchant)
	if Ready(raw) and not E:IsSecretValue(raw.id) and type(raw.id) == 'number' and raw.id > 0 and raw.id <= 2147483647 and raw.id % 1 == 0 then
		sampleID = tostring(raw.id)
	end
	if sampleText ~= '' and sampleID ~= '' then
		sampleStatus = ''
	end
end

local function Preview()
	if sampleText == '' and sampleID == '' then
		return L["SNL_ARMORY_RULES_PREVIEW_EMPTY"]
	end
	local formatter = SNL.ArmoryEnchantText
	if not formatter or type(formatter.Format) ~= 'function' then
		return L["SNL_ARMORY_RULES_PREVIEW_UNAVAILABLE"]
	end
	local id = tonumber(sampleID)
	if sampleID ~= '' and (not id or id <= 0 or id > 2147483647 or id % 1 ~= 0) then
		return L["SNL_ARMORY_RULES_INVALID_ID"]
	end
	local original = sampleText ~= '' and sampleText or nil
	local result = formatter:Format(original, id, Rules(), { enabled = true, showQuality = true, locale = Locale(), client = SNL.Client })
	local output = result and result.state == 'ready' and result.text or L["SNL_ARMORY_RULES_PREVIEW_UNAVAILABLE"]
	local notice = result and result.reason == 'output-too-long' and '\n' .. L["SNL_ARMORY_RULES_PREVIEW_TOO_LONG"] or ''
	return L["SNL_ARMORY_RULES_ORIGINAL"]
		.. ': '
		.. (original or L["SNL_ARMORY_RULES_ORIGINAL_UNAVAILABLE"])
		.. '\n'
		.. L["SNL_ARMORY_RULES_RESULT"]
		.. ': '
		.. output
		.. notice
end

local function GetSampleSlot()
	return sampleSlot
end

local function SetSampleSlot(_, value)
	if slotNames[value] then
		sampleSlot = value
	end
end

local function GetSampleStatus()
	return sampleStatus
end

local function HideSampleStatus()
	return sampleStatus == ''
end

local function GetSampleText()
	return sampleText
end

local function SetSampleText(_, value)
	sampleText, sampleStatus = value, ''
end

local function GetSampleID()
	return sampleID
end

local function SetSampleID(_, value)
	sampleID, sampleStatus = value, ''
end

function Armory.EnchantTextRules()
	selected = 1
	sampleText, sampleID = '', ''
	sampleSlot, sampleStatus = 16, ''

	local kinds = { id = L["SNL_ARMORY_RULES_ID"], exact = L["SNL_ARMORY_RULES_EXACT"], contains = L["SNL_ARMORY_RULES_CONTAINS"] }
	local locales = {
		['*'] = L["SNL_ARMORY_RULES_ALL"],
		enUS = 'enUS',
		deDE = 'deDE',
		esES = 'esES',
		esMX = 'esMX',
		frFR = 'frFR',
		itIT = 'itIT',
		koKR = 'koKR',
		ptBR = 'ptBR',
		ruRU = 'ruRU',
		trTR = 'trTR',
		zhCN = 'zhCN',
		zhTW = 'zhTW',
	}
	local clients = {
		['*'] = L["SNL_ARMORY_RULES_ALL"],
		retail = 'Retail',
		classic = 'Era',
		tbc = 'TBC',
		wrath = 'Wrath Titan',
		cata = 'Cataclysm',
		mists = 'Mists',
		forever = 'Forever',
	}

	local group = ACH:Group(L["SNL_ARMORY_RULES_TITLE"], nil, 5, 'tab')
	local editor = ACH:Group(L["SNL_ARMORY_RULES_EDITOR"], nil, 1, nil, Get, Set)
	local testing = ACH:Group(L["SNL_ARMORY_RULES_TESTING"], nil, 2)
	group.args.rules = editor
	group.args.testing = testing
	editor.args.description = ACH:Description(L["SNL_ARMORY_RULES_DESC"], 1)
	editor.args.scope = ACH:Description(L["SNL_ARMORY_RULES_SCOPE"], 2)
	editor.args.selected = ACH:Select(L["SNL_ARMORY_RULES_SELECT"], nil, 3, RuleNames, nil, 'full', Index, SelectRule)
	editor.args.add = ACH:Execute(L["SNL_ARMORY_RULES_ADD"], nil, 4, AddRule, nil, nil, nil, nil, nil, AtLimit)
	editor.args.delete = ACH:Execute(L['Delete'], nil, 5, DeleteRule, nil, nil, nil, nil, nil, Empty)
	editor.args.up = ACH:Execute(L["SNL_ARMORY_RULES_UP"], nil, 6, MoveUp, nil, nil, nil, nil, nil, AtStart)
	editor.args.down = ACH:Execute(L["SNL_ARMORY_RULES_DOWN"], nil, 7, MoveDown, nil, nil, nil, nil, nil, AtEnd)

	editor.args.name = ACH:Input(L['Name'], nil, 8, nil, nil, nil, nil, Empty)
	editor.args.enabled = ACH:Toggle(L['Enable'], nil, 9, nil, nil, nil, nil, nil, Empty)
	editor.args.kind = ACH:Select(L["SNL_ARMORY_RULES_KIND"], nil, 10, kinds, nil, nil, nil, nil, Empty)
	editor.args.match = ACH:Input(L["SNL_ARMORY_RULES_MATCH"], nil, 11, nil, 'full', nil, nil, Empty)
	editor.args.replacement = ACH:Input(L["SNL_ARMORY_RULES_REPLACEMENT"], nil, 12, nil, 'full', nil, nil, Empty)
	editor.args.locale = ACH:Select(L["LANGUAGE"], nil, 13, locales, nil, nil, nil, nil, Empty)
	editor.args.client = ACH:Select(L["SNL_ARMORY_RULES_CLIENT"], nil, 14, clients, nil, nil, nil, nil, Empty)
	editor.args.validation = ACH:Description(L["SNL_ARMORY_RULES_INVALID"], 15, nil, nil, nil, nil, nil, nil, HideValidation)

	testing.args.sampleSlot = ACH:Select(L["SNL_ARMORY_RULES_EQUIPPED_SLOT"], nil, 15.1, EquipmentSlots, nil, nil, GetSampleSlot, SetSampleSlot)
	testing.args.equipped = ACH:Execute(L["SNL_ARMORY_RULES_EQUIPPED"], nil, 15.2, SampleEquipped, nil, nil, nil, nil, nil, CannotSample)
	testing.args.sampleStatus = ACH:Description(GetSampleStatus, 15.3, nil, nil, nil, nil, nil, nil, HideSampleStatus)
	testing.args.sampleText = ACH:Input(L["SNL_ARMORY_RULES_SAMPLE"], nil, 16, nil, 'full', GetSampleText, SetSampleText)
	testing.args.sampleID = ACH:Input(L["SNL_ARMORY_RULES_SAMPLE_ID"], nil, 17, nil, nil, GetSampleID, SetSampleID)
	testing.args.preview = ACH:Description(Preview, 18)
	return group
end
