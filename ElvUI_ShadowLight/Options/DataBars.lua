local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local DB = SNL.DataBars
local names = { experience = 'Experience', reputation = 'Reputation', honor = 'Honor', azerite = 'Azerite' }
local function configTable()
	if not SNL.initialized then
		return
	end
	local groups = {}
	for index, key in ipairs({ 'experience', 'reputation', 'honor', 'azerite' }) do
		local kind = key
		local function Config()
			return E.db.snl.databars[kind]
		end
		local args = {
			description = ACH:Description(L["SNL_DATABAR_PROGRESS_DESC"], 1, nil, nil, nil, nil, nil, nil, function() return not DB:IsBarSupported(kind) end),
			core = ACH:Execute('ElvUI: ' .. L[names[kind]], nil, 2, function()
				local dialog = E.Libs and E.Libs.AceConfigDialog
				if dialog then
					dialog:SelectGroup('ElvUI', 'databars', kind)
				end
			end, nil, nil, nil, nil, nil, nil, function() return not DB:IsBarSupported(kind) end),
			longtext = ACH:Toggle(L['Full Value'], nil, 3, nil, nil, nil, function()
				return Config().longtext
			end, function(_, value)
				Config().longtext = value
				DB:ForUpdateAll()
			end, nil, function()
				return not DB:IsBarSupported(kind)
			end),
		}
		if kind ~= 'azerite' then
			args.chat = ACH:Group(L['Chat Filters'], nil, 5, nil, nil, nil, nil, function() return not DB:IsChatSupported(kind) end)
			args.chat.inline = true
			args.chat.args.description = ACH:Description(L["SNL_DATABAR_CHAT_DESC"], 1)
			args.chat.args.enable = ACH:Toggle(L['Enable'], nil, 2, nil, nil, nil, function()
				return Config().chatfilter.enable
			end, function(_, value)
				Config().chatfilter.enable = value
				DB:RegisterFilters()
			end)
			args.chat.args.iconsize = ACH:Range(L['Icon Size'], nil, 3, { min = 8, max = 32, step = 1 }, nil, function()
				return Config().chatfilter.iconsize
			end, function(_, value)
				Config().chatfilter.iconsize = value
			end, function()
				return not Config().chatfilter.enable
			end)
		end
		groups[kind] = ACH:Group(L[names[kind]], nil, index, nil, nil, nil, nil, function()
			return not DB:IsBarSupported(kind) and not DB:IsChatSupported(kind)
		end)
		groups[kind].args = args
	end
	E.Options.args.snl.args.modules.args.databars = ACH:Group(L['DataBars'], nil, 1, 'tab', nil, nil, nil, function()
		for kind in pairs(names) do
			if DB:IsBarSupported(kind) or DB:IsChatSupported(kind) then return false end
		end
		return true
	end)
	E.Options.args.snl.args.modules.args.databars.args = groups
end
tinsert(SNL.Configs, configTable)
