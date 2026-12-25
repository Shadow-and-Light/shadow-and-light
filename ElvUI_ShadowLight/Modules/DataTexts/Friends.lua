local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local FL, DTP = SNL.FriendsList, SNL.Datatexts
local Social = DTP.Social
local Friends = { kind = 'friends', name = 'S&L Friends', collapsed = {}, expanded = {}, sorts = {} }

local level = { field = 'level', label = L['Level'], sort = 'sortLevel', width = 48 }
local name = { field = 'display', label = _G.NAME or L['Name'], sort = 'sortName', width = 142 }
local account = { field = 'account', label = _G.BATTLENET_FRIEND or 'Battle.net', sort = 'sortAccount', width = 140 }
local zone = { field = 'location', label = _G.ZONE or L['Zone'], sort = 'sortZone', width = 140, align = 'CENTER' }
local activity = { field = 'location', label = L['SNL_FRIENDS_GAME_ZONE'], sort = 'sortZone', width = 220, align = 'CENTER' }
local realm = { field = 'realm', label = _G.REALM or L['Realm'], sort = 'realm', width = 110, align = 'CENTER' }
local note = { field = 'note', label = _G.NOTE or L['Note'], sort = 'note', width = 150 }

Friends.layouts = {
	wow = { level, name, account, zone, realm, note },
	wowNoRealm = { level, name, account, zone, note },
	mixed = { level, name, account, activity, realm, note },
	mixedNoRealm = { level, name, account, activity, note },
	games = { name, account, activity, note },
	app = {
		{ field = 'display', label = name.label, sort = name.sort, width = 200 },
		{ field = 'account', label = account.label, sort = account.sort, width = 200 },
		{ field = 'note', label = note.label, sort = note.sort, width = 324 },
	},
	character = {
		level, name,
		{ field = 'location', label = zone.label, sort = zone.sort, width = 250, align = 'CENTER' },
		{ field = 'note', label = note.label, sort = note.sort, width = 274 },
	},
	broadcast = { { field = 'display', width = 730 } },
}

local function Count(value)
	local n = Social:Number(value)
	return n and n <= 2000 and n or nil
end

local function Status(afk, dnd)
	return Social:True(dnd) and 'DND' or Social:True(afk) and 'AFK' or ''
end

local function Hidden(c, s)
	return s == 'AFK' and c.hideAFK or s == 'DND' and c.hideDND
end

local function Games(a, i)
	local n = C_BattleNet.GetFriendNumGameAccounts and Count(C_BattleNet.GetFriendNumGameAccounts(i))
	local rows, complete = {}, true
	if n and C_BattleNet.GetFriendGameAccountInfo then
		complete = n <= 20
		for j = 1, math.min(n, 20) do
			local g = C_BattleNet.GetFriendGameAccountInfo(i, j)
			if DTP:IsPublic(g) and g then
				rows[#rows + 1] = { game = g, index = j }
			else
				complete = false
			end
		end
	elseif DTP:IsPublic(a.gameAccountInfo) and a.gameAccountInfo then
		rows[1] = { game = a.gameAccountInfo }
	else
		complete = false
	end
	return rows, complete
end

local function Program(g)
	local code = Social:Identity(g.clientProgram)
	if code then
		local names = E.DataTexts.clientFullName
		Social.clients[code] = Social.clients[code] or Social:Text(names and names[code]) or Social:Text(code)
	end
	return code
end

local function ClientHidden(c, g, code)
	if not code then
		return false
	end
	if code == BNET_CLIENT_WOW then
		local project = Social:Number(g.wowProjectID)
		if project and project ~= WOW_PROJECT_MAINLINE then
			return c.hideWoWClassic
		end
	end
	return c['hide' .. code]
end

-- Keep separate game sessions (including multiboxing). Desktop and mobile
-- are fallbacks only when no visible game remains after filtering.
local function Presences(accountInfo, index, config)
	local games, complete = Games(accountInfo, index)
	local active, desktop, mobile, preferred = {}
	local online = false
	for _, entry in ipairs(games) do
		local game = entry.game
		local code = Program(game)
		if not DTP:IsPublic(game.isOnline) then
			complete = false
		elseif game.isOnline then
			online = true
			local status = Status(Social:True(game.isGameAFK) or accountInfo.isAFK, Social:True(game.isGameBusy) or accountInfo.isDND)
			if not Hidden(config, status) and not ClientHidden(config, game, code) then
				entry.code, entry.status = code, status
				if code == 'BSAp' then
					mobile = mobile or entry
				elseif code == 'App' then
					desktop = desktop or entry
				else
					active[#active + 1] = entry
					if code == BNET_CLIENT_WOW and FL:SameClient(game) then preferred = preferred or entry end
				end
			end
		end
	end
	if #active == 0 then
		active[1] = desktop or mobile
	elseif config.onePerAccount then
		active = { preferred or active[1] }
	end
	return active, online, complete
end

local function SectionRows(sections, label)
	local rows = sections[label]
	if not rows then
		rows = {}
		sections[label] = rows
	end
	return rows
end

function Friends:AddSection(r, label, rows, layout, key)
	key = key or label
	if #rows == 0 or not Social:Section(r, self, label, #rows, key) then return end
	if rows.showGame and not rows.wow and not rows.hasCharacter then
		layout = 'games'
	elseif rows.showGame then
		layout = rows.hasRealm and 'mixed' or 'mixedNoRealm'
	elseif rows.wow then
		layout = rows.hasRealm and 'wow' or 'wowNoRealm'
	end

	local sort = self.sorts[key] or { key = 'sortName' }
	table.sort(rows, function(a, b)
		local av, bv = a[sort.key] or '', b[sort.key] or ''
		if av == bv then av, bv = a.sortName, b.sortName end
		if av == bv then av, bv = a.action.index, b.action.index end
		if av == bv then av, bv = a.action.gameIndex or 0, b.action.gameIndex or 0 end
		if sort.descending then return av > bv end
		return av < bv
	end)

	r.rows[#r.rows + 1] = { columns = true, layout = layout, section = key, sortKey = sort.key, descending = sort.descending }
	for _, row in ipairs(rows) do
		row.layout = layout
		r.rows[#r.rows + 1] = row
		if row.broadcast and row.broadcast ~= '' and self.expanded[row.action.accountID] then
			r.rows[#r.rows + 1] = { layout = 'broadcast', display = '|cffaaaaaa' .. row.broadcast .. '|r', action = row.action }
		end
	end
end

function Friends:AddSections(r, sections, custom)
	local labels = {}
	for label in pairs(sections) do labels[#labels + 1] = label end
	table.sort(labels)
	for _, label in ipairs(labels) do
		self:AddSection(r, label, sections[label], custom and 'character' or 'app', custom and 'group:' .. label or label)
	end
end

function Friends:Read(countsOnly)
	local c = E.db.snl.dt.friends
	local r = { title = Social:Text(_G.FRIENDS) or L['Friends'], rows = {}, online = 0 }
	local wt = C_FriendList and C_FriendList.GetNumFriends and Count(C_FriendList.GetNumFriends())
	local bt, bnOnline
	if BNGetNumFriends then
		bt, bnOnline = BNGetNumFriends()
		bt, bnOnline = Count(bt), Count(bnOnline)
	end
	r.total = wt and bt and wt + bt or nil
	r.partial = wt == nil or bt == nil
	if countsOnly and r.total and bnOnline and C_FriendList.GetNumOnlineFriends then
		local wowOnline = Count(C_FriendList.GetNumOnlineFriends())
		if wowOnline then
			r.online = wowOnline + bnOnline
			return r
		end
	end

	local grouped, favorites, groups, battle, wow = {}, {}, {}, {}, {}

	for i = 1, wt or 0 do
		local f = FL:WoWFriend(i)
		if not f or not DTP:IsPublic(f.connected) then
			r.partial = true
		elseif f.connected then
			r.online = r.online + 1
			local character, status = Social:Identity(f.name), Status(f.afk, f.dnd)
			if character and not Hidden(c, status) and not c.hideWoW then
				local lvl = Social:Number(f.level)
				local guid, inGroup = Social:Identity(f.guid), Social:Grouped(character)
				local contact = FL:Contact(nil, guid)
				local nickname = c.nicknames and contact and contact.nickname
				local group = c.groups and contact and contact.group
				local rows = inGroup and grouped or group and SectionRows(groups, group) or wow
				rows.hasCharacter = true
				local display = nickname or character
				rows[#rows + 1] = {
					level = lvl and tostring(lvl), sortLevel = lvl or -1,
					display = FL:CharacterLabel(display, Social:Identity(f.className)), status = status,
					location = Social:Text(f.area), note = not c.hideNotes and Social:Text(f.notes) or nil,
					zoneColor = not countsOnly and Social:ZoneColor(FL:FriendFaction(character, guid, inGroup)),
					sortName = display, sortZone = Social:Identity(f.area),
					action = { source = 'wow', lookup = true, index = i, name = character, guid = guid },
				}
			end
		end
	end

	for i = 1, bt or 0 do
		local a = FL:Account(i)
		if not a then
			r.partial = true
		else
			local entries, online, complete = Presences(a, i, c)
			if online then r.online = r.online + 1 end
			if not complete then r.partial = true end

			local id, alias = Social:Number(a.bnetAccountID), FL:AccountName(a)
			if id and alias then
				local tag = Social:Identity(a.battleTag)
				local contact = FL:Contact(a)
				local nickname = c.nicknames and contact and contact.nickname
				local group = c.groups and contact and contact.group
				local favorite = c.favorites and Social:True(a.isFavorite)
				local tagName = tag and tag:match('^[^#]+')
				local accountSort = nickname or (alias:match('^|K') and string.format('%05d', i) or alias)
				for _, entry in ipairs(entries) do
					local g, code, status = entry.game, entry.code, entry.status
					local char, server = Social:Identity(g.characterName), Social:Identity(g.realmName)
					local target = char and (server and char .. '-' .. server or char)
					local lvl = Social:Number(g.characterLevel)
					local label = FL:GameLabel(code, g)
					-- Place each session once. Grouped players stay easy to find even when favorited.
					local same = code == BNET_CLIENT_WOW and FL:SameClient(g)
					local location = Social:Text(g.areaName)
					local rows
					if same and target and Social:Grouped(target) then
						rows = grouped
					elseif favorite or group then
						rows = favorite and favorites or SectionRows(groups, group)
						rows.showGame = true
						location = location and location ~= '' and label .. ' · ' .. location or label
					else
						rows = SectionRows(battle, label)
					end
					local display, sortName
					local shown = c.hideRealID and nickname or char
					if code == BNET_CLIENT_WOW and char then
						sortName = shown
						display = FL:CharacterLabel(shown, Social:Identity(g.className), Social:Identity(g.classFilename))
					else
						shown = shown or tagName or (c.hideRealID and 'Battle.net')
						sortName = shown or accountSort
						display = '|cffffcc00' .. (shown or alias) .. '|r'
					end
					rows[#rows + 1] = {
						display = display, status = status, account = nickname or alias, broadcast = Social:Text(a.customMessage),
						level = lvl and tostring(lvl), sortLevel = lvl or -1,
						location = location, zoneColor = code == BNET_CLIENT_WOW and Social:ZoneColor(g.factionName), realm = server,
						note = not c.hideNotes and Social:Text(a.note) or nil,
						sortName = sortName, sortZone = location, sortAccount = accountSort,
						action = {
							source = 'bnet', lookup = same and target ~= nil,
							index = i, gameIndex = entry.index, accountID = id, alias = alias,
							gameID = Social:Number(g.gameAccountID), guid = Social:Identity(g.playerGuid), targetName = target,
						},
					}
					if code == BNET_CLIENT_WOW then rows.wow = true end
					if server then rows.hasRealm = true end
				end
			end
		end
	end

	self:AddSection(r, L['SNL_SOCIAL_GROUPED'], grouped, 'character')
	self:AddSection(r, L['SNL_FRIENDS_FAVORITES'], favorites, 'games', 'favorites')
	self:AddSections(r, groups, true)
	self:AddSections(r, battle)
	self:AddSection(r, r.title, wow, 'character')
	if #r.rows == 0 then
		r.rows[1] = { title = r.partial and L['SNL_SOCIAL_LOADING'] or L['SNL_SOCIAL_EMPTY'] }
	end
	return r
end

function Friends:EditNote(t, note)
	E.PopupDialogs.SNL_FRIEND_NOTE = E.PopupDialogs.SNL_FRIEND_NOTE or {
		text = L['SNL_SOCIAL_EDIT_NOTE'], button1 = _G.ACCEPT, button2 = _G.CANCEL,
		hasEditBox = true, timeout = 0, whileDead = true, hideOnEscape = true,
		OnShow = function(popup, data)
			popup.editBox:SetText(data.note or '')
			popup.editBox:HighlightText()
		end,
		OnAccept = function(popup, data)
			Friends:Action(data.target, false, 'saveNote', popup.editBox:GetText())
			Social:Refresh('friends')
		end,
	}
	E:StaticPopup_Show('SNL_FRIEND_NOTE', nil, nil, { target = t, note = note })
	return true
end

function Friends:Action(t, invite, operation, value)
	if (operation == 'note' or operation == 'saveNote') and E.db.snl.dt.friends.hideNotes then return false end
	if t.source == 'wow' then
		local f = FL:WoWFriend(t.index)
		if not f or not Social:True(f.connected) or Social:Identity(f.name) ~= t.name or Social:Identity(f.guid) ~= t.guid then
			return false
		end
		if operation == 'lookup' then
			if not _G.SetItemRef then return false end
			_G.SetItemRef('player:' .. t.name, '|Hplayer:' .. t.name .. '|h[' .. t.name .. ']|h', 'LeftButton')
			return true
		elseif operation == 'note' or operation == 'saveNote' then
			local set = _G.C_FriendList and _G.C_FriendList.SetFriendNotes or _G.SetFriendNotes
			if not set then return false end
			if operation == 'note' then return self:EditNote(t, DTP:IsPublic(f.notes) and type(f.notes) == 'string' and f.notes or '') end
			set(t.name, value)
			return true
		end
		if invite then
			return Social:Invite(t.name, t.guid)
		end
		return Social:Whisper(t.name)
	end
	local a = FL:Account(t.index)
	if not a or Social:Number(a.bnetAccountID) ~= t.accountID or FL:AccountName(a) ~= t.alias then
		return false
	end
	local g
	for _, entry in ipairs(Games(a, t.index)) do
		if entry.index == t.gameIndex and Social:Number(entry.game.gameAccountID) == t.gameID then
			g = entry.game
			break
		end
	end
	if not g or not Social:True(g.isOnline) or Social:Identity(g.playerGuid) ~= t.guid then
		return false
	end
	local char, realm = Social:Identity(g.characterName), Social:Identity(g.realmName)
	local currentTarget = char and (realm and char .. '-' .. realm or char)
	if (invite or operation == 'lookup') and currentTarget ~= t.targetName then return false end
	if operation == 'lookup' then
		if not _G.SetItemRef or Program(g) ~= BNET_CLIENT_WOW or not FL:SameClient(g) or not t.targetName then return false end
		_G.SetItemRef('player:' .. t.targetName, '|Hplayer:' .. t.targetName .. '|h[' .. t.targetName .. ']|h', 'LeftButton')
		return true
	elseif operation == 'note' or operation == 'saveNote' then
		if not _G.BNSetFriendNote then return false end
		if operation == 'note' then return self:EditNote(t, DTP:IsPublic(a.note) and type(a.note) == 'string' and a.note or '') end
		_G.BNSetFriendNote(t.accountID, value)
		return true
	elseif operation == 'broadcast' then
		local message = Social:Text(a.customMessage)
		if not message or message == '' then return false end
		self.expanded[t.accountID] = not self.expanded[t.accountID]
		return true
	end
	if invite then
		if not t.gameID or not t.targetName or Program(g) ~= BNET_CLIENT_WOW or not FL:SameClient(g) then
			return false
		end
		return Social:Invite(t.targetName, t.guid, t.gameID)
	end
	return Social:Whisper(t.alias, true)
end

function Friends:Update(panel)
	local r, c = self:Read(Social.owner ~= panel), E.db.snl.dt.friends
	local count = (r.partial and '?' or tostring(r.online)) .. (c.totals and '/' .. tostring(r.total or '?') or '')
	local prefix = DTP:LabelPrefix(c, r.title, '|TInterface\\Icons\\Achievement_Reputation_01:12|t')
	panel.text:SetText(prefix .. (panel.snlSocialColor or E.media.hexvaluecolor) .. count .. '|r')
	if Social.owner == panel then
		Social:Show(panel, self, r)
	end
end

function Friends:OpenNative()
	if type(_G.ToggleFriendsFrame) == 'function' then
		_G.ToggleFriendsFrame()
	end
end

Social:Register(Friends, {
	'BN_FRIEND_ACCOUNT_ONLINE', 'BN_FRIEND_ACCOUNT_OFFLINE', 'BN_FRIEND_INFO_CHANGED',
	'BN_FRIEND_LIST_SIZE_CHANGED', 'FRIENDLIST_UPDATE', 'GROUP_ROSTER_UPDATE', 'PLAYER_REGEN_DISABLED',
})
