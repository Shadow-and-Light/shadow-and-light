local SNL, _, E = unpack(ElvUI_ShadowLight)
local FL, DTP = SNL.FriendsList, SNL.Datatexts

-- Tags, game sessions and broadcasts can move the note. Match Blizzard's localized
-- line exactly so a similarly worded broadcast is never treated as the note.
local function StyleNote(tooltip, name, account, note)
	if not DTP:IsPublic(account.note) then return false end
	if not account.note or account.note == '' then return true end
	local game = account.gameAccountInfo
	if not DTP:IsPublic(game) or not game then return false end
	local format = DTP.Social:True(game.isOnline) and SOCIAL_UI_FRIENDS_LIST_BATTLE_NET_FRIEND_NOTE_FORMAT or SOCIAL_UI_FRIENDS_LIST_BATTLE_NET_FRIEND_NOTE_OFFLINE_FORMAT
	local native = format:format(account.note)
	for i = 2, tooltip:NumLines() do
		local line = _G[name .. 'TextLeft' .. i]
		local text = line and line:GetText()
		if DTP:IsPublic(text) and text == native then
			line:SetText(note and format:format(note) or '')
			return true
		end
	end
	return false
end

-- This runs after Blizzard builds the card tooltip, before it is shown.
local function UpdateCardTooltip(card, tooltip)
	local view = FL.enabled and FL.views[card]
	if not view or not view.active then return end

	local name = tooltip:GetName()
	local header = name and _G[name .. 'TextLeft1']
	local account = card.elementData and card.elementData.accountInfo
	if header and DTP:IsPublic(account) and account and StyleNote(tooltip, name, account, view.note) then
		header:SetText(view.heading)
	else
		-- If Blizzard cannot expose a line, only show the public fields from this card.
		tooltip:ClearLines()
		tooltip:AddLine(view.heading, 1, 1, 1)
		tooltip:AddLine(view.location, 0.8, 0.84, 0.9, true)
		if view.note then tooltip:AddLine(view.note, 1, 1, 1, true) end
	end
	if view.group then tooltip:AddLine(view.group, 0.5, 0.8, 1) end
end

function FL.UpdateCard(card)
	if not FL.enabled or not card.FriendName then return end
	local element = card.elementData
	local account = element and element.accountInfo
	if not DTP:IsPublic(account) or not account then
		FL:ReleaseRow(card)
		return
	end
	if not FL.views[card] then
		hooksecurefunc(card, 'BuildTooltip', UpdateCardTooltip)
	end
	FL:ShowRow(card, account, nil, true)
end

local function CardInitialized(_, card)
	FL.UpdateCard(card)
end

function FL:ConnectCards()
	local list = _G.SocialUIFrame and SocialUIFrame.FriendsList
	local box = list and list.ScrollBox
	if not box or self.cardBox == box then return end

	self.cardBox = box
	ScrollUtil.AddInitializedFrameCallback(box, CardInitialized, self)
	ScrollUtil.AddReleasedFrameCallback(box, self.ReleaseRow, self)
end
