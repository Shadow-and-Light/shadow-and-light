local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local View = {}
SNL.ArmoryAppearanceView = View
local pages = { character = {}, inspect = {} }
local titles = { character = 'Character', inspect = 'Inspect' }
local slots = {
	[1] = 'HeadSlot',
	[3] = 'ShoulderSlot',
	[4] = 'ShirtSlot',
	[5] = 'ChestSlot',
	[6] = 'WaistSlot',
	[7] = 'LegsSlot',
	[8] = 'FeetSlot',
	[9] = 'WristSlot',
	[10] = 'HandsSlot',
	[15] = 'BackSlot',
	[16] = 'MainHandSlot',
	[17] = 'SecondaryHandSlot',
	[18] = 'RangedSlot',
	[19] = 'TabardSlot',
}
local textures = {
	ANCHOR = 'Interface\\AddOns\\ElvUI_ShadowLight\\Media\\Textures\\Armory\\Icons\\Anchor',
	ARROW = 'Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up',
	CHECK = 'Interface\\Buttons\\UI-CheckBox-Check',
	ILLUSION = 'Interface\\AddOns\\ElvUI_ShadowLight\\Media\\Textures\\Armory\\Icons\\Illusion',
}
local corners = { TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
local function Table(value)
	return not E:IsSecretValue(value) and type(value) == 'table' and value
end
local function Text(value)
	return not E:IsSecretValue(value) and type(value) == 'string' and value
end
local function Number(value, fallback, minimum, maximum)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= minimum and value <= maximum and value or fallback
end
local function Enabled(value)
	return not E:IsSecretValue(value) and value == true
end
local function NotDisabled(value)
	return not E:IsSecretValue(value) and value ~= false
end
local function Page(which)
	local name = Text(which)
	name = name and name:lower()
	return name and pages[name] and name
end
local function HideTooltip(hit)
	local tooltip = _G.GameTooltip
	if tooltip and type(tooltip.IsOwned) == 'function' and tooltip:IsOwned(hit) then
		tooltip:Hide()
	end
end
local function HideEntry(entry)
	for _, marker in pairs(entry.markers) do
		for _, region in ipairs(marker) do
			region:Hide()
		end
	end
	for _, list in pairs(entry.hits or {}) do
		for _, hit in ipairs(list) do
			hit.state = nil
			hit:UnregisterEvent('MODIFIER_STATE_CHANGED')
			HideTooltip(hit)
			hit:Hide()
		end
	end
end
function View:Hide(which)
	local page = pages[Page(which)]
	if not page then
		return false, 'invalid-page'
	end
	for _, entry in pairs(page) do
		HideEntry(entry)
	end
	return true
end
local function Color(value, fallback)
	value = Table(value) or fallback
	return Number(value.r, fallback.r, 0, 1), Number(value.g, fallback.g, 0, 1), Number(value.b, fallback.b, 0, 1), Number(value.a, 1, 0, 1)
end
local pink = { r = 1, g = 0.3, b = 1 }
local grey = { r = 0.6, g = 0.6, b = 0.6 }
local white = { r = 1, g = 1, b = 1 }
local orange = { r = 1, g = 0.5, b = 0 }
local green = { r = 0.2, g = 1, b = 0.2 }
local function Region(entry, kind, index)
	local marker = entry.markers[kind]
	if not marker then
		marker = {}
		entry.markers[kind] = marker
	end
	if not marker[index] then
		-- Texture regions have no mouse hit area. Native item actions/tooltips stay intact.
		marker[index] = entry.button:CreateTexture(nil, 'OVERLAY', nil, 7)
	end
	return marker[index]
end
local function Anchor(value, fallback)
	local name = Text(value)
	return name and corners[name] and name or fallback
end
local function Place(region, button, anchor, x, y, width, height)
	region:ClearAllPoints()
	region:Point(anchor, button, anchor, x, y)
	region:Width(width)
	region:Height(height)
	region:SetTexCoord(0, 1, 0, 1)
end
local function Icon(entry, kind, path, anchor, x, y, size, color, fallback, mirror)
	local region = Region(entry, kind, 1)
	Place(region, entry.button, anchor, x, y, size, size)
	region:SetTexture(path)
	if mirror then
		local right = anchor:find('RIGHT', 1, true)
		local bottom = anchor:find('BOTTOM', 1, true)
		region:SetTexCoord(right and 1 or 0, right and 0 or 1, bottom and 1 or 0, bottom and 0 or 1)
	end
	region:SetVertexColor(Color(color, fallback))
	region:Show()
end
local function MainMarker(entry, config, hidden)
	local anchor = Anchor(config.anchor, 'TOPLEFT')
	local x, y = Number(config.xOffset, 1, -40, 40), Number(config.yOffset, -1, -40, 40)
	local size = Number(config.size, 14, 6, 40)
	local color = hidden and config.hiddenColor or config.color
	local fallback = hidden and grey or pink
	local style = Text(config.style)
	if style == 'BRACKET' or style == 'BAR' then
		local thickness = Number(config.thickness, 2, 1, 6)
		local width = style == 'BAR' and Number(config.barLength, 24, 6, 60) or size
		local horizontal = Region(entry, 'appearance', 1)
		Place(horizontal, entry.button, anchor, x, y, width, thickness)
		horizontal:SetColorTexture(Color(color, fallback))
		horizontal:Show()
		if style == 'BRACKET' then
			local vertical = Region(entry, 'appearance', 2)
			Place(vertical, entry.button, anchor, x, y, thickness, size)
			vertical:SetColorTexture(Color(color, fallback))
			vertical:Show()
		end
	else
		local selection = Text(config.texture) or 'ANCHOR'
		local path = textures[selection]
		if selection == 'CUSTOM' then
			local custom = Text(config.customTexture)
			if custom and #custom <= 512 and custom:match('^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee][\\/]') and not custom:find('[\r\n]') then
				path = custom
			end
		end
		Icon(entry, 'appearance', path or textures.ANCHOR, anchor, x, y, size, color, fallback, selection == 'ANCHOR')
	end
end
local function CountVisible(button, name)
	local count = button.Count or _G[name .. 'Count']
	if E:IsSecretValue(count) then
		return true
	end
	if not count then
		return false
	end
	if type(count.IsShown) ~= 'function' or type(count.GetText) ~= 'function' then
		return true
	end
	local shown = count:IsShown()
	if E:IsSecretValue(shown) then
		return true
	end
	if not shown then
		return false
	end
	local text = count:GetText()
	return E:IsSecretValue(text) or (type(text) == 'string' and text ~= '')
end
local function ItemLink(value)
	local link = Text(value)
	if not link or #link > 4096 or link:find('[%c]') then
		return
	end
	if link:match('^item:%d+:') or link:match('^item:%d+$') or link:find('|Hitem:%d+[:|]') then
		return link
	end
end
local function Current(hit)
	local state = hit.state
	if not state or not hit:IsShown() or not SNL:GetArmoryElementStatus(titles[state.page], 'appearance') then
		return
	end
	local armory = E.db.snl.armory
	local config = armory[state.page] and Table(armory[state.page].appearance)
	if not config or not Enabled(config.enable) then
		return
	end
	if state.kind == 'collection' and not (Table(config.collection) and Enabled(config.collection.enable)) then
		return
	end
	local guid = _G.UnitGUID(state.unit)
	if E:IsSecretValue(guid) or guid ~= state.guid then
		return
	end
	return state, config
end
local function Modified()
	if type(_G.IsModifiedClick) ~= 'function' then
		return false
	end
	local ok, value = pcall(_G.IsModifiedClick, 'CHATLINK')
	return ok and Enabled(value)
end
local function LinkFor(state)
	if state.kind == 'collection' then
		return ItemLink(state.fact.link)
	end
	return ItemLink(state.secondary and state.fact.secondarySourceLink or state.fact.sourceLink)
end
local function ActiveChatBox()
	local communities = _G.CommunitiesFrame
	local box = communities and communities.ChatEditBox
	if box and type(box.HasFocus) == 'function' then
		local ok, focused = pcall(box.HasFocus, box)
		if ok and Enabled(focused) and type(box.Insert) == 'function' then
			return box
		end
	end
	local util = _G.ChatFrameUtil
	local getter = util and util.GetActiveWindow or _G.ChatEdit_GetActiveWindow
	if type(getter) ~= 'function' then
		return
	end
	local ok, active = pcall(getter)
	if ok and not E:IsSecretValue(active) and active and type(active.Insert) == 'function' then
		return active
	end
end
local function UpdateClick(hit)
	local state = Current(hit)
	hit:EnableMouseClick(not not (state and LinkFor(state) and Modified() and ActiveChatBox()))
end
local function StateText(state)
	if state == 'collected' then
		return L["SNL_TRANSMOG_COLLECTED"], 0.2, 1, 0.2
	elseif state == 'uncollected' then
		return L["SNL_TRANSMOG_UNCOLLECTED"], 1, 0.5, 0
	elseif state == 'not-applicable' then
		return L["SNL_TRANSMOG_NOT_APPLICABLE"], 0.7, 0.7, 0.7
	end
	return _G.UNKNOWN or L["SNL_STATS_UNKNOWN"], 0.7, 0.7, 0.7
end
local function CollectionLine(tooltip, label, status, link)
	local text, r, g, b = StateText(Text(status))
	tooltip:AddDoubleLine(label, text, 1, 1, 1, r, g, b)
	link = ItemLink(link)
	if link then
		tooltip:AddLine(link, 1, 1, 1, true)
	end
end
local function ShowTooltip(hit)
	local state, config = Current(hit)
	if not state then
		return
	end
	local options = state.kind == 'collection' and config.collection or config
	if not NotDisabled(options.showTooltip) then
		HideTooltip(hit)
		return
	end
	local tooltip = _G.GameTooltip
	if not tooltip then
		return
	end
	tooltip:SetOwner(hit, 'ANCHOR_RIGHT')
	if state.kind == 'collection' then
		local fact = state.fact
		tooltip:SetText(L["SNL_TRANSMOG_COLLECTION"])
		CollectionLine(tooltip, _G.EQUIPPED or L["SNL_TRANSMOG_EQUIPPED"], fact.equippedCollectionState, fact.link)
		if not E:IsSecretValue(fact.baseSourceID) and not E:IsSecretValue(fact.appliedSourceID) and fact.baseSourceID and fact.appliedSourceID == fact.baseSourceID then
			tooltip:AddLine(L["SNL_TRANSMOG_SAME_AS_ITEM"], 0.7, 0.7, 0.7, true)
		else
			CollectionLine(tooltip, L["SNL_TRANSMOG_APPLIED"], fact.appliedCollectionState, fact.sourceLink)
		end
		if Number(fact.secondarySourceID, nil, 1, 2147483647) then
			CollectionLine(tooltip, L["SNL_TRANSMOG_SECONDARY"], fact.secondaryCollectionState, fact.secondarySourceLink)
		end
	else
		local link = LinkFor(state)
		if link then
			tooltip:SetHyperlink(link)
		else
			tooltip:SetText(L["SNL_TRANSMOG_APPLIED"])
			tooltip:AddLine(L["SNL_TRANSMOG_SOURCE_UNAVAILABLE"], 0.7, 0.7, 0.7, true)
		end
	end
	if LinkFor(state) then
		tooltip:AddLine(L["SNL_TRANSMOG_LINK_HINT"], 0.7, 0.7, 0.7, true)
	end
	tooltip:Show()
end
local function Interaction(entry, kind, index, region, state)
	if entry.interactionUnsupported then
		return
	end
	if InCombatLockdown() and entry.button:IsProtected() then
		return
	end
	entry.hits = entry.hits or {}
	entry.hits[kind] = entry.hits[kind] or {}
	local hit = entry.hits[kind][index]
	if not hit then
		hit = _G.CreateFrame('Button', nil, entry.button)
		if type(hit.EnableMouseClick) ~= 'function' or type(hit.EnableMouseMotion) ~= 'function' then
			entry.interactionUnsupported = true
			hit:EnableMouse(false)
			hit:Hide()
			return
		end
		hit:EnableMouseMotion(true)
		hit:EnableMouseClick(false)
		hit:RegisterForClicks('LeftButtonUp')
		if type(entry.button.GetFrameLevel) == 'function' then
			hit:SetFrameLevel(entry.button:GetFrameLevel() + 5)
		end
		hit:SetScript('OnEnter', function(self)
			self:RegisterEvent('MODIFIER_STATE_CHANGED')
			UpdateClick(self)
			ShowTooltip(self)
		end)
		hit:SetScript('OnEvent', function(self)
			UpdateClick(self)
		end)
		hit:SetScript('OnLeave', function(self)
			self:UnregisterEvent('MODIFIER_STATE_CHANGED')
			self:EnableMouseClick(false)
			HideTooltip(self)
		end)
		hit:SetScript('OnHide', function(self)
			self:UnregisterEvent('MODIFIER_STATE_CHANGED')
			self:EnableMouseClick(false)
			HideTooltip(self)
		end)
		hit:SetScript('OnClick', function(self, button)
			local current = Current(self)
			local link = current and LinkFor(current)
			local box = button == 'LeftButton' and Modified() and link and ActiveChatBox()
			if box then
				-- Match the native chat insertion branch directly. The broad
				-- InsertLink dispatcher can also edit macros or auction searches.
				box:Insert(link)
				if type(box.SetFocus) == 'function' then
					box:SetFocus()
				end
			end
		end)
		entry.hits[kind][index] = hit
	end
	hit.state = state
	hit:ClearAllPoints()
	hit:Point('TOPLEFT', region, 'TOPLEFT', -2, 2)
	hit:Point('BOTTOMRIGHT', region, 'BOTTOMRIGHT', 2, -2)
	hit:Show()
	UpdateClick(hit)
end
function View:Render(which, frame, snapshot)
	local key = Page(which)
	if not key then
		return false, 'invalid-page'
	end
	self:Hide(key)
	local allowed, reason = SNL:GetArmoryElementStatus(titles[key], 'appearance')
	if not allowed then
		return false, reason
	end
	local armory = E.db.snl.armory
	local config = armory[key] and Table(armory[key].appearance)
	if not config or not Enabled(config.enable) then
		return false, 'disabled'
	end
	local data = Table(snapshot)
	local facts = data and Table(data.slots)
	if not frame or not facts or Text(data.appearanceKind) ~= 'applied-transmog' or not Text(data.unit) or not Text(data.guid) then
		return false, 'snapshot-unavailable'
	end
	for slotID, suffix in pairs(slots) do
		local button = _G[titles[key] .. suffix]
		local entry = pages[key][slotID]
		if entry and entry.button ~= button then
			pages[key][slotID], entry = nil, nil
		end
		local fact = Table(facts[slotID])
		local usable = not E:IsSecretValue(button) and button and type(button.CreateTexture) == 'function'
		if usable and type(button.IsForbidden) == 'function' then
			local ok, forbidden = pcall(button.IsForbidden, button)
			usable = ok and not E:IsSecretValue(forbidden) and forbidden == false
		end
		if usable and fact and Text(fact.state) == 'ready' then
			local appearance = Text(fact.appearance)
			local secondary = Text(fact.secondaryAppearance)
			-- One slot marker represents either shoulder/paired appearance.
			if secondary == 'applied' then
				appearance = 'applied'
			elseif secondary == 'hidden' and appearance ~= 'applied' then
				appearance = 'hidden'
			end
			local main = appearance == 'applied' or (appearance == 'hidden' and NotDisabled(config.showHidden))
			local illusionState = Text(fact.illusionState)
			local illusion = NotDisabled(config.showIllusions)
				and (illusionState == 'applied' or (illusionState == 'hidden' and NotDisabled(config.showHidden)))
			local collection = key == 'inspect' and Table(config.collection)
			local collectionState = Text(fact.collectionState)
			local secondaryCollection = Text(fact.secondaryCollectionState)
			if secondaryCollection == 'uncollected' then
				collectionState = 'uncollected'
			elseif
				secondaryCollection
				and secondaryCollection ~= 'collected'
				and secondaryCollection ~= 'not-applicable'
				and collectionState == 'collected'
			then
				collectionState = 'unknown'
			end
			local collected = collectionState == 'collected'
			local collect = collection
				and Enabled(collection.enable)
				and (collectionState == 'uncollected' or (collected and not E:IsSecretValue(collection.onlyUncollected) and collection.onlyUncollected == false))
			if collect and Anchor(collection.anchor, 'BOTTOMRIGHT') == 'BOTTOMRIGHT' and CountVisible(button, titles[key] .. suffix) then
				collect = false
			end
			if main or illusion or collect then
				if not entry then
					entry = { button = button, markers = {} }
					pages[key][slotID] = entry
				end
				if main then
					MainMarker(entry, config, appearance == 'hidden')
				end
				if illusion then
					Icon(
						entry,
						'illusion',
						textures.ILLUSION,
						Anchor(config.illusionAnchor, 'TOPRIGHT'),
						Number(config.illusionXOffset, -1, -40, 40),
						Number(config.illusionYOffset, -1, -40, 40),
						Number(config.illusionSize, 12, 6, 40),
						illusionState == 'hidden' and config.hiddenColor or config.illusionColor,
						illusionState == 'hidden' and grey or white
					)
				end
				if collect then
					local region = Region(entry, 'collection', 1)
					local size = Number(collection.size, 6, 4, 20)
					Place(
						region,
						button,
						Anchor(collection.anchor, 'BOTTOMRIGHT'),
						Number(collection.xOffset, -1, -40, 40),
						Number(collection.yOffset, 1, -40, 40),
						size,
						size
					)
					region:SetColorTexture(Color(collected and collection.collectedColor or collection.color, collected and green or orange))
					region:Show()
				end
				for _, kind in ipairs({ 'appearance', 'collection' }) do
					if (kind == 'appearance' and main) or (kind == 'collection' and collect) then
						local state = {
							page = key,
							kind = kind,
							fact = fact,
							unit = data.unit,
							guid = data.guid,
							secondary = kind == 'appearance' and (secondary == 'applied' or (secondary == 'hidden' and Text(fact.appearance) ~= 'applied')),
						}
						for index, region in ipairs(entry.markers[kind] or {}) do
							if region:IsShown() then
								Interaction(entry, kind, index, region, state)
							end
						end
					end
				end
			end
		end
	end
	return true
end
