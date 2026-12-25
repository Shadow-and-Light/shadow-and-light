local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local Q = SNL.Quests
local function configTable()
	if not SNL.initialized then
		return
	end
	local ACH = E.Libs.ACH
	E.Options.args.snl.args.modules.args.quests = ACH:Group(_G.QUESTS_LABEL or L['Quests'], nil, 1, nil, nil, nil, nil, function() return not Q:IsSupported() end)
	local args = E.Options.args.snl.args.modules.args.quests.args
	args.rewardHint = ACH:Toggle(L['SNL_QUEST_VALUE_HINT'], L['SNL_QUEST_VALUE_HINT_DESC'], 1, nil, nil, nil, function()
		return E.db.snl.quests.rewardHint
	end, function(_, value)
		E.db.snl.quests.rewardHint = value
		Q:ForUpdateAll()
	end)
end
tinsert(SNL.Configs, configTable)
