local SNL, T, E = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local Integer = T.IsPublicInteger

local GetNumFlyouts = C_Flyout and C_Flyout.GetNumFlyouts
local GetFlyoutID = C_Flyout and C_Flyout.GetFlyoutID
local FlyoutHasSpell = C_Flyout and C_Flyout.FlyoutHasSpell
local GetFlyoutTexture = C_Flyout and C_Flyout.GetFlyoutTexture
local GetFlyoutInfo = C_Flyout and C_Flyout.GetFlyoutInfo
local GetFlyoutSlotInfo = C_Flyout and C_Flyout.GetFlyoutSlotInfo

-- Retail and Forever use different Mage flyout IDs. The first capital spell
-- in each faction's catalog identifies the group even before it is learned.
local function ContainsCapital(id, spells)
	local member = FlyoutHasSpell(id, spells[1])
	return not E:IsSecretValue(member) and member
end

local function TravelGroup(id, teleports, portals, paths)
	-- Hero's Path uses one icon across expansions and another for seasonal spells.
	if paths then
		local texture = GetFlyoutTexture(id)
		if not E:IsSecretValue(texture) and (texture == 519384 or texture == 511651) then
			return 'challenge', texture == 511651
		end
	end
	if teleports and ContainsCapital(id, teleports) then
		return 'teleports'
	elseif portals and ContainsCapital(id, portals) then
		return 'portals'
	end
end

local function IsKnown(info)
	return not E:IsSecretValue(info) and type(info) == 'table' and not E:IsSecretValue(info.isKnown) and info.isKnown
end

local function ReadFlyout(id, group, groups, learned)
	local info = GetFlyoutInfo(id)
	if not IsKnown(info) or not Integer(info.numSlots, 1, 1024) then
		return
	end

	for slot = 1, info.numSlots do
		local entry = GetFlyoutSlotInfo(id, slot)
		if IsKnown(entry) then
			local spell = Integer(entry.overrideSpellID, 1, 2147483647) and entry.overrideSpellID or entry.spellID
			if Integer(spell, 1, 2147483647) and not learned[spell] then
				learned[spell] = true
				groups[group] = groups[group] or {}
				tinsert(groups[group], spell)
			end
		end
	end
end

-- Read on menu open. Newly learned spells and seasonal changes need no saved cache.
function LP:GetTravelFlyouts(includeHidden)
	local settings = E.db.snl.locationPanel.travel
	local mage = FlyoutHasSpell and E.myclass == 'MAGE' and (includeHidden or settings.showSpells)
	local teleports = mage and self.Spells.teleports[E.myfaction]
	local portals = mage and self.Spells.portals[E.myfaction]
	local paths = GetFlyoutTexture and E.Retail and (includeHidden or settings.showDungeons)
	if not (teleports or portals or paths) or not (GetNumFlyouts and GetFlyoutID and GetFlyoutInfo and GetFlyoutSlotInfo) then
		return
	end

	local count = GetNumFlyouts()
	if not Integer(count, 1, 4096) then
		return
	end

	local groups, learned = {}, {}
	-- Read the seasonal slots first so an earlier expansion flyout cannot
	-- claim the same spell. Keep Blizzard's slot order within each group.
	local expansions = paths and settings.lists.challenge.sort == 'SEASON' and {}
	for index = 1, count do
		local id = GetFlyoutID(index)
		if Integer(id, 1, 2147483647) then
			local group, seasonal = TravelGroup(id, teleports, portals, paths)
			if expansions and group == 'challenge' and not seasonal then
				tinsert(expansions, id)
			elseif group then
				ReadFlyout(id, group, groups, learned)
			end
		end
	end
	if expansions then
		for _, id in ipairs(expansions) do
			ReadFlyout(id, 'challenge', groups, learned)
		end
	end
	return groups, learned
end
