local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

local function configTable()
	if not SNL.initialized then
		return
	end
	E.Options.args.snl.args.modules.args.chat.args.tabs = ACH:Group(L['Tabs'], nil, 40)
	E.Options.args.snl.args.modules.args.chat.args.tabs.args.native = ACH:Description(L['SNL_CHAT_NATIVE_TABS'], 1)
end

tinsert(SNL.Configs, configTable)
