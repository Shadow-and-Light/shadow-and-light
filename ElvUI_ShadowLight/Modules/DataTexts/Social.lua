local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local DTP, DT = SNL.Datatexts, E.DataTexts
local Social = {
	providers = {},
	-- Battle.net program IDs, not WoW project IDs. Unknown programs are added
	-- when observed so new games never require an addon update to appear.
	clients = {
		WoW = 'World of Warcraft',
		WTCG = 'Hearthstone',
		Hero = 'Heroes of the Storm',
		Pro = 'Overwatch',
		OSI = 'Diablo II: Resurrected',
		D3 = 'Diablo III',
		Fen = 'Diablo IV',
		ANBS = 'Diablo Immortal',
		S1 = 'StarCraft: Remastered',
		S2 = 'StarCraft II',
		W3 = 'Warcraft III: Reforged',
		GRY = 'Warcraft Rumble',
		RTRO = 'Blizzard Arcade Collection',
		WLBY = 'Crash Bandicoot 4',
		VIPR = 'Call of Duty: Black Ops 4',
		ODIN = 'Call of Duty: Modern Warfare / Warzone',
		AUKS = 'Call of Duty',
		LAZR = 'Call of Duty: Modern Warfare 2 Campaign Remastered',
		ZEUS = 'Call of Duty: Black Ops Cold War',
		FORE = 'Call of Duty: Vanguard',
		App = 'Battle.net',
		BSAp = L['Mobile'] or 'Mobile',
	},
}
DTP.Social = Social

local rowHeight = 18

function Social:Number(value)
	return DTP:PublicNumber(value) and value <= 9007199254740991 and value == math.floor(value) and value or nil
end

function Social:Text(value)
	if not DTP:IsPublic(value) or type(value) ~= 'string' then
		return nil
	end
	-- Locale-dependent %c can match bytes inside a UTF-8 character.
	return value:sub(1, 512):gsub('[%z\1-\31\127]', ' '):gsub('|', '||')
end

function Social:ZoneColor(faction)
	if E.Retail and DTP:IsPublic(faction) then
		if faction == 'Alliance' or faction == 1 then return '|cff409cff' end
		if faction == 'Horde' or faction == 0 then return '|cffff5050' end
	end
	return '|cff4dff4d'
end

function Social:Identity(value)
	if not DTP:IsPublic(value) or type(value) ~= 'string' or #value == 0 or #value > 256 or value:find('[%z\1-\31\127|]') then
		return nil
	end
	return value
end

function Social:True(value)
	return DTP:IsPublic(value) and value == true
end

function Social:Selected(panel, name)
	local data = DT.AssignedDatatexts and DT.AssignedDatatexts[panel]
	return data and data.name == name
end

function Social:Grouped(name)
	local party, raid = UnitInParty(name), UnitInRaid(name)
	return self:True(party) or self:Number(party) ~= nil or self:True(raid) or self:Number(raid) ~= nil
end

function Social:Whisper(name, bnet)
	local chat = _G.ChatFrameUtil
	local fn
	if bnet then
		fn = chat and chat.SendBNetTell or _G.ChatFrame_SendBNetTell
	else
		fn = chat and chat.SendTell or _G.ChatFrame_SendTell
	end
	if type(fn) == 'function' then
		fn(name)
		return true
	end
	return false
end

function Social:Invite(name, guid, gameID)
	if InCombatLockdown() or self:Grouped(name) then
		return false
	end
	-- The native invite policy includes faction, group and request-only cases.
	if _G.GetDisplayedInviteType then
		if not guid then return false end
		local invite = GetDisplayedInviteType(guid)
		if not DTP:IsPublic(invite) then return false end
		if invite ~= 'INVITE' and invite ~= 'SUGGEST_INVITE' then return false end
	end
	local fn
	if gameID then
		fn = _G.C_BattleNet and _G.C_BattleNet.InviteFriend
	else
		fn = _G.C_PartyInfo and _G.C_PartyInfo.InviteUnit or _G.InviteUnit
	end
	if type(fn) ~= 'function' then
		return false
	end
	fn(gameID or name)
	return true
end

function Social:Hide()
	if self.view then
		self.view:Hide()
		self.view:UnregisterEvent('PLAYER_REGEN_DISABLED')
	end
	self.owner, self.provider, self.snapshot = nil, nil, nil
end

function Social:Valid()
	if not self.owner or not self.provider or not self:Selected(self.owner, self.provider.name) then
		return false
	end
	if not self.owner:IsShown() then
		return false
	end
	return not (E.db.snl.dt[self.provider.kind].combat and InCombatLockdown())
end

function Social:Section(snapshot, provider, label, count, key)
	key = key or label
	local collapsed = provider.collapsed[key]
	local title = '|cffffcc00' .. label
	if count then title = title .. ' (' .. E.media.hexvaluecolor .. count .. '|cffffcc00)' end
	title = title .. '|r'
	snapshot.rows[#snapshot.rows + 1] = { title = title, group = key, collapsed = collapsed }
	return not collapsed
end

function Social:Click(row, button)
	if not self:Valid() then
		self:Hide()
		return
	end
	if button == 'RightButton' and row and row.group and self.provider.kind == 'friends' then
		if ((_G.C_BattleNet and _G.C_BattleNet.SetCustomMessage) or _G.BNSetCustomMessage) and E.PopupDialogs.SET_BN_BROADCAST then
			E:StaticPopup_Show('SET_BN_BROADCAST')
		end
		return
	end
	if button == 'LeftButton' and row and row.group then
		local collapsed = self.provider.collapsed
		collapsed[row.group] = not collapsed[row.group]
		self:Show(self.owner, self.provider)
		return
	end
	if not row or not row.action then
		return
	end
	local ctrl, shift = IsControlKeyDown(), IsShiftKeyDown()
	if self.provider.kind == 'guild' and button == 'RightButton' then
		if ctrl then self.provider:Action(row.action, false, 'officerNote')
		elseif shift then self.provider:Action(row.action, false, 'publicNote') end
	elseif shift then
		if button == 'LeftButton' then self.provider:Action(row.action, false, 'lookup')
		elseif button == 'RightButton' and self.provider.kind == 'friends' then
			self.provider:Action(row.action, false, 'note')
		end
	elseif button == 'LeftButton' then
		self.provider:Action(row.action, ctrl)
	elseif button == 'RightButton' and self.provider.kind == 'friends' then
		if self.provider:Action(row.action, false, 'broadcast') then
			self:Show(self.owner, self.provider)
		end
	end
end

function Social:CreateView()
	if self.view then
		return
	end
	local view = _G.CreateFrame('Frame', nil, _G.UIParent, 'BackdropTemplate')
	self.view = view
	view:SetFrameStrata('TOOLTIP')
	view:SetClampedToScreen(true)
	view:EnableMouse(true)
	view:EnableMouseWheel(true)
	view:SetTemplate('Transparent')
	view.sortUp = E:TextureString(E.Media.Textures.ArrowUp, ':10:10')
	view.sortDown = E:TextureString(E.Media.Textures.ArrowUp, ':10:10:0:0:16:16:0:16:16:0')

	local function Font(parent, size)
		local font = parent:CreateFontString(nil, 'OVERLAY')
		font:SetFont(E.media.normFont, size, '')
		font:SetJustifyH('LEFT')
		font:SetWordWrap(false)
		return font
	end
	view.title = Font(view, 13)
	view.title:Point('TOPLEFT', 10, -10)
	view.divider = view:CreateTexture(nil, 'ARTWORK')
	view.divider:SetTexture(E.media.blankTex)
	view.divider:SetVertexColor(1, 1, 1, 0.25)
	view.divider:Height(1)
	view.footer = Font(view, 11)
	view.footerRight = Font(view, 11)
	view.footer:SetWordWrap(true)
	view.footerRight:SetWordWrap(true)

	view.footer:SetJustifyV('TOP')
	view.footerRight:SetJustifyV('TOP')
	view.measure = Font(view, 12)
	view.measure:Hide()
	view.hintMeasure = Font(view, 11)
	view.hintMeasure:Hide()
	local function OnMouseWheel(_, delta)
		if not self:Valid() then
			self:Hide()
			return
		end
		self.offset = math.max(0, math.min(self.maxOffset, self.offset - (delta > 0 and 1 or -1)))
		self:Paint()
	end
	view:SetScript('OnMouseWheel', OnMouseWheel)
	view.rows = {}
	for i = 1, 40 do
		local row = _G.CreateFrame('Button', nil, view)
		row:Height(rowHeight)
		row:EnableMouseWheel(true)
		row:SetScript('OnMouseWheel', OnMouseWheel)
		row:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
		row:SetHighlightTexture(E.media.blankTex)
		row:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.12)
		row:SetScript('OnEnter', function() row:LockHighlight() end)
		row:SetScript('OnLeave', function() row:UnlockHighlight() end)
		row:SetScript('OnHide', function() row:UnlockHighlight() end)
		row.title = Font(row, 12)
		row.title:SetAllPoints()
		row.title:SetJustifyV('MIDDLE')
		row.arrow = row:CreateTexture(nil, 'OVERLAY')
		row.arrow:SetTexture(E.Media.Textures.ArrowUp)
		row.arrow:Size(10, 10)
		row.arrow:SetVertexColor(1, 0.82, 0)
		row.cells = {}
		for index = 1, 6 do
			local cell = _G.CreateFrame('Button', nil, row)
			cell:Height(rowHeight)
			cell:EnableMouseWheel(true)
			cell:SetScript('OnMouseWheel', OnMouseWheel)
			cell.text = Font(cell, 12)
			cell.text:SetAllPoints()
			cell.status = Font(cell, 12)
			cell.status:SetJustifyH('RIGHT')
			cell.status:Point('TOPLEFT', 0, 0)
			cell.status:Height(rowHeight)
			cell:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
			cell:SetScript('OnEnter', row:GetScript('OnEnter'))
			cell:SetScript('OnLeave', row:GetScript('OnLeave'))
			cell:SetScript('OnClick', function(_, button)
				if button == 'LeftButton' and row.data and row.data.columns and self:Valid() then
					local provider = self.provider
					provider.sorts[row.data.section] = { key = cell.key, descending = row.data.sortKey == cell.key and not row.data.descending or false }
					self:Show(self.owner, provider)
				else
					self:Click(row.data, button)
				end
			end)
			row.cells[index] = cell
		end
		row.rule = row:CreateTexture(nil, 'ARTWORK')
		row.rule:SetTexture(E.media.blankTex)
		row.rule:SetVertexColor(1, 0.82, 0, 0.5)
		row.rule:Point('BOTTOMLEFT', 0, 0)
		row.rule:Height(1)
		row:SetScript('OnClick', function(button, mouse)
			self:Click(button.data, mouse)
		end)
		view.rows[i] = row
	end
	view.scroll = _G.CreateFrame('Slider', nil, view, 'BackdropTemplate')
	view.scroll:SetTemplate('Transparent')
	view.scroll:EnableMouseWheel(true)
	view.scroll:SetScript('OnMouseWheel', OnMouseWheel)
	view.scroll:SetOrientation('VERTICAL')
	view.scroll:SetValueStep(1)
	view.scroll:SetThumbTexture(E.media.blankTex)
	view.scroll:GetThumbTexture():Size(6, 24)
	local color = E.db.general.valuecolor
	view.scroll:GetThumbTexture():SetVertexColor(color.r, color.g, color.b)
	view.scroll:SetScript('OnValueChanged', function(_, value)
		value = math.floor(value + 0.5)
		if value ~= self.offset then
			self.offset = math.max(0, math.min(self.maxOffset, value))
			self:Paint()
		end
	end)
	view:SetScript('OnEvent', function()
		if not self:Valid() then
			self:Hide()
		end
	end)
	-- Include the narrow anchor gap so the pointer can enter the roster.
	view:SetScript('OnUpdate', function()
		if not self:Valid() then
			self:Hide()
			return
		end
		local margin = E:Scale(8)
		if not self.owner:IsMouseOver() and not view:IsMouseOver(margin, -margin, -margin, margin) then
			self:Hide()
		end
	end)

	hooksecurefunc(DT, 'LoadDataTexts', function()
		if self.owner and not self:Valid() then self:Hide() end
	end)
end

function Social:Hints()
	local keys = {}
	local friends = self.provider.kind == 'friends'
	local wow, bnet, character, broadcast = false, false, false, false
	local wowInvite, bnetInvite, groups, columns = false, false, false, false
	local publicNote, officerNote = false, false
	for _, row in ipairs(self.snapshot.rows) do
		groups = groups or row.group ~= nil
		columns = columns or row.columns
		local target = row.action
		if target then
			wow = wow or (target.source ~= 'bnet' and target.online ~= false)
			publicNote = publicNote or target.canPublicNote
			officerNote = officerNote or target.canOfficerNote
			bnet = bnet or target.source == 'bnet'
			character = character or target.source == 'wow' or target.lookup
			broadcast = broadcast or (row.broadcast and row.broadcast ~= '')
			if not _G.GetDisplayedInviteType or target.guid then
				wowInvite = wowInvite or (target.source ~= 'bnet' and target.online ~= false)
				bnetInvite = bnetInvite or (target.source == 'bnet' and target.lookup and target.gameID ~= nil)
			end
		end
	end
	local chat = _G.ChatFrameUtil
	if (wow and ((chat and chat.SendTell) or _G.ChatFrame_SendTell)) or (bnet and ((chat and chat.SendBNetTell) or _G.ChatFrame_SendBNetTell)) then keys[#keys + 1] = 'WHISPER' end
	if character and _G.SetItemRef then keys[#keys + 1] = 'LOOKUP' end
	if friends and not E.db.snl.dt.friends.hideNotes and ((wow and ((_G.C_FriendList and _G.C_FriendList.SetFriendNotes) or _G.SetFriendNotes)) or (bnet and _G.BNSetFriendNote)) then keys[#keys + 1] = 'NOTE' end
	if not InCombatLockdown() and ((wowInvite and ((_G.C_PartyInfo and _G.C_PartyInfo.InviteUnit) or _G.InviteUnit)) or (bnetInvite and _G.C_BattleNet and _G.C_BattleNet.InviteFriend)) then keys[#keys + 1] = 'INVITE' end
	if friends then
		if broadcast then keys[#keys + 1] = 'BROADCAST' end
		if groups then keys[#keys + 1] = 'COLLAPSE' end
		if columns then keys[#keys + 1] = 'SORT' end
		if groups and ((_G.C_BattleNet and _G.C_BattleNet.SetCustomMessage) or _G.BNSetCustomMessage) and E.PopupDialogs.SET_BN_BROADCAST then keys[#keys + 1] = 'SET_BROADCAST' end
	else
		if publicNote and _G.GuildRosterSetPublicNote then keys[#keys + 1] = 'PUBLIC_NOTE' end
		if officerNote and _G.GuildRosterSetOfficerNote and not E.db.snl.dt.guild.hide_guild_onotes then keys[#keys + 1] = 'OFFICER_NOTE' end
		if groups then keys[#keys + 1] = 'COLLAPSE_GUILD' end
		if columns then keys[#keys + 1] = 'SORT' end
	end
	if (friends and _G.ToggleFriendsFrame) or (not friends and _G.ToggleGuildFrame) then keys[#keys + 1] = 'OPEN' end
	keys[#keys + 1] = 'OPTIONS'
	return keys
end

function Social:Measure()
	local view, snapshot = self.view, self.snapshot
	local friends = self.provider.kind == 'friends' and E.db.snl.dt.friends
	local columns, content = {}, E:Scale(240)
	local padding, gap = E:Scale(8), E:Scale(12)

	-- Measure each layout once across the whole roster, including offscreen rows.
	for _, row in ipairs(snapshot.rows) do
		local layout = self.provider.layouts[row.layout]
		if layout then
			local sizes = columns[row.layout]
			if not sizes then
				sizes = {}
				columns[row.layout] = sizes
				for i, column in ipairs(layout) do
					local label = column.label or ''
					local hidden = friends and (column.field == 'account' and friends.hideRealID or column.field == 'note' and friends.hideNotes)
					sizes[i] = { label = label, width = 0, limit = E:Scale(column.width), hidden = hidden }
				end
			end
			for i, column in ipairs(layout) do
				local size = sizes[i]
				if column.field == 'display' and row.status and row.status ~= '' then
					size.statusWidth = E:Scale(40)
				end
				local label = size.label
				if row.columns and column.sort == row.sortKey then
					label = label .. ' ' .. (row.descending and view.sortDown or view.sortUp)
				end
				view.measure:SetText(row.columns and label or row[column.field] or '')
				local width = view.measure:GetStringWidth()
				if DTP:PublicNumber(width) then
					width = width + padding
					if not row.columns then width = math.min(width, size.limit) end
				else
					-- Restricted font metrics must never enter layout arithmetic.
					width = size.limit
				end
				size.width = math.max(size.width, width)
			end
		end
	end
	for _, sizes in pairs(columns) do
		local x = E:Scale(2)
		for _, size in ipairs(sizes) do
			size.x = x
			size.width = size.width + (size.statusWidth or 0)
			if not size.hidden then x = x + size.width + gap end
		end
		content = math.max(content, x - gap)
	end
	self.columns = columns
	return content
end

function Social:WrapMessages(width)
	local rows = {}
	local measure = self.view.measure
	local limit = width - E:Scale(8)
	for _, row in ipairs(self.snapshot.rows) do
		if row.message then
			local line = ''
			for word in row.message:gmatch('%S+') do
				local candidate = line == '' and word or line .. ' ' .. word
				measure:SetText(candidate)
				local measured = measure:GetStringWidth()
				local fits = DTP:PublicNumber(measured) and measured <= limit
				-- Public text still needs a conservative fallback for restricted metrics.
				if not DTP:PublicNumber(measured) then fits = #candidate <= math.floor(limit / E:Scale(8)) end
				if line ~= '' and not fits then
					rows[#rows + 1] = { title = '|cff00ff00' .. line .. '|r' }
					line = word
				else
					line = candidate
				end
			end
			if line ~= '' then rows[#rows + 1] = { title = '|cff00ff00' .. line .. '|r' } end
		else
			rows[#rows + 1] = row
		end
	end
	self.snapshot.rows = rows
end

local function MeasureHints(measure, lines)
	local width = 0
	for _, line in ipairs(lines) do
		measure:SetText(line)
		local measured = measure:GetStringWidth()
		if not DTP:PublicNumber(measured) then measured = E:Scale(360) end
		width = math.max(width, measured)
	end
	return width, E:Scale(#lines * 14)
end

function Social:Layout()
	local view, snapshot = self.view, self.snapshot
	local config = E.db.snl.dt[self.provider.kind]
	local bodyWidth = self:Measure()
	self:WrapMessages(bodyWidth)
	local top = config.hide_titleline and 8 or 30
	local bottom = E:Scale(8)
	local height = E:Scale(rowHeight)
	local available = GetScreenHeight() - E:Scale(top + 24)
	view.title:SetText(config.hide_titleline and '' or snapshot.title)

	if config.hide_hintline then
		view.footer:SetText('')
		view.footerRight:SetText('')
		view.divider:Hide()
	else
		local keys = self:Hints()
		local left, right = { L['SNL_SOCIAL_HINT_TITLE'] }, { '' }
		local color = E.media.hexvaluecolor
		for index, key in ipairs(keys) do
			local column = index % 2 == 1 and left or right
			column[#column + 1] = string.format(L['SNL_SOCIAL_HINT_' .. key], color)
		end



		local lw, lh = MeasureHints(view.hintMeasure, left)
		local rw, rh = MeasureHints(view.hintMeasure, right)
		local padding = E:Scale(20)
		if #snapshot.rows > #view.rows or #snapshot.rows * height + math.max(lh, rh) + padding > available then
			local scroll = string.format(L['SNL_SOCIAL_HINT_SCROLL'], color)
			if #left == #right then
				left[#left + 1] = scroll
				lw, lh = MeasureHints(view.hintMeasure, left)
			else
				right[#right + 1] = scroll
				rw, rh = MeasureHints(view.hintMeasure, right)
			end
		end

		local hintHeight = math.max(lh, rh)
		bottom = hintHeight + padding
		bodyWidth = math.max(bodyWidth, lw + rw + E:Scale(24))
		local split = (bodyWidth + lw - rw) / 2
		view.footer:ClearAllPoints()
		view.footer:Point('TOPLEFT', view.divider, 'BOTTOMLEFT', 2, -6)
		view.footer:SetWidth(split - E:Scale(8))
		view.footerRight:ClearAllPoints()
		view.footerRight:SetPoint('TOPLEFT', view.divider, 'BOTTOMLEFT', split + E:Scale(2), -E:Scale(6))
		view.footerRight:SetWidth(bodyWidth - split - E:Scale(8))
		view.footer:SetHeight(hintHeight)
		view.footerRight:SetHeight(hintHeight)
		view.footer:SetText(table.concat(left, '\n'))
		view.footerRight:SetText(table.concat(right, '\n'))

		view.divider:SetWidth(bodyWidth)
		view.divider:Show()
	end

	self.limit = math.max(1, math.min(#view.rows, math.floor((available - bottom) / height)))
	self.maxOffset = math.max(0, #snapshot.rows - self.limit)
	self.offset = math.max(0, math.min(self.offset or 0, self.maxOffset))
	local visible = math.min(self.limit, #snapshot.rows)
	view:SetWidth(bodyWidth + E:Scale(self.maxOffset > 0 and 30 or 16))
	view:SetHeight(E:Scale(top) + visible * height + bottom)
	view.title:SetWidth(bodyWidth)
	if self.maxOffset > 0 then
		view.scroll:ClearAllPoints()
		view.scroll:Point('TOPRIGHT', -6, -top)
		view.scroll:Size(8, visible * rowHeight)
		view.scroll:SetMinMaxValues(0, self.maxOffset)
		view.scroll:Show()
	else
		view.scroll:Hide()
	end

	for i, row in ipairs(view.rows) do
		if i <= visible then
			row:ClearAllPoints()
			row:Point('TOPLEFT', 8, -top - (i - 1) * rowHeight)
			row:SetWidth(bodyWidth)
			row.rule:SetWidth(bodyWidth)
		else
			row.data = nil
			row:Hide()
		end
	end
	if not config.hide_hintline then
		view.divider:ClearAllPoints()
		view.divider:Point('TOPLEFT', view.rows[visible], 'BOTTOMLEFT', 0, -7)
	end
	self:Paint()
end

function Social:Paint()
	local view = self.view
	if self.maxOffset > 0 then view.scroll:SetValue(self.offset) end
	for i = 1, math.min(self.limit, #self.snapshot.rows) do
		local row, data = view.rows[i], self.snapshot.rows[self.offset + i]
		local layout = self.provider.layouts[data.layout]
		local sizes = self.columns[data.layout]
		row.data = data
		row.title:SetJustifyH(data.group and 'CENTER' or 'LEFT')
		row.title:SetText(data.title or '')
		if data.group then
			local width = row.title:GetStringWidth()
			if not DTP:PublicNumber(width) then width = E:Scale(160) end
			row.arrow:ClearAllPoints()
			row.arrow:SetPoint('CENTER', row, 'CENTER', -width / 2 - E:Scale(8), 0)
			row.arrow:SetRotation(data.collapsed and -math.pi / 2 or math.pi)
			row.arrow:Show()
		else
			row.arrow:Hide()
		end
		if data.columns then row.rule:Show() else row.rule:Hide() end
		for index, cell in ipairs(row.cells) do
			local column = layout and layout[index]
			if column and not sizes[index].hidden then
				local size = sizes[index]
				cell.label, cell.key = column.label, column.sort
				cell:ClearAllPoints()
				cell:SetPoint('TOPLEFT', size.x, 0)
				cell:SetWidth(size.width)
				cell.text:SetJustifyH(column.align or 'LEFT')
				cell.text:ClearAllPoints()
				cell.text:SetPoint('TOPLEFT', cell, 'TOPLEFT', size.statusWidth or 0, 0)
				cell.text:SetPoint('BOTTOMRIGHT', cell, 'BOTTOMRIGHT', 0, 0)
				cell.status:SetWidth(math.max(0, (size.statusWidth or 0) - E:Scale(5)))
				local status = column.field == 'display' and not data.columns and data.status
				cell.status:SetText(status and status ~= '' and ('|cffffffff[' .. (status == 'DND' and '|cffff4444' or '|cffffcc00') .. status .. '|cffffffff]|r') or '')
				if data.columns then
					local label = size.label
					if column.sort == data.sortKey then
						label = label .. ' ' .. (data.descending and view.sortDown or view.sortUp)
					end
					cell.text:SetText('|cffffcc00' .. label .. '|r')
				else
					local value = data[column.field] or ''
					if column.field == 'account' then
						value = '|cff80cfff' .. value .. '|r'
					elseif column.field == 'level' then
						local level = tonumber(value)
						local color = level and level > 0 and E:GetCreatureDifficultyColor(level)
						if color then value = E:RGBToHex(color.r, color.g, color.b) .. value .. '|r' end
					elseif (column.field == 'zone' or column.field == 'location') and data.zoneColor and value ~= '' then
						value = data.zoneColor .. value .. '|r'
					end
					cell.text:SetText(value)
				end
				cell:Show()
			else
				cell:Hide()
			end
		end
		row:Show()
	end
end

function Social:Show(panel, provider, snapshot)
	if not self:Selected(panel, provider.name) then
		return
	end
	if not panel:IsShown() then
		self:Hide()
		return
	end
	if E.db.snl.dt[provider.kind].combat and InCombatLockdown() then
		self:Hide()
		return
	end
	snapshot = snapshot or provider:Read()
	if snapshot.noGuild then
		self:Hide()
		return
	end
	self:CreateView()
	if self.owner ~= panel or self.provider ~= provider then
		self.offset = 0
	end
	self.owner, self.provider, self.snapshot = panel, provider, snapshot
	self:Layout()
	self.view:ClearAllPoints()
	local _, y = panel:GetCenter()
	if y and y > GetScreenHeight() / 2 then
		self.view:Point('TOPRIGHT', panel, 'BOTTOMRIGHT', 0, -8)
	else
		self.view:Point('BOTTOMRIGHT', panel, 'TOPRIGHT', 0, 8)
	end
	self.view:RegisterEvent('PLAYER_REGEN_DISABLED')
	self.view:Show()
end

function Social:Refresh(kind)
	local provider = self.providers[kind]
	if not provider then
		return
	end
	for panel in pairs(DT.AssignedDatatexts or {}) do
		if self:Selected(panel, provider.name) then
			provider:Update(panel)
		end
	end
	if self.owner and not self:Valid() then
		self:Hide()
	end
end

function Social:UpdateAll()
	self:Refresh('friends')
	self:Refresh('guild')
end

function Social:Options(kind)
	self:Hide()
	E:ToggleOptions('snl,modules,datatext,' .. (kind == 'friends' and 'slfriends' or 'slguild'))
end

function Social:Register(provider, events)
	self.providers[provider.kind] = provider
	DT:RegisterDatatext(
		provider.name,
		'S&L',
		events,
		function(panel)
			if self:Selected(panel, provider.name) then
				provider:Update(panel)
			end
		end,
		nil,
		function(panel, button)
			if not self:Selected(panel, provider.name) then
				return
			end
			if button == 'RightButton' then
				self:Options(provider.kind)
			elseif button == 'LeftButton' then
				provider:OpenNative()
			end
		end,
		function(panel)
			if not self:Selected(panel, provider.name) then
				return
			end
			if provider.Request then
				provider:Request()
			end
			self:Show(panel, provider)
		end,
		-- The owned roster handles pointer departure in OnUpdate.
		function() end,
		nil,
		nil,
		function(panel, hex)
			if self:Selected(panel, provider.name) then
				panel.snlSocialColor = hex
				provider:Update(panel)
			end
		end
	)
end
