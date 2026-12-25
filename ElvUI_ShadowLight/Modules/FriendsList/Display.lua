local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local FL, DTP = SNL.FriendsList, SNL.Datatexts
local Social = DTP.Social
local GetRealZoneText, GetZoneText = GetRealZoneText, GetZoneText
local UnitInRaid, UnitInParty = UnitInRaid, UnitInParty
local factionPath = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\Factions\Logos\]]
local factionStyles = { blizzard = true, ['releaf-flat'] = true, sltheme = true }
local separator = '  |cff818995·|r  '

local function Join(first, second)
	if not first or first == '' then return second end
	if not second or second == '' then return first end
	return first .. separator .. second
end

function FL:FactionIcon(style, faction, size)
	if not factionStyles[style] or not DTP:IsPublic(faction) then return end
	if faction == 1 then faction = 'Alliance' elseif faction == 0 then faction = 'Horde' end
	if faction ~= 'Alliance' and faction ~= 'Horde' and faction ~= 'Neutral' then return end
	return E:TextureString(factionPath .. style .. [[\]] .. faction .. '.tga', ':' .. size .. ':' .. size)
end

local function Status(account, game, friend)
	if friend then
		if not Social:True(friend.connected) then return 'offline' end
		return Social:True(friend.dnd) and 'busy' or Social:True(friend.afk) and 'away' or 'online'
	end
	if not game or not Social:True(game.isOnline) then return 'offline' end
	if Social:True(account.isDND) or Social:True(game.isGameBusy) then return 'busy' end
	return (Social:True(account.isAFK) or Social:True(game.isGameAFK)) and 'away' or 'online'
end

local function LastOnline(account, showTime)
	local last = showTime and account and Social:Number(account.lastOnlineTime)
	if last and last > 0 then
		if FriendsListUtil and FriendsListUtil.GetLastOnlineText then
			return FriendsListUtil.GetLastOnlineText(account)
		elseif FriendsFrame_GetLastOnline and time() - last < 360 * 86400 then
			return BNET_LAST_ONLINE_TIME:format(FriendsFrame_GetLastOnline(last))
		end
	end
	return FRIENDS_LIST_OFFLINE or L['Offline']
end

local function CharacterText(db, name, class, token, level, faction)
	local text = db.classColor and FL:CharacterLabel(name, class, token) or name
	if level and level > 0 then
		local color = db.levelColor and E:GetCreatureDifficultyColor(level)
		local value = color and E:RGBToHex(color.r, color.g, color.b) .. level .. '|r' or level
		text = value .. ' ' .. text
	end
	local icon = FL:FactionIcon(db.factionIcon, faction, db.name.fontSize)
	return icon and icon .. ' ' .. text or text
end

local function Highlight(db, target, zone)
	if db.highlightGroup and target then
		local raid = UnitInRaid(target)
		if Social:True(raid) or (Social:Number(raid) or 0) > 0 then return RAID or L['Raid'] end
		if Social:True(UnitInParty(target)) then return PARTY or L['Party'] end
	end
	if db.highlightZone and zone and (zone == Social:Identity(GetRealZoneText()) or zone == Social:Identity(GetZoneText())) then
		return L['SNL_FRIENDS_YOUR_ZONE']
	end
end

-- Format only live, public presence fields. Never use display names as action targets.
function FL:Describe(account, friend, compact)
	local db = E.db.snl.friendsList
	local game = account and account.gameAccountInfo
	if not DTP:IsPublic(game) then game = nil end
	local status = Status(account, game, friend)
	local online = status ~= 'offline'
	local code = online and game and Social:Identity(game.clientProgram)
	local wow = code == BNET_CLIENT_WOW
	local same = friend or (wow and self:SameClient(game))
	local contact = self:Contact(account, friend and friend.guid)
	local nickname = contact and contact.nickname
	local group = contact and contact.group
	local tag = account and Social:Identity(account.battleTag)
	local alias = tag and tag:match('^[^#]+')
	if account and not db.hideRealID and (not alias or db.nameMode ~= 'BATTLETAG_FIRST') then
		alias = self:AccountName(account) or alias
	end
	local identity = nickname or alias
	local character, class, token, level, faction, zone, realm, target
	if friend then
		character = Social:Identity(friend.name)
		if online and character then
			target = character
			level, class = Social:Number(friend.level), Social:Identity(friend.className)
			zone = Social:Identity(friend.area)
			faction = self:FriendFaction(target, Social:Identity(friend.guid), Social:Grouped(target))
		end
	elseif wow then
		character, realm = Social:Identity(game.characterName), Social:Identity(game.realmName)
		level, class = Social:Number(game.characterLevel), Social:Identity(game.className)
		token, faction = Social:Identity(game.classFilename), game.factionName
		zone = Social:Identity(game.areaName)
		if character then target = realm and character .. '-' .. realm or character end
	end

	local title = character
	if online and character then
		title = CharacterText(db, character, class, token, level, faction)
	end
	if identity and identity ~= character and (not title or db.nameMode ~= 'CHARACTER_ONLY') then
		local display = '|cff80cfff' .. identity .. '|r'
		title = db.nameMode == 'BATTLETAG_FIRST' and Join(display, title) or Join(title, display)
	end

	local info, highlight
	if not online then
		info = LastOnline(account, db.showLastOnline)
	elseif friend or wow then
		if same then highlight = Highlight(db, target, zone) end
		info = zone and db.zoneColor and Social:ZoneColor(faction) .. zone .. '|r' or zone
		if db.showRealm and realm and realm ~= E.myrealm then info = Join(info, realm) end
		if wow and db.showProject then info = Join(self:GameLabel(code, game), info) end
	else
		info = Join(self:GameLabel(code, game), Social:Text(game.richPresence))
	end

	local note
	if db.notes ~= 'HIDDEN' then
		local text = friend and Social:Text(friend.notes) or account and Social:Text(account.note)
		if text and text ~= '' then
			local c = db.noteColor
			note = E:RGBToHex(c.r, c.g, c.b) .. text .. '|r'
		end
	end
	local extra = group and '|cff80cfff' .. group .. '|r'
	if highlight then info = Join('|cff74e39b' .. highlight .. '|r', info) end
	if compact then
		info, extra = Join(extra, info), nil
		if db.notes == 'INLINE' then info = Join(info, note) end
	elseif db.notes == 'INLINE' then
		extra = Join(extra, note)
	end
	return title or 'Battle.net', info or '', extra, status, note, group
end
