local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local PvP = SNL.PVP

local function Supported(feature)
	return PvP:GetCapabilities()[feature]
end
local function configTable()
	if not SNL.initialized then return end
	local options = ACH:Group(_G.PVP, nil, 1, nil, function(info)
		return E.db.snl.pvp[info[#info]]
	end, function(info, value)
		E.db.snl.pvp[info[#info]] = value
		PvP:ForUpdateAll()
	end, nil, function()
		local caps = PvP:GetCapabilities()
		return not caps.autorelease and not caps.regular and not caps.pet
	end)
	E.Options.args.snl.args.modules.args.pvp = options
	local args = options.args
	args.desc = ACH:Description(L['Functions dedicated to player versus player modes.'], 1)
	local release = ACH:Group(L['PvP Auto Release'], nil, 2, nil, nil, nil, nil, function() return not Supported('autorelease') end)
	release.inline = true
	args.autorelease = release
	release.args.enable = ACH:Toggle(L['Enable'], L['Automatically release body when killed inside a battleground.'], 1, nil, nil, nil, function()
		return E.db.snl.pvp.autorelease
	end, function(_, value)
		E.db.snl.pvp.autorelease = value
		PvP:ForUpdateAll()
	end)
	release.args.rebirth = ACH:Toggle(L['Check for rebirth mechanics'], L['Do not release if reincarnation or soulstone is up.'], 2, nil, nil, nil, nil, nil,
		function() return not E.db.snl.pvp.autorelease end,
		function() return not Supported('rebirth') end)
	local duels = ACH:Group(_G.DUEL, nil, 3, nil, function(info)
		return E.db.snl.pvp.duels[info[#info]]
	end, function(info, value)
		E.db.snl.pvp.duels[info[#info]] = value
		PvP:ForUpdateAll()
	end, nil, function() return not Supported('regular') and not Supported('pet') end)
	duels.inline = true
	args.duels = duels
	duels.args.regular = ACH:Toggle(_G.PVP, L['Automatically cancel PvP duel requests.'], 1, nil, nil, nil, nil, nil, nil, function() return not Supported('regular') end)
	duels.args.pet = ACH:Toggle(_G.PET_BATTLE_PVP_DUEL or L['Pet Battle'], L['Automatically cancel pet battles duel requests.'], 2, nil, nil, nil, nil, nil, nil, function() return not Supported('pet') end)
	duels.args.announce = ACH:Toggle(L['Announce'], L['Announce in chat if duel was rejected.'], 3, nil, nil, nil, nil, nil, function()
		local db, caps = E.db.snl.pvp.duels, PvP:GetCapabilities()
		return not (db.regular and caps.regular or db.pet and caps.pet)
	end)
end

table.insert(SNL.Configs, configTable)
