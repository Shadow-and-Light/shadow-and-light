local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local total, level, sampledAt, sessionAt, previous = nil, nil, nil, nil, 0
local attempted, requestAt, handledLevel = false, nil, nil


local function RealmData(create)
	if type(ElvDB) ~= 'table' or not DTP:IsPublic(E.myrealm) or not DTP:IsPublic(E.myname) or type(E.myrealm) ~= 'string' or type(E.myname) ~= 'string' then
		return
	end
	if create then
		if type(ElvDB.snl) ~= 'table' then
			ElvDB.snl = {}
		end
		if type(ElvDB.snl.TimePlayed) ~= 'table' then
			ElvDB.snl.TimePlayed = {}
		end
		if type(ElvDB.snl.TimePlayed[E.myrealm]) ~= 'table' then
			ElvDB.snl.TimePlayed[E.myrealm] = {}
		end
	end
	local snl = type(ElvDB.snl) == 'table' and ElvDB.snl
	local records = snl and type(snl.TimePlayed) == 'table' and snl.TimePlayed
	local realm = records and records[E.myrealm]
	return type(realm) == 'table' and realm or nil
end

local function Save(now)
	if not total or not sampledAt or not now then
		return
	end
	local realm = RealmData(true)
	if not realm then
		return
	end
	local record = type(realm[E.myname]) == 'table' and realm[E.myname] or {}
	realm[E.myname] = record
	record.TotalTime = total + math.max(0, now - sampledAt)
	record.LevelTime = level + math.max(0, now - sampledAt)
	record.LastLevelTime = previous
	if DTP:IsPublic(E.myclass) and type(E.myclass) == 'string' then
		record.Class = E.myclass
	end
	if DTP:PublicNumber(E.mylevel) then
		record.Level = E.mylevel
	end
end

local function Duration(seconds, includeSeconds)
	seconds = math.floor(seconds)
	local days, hours = math.floor(seconds / 86400), math.floor(seconds / 3600) % 24
	local minutes, remaining = math.floor(seconds / 60) % 60, seconds % 60
	local text = includeSeconds and string.format('%02d:%02d:%02d', hours, minutes, remaining) or string.format('%02d:%02d', hours, minutes)
	return days > 0 and string.format('%d %s %s', days, L['D'], text) or text
end

local function Render(self, now)
	if not total or not now then
		self.text:SetText('?')
		return
	end
	local maxLevel
	if type(GetMaxLevelForPlayerExpansion) == 'function' then
		local ok, value = pcall(GetMaxLevelForPlayerExpansion)
		if ok and DTP:PublicNumber(value) then
			maxLevel = value
		end
	end
	local useLevel = maxLevel and DTP:PublicNumber(E.mylevel) and E.mylevel < maxLevel
	local value = (useLevel and level or total) + math.max(0, now - sampledAt)
	self.text:SetText(Duration(value))
end

local function Request(now, explicit)
	if not now or type(RequestTimePlayed) ~= 'function' then
		return
	end
	-- One automatic attempt per session. Explicit clicks may retry after 30s;
	-- callbacks from multiple selected panels share this throttle.
	if requestAt and now - requestAt < 30 then
		return
	end
	if attempted and not explicit then
		return
	end
	attempted, requestAt = true, now
	pcall(RequestTimePlayed)
	-- Blizzard's chat handler and all other TIME_PLAYED_MSG owners run normally.
end

local function OnEvent(self, event, first, second)
	local now = GetTime()
	if not now then
		self.text:SetText('?')
		return
	end
	sessionAt = sessionAt or now
	if event == 'TIME_PLAYED_MSG' then
		if DTP:PublicNumber(first) and DTP:PublicNumber(second) and first >= second then
			total, level, sampledAt = first, second, now
			local realm = RealmData(false)
			local record = realm and realm[E.myname]
			if type(record) == 'table' and DTP:PublicNumber(record.LastLevelTime) then
				previous = record.LastLevelTime
			end
			Save(now)
		end
	elseif event == 'PLAYER_LEVEL_UP' and sampledAt then
		-- Each selected panel receives this event; only the first mutates shared data.
		if DTP:PublicNumber(first) and handledLevel ~= first then
			handledLevel = first
			previous = level + math.max(0, now - sampledAt)
			total, level, sampledAt = total + math.max(0, now - sampledAt), 0, now
			Save(now)
		end
	elseif event == 'PLAYER_LOGOUT' then
		Save(now) -- no request during logout
	elseif not total then
		Request(now)
	end
	Render(self, now)
end

local function OnUpdate(self, elapsed)
	self.snlPlayedElapsed = (self.snlPlayedElapsed or 0) + elapsed
	if self.snlPlayedElapsed < 1 then
		return
	end
	self.snlPlayedElapsed = 0
	Render(self, GetTime())
end

local function OnEnter(self)
	local now = GetTime()
	DT:SetupTooltip(self)
	DT.tooltip:AddLine(TIME_PLAYED_MSG or L['Account Time Played'], 1, 1, 1)
	if now and total then
		DT.tooltip:AddDoubleLine(L['Session:'], Duration(math.max(0, now - sessionAt), true))
		DT.tooltip:AddDoubleLine(LEVEL .. ':', Duration(level + math.max(0, now - sampledAt), true))
		DT.tooltip:AddDoubleLine(TOTAL .. ':', Duration(total + math.max(0, now - sampledAt), true))
		if previous > 0 then
			DT.tooltip:AddDoubleLine(L['Previous Level:'], Duration(previous, true))
		end
		DT.tooltip:AddLine(' ')
		DT.tooltip:AddLine(L['SNL_DT_PLAYED_REALM'])
		Save(now)
		local sum = 0
		for name, record in pairs(RealmData(false) or {}) do
			if DTP:IsPublic(name) and type(name) == 'string' and type(record) == 'table' and DTP:PublicNumber(record.TotalTime) then
				sum = sum + record.TotalTime
				DT.tooltip:AddDoubleLine(name, Duration(record.TotalTime, true))
			end
		end
		DT.tooltip:AddDoubleLine(TOTAL, Duration(sum, true))
	end
	DT.tooltip:AddLine(L['SNL_DT_PLAYED_REQUEST'])
	DT.tooltip:AddLine(L['Reset Data: Hold Shift + Right Click'])
	DT.tooltip:Show()
end

local function OnClick(self, button)
	if button ~= 'RightButton' then
		return
	end
	local now = GetTime()
	if IsShiftKeyDown() then
		local realm = RealmData(false)
		if realm then
			wipe(realm)
		end
		Save(now) -- current measured character remains; other saved realm entries clear
	end
	Request(now, true)
	Render(self, now)
end

DT:RegisterDatatext('S&L Time Played', 'S&L', { 'TIME_PLAYED_MSG', 'PLAYER_LEVEL_UP', 'PLAYER_LOGOUT' }, OnEvent, OnUpdate, OnClick, OnEnter)
