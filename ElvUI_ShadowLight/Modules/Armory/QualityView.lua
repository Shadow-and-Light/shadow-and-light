local SNL, _, E = unpack(ElvUI_ShadowLight)
local View = {}
SNL.ArmoryQualityView = View
local pages = { character = {}, inspect = {} }
local suffixes = {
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
local function Page(which)
	if type(which) == 'string' then
		local key = which:lower()
		if pages[key] then
			return key
		end
	end
end
local function Number(value, fallback, minimum, maximum)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= minimum and value <= maximum and value or fallback
end
function View:Hide(which)
	local page = pages[Page(which)]
	if not page then
		return false, 'invalid-page'
	end
	for _, entry in pairs(page) do
		entry.texture:Hide()
	end
	return true
end
function View:Render(which, frame, snapshot)
	local page = Page(which)
	if not page then
		return false, 'invalid-page'
	end
	local title = page == 'character' and 'Character' or 'Inspect'
	local config = E.db.snl.armory[page]
	config = config and config.quality
	if not config or not config.enable or not SNL:GetArmoryElementStatus(title, 'quality') then
		self:Hide(page)
		return false, 'disabled-or-yielded'
	end
	if not frame or E:IsSecretValue(snapshot) or type(snapshot) ~= 'table' or E:IsSecretValue(snapshot.slots) or type(snapshot.slots) ~= 'table' then
		self:Hide(page)
		return false, 'snapshot-unavailable'
	end
	local layout = SNL.ArmorySlotLayout
	if not layout then
		self:Hide(page)
		return false, 'layout-unavailable'
	end
	local alpha = Number(config.alpha, 0.8, 0, 1)
	for id, suffix in pairs(suffixes) do
		local button = _G[title .. suffix]
		local entry = pages[page][id]
		if entry and entry.button ~= button then
			entry.texture:Hide()
			pages[page][id] = nil
			entry = nil
		end
		local r, g, b = layout:QualityColor(snapshot.slots[id])
		local valid = button and type(button.CreateTexture) == 'function'
		if valid and type(button.IsForbidden) == 'function' then
			local ok, forbidden = pcall(button.IsForbidden, button)
			valid = ok and not E:IsSecretValue(forbidden) and forbidden == false
		end
		if valid and r then
			if not entry then
				entry = { button = button, texture = button:CreateTexture(nil, 'OVERLAY') }
				pages[page][id] = entry
			end
			local texture = entry.texture
			local settings = layout:SlotPlacement(config, id)
			layout:Apply(texture, button, id, settings, { anchor = 'OUTSIDE', thickness = 2, gap = 2 })
			texture:SetColorTexture(r, g, b, alpha)
			texture:Show()
		elseif entry then
			entry.texture:Hide()
		end
	end
	return true
end
