local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local Layout = {}
SNL.ArmoryArtworkLayout = Layout

local slots = {
	'HeadSlot',
	'NeckSlot',
	'ShoulderSlot',
	'BackSlot',
	'ChestSlot',
	'ShirtSlot',
	'TabardSlot',
	'WristSlot',
	'HandsSlot',
	'WaistSlot',
	'LegsSlot',
	'FeetSlot',
	'Finger0Slot',
	'Finger1Slot',
	'Trinket0Slot',
	'Trinket1Slot',
	'MainHandSlot',
	'SecondaryHandSlot',
	'RangedSlot',
	'AmmoSlot',
}
local anchors = {
	TOPLEFT = { 0, 0 },
	TOP = { 0.5, 0 },
	TOPRIGHT = { 1, 0 },
	LEFT = { 0, 0.5 },
	CENTER = { 0.5, 0.5 },
	RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 1 },
	BOTTOM = { 0.5, 1 },
	BOTTOMRIGHT = { 1, 1 },
}

local function Number(value, fallback, low, high)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= low and value <= high and value or fallback
end

local function Read(object, method, ...)
	if E:IsSecretValue(object) or not object or type(object[method]) ~= 'function' then
		return
	end
	local ok, result = pcall(object[method], object, ...)
	if ok and not E:IsSecretValue(result) then
		return result
	end
end

local function Rect(object)
	if Read(object, 'IsForbidden') ~= false then
		return
	end
	local scaleSource = type(object.GetEffectiveScale) == 'function' and object or Read(object, 'GetParent')
	local scale = Number(Read(scaleSource, 'GetEffectiveScale'), nil, 0.01, 100)
	local l, r = Number(Read(object, 'GetLeft'), nil, -100000, 100000), Number(Read(object, 'GetRight'), nil, -100000, 100000)
	local t, b = Number(Read(object, 'GetTop'), nil, -100000, 100000), Number(Read(object, 'GetBottom'), nil, -100000, 100000)
	if scale and l and r and t and b and r > l and t > b then
		return { l = l * scale, r = r * scale, t = t * scale, b = b * scale, scale = scale }
	end
end

local function Intersects(a, b)
	return a.l < b.r and a.r > b.l and a.t > b.b and a.b < b.t
end

local function Panel(root)
	if not root then
		return
	end
	local layout = SNL.ArmoryCharacterLayout
	if layout and layout.GetLegacyPanel then
		local paper, interior = layout:GetLegacyPanel(root)
		if interior then
			local origin = Rect(paper)
			if not origin then
				return
			end
			-- Use the stone tiles' owner and painted bounds. The paper doll's
			-- own width can exclude the added stats pane.
			local scale = origin.scale
			local left, top = origin.l + interior.left * scale, origin.t - interior.top * scale
			return { l = left, r = left + interior.width * scale, t = top, b = top - interior.height * scale, scale = scale, paper = paper }
		end
	end
	-- Portrait frames paint inside their outer rectangle (below the title
	-- rail and above the bottom trim). Match those bounds for whole-frame art.
	-- ElvUI replaces that artwork with a full rectangular template; the
	-- stripped Blizzard Bg still exists but no longer describes its panel.
	if root.template == 'Transparent' or root.template == 'Default' then
		return Rect(root.backdrop) or Rect(root)
	end
	local native = root.Bg
	if native and Read(native, 'GetParent') ~= root then
		native = nil
	end
	return Rect(root.backdrop) or Rect(native) or Rect(root)
end

local function Children(object, method)
	if type(object[method]) ~= 'function' then
		return
	end
	local ok, result = pcall(function()
		return { object[method](object) }
	end)
	return ok and result or nil
end

local function Foreground(root, model, area, prefix)
	local level = Number(Read(model, 'GetFrameLevel'), nil, 0, 10000)
	local strata = Read(model, 'GetFrameStrata')
	if not level or type(strata) ~= 'string' or Read(root, 'GetFrameStrata') ~= strata or Read(model, 'DoesClipChildren') ~= false then
		return false
	end
	for _, suffix in ipairs(slots) do
		local slot = _G[prefix .. suffix]
		if slot and Read(slot, 'IsShown') ~= false then
			local slotLevel = Number(Read(slot, 'GetFrameLevel'), nil, 0, 10000)
			if not slotLevel or slotLevel <= level or Read(slot, 'GetFrameStrata') ~= strata then
				return false
			end
		end
	end
	local visited, count = {}, 0
	local buttonOverlap = false
	local function Visit(frame, depth)
		if visited[frame] or depth > 10 then
			return false
		end
		visited[frame], count = true, count + 1
		if count > 512 or Read(frame, 'IsForbidden') ~= false then
			return false
		end
		if Read(frame, 'IsShown') == false then
			return true
		end
		local current = Number(Read(frame, 'GetFrameLevel'), nil, 0, 10000)
		if not current then
			return false
		end
		-- Same/lower-level text needs an overlap check so artwork cannot paint
		-- over names or stat labels, including custom lower-level descendants.
		if current <= level and frame ~= model then
			local regions = Children(frame, 'GetRegions')
			if not regions then
				return false
			end
			for _, region in ipairs(regions) do
				if Read(region, 'IsObjectType', 'FontString') == true and Read(region, 'IsShown') ~= false then
					local rect = Rect(region)
					if not rect or Intersects(rect, area) then
						-- A textured button can inherit an empty, unmeasurable label.
						-- Keep the button above the art even when its label is blank.
						if Read(frame, 'IsObjectType', 'Button') ~= true then
							return false
						end
						buttonOverlap = true
					end
				end
			end
		end
		local children = Children(frame, 'GetChildren')
		if not children then
			return false
		end
		for _, child in ipairs(children) do
			if not Visit(child, depth + 1) then
				return false
			end
		end
		return true
	end
	if Visit(root, 1) then
		return not buttonOverlap, buttonOverlap
	end
	return false
end

local function Areas(which, root, model)
	if not root or not model then
		return
	end
	local prefix = which:lower() == 'character' and 'Character' or 'Inspect'
	local m, body = Rect(model), Panel(root)
	local head, hands, weapon = Rect(_G[prefix .. 'HeadSlot']), Rect(_G[prefix .. 'HandsSlot']), Rect(_G[prefix .. 'MainHandSlot'])
	if not m or not body or not head or not hands or not weapon then
		return
	end
	local equipment = { l = math.min(head.l, weapon.l), r = math.max(hands.r, weapon.r), t = math.max(head.t, hands.t), b = weapon.b }
	for _, suffix in ipairs(slots) do
		local slot = _G[prefix .. suffix]
		local rect = slot and Read(slot, 'IsShown') ~= false and Rect(slot)
		if rect then
			equipment.l, equipment.r = math.min(equipment.l, rect.l), math.max(equipment.r, rect.r)
			equipment.b = math.min(equipment.b, rect.b)
		end
	end
	local content = { l = body.l, r = body.r, t = math.min(body.t, equipment.t), b = body.b }
	-- The stock Inspect inset ends just inside the outer trim. The skinned
	-- version keeps the old inset object, but its backdrop defines the panel.
	if prefix == 'Inspect' and not root.backdrop and Read(SNL.ArmoryItemLevelView, 'GetTheme', which) ~= 'elvui' then
		local inset = Rect(root.Inset or _G.InspectFrameInset)
		if inset and inset.b < equipment.b and inset.r >= hands.r and inset.l <= head.l then
			content.l, content.r = math.max(content.l, inset.l), math.min(content.r, inset.r)
			content.b = math.max(content.b, inset.b)
		end
	end
	if content.r <= content.l or content.t <= content.b then
		return
	end
	equipment.slotBottom = equipment.b
	equipment.t, equipment.b = content.t, content.b
	return m, equipment, content, prefix, body
end

local function WholeSafe(root, model, area)
	local owner = area.paper or root
	local level = Number(Read(owner, 'GetFrameLevel'), nil, 0, 10000)
	local modelLevel = Number(Read(model, 'GetFrameLevel'), nil, 0, 10000)
	local strata = Read(root, 'GetFrameStrata')
	if not level or not modelLevel or modelLevel <= level or type(owner.CreateTexture) ~= 'function' or Read(owner, 'IsProtected') == true or type(strata) ~= 'string' or Read(owner, 'GetFrameStrata') ~= strata or Read(model, 'GetFrameStrata') ~= strata then
		return false
	end
	local count, visited = 0, {}
	local function Visit(frame, depth)
		if depth > 10 or visited[frame] or Read(frame, 'IsForbidden') ~= false then
			return false
		end
		visited[frame], count = true, count + 1
		if count > 512 then
			return false
		end
		if Read(frame, 'IsShown') == false then
			return true
		end
		local current = Number(Read(frame, 'GetFrameLevel'), nil, 0, 10000)
		if not current then
			return false
		end
		if current <= level then
			local regions = Children(frame, 'GetRegions')
			if not regions then
				return false
			end
			for _, region in ipairs(regions) do
				if Read(region, 'IsObjectType', 'FontString') == true and Read(region, 'IsShown') ~= false then
					local rect = Rect(region)
					if not rect then
						return false
					end
					if Intersects(rect, area) then
						if current < level or type(region.GetDrawLayer) ~= 'function' then
							return false
						end
						local ok, layer, sublevel = pcall(region.GetDrawLayer, region)
						if not ok or E:IsSecretValue(layer) or E:IsSecretValue(sublevel) then
							return false
						end
						local order = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3, HIGHLIGHT = 4 }
						-- Keep labels above the image, shade (-6) and edges (-5).
						if not order[layer] or (layer == 'BACKGROUND' and not Number(sublevel, nil, -4, 7)) then
							return false
						end
					end
				end
			end
		end
		local children = Children(frame, 'GetChildren')
		if not children then
			return false
		end
		for _, child in ipairs(children) do
			if not Visit(child, depth + 1) then
				return false
			end
		end
		return true
	end
	return Visit(root, 1)
end

local function FrameBounds(root, model, config, panel, content, placed)
	local reference = Rect(panel and panel.paper or root)
	if not reference or not panel or not Rect(model) then
		return nil, 'artwork-geometry-unavailable'
	end
	-- The backing always spans the panel, even for a smaller image. Check
	-- its entire footprint before replacing any native fills.
	if not WholeSafe(root, model, panel) then
		return nil, 'artwork-layer-unavailable'
	end
	local scale = reference.scale
	local backing = {
		paper = panel.paper,
		left = (panel.l - reference.l) / scale,
		right = (reference.r - panel.r) / scale,
		top = (reference.t - panel.t) / scale,
		bottom = (panel.b - reference.b) / scale,
	}
	local area = content or panel
	if config.coverage == 'CUSTOM' then
		-- Independent edges follow the visible frame, not equipment bounds.
		-- Clamp opposing edges together so even stale/imported values leave a pixel.
		local width, height = area.r - area.l, area.t - area.b
		local left = math.min(width - scale, Number(config.areaLeft, 0, 0, 1200) * scale)
		local right = math.min(width - left - scale, Number(config.areaRight, 0, 0, 1200) * scale)
		local top = math.min(height - scale, Number(config.areaTop, 0, 0, 1200) * scale)
		local bottom = math.min(height - top - scale, Number(config.areaBottom, 0, 0, 1200) * scale)
		area = { l = area.l + left, r = area.r - right, t = area.t - top, b = area.b + bottom }
	end
	if placed or config.coverage == 'CUSTOM' then
		return (area.l - reference.l) / scale, (reference.r - area.r) / scale, (reference.t - area.t) / scale, (area.b - reference.b) / scale, (area.r - area.l) / scale, (area.t - area.b) / scale, backing
	end
	local width = Number(config.artWidth, 0, 0, 1200) * scale
	local height = Number(config.artHeight, 0, 0, 1200) * scale
	width = math.min(area.r - area.l, width > 0 and width or area.r - area.l)
	height = math.min(area.t - area.b, height > 0 and height or area.t - area.b)
	local anchor = not E:IsSecretValue(config.artAnchor) and anchors[config.artAnchor] or nil
	local ax, ay = unpack(anchor or anchors.CENTER)
	local l = area.l + (area.r - area.l - width) * ax + Number(config.artX, 0, -600, 600) * scale
	local t = area.t - (area.t - area.b - height) * ay + Number(config.artY, 0, -600, 600) * scale
	l = math.max(area.l, math.min(area.r - width, l))
	t = math.min(area.t, math.max(area.b + height, t))
	local result = { l = l, r = l + width, t = t, b = t - height }
	return (result.l - reference.l) / scale, (reference.r - result.r) / scale, (reference.t - result.t) / scale, (result.b - reference.b) / scale, width / scale, height / scale, backing
end

function Layout:GetCustomPreset(which, root, model)
	local _, equipment, _, _, body = Areas(which, root, model)
	local reference = Rect(body and body.paper or root)
	if not equipment or not body or not reference then
		return
	end
	return {
		areaLeft = 0,
		areaBottom = 0,
		areaTop = math.min(1200, math.max(0, (body.t - equipment.t) / reference.scale)),
		areaRight = math.min(1200, math.max(0, (body.r - equipment.r) / reference.scale)),
	}
end

local cache = setmetatable({}, { __mode = 'k' })
function Layout:GetCapabilities(which, root, model)
	local now = GetTime()
	local previous = root and cache[root]
	if previous and previous.model == model and previous.time == now then
		return previous.value
	end
	local m, equipment, _, prefix, panel = Areas(which, root, model)
	panel = panel or Panel(root)
	local frame = panel ~= nil and Rect(root) ~= nil and Rect(model) ~= nil and WholeSafe(root, model, panel)
	local foreground, buttonOverlap
	if m then
		foreground, buttonOverlap = Foreground(root, model, equipment, prefix)
	end
	local value = {
		placement = m ~= nil,
		equipment = m ~= nil and (foreground or (buttonOverlap and frame) or false),
		content = m ~= nil and frame,
		frame = frame,
	}
	if root then
		cache[root] = { time = now, model = model, value = value }
	end
	return value
end

function Layout:ModelBounds(which, root, model)
	local m, equipment, _, prefix, body = Areas(which, root, model)
	if not m or not body then
		return
	end
	-- Extend visual artwork, not the PlayerModel/ModelScene viewport. Both
	-- paper dolls then include the weapon row and its short text space.
	local bottom = math.max(body.b + 5 * m.scale, math.min(m.b, equipment.slotBottom - 12 * m.scale))
	if bottom >= m.t then
		return
	end
	local area = { l = m.l, r = m.r, t = m.t, b = bottom }
	if bottom < m.b and not Foreground(root, model, area, prefix) then
		return
	end
	return 0, 0, 0, (bottom - m.b) / m.scale, (m.r - m.l) / m.scale, (m.t - bottom) / m.scale
end

function Layout:Bounds(which, root, model, config)
	if not E:IsSecretValue(config.coverage) and (config.coverage == 'FRAME' or config.coverage == 'CUSTOM') then
		return FrameBounds(root, model, config, Panel(root))
	end
	local m, equipment, content, prefix, panel = Areas(which, root, model)
	if not m then
		return nil, 'artwork-geometry-unavailable'
	end
	local coverage = not E:IsSecretValue(config.coverage) and config.coverage or 'MODEL'
	if coverage == 'PAPERDOLL' then
		-- Include the title and weapons, with the same margin outside both
		-- equipment columns. Inspect has no separate stats column.
		content.l, content.r, content.t, content.b = panel.l, panel.r, panel.t, panel.b
		if prefix == 'Character' then
			content.r = math.min(panel.r, equipment.r + math.max(0, equipment.l - panel.l))
		end
		return FrameBounds(root, model, config, panel, content)
	end
	if coverage == 'CONTENT' then
		-- Draw under the stats panels and their borders, alongside whole-frame art.
		return FrameBounds(root, model, config, panel, content)
	end
	local area = coverage == 'EQUIPMENT' and equipment or m
	local scale = m.scale
	if coverage == 'MODEL' then
		content.b = math.max(content.b, equipment.slotBottom)
		local _, _, _, bottom = self:ModelBounds(which, root, model)
		if bottom then
			area = { l = m.l, r = m.r, t = m.t, b = m.b + bottom * scale }
			content.b = math.min(content.b, area.b)
		end
	end
	local width = Number(config.artWidth, 0, 0, 1200) * scale
	local height = Number(config.artHeight, 0, 0, 1200) * scale
	width = math.min(content.r - content.l, width > 0 and width or area.r - area.l)
	height = math.min(content.t - content.b, height > 0 and height or area.t - area.b)
	local anchor = not E:IsSecretValue(config.artAnchor) and anchors[config.artAnchor] or nil
	local ax, ay = unpack(anchor or anchors.CENTER)
	local x = Number(config.artX, 0, -600, 600) * scale
	local y = Number(config.artY, 0, -600, 600) * scale
	local l = area.l + (area.r - area.l - width) * ax + x
	local t = area.t - (area.t - area.b - height) * ay + y
	l = math.max(content.l, math.min(content.r - width, l))
	t = math.min(content.t, math.max(content.b + height, t))
	local result = { l = l, r = l + width, t = t, b = t - height }
	local extends = result.l < m.l - 0.01 or result.r > m.r + 0.01 or result.t > m.t + 0.01 or result.b < m.b - 0.01
	if extends then
		local foreground, buttonOverlap = Foreground(root, model, result, prefix)
		if buttonOverlap and coverage == 'EQUIPMENT' then
			return FrameBounds(root, model, config, panel, result, true)
		elseif not foreground then
			return nil, 'artwork-layer-unavailable'
		end
	end
	return (result.l - m.l) / scale, (m.r - result.r) / scale, (m.t - result.t) / scale, (result.b - m.b) / scale, width / scale, height / scale
end
