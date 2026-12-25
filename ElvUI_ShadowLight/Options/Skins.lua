local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

local function MerchantDisabled()
	return not E.db.snl.skins.merchant.enable
end

local function configTable()
	if not SNL.initialized then
		return
	end

	local options = ACH:Group(L['Skins'], nil, 30, 'tab')
	E.Options.args.snl.args.skins = options
	local args = options.args
	args.desc = ACH:Description(L['SLE_SKINS_DESC'], 2)
	args.GoToSkins = ACH:Execute(L['ElvUI Skins'], nil, 2, function()
		local dialog = E.Libs and E.Libs['AceConfigDialog']
		if dialog and type(dialog.SelectGroup) == 'function' then
			dialog:SelectGroup('ElvUI', 'skins')
		end
	end)
	args.merchant = ACH:Group(L['Merchant Frame'], nil, 20, nil, function(info)
		return E.db.snl.skins.merchant[info[#info]]
	end, function(info, value)
		E.db.snl.skins.merchant[info[#info]] = value
		SNL.MerchantCompanion:ForUpdateAll()
	end)
	args.merchant.args.desc = ACH:Description(L['SNL_MERCHANT_DESC'], 1)
	args.merchant.args.enable = ACH:Toggle(L['Enable'], nil, 2)
	args.merchant.args.rows = ACH:Range(L['SNL_MERCHANT_ROWS'], nil, 3, { min = 4, max = 12, step = 1 }, nil, nil, nil, MerchantDisabled)
	args.merchant.args.width = ACH:Range(L['Width'], nil, 4, { min = 320, max = 600, step = 1 }, nil, nil, nil, MerchantDisabled)
	args.merchant.args.fontInfo = ACH:Description(L['SNL_MERCHANT_FONTS_DESC'], 5)
	args.merchant.args.listFonts = ACH:Group(L['List Style Fonts'], nil, 6, nil, function(info)
		return E.db.snl.skins.merchant.list[info[#info]]
	end, function(info, value)
		E.db.snl.skins.merchant.list[info[#info]] = value
		SNL.MerchantCompanion:ForUpdateAll()
	end)
	args.merchant.args.listFonts.inline = true
	args.merchant.args.listFonts.args.nameFont = ACH:SharedMediaFont(L['Item Name Font'], nil, 1)
	args.merchant.args.listFonts.args.nameSize = ACH:Range(L['Item Name Size'], nil, 2, { min = 8, max = 24, step = 1 })
	args.merchant.args.listFonts.args.nameOutline = ACH:FontFlags(L['Item Name Outline'], L['Set the font outline.'], 3)
	args.merchant.args.listFonts.args.subFont = ACH:SharedMediaFont(L['Item Info Font'], nil, 4)
	args.merchant.args.listFonts.args.subSize = ACH:Range(L['Item Info Size'], nil, 5, { min = 8, max = 24, step = 1 })
	args.merchant.args.listFonts.args.subOutline = ACH:FontFlags(L['Item Info Outline'], L['Set the font outline.'], 6)
	args.merchant.args.listFonts.disabled = MerchantDisabled
	args.merchant.hidden = function()
		return not SNL.MerchantCompanion or not SNL.MerchantCompanion:IsSupported()
	end

	if SNL.PetBattleLayout then
		args.petbattles = ACH:Group(L['Pet Battles skinning'], nil, 30)
		args.petbattles.hidden = function()
			return not SNL.PetBattleLayout:IsSupported()
		end
		args.petbattles.args.enable = ACH:Toggle(L['Enable'], L['SNL_PETBATTLE_LAYOUT_DESC'], 1, nil, nil, nil, function()
			return E.db.snl.skins.petbattles.enable
		end, function(_, value)
			E.db.snl.skins.petbattles.enable = value
			SNL.PetBattleLayout:ForUpdateAll()
		end)
	end

	if SNL.TalkingHead then
		args.blizzardframes = ACH:Group('Blizzard', nil, 40)
		local talkingHead = ACH:Group(L['Talking Head'], nil, 1)
		args.blizzardframes.args.talkinghead = talkingHead
		talkingHead.args.hide = ACH:Toggle(HIDE, L['Hide the talking head frame at the top center of the screen.'], 1, nil, nil, nil, function()
			return E.db.snl.skins.talkinghead.hide
		end, function(_, value)
			E.db.snl.skins.talkinghead.hide = value
			SNL.TalkingHead:ForUpdateAll()
		end)
	end

	args.QuestGuru = ACH:Group('QuestGuru', nil, 50, nil, nil, nil, nil, function()
		local q = SNL.QuestGuruAccent
		return not (q and (q:IsAddonLoaded() or E.db.snl.skins.questguru.enable))
	end)
	args.QuestGuru.args.desc = ACH:Description(L['SNL_QUESTGURU_DESC'], 1)
	args.QuestGuru.args.enable = ACH:Toggle(L['Enable'], nil, 2, nil, nil, nil, function()
		return E.db.snl.skins.questguru.enable
	end, function(_, value)
		E.db.snl.skins.questguru.enable = value
		local q = SNL.QuestGuruAccent
		if q then
			q:ForUpdateAll()
		end
	end)
	args.QuestGuru.args.status = ACH:Description(function()
		local q = SNL.QuestGuruAccent
		local status = q and q:Status() or 'unavailable'
		if status == 'pending-combat' then
			return L['SNL_QUESTGURU_COMBAT']
		end
		if status == 'waiting' then
			return L['SNL_QUESTGURU_WAITING']
		end
		if status == 'unavailable' then
			return L['SNL_QUESTGURU_UNAVAILABLE']
		end
		return ''
	end, 3)
end

tinsert(SNL.Configs, configTable)
