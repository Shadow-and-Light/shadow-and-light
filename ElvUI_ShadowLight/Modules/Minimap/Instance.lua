local SNL, _, E = unpack(ElvUI_ShadowLight)
local I = SNL.InstDif

local function Text(value)
	if not E:IsSecretValue(value) and type(value) == 'string' and value ~= '' then
		return value
	end
end

local function PositiveNumber(value)
	if not E:IsSecretValue(value) and type(value) == 'number' and value > 0 and value < math.huge and value == math.floor(value) then
		return value
	end
end

function I:IsSupported()
	return type(_G.IsInInstance) == 'function' and type(_G.GetInstanceInfo) == 'function'
end

local function Config()
	local db = E.db.snl.minimap
	local private = E.private.general.minimap
	I.db = db.instance
	return I:IsSupported() and I.db.enable and private.enable and _G.Minimap
end

local function Release()
	if not I.frame then
		return
	end
	I.frame:UnregisterAllEvents()
	I.listening = false
	I.frame.text:SetText('')
	I.frame:Hide()
end

local function InstanceText()
	if not I:IsSupported() then
		return
	end
	local ok, inside, kind = pcall(_G.IsInInstance)
	if not ok or E:IsSecretValue(inside) or inside ~= true or E:IsSecretValue(kind) then
		return
	end
	if kind ~= 'party' and kind ~= 'raid' and kind ~= 'scenario' then
		return
	end
	local infoOK, name, _, difficultyID, difficultyName, maxPlayers, _, _, _, groupSize = pcall(_G.GetInstanceInfo)
	if not infoOK then
		return
	end
	local capacity = PositiveNumber(groupSize) or PositiveNumber(maxPlayers)
	if I.db.onlyNumber then
		return capacity and tostring(capacity)
	end
	local difficulty = Text(difficultyName)
	local id = PositiveNumber(difficultyID)
	if not difficulty and id and type(_G.GetDifficultyInfo) == 'function' then
		local difficultyOK, label = pcall(_G.GetDifficultyInfo, id)
		if difficultyOK then
			difficulty = Text(label)
		end
	end
	if difficulty and capacity then
		return tostring(capacity) .. ' ' .. difficulty
	end
	return difficulty or (capacity and tostring(capacity)) or Text(name)
end

function I:GenerateText()
	if not Config() then
		Release()
		return
	end
	if not self.frame then
		self:ForUpdateAll()
		return
	end
	local text = InstanceText()
	self.frame.text:SetText(text or '')
	self.frame:SetShown(text ~= nil)
end

function I:ForUpdateAll()
	if not Config() then
		Release()
		return
	end
	if not self.frame then
		self.frame = CreateFrame('Frame', nil, _G.Minimap)
		self.frame:Hide()
		self.frame:Size(50, 20)
		self.frame:EnableMouse(false)
		self.frame.text = self.frame:CreateFontString(nil, 'OVERLAY')
		self.frame.text:Point('CENTER')
		self.frame:SetScript('OnEvent', function()
			I:GenerateText()
		end)
	end
	self.frame:ClearAllPoints()
	self.frame:Point('TOPLEFT', _G.Minimap, 'TOPLEFT', self.db.xoffset or 0, self.db.yoffset or 0)
	local font = E.media and E.media.normFont or _G.STANDARD_TEXT_FONT
	if E.LSM and E.LSM.Fetch then
		font = E.LSM:Fetch('font', self.db.font) or font
	end
	local outline = self.db.fontOutline or 'OUTLINE'
	if outline == 'NONE' then
		outline = ''
	end
	if outline == 'MONOCHROMEOUTLINE' then
		outline = 'MONOCHROME,OUTLINE'
	end
	if self.frame.text.FontTemplate then
		self.frame.text:FontTemplate(self.db.font, self.db.fontSize or 12, outline)
	elseif font then
		self.frame.text:SetFont(font, self.db.fontSize or 12, outline)
	end
	self.frame.text:SetTextColor(1, 1, 1)
	if not self.listening then
		for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'ZONE_CHANGED_NEW_AREA', 'PLAYER_DIFFICULTY_CHANGED', 'UPDATE_INSTANCE_INFO', 'GROUP_ROSTER_UPDATE' }) do
			pcall(self.frame.RegisterEvent, self.frame, event)
		end
		self.listening = true
	end
	self:GenerateText()
end

function I:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end

I.UpdateFrame = I.ForUpdateAll
SNL:RegisterModule(I:GetName())
