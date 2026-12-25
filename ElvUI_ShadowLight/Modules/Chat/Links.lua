local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local C = SNL.Chat
local events = {
	'CHAT_MSG_CHANNEL',
	'CHAT_MSG_GUILD',
	'CHAT_MSG_OFFICER',
	'CHAT_MSG_PARTY',
	'CHAT_MSG_PARTY_LEADER',
	'CHAT_MSG_INSTANCE_CHAT',
	'CHAT_MSG_INSTANCE_CHAT_LEADER',
	'CHAT_MSG_RAID',
	'CHAT_MSG_RAID_LEADER',
	'CHAT_MSG_SAY',
	'CHAT_MSG_WHISPER',
	'CHAT_MSG_WHISPER_INFORM',
	'CHAT_MSG_YELL',
}
local registered, handlers = {}, {}
local reports, reportOrder, invites, inviteOrder = {}, {}, {}, {}
local sequence, reportTooltip, altHook = 0, nil, false
local keys = {}
local headers = { '^Recount %- ', '^Skada:', '^Details!:', '^Numeration:' }
local rows = { '^%d+%. ', '^%d+%) ', '^Numeration:' }

local function PublicString(value, limit)
	return C:Public(value) and type(value) == 'string' and #value <= limit and value or nil
end

local function Sender(value)
	local name = PublicString(value, 128)
	return name and name ~= '' and not name:find('[|:%s%[%]]') and name or nil
end


local function Match(message, patterns)
	for _, pattern in ipairs(patterns) do
		if message:match(pattern) then
			return true
		end
	end
end

local function Cache(cache, order, value)
	sequence = sequence + 1
	cache[sequence] = value
	order[#order + 1] = sequence
	if #order > 100 then
		cache[table.remove(order, 1)] = nil
	end
	return sequence
end

local function ID(link, prefix)
	local text = PublicString(link, 80)
	local digits = text and text:match('^' .. prefix .. ':(%d+)$')
	if digits and #digits <= 12 then
		return tonumber(digits)
	end
end

local function ReportClick(link, _, _, context)
	local db = (E.private.chat.enable and E.db.snl.chat)
	if not db or not db.dpsSpam then
		return
	end
	local report = reports[ID(link, 'snlreport')]
	if not reportTooltip then
		reportTooltip = CreateFrame('GameTooltip', nil, E.UIParent or UIParent, 'GameTooltipTemplate')
		reportTooltip:SetScript('OnUpdate', function(self, elapsed)
			self.snlElapsed = (self.snlElapsed or 0) + elapsed
			local owner = self.snlOwner
			if self.snlElapsed > 30 or (owner and type(owner.IsMouseOver) == 'function' and not owner:IsMouseOver()) then
				self:Hide()
			end
		end)
	end
	reportTooltip.snlOwner = context and context.frame
	reportTooltip.snlElapsed = 0
	reportTooltip:SetOwner(reportTooltip.snlOwner or E.UIParent or UIParent, 'ANCHOR_CURSOR')
	reportTooltip:ClearLines()
	if report then
		reportTooltip:AddLine(report.title)
		reportTooltip:AddLine(string.format(L['Reported by %s'], report.sender))
		for _, message in ipairs(report.lines) do
			reportTooltip:AddLine(message, 1, 1, 1)
		end
	else
		reportTooltip:AddLine(L['SNL_CHAT_REPORT_EXPIRED'])
	end
	reportTooltip:Show()
end

local function InviteClick(link, _, _, context)
	local db = (E.private.chat.enable and E.db.snl.chat)
	if not db or not db.invite.invLinks or not context or context.button ~= 'LeftButton' then
		return
	end
	local name = invites[ID(link, 'snlinvite')]
	if name and C_PartyInfo and type(C_PartyInfo.InviteUnit) == 'function' then
		C_PartyInfo.InviteUnit(name)
	end
end

local function FilterAPI()
	local util = _G.ChatFrameUtil
	if util and type(util.AddMessageEventFilter) == 'function' and type(util.RemoveMessageEventFilter) == 'function' then
		return util.AddMessageEventFilter, util.RemoveMessageEventFilter
	end
	if type(ChatFrame_AddMessageEventFilter) == 'function' and type(ChatFrame_RemoveMessageEventFilter) == 'function' then
		return ChatFrame_AddMessageEventFilter, ChatFrame_RemoveMessageEventFilter
	end
end

function C:LinksAvailable(kind)
	local add = FilterAPI()
	local available = LinkUtil and type(LinkUtil.RegisterLinkHandler) == 'function' and type(LinkUtil.IsLinkHandlerRegistered) == 'function' and add ~= nil
	if not available then
		return false
	end
	return not kind or handlers[kind] or not LinkUtil.IsLinkHandlerRegistered(kind)
end

local function EnsureHandler(kind, callback)
	if handlers[kind] then
		return true
	end
	if not LinkUtil or type(LinkUtil.RegisterLinkHandler) ~= 'function' or type(LinkUtil.IsLinkHandlerRegistered) ~= 'function' then
		return false
	end
	if LinkUtil.IsLinkHandlerRegistered(kind) then
		return false
	end
	LinkUtil.RegisterLinkHandler(kind, callback)
	handlers[kind] = true
	return true
end

function C:CreateInvKeys()
	keys = {}
	local db = (E.private.chat.enable and E.db.snl.chat)
	local text = db and PublicString(db.invite.keys, 1024)
	if not text then
		return
	end
	for key in text:gmatch('[^,]+') do
		key = key:match('^%s*(.-)%s*$')
		if key ~= '' and #key <= 64 and not key:find('|', 1, true) then
			keys[#keys + 1] = key
			if #keys >= 20 then
				break
			end
		end
	end
end

local function ReportFilter(_, event, message, sender, ...)
	local db = (E.private.chat.enable and E.db.snl.chat)
	if not db or not db.dpsSpam then
		return false
	end
	message, sender = PublicString(message, 2048), Sender(sender)
	local now = GetTime()
	if not message or not sender or not now then
		return false
	end
	local lineID = select(9, ...)
	local key = C:Public(lineID) and type(lineID) == 'number' and lineID == lineID and lineID or message
	local active, activeID
	for index = #reportOrder, 1, -1 do
		local id = reportOrder[index]
		local report = reports[id]
		if report.sender == sender and report.event == event and now - report.time <= 1 then
			active, activeID = report, id
			break
		end
	end
	if active and active.headerKey == key and Match(message, headers) then
		return false, string.format('|Hsnlreport:%d|h|cffffff00[%s]|r|h', activeID, message:gsub('|', '')), sender, ...
	elseif active and Match(message, rows) then
		if active.seen[key] then
			return true
		end
		if #active.lines >= 40 then
			return false
		end -- overflow remains visible
		active.seen[key] = true
		active.lines[#active.lines + 1] = message
		return true
	elseif Match(message, headers) then
		if not active or active.headerKey ~= key then
			active = { sender = sender, event = event, title = message, time = now, headerKey = key, lines = {}, seen = {} }
			activeID = Cache(reports, reportOrder, active)
		end
		return false, string.format('|Hsnlreport:%d|h|cffffff00[%s]|r|h', activeID, message:gsub('|', '')), sender, ...
	end
	return false
end

local function InviteFilter(_, event, message, sender, ...)
	local db = (E.private.chat.enable and E.db.snl.chat)
	if not db or not db.invite.invLinks then
		return false
	end
	message, sender = PublicString(message, 2048), Sender(sender)
	-- Never rewrite an existing hyperlink/escape or protected Battle.net identity.
	if not message or not sender or message:find('|', 1, true) then
		return false
	end
	for _, key in ipairs(keys) do
		local first, last = message:find(key, 1, true)
		if first then
			local before, after = message:sub(first - 1, first - 1), message:sub(last + 1, last + 1)
			if not before:match('%w') and not after:match('%w') then
				local id = Cache(invites, inviteOrder, sender)
				local link = string.format('|Hsnlinvite:%d|h[%s]|h', id, key)
				return false, message:sub(1, first - 1) .. link .. message:sub(last + 1), sender, ...
			end
		end
	end
	return false
end

local function Filters(which, callback, enabled)
	local add, remove = FilterAPI()
	if enabled and add and not registered[which] then
		for _, event in ipairs(events) do
			add(event, callback)
		end
		registered[which] = { remove = remove }
	elseif not enabled and registered[which] then
		for _, event in ipairs(events) do
			registered[which].remove(event, callback)
		end
		registered[which] = nil
	end
end

function C:InitLinks()
	local db = (E.private.chat.enable and E.db.snl.chat)
	local available = self:LinksAvailable()
	local report = available and db and db.dpsSpam and EnsureHandler('snlreport', ReportClick)
	local inviteAPI = C_PartyInfo and type(C_PartyInfo.InviteUnit) == 'function'
	local invite = available and db and db.invite.invLinks and inviteAPI and EnsureHandler('snlinvite', InviteClick)
	Filters('report', ReportFilter, report)
	Filters('invite', InviteFilter, invite)
	if invite then
		self:CreateInvKeys()
	end
	if not report then
		reports, reportOrder = {}, {}
		if reportTooltip then
			reportTooltip:Hide()
		end
	end
	if not invite then
		invites, inviteOrder, keys = {}, {}, {}
	end
	if db and db.invite.altInv and inviteAPI and not altHook and type(SetItemRef) == 'function' then
		altHook = true
		hooksecurefunc('SetItemRef', function(link, _, button)
			local current = (E.private.chat.enable and E.db.snl.chat)
			if not current or not current.invite.altInv or button ~= 'LeftButton' or not IsAltKeyDown() then
				return
			end
			local text = PublicString(link, 256)
			local name = text and Sender(text:match('^player:([^:]+)'))
			if name and C_PartyInfo and type(C_PartyInfo.InviteUnit) == 'function' then
				C_PartyInfo.InviteUnit(name)
			end
		end)
	end
end

function C:SpamFilter()
	self:InitLinks()
end
