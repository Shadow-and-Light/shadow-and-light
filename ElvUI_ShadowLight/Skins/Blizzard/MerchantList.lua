local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local M = SNL.MerchantCompanion
local function Clamp(value, low, high, fallback)
	return not E:IsSecretValue(value) and type(value) == 'number' and value >= low and value <= high and value % 1 == 0 and value or fallback
end
local function Label(frame)
	local label = frame:CreateFontString(nil, 'OVERLAY')
	label:SetFont(E.media.normFont or STANDARD_TEXT_FONT, 12, '')
	label:SetJustifyH('LEFT')
	return label
end
local function Font(label, primary)
	local db = E.db.snl.skins.merchant.list
	local size = Clamp(primary and db.nameSize or db.subSize, 8, 24, primary and 13 or 12)
	local skin = E.private.skins.blizzard
	local file, flags, unused
	if skin.enable and skin.merchant then
		file = E.LSM:Fetch('font', primary and db.nameFont or db.subFont)
		flags = primary and db.nameOutline or db.subOutline
	elseif GameFontHighlightSmall then
		file, unused, flags = GameFontHighlightSmall:GetFont()
	end
	flags = (flags or ''):upper()
	if flags == 'NONE' then flags = '' end
	if flags == 'MONOCHROMEOUTLINE' then flags = 'MONOCHROME,OUTLINE' end
	if flags == 'MONOCHROMETHICKOUTLINE' then flags = 'MONOCHROME,THICKOUTLINE' end
	label:SetFont(file or STANDARD_TEXT_FONT, size, flags)
end
local function Button(parent, text)
	local button = CreateFrame('Button', nil, parent, 'BackdropTemplate')
	button.text = Label(button)
	button.text:SetAllPoints()
	button.text:SetJustifyH('CENTER')
	button.text:SetText(text)
	button:SetBackdrop({ bgFile = 'Interface\\Buttons\\WHITE8X8' })
	button:SetBackdropColor(0.15, 0.15, 0.15, 0.9)
	return button
end
function M:HideTooltip()
	if not self.tooltipOwner then
		return
	end
	if GameTooltip and GameTooltip:GetOwner() == self.tooltipOwner then
		GameTooltip:Hide()
	end
	self.tooltipOwner = nil
end
function M:Tooltip(row)
	self:HideTooltip()
	if not self:Valid(row.item) or not GameTooltip or type(GameTooltip.SetMerchantItem) ~= 'function' then
		return
	end
	GameTooltip:SetOwner(row, 'ANCHOR_RIGHT')
	self.tooltipOwner = row
	GameTooltip:SetMerchantItem(row.item.index)
	GameTooltip:Show()
end
function M:CreatePanel()
	if self.panel then
		return
	end
	local panel = CreateFrame('Frame', nil, MerchantFrame, 'BackdropTemplate')
	self.panel = panel
	panel:SetClampedToScreen(true)
	panel:SetBackdrop({
		bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background',
		edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
		tile = true,
		tileSize = 16,
		edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	panel.title = Label(panel)
	panel.title:Point('TOPLEFT', 12, -12)
	panel.title:SetText(L['SNL_MERCHANT_CATALOG'])
	panel.hint = Label(panel)
	panel.hint:Point('TOPLEFT', 12, -32)
	panel.hint:SetText(L['SNL_MERCHANT_NAVIGATE'])
	panel.hint:SetWordWrap(true)
	panel.search = CreateFrame('EditBox', nil, panel, 'BackdropTemplate')
	panel.search:Point('TOPLEFT', 12, -74)
	panel.search:Point('TOPRIGHT', -12, -74)
	panel.search:Height(24)
	panel.search:SetAutoFocus(false)
	panel.search:SetMaxLetters(128)
	panel.search:SetTextInsets(6, 6, 0, 0)
	panel.search:SetBackdrop({ bgFile = 'Interface\\Buttons\\WHITE8X8' })
	panel.search:SetBackdropColor(0.05, 0.05, 0.05, 0.9)
	panel.search:SetScript('OnEscapePressed', function(edit)
		edit:ClearFocus()
	end)
	panel.search:SetScript('OnTextChanged', function(edit)
		if not self:Enabled() then
			return
		end
		self.query, self.listPage = edit:GetText(), 1
		self:QueueRefresh()
	end)
	panel.status = Label(panel)
	panel.status:Point('BOTTOMLEFT', 12, 40)
	panel.previous, panel.next = Button(panel, '<'), Button(panel, '>')
	panel.previous:Point('BOTTOMLEFT', 12, 10)
	panel.next:Point('BOTTOMRIGHT', -12, 10)
	panel.previous:Size(34, 24)
	panel.next:Size(34, 24)
	panel.page = Label(panel)
	panel.page:Point('BOTTOM', 0, 16)
	panel.previous:SetScript('OnClick', function()
		self:ChangePage(-1)
	end)
	panel.next:SetScript('OnClick', function()
		self:ChangePage(1)
	end)
	panel:EnableMouseWheel(true)
	panel:SetScript('OnMouseWheel', function(_, delta)
		if not E:IsSecretValue(delta) and type(delta) == 'number' and delta >= -100 and delta <= 100 then
			self:ChangePage(delta > 0 and -1 or 1)
		end
	end)
	panel:SetScript('OnHide', function()
		self:HideTooltip()
	end)
	panel.rows = {}
end
function M:ChangePage(delta)
	if not self:Enabled() or InCombatLockdown() or not self.snapshot then
		return
	end
	self.listPage = math.max(1, math.min(self.pages or 1, (self.listPage or 1) + delta))
	self:HideTooltip()
	self:Render()
end
function M:CreateRow(index)
	local row = CreateFrame('Button', nil, self.panel, 'BackdropTemplate')
	row:RegisterForClicks('LeftButtonUp')
	row.icon = row:CreateTexture(nil, 'ARTWORK')
	row.icon:Point('TOPLEFT', 4, -4)
	row.icon:Size(32, 32)
	row.name, row.info, row.cost = Label(row), Label(row), Label(row)
	row.name:Point('TOPLEFT', 42, -4)
	row.info:Point('TOPLEFT', 42, -22)
	row.cost:Point('TOPLEFT', 42, -38)
	row:SetScript('OnClick', function()
		self:Navigate(row.item)
	end)
	row:SetScript('OnEnter', function()
		self:Tooltip(row)
	end)
	row:SetScript('OnLeave', function()
		if self.tooltipOwner == row then
			self:HideTooltip()
		end
	end)
	row:SetBackdrop({ bgFile = 'Interface\\Buttons\\WHITE8X8' })
	row:SetBackdropColor(0.1, 0.1, 0.1, 0.5)
	self.panel.rows[index] = row
	return row
end
function M:Cost(item)
	local parts = {}
	if item.price ~= nil then
		local text
		if type(GetCoinTextureString) == 'function' then
			local ok, value = pcall(GetCoinTextureString, item.price)
			if ok then
				text = not E:IsSecretValue(value) and type(value) == 'string' and value ~= '' and value or nil
			end
		end
		parts[#parts + 1] = text or tostring(item.price) .. ' ' .. (COPPER or 'c')
	else
		parts[#parts + 1] = '?'
	end
	for _, cost in ipairs(item.costs or {}) do
		parts[#parts + 1] = tostring(cost.amount) .. ' ' .. (cost.name or cost.link)
	end
	if item.costState ~= 'ready' then
		parts[#parts + 1] = '?'
	end
	return table.concat(parts, ' + ')
end
function M:Render()
	if not self:Enabled() or InCombatLockdown() or not self:Visible() or not self.snapshot then
		self:Hide()
		return
	end
	self:CreatePanel()
	local panel, snapshot = self.panel, self.snapshot
	local db = E.db.snl.skins.merchant
	local fonts = db.list
	local width, count = Clamp(db.width, 320, 600, 420), Clamp(db.rows, 4, 12, 8)
	local height = math.max(58, Clamp(fonts.nameSize, 8, 24, 13) + 2 * Clamp(fonts.subSize, 8, 24, 12) + 16)
	local screenHeight = E.UIParent and E.UIParent:GetHeight()
	if not E:IsSecretValue(screenHeight) and type(screenHeight) == 'number' and screenHeight >= 250 and screenHeight <= 100000 then
		count = math.max(1, math.min(count, math.floor((screenHeight - 200) / height)))
	end
	panel:ClearAllPoints()
	panel:Point('TOPLEFT', MerchantFrame, 'TOPRIGHT', 8, 0)
	panel:Size(width, 164 + count * height)
	panel.hint:Width(width - 24)
	panel.hint:Height(36)
	Font(panel.title, true)
	Font(panel.hint)
	Font(panel.status)
	Font(panel.page)
	Font(panel.previous.text)
	Font(panel.next.text)
	Font(panel.search)
	local skin = E.private.skins.blizzard
	if skin.enable and skin.merchant then
		panel:SetBackdropColor(0.06, 0.06, 0.06, 0.95)
		panel:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
	else
		panel:SetBackdropColor(1, 1, 1, 1)
		panel:SetBackdropBorderColor(1, 1, 1, 1)
	end
	local result = self:FilterCatalog(snapshot, self.query)
	self.pages = math.max(1, math.ceil(#result / count))
	self.listPage = math.max(1, math.min(self.listPage or 1, self.pages))
	for index = 1, math.max(count, #panel.rows) do
		local row = panel.rows[index]
		local item = index <= count and result[(self.listPage - 1) * count + index]
		if item then
			row = row or self:CreateRow(index)
			item.revision = self.revision
			row.item = item
			row:ClearAllPoints()
			row:Point('TOPLEFT', 12, -108 - (index - 1) * height)
			row:Size(width - 24, height - 2)
			Font(row.name, true)
			Font(row.info)
			Font(row.cost)
			row.info:ClearAllPoints()
			row.info:Point('TOPLEFT', 42, -Clamp(fonts.nameSize, 8, 24, 13) - 8)
			row.cost:ClearAllPoints()
			row.cost:Point('TOPLEFT', 42, -Clamp(fonts.nameSize, 8, 24, 13) - Clamp(fonts.subSize, 8, 24, 12) - 12)
			row.name:Width(width - 76)
			row.info:Width(width - 76)
			row.cost:Width(width - 76)
			row.name:SetText(item.name or L['SNL_MERCHANT_UNKNOWN'])
			row.icon:SetTexture(item.texture or 134400)
			local details = {}
			if item.kind then
				details[#details + 1] = item.kind
			end
			if item.baseLevel then
				details[#details + 1] = string.format(L['SNL_MERCHANT_BASE_LEVEL'], item.baseLevel)
			end
			if item.stack then
				details[#details + 1] = 'x' .. item.stack
			end
			if item.available and item.available >= 0 then
				details[#details + 1] = string.format(L['SNL_MERCHANT_STOCK'], item.available)
			end
			row.info:SetText(table.concat(details, ' / '))
			row.cost:SetText(item.state == 'ready' and self:Cost(item) or '?')
			row:Show()
		elseif row then
			row.item = nil
			row:Hide()
		end
	end
	local status = snapshot.state == 'ready' and string.format(L['SNL_MERCHANT_RESULTS'], #result, snapshot.total, snapshot.unknown)
		or L['SNL_MERCHANT_UNKNOWN']
	if snapshot.truncated then
		status = status .. ' ' .. L['SNL_MERCHANT_LIMIT']
	end
	panel.status:SetText(status)
	panel.status:Width(width - 24)
	panel.page:SetText(self.listPage .. ' / ' .. self.pages)
	panel:Show()
end
