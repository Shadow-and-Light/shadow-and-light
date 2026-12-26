local SNL, _, E = unpack(ElvUI_ShadowLight)
local FL = SNL.FriendsList
local views = {}
FL.views = views

local function NewLine(parent)
	local line = parent:CreateFontString(nil, 'OVERLAY')
	line:SetJustifyH('LEFT')
	line:SetWordWrap(false)
	return line
end

local function SetFonts(view)
	local db = E.db.snl.friendsList
	view.title:FontTemplate(db.name.font, db.name.fontSize, db.name.fontOutline)
	view.info:FontTemplate(db.info.font, db.info.fontSize, db.info.fontOutline)
	view.detail:FontTemplate(db.info.font, db.info.fontSize, db.info.fontOutline)
end

function FL:UpdateFonts()
	for _, view in pairs(views) do SetFonts(view) end
end

local function CreateView(button)
	local view = CreateFrame('Frame', nil, button)
	view:SetAllPoints()
	view:EnableMouse(false)
	view.content = CreateFrame('Frame', nil, view)
	view.content:Height(1)
	view.title = NewLine(view.content)
	view.info = NewLine(view.content)
	view.detail = NewLine(view.content)
	SetFonts(view)
	view.edge = view:CreateTexture(nil, 'BACKGROUND')
	view.edge:Point('TOPLEFT', 0, -1)
	view.edge:Point('BOTTOMLEFT', 0, 1)
	view.edge:Width(2)
	view.tint = view:CreateTexture(nil, 'BACKGROUND')
	view.tint:Point('TOPLEFT', 2, -1)
	view.tint:Point('BOTTOMRIGHT', 0, 1)
	view.masked = {}
	views[button] = view
	return view
end

local function Mask(view, region)
	local alpha = region:GetAlpha()
	if alpha ~= 0 then
		view.masked[region] = alpha
		region:SetAlpha(0)
	end
end

local function RestoreStar(view)
	local star = view.star
	if star then
		local _, anchor = star:GetPoint(1)
		if anchor == view.content then
			star:ClearAllPoints()
			star:SetPoint(unpack(view.starPoint))
		end
		view.star, view.starPoint = nil, nil
	end
end

-- Keep native text, widths and mouse targets intact. Blizzard reuses buttons as
-- the list scrolls, including for headers and friend requests on older clients.
function FL:ReleaseRow(button)
	local view = views[button]
	if not view or not view.active then return end
	for region, alpha in pairs(view.masked) do
		if region:GetAlpha() == 0 then region:SetAlpha(alpha) end
		view.masked[region] = nil
	end
	if view.grayIcon then
		view.grayIcon:SetDesaturation(view.desaturation)
		view.grayIcon = nil
	end
	RestoreStar(view)
	view.active, view.note, view.group = nil, nil, nil
	view.heading, view.location = nil, nil
	view.title:SetText('')
	view.info:SetText('')
	view.detail:SetText('')
	view:Hide()
end

local function PlaceLine(line, parent, text, offset, inset)
	line:ClearAllPoints()
	line:Point('LEFT', parent, 'LEFT', 0, offset)
	line:Point('RIGHT', parent, 'RIGHT', -inset, offset)
	line:SetText(text)
	line:Show()
end

local function RightEdge(button, card, hideIcon)
	if card then
		if button.RAFSummonButton and button.RAFSummonButton:IsShown() then return button.RAFSummonButton end
		if not hideIcon and button.GameIconHolder:IsShown() then return button.GameIconHolder end
		return button.PartyButton
	end
	if button.summonButton:IsShown() then return button.summonButton end
	if not hideIcon and button.gameIcon:IsShown() then return button.gameIcon end
	if button.travelPassButton:IsShown() then return button.travelPassButton end
end

function FL:ShowRow(button, account, friend, card)
	if not account and not friend then return self:ReleaseRow(button) end

	local db = E.db.snl.friendsList
	local title, info, detail, status, note, group = self:Describe(account, friend, not card)
	local view = views[button] or CreateView(button)
	if view.active and view.iconStyle ~= db.gameIcon then self:ReleaseRow(button) end
	view.iconStyle = db.gameIcon
	view.active, view.note, view.group = true, note, group
	view.heading, view.location = title, info
	if card then
		Mask(view, button.FriendName)
		Mask(view, button.Name)
		Mask(view, button.Level)
		Mask(view, button.Class)
		Mask(view, button.Location)
	else
		Mask(view, button.name)
		Mask(view, button.info)
	end

	local icon = card and button.GameIconHolder.Icon or button.gameIcon
	local hideIcon = db.gameIcon == 'HIDDEN'
	if hideIcon then
		Mask(view, icon)
	elseif db.gameIcon == 'MONOCHROME' then
		if not view.grayIcon then view.grayIcon, view.desaturation = icon, icon:GetDesaturation() end
		icon:SetDesaturation(1)
	end

	local content, right = view.content, RightEdge(button, card, hideIcon)
	content:ClearAllPoints()
	content:Point('LEFT', button, 'LEFT', card and 14 or 22, 0)
	content:Point('RIGHT', right or button, right and 'LEFT' or 'RIGHT', -6, 0)
	local star = card and button.StateDisplay or button.Favorite
	if star and star:IsShown() then
		local point, anchor, relative, x, y = star:GetPoint(1)
		if point and anchor ~= content then
			view.star, view.starPoint = star, { point, anchor, relative, x, y }
			star:ClearAllPoints()
			star:Point('RIGHT', content, 'RIGHT', 0, 0)
		end
	else
		RestoreStar(view)
	end

	local color = db[status]
	view.edge:SetColorTexture(color.r, color.g, color.b, 0.9)
	view.edge:SetShown(db.statusStyle ~= 'BLIZZARD')
	view.tint:SetColorTexture(color.r, color.g, color.b, 0.085)
	view.tint:SetShown(db.statusStyle == 'TINT')
	if status == 'offline' then
		view.title:SetTextColor(0.65, 0.68, 0.72)
	else
		view.title:SetTextColor(1, 1, 1)
	end
	view.info:SetTextColor(0.77, 0.82, 0.87)

	local gap = card and 3 or 0
	local nameY = detail and db.info.fontSize + gap or (db.info.fontSize + gap) / 2
	local infoY = nameY - (db.name.fontSize + db.info.fontSize) / 2 - gap
	local inset = view.star and 22 or 0
	PlaceLine(view.title, content, title, nameY, inset)
	PlaceLine(view.info, content, info, infoY, inset)
	if detail then
		PlaceLine(view.detail, content, detail, infoY - db.info.fontSize - gap, inset)
	elseif view.detail:IsShown() then
		view.detail:SetText('')
		view.detail:Hide()
	end
	view:Show()
end
