local SNL, T, E = unpack(ElvUI_ShadowLight)
local Q = SNL:NewModule('QuestGuruAccent', 'AceEvent-3.0')
SNL.QuestGuruAccent = Q

local function IsFalse(frame, method)
	if type(frame[method]) ~= 'function' then
		return false
	end
	local ok, value = pcall(frame[method], frame)
	return ok and not E:IsSecretValue(value) and value == false
end
function Q:Enabled()
	local db = E.db.snl.skins.questguru
	return db.enable == true
end
function Q:IsAddonLoaded()
	local query = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if type(query) ~= 'function' then
		return false
	end
	local ok, loaded = pcall(query, 'QuestGuru')
	return ok and not E:IsSecretValue(loaded) and loaded == true
end
function Q:GetTarget()
	if not self:IsAddonLoaded() then
		return
	end
	local frame = _G.QuestGuru
	if
		E:IsSecretValue(frame)
		or (type(frame) ~= 'table' and type(frame) ~= 'userdata')
		or type(frame.IsObjectType) ~= 'function'
		or type(frame.GetObjectType) ~= 'function'
		or type(frame.GetFrameLevel) ~= 'function'
		or type(frame.GetFrameStrata) ~= 'function'
	then
		return
	end
	local ok, isFrame = pcall(frame.IsObjectType, frame, 'Frame')
	if not ok or E:IsSecretValue(isFrame) or isFrame ~= true then
		return
	end
	-- Reject restricted roots before creating or parenting any regions.
	if not IsFalse(frame, 'IsForbidden') or not IsFalse(frame, 'IsProtected') then
		return
	end
	-- The published Retail/Classic XML uses these parent keys. Do not attach to
	-- an unrelated global or presume future layouts have the same interface.
	if
		not _G.QuestGuruScrollFrame
		or frame.scrollFrame ~= _G.QuestGuruScrollFrame
		or not _G.QuestGuruDetailScrollFrame
		or frame.detail ~= _G.QuestGuruDetailScrollFrame
	then
		return
	end
	return frame
end
function Q:Hide()
	if self.accent then
		self.accent:Hide()
	end
end
function Q:Status()
	if not self:Enabled() then
		return 'disabled'
	end
	if InCombatLockdown() then
		return 'pending-combat'
	end
	if not self:GetTarget() then
		return self:IsAddonLoaded() and 'unavailable' or 'waiting'
	end
	return 'ready'
end
function Q:CreateAccent(frame)
	local accent = CreateFrame('Frame', nil, frame)
	accent:SetAllPoints(frame)
	accent:EnableMouse(false)
	accent.lines = {}
	local inset, thickness = 2, 1
	for index = 1, 4 do
		local line = accent:CreateTexture(nil, 'OVERLAY')
		line:SetColorTexture(1, 1, 1, 1)
		if index == 1 then
			line:Point('TOPLEFT', inset, -inset)
			line:Point('TOPRIGHT', -inset, -inset)
			line:Height(thickness)
		elseif index == 2 then
			line:Point('BOTTOMLEFT', inset, inset)
			line:Point('BOTTOMRIGHT', -inset, inset)
			line:Height(thickness)
		elseif index == 3 then
			line:Point('TOPLEFT', inset, -inset)
			line:Point('BOTTOMLEFT', inset, inset)
			line:Width(thickness)
		else
			line:Point('TOPRIGHT', -inset, -inset)
			line:Point('BOTTOMRIGHT', -inset, inset)
			line:Width(thickness)
		end
		accent.lines[index] = line
	end
	return accent
end
function Q:ForUpdateAll()
	self:Hide()
	if not self:Enabled() then
		self:UnregisterAllEvents()
		return
	end
	if InCombatLockdown() then
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		return
	end
	self:UnregisterEvent('PLAYER_REGEN_ENABLED')
	self:RegisterEvent('PLAYER_REGEN_DISABLED', 'ForUpdateAll')
	local frame = self:GetTarget()
	if not frame then
		self:RegisterEvent('ADDON_LOADED', 'AddonLoaded')
		return
	end
	self:UnregisterEvent('ADDON_LOADED')
	if self.target ~= frame then
		-- Reuse an existing accent if an addon replaces and later restores its root.
		self.accents = self.accents or setmetatable({}, { __mode = 'k' })
		self.accent = self.accents[frame] or self:CreateAccent(frame)
		self.accents[frame], self.target = self.accent, frame
	end
	local color = E.media and E.media.rgbvaluecolor or {}
	local function Component(value, fallback)
		return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= 0 and value <= 1 and value or fallback
	end
	local r, g, b = Component(color.r, 0.1), Component(color.g, 0.6), Component(color.b, 0.9)
	for _, line in ipairs(self.accent.lines) do
		line:SetVertexColor(r, g, b, 1)
	end
	self.accent:Show()
end
function Q:AddonLoaded(_, name)
	if not E:IsSecretValue(name) and name == 'QuestGuru' then
		self:ForUpdateAll()
	end
end
function Q:Initialize()
	self:ForUpdateAll()
end
SNL:RegisterModule(Q:GetName())
