local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local View = {}
SNL.ArmoryInspectStatusView = View
local owner, card

function View:Hide()
	if card then
		card:Hide()
	end
end

function View:Show(frame)
	if owner ~= frame then
		self:Hide()
		owner, card = frame, nil
	end
	if not frame then
		return
	end
	if not card then
		card = CreateFrame('Frame', nil, frame)
		card:EnableMouse(false)
		card:SetFrameLevel(frame:GetFrameLevel() + 20)
		local background = card:CreateTexture(nil, 'BACKGROUND')
		background:SetAllPoints()
		background:SetColorTexture(0.04, 0.04, 0.04, 0.94)
		card.text = card:CreateFontString(nil, 'OVERLAY')
		card.text:Point('TOPLEFT', 10, -10)
		card.text:Point('BOTTOMRIGHT', -10, 10)
		card.text:SetJustifyH('CENTER')
		card.text:SetJustifyV('MIDDLE')
		card.text:SetWordWrap(true)
	end
	local model = frame.Model or _G.InspectModelFrame or frame
	card:ClearAllPoints()
	card:Point('CENTER', model, 'CENTER')
	-- The model width is measured; scale only the fixed limits and padding.
	card:SetWidth(math.max(E:Scale(120), math.min(E:Scale(260), model:GetWidth() - E:Scale(12))))
	card:Height(76)
	local font = E.media and E.media.normFont or _G.STANDARD_TEXT_FONT
	card.text:SetFont(font, 12, '')
	card.text:SetText(L["SNL_ARMORY_INSPECT_UNAVAILABLE"])
	card.text:SetTextColor(1, 0.82, 0)
	card:Show()
end
