local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local View = {}
SNL.ArmoryEnhancementView = View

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
local pages = { character = {}, inspect = {} }
local prefixes = { character = 'Character', inspect = 'Inspect' }
local titles = { character = 'Character', inspect = 'Inspect' }

local function Page(which)
	if type(which) == 'string' then
		local key = which:lower()
		if pages[key] then
			return key
		end
	end
end

local function Number(value, fallback, minimum, maximum)
	if E:IsSecretValue(value) or type(value) ~= 'number' or value ~= value then
		return fallback
	end
	return math.max(minimum, math.min(maximum, value))
end

local function Text(value)
	return not E:IsSecretValue(value) and type(value) == 'string' and value ~= '' and value or nil
end

local animationTypes = { PULSE = 'Alpha', BOUNCE = 'Translation', ROCK = 'Rotation' }

local function StopAnimation(entry)
	if entry.activeAnimation then
		entry.activeAnimation.group:Stop()
		entry.activeAnimation = nil
	end
end

local function MissingAnimation(entry, config, missing, mirrorSide)
	local kind = missing and animationTypes[Text(config.missingAnimation)]
	if not kind or type(entry.enchant.CreateAnimationGroup) ~= 'function' then
		StopAnimation(entry)
		return
	end

	-- Cache each effect on its label. Equipment refreshes should leave a running cycle alone.
	local cycle = Number(config.missingCycle, 2, 0.8, 5)
	-- Restart both columns together when mirroring changes during Rock.
	local rockSide = kind == 'Rotation' and mirrorSide or nil
	entry.animations = entry.animations or {}
	local effect = entry.animations[kind]
	if effect and entry.activeAnimation == effect and effect.cycle == cycle and effect.rockSide == rockSide and effect.group:IsPlaying() then
		return
	end
	StopAnimation(entry)
	if not effect then
		local group = entry.enchant:CreateAnimationGroup()
		group:SetLooping('BOUNCE')
		local motion = group:CreateAnimation(kind)
		motion:SetSmoothing('IN_OUT')
		if kind == 'Alpha' then
			motion:SetFromAlpha(1)
			motion:SetToAlpha(0.4)
		elseif kind == 'Translation' then
			motion:SetOffset(0, 3)
		else
			motion:SetOrigin('CENTER', 0, 0)
		end
		effect = { group = group, motion = motion }
		entry.animations[kind] = effect
	end
	if kind == 'Rotation' then
		effect.motion:SetDegrees(rockSide == 'RIGHT' and -6 or 6)
		effect.rockSide = rockSide
	end
	-- BOUNCE plays the animation forward and back once per cycle.
	effect.motion:SetDuration(cycle / 2)
	effect.cycle = cycle
	entry.activeAnimation = effect
	effect.group:Play()
end

local function HideEnchant(entry)
	if entry.enchant then
		StopAnimation(entry)
		entry.enchant:Hide()
	end
end

local function HideSockets(entry, first)
	for index = first or 1, #entry.sockets do
		local socket = entry.sockets[index]
		if socket.active then
			socket.active:Hide()
			socket.active = nil
		end
	end
end

local function Hide(entry)
	if entry then
		HideEnchant(entry)
		HideSockets(entry)
	end
end

function View:Hide(which)
	local key = Page(which)
	if not key then
		return false, 'invalid-page'
	end
	for _, entry in pairs(pages[key]) do
		Hide(entry)
	end
	return true
end

function View:EnchantColor(config, missing)
	local color = config[missing and 'missingColor' or 'color']
	if E:IsSecretValue(color) or type(color) ~= 'table' then
		return 1, missing and 0.2 or 1, missing and 0 or 1
	end
	return Number(color.r, 1, 0, 1), Number(color.g, missing and 0.2 or 1, 0, 1), Number(color.b, missing and 0 or 1, 0, 1)
end

local weaponPoints = {
	TOP = { 'BOTTOM', 'CENTER' },
	CENTER = { 'CENTER', 'CENTER' },
	BOTTOM = { 'TOP', 'CENTER' },
	LEFT = { 'RIGHT', 'RIGHT' },
	RIGHT = { 'LEFT', 'LEFT' },
}

local emptyPlacement = {}
local function EnchantPlacement(config, slotID)
	if slotID < 16 then
		return config
	end
	local weapons = config.weapons
	if E:IsSecretValue(weapons) or type(weapons) ~= 'table' then
		return emptyPlacement
	end
	local weapon = weapons[slotID]
	return not E:IsSecretValue(weapon) and type(weapon) == 'table' and weapon or emptyPlacement
end

-- The right column anchors the end of the line. Offset its vertical rise so
-- the first glyph stays level with the left column, even after truncation.
local function TextStartOffset(label, radians, maxWidth)
	if radians == 0 or math.abs(radians) == math.pi or type(label.GetStringWidth) ~= 'function' then
		return 0
	end
	local ok, width = pcall(label.GetStringWidth, label)
	return ok and Number(width, 0, 0, maxWidth) * math.sin(radians) or 0
end

local function PositionEnchant(label, button, slotID, config, startOffset)
	local layout = SNL.ArmorySlotLayout
	local weapon = slotID >= 16
	local anchor = Text(config.anchor)
	local x = Number(config.xOffset, 0, -100, 100)
	local y = Number(config.yOffset, 0, -100, 100)
	if anchor ~= 'TOP' and anchor ~= 'BOTTOM' then
		if weapon then
			local side = layout:WeaponOuterEdge(slotID)
			-- A two-weapon profile can put the off-hand label over the middle
			-- icon on an older client. Its side offsets don't apply above the slot.
			if not side and anchor == 'RIGHT' then x, y = 0, 0 end
			anchor = side or 'TOP'
		elseif anchor ~= 'CENTER' then
			anchor = 'TOP'
		end
	end
	label:ClearAllPoints()
	if weapon then
		local point = weaponPoints[anchor]
		if slotID == 18 and anchor == 'RIGHT' then
			button = layout:AmmoSlot(button) or button
		end
		label:Point(point[1], button, anchor, x, y)
		label:SetJustifyH(point[2])
	else
		layout:AnchorInnerText(label, button, slotID, anchor, x, y + startOffset)
	end
end

local function NewLabel(button)
	local label = button:CreateFontString(nil, 'OVERLAY')
	if type(label.EnableMouse) == 'function' then
		label:EnableMouse(false)
	end
	label:SetWordWrap(false)
	if type(label.SetMaxLines) == 'function' then
		label:SetMaxLines(1)
	end
	return label
end

local function ShowEnchant(entry, slotID, config, text, missing, mirrorSide, alignStarts)
	local layout = SNL.ArmorySlotLayout
	local placement = EnchantPlacement(config, slotID)
	local size = Number(placement.fontSize, 10, 8, 24)
	local width = Number(placement.width, 200, 40, 300)
	entry.enchant = entry.enchant or NewLabel(entry.button)
	local label = entry.enchant
	layout:ApplyTextFont(label, config, size)
	label:Size(width, size + 4)
	local radians = layout:ApplyTextRotation(label, placement.rotation, mirrorSide == 'RIGHT')
	-- Apply the page color after formatting without touching quality icons or the source tooltip.
	text = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|cn[%w_]+:', ''):gsub('|r', '')
	label:SetTextColor(View:EnchantColor(config, missing))
	label:SetText(text)
	local startOffset = 0
	if alignStarts and slotID < 16 and not layout.LeftSlots[slotID] then
		startOffset = TextStartOffset(label, radians, width)
	end
	PositionEnchant(label, entry.button, slotID, placement, startOffset)
	label:Show()
	MissingAnimation(entry, config, missing, mirrorSide)
end

local function Enchant(slot, config, rules)
	if slot.state == 'empty' then
		return
	end
	local details = slot.details
	local detail = details and details.enchant
	if type(detail) == 'table' and detail.state == 'ready' then
		local text = Text(detail.text)
		if text then
			local formatter = SNL.ArmoryEnchantText
			if formatter then
				local raw = slot.enhancements and slot.enhancements.enchant
				local result = formatter:Format(
					text,
					raw and raw.state == 'ready' and raw.id,
					rules,
					{ enabled = config.useTextRules, showQuality = config.showQuality, textFormat = config.textFormat }
				)
				if result.state == 'ready' then
					return result.text
				end
			end
			return text
		end
	end
	if slot.state == 'loading' or (details and details.state == 'loading') then
		return '…'
	end
	local raw = slot.enhancements and slot.enhancements.enchant
	if type(raw) == 'table' and raw.state == 'none' then
		if config.showMissing == true and SNL.ArmoryWarningIndicatorModel:IsEnchantMissing(slot) then
			return L["SNL_ARMORY_ENCHANT_MISSING"], true
		end
		return
	end
	if type(raw) == 'table' and raw.state == 'ready' then
		if SNL.ArmoryEnchantText and slot.state == 'ready' and (not details or details.state ~= 'restricted') then
			local result =
				SNL.ArmoryEnchantText:Format(nil, raw.id, rules, { enabled = config.useTextRules == true, showQuality = config.showQuality ~= false })
			if result.state == 'ready' then
				return result.text
			end
		end
		return '?'
	end
	-- Unknown records on ordinary unenchanted slots do not create false warnings.
end

local function Asset(value)
	if E:IsSecretValue(value) then
		return
	end
	if type(value) == 'number' and value > 0 and value < 2147483648 and value == math.floor(value) then
		return value
	end
	if type(value) == 'string' and value ~= '' and #value <= 260 and not value:find('|', 1, true) then
		return value
	end
end

local function Sockets(slot, maxSockets)
	local sockets = slot.details and slot.details.sockets
	local limit = math.floor(Number(maxSockets, 8, 1, 8))
	if
		slot.state == 'ready'
		and slot.details
		and not E:IsSecretValue(slot.details.source)
		and slot.details.source == 'legacy-game-tooltip'
		and type(sockets) == 'table'
		and not E:IsSecretValue(sockets.state)
		and sockets.state == 'unknown'
		and not E:IsSecretValue(sockets.ordering)
		and sockets.ordering == 'unknown'
		and not E:IsSecretValue(sockets.knownGems)
		and type(sockets.knownGems) == 'table'
	then
		local known = sockets.knownGems
		if #known == 0 or #known > 4 then
			return
		end
		local icons, previous = {}, 0
		for index = 1, #known do
			local gem = known[index]
			if E:IsSecretValue(gem) or type(gem) ~= 'table' or E:IsSecretValue(gem.gemIndex) or E:IsSecretValue(gem.state) or gem.state ~= 'filled' then
				return
			end
			local position = gem.gemIndex
			if type(position) ~= 'number' or position ~= math.floor(position) or position <= previous or position > 4 then
				return
			end
			local asset = Asset(gem.icon)
			if not asset then
				return
			end
			previous = position
			if index <= limit then
				icons[#icons + 1] = asset
			end
		end
		if #known > limit then
			icons[#icons + 1] = '…'
		end
		return icons
	end
	-- Partial/unknown lists must not imply a socket count or a complete layout.
	if slot.state ~= 'ready' or type(sockets) ~= 'table' or sockets.state ~= 'ready' or type(sockets.entries) ~= 'table' then
		return
	end
	local declared = sockets.count
	if E:IsSecretValue(declared) or type(declared) ~= 'number' or declared < 0 or declared >= math.huge or declared ~= math.floor(declared) then
		return
	end
	if declared == 0 then
		return
	end
	local count = math.min(declared, limit)
	local icons = {}
	for index = 1, count do
		local socket = sockets.entries[index]
		local asset
		if type(socket) == 'table' then
			if socket.state == 'filled' then
				asset = Asset(socket.icon)
			elseif socket.state == 'empty' then
				local kind = Text(socket.socketType)
				if kind and #kind <= 32 and kind:match('^[%a%d_%-]+$') then
					-- Same asset convention used by Blizzard TooltipDataRules.GemSocket.
					asset = 'Interface\\ItemSocketingFrame\\UI-EmptySocket-' .. kind
				end
			end
		end
		icons[index] = asset or '?'
	end
	if declared > count then
		icons[#icons + 1] = '…'
	end
	return icons
end

local function ShowSockets(entry, key, slotID, config, icons)
	local layout = SNL.ArmorySlotLayout
	local placement = layout:SlotPlacement(config, slotID)
	local anchor = Text(placement.anchor)
	if anchor ~= 'TOP' and anchor ~= 'CENTER' then
		anchor = 'BOTTOM'
	end
	local size = Number(placement.size, 12, 8, 24)
	local step = size + Number(placement.spacing, 2, 0, 20)
	local x = Number(placement.xOffset, 0, -100, 100)
	local y = Number(placement.yOffset, 0, -100, 100)
	local weapon = slotID >= 16
	-- Preserve the two units above and below the icons in the original text row.
	local inset = anchor == 'TOP' and -2 or anchor == 'BOTTOM' and 2 or 0
	y = y + (weapon and -inset or inset)

	for index, asset in ipairs(icons) do
		local socket = entry.sockets[index] or {}
		entry.sockets[index] = socket
		local region
		if asset == '?' or asset == '…' then
			socket.label = socket.label or NewLabel(entry.button)
			region = socket.label
			layout:ApplyTextFont(region, config, size, SNL.ArmoryItemLevelView:GetTheme(key) or 'blizzard')
			region:SetJustifyH('CENTER')
			region:SetText(asset)
		else
			socket.icon = socket.icon or entry.button:CreateTexture(nil, 'OVERLAY')
			region = socket.icon
			region:SetTexture(asset)
		end
		if socket.active and socket.active ~= region then
			socket.active:Hide()
		end
		socket.active = region
		region:ClearAllPoints()
		region:Size(size, size)
		if weapon then
			local offset = (index - (#icons + 1) / 2) * step
			region:Point(weaponPoints[anchor][1], entry.button, anchor, x + offset, y)
		else
			-- Keep tooltip order left to right. Count from the slot-facing end on each side.
			local distance = layout.LeftSlots[slotID] and index - 1 or #icons - index
			layout:AnchorInner(region, entry.button, slotID, anchor, x + distance * step, y)
		end
		region:Show()
	end
	HideSockets(entry, #icons + 1)
end

-- Only unnamed regions are owned. Native slot scripts and tooltips stay untouched.
function View:Render(which, frame, snapshot)
	local key = Page(which)
	if not key then
		return false, 'invalid-page'
	end
	local armory = E.db.snl.armory
	local config = armory[key]
	local allowed = {}
	for _, element in ipairs({ 'enchant', 'gem' }) do
		allowed[element] = SNL:GetArmoryElementStatus(titles[key], element)
		allowed[element] = allowed[element] and config and config.enable and config[element] and config[element].enable
	end
	if not allowed.enchant and not allowed.gem then
		self:Hide(key)
		return false, 'disabled-or-yielded'
	end
	if not frame or type(snapshot) ~= 'table' or type(snapshot.slots) ~= 'table' then
		self:Hide(key)
		return false, 'snapshot-unavailable'
	end
	local layout = SNL.ArmorySlotLayout
	local mirrorRotation = allowed.enchant and not E:IsSecretValue(config.enchant.mirrorRotation) and config.enchant.mirrorRotation == true
	local alignStarts = allowed.enchant and not mirrorRotation and not E:IsSecretValue(config.enchant.alignTextStarts) and config.enchant.alignTextStarts == true
	for slotID, suffix in pairs(slots) do
		local button = _G[prefixes[key] .. suffix]
		local entry = pages[key][slotID]
		if entry and entry.button ~= button then
			Hide(entry)
			pages[key][slotID], entry = nil, nil
		end
		local slot = snapshot.slots[slotID]
		if button and type(slot) == 'table' then
			local text, missing
			if allowed.enchant then
				text, missing = Enchant(slot, config.enchant, E.global.snl.armory.enchantText.rules)
			end
			local icons = allowed.gem and Sockets(slot, config.gem.maxSockets)
			if not entry and (text or icons) then
				entry = { button = button, sockets = {} }
				pages[key][slotID] = entry
			end
			if entry then
				if text then
					local mirrorSide = mirrorRotation and slotID < 16 and (layout.LeftSlots[slotID] and 'LEFT' or 'RIGHT')
					ShowEnchant(entry, slotID, config.enchant, text, missing, mirrorSide, alignStarts)
				else
					HideEnchant(entry)
				end
				if icons then
					ShowSockets(entry, key, slotID, config.gem, icons)
				else
					HideSockets(entry)
				end
			end
		elseif entry then
			Hide(entry)
		end
	end
	return true
end
