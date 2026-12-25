local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = {}
SNL.ArmoryOptions = Armory

function Armory.Refresh()
	SNL.Armory:ForUpdateAll()
end

-- AceConfig paths are snl / modules / armory / page / feature / slot tab / ...
function Armory.Page(info)
	return E.db.snl.armory[info[4]]
end

function Armory.PageName(info)
	return info[4] == 'character' and 'Character' or 'Inspect'
end

function Armory.PageDisabled(info)
	return not Armory.Page(info).enable
end

local function HideWeapon(info)
	return info[6] == 'ranged' and not SNL.ArmorySlotLayout:HasRangedSlot()
end

Armory.Slots = {
	sideSlots = { name = L["SNL_ARMORY_SIDE_SLOTS"] },
	mainHand = { name = _G.MAINHANDSLOT or L["SNL_ARMORY_MAIN_HAND"], id = 16, hidden = HideWeapon },
	offHand = { name = _G.SECONDARYHANDSLOT or L["SNL_ARMORY_OFF_HAND"], id = 17, hidden = HideWeapon },
	ranged = { name = _G.RANGEDSLOT or L["SNL_ARMORY_RANGED"], id = 18, hidden = HideWeapon },
}

function Armory.SlotID(info)
	return Armory.Slots[info[6]].id
end

function Armory.EdgeValues(info)
	return SNL.ArmorySlotLayout:AnchorValues(Armory.SlotID(info) ~= nil)
end

-- Enchants, durability and warnings store side settings at the root of each style.
function Armory.SlotSettings(config, slotID)
	return slotID and config.weapons[slotID] or config
end

function Armory.AnchorPoints()
	return {
		TOPLEFT = L['Top Left'],
		TOP = L['Top'],
		TOPRIGHT = L['Top Right'],
		LEFT = L['Left'],
		CENTER = L['Center'],
		RIGHT = L['Right'],
		BOTTOMLEFT = L['Bottom Left'],
		BOTTOM = L['Bottom'],
		BOTTOMRIGHT = L['Bottom Right'],
	}
end

local function ConflictReason(info)
	local which = Armory.PageName(info)
	local _, reason
	if info[5] == 'itemLevel' then
		_, reason = SNL:GetArmoryItemLevelStatus(which)
	else
		_, reason = SNL:GetArmoryElementStatus(which, info[5])
	end
	return reason
end

local messages = {
	itemLevel = L["SNL_ARMORY_OTHER_ELVUI"],
	enchant = L["SNL_ARMORY_ENCHANT_OTHER_ELVUI"],
	gem = L["SNL_ARMORY_GEM_OTHER_ELVUI"],
}

local function ConflictNotice(info)
	local reason = ConflictReason(info)
	if reason == 'reforgedarmory' then
		return '|cffffd100' .. L["SNL_ARMORY_OTHER_RA"] .. '|r'
	elseif reason == 'elvui' and messages[info[5]] then
		return '|cffffd100' .. messages[info[5]] .. '|r'
	end
	return ''
end

local function HideNotice(info)
	return ConflictNotice(info) == ''
end

local function Resolve(info)
	if info[5] == 'itemLevel' then
		SNL:ResolveArmoryElvUIConflict(Armory.PageName(info))
	else
		SNL:ResolveArmoryElvUIConflict(Armory.PageName(info), info[5])
	end
end

function Armory.ConflictUnavailable()
	return not E.Misc or type(E.Misc.ToggleItemLevelInfo) ~= 'function'
end

local function HideResolve(info)
	return ConflictReason(info) ~= 'elvui'
end

function Armory.AddConflicts(group, order, feature, resolveLabel)
	group.args.status = ACH:Description(ConflictNotice, order, nil, nil, nil, nil, nil, nil, HideNotice)
	if resolveLabel then
		group.args.resolveElvUI = ACH:Execute(resolveLabel, messages[feature], 3, Resolve, nil, nil, 'full', nil, nil, Armory.ConflictUnavailable, HideResolve)
	end
end
