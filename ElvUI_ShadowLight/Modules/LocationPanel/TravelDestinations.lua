local SNL, T, E = unpack(ElvUI_ShadowLight)
local LP, DD = SNL.LocationPanel, SNL.Dropdowns
local Number, Text = T.IsPublicNumber, T.PublicText
local StringLength = strlenutf8 or string.len

local PlayerHasToy, C_ToyBox = PlayerHasToy, C_ToyBox
local GetMapInfo, GetAreaInfo = C_Map and C_Map.GetMapInfo, C_Map and C_Map.GetAreaInfo
local C_Spell_GetSpellInfo = C_Spell and C_Spell.GetSpellInfo or GetSpellInfo
local C_Item_GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local C_Item_GetItemCount = C_Item and C_Item.GetItemCount or GetItemCount
local C_Item_IsUsableItem = C_Item and C_Item.IsUsableItem or IsUsableItem
local C_Item_IsEquippedItem = C_Item and C_Item.IsEquippedItem or IsEquippedItem
local GetNumSkillLines, GetSkillLineInfo = GetNumSkillLines, GetSkillLineInfo

LP.hasToys = not (E.Classic or E.TBC) and type(PlayerHasToy) == 'function'

local function IsTrue(value)
	return not E:IsSecretValue(value) and value == true
end

-- Some transporters are equipped items on older clients and toys on newer ones.
local function Owned(data)
	local id = data.id
	if data.toy or data.custom then
		if data.toy and E.Retail and not LP.db.travel.showToys then
			return false
		end
		if LP.hasToys then
			local collected = PlayerHasToy(id)
			if E:IsSecretValue(collected) then
				return false
			end
			if collected then
				return LP.db.travel.showToys, true
			end
		end
		if data.toy and E.Retail then
			return false
		end
	end

	if C_Item_GetItemCount then
		if not Number(C_Item_GetItemCount(id), 1, 2147483647) then
			return false
		end
	elseif not Number(SNL:BagSearch(id), 0, 16) then
		return false
	end

	-- An uncollected toy in the bags would be learned instead of used.
	if (data.toy or data.custom) and LP.hasToys and C_ToyBox and C_ToyBox.GetToyInfo then
		local toyID = C_ToyBox.GetToyInfo(id)
		return not E:IsSecretValue(toyID) and toyID ~= id
	end
	return true
end

local function Known(id)
	local book, enums = _G.C_SpellBook, _G.Enum
	local bank = enums and enums.SpellBookSpellBank and enums.SpellBookSpellBank.Player
	if book and type(book.IsSpellKnown) == 'function' and bank ~= nil then
		return IsTrue(book.IsSpellKnown(id, bank))
	end
	local known = _G.IsPlayerSpell or _G.IsSpellKnown
	return known and IsTrue(known(id))
end

function LP:GetTravelSpellInfo(id)
	if not C_Spell_GetSpellInfo then
		return
	end
	local info, _, icon = C_Spell_GetSpellInfo(id)
	if E:IsSecretValue(info) then
		return
	end
	if type(info) == 'table' then
		return Text(info.name), info.iconID
	end
	return Text(info), icon
end

local function EngineeringName(index)
	if not T.IsPublicInteger(index, 1, 1000) then
		return
	end
	local name, _, _, _, _, _, skillLine = GetProfessionInfo(index)
	if not E:IsSecretValue(skillLine) and skillLine == 202 then
		return Text(name)
	end
end

local function Engineer()
	if GetProfessions and GetProfessionInfo then
		local first, second = GetProfessions()
		return EngineeringName(first) or EngineeringName(second)
	end

	-- Classic's skill list uses localized names, including the Engineering spell.
	local name = LP:GetTravelSpellInfo(4036)
	if not name then
		return
	end
	if Known(4036) then
		return name
	end
	local count = GetNumSkillLines and GetNumSkillLines()
	if GetSkillLineInfo and T.IsPublicInteger(count, 1, 1000) then
		for i = 1, count do
			local skill, header, _, rank = GetSkillLineInfo(i)
			if Text(skill) == name and not E:IsSecretValue(header) and not header and Number(rank, 1, 100000) then
				return name
			end
		end
	end
end

local function Icon(value)
	return T.IsPublicInteger(value, 1, 2147483647) or Text(value) and not value:find('[|:]')
end

-- Item and spell IDs can overlap. Only the typed keys and user overrides are saved.
local categoryOrder = { 'items', 'engineering', 'spells', 'custom' }

-- Append newly available entries and ignore removed IDs and duplicates.
local function OrderedEntries(order, keys, available)
	local entries = {}
	for _, key in ipairs(order) do
		if available[key] then
			entries[#entries + 1], available[key] = available[key], nil
		end
	end
	for _, key in ipairs(keys) do
		if available[key] then
			entries[#entries + 1], available[key] = available[key], nil
		end
	end
	return entries
end

function LP:TravelCategoryOrder()
	local categories = {}
	for _, key in ipairs(categoryOrder) do
		categories[key] = key
	end
	return OrderedEntries(E.db.snl.locationPanel.travel.categoryOrder, categoryOrder, categories)
end

local function ByName(a, b)
	if a.sortName == b.sortName then return a.key < b.key end
	return a.sortName < b.sortName
end

function LP:OrderTravelRows(group, rows)
	local settings = E.db.snl.locationPanel.travel
	local list = settings.lists[group]
	if list.sort == 'NAME' then
		for _, row in ipairs(rows) do
			row.sortName = (Text(settings.labels[row.key]) or row.text):lower()
		end
		table.sort(rows, ByName)
	elseif list.sort == 'CUSTOM' and #list.order > 0 then
		local keys, available = {}, {}
		for i, row in ipairs(rows) do
			keys[i], available[row.key] = row.key, row
		end
		return OrderedEntries(list.order, keys, available)
	end
	return rows
end

function LP:CustomTravelEntries()
	local keys, byKey = {}, {}
	for _, entry in ipairs(E.global.snl.locationPanel.custom) do
		if type(entry) == 'table' and (entry.kind == 'item' or entry.kind == 'spell') and T.IsPublicInteger(entry.id, 1, 2147483647) then
			local key = entry.kind .. ':' .. entry.id
			keys[#keys + 1], byKey[key] = key, entry
		end
	end
	return OrderedEntries(E.db.snl.locationPanel.travel.customOrder, keys, byKey)
end

-- Ask the client for localized geography. Splitting the displayed item or spell
-- name on punctuation loses information in several languages.
local function DestinationName(destination)
	if destination.areaID and GetAreaInfo then
		return Text(GetAreaInfo(destination.areaID))
	elseif destination.mapID and GetMapInfo then
		local info = GetMapInfo(destination.mapID)
		if not E:IsSecretValue(info) and type(info) == 'table' then
			return Text(info.name)
		end
	end
end

function LP:TravelLabel(row, favorite)
	local config = E.db.snl.locationPanel.travel
	local alias = Text(config.labels[row.key])
	if alias then
		return alias
	end
	local spell = row.secure and row.secure.buttonType == 'spell'
	if config.nameMode == 'FULL' or (favorite and spell and config.nameMode == 'AUTO') then
		-- A portal and a personal teleport can be pinned beside one another.
		return row.text
	end
	local destination = spell and self.SpellDestinations[row.secure.ID] or row
	local name = DestinationName(destination)
	if name and (config.nameMode == 'DESTINATION' or StringLength(name) < StringLength(row.text)) then
		return name
	end
	return row.text
end

function LP:GetHearthstoneCooldown()
	local cooldown = DD:GetCooldownSeconds('Item', 6948)
	if cooldown or not self.hasToys then
		return cooldown
	end
	for _, item in ipairs(self.Hearthstones) do
		if item.toy and IsTrue(PlayerHasToy(item.id)) then
			return DD:GetCooldownSeconds('Item', item.id)
		end
	end
end

local function PopulateItem(data, pending)
	local id = data.id
	data.text, data.icon, data.quality = nil, nil, nil
	data.key = 'item:' .. id
	if LP.db.travel.hidden[data.key] then
		return
	end
	local owned, toy = Owned(data)
	if not owned then
		return
	end

	data.secure = data.secure or { buttonType = 'item', ID = id }
	data.secure.isToy = toy
	local name, link, quality, _, _, _, _, _, equip, icon = C_Item_GetItemInfo(id)
	if E:IsSecretValue(name) or E:IsSecretValue(link) then
		return
	end
	if not Text(name) or not Text(link) then
		pending[id] = true
		return
	end
	if toy then
		if C_ToyBox and C_ToyBox.IsToyUsable and not IsTrue(C_ToyBox.IsToyUsable(id)) then
			return
		end
	else
		if E:IsSecretValue(equip) or (Text(equip) and not (C_Item_IsEquippedItem and IsTrue(C_Item_IsEquippedItem(id)))) then
			return
		end
		if not C_Item_IsUsableItem or not IsTrue(C_Item_IsUsableItem(id)) then
			return
		end
	end

	data.text = name
	data.icon = Icon(icon) and icon or nil
	data.quality = T.IsPublicInteger(quality, 0, 10) and quality or nil
end

local function PopulateItems(list, enabled, pending)
	for _, data in ipairs(list) do
		if enabled and C_Item_GetItemInfo then
			PopulateItem(data, pending)
		else
			data.text = nil
		end
	end
end

function LP:PopulateItems()
	local settings, pending = self.db.travel, {}
	self.EngineerName = settings.showEngineer and Engineer()
	PopulateItems(self.Hearthstones, settings.showHearthstones and not settings.hidden.items, pending)
	PopulateItems(self.PortItems, settings.showItems and not settings.hidden.items, pending)
	PopulateItems(self.EngineerItems, self.EngineerName, pending)
	return pending
end

local function AppendSpell(list, id)
	local name, icon = LP:GetTravelSpellInfo(id)
	if name then
		list[#list + 1] = {
			key = 'spell:' .. id,
			text = name,
			icon = Icon(icon) and icon or nil,
			secure = { buttonType = 'spell', ID = id },
		}
	end
end

function LP:SpellList(ids, list, learned, skipFlyouts)
	if not ids or not C_Spell_GetSpellInfo then
		return false
	end
	for _, id in ipairs(ids) do
		local inFlyout = learned and learned[id]
		if (inFlyout and not skipFlyouts) or (not inFlyout and Known(id)) then
			AppendSpell(list, id)
		end
	end
end

function LP:TravelSpellIDs(group, flyouts)
	if flyouts and flyouts[group] then return flyouts[group] end
	if group == 'challenge' then return self.Spells.challenge end
	return self.Spells[group][E.myfaction]
end

function LP:TravelSpellRows(group, flyouts, learned)
	local spells = {}
	if group == 'spells' then
		self:SpellList(self.Spells[E.myclass], spells, learned, true)
		self:SpellList(self.Spells.racials[E.myrace], spells, learned, true)
	else
		self:SpellList(self:TravelSpellIDs(group, flyouts), spells, learned)
	end
	return spells
end

function LP:CustomTravelList(seen, learned, pending)
	local items = {}
	for _, entry in ipairs(self:CustomTravelEntries()) do
		local id = entry.id
		local key = entry.kind .. ':' .. id
		if not seen[key] and not self.db.travel.hidden[key] then
			if entry.kind == 'spell' then
				if (learned and learned[id]) or Known(id) then
					AppendSpell(items, id)
				end
			elseif C_Item_GetItemInfo then
				-- Keep the account-wide definition free of per-character data.
				local item = { id = id, custom = true }
				PopulateItem(item, pending)
				if item.text then
					items[#items + 1] = item
				end
			end
		end
	end
	return items
end
