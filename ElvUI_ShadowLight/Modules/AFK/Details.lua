local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver
local identity, model = {}, nil
local hidden = {}
local poses = {
	STAND = { 0, 0 },
	DANCE = { 69, 30 },
	WAVE = { 67, 2.3 },
	SALUTE = { 113, 5 },
	TALK = { 60, 10 },
	SHY = { 83, 10 },
	ROAR = { 74, 5 },
	SIT = { 97, 0 },
}

local function Text(value)
	if E:IsSecretValue(value) then
		return ''
	end
	return type(value) == 'string' and value or ''
end

local function NativeVisibility(region, hide)
	if not region or type(region.GetAlpha) ~= 'function' then
		return
	end
	if hide then
		if hidden[region] == nil then
			hidden[region] = region:GetAlpha()
		end
		region:SetAlpha(0)
	elseif hidden[region] ~= nil then
		if region:GetAlpha() == 0 then
			region:SetAlpha(hidden[region])
		end
		hidden[region] = nil
	end
end

function S:HideAFKDetails()
	for _, frame in pairs(identity) do
		frame:Hide()
	end
	if model then
		model:Hide()
		model:SetScript('OnUpdate', nil)
		model.unitSet = nil
	end
	for region, alpha in pairs(hidden) do
		if region:GetAlpha() == 0 then
			region:SetAlpha(alpha)
		end
		hidden[region] = nil
	end
end

local function ModelView()
	if not model.unitSet then
		return
	end
	local db = E.db.snl.afk.model
	model:SetPortraitZoom(0)
	model:SetCamDistanceScale(1 / db.zoom)
	model:SetFacing(math.rad(db.rotation))
	local pose = poses[db.pose] or poses.STAND
	model:SetAnimation(pose[1])
	model:SetScript('OnUpdate', nil)
	if pose[2] == 0 then
		return
	end
	local elapsed = 0
	model:SetScript('OnUpdate', function(self, delta)
		elapsed = elapsed + delta
		if elapsed >= pose[2] then
			elapsed = 0
			self:SetAnimation(db.loop and pose[1] or 0)
			if not db.loop then
				self:SetScript('OnUpdate', nil)
			end
		end
	end)
end

function S:RefreshAFKModelUnit()
	if model and model:IsShown() and E.db.snl.afk.model.enable then
		model:SetUnit('player')
	end
end

function S:GetAFKNameFormat()
	local format = E.db.snl.afk.identity.name.format
	if format == 'FIRST' and E.Forever or format == 'REALM' or format == 'TITLE' and type(_G.UnitPVPName) == 'function' then
		return format
	end
	return 'FULL'
end

local function CharacterName()
	local format = S:GetAFKNameFormat()
	local name = Text(E.mynameFull)
	if format == 'FIRST' then
		return Text(E.playerName)
	elseif format == 'REALM' then
		local realm = Text(E.myrealm)
		return name ~= '' and realm ~= '' and name .. ' - ' .. realm or name
	elseif format == 'TITLE' then
		local title = Text(_G.UnitPVPName('player'))
		return title ~= '' and title or name
	end
	return name
end

function S:HasAFKTitle()
	return type(_G.GetCurrentTitle) == 'function' and type(_G.GetTitleName) == 'function'
end

local function CharacterTitle()
	if not S:HasAFKTitle() then
		return ''
	end
	local id = _G.GetCurrentTitle()
	if E:IsSecretValue(id) then
		return ''
	end
	if type(id) ~= 'number' or id <= 0 then
		return ''
	end
	return Text(_G.GetTitleName(id)):match('^%s*(.-)%s*$')
end

function S:UpdateAFKIdentity(db)
	local guild, rank
	if type(_G.GetGuildInfo) == 'function' then
		guild, rank = _G.GetGuildInfo('player')
	end
	guild, rank = Text(guild), Text(rank)
	local values = {
		name = CharacterName(),
		title = db.identity.title.enable and CharacterTitle() or '',
		realm = Text(E.myrealm),
		guild = guild ~= '' and guild or db.identity.guild.showNoGuild and L['No Guild'] or '',
		rank = guild ~= '' and rank or '',
	}
	for key, frame in pairs(identity) do
		local config, label = db.identity[key], frame.text
		label:FontTemplate(config.font, config.fontSize, config.fontOutline)
		label:SetText(config.enable and values[key] or '')
		label:SetJustifyH(config.align)
		local color = config.classColor and E.myClassColor or config.color
		label:SetTextColor(color.r, color.g, color.b, color.a or 1)
	end
end

function S:StyleAFKDetails(parent, db)
	local bottom = parent.bottom
	if bottom then
		NativeVisibility(bottom.name, true)
		NativeVisibility(bottom.guild, true)
		NativeVisibility(bottom.time, true)
		NativeVisibility(bottom.faction, true)
		NativeVisibility(bottom.model, true)
	end
	for _, key in ipairs({ 'name', 'realm', 'guild', 'rank', 'title' }) do
		local config = db.identity[key]
		local frame = identity[key]
		if not frame then
			frame = CreateFrame('Frame', nil, parent)
			frame:EnableMouse(false)
			frame.text = frame:CreateFontString(nil, 'OVERLAY')
			frame.text:SetWordWrap(false)
			frame.text:SetAllPoints(frame)
			identity[key] = frame
		end
		frame:SetParent(self:GetAFKParent(config.parent))
		frame:ClearAllPoints()
		frame:Point(config.point, frame:GetParent(), config.relativePoint, config.xOffset, config.yOffset)
		frame:Size(config.width, config.fontSize + 4)
		frame:SetShown(config.enable and (key ~= 'title' or self:HasAFKTitle()))
	end
	self:UpdateAFKIdentity(db)
	local config = db.model
	if config.enable then
		if not model then
			model = CreateFrame('PlayerModel', nil, parent)
			model:EnableMouse(false)
			model:SetScript('OnModelLoaded', ModelView)
		end
		model:SetParent(self:GetAFKParent(config.parent))
		model:ClearAllPoints()
		model:Point(config.point, model:GetParent(), config.relativePoint, config.xOffset, config.yOffset)
		model:Size(config.width, config.height)
		model:SetAlpha(config.alpha)
		if not model.unitSet then
			model.unitSet = true
			model:SetUnit('player')
		end
		ModelView()
		model:Show()
	else
		if model then
			model:Hide()
			model:SetScript('OnUpdate', nil)
			model.unitSet = nil
		end
	end
end
