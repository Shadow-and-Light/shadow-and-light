local AddOnName = ...
local SNL, T, E = unpack(_G[AddOnName])

-- Gear data is independent of paper-doll frames, saved settings and inspection
-- ownership. Callers refresh snapshots after equipment/item/inspect events.
local Model = {}
SNL.ArmoryModel = Model

local function Call(func, ...)
	if type(func) ~= 'function' then
		return false
	end
	local ok, a, b, c, d = pcall(func, ...)
	if not ok or (E:IsSecretValue(a)) or (E:IsSecretValue(b)) or (E:IsSecretValue(c)) or (E:IsSecretValue(d)) then
		return false
	end
	return true, a, b, c, d
end

local item = _G.C_Item or {}
local GetInfo = item.GetItemInfo or _G.GetItemInfo
local GetInventoryItemTexture = GetInventoryItemTexture
local GetLevel = item.GetDetailedItemLevelInfo or _G.GetDetailedItemLevelInfo
local GetGem = item.GetItemGem or _G.GetItemGem

local function UnknownEnhancements()
	local result = { state = 'unknown', enchant = { state = 'unknown' }, gems = {} }
	for index = 1, 4 do
		result.gems[index] = { state = 'unknown' }
	end
	return result
end

-- These are serialized enhancement records, not socket/enchant eligibility.
-- Four gem fields follow the enchant field in public item hyperlinks. Empty
-- fields record zero; a missing field or malformed number remains unknown.
local function ItemFields(link)
	local payload = link:match('|H(item:[^|]+)|h') or link:match('^(item:[^|]+)$')
	if not payload then
		return
	end
	local fields = {}
	for field in (payload:sub(6) .. ':'):gmatch('(.-):') do
		fields[#fields + 1] = field
	end
	local id = fields[1] and fields[1]:match('^%d+$') and tonumber(fields[1])
	if not id or id <= 0 or id > 9007199254740991 then
		return
	end
	return fields, id
end

local function EnhancementField(field)
	if field == nil or (field ~= '' and not field:match('^%d+$')) then
		return { state = 'unknown' }
	end
	local id = field == '' and 0 or tonumber(field)
	if not id or id > 9007199254740991 then
		return { state = 'unknown' }
	end
	if id == 0 then
		return { state = 'none' }
	end
	return { state = 'ready', id = id, metadataState = 'unknown' }
end

local function ReadEnhancements(link, gemMetadata)
	local result = UnknownEnhancements()
	local fields = ItemFields(link)
	if not fields then
		return result
	end
	result.enchant = EnhancementField(fields[2])
	local known = result.enchant.state ~= 'unknown'
	for index = 1, 4 do
		local gem = EnhancementField(fields[index + 2])
		result.gems[index] = gem
		known = known and gem.state ~= 'unknown'
		if gemMetadata and gem.state == 'ready' and type(GetGem) == 'function' then
			local ok, name, gemLink = Call(GetGem, link, index)
			if ok and name == nil and gemLink == nil then
				gem.metadataState = 'loading'
			elseif ok and type(name) == 'string' and type(gemLink) == 'string' then
				local _, itemID = ItemFields(gemLink)
				if itemID == gem.id then
					gem.name, gem.link = name, gemLink
					gem.metadataState = 'ready'
				end
			end
		end
	end
	result.state = known and 'ready' or 'unknown'
	return result
end

-- These adapters differ in slot layout and item-level semantics. Classic item
-- levels describe the base item; Retail requires the equipped link's bonuses.
local adapters = {
	retail = { name = 'retail', ranged = false, levelKind = 'instance' },
	classic = { name = 'classic', ranged = true, levelKind = 'base' },
	tbc = { name = 'classic', ranged = true, levelKind = 'base' },
	wrath = { name = 'classic', ranged = true, levelKind = 'base' },
	cata = { name = 'classic', ranged = true, levelKind = 'base' },
	mists = { name = 'classic', ranged = false, levelKind = 'base' },
	forever = { name = 'classic', ranged = true, levelKind = 'base' },
}

-- Older ring enchants require the wearer's own Enchanting skill. Never
-- substitute the local player's professions for an inspected character's.
local function EnchantingRank()
	local ok, first, second = Call(_G.GetProfessions)
	if ok and type(_G.GetProfessionInfo) == 'function' then
		for _, index in pairs({ first, second }) do
			if type(index) == 'number' then
				local read, _, _, rank, _, _, _, skill = pcall(_G.GetProfessionInfo, index)
				if read and not (E:IsSecretValue(skill)) and skill == 333 and not (E:IsSecretValue(rank)) and type(rank) == 'number' then
					return rank
				end
			end
		end
		return 0
	end

	-- Classic skill lists expose localized names rather than skill line IDs.
	local listed, count = Call(_G.GetNumSkillLines)
	if not listed or type(count) ~= 'number' or count < 1 or count > 512 then
		return
	end
	local named, enchanting = Call(_G.C_Spell and _G.C_Spell.GetSpellName or _G.GetSpellInfo, 7411)
	if not named or type(enchanting) ~= 'string' or enchanting == '' then
		return
	end
	for index = 1, count do
		local read, name, header, _, rank = Call(_G.GetSkillLineInfo, index)
		if read and not header and name == enchanting and type(rank) == 'number' then
			return rank
		end
	end
end

-- Permanent enhancements include armor kits, inscriptions, spellthreads and
-- scopes. Match the actual equipment type as well as the inventory slot.
local armorSlots = {
	[1] = 'INVTYPE_HEAD',
	[2] = 'INVTYPE_NECK',
	[3] = 'INVTYPE_SHOULDER',
	[5] = 'INVTYPE_CHEST',
	[7] = 'INVTYPE_LEGS',
	[8] = 'INVTYPE_FEET',
	[9] = 'INVTYPE_WRIST',
	[10] = 'INVTYPE_HAND',
	[11] = 'INVTYPE_FINGER',
	[12] = 'INVTYPE_FINGER',
	[15] = 'INVTYPE_CLOAK',
}
local scopedWeapons = { [2] = true, [3] = true, [18] = true } -- Bows, guns, crossbows

local function EnchantEligible(slot, location, subclass, context)
	if (E:IsSecretValue(location)) or type(location) ~= 'string' or location == '' or slot.itemLevel <= 0 then
		return
	end
	local id, level, client = slot.slotID, slot.itemLevel, SNL.Client
	local retail = client == 'retail'
	-- Artifact items and the Heart of Azeroth have special restrictions.
	if retail and (slot.quality == 6 or slot.link:match('item:158075:')) then
		return
	end
	if location == 'INVTYPE_RANGED' or location == 'INVTYPE_RANGEDRIGHT' then
		if (E:IsSecretValue(subclass)) or type(subclass) ~= 'number' then
			return
		end
		local rangedMainHand = retail or client == 'mists'
		if id ~= 18 and not (id == 16 and rangedMainHand) then
			return false
		end
		return scopedWeapons[subclass] or (rangedMainHand and subclass == 19) -- Wands
	end
	if id == 16 or id == 17 then
		if location == 'INVTYPE_SHIELD' then
			return id == 17 and (not retail or level <= 120)
		elseif location == 'INVTYPE_HOLDABLE' then
			return id == 17 and (client == 'forever' or (retail and level <= 120) or ((client == 'cata' or client == 'mists') and level >= 300))
		end
		return location == 'INVTYPE_WEAPON' or location == 'INVTYPE_2HWEAPON' or location == (id == 16 and 'INVTYPE_WEAPONMAINHAND' or 'INVTYPE_WEAPONOFFHAND')
	end
	if armorSlots[id] ~= location and not (id == 5 and location == 'INVTYPE_ROBE') then
		return false
	end
	if retail then
		-- Midnight helm enchants and the older neck, bracer, glove and cloak
		-- enchants share item level 120 as their inclusive boundary.
		if id == 1 then
			return level >= 120
		elseif id == 2 or id == 9 or id == 10 or id == 15 then
			return level <= 120
		end
	elseif id == 1 then
		return client ~= 'mists'
	elseif id == 2 then
		return client == 'forever'
	elseif id == 11 or id == 12 then
		if client == 'classic' or level < 35 then
			return false
		end
		if not context.player or client == 'forever' then
			return
		end
		if not context.checkedRank then
			context.rank, context.checkedRank = EnchantingRank(), true
		end
		return context.rank and context.rank >= 360
	end
	return true
end

local function ReadSlot(unit, slotID, player, adapter, enhancements, details, gemMetadata, tooltipSockets, enchantNames, eligibility)
	local slot = { slotID = slotID, state = 'unavailable' }
	if enhancements then
		slot.enhancements = UnknownEnhancements()
	end
	local ok, link = Call(_G.GetInventoryItemLink, unit, slotID)
	if not ok then
		return slot
	end
	if link == nil then
		local idOK, id = Call(_G.GetInventoryItemID, unit, slotID)
		if idOK and type(id) == 'number' then
			slot.state = 'loading'
			slot.itemID = id
		elseif idOK and id == nil then
			if player then
				slot.state = 'empty'
			else
				-- A missing link alone is inconclusive when inspecting another player.
				slot.noItemID = true
			end
		end
		return slot
	end
	if type(link) ~= 'string' then
		return slot
	end
	slot.link = link
	if enhancements then
		slot.enhancements = ReadEnhancements(link, gemMetadata)
	end
	if details then
		slot.details = SNL.ArmoryDetails and SNL.ArmoryDetails:Read(link, { sockets = tooltipSockets, enchantNames = enchantNames })
			or { state = 'unavailable' }
	end
	local infoOK, name, itemLink, quality, baseLevel, _, _, _, _, location, icon, _, _, subclass = pcall(GetInfo, link)
	if not infoOK or (E:IsSecretValue(name)) or (E:IsSecretValue(itemLink)) or (E:IsSecretValue(quality)) or (E:IsSecretValue(baseLevel)) then
		return slot
	end
	if name == nil then
		slot.state = 'loading'
		return slot
	end
	if
		type(name) ~= 'string'
		or name == ''
		or type(quality) ~= 'number'
		or quality ~= quality
		or quality < 0
		or quality > 64
		or quality ~= math.floor(quality)
	then
		return slot
	end
	local level = baseLevel
	if adapter.levelKind == 'instance' then
		local levelOK
		levelOK, level = Call(GetLevel, link)
		if not levelOK then
			return slot
		end
	end
	if level == nil then
		slot.state = 'loading'
		return slot
	end
	if type(level) ~= 'number' or level ~= level or level < 0 or level > 1e9 then
		return slot
	end
	slot.state = 'ready'
	slot.name = name
	slot.quality = quality
	slot.itemLevel = level
	if not E:IsSecretValue(icon) and ((type(icon) == 'number' and icon > 0) or (type(icon) == 'string' and icon ~= '')) then
		slot.icon = icon
	end
	slot.equipLoc = not E:IsSecretValue(location) and type(location) == 'string' and location or nil
	if slotID == 16 and not adapter.ranged and (slot.equipLoc == 'INVTYPE_RANGED' or slot.equipLoc == 'INVTYPE_RANGEDRIGHT') and not E:IsSecretValue(subclass) then
		slot.rangedWeapon = scopedWeapons[subclass]
	end
	if eligibility and slot.enhancements.enchant.state == 'none' then
		slot.enhancements.enchant.eligible = EnchantEligible(slot, location, subclass, eligibility)
	end
	return slot
end

local GetAverageItemLevel = GetAverageItemLevel
local GetInspectItemLevel = C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel
local levelSlots = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }

local function PublicLevel(value)
	if not E:IsSecretValue(value) and type(value) == 'number' and value >= 0 and value <= 1e9 then
		return value
	end
end

-- Check only slots that contribute to the average. An inspected character
-- without a shirt or tabard can still have a complete set of gear.
local function EquippedAverage(snapshot, inspecting)
	local adapter = adapters[SNL.Client]
	local ranged
	if snapshot then
		if not snapshot.slots or (not inspecting and snapshot.status ~= 'ready') then
			return
		end
		ranged = snapshot.capabilities and snapshot.capabilities.ranged
	elseif adapter then
		ranged = adapter.ranged
	else
		return
	end

	local total, count = 0, ranged and 17 or 16
	local weapon, pending
	for index = 1, count do
		local id = levelSlots[index]
		local slot
		if snapshot then
			slot = snapshot.slots[id]
		else
			slot = ReadSlot('player', id, true, adapter)
		end
		if not snapshot and slot.state == 'loading' then
			local itemID = slot.itemID or (slot.link and tonumber(slot.link:match('item:(%d+)')))
			if not T.IsPublicInteger(itemID, 1, 2147483647) then
				return
			end
			pending = pending or {}
			pending[itemID] = true
		else
			if not slot then return end
			local empty = slot.state == 'empty'
			if inspecting and slot.noItemID and GetInventoryItemTexture then
				local texture = GetInventoryItemTexture(snapshot.unit, id)
				empty = not E:IsSecretValue(texture) and texture == nil
			end
			if not empty and slot.state ~= 'ready' then return end
			local level = empty and 0 or PublicLevel(slot.itemLevel)
			if not level then
				return
			end
			if id == 16 then
				weapon = slot
			elseif id == 17 and empty and weapon and weapon.state == 'ready' then
				if not weapon.equipLoc then
					return
				end
				if weapon.equipLoc == 'INVTYPE_2HWEAPON' or weapon.rangedWeapon then
					level = weapon.itemLevel
				end
			end
			total = total + level
		end
	end
	if pending then
		return nil, nil, pending
	end
	return total / count
end

-- Return equipped, overall, pending item IDs and PvP for the player.
function Model:AverageItemLevel(snapshot)
	if GetAverageItemLevel then
		local overall, equipped, pvp = GetAverageItemLevel()
		return PublicLevel(equipped), PublicLevel(overall), nil, PublicLevel(pvp)
	end
	return EquippedAverage(snapshot)
end

function Model:InspectItemLevel(snapshot)
	if not snapshot.unit then return end
	local level
	if GetInspectItemLevel then
		level = PublicLevel(GetInspectItemLevel(snapshot.unit))
	else
		level = EquippedAverage(snapshot, true)
	end
	if level and level > 0 then return level end
end

local function ReadDurability(slot, player)
	if not player then
		return { state = 'unsupported' }
	end
	if slot.state == 'empty' then
		return { state = 'empty' }
	end
	local result = { state = 'unknown' }
	if not slot.link and not slot.itemID then
		return result
	end
	local ok, current, maximum = Call(_G.GetInventoryItemDurability, slot.slotID)
	if not ok then
		return result
	end
	if current == nil and maximum == nil then
		-- Only a confirmed equipped/cached item can establish a nondurable item.
		if slot.state == 'ready' then
			result.state = 'none'
		end
		return result
	end
	if type(current) ~= 'number' or type(maximum) ~= 'number' then
		return result
	end
	if current < 0 or maximum <= 0 or current > maximum or maximum == math.huge then
		return result
	end
	if current ~= math.floor(current) or maximum ~= math.floor(maximum) then
		return result
	end
	result.state = 'ready'
	result.current, result.max = current, maximum
	result.percent = current / maximum * 100
	return result
end

function Model:Snapshot(unit, options)
	local adapter = adapters[SNL.Client]
	local snapshot = { client = SNL.Client, status = 'unavailable', slots = {} }
	if not adapter then
		snapshot.reason = 'unsupported-client'
		return snapshot
	end
	snapshot.adapter = adapter.name
	snapshot.capabilities = { ranged = adapter.ranged, itemLevelKind = adapter.levelKind }
	if (E:IsSecretValue(unit)) then
		snapshot.reason = 'protected-data'
		return snapshot
	end
	unit = unit or 'player'
	if type(unit) ~= 'string' then
		snapshot.reason = 'invalid-unit'
		return snapshot
	end
	local guidOK, guid = Call(_G.UnitGUID, unit)
	if not guidOK or type(guid) ~= 'string' then
		snapshot.reason = 'unit-unavailable'
		return snapshot
	end
	local playerOK, player = Call(_G.UnitIsUnit, unit, 'player')
	if not playerOK then
		snapshot.reason = 'unit-unavailable'
		return snapshot
	end
	local loading, unavailable = false, false
	local enhancements, details, gemMetadata, durability, tooltipSockets = false, false, true, false, true
	local enchantNames, cosmetics, eligibility = false, false, nil
	if not (E:IsSecretValue(options)) and type(options) == 'table' then
		local requested = options.enhancements
		enhancements = not (E:IsSecretValue(requested)) and requested == true
		local detailRequest = options.tooltipDetails
		details = not (E:IsSecretValue(detailRequest)) and detailRequest == true
		local nameRequest = options.enchantNames
		enchantNames = not (E:IsSecretValue(nameRequest)) and nameRequest == true
		local eligibilityRequest = options.enchantEligibility
		if enhancements and not (E:IsSecretValue(eligibilityRequest)) and eligibilityRequest == true then
			eligibility = { player = player == true }
		end
		local metadataRequest = options.gemMetadata
		gemMetadata = not (E:IsSecretValue(metadataRequest)) and metadataRequest ~= false
		local socketRequest = options.tooltipSockets
		tooltipSockets = not (E:IsSecretValue(socketRequest)) and (socketRequest == true or (socketRequest == nil and gemMetadata))
		local durabilityRequest = options.durability
		durability = not (E:IsSecretValue(durabilityRequest)) and durabilityRequest == true
		local cosmeticRequest = options.cosmetics
		cosmetics = not (E:IsSecretValue(cosmeticRequest)) and cosmeticRequest == true
	end
	if durability then
		snapshot.durabilityScope = player == true and 'player' or 'unsupported'
	end
	for slotID = 1, adapter.ranged and 18 or 17 do
		-- Shirt stays observable; tabard is read separately only for Transmog.
		local slot = ReadSlot(unit, slotID, player == true, adapter, enhancements, details, gemMetadata, tooltipSockets, enchantNames, eligibility)
		if durability then
			slot.durability = ReadDurability(slot, player == true)
		end
		snapshot.slots[slotID] = slot
		loading = loading or slot.state == 'loading'
		unavailable = unavailable or slot.state == 'unavailable'
	end
	if cosmetics then
		local slot = ReadSlot(unit, 19, player == true, adapter, false, false, false, false, false)
		snapshot.slots[19] = slot
		loading = loading or slot.state == 'loading'
		unavailable = unavailable or slot.state == 'unavailable'
	end
	local finalOK, finalGUID = Call(_G.UnitGUID, unit)
	if not finalOK or finalGUID ~= guid then
		snapshot.slots = {}
		snapshot.reason = 'unit-changed'
		return snapshot
	end
	snapshot.unit = unit
	snapshot.guid = guid
	snapshot.loading = loading
	snapshot.status = unavailable and 'partial' or (loading and 'loading' or 'ready')
	return snapshot
end
