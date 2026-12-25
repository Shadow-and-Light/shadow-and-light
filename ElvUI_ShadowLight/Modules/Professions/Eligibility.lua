local SNL, _, E = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local GetContainerItemInfo = C_Container and C_Container.GetContainerItemInfo
local GetContainerItemID = C_Container and C_Container.GetContainerItemID or GetContainerItemID
local GetProfessionInfoBySkillLineID = C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID
local GetSpellInfo = C_Spell and C_Spell.GetSpellInfo or GetSpellInfo
local IsCosmeticItem = C_Item and C_Item.IsCosmeticItem
local professions = { [333] = 7411, [773] = 45357, [755] = 25229, [164] = 2018 }

local function ReadSkillRank(skillID)
	if GetProfessionInfoBySkillLineID then
		local info = GetProfessionInfoBySkillLineID(skillID)
		if not E:IsSecretValue(info) and type(info) == 'table' and not E:IsSecretValue(info.skillLevel) and type(info.skillLevel) == 'number' then
			return info.skillLevel
		end
	end
	if GetProfessions and GetProfessionInfo then
		for _, index in pairs({ GetProfessions() }) do
			local _, _, rank, _, _, _, id = GetProfessionInfo(index)
			if not E:IsSecretValue(id) and id == skillID then
				return rank
			end
		end
	end
	if GetNumSkillLines and GetSkillLineInfo then
		local spell = professions[skillID]
		local info = spell and GetSpellInfo and GetSpellInfo(spell)
		if E:IsSecretValue(info) then
			return
		end
		local name = info
		if type(info) == 'table' then
			name = info.name
		end
		if E:IsSecretValue(name) or type(name) ~= 'string' then
			return
		end
		for index = 1, GetNumSkillLines() do
			local skill, header, _, rank = GetSkillLineInfo(index)
			if not E:IsSecretValue(skill) and not E:IsSecretValue(header) and not header and skill == name then
				return rank
			end
		end
	end
end

-- Only the current all-slots pass shares ranks. A direct hover always reads fresh data.
local function SkillRank(skillID, ranks)
	if ranks and ranks[skillID] ~= nil then
		return ranks[skillID]
	end
	local rank = ReadSkillRank(skillID)
	if E:IsSecretValue(rank) or type(rank) ~= 'number' then
		rank = false
	end
	if ranks then
		ranks[skillID] = rank
	end
	return rank
end

function Pr:GetProcessingDataMatch(bag, slot, ranks)
	local info = GetContainerItemInfo and GetContainerItemInfo(bag, slot)
	local id
	if not E:IsSecretValue(info) and type(info) == 'table' then
		id = info.itemID
	end
	-- A fallback tooltip must respect the same exclusions as a known item.
	local excluded = E.global.snl.professions.excludedItems
	if self:GetProcessingConfig().useExclusions and next(excluded) then
		if not GetContainerItemInfo and GetContainerItemID then
			id = GetContainerItemID(bag, slot)
		end
		if E:IsSecretValue(id) or type(id) ~= 'number' or excluded[id] then
			return false
		end
	end
	if not GetContainerItemInfo or E:IsSecretValue(id) or type(id) ~= 'number' then
		return
	end
	local data, action = self.ProcessingData, self.selectedAction
	if action == 'disenchant' then
		if data.nondisenchantable[id] then
			return false
		end
		if IsCosmeticItem then
			local cosmetic = IsCosmeticItem(id)
			if E:IsSecretValue(cosmetic) then
				return
			end
			if cosmetic then
				return false
			end
		end
		if data.disenchantable[id] then
			return true
		end
		if not GetItemInfo then
			return
		end
		local _, _, quality, level, _, _, _, _, equip, _, _, class, subclass = GetItemInfo(id)
		if E:IsSecretValue(quality) or E:IsSecretValue(level) or E:IsSecretValue(equip) or E:IsSecretValue(class) or E:IsSecretValue(subclass) then
			return
		end
		if type(quality) ~= 'number' or type(class) ~= 'number' then
			if ranks then
				self.pendingActionItems = self.pendingActionItems or {}
				self.pendingActionItems[id] = true
			end
			return
		end
		if quality < 2 or quality > 4 or equip == 'INVTYPE_BODY' or class == 4 and subclass == 5 then
			return false
		end
		if class ~= 2 and class ~= 4 and class ~= 19 and not (class == 3 and subclass == 11) then
			return false
		end
		local requirements = data.disenchanting[quality]
		if requirements then
			local rank = SkillRank(333, ranks)
			if not rank or type(level) ~= 'number' then
				return
			end
			for _, entry in ipairs(requirements) do
				if level <= entry[1] then
					return rank >= entry[2]
				end
			end
			return false
		end
		return true
	elseif action == 'mill' or action == 'prospect' then
		local entries = data.salvage[action == 'mill' and 'millable' or 'prospectable']
		local entry = entries and entries[id]
		if not entry or entry[1] ~= self.selectedSpell then
			return false
		end
		if E:IsSecretValue(info.stackCount) or type(info.stackCount) ~= 'number' then
			return
		end
		if info.stackCount < entry[2] then
			return false
		end
		if entry[3] and entry[4] then
			local rank = SkillRank(entry[3], ranks)
			return rank and rank >= entry[4]
		end
		return true
	elseif action == 'key' then
		local required = data.openable[id]
		local key = data.keys[self:GetProcessingConfig().keyItemID]
		if not required or not key or key[1] < required then
			return false
		end
		local level = UnitLevel('player')
		if E:IsSecretValue(level) or type(level) ~= 'number' then
			return
		end
		if level < key[4] then
			return false
		end
		if key[2] > 0 then
			local rank = SkillRank(key[2], ranks)
			return rank and rank >= key[3]
		end
		return true
	elseif action == 'lockpick' then
		local required = data.openable[id]
		if not required then
			return false
		end
		local level = UnitLevel('player')
		if E:IsSecretValue(level) or type(level) ~= 'number' then
			return
		end
		return required <= level * (E.Retail and 1 or 5)
	end
end
