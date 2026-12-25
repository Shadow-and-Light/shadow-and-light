local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local Model = {}
SNL.ArmoryAppearanceModel = Model
local cosmetic = {
	[1] = true,
	[3] = true,
	[4] = true,
	[5] = true,
	[6] = true,
	[7] = true,
	[8] = true,
	[9] = true,
	[10] = true,
	[15] = true,
	[16] = true,
	[17] = true,
	[18] = true,
	[19] = true,
}
local function Table(value)
	return not E:IsSecretValue(value) and type(value) == 'table' and value
end
local function Text(value, maximum)
	return not E:IsSecretValue(value) and type(value) == 'string' and #value > 0 and #value <= maximum and not value:find('[%c]') and value
end
local function Integer(value, minimum)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= minimum and value <= 2147483647 and value == math.floor(value) and value
end
local function Call(func, ...)
	if type(func) ~= 'function' then
		return false
	end
	local ok, a, b = pcall(func, ...)
	if not ok or E:IsSecretValue(a) or E:IsSecretValue(b) then
		return false
	end
	return true, a, b
end
local function GUID(unit)
	local ok, guid = Call(_G.UnitGUID, unit)
	return ok and Text(guid, 128) or nil
end
local function LinkID(link)
	local payload = link:match('^|c%x%x%x%x%x%x%x%x|H(item:[^|]+)|h[^|]*|h|r$')
		or link:match('^|cn[%w_]+:|H(item:[^|]+)|h[^|]*|h|r$')
		or link:match('^|H(item:[^|]+)|h[^|]*|h$')
		or link:match('^(item:[^|]+)$')
	if not payload then
		return
	end
	local id = payload:match('^item:(%d+):') or payload:match('^item:(%d+)$')
	return Integer(tonumber(id), 1)
end
local function Unknown(state)
	return { state = state or 'unknown', appearance = 'unknown', illusionState = 'unknown', collectionState = 'not-requested' }
end
local function Info(value)
	if not Table(value) then
		return
	end
	for _, key in ipairs({ 'appearanceID', 'secondaryAppearanceID', 'illusionID' }) do
		if E:IsSecretValue(value[key]) then
			return
		end
	end
	return {
		appearanceID = Integer(value.appearanceID, 0),
		secondaryAppearanceID = Integer(value.secondaryAppearanceID, 0),
		illusionID = Integer(value.illusionID, 0),
	}
end
local function Hidden(source)
	local api = _G.C_TransmogCollection
	local ok, value = Call(api and api.IsAppearanceHiddenVisual, source)
	if ok and type(value) == 'boolean' then
		return value
	end
end
local function SlotVisual(slotID)
	local transmog, util, enum = _G.C_Transmog, _G.TransmogUtil, _G.Enum
	local kind = enum and enum.TransmogType and Integer(enum.TransmogType.Appearance, 0)
	if not transmog or type(transmog.GetSlotVisualInfo) ~= 'function' or not util or not kind then
		return
	end
	local ok, location = Call(util.GetTransmogLocation, slotID, kind, false)
	if not ok or not Table(location) then
		return
	end
	local dataOK, data = Call(location.GetData, location)
	if not dataOK or not Table(data) or E:IsSecretValue(data.slotID) or data.slotID ~= slotID or E:IsSecretValue(data.type) or data.type ~= kind then
		return
	end
	local visualOK, info = Call(transmog.GetSlotVisualInfo, data)
	if not visualOK or not Table(info) then
		return
	end
	if E:IsSecretValue(info.baseSourceID) or E:IsSecretValue(info.appliedSourceID) or E:IsSecretValue(info.isHideVisual) then
		return
	end
	local base, applied = Integer(info.baseSourceID, 1), Integer(info.appliedSourceID, 0)
	if not base or not applied or type(info.isHideVisual) ~= 'boolean' then
		return
	end
	-- This normalization is explicit in native TransmogUtil.GetInfoForEquippedSlot.
	return { base = base, applied = applied == 0 and base or applied, hidden = info.isHideVisual }
end
function Model:GetCapabilities(which)
	local item, location, collection = _G.C_Item, _G.ItemLocation, _G.C_TransmogCollection
	local character = item
		and type(item.GetAppliedItemTransmogInfo) == 'function'
		and type(item.GetBaseItemTransmogInfo) == 'function'
		and location
		and type(location.CreateFromEquipmentSlot) == 'function'
	local visual = _G.C_Transmog
		and type(C_Transmog.GetSlotVisualInfo) == 'function'
		and _G.TransmogUtil
		and type(TransmogUtil.GetTransmogLocation) == 'function'
	return {
		available = which == 'Character' and not not (character or visual) or which == 'Inspect' and not not (collection and type(
			collection.GetInspectItemTransmogInfoList
		) == 'function') or false,
		collection = which == 'Inspect' and collection and type(collection.GetAppearanceInfoBySource) == 'function' or false,
	}
end
local function Classify(fact, base, applied, hidden)
	fact.baseSourceID, fact.appliedSourceID = base, applied
	if hidden == true then
		fact.appearance = 'hidden'
	elseif hidden == false and base and applied then
		fact.appearance = base == applied and 'original' or 'applied'
	end
	if applied then
		fact.state = 'ready'
	end
end
local function Illusion(fact, id, slotID)
	if slotID ~= 16 and slotID ~= 17 then
		fact.illusionState = 'unsupported'
		return
	end
	if not id then
		return
	end
	fact.illusionID = id
	if id == 0 then
		fact.illusionState = 'none'
		return
	end
	local api = _G.C_TransmogCollection
	local ok, info = Call(api and api.GetIllusionInfo, id)
	if not ok or not Table(info) or E:IsSecretValue(info.isHideVisual) then
		return
	end
	if type(info.isHideVisual) == 'boolean' then
		fact.illusionState = info.isHideVisual and 'hidden' or 'applied'
		fact.state = 'ready'
	end
end
local function Metadata(fact, source, requested, prefix)
	if not requested or not source then
		return
	end
	local api = _G.C_TransmogCollection
	local ok, info = Call(api and api.GetAppearanceSourceInfo, source)
	if not ok or not Table(info) then
		return
	end
	local link = Text(info.itemLink, 4096)
	if link and LinkID(link) then
		fact[prefix and prefix .. 'SourceLink' or 'sourceLink'] = link
	end
	local icon = info.icon
	if not prefix and (Integer(icon, 1) or Text(icon, 1024)) then
		fact.icon = icon
	end
end
local function Collection(fact, source, hidden, requested, cache, secondary)
	if not requested then
		return
	end
	local field = secondary and 'secondaryCollectionState' or 'collectionState'
	local identity = secondary and 'secondaryCollectionSourceID' or 'collectionSourceID'
	fact[field] = 'unknown'
	if hidden == true then
		fact[field] = 'not-applicable'
		return
	end
	if not source or hidden ~= false then
		return
	end
	fact[identity] = source
	local value = cache[source]
	if not value then
		local api = _G.C_TransmogCollection
		local ok, info = Call(api and api.GetAppearanceInfoBySource, source)
		if ok and Table(info) and not E:IsSecretValue(info.appearanceIsCollected) and type(info.appearanceIsCollected) == 'boolean' then
			value = info.appearanceIsCollected and 'collected' or 'uncollected'
		else
			value = api and type(api.GetAppearanceInfoBySource) == 'function' and 'unknown' or 'unsupported'
		end
		cache[source] = value
	end
	fact[field] = value
	if value == 'collected' or value == 'uncollected' then
		fact.state = 'ready'
	end
end
function Model:Snapshot(gear, options)
	local result = { state = 'disabled', appearanceKind = 'applied-transmog', slots = {}, collectionOwner = 'player' }
	if not Table(options) or E:IsSecretValue(options.enabled) or options.enabled ~= true then
		return result
	end
	result.state = 'unavailable'
	local which = Text(options.which, 16)
	if which ~= 'Character' and which ~= 'Inspect' then
		result.reason = 'invalid-page'
		return result
	end
	if not Table(gear) or not Text(gear.unit, 128) or not Text(gear.guid, 128) or not Table(gear.slots) then
		result.reason = 'invalid-snapshot'
		return result
	end
	local unit, guid = gear.unit, gear.guid
	local ready = Text(options.readyGUID, 128)
	if GUID(unit) ~= guid or (which == 'Inspect' and ready ~= guid) then
		result.reason = 'identity-unavailable'
		return result
	end
	if which == 'Character' then
		local ok, player = Call(_G.UnitIsUnit, unit, 'player')
		if not ok or player ~= true then
			result.reason = 'not-player'
			return result
		end
	end
	result.unit, result.guid, result.which = unit, guid, which
	local observed = {}
	for slotID = 1, 19 do
		if cosmetic[slotID] then
			local slot = Table(gear.slots[slotID])
			if slot then
				local fact = Unknown()
				local state = not E:IsSecretValue(slot.state) and slot.state
				if state == 'empty' then
					fact.state = 'empty'
				elseif state == 'ready' or state == 'loading' then
					local link = Text(slot.link, 4096)
					local id = link and LinkID(link)
					local raw = slot.itemID
					if id and not E:IsSecretValue(raw) and (raw == nil or raw == id) then
						fact.link, fact.itemID = link, id
					elseif not link and Integer(raw, 1) then
						fact.itemID = raw
					end
				end
				observed[slotID] = fact
			end
		end
	end
	local wantCollection = which == 'Inspect' and not E:IsSecretValue(options.collection) and options.collection == true
	local item, location, collection = _G.C_Item, _G.ItemLocation, _G.C_TransmogCollection
	local list
	if which == 'Inspect' then
		local available = collection and type(collection.GetInspectItemTransmogInfoList) == 'function'
		if not available and not wantCollection then
			result.state = 'unsupported'
			result.reason = 'inspect-api-unavailable'
			return result
		end
		local ok, value = Call(collection and collection.GetInspectItemTransmogInfoList)
		if (not ok or not Table(value)) and not wantCollection then
			result.reason = 'inspect-data-unavailable'
			return result
		end
		if GUID(unit) ~= guid or E:IsSecretValue(options.readyGUID) or options.readyGUID ~= ready then
			result.reason = 'unit-changed'
			return result
		end
		list = ok and Table(value) or {}
	elseif not self:GetCapabilities(which).available then
		result.state = 'unsupported'
		result.reason = 'player-api-unavailable'
		return result
	end
	local metadata = not E:IsSecretValue(options.metadata) and options.metadata == true
	local cache, partial = {}, false
	for slotID, fact in pairs(observed) do
		if fact.state ~= 'empty' and fact.itemID then
			local base, applied, info, hidden, baseSecondary
			if which == 'Character' then
				local useItem = item
					and location
					and type(location.CreateFromEquipmentSlot) == 'function'
					and type(item.GetAppliedItemTransmogInfo) == 'function'
					and type(item.GetBaseItemTransmogInfo) == 'function'
				if useItem then
					local ok, loc = Call(location.CreateFromEquipmentSlot, location, slotID)
					if ok and Table(loc) then
						local baseOK, baseInfo = Call(item.GetBaseItemTransmogInfo, loc)
						local appliedOK, appliedInfo = Call(item.GetAppliedItemTransmogInfo, loc)
						baseInfo = baseOK and Info(baseInfo)
						info = appliedOK and Info(appliedInfo)
						base = baseInfo and Integer(baseInfo.appearanceID, 1)
						baseSecondary = baseInfo and Integer(baseInfo.secondaryAppearanceID, 1)
						applied = info and Integer(info.appearanceID, 1)
					end
				end
				if applied then
					hidden = Hidden(applied)
				end
				if not useItem or (info and info.appearanceID == 0) then
					local visual = SlotVisual(slotID)
					if visual then
						base, applied, hidden = visual.base, visual.applied, visual.hidden
					end
				end
			else
				info = Info(list[slotID])
				applied = info and Integer(info.appearanceID, 1)
				if fact.link then
					local ok, _, source = Call(collection and collection.GetItemInfo, fact.link)
					if ok then
						base = Integer(source, 1)
					end
				end
				if applied then
					hidden = Hidden(applied)
				end
			end
			Classify(fact, base, applied, hidden)
			if info then
				local secondary = Integer(info.secondaryAppearanceID, 1)
				if secondary then
					fact.secondarySourceID = secondary
					local secondaryHidden = Hidden(secondary)
					fact.secondaryAppearance = secondaryHidden == true and 'hidden'
						or (secondaryHidden == false and baseSecondary and (secondary == baseSecondary and 'original' or 'applied') or 'unknown')
					fact.baseSecondarySourceID = baseSecondary
					Collection(fact, secondary, secondaryHidden, wantCollection, cache, true)
					Metadata(fact, secondary, metadata, 'secondary')
				end
				Illusion(fact, info.illusionID, slotID)
			end
			Metadata(fact, applied, metadata)
			if wantCollection and not applied and base then
				-- Collection of the public equipped item remains observable
				-- without claiming which appearance the inspect model displays.
				fact.collectionKind = 'item-base'
				Collection(fact, base, Hidden(base), true, cache, false)
			else
				if wantCollection and applied then
					fact.collectionKind = 'applied'
				end
				Collection(fact, applied, hidden, wantCollection, cache, false)
			end
			if wantCollection then
				fact.appliedCollectionState = applied and fact.collectionState or 'unknown'
				fact.appliedCollectionSourceID = applied
				local equipped = {}
				Collection(equipped, base, base and (base == applied and hidden or Hidden(base)), true, cache, false)
				fact.equippedCollectionState = equipped.collectionState
				fact.equippedCollectionSourceID = equipped.collectionSourceID
				local states = { equipped.collectionState }
				if applied and applied ~= base then
					states[#states + 1] = fact.appliedCollectionState
				end
				if fact.secondarySourceID and fact.secondarySourceID ~= base and fact.secondarySourceID ~= applied then
					states[#states + 1] = fact.secondaryCollectionState
				end
				local missing, unknown, owned = false, false, false
				for _, state in ipairs(states) do
					missing = missing or state == 'uncollected'
					owned = owned or state == 'collected'
					unknown = unknown or (state ~= 'collected' and state ~= 'uncollected' and state ~= 'not-applicable')
				end
				fact.collectionState = missing and 'uncollected' or unknown and 'unknown' or owned and 'collected' or 'not-applicable'
				if
					(base and applied and base ~= applied) or (fact.secondarySourceID and fact.secondarySourceID ~= base and fact.secondarySourceID ~= applied)
				then
					fact.collectionKind = 'combined'
					fact.collectionSourceID = nil
				end
				if missing or owned then
					fact.state = 'ready'
				end
			end
			if fact.state ~= 'ready' then
				partial = true
			end
		elseif fact.state ~= 'empty' then
			partial = true
		end
		result.slots[slotID] = fact
	end
	if GUID(unit) ~= guid or (which == 'Inspect' and (E:IsSecretValue(options.readyGUID) or options.readyGUID ~= ready)) then
		result.slots = {}
		result.reason = 'unit-changed'
		return result
	end
	result.state = partial and 'partial' or 'ready'
	return result
end
