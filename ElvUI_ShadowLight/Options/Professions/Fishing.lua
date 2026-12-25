local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Fishing = SNL.Fishing

local function ItemID(value)
	if value == nil then
		return nil, true
	end
	if type(value) ~= 'string' then
		return nil, false
	end
	if value:match('^%s*$') then
		return nil, true
	end
	local digits = value:match('^%s*(%d+)%s*$')
	local id = digits and tonumber(digits)
	if id and id > 0 and id <= 2147483647 then
		return id, true
	end
	return nil, false
end

-- Each call returns a separate options tree; callbacks always use the active
-- profile, and building the tree never creates controls or edits defaults.
function SNL:CreateFishingOptions()
	local optionsGroup = ACH:Group(L['Fishing'], nil, 5, nil, function(info)
		return E.db.snl.professions.fishing[info[#info]]
	end, function(info, value)
		E.db.snl.professions.fishing[info[#info]] = value
		Fishing:ForUpdateAll()
	end, nil, function() return not Fishing:IsSupported() and not Fishing:IsSupported('autoLoot') end)
	optionsGroup.args.desc = ACH:Description(L["SNL_FISHING_WORLDCLICK_PENDING"], 0)
	optionsGroup.args.easyCast = ACH:Toggle(L["SNL_FISHING_BUTTON"], L["SNL_FISHING_BUTTON_DESC"], 1)
	optionsGroup.args.autoLoot = ACH:Toggle(L['Auto Loot'], L["SNL_FISHING_AUTOLOOT_DESC"], 2)
	optionsGroup.args.useLure = ACH:Toggle(L["SNL_FISHING_LURE_BUTTON"], L["SNL_FISHING_LURE_BUTTON_DESC"], 3)
	optionsGroup.args.lureItemID = ACH:Input(
		L["SNL_FISHING_LURE_ID"],
		L["SNL_FISHING_LURE_ID_DESC"],
		4,
		false,
		'full',
		function()
			local id = E.db.snl.professions.fishing.lureItemID
			return type(id) == 'number' and tostring(id) or ''
		end,
		function(_, value)
			local id, valid = ItemID(value)
			if not valid then
				return
			end
			E.db.snl.professions.fishing.lureItemID = id
			Fishing:ForUpdateAll()
		end,
		function() return not E.db.snl.professions.fishing.useLure end,
		function() return not Fishing:IsSupported() end,
		function(_, value)
			local _, valid = ItemID(value)
			return valid or L["SNL_FISHING_LURE_ID_DESC"]
		end
	)
	optionsGroup.args.pending = ACH:Description(L["SNL_FISHING_COMBAT_PENDING"], 5, nil, nil, nil, nil, nil, nil, function()
		return not Fishing:GetStatus().pending
	end)
	for _, key in ipairs({ 'easyCast', 'useLure' }) do
		optionsGroup.args[key].hidden = function() return not Fishing:IsSupported() end
	end
	optionsGroup.args.autoLoot.hidden = function() return not Fishing:IsSupported('autoLoot') end
	return optionsGroup
end
