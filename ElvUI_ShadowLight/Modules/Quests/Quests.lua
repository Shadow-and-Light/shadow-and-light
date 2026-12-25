local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local Q = SNL.Quests
local Integer = T.IsPublicInteger

local function Enabled()
	local db = E.db.snl.quests
	return db.rewardHint == true
end
function Q:IsSupported()
	return type(_G.GetNumQuestChoices) == 'function' and type(_G.GetQuestItemInfo) == 'function' and type(_G.GetQuestItemLink) == 'function' and type(_G.GetQuestID) == 'function' and type(_G.GetMoneyString) == 'function' and type(E.Print) == 'function'
end
local function RewardChoice(index)
	local linkOK, link = pcall(_G.GetQuestItemLink, 'choice', index)
	if not linkOK or E:IsSecretValue(link) then
		return nil, 'unknown'
	end
	if link == nil then
		return nil, 'loading'
	end
	if type(link) ~= 'string' or link == '' then
		return nil, 'unknown'
	end
	local quantityOK, _, _, quantity = pcall(_G.GetQuestItemInfo, 'choice', index)
	if not quantityOK or not Integer(quantity, 1, 2147483647) then
		return nil, 'unknown'
	end
	local infoOK, name, _, _, _, _, _, _, _, _, _, price = pcall(GetItemInfo, link)
	if not infoOK or E:IsSecretValue(name) or E:IsSecretValue(price) then
		return nil, 'unknown'
	end
	if name == nil or price == nil then
		return nil, 'loading'
	end
	if type(name) ~= 'string' or name == '' or not Integer(price, 0, 9007199254740991) then
		return nil, 'unknown'
	end
	local total = quantity * price
	if total > 9007199254740991 then
		return nil, 'unknown'
	end
	return { index = index, link = link, quantity = quantity, unitPrice = price }, total
end
function Q:GetRewardHint()
	if not Enabled() then
		return { state = 'disabled' }
	end
	if not self:IsSupported() then
		return { state = 'unavailable' }
	end
	if IsShiftKeyDown() then
		return { state = 'paused' }
	end
	local ok, count = pcall(_G.GetNumQuestChoices)
	if not ok or not Integer(count, 0, 100) then
		return { state = 'unknown' }
	end
	if count < 2 then
		return { state = 'no-choice' }
	end
	local result = { state = 'ready', value = 0, choices = {} }
	for index = 1, count do
		local choice, total = RewardChoice(index)
		if not choice then
			return { state = total }
		end
		if total > result.value then
			result.value, result.choices = total, {}
		end
		if total == result.value then
			result.choices[#result.choices + 1] = choice
		end
	end
	if result.value == 0 then
		result.state = 'no-value'
	end
	return result
end
local function QuestID()
	local ok, id = pcall(_G.GetQuestID)
	return ok and Integer(id, 1, 2147483647) and id or nil
end
function Q:UpdateHint()
	if not self.active or self.printed then
		return
	end
	if QuestID() ~= self.questID then
		self:ClearHint()
		return
	end
	local hint = self:GetRewardHint()
	self.hint = hint
	if hint.state ~= 'ready' or type(E.Print) ~= 'function' or type(_G.GetMoneyString) ~= 'function' then
		return
	end
	local ok, money = pcall(_G.GetMoneyString, hint.value)
	if not ok or E:IsSecretValue(money) or type(money) ~= 'string' then
		return
	end
	local links = {}
	for index, choice in ipairs(hint.choices) do
		links[index] = choice.link
	end
	-- A private informational line never changes the native selected reward.
	E:Print(L['SNL_QUEST_BEST_VALUE'] .. ': ' .. table.concat(links, ' / ') .. ' (' .. money .. ')')
	self.printed = true
end
function Q:QUEST_COMPLETE()
	if not SNL.initialized or not Enabled() or not self:IsSupported() then
		return
	end
	local id = QuestID()
	if not id then
		self:ClearHint()
		return
	end
	if self.questID ~= id then
		self:ClearHint()
	end
	self.questID = id
	self.active = true
	self:UpdateHint()
end
function Q:ClearHint()
	self.active, self.printed, self.hint, self.questID = nil, nil, nil, nil
end
function Q:ForUpdateAll()
	self:UnregisterAllEvents()
	local db = E.db.snl.quests
	if self.db ~= db then
		self:ClearHint()
		self.db = db
	end
	if not SNL.initialized or not Enabled() or not self:IsSupported() then
		self:ClearHint()
		return
	end
	self:RegisterEvent('QUEST_COMPLETE')
	self:RegisterEvent('QUEST_FINISHED', 'ClearHint')
	self:RegisterEvent('QUEST_DETAIL', 'ClearHint')
	self:RegisterEvent('QUEST_PROGRESS', 'ClearHint')
	self:RegisterEvent('GET_ITEM_INFO_RECEIVED', 'UpdateHint')
	self:RegisterEvent('MODIFIER_STATE_CHANGED', 'UpdateHint')
end
function Q:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule('Quests')
