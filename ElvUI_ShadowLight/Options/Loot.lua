local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local LT = SNL.Loot
local function configTable()
	if not SNL.initialized then
		return
	end
	local ACH = E.Libs.ACH
	local function Update()
		LT:ForUpdateAll()
	end
	E.Options.args.snl.args.modules.args.loot = ACH:Group(L['Loot'], nil, 1, 'tab', nil, nil, nil, function()
		local status = LT:GetStatus()
		return status.roll ~= 'available' and status.icons ~= 'available'
	end)
	local args = E.Options.args.snl.args.modules.args.loot.args
	args.autoroll = ACH:Group(L['Loot Auto Roll'], nil, 1, nil, function(info)
		return E.db.snl.loot.autoroll[info[#info]]
	end, function(info, value)
		E.db.snl.loot.autoroll[info[#info]] = value
		Update()
	end, nil, function() return LT:GetStatus().roll ~= 'available' end)
	local roll = args.autoroll.args
	roll.info = ACH:Description(L['SNL_LOOT_ROLL_DESC'], 0)
	roll.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, function()
		return E.db.snl.loot.enable and E.db.snl.loot.autoroll.enable
	end, function(_, value)
		E.db.snl.loot.enable = value
		E.db.snl.loot.autoroll.enable = value
		Update()
	end)
	roll.autogreed = ACH:Toggle(L['Auto Greed'], nil, 2)
	roll.autode = ACH:Toggle(L['Auto Disenchant'], nil, 3)
	roll.autoqlty = ACH:Select(L['Loot Quality'], nil, 4, {
		[2] = _G.ITEM_QUALITY2_DESC or 'Uncommon',
		[3] = _G.ITEM_QUALITY3_DESC or 'Rare',
		[4] = _G.ITEM_QUALITY4_DESC or 'Epic',
	})
	args.looticons = ACH:Group(L['Loot Icons'], nil, 2, nil, function(info)
		return E.db.snl.loot.looticons[info[#info]]
	end, function(info, value)
		E.db.snl.loot.looticons[info[#info]] = value
		Update()
	end, nil, function() return LT:GetStatus().icons ~= 'available' end)
	local icons = args.looticons.args
	icons.enable = ACH:Toggle(L['Enable'], L['Shows icons of items looted/created near respective messages in chat. Does not affect usual messages.'], 1)
	icons.position = ACH:Select(L['Position'], nil, 2, { LEFT = L['Left'], RIGHT = L['Right'] })
	icons.size = ACH:Range(L['Size'], nil, 3, { min = 8, max = 32, step = 1 })
	icons.channels = ACH:Group(L['CHANNELS'], nil, 4, nil, nil, nil, function() return not E.db.snl.loot.looticons.enable end)
	icons.channels.inline = true
	for order, event in ipairs(LT.IconChannels) do
		local channel = event
		local label = _G[channel] or _G[channel:gsub('CHAT_MSG_', '')] or channel
		icons.channels.args[channel] = ACH:Toggle(label, nil, order, nil, nil, nil, function()
			return E.db.snl.loot.looticons.channels[channel]
		end, function(_, value)
			E.db.snl.loot.looticons.channels[channel] = value
			Update()
		end, nil, function() return not LT:IsIconChannelSupported(channel) end)
	end
	for _, key in ipairs({ 'autogreed', 'autode', 'autoqlty' }) do
		roll[key].disabled = function() return not E.db.snl.loot.enable or not E.db.snl.loot.autoroll.enable end
	end
	for _, key in ipairs({ 'position', 'size' }) do
		icons[key].disabled = function() return not E.db.snl.loot.looticons.enable end
	end
end
tinsert(SNL.Configs, configTable)
