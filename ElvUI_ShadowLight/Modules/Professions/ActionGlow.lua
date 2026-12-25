local SNL, _, E = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local Glow = E.Libs.CustomGlow

function Pr:StopProcessingGlow(frame)
	if frame.snlGlowStyle then
		Glow.HideOverlayGlow(frame, frame.snlGlowStyle)
		frame.snlGlowStyle = nil
	end
	frame:Hide()
end

function Pr:ShowProcessingGlow(frame, settings)
	if not settings.enable then
		self:StopProcessingGlow(frame)
		return
	end
	if frame.snlGlowStyle and frame.snlGlowStyle ~= settings.style then
		Glow.HideOverlayGlow(frame, frame.snlGlowStyle)
		frame.snlGlowStyle = nil
	end
	local color = settings.useActionColor and self:GetProcessingConfig().actionColors[self.selectedAction] or settings.color
	if frame.snlGlowStyle and frame.snlGlowColor ~= color then
		Glow.HideOverlayGlow(frame, frame.snlGlowStyle)
		frame.snlGlowStyle = nil
	end
	if frame.fill then
		frame.fill:Hide()
	end
	if settings.style == 'FILL' then
		frame.fill:SetColorTexture(color[1], color[2], color[3], color[4])
		frame.fill:Show()
	elseif not frame.snlGlowStyle then
		local options = frame.snlGlowOptions or {}
		frame.snlGlowOptions = options
		for key, value in pairs(settings) do
			options[key] = value
		end
		options.color = color
		Glow.ShowOverlayGlow(frame, options)
		frame.snlGlowColor = color
		frame.snlGlowStyle = settings.style
	end
	frame:Show()
end

function Pr:UpdateActiveActionGlow()
	local button = self.selectedAction and self.actionButtons and self.actionButtons[self.selectedAction]
	if not button or not self:GetProcessingConfig().actionGlow.enable then
		if self.activeActionGlow then
			self:StopProcessingGlow(self.activeActionGlow)
		end
		return
	end
	if not self.activeActionGlow then
		self.activeActionGlow = CreateFrame('Frame', nil, UIParent)
		self.activeActionGlow:EnableMouse(false)
	end
	local frame = self.activeActionGlow
	frame:ClearAllPoints()
	frame:SetAllPoints(button)
	frame:SetFrameStrata(button:GetFrameStrata())
	frame:SetFrameLevel(button:GetFrameLevel() + 10)
	self:ShowProcessingGlow(frame, self:GetProcessingConfig().actionGlow)
end

function Pr:RefreshProcessingGlows()
	self:ClearActionHover()
	if self.activeActionGlow then
		self:StopProcessingGlow(self.activeActionGlow)
	end
	if self.selectedAction then
		self:UpdateActionHover()
	end
end

function Pr:FinishActionHighlights()
	local highlights = self.actionHighlights
	if not highlights then
		return
	end
	for index = self.highlightCount + 1, #highlights do
		if highlights[index]:IsShown() then
			self:StopProcessingGlow(highlights[index])
		end
	end
end
