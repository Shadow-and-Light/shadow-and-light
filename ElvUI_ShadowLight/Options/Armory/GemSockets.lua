local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Disabled(info)
	return Armory.PageDisabled(info) or not Armory.Page(info).gem.enable
end

local function Get(info)
	return Armory.Page(info).gem[info[#info]]
end

local function Set(info, value)
	Armory.Page(info).gem[info[#info]] = value
	Armory.Refresh()
end

local function Slot(info)
	local config, slotID = Armory.Page(info).gem, Armory.SlotID(info)
	return slotID and config.weapons[slotID] or config.sideSlots
end

local function GetSlot(info)
	local key = info[#info]
	return Slot(info)[key]
end

local function SetSlot(info, value)
	Slot(info)[info[#info]] = value
	Armory.Refresh()
end

local function Anchor(info)
	local anchor = Slot(info).anchor
	return (anchor == 'TOP' or anchor == 'CENTER') and anchor or 'BOTTOM'
end

local function SocketNotice()
	local caps = SNL.ArmoryDetails:GetCapabilities()
	return L[caps.observedGems and 'SNL_ARMORY_LEGACY_KNOWN_GEMS' or 'SNL_ARMORY_LEGACY_SOCKETS']
end

local function HideNotice()
	return SNL.ArmoryDetails:GetCapabilities().source ~= 'legacy-game-tooltip'
end

function Armory.GemSockets()
	local group = ACH:Group(L["SNL_ARMORY_GEM_LABEL"], nil, 10, 'tab', Get, Set)
	group.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, Armory.PageDisabled)
	group.args.capability = ACH:Description(SocketNotice, 1.5, nil, nil, nil, nil, nil, nil, HideNotice)
	Armory.AddConflicts(group, 2, 'gem', L["SNL_ARMORY_GEM_RESOLVE_ELVUI"])

	for key, slot in pairs(Armory.Slots) do
		local tab = ACH:Group(slot.name, nil, slot.id or 4, nil, GetSlot, SetSlot, nil, slot.hidden)
		group.args[key] = tab

		local anchors = {
			TOP = slot.id and L["Top"] or L["SNL_ARMORY_SOCKET_TOP_CORNER"],
			CENTER = L["Center"],
			BOTTOM = slot.id and L["Bottom"] or L["SNL_ARMORY_SOCKET_BOTTOM_CORNER"],
		}
		tab.args.anchor = ACH:Select(L['Anchor Point'], not slot.id and L["SNL_ARMORY_SOCKET_ANCHOR_DESC"] or nil, 1, anchors, nil, nil, Anchor, nil, Disabled)
		tab.args.offsetRow = ACH:Spacer(1.5, 'full')
		tab.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled)
		tab.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -100, max = 100, step = 1 }, nil, nil, nil, Disabled)
		tab.args.sizeRow = ACH:Spacer(3.5, 'full')
		tab.args.size = ACH:Range(L['Size'], nil, 4, { min = 8, max = 24, step = 1 }, nil, nil, nil, Disabled)
		tab.args.spacing = ACH:Range(L["SNL_ARMORY_SOCKET_SPACING"], nil, 5, { min = 0, max = 20, step = 1 }, nil, nil, nil, Disabled)
	end
	return group
end
