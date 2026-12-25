local SNL, _, E = unpack(ElvUI_ShadowLight)
local FL, DTP = SNL.FriendsList, SNL.Datatexts
local Social = DTP.Social
local GetGameAccountInfoByGUID = C_BattleNet and C_BattleNet.GetGameAccountInfoByGUID

-- Battle.net can report projects whose constants aren't loaded on this client.
local wowProjects = {
	[WOW_PROJECT_MAINLINE or 1] = 'WoW: Retail',
	[WOW_PROJECT_CLASSIC or 2] = 'WoW: Classic Era',
	[WOW_PROJECT_WOWLABS or 3] = 'WoW: Plunderstorm',
	[WOW_PROJECT_BURNING_CRUSADE_CLASSIC or 5] = 'WoW: TBC',
	[WOW_PROJECT_WRATH_CLASSIC or 11] = 'WoW: Wrath',
	[WOW_PROJECT_CATACLYSM_CLASSIC or 14] = 'WoW: Cata',
	[WOW_PROJECT_CAMELOT or 18] = 'WoW: Forever',
	[WOW_PROJECT_MISTS_CLASSIC or 19] = 'WoW: Mists',
}

function FL:GameLabel(code, game)
	if code == BNET_CLIENT_WOW then
		return wowProjects[Social:Number(game.wowProjectID)] or 'WoW'
	end
	return Social.clients[code] or 'Battle.net'
end

function FL:SameClient(game)
	return Social:Number(game.wowProjectID) == WOW_PROJECT_ID and DTP:IsPublic(game.isInCurrentRegion) and game.isInCurrentRegion ~= false
end

function FL:CharacterLabel(name, class, classFile)
	local text = Social:Text(name) or ''
	local token = classFile or (class and E:UnlocalizedClassName(class))
	local color = token and E:ClassColor(token)
	return color and color:WrapTextInColorCode(text) or text
end

function FL:WoWFriend(index)
	local info = C_FriendList and C_FriendList.GetFriendInfoByIndex and C_FriendList.GetFriendInfoByIndex(index)
	return DTP:IsPublic(info) and info
end

-- The character friends list has a GUID but no faction. Resolve only the exact character.
function FL:FriendFaction(name, guid, grouped)
	if not E.Retail or not guid then return end
	if grouped and Social:Identity(UnitGUID(name)) == guid then
		return UnitFactionGroup(name)
	end
	local game = GetGameAccountInfoByGUID and GetGameAccountInfoByGUID(guid)
	if DTP:IsPublic(game) and game and Social:Identity(game.playerGuid) == guid then
		return game.factionName
	end
end

function FL:Account(index)
	local info = C_BattleNet and C_BattleNet.GetFriendAccountInfo and C_BattleNet.GetFriendAccountInfo(index)
	return DTP:IsPublic(info) and info
end

-- Keep Blizzard's protected name markup intact for display and native whispers.
function FL:AccountName(account)
	local name = account.accountName
	if DTP:IsPublic(name) and type(name) == 'string' and #name <= 256 and name:match('^|K[^|%z\1-\31\127]+|k$') then
		return name
	end
	return Social:Identity(name)
end

-- Account IDs change at login. Only save a full BattleTag or a character friend's GUID.
function FL:ContactKey(account, guid)
	if account then
		local tag = Social:Identity(account.battleTag)
		if tag and tag:match('^[^# ]+#%d+$') then return tag end
	elseif Social:Identity(guid) and guid:match('^Player%-') then
		return WOW_PROJECT_ID .. ':' .. guid
	end
end

function FL:Contact(account, guid)
	local key = self:ContactKey(account, guid)
	return key and E.global.snl.friendsList.contacts[key]
end
