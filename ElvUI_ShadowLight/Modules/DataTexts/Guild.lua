local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local DTP = SNL.Datatexts
local Social = DTP.Social
local Guild = { kind = 'guild', name = 'S&L Guild', collapsed = {}, sorts = {} }

local level = { field = 'level', label = _G.LEVEL or L['Level'], sort = 'LEVEL', width = 48 }
local name = { field = 'display', label = _G.NAME or L['Name'], sort = 'TOONNAME', width = 160 }
local rank = { field = 'rank', label = _G.RANK or L['Rank'], sort = 'RANKINDEX', width = 110 }
local zone = { field = 'zone', label = _G.ZONE or L['Zone'], sort = 'ZONENAME', width = 150, align = 'CENTER' }
local note = { field = 'note', label = _G.NOTE or L['Note'], sort = 'NOTE', width = 130 }
local officer = { field = 'officerNote', label = L['SNL_SOCIAL_OFFICER_NOTE'], sort = 'OFFICER', width = 132 }

Guild.layouts = {
	guild = { level, name, rank, zone, note },
	guildOfficer = { level, name, rank, zone, note, officer },
}

local sortFields = { TOONNAME = 'name', LEVEL = 'level', RANKINDEX = 'rankIndex', ZONENAME = 'zone', NOTE = 'note', OFFICER = 'officer' }
local CanViewOfficerNote = C_GuildInfo and C_GuildInfo.CanViewOfficerNote or CanViewOfficerNote
local CanEditOfficerNote = C_GuildInfo and C_GuildInfo.CanEditOfficerNote or CanEditOfficerNote
local CanEditPublicNote = C_GuildInfo and C_GuildInfo.CanEditPublicNote or CanEditPublicNote

local function CanViewOfficer()
	return CanViewOfficerNote and Social:True(CanViewOfficerNote()) and not E.db.snl.dt.guild.hide_guild_onotes
end

-- Only resolve zones included in the open tooltip sections.
local function ColorGuildZones(rows)
	local player = Social:Identity(E.myguid)
	local pending
	for _, row in ipairs(rows) do
		if row.action and row.action.online and row.zone and row.zone ~= '' then
			local guid = row.action.guid
			row.zoneColor = Social:ZoneColor(guid and guid == player and E.myfaction)
			if E.Retail and guid and guid ~= player then
				pending = pending or {}
				pending[guid] = row
			end
		end
	end
	if not pending or not C_Club or not C_Club.GetGuildClubId or not C_Club.GetClubMembers or not C_Club.GetMemberInfo then
		return
	end
	local clubID = C_Club.GetGuildClubId()
	if not DTP:IsPublic(clubID) or not clubID then
		return
	end
	local members = C_Club.GetClubMembers(clubID)
	if not DTP:IsPublic(members) or not members then
		return
	end
	for _, id in ipairs(members) do
		if DTP:IsPublic(id) then
			local info = C_Club.GetMemberInfo(clubID, id)
			local guid = DTP:IsPublic(info) and info and Social:Identity(info.guid)
			local row = guid and pending[guid]
			if row then
				row.zoneColor = Social:ZoneColor(info.faction)
				pending[guid] = nil
				if not next(pending) then
					break
				end
			end
		end
	end
end

local function Member(index, officerAllowed)
	if not GetGuildRosterInfo then return end
	local name, rank, rankIndex, level, _, zone, note, officer, connected, status, classFile, _, _, mobile, _, _, guid = GetGuildRosterInfo(index)
	name = Social:Identity(name)
	if not name then
		return
	end
	return {
		name = name,
		rank = Social:Text(rank),
		rankIndex = Social:Number(rankIndex),
		level = Social:Number(level),
		zone = Social:Text(zone),
		note = Social:Text(note),
		rawNote = DTP:IsPublic(note) and type(note) == 'string' and note or nil,
		rawOfficer = officerAllowed and DTP:IsPublic(officer) and type(officer) == 'string' and officer or nil,
		officer = officerAllowed and Social:Text(officer) or nil,
		classFile = Social:Identity(classFile),
		connected = Social:True(connected),
		mobile = Social:True(mobile),
		status = Social:Number(status),
		guid = Social:Identity(guid),
		partial = not DTP:IsPublic(connected) or not DTP:IsPublic(mobile),
	}
end

function Guild:Read(countsOnly)
	local c = E.db.snl.dt.guild
	local r = { title = Social:Text(_G.GUILD) or L['Guild'], rows = {}, online = 0 }
	local inGuild = IsInGuild()
	if not Social:True(inGuild) then
		r.noGuild = DTP:IsPublic(inGuild) and inGuild == false
		if not r.noGuild then r.rows[1] = { title = L['SNL_SOCIAL_LOADING'] } end
		return r
	end

	if GetNumGuildMembers then
		local total, online, legacyOnline = GetNumGuildMembers()
		r.total = Social:Number(total)
		if countsOnly and r.total then
			local count = Social:Number(legacyOnline) or Social:Number(online)
			if count then
				r.online = count
				return r
			end
		end
	end
	r.partial = not r.total or r.total > 5000
	if not c.hide_guildname then
		r.title = Social:Text(GetGuildInfo('player')) or r.title
	end
	local canOfficer = CanViewOfficer()
	local layout = canOfficer and 'guildOfficer' or 'guild'
	local editPublic = CanEditPublicNote and Social:True(CanEditPublicNote())
	local editOfficer = canOfficer and CanEditOfficerNote and Social:True(CanEditOfficerNote())
	local grouped, members = {}, {}
	for i = 1, math.min(r.total or 0, 5000) do
		local f = Member(i, canOfficer)
		if not f or f.partial then r.partial = true end
		if f and (f.connected or f.mobile) then
			r.online = r.online + 1
			local display = Social:Text(f.name:match('^[^-]+'))
			local color = f.classFile and E:ClassColor(f.classFile)
			if color then display = color:WrapTextInColorCode(display) end
			local publicNote, officerNote = f.note, f.officer
			if publicNote and c.noteColor then publicNote = E:RGBToHex(c.noteColor.r, c.noteColor.g, c.noteColor.b) .. publicNote .. '|r' end
			if officerNote and c.onoteColor then officerNote = E:RGBToHex(c.onoteColor.r, c.onoteColor.g, c.onoteColor.b) .. officerNote .. '|r' end
			if f.mobile and not f.connected then f.zone = Social:Text(_G.REMOTE_CHAT) or L['Mobile'] end
			local rows = f.connected and Social:Grouped(f.name) and grouped or members
			rows[#rows + 1] = {
				layout = layout, display = display, status = f.status == 1 and 'AFK' or f.status == 2 and 'DND' or '', level = f.level and tostring(f.level),
				rank = f.rank, zone = f.zone, note = publicNote, officerNote = officerNote,
				data = f,
				action = {
					index = i, name = f.name, guid = f.guid, online = f.connected, lookup = f.connected,
					canPublicNote = editPublic or f.name == E.mynameRealm, canOfficerNote = editOfficer,
				},
			}
		end
	end

	if not c.hide_gmotd and GetGuildRosterMOTD then
		local motd = Social:Text(GetGuildRosterMOTD())
		local label = Social:Text(_G.GUILD_MOTD) or L['Guild Message']
		if motd and motd ~= '' and Social:Section(r, self, label, nil, 'motd') then
			r.rows[#r.rows + 1] = { message = motd }
		end
	end
	for _, group in ipairs({ grouped, members }) do
		local id = group == grouped and 'grouped' or 'members'
		local label = group == grouped and L['SNL_SOCIAL_GROUPED'] or (Social:Text(_G.GUILD) or L['Guild'])
		if #group > 0 and Social:Section(r, self, label, #group, id) then
			local sort = self.sorts[id] or { key = c.sortGuild or 'TOONNAME' }
			local key = sort.key
			if key == 'OFFICER' and not canOfficer then key = 'TOONNAME' end
			local field = sortFields[key] or 'name'
			table.sort(group, function(a, b)
				local missing = (field == 'level' or field == 'rankIndex') and 1e9 or ''
				local left, right = a.data[field] or missing, b.data[field] or missing
				if left == right then return a.data.name < b.data.name end
				if sort.descending then return left > right end
				return left < right
			end)
			r.rows[#r.rows + 1] = { columns = true, layout = layout, section = id, sortKey = key, descending = sort.descending }
			for _, row in ipairs(group) do r.rows[#r.rows + 1] = row end
		end
	end
	if not countsOnly then
		ColorGuildZones(r.rows)
	end
	if #grouped + #members == 0 then
		r.rows[#r.rows + 1] = { title = r.partial and L["SNL_SOCIAL_LOADING"] or L["SNL_SOCIAL_EMPTY"] }
	end
	return r
end

function Guild:EditNote(t, officer, note)
	E.PopupDialogs.SNL_GUILD_NOTE = E.PopupDialogs.SNL_GUILD_NOTE or {
		text = L['SNL_SOCIAL_EDIT_GUILD_NOTE'], button1 = _G.ACCEPT, button2 = _G.CANCEL,
		hasEditBox = true, timeout = 0, whileDead = true, hideOnEscape = true,
		OnShow = function(popup, data)
			popup.editBox:SetText(data.note or '')
			popup.editBox:HighlightText()
		end,
		OnAccept = function(popup, data)
			Guild:Action(data.target, false, data.officer and 'saveOfficer' or 'savePublic', popup.editBox:GetText())
			Social:Refresh('guild')
		end,
	}
	E:StaticPopup_Show('SNL_GUILD_NOTE', nil, nil, { target = t, officer = officer, note = note })
	return true
end

function Guild:Action(t, invite, operation, value)
	if not Social:True(IsInGuild()) then
		return false
	end
	local f = Member(t.index, CanViewOfficer())
	if not f or f.name ~= t.name or f.guid ~= t.guid then
		return false
	end
	if operation == 'publicNote' or operation == 'officerNote' or operation == 'savePublic' or operation == 'saveOfficer' then
		local officer = operation == 'officerNote' or operation == 'saveOfficer'
		local set = officer and _G.GuildRosterSetOfficerNote or not officer and _G.GuildRosterSetPublicNote
		if not set then return false end
		if officer then
			if not CanViewOfficer() or not CanEditOfficerNote or not Social:True(CanEditOfficerNote()) then return false end
		elseif f.name ~= E.mynameRealm and not (CanEditPublicNote and Social:True(CanEditPublicNote())) then
			return false
		end
		if operation == 'publicNote' or operation == 'officerNote' then
			return self:EditNote(t, officer, officer and (f.rawOfficer or '') or f.rawNote)
		end
		set(t.index, value)
		return true
	end
	if not f.connected then return false end
	if operation == 'lookup' then
		if not _G.SetItemRef then return false end
		_G.SetItemRef('player:' .. f.name, '|Hplayer:' .. f.name .. '|h[' .. f.name .. ']|h', 'LeftButton')
		return true
	end
	if invite then
		return Social:Invite(f.name, f.guid)
	end
	return Social:Whisper(f.name)
end

function Guild:Request()
	if not Social:True(IsInGuild()) then
		return
	end
	local now = GetTime()
	if self.requested and now - self.requested < 5 then
		return
	end
	self.requested = now
	local fn = _G.C_GuildInfo and _G.C_GuildInfo.GuildRoster or _G.GuildRoster
	if type(fn) == 'function' then
		fn()
	end
end

function Guild:Update(panel)
	local r, c = self:Read(Social.owner ~= panel), E.db.snl.dt.guild
	if r.noGuild then
		panel.text:SetText(L['No Guild'])
		if Social.owner == panel then Social:Hide() end
		return
	end
	local prefix = DTP:LabelPrefix(c, Social:Text(_G.GUILD) or L['Guild'], '|TInterface\\Icons\\INV_Shirt_GuildTabard_01:12|t')
	panel.text:SetText(prefix .. (panel.snlSocialColor or E.media.hexvaluecolor) .. (r.total and not r.partial and tostring(r.online) or '?') .. (c.totals and '/' .. tostring(r.total or '?') or '') .. '|r')
	if Social.owner == panel then
		Social:Show(panel, self, r)
	end
end

function Guild:OpenNative()
	if type(_G.ToggleGuildFrame) == 'function' then
		_G.ToggleGuildFrame()
	end
end

Social:Register(Guild, { 'GUILD_ROSTER_UPDATE', 'PLAYER_GUILD_UPDATE', 'GUILD_MOTD', 'PLAYER_REGEN_DISABLED' })
