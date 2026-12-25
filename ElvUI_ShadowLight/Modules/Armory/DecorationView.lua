local SNL, _, E = unpack(ElvUI_ShadowLight)
local View = {}
SNL.ArmoryDecorationView = View
local pages = { Character = {}, Inspect = {} }
local slots = {
	{ 1, 'HeadSlot', 1 },
	{ 2, 'NeckSlot', 1 },
	{ 3, 'ShoulderSlot', 1 },
	{ 15, 'BackSlot', 1 },
	{ 5, 'ChestSlot', 1 },
	{ 4, 'ShirtSlot', 1 },
	{ 19, 'TabardSlot', 1 },
	{ 9, 'WristSlot', 1 },
	{ 10, 'HandsSlot', -1 },
	{ 6, 'WaistSlot', -1 },
	{ 7, 'LegsSlot', -1 },
	{ 8, 'FeetSlot', -1 },
	{ 11, 'Finger0Slot', -1 },
	{ 12, 'Finger1Slot', -1 },
	{ 13, 'Trinket0Slot', -1 },
	{ 14, 'Trinket1Slot', -1 },
	-- Weapon direction comes from the visible row below.
	{ 16, 'MainHandSlot' },
	{ 17, 'SecondaryHandSlot' },
	{ 18, 'RangedSlot' },
}
local function Layout()
	return SNL.ArmorySlotLayout
end
local function Read(object, method)
	if not object or not Layout():Public(object) or type(object[method]) ~= 'function' then
		return
	end
	local ok, value = pcall(object[method], object)
	if ok and Layout():Public(value) then
		return value
	end
end
local function Rect(object)
	if Read(object, 'IsForbidden') ~= false or Read(object, 'IsVisible') ~= true then
		return
	end
	local scale = Layout():Number(Read(object, 'GetEffectiveScale'), nil, 0.01, 100)
	local l, r = Read(object, 'GetLeft'), Read(object, 'GetRight')
	local t, b = Read(object, 'GetTop'), Read(object, 'GetBottom')
	for _, value in ipairs({ l, r, t, b }) do
		if not Layout():Number(value, nil, -100000, 100000) then
			return
		end
	end
	if not scale or not l or not r or not t or not b or r <= l or t <= b then
		return
	end
	return { l = l * scale, r = r * scale, t = t * scale, b = b * scale, scale = scale }
end
local function Texture(asset, custom)
	if not Layout():Public(asset) then
		return
	end
	if asset == 'CUSTOM' then
		if
			Layout():Public(custom)
			and type(custom) == 'string'
			and #custom > 10
			and #custom <= 1024
			and not custom:find('[%c|]')
			and custom:sub(1, 9) == 'Interface'
			and (custom:sub(10, 10) == '/' or custom:byte(10) == 92)
		then
			return custom
		end
		return
	end
	local entry = Layout().DecorationTextures[asset]
	return (entry or Layout().DecorationTextures.GRADIENT)[2]
end

local function Color(config, slot, tint, weapon)
	if config.colorMode == 'ORIGINAL' or (weapon and config.weaponOriginal) then
		return 1, 1, 1
	end
	if config.colorMode == 'CLASS' then
		if tint then return tint.r, tint.g, tint.b end
		return 1, 1, 1
	end
	if config.colorMode == 'QUALITY' then
		return Layout():QualityColor(slot)
	end
	local color = config.color
	if not Layout():Public(color) or type(color) ~= 'table' then
		return
	end
	local r, g, b = Layout():Number(color.r, nil, 0, 1), Layout():Number(color.g, nil, 0, 1), Layout():Number(color.b, nil, 0, 1)
	if r and g and b then
		return r, g, b
	end
end

function View:Hide(which)
	for _, entry in pairs(pages[which] or {}) do
		entry.texture:Hide()
	end
end

function View:Render(which, frame, snapshot)
	self:Hide(which)
	local page = pages[which]
	local config = E.db.snl.armory[which == 'Character' and 'character' or 'inspect']
	config = config and config.decoration
	if not page or not Layout() or not config or not config.enable or not SNL:GetArmoryElementStatus(which, 'decoration') then
		return false
	end
	local body = Rect(frame)
	if not body then
		return false
	end
	local observed, obstacles = {}, {}
	for _, spec in ipairs(slots) do
		local button = _G[which .. spec[2]]
		local rect = Rect(button)
		if rect then
			observed[spec[1]] = { button = button, rect = rect, direction = spec[3] }
			obstacles[#obstacles + 1] = { id = spec[1], rect = rect }
		end
	end
	-- Observe visible positions, not equipment contents: a visible empty ranged
	-- slot still occupies the third weapon position on older clients.
	local weapons = {}
	for id = 16, 18 do
		if observed[id] then
			weapons[#weapons + 1] = id
		end
	end
	table.sort(weapons, function(a, b)
		return observed[a].rect.l < observed[b].rect.l
	end)
	local outer = {}
	if #weapons >= 2 then
		outer[weapons[1]] = -1
		outer[weapons[#weapons]] = 1
	end
	-- Keep the ranged weapon's texture, quality and height. Start the right
	-- decoration at Ammo so the banner clears both buttons and their gap.
	if outer[18] == 1 then
		local ranged = observed[18]
		local ammo = Layout():AmmoSlot(ranged.button)
		local rect = ammo and Rect(ammo)
		if rect then
			rect.t, rect.b, rect.scale = ranged.rect.t, ranged.rect.b, ranged.rect.scale
			ranged.edge, ranged.rect = ammo, rect
			obstacles[#obstacles + 1] = { id = 18, rect = rect }
		end
	end
	if which == 'Character' then
		for _, object in pairs({ _G.CharacterAttributesFrame, _G.CharacterStatsPane, frame.RightPaneHost }) do
			local rect = Rect(object)
			if rect then
				obstacles[#obstacles + 1] = { id = 0, rect = rect }
			end
		end
	end
	local snapshotSlots = Layout():Public(snapshot)
			and type(snapshot) == 'table'
			and Layout():Public(snapshot.slots)
			and type(snapshot.slots) == 'table'
			and snapshot.slots
		or {}
	local sideLength = Layout():Number(config.length, 132, 48, 240)
	local sideAlpha = Layout():Number(config.alpha, 0.65, 0, 1)
	local weaponLength = Layout():Number(config.weaponLength, 132, 48, 240)
	local weaponAlpha = Layout():Number(config.weaponAlpha, 0.65, 0, 1)
	local class = config.colorMode == 'CLASS' and SNL.ArmoryModelStyleView:DisplayClass(which == 'Inspect' and frame)
	local tint = class and E:ClassColor(class)

	for _, spec in ipairs(slots) do
		local id, item = spec[1], observed[spec[1]]
		local weapon = id >= 16 and id <= 18
		local direction, enabled = spec[3], config.sideSlots ~= false
		local length, alpha = sideLength, sideAlpha
		local asset, height, custom = config.texture, config.height, config.customTexture
		if weapon then
			direction, enabled = outer[id], config.weapons ~= false
			length, alpha = weaponLength, weaponAlpha
			asset, height, custom = config.weaponTexture, config.weaponHeight, config.weaponCustomTexture
		end
		local path = Texture(asset, custom)
		local entry = Layout().DecorationTextures[asset]
		local bounds = entry and entry[3]
		local fit = weapon and config.weaponFit or config.fit
		local aspect = weapon and config.weaponAspect or config.aspect
		aspect = bounds and bounds.aspect or Layout():Number(aspect, 4, 0.1, 20)
		if item and enabled and direction and path then
			local rect, scale = item.rect, item.rect.scale
			local origin = direction == 1 and rect.l or rect.r
			length = math.min(length * scale, direction == 1 and body.r - origin or origin - body.l)
			for _, obstacle in ipairs(obstacles) do
				local other = obstacle.rect
				if obstacle.id ~= id and rect.t > other.b and rect.b < other.t then
					local opposing = observed[obstacle.id]
					if item.direction and opposing and opposing.direction == -direction then
						if direction == 1 and other.l >= rect.r then
							length = math.min(length, (rect.r + opposing.rect.l) / 2 - origin - 2 * scale)
						elseif direction == -1 and other.r <= rect.l then
							length = math.min(length, origin - (rect.l + opposing.rect.r) / 2 - 2 * scale)
						end
					end
					if direction == 1 and other.l >= rect.r then
						length = math.min(length, other.l - origin - 4 * scale)
					elseif direction == -1 and other.r <= rect.l then
						length = math.min(length, origin - other.r - 4 * scale)
					elseif other.l < rect.r and other.r > rect.l then
						length = 0
					end
				end
			end
			local r, g, b = Color(config, snapshotSlots[id], tint, weapon)
			if r and length >= rect.r - rect.l + 8 * scale and type(item.button.CreateTexture) == 'function' then
				local entry = page[id]
				if entry and entry.button ~= item.button then
					entry.texture:Hide()
					entry = nil
				end
				if not entry then
					entry = { button = item.button, texture = item.button:CreateTexture(nil, 'BACKGROUND', nil, 7) }
					page[id] = entry
				end
				local texture = entry.texture
				texture:ClearAllPoints()
				local anchor = direction == 1 and 'LEFT' or 'RIGHT'
				texture:SetPoint(anchor, item.edge or item.button, anchor, 0, 0)
				local width = length / scale
				local textureHeight = (rect.t - rect.b) / scale * Layout():Number(height, 1, 0.25, 2)
				if fit == 'FIT' then
					width = math.min(width, textureHeight * aspect)
					textureHeight = width / aspect
				end
				texture:SetWidth(width)
				texture:SetHeight(textureHeight)
				texture:SetTexture(path)
				if asset == 'GRADIENTVERTICAL' then
					-- Reorient the horizontal fade: transparent at top, solid at bottom.
					texture:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
				else
					local left, right = bounds and bounds.left or 0, bounds and bounds.right or 1
					texture:SetTexCoord(direction == 1 and left or right, direction == 1 and right or left, bounds and bounds.top or 0, bounds and bounds.bottom or 1)
				end
				texture:SetVertexColor(r, g, b, alpha)
				texture:Show()
				local area = { l = direction == 1 and origin or origin - length, r = direction == 1 and origin + length or origin, t = rect.t, b = rect.b }
				obstacles[#obstacles + 1] = { id = id, rect = area }
			end
		end
	end
	return true
end
