local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local M = SNL.Movers

local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local GetCursorPosition = GetCursorPosition
local InCombatLockdown, IsControlKeyDown, IsShiftKeyDown = InCombatLockdown, IsControlKeyDown, IsShiftKeyDown
local hooksecurefunc = hooksecurefunc
local handles, selected = {}, M.selected
local count = 0

local function UpdateCount()
	M.bar.count:SetFormattedText(L["SNL_MOVER_COUNT"], count)
	M.bar.clear:SetEnabled(count > 0)
	M:UpdateTools()
end

local function Select(handle, link)
	local mover = handle:GetParent()
	if not link and M.drag then M:StopDrag(false) end
	if link and not handle.mark then
		local mark = CreateFrame('Frame', nil, handle)
		mark:SetAllPoints()
		mark:SetTemplate('Default', nil, true, true)
		mark:SetBackdropBorderColor(1, 0.82, 0)
		mark:SetBackdropColor(1, 0.82, 0, 0.12)

		local check = mark:CreateTexture(nil, 'OVERLAY')
		check:Size(16)
		check:Point('TOPLEFT', 1, -1)
		check:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])
		handle.mark = mark
	end

	selected[mover] = link and {} or nil
	count = count + (link and 1 or -1)
	handle.mark:SetShown(link)
	M:Measure()
	UpdateCount()
end

local function MouseDown(handle, button)
	if button ~= 'LeftButton' or M.drag or InCombatLockdown() then return end
	if IsControlKeyDown() then
		Select(handle, not selected[handle:GetParent()])
	else
		handle.grabX, handle.grabY = GetCursorPosition()
	end
end

local function MouseUp(handle, button)
	if button ~= 'LeftButton' or not handle.grabX or InCombatLockdown() then return end
	handle.grabX, handle.grabY = nil, nil
	if not IsShiftKeyDown() then
		E.MoverNudgeFrame:SetShown(not E.MoverNudgeFrame:IsShown())
	end
end

local function MouseWheel(handle, delta)
	if M.drag or InCombatLockdown() then return end
	local mover = handle:GetParent()
	if E.MoverNudgeFrame.child ~= mover then E.AssignFrameToNudge(mover) end
	if IsShiftKeyDown() then
		E:NudgeMover(delta)
	else
		E:NudgeMover(nil, delta)
	end
end

local function DragStart(handle)
	if not handle.grabX then return end
	M:StartDrag(handle:GetParent(), handle.grabX, handle.grabY)
	handle.grabX, handle.grabY = nil, nil
end

local function DragStop(handle)
	if M.drag and M.drag.mover == handle:GetParent() then
		M:StopDrag(true)
	end
end

local function HandleHidden(handle)
	handle.grabX, handle.grabY = nil, nil
	if selected[handle:GetParent()] then Select(handle, false) end
	-- A filtered or disabled parent may reappear without a modifier event.
	if handle:IsShown() then handle:Hide() end
end

-- Leave the native scripts, hover behavior and right-click shortcuts intact.
local function CreateHandle(mover)
	local handle = CreateFrame('Button', nil, mover)
	handle:SetAllPoints()
	handle:SetIgnoreParentAlpha(true)
	handle:SetPassThroughButtons('RightButton', 'MiddleButton', 'Button4', 'Button5')
	handle:SetPropagateMouseMotion(true)
	handle:EnableMouseWheel(true)
	handle:RegisterForDrag('LeftButton')
	handle:SetScript('OnMouseDown', MouseDown)
	handle:SetScript('OnMouseUp', MouseUp)
	handle:SetScript('OnMouseWheel', MouseWheel)
	handle:SetScript('OnDragStart', DragStart)
	handle:SetScript('OnDragStop', DragStop)
	handle:SetScript('OnHide', HandleHidden)
	handles[mover] = handle
end

local function RefreshHandles()
	local ctrl = M.open and IsControlKeyDown() and not InCombatLockdown()
	if ctrl then
		for _, holder in pairs(E.CreatedMovers) do
			local mover = holder.mover
			if mover and mover:IsVisible() and not handles[mover] then
				CreateHandle(mover)
			end
		end
	end
	for mover, handle in pairs(handles) do
		handle:SetShown(selected[mover] ~= nil or (ctrl and mover:IsVisible()))
	end
end

local function Clear()
	M:StopDrag(false)
	for mover in pairs(selected) do
		handles[mover].mark:Hide()
	end
	wipe(selected)
	count = 0
	M.bounds = nil
	UpdateCount()
	RefreshHandles()
end

local function PositionBar()
	local bar, popup = M.bar, E.MoverPopupWindow
	local bottom = popup:GetBottom()
	bar:ClearAllPoints()
	if bottom and bottom < bar:GetHeight() + E:Scale(4) then
		bar:Point('BOTTOMLEFT', popup, 'TOPLEFT', 0, 18)
		bar:Point('BOTTOMRIGHT', popup, 'TOPRIGHT', 0, 18)
	else
		bar:Point('TOPLEFT', popup, 'BOTTOMLEFT', 0, -4)
		bar:Point('TOPRIGHT', popup, 'BOTTOMRIGHT', 0, -4)
	end
end

function M:UpdateTools()
	local bar = self.bar
	local shown = count >= 2 or #self.undo > 0 or #self.redo > 0
	if bar.tools:IsShown() ~= shown then
		bar.tools:SetShown(shown)
		bar:Height(shown and 59 or 32)
		PositionBar()
	end
	bar.undo:SetEnabled(#self.undo > 0)
	bar.redo:SetEnabled(#self.redo > 0)
	for _, button in ipairs(bar.arrange) do
		local enabled = count >= 2 and (button.alignment or count >= 3 and self.bounds and self.bounds[button.axis].space >= 0)
		button:SetEnabled(enabled and true or false)
		button:SetAlpha(enabled and 1 or 0.4)
	end
end

local function ToolHelp(button)
	GameTooltip:SetOwner(button, 'ANCHOR_BOTTOM')
	GameTooltip:AddLine(button.help, 1, 1, 1, true)
	GameTooltip:Show()
end

local function Tool(parent, x, width, help, click)
	local button = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
	button:Size(width, 22)
	button:Point('LEFT', x, 0)
	button.help = help
	button:SetScript('OnEnter', ToolHelp)
	button:SetScript('OnLeave', GameTooltip_Hide)
	button:SetScript('OnClick', click)
	E:GetModule('Skins'):HandleButton(button)
	return button
end

local function Arrange(button)
	M:Arrange(button.axis, button.alignment)
end

-- Each glyph shows the chosen reference line and two unequal frames.
local function Rect(button, x, y, width, height, line)
	local texture = button:CreateTexture(nil, 'OVERLAY')
	texture:Size(width, height)
	texture:Point('CENTER', x, y)
	if line then texture:SetColorTexture(1, 0.82, 0) else texture:SetColorTexture(0.9, 0.9, 0.9) end
end

local function ArrangeButton(bar, x, label, axis, alignment)
	local button = Tool(bar.tools, x, 28, label, Arrange)
	button.axis, button.alignment = axis, alignment
	bar.arrange[#bar.arrange + 1] = button
	if not alignment then
		for offset = -6, 6, 6 do
			if axis == 'x' then Rect(button, offset, 0, 3, 12, offset == 0)
			else Rect(button, 0, offset, 12, 3, offset == 0) end
		end
	elseif axis == 'x' then
		Rect(button, 0, 3, 12, 4)
		Rect(button, (alignment - 0.5) * 6, -3, 6, 4)
		Rect(button, (alignment - 0.5) * 14, 0, 1, 15, true)
	else
		Rect(button, -3, 0, 4, 12)
		Rect(button, 3, (alignment - 0.5) * 6, 4, 6)
		Rect(button, 0, (alignment - 0.5) * 14, 15, 1, true)
	end
end

local function CreateTools(bar)
	local tools = CreateFrame('Frame', nil, bar)
	tools:Point('BOTTOMLEFT', 5, 5)
	tools:Size(380, 22)
	tools:Hide()
	bar.tools, bar.arrange = tools, {}
	bar.undo = Tool(tools, 0, 55, L["SNL_MOVER_UNDO_DESC"], function() M:RestoreMove(false) end)
	bar.redo = Tool(tools, 58, 55, L["SNL_MOVER_REDO_DESC"], function() M:RestoreMove(true) end)
	bar.undo.Text:SetText(L["SNL_MOVER_UNDO"])
	bar.redo.Text:SetText(L["SNL_MOVER_REDO"])
	ArrangeButton(bar, 122, L["SNL_MOVER_LEFT"], 'x', 0)
	ArrangeButton(bar, 153, L["SNL_MOVER_CENTER"], 'x', 0.5)
	ArrangeButton(bar, 184, L["SNL_MOVER_RIGHT"], 'x', 1)
	ArrangeButton(bar, 220, L["SNL_MOVER_TOP"], 'y', 1)
	ArrangeButton(bar, 251, L["SNL_MOVER_MIDDLE"], 'y', 0.5)
	ArrangeButton(bar, 282, L["SNL_MOVER_BOTTOM"], 'y', 0)
	ArrangeButton(bar, 321, L["SNL_MOVER_SPACE_X"], 'x')
	ArrangeButton(bar, 352, L["SNL_MOVER_SPACE_Y"], 'y')
end

local function Open(bar)
	M.open = true
	PositionBar()
	bar.hint:SetFormattedText(L["SNL_MOVER_HINT"], E.media.hexvaluecolor)
	bar:RegisterEvent('MODIFIER_STATE_CHANGED')
	bar:RegisterEvent('PLAYER_REGEN_DISABLED')
	RefreshHandles()
	UpdateCount()
end

local function Close(bar)
	M.open = false
	bar:UnregisterEvent('MODIFIER_STATE_CHANGED')
	bar:UnregisterEvent('PLAYER_REGEN_DISABLED')
	Clear()
	M:ClearHistory()
end

local function OnEvent(bar, event, key)
	if event == 'PLAYER_REGEN_ENABLED' then
		M:RestorePositions()
	elseif event == 'PLAYER_REGEN_DISABLED' then
		Close(bar)
	elseif key == 'LCTRL' or key == 'RCTRL' then
		RefreshHandles()
	end
end

local function ShowHelp(bar)
	GameTooltip:SetOwner(bar, 'ANCHOR_BOTTOM')
	GameTooltip:AddLine(SNL.Title)
	GameTooltip:AddLine(L["SNL_MOVER_HELP"], 1, 1, 1, true)
	GameTooltip:Show()
end

local function Attach()
	local popup = E.MoverPopupWindow
	if M.bar or not popup then return end

	local bar = CreateFrame('Frame', nil, popup)
	M.bar = bar
	bar:Height(32)
	bar:SetTemplate('Transparent')
	bar:EnableMouse(true)

	local clear = CreateFrame('Button', nil, bar, 'UIPanelButtonTemplate')
	clear:Size(70, 22)
	clear:Point('TOPRIGHT', -5, -5)
	clear.Text:SetText(L["SNL_MOVER_CLEAR"])
	clear:SetScript('OnClick', Clear)
	E:GetModule('Skins'):HandleButton(clear)
	bar.clear = clear

	local label = bar:CreateFontString(nil, 'OVERLAY')
	label:FontTemplate()
	label:Point('RIGHT', clear, 'LEFT', -12, 0)
	label:SetTextColor(1, 0.82, 0)
	bar.count = label

	local hint = bar:CreateFontString(nil, 'OVERLAY')
	hint:FontTemplate()
	hint:Point('LEFT', bar, 'TOPLEFT', 10, -16)
	hint:Point('RIGHT', label, 'LEFT', -6, 0)
	hint:SetJustifyH('LEFT')
	hint:SetWordWrap(false)
	bar.hint = hint
	CreateTools(bar)

	bar:SetScript('OnEnter', ShowHelp)
	bar:SetScript('OnLeave', GameTooltip_Hide)
	bar:SetScript('OnShow', Open)
	bar:SetScript('OnHide', Close)
	bar:SetScript('OnEvent', OnEvent)
	popup.header:HookScript('OnMouseUp', PositionBar)
	if bar:IsVisible() then Open(bar) end
end

function M:ForUpdateAll()
	if self.open then
		Clear()
		self:ClearHistory()
	end
end

function M:Initialize()
	if not E.CreateMoverPopup then return end
	hooksecurefunc(E, 'CreateMoverPopup', Attach)
	hooksecurefunc(E, 'ToggleMovers', function(_, show)
		if not M.open then return end
		if show then RefreshHandles() else Clear() end
	end)
	hooksecurefunc(E, 'ResetMovers', function()
		if M.open then M:ClearHistory() end
		if count > 0 then
			M:StopDrag(false)
			M:Measure()
			M:UpdateTools()
		end
	end)
	hooksecurefunc(E, 'NudgeMover', function(_, dx, dy)
		if count > 0 then M:Nudge(dx, dy) end
	end)
	Attach()
end

SNL:RegisterModule(M:GetName())
