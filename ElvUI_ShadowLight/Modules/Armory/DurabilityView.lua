local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local View = {}
SNL.ArmoryDurabilityView = View
local slots = {
	[1] = 'HeadSlot',
	[2] = 'NeckSlot',
	[3] = 'ShoulderSlot',
	[5] = 'ChestSlot',
	[6] = 'WaistSlot',
	[7] = 'LegsSlot',
	[8] = 'FeetSlot',
	[9] = 'WristSlot',
	[10] = 'HandsSlot',
	[11] = 'Finger0Slot',
	[12] = 'Finger1Slot',
	[13] = 'Trinket0Slot',
	[14] = 'Trinket1Slot',
	[15] = 'BackSlot',
	[16] = 'MainHandSlot',
	[17] = 'SecondaryHandSlot',
	[18] = 'RangedSlot',
}
local entries = {}
local hooked = setmetatable({}, { __mode = 'k' })
local hoverEntries = {}
local emptyLayout = {}
local function Layout()
	return SNL.ArmorySlotLayout
end
local function Public(value)
	return Layout() and Layout():Public(value)
end
local function Table(value)
	return Public(value) and type(value) == 'table' and value
end
local function Number(value, fallback, low, high)
	return Layout():Number(value, fallback, low, high)
end
local function Character(which)
	return Public(which) and type(which) == 'string' and which:lower() == 'character'
end
local function HideEntry(entry)
	hoverEntries[entry.button] = nil
	if entry.label then
		entry.label:Hide()
	end
	if entry.bar then
		if hoverEntries[entry.bar] then
			hoverEntries[entry.bar] = nil
			entry.bar:SetMouseMotionEnabled(false)
		end
		entry.bar:Hide()
	end
	if entry.barLabel then
		entry.barLabel:Hide()
	end
end
local function SetBarVisible(entry, visible)
	-- The bar owns the text, so only fade its fill and background.
	local alpha = visible and 1 or 0
	local fill = entry.bar:GetStatusBarTexture()
	if fill then
		fill:SetAlpha(alpha)
	end
	entry.background:SetAlpha(alpha)
end
local function IsHovered(frame)
	local isOver = frame.IsMouseMotionFocus or frame.IsMouseOver
	local over = isOver and isOver(frame)
	return Public(over) and over == true
end
local function SetHovered(frame, hovered)
	local entry = hoverEntries[frame]
	if not entry then
		return
	end
	-- A bar can overlap its slot. Leaving one should keep the other active.
	if not hovered then
		local other = frame == entry.bar and entry.button or entry.bar
		hovered = hoverEntries[other] == entry and IsHovered(other)
	end
	if entry.hoverBar then
		SetBarVisible(entry, hovered)
	end
	if entry.hoverLabel then
		entry.hoverLabel:SetShown(hovered)
	end
end
local function OnEnter(frame)
	SetHovered(frame, true)
end
local function OnLeave(frame)
	SetHovered(frame, false)
end
local function TrackHover(frame, entry)
	if not hooked[frame] then
		frame:HookScript('OnEnter', OnEnter)
		frame:HookScript('OnLeave', OnLeave)
		frame:HookScript('OnHide', OnLeave)
		hooked[frame] = true
	end
	hoverEntries[frame] = entry
end
local function Visibility(percent, threshold, mouseover)
	-- 100 keeps the usual mouseover rules. Lower thresholds pin damaged gear.
	if percent == 0 or (threshold < 100 and percent <= threshold) then
		return 'ALWAYS'
	elseif Public(mouseover) and mouseover == true then
		return 'HOVER'
	elseif threshold == 100 then
		return 'ALWAYS'
	end
end
local function ShowEntry(entry, bar, label, barVisibility, textVisibility)
	local button = entry.button
	local canHover = type(button.HookScript) == 'function'
	entry.hoverBar = canHover and barVisibility == 'HOVER'
	entry.hoverLabel = canHover and textVisibility == 'HOVER' and label

	if bar then
		if not entry.hoverBar then
			SetBarVisible(entry, barVisibility ~= nil)
		end
		bar:Show()
	end
	if label and not entry.hoverLabel then
		label:Show()
	end
	if not entry.hoverBar and not entry.hoverLabel then
		return
	end

	TrackHover(button, entry)
	if bar then
		-- The frame still receives motion when its fill and background are transparent.
		TrackHover(bar, entry)
		bar:SetMouseMotionEnabled(true)
		bar:SetMouseClickEnabled(false)
	end
	SetHovered(button, IsHovered(button))
end
function View:Hide(which)
	if not Character(which) then
		return false, 'unsupported-page'
	end
	for _, entry in pairs(entries) do
		HideEntry(entry)
	end
	return true
end
local function TexturePath(name)
	local lsm = E.LSM or E.Libs and E.Libs.LSM
	if lsm and type(lsm.Fetch) == 'function' then
		local ok, path = pcall(lsm.Fetch, lsm, 'statusbar', name, true)
		if ok and Public(path) and type(path) == 'string' and path ~= '' then
			return path
		end
	end
end
function View:BarTexture(name)
	if Public(name) and type(name) == 'string' and name ~= '' and name ~= 'THEME' and name ~= 'ElvUI Norm' then
		local path = TexturePath(name)
		if path then
			return name, path
		end
	end
	local path = TexturePath('ElvUI Norm')
	if path then
		return 'ElvUI Norm', path
	end
	return 'Blizzard', 'Interface\\TargetingFrame\\UI-StatusBar'
end
local function Style(label, parent, config, settings, barMode, r, g, b)
	local size = Number(settings.fontSize, 10, 6, 32)
	Layout():ApplyTextFont(label, config, size)
	label:Size(Number(settings.textWidth, 96, 20, 240), size + 4)
	label:SetWordWrap(false)
	label:ClearAllPoints()
	local placement = Table(settings[barMode and 'barText' or 'textOnly']) or {}
	local anchor = Public(placement.anchor) and placement.anchor
	if not Layout().Points[anchor] then
		anchor = barMode and 'CENTER' or 'TOP'
	end
	label:Point(anchor, parent, anchor, Number(placement.xOffset, 0, -300, 300), Number(placement.yOffset, barMode and 0 or -2, -300, 300))
	Layout():ApplyTextRotation(label, placement.rotation)
	if type(label.SetTextColor) == 'function' then
		if Public(config.colorText) and config.colorText == true then
			label:SetTextColor(r, g, b)
		else
			label:SetTextColor(1, 1, 1)
		end
	end
end
local function Label(parent)
	local label = parent:CreateFontString(nil, 'OVERLAY')
	if type(label.EnableMouse) == 'function' then
		label:EnableMouse(false)
	end
	return label
end
local function Bar(entry)
	if entry.bar then
		return entry.bar
	end
	if InCombatLockdown() and entry.button:IsProtected() then
		return
	end
	local bar = _G.CreateFrame('StatusBar', nil, entry.button)
	bar:EnableMouse(false)
	if bar.SetPropagateMouseMotion then
		bar:SetPropagateMouseMotion(true)
	end
	bar:SetMinMaxValues(0, 100)
	if type(entry.button.GetFrameLevel) == 'function' then
		bar:SetFrameLevel(entry.button:GetFrameLevel() + 1)
	end
	entry.background = bar:CreateTexture(nil, 'BACKGROUND')
	entry.background:SetAllPoints()
	entry.bar = bar
	return bar
end
function View:Render(which, frame, snapshot)
	if not Layout() then
		return false, 'layout-unavailable'
	end
	if not Character(which) then
		return false, 'unsupported-page'
	end
	local allowed, reason = SNL:GetArmoryElementStatus('Character', 'durability')
	if not allowed then
		self:Hide(which)
		return false, reason
	end
	local armory = E.db.snl.armory
	local config = armory.character and Table(armory.character.durability)
	if not config or not Public(config.enable) or config.enable ~= true then
		self:Hide(which)
		return false, 'disabled'
	end
	if not frame or not Table(snapshot) or not Public(snapshot.durabilityScope) or snapshot.durabilityScope ~= 'player' or not Table(snapshot.slots) then
		self:Hide(which)
		return false, 'snapshot-unavailable'
	end
	local weapons = Table(config.weapons) or emptyLayout
	local barMode = Public(config.style) and config.style == 'BAR'
	local threshold = Number(config.threshold, 100, 0, 100)
	local texture = barMode and select(2, self:BarTexture(config.barTexture))
	for id, suffix in pairs(slots) do
		local button = _G['Character' .. suffix]
		local entry = entries[id]
		if entry then
			HideEntry(entry)
		end
		if entry and entry.button ~= button then
			entries[id], entry = nil, nil
		end
		local slot = Table(snapshot.slots[id])
		local fact = slot and Table(slot.durability)
		local percent = fact and Public(fact.state) and fact.state == 'ready' and Number(fact.percent, nil, 0, 100)
		local valid = Public(button) and button and type(button.CreateFontString) == 'function'
		if valid and type(button.IsForbidden) == 'function' then
			local ok, forbidden = pcall(button.IsForbidden, button)
			valid = ok and Public(forbidden) and forbidden == false
		end
		local settings = id < 16 and config or Table(weapons[id]) or emptyLayout
		local barSettings = barMode and Table(settings.bar)
		local barVisibility, textVisibility
		if valid and percent then
			if barMode then
				barVisibility = Visibility(percent, threshold, barSettings and barSettings.mouseover)
			end
			if not barMode or (Public(settings.showText) and settings.showText == true) then
				textVisibility = Visibility(percent, threshold, settings.mouseover)
			end
		end
		if barVisibility or textVisibility then
			if not entry then
				entry = { button = button }
				entries[id] = entry
			end
			local r, g, b = Layout():Gradient(percent, config.colors)
			local text = textVisibility and Layout():DurabilityText(fact, settings)
			if barMode then
				local bar = Bar(entry)
				if bar then
					local orientation = Layout():Apply(bar, button, id, settings.bar, { anchor = 'INSIDE', thickness = 5, gap = 2 })
					bar:SetOrientation(orientation)
					bar:SetReverseFill(barSettings and Public(barSettings.reverse) and barSettings.reverse == true or false)
					local theme = SNL.ArmoryItemLevelView and SNL.ArmoryItemLevelView:GetTheme('Character')
					bar:SetStatusBarTexture(texture)
					bar:SetStatusBarColor(r, g, b)
					bar:SetValue(percent)
					local palette = theme == 'elvui' and E.media and E.media.backdropcolor or {}
					palette = Table(palette) or {}
					entry.background:SetColorTexture(
						Number(palette.r, 0.08, 0, 1),
						Number(palette.g, 0.08, 0, 1),
						Number(palette.b, 0.08, 0, 1),
						Number(config.backgroundAlpha, 0.35, 0, 1)
					)
					local label
					if text then
						if not entry.barLabel then
							entry.barLabel = Label(bar)
						end
						label = entry.barLabel
						Style(label, bar, config, settings, true, r, g, b)
						label:SetText(text)
					end
					ShowEntry(entry, bar, label, barVisibility, textVisibility)
				end
			elseif text then
				if not entry.label then
					entry.label = Label(button)
				end
				Style(entry.label, button, config, settings, false, r, g, b)
				entry.label:SetText(text)
				ShowEntry(entry, nil, entry.label, nil, textVisibility)
			end
		end
	end
	return true
end
