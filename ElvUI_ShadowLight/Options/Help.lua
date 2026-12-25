local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

-- GLOBALS: unpack, select, tinsert

--* Leave here as there is no need for translation
L['ELVUI_SLE_DONORS'] = [[Anthony Ross
Bogdan Vozniuk
Christopher Yallalee
Chun Kim
Cyntia McCarthy
Jason Grier
Jeremy G.
Joe Quarles
Jonathan Sweet
Katherine Clarkson
Marguerite F
Nicholas Caldecutt
Richard Gardner
Tony Ellis
Justin]]

L['ELVUI_SLE_PATRONS'] = [[Ali A
Andre E.
Chris X.
Jeremy G.
Mark K.
Peter aka Pete
Sean G.
Syed
TherapyWOW
Thurin]]

L['ELVUI_SLE_CODERS'] = [[Elv
Tukz
Affinitii
Arstraea
Azilroka
Benik, The Slacker
Blazeflack
Boradan
Camealion
Eltreum
Merathilis, The Confused
Nihilistzsche
Nils Ruesch
Omega1970
Pvtschlag
Releaf
Roxanne
Shenzo
Simpy, The Heretic
Sinaris
Swordyy]]

L['ELVUI_SLE_DARTH_SAVIORS'] = [[Alenka B.
Alexander H.
Alexander P.
Alexander S.
Allen G.
Andrew R.
Andrew W.
Angela N.
Annastacia Mrani A.
Daniel B
Daniel N.
Daniel V.
Eveline E.
Frank R.
Geir Olav U.
Henry N.
Jackie C.
Jakub M.
Jee Hun P.
Jesse S.
Jhon Delgado C.
Juergen B.
Kasper B.
Kathrine C.
Kenneth H.
Kevin G.
Kimberly S.
Kristófer H.
Kylie E.
Leon D.
Lucas Nascimento B.
Maarten M.
Mario S.
Mark L.
Martin P.
Mathis L.
Natasha F.
Nikita K.
No Bogey Disc Golf LLC
Patric K.
Patrick M.
Patrizia R.
psyjer69
Ricardo Pedraza G.
Richard A.
Rogier B.
Ruben A.
Steffen N.
Thomas K.
Tiit T.
Todd H.
Wesley C.]]

local function configTable()
	if not SNL.initialized then
		return
	end

	local function CreateQuestion(i, text)
		local question = ACH:Group('', nil, i)
		question.inline = true
		question.args.q = ACH:Description(text, 1, 'medium')
		return question
	end

	local options = ACH:Group(L['About/Help'] .. [[ |TInterface\MINIMAP\TRACKING\OBJECTICONS:14:14:0:0:256:64:60:90:32:64|t]], nil, 90, 'tab')
	E.Options.args.snl.args.help = options
	local args = options.args
	args.header = ACH:Header(L['About/Help'], 1)
	args.about = ACH:Group(L['About'], nil, 2)
	args.about.args.content = ACH:Description('\n' .. L['SNL_HELP_SCOPE'], 2, 'medium')
	args.faq = ACH:Group('FAQ', nil, 5)
	args.faq.args.settings = CreateQuestion(1, L['SNL_HELP_SETTINGS'])
	args.faq.args.clients = CreateQuestion(2, L['SNL_HELP_CLIENTS'])
	args.faq.args.reporting = CreateQuestion(3, L['SNL_HELP_REPORT'])
	args.faq.args.presets = CreateQuestion(4, L['SNL_HELP_PRESETS'])
	args.faq.args.providers = CreateQuestion(5, L['SNL_HELP_PROVIDERS'])
	args.links = ACH:Group(L['Links'] .. [[ |TInterface\MINIMAP\TRACKING\FlightMaster:16:16|t]], nil, 10)
	args.links.args.desc = ACH:Description(L['LINK_DESC'], 1, 'medium')
	args.links.args.tukuilink = ACH:Input('Wago Addons', nil, 2, nil, 'full', function()
		return 'https://addons.wago.io/addons/shadow-and-light'
	end)
	args.links.args.curselink = ACH:Input('Curseforge.com', nil, 3, nil, 'full', function()
		return 'https://www.curseforge.com/wow/addons/elvui-shadow-light'
	end)
	args.links.args.githublink = ACH:Input(L['SNL_HELP_SOURCE'], nil, 4, nil, 'full', function()
		return 'https://github.com/Shadow-and-Light/shadow-and-light'
	end)
	args.links.args.discord = ACH:Input(L['Discord'], nil, 5, nil, 'full', function()
		return 'https://discord.gg/zspjRWp'
	end)
	args.patrons = ACH:Group(L['Patrons'] .. [[ |TInterface\BUTTONS\UI-GroupLoot-Coin-Up:16:16|t]], nil, 100)
	args.patrons.args.header = ACH:Header(L['Patreons'], 1)
	args.patrons.args.patrons = ACH:Group(L['Patrons'], nil, 2)
	args.patrons.args.patrons.inline = true
	args.patrons.args.patrons.args.desc = ACH:Description(L['ELVUI_SLE_PATREON_TITLE'] .. '\n\n', 1)
	args.patrons.args.patrons.args.list = ACH:Description(L['ELVUI_SLE_PATRONS'], 2, nil, nil, nil, nil, nil, 'half')
	args.patrons.args.donors = ACH:Group(L['Donors'], nil, 3)
	args.patrons.args.donors.inline = true
	args.patrons.args.donors.args.desc = ACH:Description(L['ELVUI_SLE_DONORS_TITLE'] .. '\n\n', 1)
	args.patrons.args.donors.args.list = ACH:Description(L['ELVUI_SLE_DONORS'], 2, nil, nil, nil, nil, nil, 'half')
	args.credits =
		ACH:Group(L['Credits'] .. [[ |TInterface\AddOns\ElvUI_ShadowLight\Media\Textures\Chat\Test:14:14|t]], nil, 400)
	args.credits.args.header = ACH:Header(L['Credits'], 1)
	args.credits.args.desc = ACH:Description(L['ELVUI_SLE_CREDITS'] .. '\n\n', 2)
	args.credits.args.coding = ACH:Group(L['Submodules and Coding:'], nil, 3)
	args.credits.args.coding.inline = true
	args.credits.args.coding.args.list = ACH:Description(L['ELVUI_SLE_CODERS'], 1)
	args.credits.args.misc = ACH:Group(L['Other Support:'], nil, 4)
	args.credits.args.misc.inline = true
	args.credits.args.misc.args.list = ACH:Description(L['ELVUI_SLE_MISC'], 2)
	args.DarthThanks = ACH:Group(L["Darth's Thanks"], nil, 401)
	args.DarthThanks.args.list = ACH:Group('', nil, 2)
	args.DarthThanks.args.list.inline = true
	args.DarthThanks.args.list.args.desc = ACH:Description(L['ELVUI_SLE_DARTH_SAVIORS_DESC'] .. '\n\n', 1)
	args.DarthThanks.args.list.args.list = ACH:Description(L['ELVUI_SLE_DARTH_SAVIORS'], 2, nil, nil, nil, nil, nil, 'full')
end

tinsert(SNL.Configs, configTable)
