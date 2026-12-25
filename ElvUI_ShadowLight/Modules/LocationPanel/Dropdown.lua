local SNL, T, E = unpack(ElvUI_ShadowLight)
local DD = SNL.Dropdowns

DD.RegisteredMenus = {}

--Cache global variables
local tinsert, format = tinsert, format
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local GetTime = GetTime

--WoW API / Variables
local CreateFrame = CreateFrame
local RegisterStateDriver = RegisterStateDriver
local ToggleFrame = ToggleFrame
local GetCursorPosition, GetScreenHeight = GetCursorPosition, GetScreenHeight
local PREVIOUS, NEXT = PREVIOUS, NEXT
local DAY_ONELETTER_ABBR, HOUR_ONELETTER_ABBR = DAY_ONELETTER_ABBR, HOUR_ONELETTER_ABBR
local MINUTE_ONELETTER_ABBR, SECOND_ONELETTER_ABBR = MINUTE_ONELETTER_ABBR, SECOND_ONELETTER_ABBR
local C_Spell_GetSpellCooldown = C_Spell and C_Spell.GetSpellCooldown or GetSpellCooldown
local GetItemCooldown = C_Item and C_Item.GetItemCooldown or C_Container and C_Container.GetItemCooldown or C_Spell and C_Spell.GetItemCooldown or GetItemCooldown

--Global variables that we don't cache, list them here for the mikk's Find Globals script
-- GLOBALS: UIParent, UISpecialFrames
local _G = _G

local PADDING, GAP, ARROW_SIZE = 9, 5, 10
local ARROW_ROTATION = { LEFT = math.pi / 2, RIGHT = -math.pi / 2, DOWN = math.pi }
local ACTION_ATTRIBUTES = { 'type', 'item', 'spell', 'toy', 'macrotext' }

local pendingHides = setmetatable({}, { __mode = 'k' })

function DD:GetCooldownSeconds(kind, id)
	local query = kind == 'Item' and GetItemCooldown or kind == 'Spell' and C_Spell_GetSpellCooldown
	if not query then
		return
	end
	local start, duration = query(id)
	if E:IsSecretValue(start) then
		return
	end
	if type(start) == 'table' then
		start, duration = start.startTime, start.duration
	end
	if T.IsPublicNumber(start, 0, 2147483647) and T.IsPublicNumber(duration, 0, 2147483647) and start > 0 and duration > 0 then
		local remaining = start + duration - GetTime()
		return remaining > 0 and remaining or nil
	end
end

local cooldownIcon = [[|TInterface\FriendsFrame\StatusIcon-Away:0|t]]

function DD:FormatCooldown(seconds, style)
	local text
	if not T.IsPublicNumber(seconds, 0, 2147483647) or seconds == 0 then
		return
	elseif seconds >= 86400 then
		text = format(DAY_ONELETTER_ABBR, floor(seconds / 86400))
	elseif seconds >= 3600 then
		text = format(HOUR_ONELETTER_ABBR, floor(seconds / 3600))
	elseif seconds >= 60 then
		text = format(MINUTE_ONELETTER_ABBR, floor(seconds / 60))
	else
		text = format(SECOND_ONELETTER_ABBR, ceil(seconds))
	end
	if style == 'ICON_FIRST' then return cooldownIcon .. ' ' .. text end
	if style == 'ICON_LAST' then return text .. ' ' .. cooldownIcon end
	return text
end

function DD:GetCooldown(kind, id)
	return self:FormatCooldown(self:GetCooldownSeconds(kind, id))
end

function DD:HideMenu(menu)
	if InCombatLockdown() then
		pendingHides[menu] = menu.snlDropdownGeneration or 0
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'FlushPendingHides')
		return false, 'combat'
	end
	pendingHides[menu] = nil
	menu:Hide()
	if not next(pendingHides) then
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
	end
	return true
end

function DD:FlushPendingHides()
	if InCombatLockdown() then
		return
	end
	self:UnregisterEvent('PLAYER_REGEN_ENABLED')
	for menu, expected in pairs(pendingHides) do
		pendingHides[menu] = nil
		if expected == (menu.snlDropdownGeneration or 0) then
			menu:Hide()
		end
	end
end

local function ResetButton(btn)
	-- Lua metadata is not the secure action. Every reused row, including titles
	-- and submenu entries, must release the previous action before reassignment.
	for _, name in ipairs(ACTION_ATTRIBUTES) do
		btn:SetAttribute(name, nil)
	end
	if btn.UseTooltip and _G.GameTooltip:IsOwned(btn) then
		_G.GameTooltip:Hide()
	end
	btn.hoverTex:Hide()
	btn.keepOpen, btn.expires = nil, nil
	btn.UseTooltip, btn.func, btn.secure, btn.TooltipText, btn.nohighlight = false, nil, nil, nil, nil
end

local function SetAction(btn, action)
	local kind, id = action.buttonType, action.ID
	if kind == 'macro' and T.PublicText(id) then
		btn:SetAttribute('macrotext', id)
	elseif not T.IsPublicInteger(id, 1, 2147483647) then
		return
	elseif kind == 'item' and action.isToy then
		kind = 'toy'
		btn:SetAttribute(kind, id)
	elseif kind == 'item' then
		btn:SetAttribute(kind, 'item:' .. id)
	elseif kind == 'spell' then
		btn:SetAttribute(kind, id)
	else
		return
	end
	btn:SetAttribute('type', kind)
	btn.secure = action
end

local function OnMouseUp(btn, mouse)
	if (mouse and mouse ~= 'LeftButton') or (btn.nohighlight and not btn.func and not btn.secure) then
		return
	end
	local menu = btn:GetParent()
	if InCombatLockdown() then
		DD:HideMenu(menu)
		return
	end
	local expected = menu.snlDropdownGeneration or 0
	if btn.keepOpen then
		-- Finish the click before a page or category can rebind the secure row.
		local callback = btn.func
		E:Delay(0, function()
			if menu:IsShown() and expected == menu.snlDropdownGeneration then
				if InCombatLockdown() then
					DD:HideMenu(menu)
				else
					callback()
				end
			end
		end)
		return
	elseif btn.func then
		btn.func()
	end
	E:Delay(0.1, function()
		if expected == (menu.snlDropdownGeneration or 0) then
			DD:HideMenu(menu)
		end
	end)
end

local function OnEnter(btn)
	if not btn.nohighlight then
		btn.hoverTex:Show()
	end
	if btn.UseTooltip then
		_G.GameTooltip:SetOwner(btn, 'ANCHOR_BOTTOMLEFT', -9)
		if btn.TooltipText then
			_G.GameTooltip:SetText(btn.TooltipText)
		elseif btn.secure and btn.secure.isToy and _G.GameTooltip.SetToyByItemID then
			_G.GameTooltip:SetToyByItemID(btn.secure.ID)
		elseif btn.secure and btn.secure.buttonType == 'item' then
			if _G.GameTooltip.SetItemByID then
				_G.GameTooltip:SetItemByID(btn.secure.ID)
			else
				_G.GameTooltip:SetHyperlink('item:' .. btn.secure.ID)
			end
		elseif btn.secure and btn.secure.buttonType == 'spell' then
			if _G.GameTooltip.SetSpellByID then
				_G.GameTooltip:SetSpellByID(btn.secure.ID)
			else
				_G.GameTooltip:SetHyperlink('spell:' .. btn.secure.ID)
			end
		end
		_G.GameTooltip:Show()
	end
end

local function OnLeave(btn)
	if btn.UseTooltip and _G.GameTooltip:IsOwned(btn) then
		_G.GameTooltip:Hide()
	end
	btn.hoverTex:Hide()
end

local function CreateListButton(frame)
	local button = CreateFrame('Button', nil, frame, 'SecureActionButtonTemplate')

	button:RegisterForClicks('LeftButtonUp')
	button:SetAttribute('useOnKeyDown', false)
	button.hoverTex = button:CreateTexture(nil, 'BACKGROUND')
	button.hoverTex:SetAllPoints()
	button.hoverTex:SetColorTexture(1, 1, 1, .1)
	button.hoverTex:Hide()

	button.icon = button:CreateTexture(nil, 'ARTWORK')
	button.icon:Point('LEFT')
	button.arrow = button:CreateTexture(nil, 'ARTWORK')
	button.arrow:SetTexture(E.Media.Textures.ArrowUp)
	button.arrow:Size(ARROW_SIZE)
	button.rule = button:CreateTexture(nil, 'ARTWORK')
	button.rule:Height(1)
	button.text = button:CreateFontString(nil, 'OVERLAY')
	button.text:SetWordWrap(false)
	button.detail = button:CreateFontString(nil, 'OVERLAY')
	button.detail:SetJustifyH('RIGHT')
	button.detail:SetWordWrap(false)
	button.detail:Point('RIGHT')

	button:EnableMouse(true)
	button:SetScript('OnEnter', OnEnter)
	button:SetScript('OnLeave', OnLeave)
	button:SetScript('OnHide', OnLeave)
	DD:SecureHookScript(button, 'OnMouseUp', OnMouseUp)

	return button
end

local function PageButton(label, arrow, page, list, frame, width, justify)
	return {
		text = label,
		arrow = arrow,
		keepOpen = true,
		func = function()
			frame.snlDropdownGeneration = frame.snlDropdownGeneration + 1
			SNL:DropdownList(list, frame, width, justify, page, frame.snlDropdownStarted)
		end,
	}
end

local function RowHeight(entry, settings)
	if entry and entry.title then
		return max(settings.headerFontSize + 6, settings.fontSize + 4)
	elseif entry and (entry.icon or entry.secure) then
		return max(settings.iconSize + 2, settings.fontSize + 6)
	end
	return max(ARROW_SIZE + 4, settings.fontSize + 6)
end

local function MenuPage(list, frame, width, justify, page, settings)
	local available = (frame.snlDropdownHeight or GetScreenHeight()) - 2 * E:Scale(PADDING)
	local heights, total, tallest = {}, 0, 0
	for i, entry in ipairs(list) do
		local size = E:Scale(RowHeight(entry, settings)) + (i > 1 and entry.title and E:Scale(GAP) or 0)
		heights[i], total, tallest = size, total + size, max(tallest, size)
	end
	if total <= available or #list == 0 or not list[#list].ending then
		frame.snlDropdownPage = 1
		return list, 1
	end

	-- Reserve Back, the submenu title, both page controls and Close.
	local header = list[1].back and 2 or 0
	local reserve = 2 * E:Scale(RowHeight(nil, settings)) + heights[#list]
	for i = 1, header do reserve = reserve + heights[i] end
	local capacity = max(tallest, available - reserve)
	local starts, used = { header + 1 }, 0
	for i = header + 1, #list - 1 do
		-- Leave space for the first entry below an expanded heading.
		local extra = list[i].title and not list[i + 1].title and heights[i + 1] or 0
		if used > 0 and used + heights[i] + extra > capacity then
			tinsert(starts, i)
			used = 0
		end
		used = used + heights[i]
	end

	page = min(page or 1, #starts)
	frame.snlDropdownPage = page
	local visible = {}
	for i = 1, header do
		tinsert(visible, list[i])
	end
	if page > 1 then
		tinsert(visible, PageButton(PREVIOUS, 'LEFT', page - 1, list, frame, width, justify))
	end
	for i = starts[page], (starts[page + 1] or #list) - 1 do
		tinsert(visible, list[i])
	end
	if page < #starts then
		local label = format('%s (%d/%d)', NEXT, page, #starts)
		tinsert(visible, PageButton(label, 'RIGHT', page + 1, list, frame, width, justify))
	end
	tinsert(visible, list[#list])
	return visible, #starts
end

local function NameColor(entry, settings)
	local kind = settings.colorType
	if entry.title or entry.back or entry.keepOpen then
		return settings.headerColor
	elseif kind == 'CUSTOM' then
		return settings.customColor
	elseif kind == 'CLASS' then
		return E.myClassColor
	elseif kind == 'VALUE' then
		return E.media.rgbvaluecolor
	elseif kind == 'QUALITY' and T.IsPublicInteger(entry.quality, 0, 10) then
		return E:GetQualityColor(entry.quality)
	end
end

local function SetArrow(btn, direction, color)
	local arrow = btn.arrow
	if not direction then
		arrow:Hide()
		return
	end
	arrow:ClearAllPoints()
	arrow:Point(direction == 'LEFT' and 'LEFT' or 'RIGHT')
	arrow:SetRotation(ARROW_ROTATION[direction] or 0)
	arrow:SetVertexColor(color.r, color.g, color.b)
	arrow:Show()
end

local function UpdateCooldown(btn, now)
	local remaining = DD:FormatCooldown(btn.expires - now, E.db.snl.locationPanel.travel.cdFormat)
	if remaining then
		if btn.detail:GetText() ~= remaining then btn.detail:SetText(remaining) end
		return true
	end
	btn.expires = nil
	btn.detail:Hide()
	btn.text:Point('RIGHT', btn, 'RIGHT')
	btn.text:SetAlpha(1)
	btn.icon:SetAlpha(1)
end

local function OnUpdate(frame, elapsed)
	frame.cooldownElapsed = frame.cooldownElapsed + elapsed
	if frame.cooldownElapsed < .5 or InCombatLockdown() then
		return
	end
	frame.cooldownElapsed = 0
	local active, now = false, GetTime()
	for _, btn in ipairs(frame.buttons) do
		if btn.expires and UpdateCooldown(btn, now) then
			active = true
		end
	end
	if not active then
		frame:SetScript('OnUpdate', nil)
	end
end

local function RowInsets(entry, settings)
	local left, right = 0, 0
	if entry.icon or entry.secure then
		left = settings.iconSize + GAP
	end
	if entry.arrow == 'LEFT' then
		left = ARROW_SIZE + GAP
	elseif entry.arrow then
		right = ARROW_SIZE + GAP
	end
	return left, right
end

local function StringWidth(measure, text)
	measure:SetText(text)
	return measure:GetStringWidth()
end

-- Measure unconstrained labels across all pages, so the frame stays put on Next.
local function MenuWidth(frame, list, pages, settings, width)
	local padding = 2 * E:Scale(PADDING)
	if not frame.measure then
		frame.measure = frame:CreateFontString(nil, 'OVERLAY')
		frame.measure:Hide()
		frame.headerMeasure = frame:CreateFontString(nil, 'OVERLAY')
		frame.headerMeasure:Hide()
	end
	local measure, header = frame.measure, frame.headerMeasure
	measure:FontTemplate(settings.font, settings.fontSize, settings.fontOutline)
	-- Leave enough room for a countdown changing from 1m to 59s.
	frame.cooldownWidth = max(StringWidth(measure, DD:FormatCooldown(59, settings.cdFormat)), StringWidth(measure, DD:FormatCooldown(59 * 60, settings.cdFormat)))
	if width and width ~= 'auto' then
		return min(E.screenWidth, max(width, padding + E:Scale(settings.iconSize + ARROW_SIZE + 4 * GAP)))
	end
	local maximum = E:Scale(135)
	header:FontTemplate(settings.headerFont, settings.headerFontSize, settings.headerFontOutline)
	if pages > 1 then
		local nextPage = format('%s (%d/%d)', NEXT, pages - 1, pages)
		maximum = max(maximum, max(StringWidth(measure, PREVIOUS), StringWidth(measure, nextPage)) + E:Scale(ARROW_SIZE + GAP))
	end
	for _, entry in ipairs(list) do
		local left, right = RowInsets(entry, settings)
		local size = E:Scale(left) + E:Scale(right) + StringWidth(entry.title and header or measure, entry.text)
		local detail = entry.detail or DD:FormatCooldown(entry.cooldown, settings.cdFormat)
		if detail then
			size = size + max(StringWidth(measure, detail), entry.detail and 0 or frame.cooldownWidth) + E:Scale(2 * GAP)
		end
		maximum = max(maximum, size)
	end
	return min(E.screenWidth, ceil(maximum + padding) + E:Scale(2))
end

local function StyleButton(btn, entry, settings, justify, width, started, now)
	local text, detail = btn.text, btn.detail
	local left, right = RowInsets(entry, settings)
	local space = width - E:Scale(left) - E:Scale(right)
	local color = NameColor(entry, settings)
	text:ClearAllPoints()
	if entry.title then
		text:FontTemplate(settings.headerFont, settings.headerFontSize, settings.headerFontOutline)
	else
		text:FontTemplate(settings.font, settings.fontSize, settings.fontOutline)
	end
	text:SetJustifyH(entry.ending and 'CENTER' or entry.title and 'LEFT' or justify or 'LEFT')
	text:SetText(entry.text)
	if color then
		text:SetTextColor(color.r, color.g, color.b)
	else
		text:SetTextColor(1, 1, 1)
	end
	local labelWidth = text:GetStringWidth()
	text:Point('LEFT', btn, 'LEFT', left, 0)

	if entry.icon then
		btn.icon:Size(settings.iconSize)
		btn.icon:SetTexture(entry.icon)
		if settings.cropIcons then
			btn.icon:SetTexCoords()
		else
			btn.icon:SetTexCoord(0, 1, 0, 1)
		end
		btn.icon:Show()
	else
		btn.icon:Hide()
	end
	SetArrow(btn, entry.arrow, settings.headerColor)

	local remaining = T.IsPublicNumber(entry.cooldown, 0, 2147483647) and started + entry.cooldown - now
	local cooldown = DD:FormatCooldown(remaining, settings.cdFormat)
	local alpha = cooldown and settings.cooldownMode == 'DIM' and .55 or 1
	text:SetAlpha(alpha)
	btn.icon:SetAlpha(alpha)
	btn.rule:Hide()
	if cooldown or entry.detail then
		detail:FontTemplate(settings.font, settings.fontSize, settings.fontOutline)
		detail:SetWidth(0)
		detail:SetText(cooldown or entry.detail)
		local size = detail:GetStringWidth()
		if cooldown then
			btn.expires = started + entry.cooldown
			local c = settings.cooldownColor
			detail:SetTextColor(c.r, c.g, c.b)
			size = max(size, btn:GetParent().cooldownWidth)
		else
			detail:SetTextColor(1, 1, 1)
		end
		local limit = ceil(size)
		if limit + labelWidth + E:Scale(GAP) > space then
			limit = min(limit, space * .6)
			if entry.detail and not btn.TooltipText then btn.TooltipText = entry.text .. '  ' .. entry.detail end
		end
		detail:SetWidth(limit)
		detail:Show()
		text:Point('RIGHT', detail, 'LEFT', -GAP, 0)
	else
		detail:Hide()
		text:Point('RIGHT', btn, 'RIGHT', -right, 0)
		if entry.title and not entry.ending and labelWidth + E:Scale(3 * GAP) < space then
			btn.rule:SetColorTexture(color.r, color.g, color.b, .28)
			btn.rule:SetPoint('LEFT', btn, 'LEFT', labelWidth + E:Scale(GAP), 0)
			btn.rule:Point('RIGHT', btn, 'RIGHT', -right, 0)
			btn.rule:Show()
		elseif not btn.secure and not btn.TooltipText and labelWidth > space then
			btn.TooltipText = entry.text
		end
	end
	btn.UseTooltip = btn.TooltipText or (entry.UseTooltip and btn.secure)
end

function SNL:DropdownList(list, frame, customWidth, justify, page, started)
	if InCombatLockdown() then
		return false, 'combat'
	end
	local settings = E.db.snl.locationPanel.travel
	local padding = 2 * E:Scale(PADDING)
	local visible, pages = MenuPage(list, frame, customWidth, justify, page, settings)
	local width = MenuWidth(frame, list, pages, settings, customWidth)
	local now, ticking, height = GetTime(), false, padding
	frame.snlDropdownStarted = started or now
	frame:SetWidth(width)

	for i = #visible + 1, #frame.buttons do
		local btn = frame.buttons[i]
		ResetButton(btn)
		btn.text:SetText('')
		btn:Hide()
	end
	for i, entry in ipairs(visible) do
		local btn = frame.buttons[i] or CreateListButton(frame)
		frame.buttons[i] = btn
		ResetButton(btn)
		btn.func, btn.nohighlight, btn.TooltipText = entry.func, entry.nohighlight, entry.TooltipText
		btn.keepOpen = entry.func and (entry.keepOpen or (entry.title and not entry.ending))
		if entry.secure then
			SetAction(btn, entry.secure)
		end
		StyleButton(btn, entry, settings, justify, width - padding, frame.snlDropdownStarted, now)
		if btn.expires then ticking = true end
		local size = RowHeight(entry, settings)
		btn:Height(size)
		height = height + E:Scale(size)
		if i == 1 then
			btn:Point('TOPLEFT', frame, 'TOPLEFT', PADDING, -PADDING)
			btn:Point('TOPRIGHT', frame, 'TOPRIGHT', -PADDING, -PADDING)
		else
			local previous = frame.buttons[i - 1]
			local gap = entry.title and GAP or 0
			height = height + E:Scale(gap)
			btn:Point('TOPLEFT', previous, 'BOTTOMLEFT', 0, -gap)
			btn:Point('TOPRIGHT', previous, 'BOTTOMRIGHT', 0, -gap)
		end
		btn:Show()
	end

	frame:SetHeight(height)
	frame.cooldownElapsed = 0
	frame:SetScript('OnUpdate', ticking and OnUpdate or nil)
end

function SNL:DropDown(list, frame, MenuAnchor, FramePoint, xOffset, yOffset, parent, customWidth, justify)
	if InCombatLockdown() then
		return false, 'combat'
	end
	frame.snlDropdownGeneration = (frame.snlDropdownGeneration or 0) + 1
	pendingHides[frame] = nil
	if not next(pendingHides) then
		DD:UnregisterEvent('PLAYER_REGEN_ENABLED')
	end
	if not frame.buttons then
		frame.buttons = {}
		frame:SetFrameStrata('DIALOG')
		frame:SetClampedToScreen(true)
		tinsert(UISpecialFrames, frame:GetName())
		frame:Hide()
	end
	if not frame:IsShown() then
		xOffset = xOffset or 0
		yOffset = yOffset or 0

		local screenHeight = GetScreenHeight()
		frame.snlDropdownHeight = screenHeight
		if not parent then
			FramePoint = 'CURSOR'
		elseif parent ~= UIParent then
			local above = FramePoint == 'TOP'
			local edge = above and parent:GetTop() or parent:GetBottom()
			if T.IsPublicNumber(edge, 0, screenHeight) then
				frame.snlDropdownHeight = (above and screenHeight - edge or edge) - math.abs(E:Scale(yOffset))
			end
		end
		SNL:DropdownList(list, frame, customWidth, justify)

		frame:ClearAllPoints()
		if FramePoint == 'CURSOR' then
			local UIScale = UIParent:GetScale()
			local x, y = GetCursorPosition()
			x = x / UIScale
			y = y / UIScale
			frame:SetPoint(MenuAnchor, UIParent, 'BOTTOMLEFT', x + E:Scale(xOffset), y + E:Scale(yOffset))
		else
			frame:Point(MenuAnchor, parent, FramePoint, xOffset, yOffset)
		end
	end
	ToggleFrame(frame)
end

function DD:HideMenus()
	for _, menu in pairs(DD.RegisteredMenus) do
		DD:HideMenu(menu)
	end
end

function DD:RegisterMenu(menu)
	local name = menu:GetName()
	if name then
		if not next(self.RegisteredMenus) then
			self:RegisterEvent('LOADING_SCREEN_DISABLED', 'HideMenus')
		end
		-- Let WoW close the secure menu in combat. Only a click should reopen it.
		RegisterStateDriver(menu, 'visibility', '[combat] hide')
		self.RegisteredMenus[name] = menu
	else
		SNL:Print('Dropdown not registered. Please check if it has a name.')
	end
end
