-- Inspired by Azilroka's Enhanced Friends List in ProjectAzilroka.
local SNL, _, E = unpack(ElvUI_ShadowLight)
local FL = SNL.FriendsList
local rowsHooked, tooltipHooked

local function UpdateTooltip(tooltip)
	local view = FL.enabled and FL.views[tooltip.button]
	if not view or not view.active then return end

	FriendsTooltipHeader:SetText(view.heading)
	if view.note then
		FriendsTooltipNoteText:SetText(view.note)
	elseif E.db.snl.friendsList.notes == 'HIDDEN' then
		FriendsTooltipNoteText:SetText('')
		FriendsTooltipNoteText:Hide()
		FriendsTooltipNoteIcon:Hide()
	end
end

-- All clients still ship this button, even where the newer Social UI is available.
local function UpdateButton(button)
	if not FL.enabled or not button.name then return end
	local index = button.id
	local account, friend
	if button.buttonType == FRIENDS_BUTTON_TYPE_BNET then
		account = FL:Account(index)
	elseif button.buttonType == FRIENDS_BUTTON_TYPE_WOW then
		friend = FL:WoWFriend(index)
	end
	FL:ShowRow(button, account, friend)
	if FriendsTooltip and FriendsTooltip.button == button and FriendsTooltip:IsShown() then
		UpdateTooltip(FriendsTooltip)
	end
end

function FL:Refresh()
	if not self.enabled then return end
	local scroll = _G.FriendsFrameFriendsScrollFrame
	if scroll and scroll:IsVisible() then
		for _, button in ipairs(scroll.buttons) do
			if button:IsShown() then UpdateButton(button) end
		end
	end
	local list = _G.FriendsListFrame
	if list and list.ScrollBox and list.ScrollBox:IsVisible() then
		list.ScrollBox:ForEachFrame(UpdateButton)
	end
	if self.cardBox and self.cardBox:IsVisible() then
		self.cardBox:ForEachFrame(self.UpdateCard)
	end
end

function FL:Connect()
	if not rowsHooked and _G.FriendsFrame_UpdateFriendButton then
		hooksecurefunc('FriendsFrame_UpdateFriendButton', UpdateButton)
		rowsHooked = true
	end
	if not tooltipHooked and _G.FriendsTooltip then
		hooksecurefunc(FriendsTooltip, 'Show', UpdateTooltip)
		tooltipHooked = true
	end
	if self.ConnectCards then self:ConnectCards() end
	if rowsHooked and (not self.ConnectCards or self.cardBox) then
		self:UnregisterEvent('ADDON_LOADED')
	end
	self:Refresh()
end

function FL:AddonLoaded(_, name)
	if name == 'Blizzard_FriendsFrame' or name == 'Blizzard_SocialUI' or name == 'Blizzard_UIPanels_Game' then
		self:Connect()
	end
end

function FL:ForUpdateAll()
	self:UnregisterAllEvents()
	self.enabled = E.db.snl.friendsList.enable
	if not self.enabled then
		for button in pairs(self.views) do self:ReleaseRow(button) end
		return
	end
	self:UpdateFonts()
	self:RegisterEvent('ADDON_LOADED', 'AddonLoaded')
	self:RegisterEvent('GROUP_ROSTER_UPDATE', 'Refresh')
	self:RegisterEvent('ZONE_CHANGED', 'Refresh')
	self:RegisterEvent('ZONE_CHANGED_INDOORS', 'Refresh')
	self:RegisterEvent('ZONE_CHANGED_NEW_AREA', 'Refresh')
	self:RegisterEvent('PLAYER_ENTERING_WORLD', 'Refresh')
	self:Connect()
end

function FL:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(FL:GetName())
