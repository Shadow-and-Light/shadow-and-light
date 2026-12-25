local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local UB = SNL.UIButtons
local holder, popup, moverOwned, pending, mediaHooked = nil, nil, false, false, false
local mainButtons, popupButtons = {}, {}
local moverName = 'SNL_UIButtonsMover'
local points = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local strata = { BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true, DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }

local function Bound(value, fallback, low, high)
	if E:IsSecretValue(value) then
		return fallback
	end
	value = tonumber(value)
	if not value or value ~= value then
		return fallback
	end
	return math.max(low, math.min(high, value))
end

function UB:HideTooltip()
	if not GameTooltip or type(GameTooltip.GetOwner) ~= 'function' then
		return
	end
	local owner = GameTooltip:GetOwner()
	for _, pool in ipairs({ mainButtons, popupButtons }) do
		for _, button in ipairs(pool) do
			if owner == button then
				GameTooltip:Hide()
				return
			end
		end
	end
end

function UB:ClosePopup()
	self:HideTooltip()
	if popup then
		popup:Hide()
		popup.category, popup.actions, popup.page = nil, nil, nil
	end
	for _, button in ipairs(popupButtons) do
		button.actionID, button.category = nil, nil
	end
end

local function Notice(key)
	if type(SNL.Print) == 'function' then
		SNL:Print(L[key])
	end
end

function UB:Invoke(category, id, button, mouse)
	if not (E.db.snl.uibuttons.enable == true) then
		return false
	end
	local actions = self:GetActions(category, true)
	if id == 'Boss' then
		id = nil
		for _, action in ipairs(actions) do
			if action.id == 'DBM' or action.id == 'BigWigs' then
				id = action.id
				break
			end
		end
	end
	for _, action in ipairs(actions) do
		if action.id == id then
			if action.combat and InCombatLockdown() then
				Notice('SNL_UIBUTTONS_COMBAT')
				return false
			end
			self:ClosePopup()
			local ok, result = pcall(action.run, button, mouse or 'LeftButton')
			if not ok or E:IsSecretValue(result) or result == false then
				Notice('SNL_UIBUTTONS_UNAVAILABLE')
				return false
			end
			return true
		end
	end
	self:ClosePopup()
	Notice('SNL_UIBUTTONS_UNAVAILABLE')
	return false
end

local function Skin(frame, enabled)
	if enabled and E.db.snl.uibuttons.transparent ~= 'NO' and type(frame.SetTemplate) == 'function' then
		frame:SetTemplate(E.db.snl.uibuttons.transparent == 'Transparent' and 'Transparent' or 'Default')
	elseif type(frame.SetBackdrop) == 'function' then
		frame:SetBackdrop(nil)
	end
end

local function Over(frame)
	return frame and frame:IsShown() and type(frame.IsMouseOver) == 'function' and frame:IsMouseOver()
end

local function Enter()
	if not holder or not (E.db.snl.uibuttons.enable == true) then
		return
	end
	holder:SetAlpha(1)
	holder:SetScript('OnUpdate', nil)
end

local function Leave()
	if not holder then
		return
	end
	local elapsed = 0
	holder:SetScript('OnUpdate', function(self, delta)
		elapsed = elapsed + delta
		if elapsed < 0.25 then
			return
		end
		self:SetScript('OnUpdate', nil)
		if not Over(holder) and not Over(popup) then
			UB:ClosePopup()
			if (E.db.snl.uibuttons.enable == true) and E.db.snl.uibuttons.mouse then
				self:SetAlpha(0)
			end
		end
	end)
end

local function Tooltip(button)
	if not GameTooltip then
		return
	end
	GameTooltip:SetOwner(button, 'ANCHOR_RIGHT')
	GameTooltip:SetText(button.title or '')
	GameTooltip:Show()
end

local function ClearTooltip(button)
	if GameTooltip and type(GameTooltip.GetOwner) == 'function' and GameTooltip:GetOwner() == button then
		GameTooltip:Hide()
	end
end

local function MakeButton(parent)
	local button = CreateFrame('Button', nil, parent, 'BackdropTemplate')
	button:Hide()
	button:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
	button.text = button:CreateFontString(nil, 'OVERLAY')
	button.text:SetWordWrap(false)
	button.popupAction = parent == popup
	button:SetScript('OnClick', function(self, mouse)
		if not (E.db.snl.uibuttons.enable == true) then
			return
		end
		if self.pageStep then
			UB:ShowPage(popup.page + self.pageStep)
			return
		end
		if self.popupAction or self.shortcut then
			if self.category and self.actionID then
				UB:Invoke(self.category, self.actionID, self, mouse)
			end
			return
		end
		local quick = E.db.snl.uibuttons[self.category]
		if mouse == 'RightButton' and quick and quick.enabled then
			UB:Invoke(self.category, quick.called, self, mouse)
		elseif self.actionID and mouse == 'LeftButton' then
			UB:Invoke(self.category, self.actionID, self, mouse)
		else
			UB:OpenPopup(self.category, self)
		end
	end)
	button:SetScript('OnEnter', function(self)
		Enter()
		Tooltip(self)
	end)
	button:SetScript('OnLeave', function(self)
		ClearTooltip(self)
		Leave()
	end)
	return button
end

local function StyleButton(button, width, height)
	button:Size(width, height)
	if type(button.text.FontTemplate) == 'function' then
		button.text:FontTemplate(nil, math.max(10, math.min(14, height * 0.65)), 'OUTLINE')
	else
		button.text:SetFont((E.media and E.media.normFont) or STANDARD_TEXT_FONT, 12, 'OUTLINE')
	end
	Skin(button, E.db.snl.uibuttons.transparent ~= 'NO')
end

local function IconCoords(coords)
	if not E:IsSecretValue(coords) and type(coords) == 'table' then
		for i = 1, 4 do
			if not T.IsPublicNumber(coords[i], 0, 1) then
				return 0, 1, 0, 1
			end
		end
		return coords[1], coords[2], coords[3], coords[4]
	end
	return 0, 1, 0, 1
end

local function UpdateContent(button)
	local launcher, size = button.launcher, button.iconSize
	local texture = E.db.snl.uibuttons.useIcons and UB:IconTexture(button.customIcon or launcher and launcher.icon)
	local icon = button.icon
	if texture then
		if not icon then
			icon = button:CreateTexture(nil, 'ARTWORK')
			button.icon = icon
			if button.popupAction then
				icon:Point('LEFT', button, 'LEFT', 3, 0)
			else
				icon:Point('CENTER')
			end
		end
		if icon:SetTexture(texture) == false then
			texture = nil
		else
			icon:Size(size - 4)
			icon:SetTexCoord(IconCoords(not button.customIcon and launcher and launcher.iconCoords))
			icon:Show()
		end
	end
	if not texture and icon then
		icon:Hide()
	end
	button.text:ClearAllPoints()
	if button.popupAction then
		button.text:Point('LEFT', button, 'LEFT', texture and size + 3 or 4, 0)
		button.text:Point('RIGHT', button, 'RIGHT', -4, 0)
		button.text:SetText(button.title)
	else
		button.text:Point('CENTER')
		button.text:Width(size - 2)
		button.text:SetText(texture and '' or button.caption)
	end
end

-- Broker artwork can change while a menu is open. Keep the current page and click targets.
function UB:RefreshLauncherIcons(launcher)
	if InCombatLockdown() then
		return
	end
	for _, button in ipairs(mainButtons) do
		if button:IsShown() and button.launcher == launcher and not button.customIcon then
			UpdateContent(button)
		end
	end
	if popup and popup:IsShown() then
		for _, button in ipairs(popupButtons) do
			if button:IsShown() and button.launcher == launcher and not button.customIcon then
				UpdateContent(button)
			end
		end
	end
end

local pageSize = 12

local function PopupButton(index, x, y, width, height, title, action)
	local button = popupButtons[index]
	if not button then
		button = MakeButton(popup)
		popupButtons[index] = button
	end
	button.title, button.iconSize = title, height
	button.launcher, button.customIcon = action and action.launcher, action and action.icon
	StyleButton(button, width, height)
	UpdateContent(button)
	button.text:SetJustifyH(width == 220 and 'LEFT' or 'CENTER')
	button:ClearAllPoints()
	button:Point('TOPLEFT', popup, 'TOPLEFT', x, -y)
	button:Show()
	return button
end

function UB:ShowPage(page)
	if not popup or not popup.actions or InCombatLockdown() then
		return
	end
	local actions = popup.actions
	local pages = math.ceil(#actions / pageSize)
	if page < 1 or page > pages or page == popup.page then
		return
	end
	popup.page = page
	for _, button in ipairs(popupButtons) do
		button:Hide()
		button.actionID, button.category, button.pageStep = nil, nil, nil
	end
	local size = math.max(20, Bound(E.db.snl.uibuttons.size, 17, 12, 32))
	local start = (page - 1) * pageSize
	for i = 1, math.min(pageSize, #actions - start) do
		local action = actions[start + i]
		local button = PopupButton(i, 4, 4 + (i - 1) * (size + 2), 220, size, action.label, action)
		button.category, button.actionID = popup.category, action.id
	end
	if pages > 1 then
		local y = 4 + pageSize * (size + 2)
		local count = page .. ' / ' .. pages
		local previous = PopupButton(pageSize + 1, 4, y, 109, size, '<  ' .. count)
		local nextPage = PopupButton(pageSize + 2, 115, y, 109, size, count .. '  >')
		previous.pageStep, nextPage.pageStep = -1, 1
		if page == 1 then
			previous:Hide()
		end
		if page == pages then
			nextPage:Hide()
		end
	end
end

local function ScrollPopup(frame, delta)
	if frame.page then
		UB:ShowPage(frame.page + (delta > 0 and -1 or 1))
	end
end

function UB:OpenPopup(category, owner)
	if not (E.db.snl.uibuttons.enable == true) then
		return false
	end
	if InCombatLockdown() then
		Notice('SNL_UIBUTTONS_COMBAT')
		return false
	end
	if popup and popup:IsShown() and popup.category == category then
		self:ClosePopup()
		return true
	end
	local actions = self:GetActions(category)
	if not popup then
		popup = CreateFrame('Frame', nil, holder, 'BackdropTemplate')
		popup:Hide()
		popup:SetClampedToScreen(true)
		popup:SetScript('OnEnter', Enter)
		popup:SetScript('OnLeave', Leave)
		popup:SetScript('OnMouseWheel', ScrollPopup)
	end
	if #actions == 0 then
		Notice('SNL_UIBUTTONS_UNAVAILABLE')
		self:ClosePopup()
		return false
	end
	local size = math.max(20, Bound(E.db.snl.uibuttons.size, 17, 12, 32))
	local rows = #actions > pageSize and pageSize + 1 or #actions
	popup:EnableMouseWheel(#actions > pageSize)
	popup:Size(228, rows * (size + 2) + 6)
	popup:ClearAllPoints()
	local db = E.db.snl.uibuttons
	popup:Point(points[db.point] and db.point or 'TOPLEFT', owner, points[db.anchor] and db.anchor or 'TOPRIGHT', Bound(db.xoffset, 0, -100, 100), Bound(db.yoffset, 0, -100, 100))
	Skin(popup, db.dropdownBackdrop)
	popup.category, popup.actions, popup.page = category, actions, nil
	self:ShowPage(1)
	popup:Show()
	Enter()
	return true
end

local function OwnMover()
	if not moverOwned then
		return
	end
	local record = E.CreatedMovers and E.CreatedMovers[moverName] or E.DisabledMovers and E.DisabledMovers[moverName]
	return record and record.parent == holder and record or nil
end

local function Mover(enabled)
	if not OwnMover() then
		return
	end
	if enabled and E.DisabledMovers and E.DisabledMovers[moverName] then
		E:EnableMover(moverName)
	elseif not enabled and E.CreatedMovers and E.CreatedMovers[moverName] then
		E:DisableMover(moverName)
	end
end

local function Create()
	holder = CreateFrame('Frame', nil, E.UIParent or UIParent, 'BackdropTemplate')
	holder:Hide()
	holder:Size(17, 17)
	holder:SetClampedToScreen(true)
	holder:Point('LEFT', E.UIParent or UIParent, 'LEFT', 4, 0)
	holder:SetScript('OnEnter', Enter)
	holder:SetScript('OnLeave', Leave)
	holder:SetScript('OnHide', function(self)
		self:SetScript('OnUpdate', nil)
		UB:ClosePopup()
	end)
	UB.Holder = holder
	if not mediaHooked and type(E.UpdateMedia) == 'function' then
		mediaHooked = true
		hooksecurefunc(E, 'UpdateMedia', function()
			if E.db.snl.uibuttons.enable == true then
				UB:ForUpdateAll()
			end
		end)
	end
	if type(E.CreateMover) == 'function' and not (E.CreatedMovers and E.CreatedMovers[moverName]) and not (E.DisabledMovers and E.DisabledMovers[moverName]) then
		E:CreateMover(holder, moverName, L['S&L UI Buttons'], nil, nil, nil, 'ALL,S&L,S&L MISC', nil, 'snl, modules, uibuttons')
		moverOwned = true
	end
end

function UB:GetStatus()
	if pending then
		return 'combat'
	end
	if not (E.db.snl.uibuttons.enable == true) then
		return 'disabled'
	end
	return holder and holder:IsShown() and 'active' or 'unavailable'
end
function UB:ForUpdateAll()
	self:WatchLaunchers(E.db.snl.uibuttons.enable)
	if not (E.db.snl.uibuttons.enable == true) and not holder then
		pending = false
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
		self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		self:UnregisterEvent('ADDON_LOADED')
		return
	end
	if InCombatLockdown() then
		pending = true
		self:ClosePopup()
		if not (E.db.snl.uibuttons.enable == true) and holder then
			holder:Hide()
			holder:SetScript('OnUpdate', nil)
			local record = OwnMover()
			local mover = record and record.mover
			if mover and type(mover.IsProtected) == 'function' then
				local ok, protected = pcall(mover.IsProtected, mover)
				if ok and not E:IsSecretValue(protected) and protected == false then
					mover:Hide()
				end
			end
		end
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		return
	end
	pending = false
	self:ClosePopup()
	if not (E.db.snl.uibuttons.enable == true) then
		holder:Hide()
		holder:SetScript('OnUpdate', nil)
		Mover(false)
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
		self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		self:UnregisterEvent('ADDON_LOADED')
		return
	end
	local items = self:GetButtons()
	if #items == 0 then
		if holder then
			holder:Hide()
			holder:SetScript('OnUpdate', nil)
			Mover(false)
		end
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
		self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		self:RegisterEvent('ADDON_LOADED', 'ForUpdateAll')
		return
	end
	if not holder then
		Create()
	end
	local db = E.db.snl.uibuttons
	holder:SetFrameStrata(strata[db.strata] and db.strata or 'MEDIUM')
	holder:SetFrameLevel(Bound(db.level, 5, 1, 250))
	local size, spacing = Bound(db.size, 17, 12, 32), Bound(db.spacing, 3, 0, 10)
	for _, button in ipairs(mainButtons) do
		button:Hide()
	end
	for index, item in ipairs(items) do
		local button = mainButtons[index]
		if not button then
			button = MakeButton(holder)
			mainButtons[index] = button
		end
		button.title, button.shortcut = item.label, item.shortcut
		button.category, button.actionID = item.category, item.action
		button.caption, button.iconSize = item.text, size
		button.launcher, button.customIcon = item.launcher, item.icon
		StyleButton(button, size, size)
		UpdateContent(button)
		button.text:SetJustifyH('CENTER')
		button:ClearAllPoints()
		local offset = (index - 1) * (size + spacing)
		button:Point('TOPLEFT', holder, 'TOPLEFT', db.orientation == 'horizontal' and offset or 0, db.orientation == 'horizontal' and 0 or -offset)

		button:Show()
	end
	local length = #items * size + (#items - 1) * spacing
	holder:Size(db.orientation == 'horizontal' and length or size, db.orientation == 'horizontal' and size or length)
	Skin(holder, db.menuBackdrop)
	Mover(true)
	holder:SetAlpha(db.mouse and 0 or 1)
	holder:Show()
	self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
	self:RegisterEvent('PLAYER_REGEN_DISABLED', 'ForUpdateAll')
	self:RegisterEvent('ADDON_LOADED', 'ForUpdateAll')
end

function UB:FrameSize()
	self:ForUpdateAll()
end
function UB:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule(UB:GetName())
