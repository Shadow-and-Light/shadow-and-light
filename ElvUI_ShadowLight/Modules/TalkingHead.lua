local SNL, _, E = unpack(ElvUI_ShadowLight)
local TH = SNL:NewModule('TalkingHead', 'AceEvent-3.0')
SNL.TalkingHead = TH

local hooked = setmetatable({}, { __mode = 'k' })

local function Enabled()
	return SNL.initialized and E.db.snl.skins.talkinghead.hide
end

local function Hide(frame)
	if Enabled() then
		frame:Hide()
	end
end

function TH:ForUpdateAll(event)
	if event == 'ADDON_LOADED' and not _G.TalkingHeadFrame then
		return
	end
	if not Enabled() then
		self:UnregisterAllEvents()
		return
	end
	local frame = _G.TalkingHeadFrame
	if not frame or type(frame.PlayCurrent) ~= 'function' or type(frame.Hide) ~= 'function' or type(frame.HookScript) ~= 'function' then
		-- Do not load Blizzard UI solely to hide it. Recheck after native loading.
		self:RegisterEvent('ADDON_LOADED', 'ForUpdateAll')
		self:RegisterEvent('PLAYER_ENTERING_WORLD', 'ForUpdateAll')
		self:RegisterEvent('TALKINGHEAD_REQUESTED', 'ForUpdateAll')
		return
	end
	self:UnregisterAllEvents()
	if not hooked[frame] then
		hooksecurefunc(frame, 'PlayCurrent', Hide)
		frame:HookScript('OnShow', Hide)
		hooked[frame] = true
	end
	Hide(frame)
end

function TH:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(TH:GetName())
