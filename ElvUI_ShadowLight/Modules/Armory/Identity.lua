local SNL, _, E = unpack(ElvUI_ShadowLight)
local State = SNL.ArmoryLayoutState
local Identity = {}
SNL.ArmoryIdentity = Identity

local layers, guides = {}, {}
local nameTrims, titleColors = {}, {}
local lines = { 'name', 'details' }
local outlines = { NONE = '', OUTLINE = 'OUTLINE', THICKOUTLINE = 'THICKOUTLINE', MONOCHROME = 'MONOCHROME', MONOCHROMEOUTLINE = 'MONOCHROME,OUTLINE' }

-- Keep the original FontStrings. Blizzard supplies titles, level, specialization
-- and inline class colors and may update them while either window stays open.
local function Text(layout, line)
	local frame, name
	if layout == SNL.ArmoryInspectLayout then
		if line == 'details' then return _G.InspectLevelText end
		frame, name = _G.InspectFrame, _G.InspectNameText or _G.InspectFrameTitleText
	else
		if line == 'details' then return _G.CharacterLevelText end
		frame, name = _G.CharacterFrame, _G.CharacterNameText or _G.CharacterFrameTitleText
	end
	return name or (frame and (frame.TitleText or (frame.TitleContainer and frame.TitleContainer.TitleText)))
end

function Identity.GetIdentityCapabilities(layout)
	local caps = {}
	for _, line in ipairs(lines) do
		local text = Text(layout, line)
		caps[line] = text ~= nil
			and type(text.GetFont) == 'function' and type(text.SetFont) == 'function'
			and type(text.GetPoint) == 'function' and type(text.SetPoint) == 'function'
			and (not text.IsForbidden or not text:IsForbidden())
			and (not text.IsProtected or not text:IsProtected())
		if caps[line] and text.IsAnchoringSecret then
			local secret = text:IsAnchoringSecret()
			caps[line] = not E:IsSecretValue(secret) and not secret
		end
		caps[line .. 'Model'] = caps[line] and type(text.GetParent) == 'function' and type(text.SetParent) == 'function'
	end
	return caps
end

local function SameSettings(before, current)
	for key, value in pairs(before) do
		if type(value) == 'table' then
			if not SameSettings(value, current[key]) then return false end
		elseif value ~= current[key] then
			return false
		end
	end
	return true
end

function Identity:Changed(lease, config)
	if not config.enable then return lease.identity ~= nil end
	if lease.reserveProgress ~= nil and lease.reserveProgress ~= E.db.snl.armory.inspect.raidProgress.enable then return true end
	return not lease.identity or not SameSettings(lease.identity, config)
end

local function Layer(lease, paper, model)
	if lease.identityLayer then return lease.identityLayer end
	local layer = layers[paper]
	if not layer then
		layer = CreateFrame('Frame', nil, paper)
		layer:EnableMouse(false)
		layers[paper] = layer
	end
	local level, title = model:GetFrameLevel() + 5, lease.frame.TitleContainer
	if title and title.GetFrameLevel then level = math.max(level, title:GetFrameLevel() + 1) end
	layer:SetFrameStrata(model:GetFrameStrata())
	layer:SetFrameLevel(level)
	layer:Show()
	lease.identityLayer = layer
	return layer
end

-- Some older level labels are anchored to the name. Keep that anchor in the
-- header when only the name is moved to a different part of the frame.
local function NameGuide(paper, name)
	local guide = guides[paper]
	if not guide then
		guide = CreateFrame('Frame', nil, paper)
		guide:EnableMouse(false)
		guides[paper] = guide
	end
	guide:ClearAllPoints()
	for _, point in ipairs(State.Points(name)) do guide:SetPoint(unpack(point)) end
	guide:SetWidth(name:GetWidth())
	guide:SetHeight(name:GetHeight())
	return guide
end

local function FitTrim(text)
	local layer = nameTrims[text]
	if not layer then return end
	local left, right = layer.left, layer.right
	local width = text:GetStringWidth()
	if E:IsSecretValue(width) or not width or width <= 0 then
		layer.textWidth = nil
		left:Hide()
		right:Hide()
		return
	end
	if width == layer.textWidth then return end
	layer.textWidth = width
	local offset = width / 2 + E:Scale(8)
	local length = math.min(layer.length, layer.limit / 2 - offset)
	if length < E:Scale(20) then
		left:Hide()
		right:Hide()
		return
	end
	local height = math.min(layer.height, length / layer.aspect)
	left:ClearAllPoints()
	left:SetPoint('RIGHT', text, 'CENTER', -offset, 0)
	left:SetSize(length, height)
	left:Show()
	right:ClearAllPoints()
	right:SetPoint('LEFT', text, 'CENTER', offset, 0)
	right:SetSize(length, height)
	right:Show()
end

local function ApplyTrim(lease, layer, text, limit, size)
	local trim = lease.identity.trim
	local asset = SNL.ArmorySlotLayout.DecorationTextures[trim.texture]
	if not asset then return end
	if not layer.left then
		layer.left = layer:CreateTexture(nil, 'ARTWORK')
		layer.right = layer:CreateTexture(nil, 'ARTWORK')
	end
	local uv = asset[3]
	layer.left:SetTexture(asset[2])
	layer.left:SetTexCoord(uv.left, uv.right, uv.top, uv.bottom)
	layer.left:SetAlpha(trim.alpha)
	layer.right:SetTexture(asset[2])
	layer.right:SetTexCoord(uv.right, uv.left, uv.top, uv.bottom)
	layer.right:SetAlpha(trim.alpha)
	layer.limit, layer.aspect = limit, uv.aspect
	layer.length, layer.height = E:Scale(trim.length), size + E:Scale(2)
	layer.textWidth = nil
	if nameTrims[text] == nil then hooksecurefunc(text, 'SetText', FitTrim) end
	nameTrims[text], lease.trimName = layer, text
	FitTrim(text)
end

function Identity:Release(lease)
	if lease.trimName then nameTrims[lease.trimName] = false end
	if titleColors[lease.frame] then titleColors[lease.frame] = false end
	if lease.identityLayer then
		local layer = lease.identityLayer
		if layer.left then
			layer.left:Hide()
			layer.right:Hide()
		end
		layer:Hide()
	end
end

local function EquipmentHeader(lease, paper, model)
	local config, frame = lease.identity, lease.frame
	local top, modelTop = frame:GetTop(), model:GetTop()
	local center, left = model:GetCenter(), frame:GetLeft()
	if E:IsSecretValue(top) or E:IsSecretValue(modelTop) or E:IsSecretValue(center) or E:IsSecretValue(left) then return end
	if not top or not modelTop or not center or not left then return end
	local room = top - modelTop
	if paper.ViewButton and paper.ViewButton:IsShown() then
		local button = paper.ViewButton:GetTop()
		if not E:IsSecretValue(button) and button then room = math.min(room, top - button) end
	end
	local margin = E:Scale(lease.skinned and 12 or 72)
	if frame == _G.InspectFrame then margin = E:Scale(80) end
	local width = math.max(80, 2 * (center - left - margin))
	-- Mists has no centered dressing-room button. Its optional Raid Progress
	-- button shares the level row, so leave that row's outer edges free.
	local detailsWidth = width
	if E.Mists and frame == _G.InspectFrame then
		lease.reserveProgress = E.db.snl.armory.inspect.raidProgress.enable
		if lease.reserveProgress then
			detailsWidth = math.max(80, 2 * (center - left - E:Scale(lease.skinned and 115 or 180)))
		end
	end
	-- Retail Inspect has only 39 units above View in Dressing Room. Fit both
	-- lines to that space without changing their configured sizes.
	local name, details = config.name.fontSize, config.details.fontSize
	local available = math.max(16, room - 2 * E:Scale(2))
	if name + details > available then
		name = math.max(8, math.min(available - 8, math.floor(available * name / (name + details))))
		details = math.floor(available - name)
	end
	local pad = (available - name - details) / 3
	local inset = not lease.skinned and frame.TitleContainer and math.min(pad, E:Scale(2)) or pad
	return {
		name = { size = name, width = width, top = top - modelTop - inset },
		details = { size = details, width = detailsWidth, top = top - modelTop - room + pad + details + E:Scale(2) },
	}
end

-- CharacterFrame refreshes its title color even when only the title changed.
-- Remember Blizzard's new color so disabling this style restores the right one.
local function OnTitleColor(frame)
	local record = titleColors[frame]
	if not record then return end
	local color = State.Read(record.object, 'color')
	if not color then return end
	record.before = color
	State.Write(record.object, 'color', record.value)
end

local function Style(lease, text, settings, size, Set)
	local font, _, flags = text:GetFont()
	if settings.font ~= 'THEME' then
		font = E.LSM:Fetch('font', settings.font) or font
	elseif lease.skinned then
		font = E.media.normFont or font
	end
	if font then Set(text, 'font', { font, size, outlines[settings.fontStyle] or flags or '' }) end
	if settings.customColor then
		local color = settings.color
		local record = Set(text, 'color', { color.r, color.g, color.b, color.a })
		local frame = lease.frame
		if record and settings == lease.identity.name and frame.SetTitleColor then
			if titleColors[frame] == nil then hooksecurefunc(frame, 'SetTitleColor', OnTitleColor) end
			titleColors[frame] = record
		end
	end
end

function Identity:Apply(layout, lease, config, Set)
	if not config.enable then return end
	lease.identity = CopyTable(config)
	local paper = lease.paper or _G.PaperDollFrame
	local model = lease.model or _G.CharacterModelScene or _G.CharacterModelFrame
	local caps = layout:GetIdentityCapabilities()
	if not caps.name and not caps.details then return end
	local name = Text(layout, 'name')
	local guide, header
	if config.name.anchor ~= 'DEFAULT' and config.details.anchor == 'DEFAULT' and caps.nameModel and caps.details then
		guide = NameGuide(paper, name)
	end
	if config.name.anchor == 'EQUIPMENT' or config.details.anchor == 'EQUIPMENT' then
		header = EquipmentHeader(lease, paper, model)
	end
	for _, line in ipairs(lines) do
		if caps[line] then
			local settings, text = lease.identity[line], Text(layout, line)
			local x, y = E:Scale(settings.x), E:Scale(settings.y)
			local isName = line == 'name'
			local equipment = settings.anchor == 'EQUIPMENT' and header and header[line]
			local size = equipment and equipment.size or settings.fontSize
			local anchor, limit
			-- Move Inspect's native hover target with its level text, so truncated
			-- specialization names still have their own Blizzard tooltip.
			local wrapper = not isName and paper.LevelTextWrapper
			if wrapper and text:GetParent() ~= wrapper then wrapper = nil end
			local target = wrapper or text
			Style(lease, text, settings, size, Set)
			if caps[line .. 'Model'] and (settings.anchor == 'MODEL' or equipment) then
				if not wrapper or not equipment then Set(target, 'parent', Layer(lease, paper, model)) end
				local top
				if equipment then
					limit = math.max(80, equipment.width - 2 * math.abs(x))
					top = equipment.top
				else
					limit = math.max(80, model:GetWidth() - E:Scale(16))
					top = not isName and config.name.anchor == 'MODEL' and caps.nameModel and -E:Scale(16) - config.name.fontSize or -E:Scale(8)
				end
				anchor = Set(target, 'points', { { 'TOP', model, 'TOP', x, top + y } })
				Set(text, 'width', limit)
				Set(text, 'height', size + E:Scale(2))
			else
				local points = State.Points(target)
				for _, point in ipairs(points) do
					if guide and point[2] == name then point[2] = guide end
					point[4], point[5] = point[4] + x, point[5] + y
				end
				anchor = Set(target, 'points', points)
				anchor.offsetX, anchor.offsetY = x, y
				if not wrapper then
					local rows = not isName and not lease.paper and 2 or 1
					Set(text, 'height', math.max(text:GetHeight(), size * rows + E:Scale(4)))
				end
			end
			if not isName then
				lease.detailsAnchor = anchor
			elseif config.trim.enable then
				ApplyTrim(lease, Layer(lease, paper, model), text, limit or text:GetWidth(), size)
			end
		end
	end
end
