local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local Fishing = SNL.Fishing

local Integer, Text = T.IsPublicInteger, T.PublicText

local function Call(func, ...)
	if type(func) ~= 'function' then
		return
	end
	local ok, a, b, c, d, e, f, g = pcall(func, ...)
	if not ok then
		return
	end
	return true, a, b, c, d, e, f, g
end
local function SpellName(id)
	local api = _G.C_Spell and _G.C_Spell.GetSpellInfo
	if api then
		local ok, info = Call(api, id)
		if ok and not E:IsSecretValue(info) and type(info) == 'table' and Text(info.name) then
			return info.name
		end
	else
		local ok, name = Call(_G.GetSpellInfo, id)
		if ok and Text(name) then
			return name
		end
	end
end

-- A typed, learned spellbook entry must match the fishing profession's public
-- localized name. SpellInfo is normalized here; actionID is never a spell ID.
local function BookSpell(index, name)
	local book = _G.C_SpellBook
	local enums = _G.Enum
	local bank = enums and enums.SpellBookSpellBank and enums.SpellBookSpellBank.Player
	local spellType = enums and enums.SpellBookItemType and enums.SpellBookItemType.Spell
	local id
	if book and book.GetSpellBookItemInfo and bank ~= nil and spellType ~= nil then
		local ok, info = Call(book.GetSpellBookItemInfo, index, bank)
		if not ok or E:IsSecretValue(info) or type(info) ~= 'table' or E:IsSecretValue(info.itemType) or info.itemType ~= spellType then
			return
		end
		if E:IsSecretValue(info.isOffSpec) or info.isOffSpec == true then
			return
		end
		if E:IsSecretValue(info.isPassive) or info.isPassive == true then
			return
		end
		id = info.spellID
		if not Integer(id, 1, 2147483647) then
			return
		end
		if book.IsSpellKnown then
			local knownOK, known = Call(book.IsSpellKnown, id, bank)
			if not knownOK or E:IsSecretValue(known) or known ~= true then
				return
			end
		end
	else
		local ok, kind, spellID = Call(_G.GetSpellBookItemInfo, index, _G.BOOKTYPE_SPELL or 'spell')
		if not ok or kind ~= 'SPELL' or not Integer(spellID, 1, 2147483647) then
			return
		end
		id = spellID
		if _G.IsSpellKnown then
			local knownOK, known = Call(_G.IsSpellKnown, id)
			if not knownOK or E:IsSecretValue(known) or known ~= true then
				return
			end
		end
	end
	if SpellName(id) == name then
		return id
	end
end

function Fishing:DiscoverSpell()
	local ok, _, _, _, profession = Call(_G.GetProfessions)
	if ok and Integer(profession, 1, 1000) then
		local infoOK, name, _, _, _, count, offset = Call(_G.GetProfessionInfo, profession)
		if infoOK and Text(name) and Integer(count, 1, 20) and Integer(offset, 0, 10000) then
			for index = offset + 1, offset + count do
				local id = BookSpell(index, name)
				if id then
					return id
				end
			end
		end
		return -- Never substitute an arbitrary spell if the profession exists.
	end
	-- Older clients expose fishing in the ordinary learned spellbook instead.
	local name = _G.PROFESSIONS_FISHING or _G.FISHING
	if not Text(name) then
		return
	end
	local tabsOK, tabs = Call(_G.GetNumSpellTabs)
	if not tabsOK or not Integer(tabs, 1, 20) then
		return
	end
	for tab = 1, tabs do
		local tabOK, _, _, offset, count = Call(_G.GetSpellTabInfo, tab)
		if tabOK and Integer(offset, 0, 10000) and Integer(count, 0, 1000) then
			for index = offset + 1, offset + count do
				local id = BookSpell(index, name)
				if id then
					return id
				end
			end
		end
	end
end

local function ClearButton(button)
	if not button then
		return
	end
	button:SetAttribute('type', nil)
	button:SetAttribute('spell', nil)
	button:SetAttribute('item', nil)
	button:Hide()
end
local function Button(parent, name, x)
	local button = CreateFrame('Button', name, parent, 'SecureActionButtonTemplate,UIPanelButtonTemplate')
	button:Size(112, 24)
	button:Point('LEFT', parent, 'LEFT', x, 0)
	button:RegisterForClicks('LeftButtonUp')
	button:SetAttribute('useOnKeyDown', false)
	return button
end
function Fishing:CreateButtons()
	if self.holder then
		return
	end
	self.holder = CreateFrame('Frame', 'SNL_FishingButtons', _G.UIParent, 'SecureHandlerStateTemplate')
	self.holder:Size(228, 24)
	self.holder:Point('CENTER', _G.UIParent, 'CENTER', 0, -140)
	self.castButton = Button(self.holder, 'SNL_FishingCastButton', 0)
	self.lureButton = Button(self.holder, 'SNL_FishingLureButton', 116)
	E:CreateMover(self.holder, 'SNL_FishingMover', L['Fishing'], nil, nil, nil, 'ALL,S&L')
end

function Fishing:IsSupported(feature)
	if feature == 'autoLoot' then
		return type(_G.IsFishingLoot) == 'function' and type(_G.GetNumLootItems) == 'function' and type(_G.LootSlot) == 'function'
	end
	return RegisterStateDriver ~= nil and UnregisterStateDriver ~= nil
end

function Fishing:GetStatus()
	return {
		casting = self.castStatus or 'disabled',
		lure = self.lureStatus or 'disabled',
		pending = self.pending == true,
		worldClick = 'pending-validation',
	}
end

function Fishing:OnEvent(event, ...)
	if event == 'LOOT_CLOSED' then
		self.lootSession = nil
	elseif event == 'LOOT_OPENED' then
		self:LootOpened(...)
	else
		self:ForUpdateAll()
	end
end

function Fishing:LootOpened(autoLoot)
	if not E.db.snl.professions.fishing.autoLoot or self.lootSession then
		return
	end
	if E:IsSecretValue(autoLoot) or autoLoot == true or (autoLoot ~= nil and type(autoLoot) ~= 'boolean') then
		return
	end
	local fishingOK, fishing = Call(_G.IsFishingLoot)
	local countOK, count = Call(_G.GetNumLootItems)
	if not fishingOK or E:IsSecretValue(fishing) or fishing ~= true or not countOK or not Integer(count, 0, 100) then
		return
	end
	if type(_G.LootSlot) ~= 'function' then
		return
	end
	self.lootSession = true
	for index = 1, count do
		pcall(_G.LootSlot, index)
	end
end

function Fishing:ForUpdateAll()
	local db = E.db.snl.professions.fishing
	local controls = db.easyCast or db.useLure
	local autoLoot = db.autoLoot and self:IsSupported('autoLoot')
	local active = controls or autoLoot
	local combat = InCombatLockdown()
	if not self.events and (active or self.holder) then
		self.events = CreateFrame('Frame')
		self.events:SetScript('OnEvent', function(_, event, ...)
			self:OnEvent(event, ...)
		end)
	end
	if self.events then
		self.events:UnregisterAllEvents()
		if autoLoot then
			self.events:RegisterEvent('LOOT_OPENED')
			self.events:RegisterEvent('LOOT_CLOSED')
		else
			self.lootSession = nil
		end
		if controls then
			for _, event in ipairs({ 'SPELLS_CHANGED', 'SKILL_LINES_CHANGED', 'PLAYER_ENTERING_WORLD', 'BAG_UPDATE_DELAYED' }) do
				self.events:RegisterEvent(event)
			end
		end
		if controls or (combat and self.holder) then
			self.events:RegisterEvent('PLAYER_REGEN_ENABLED')
		end
	end
	if combat then
		self.pending = self.holder ~= nil or controls == true
		return
	end
	self.pending = false
	self.castStatus, self.lureStatus = 'disabled', 'disabled'
	if not controls then
		if self.holder then
			if self.driver then
				UnregisterStateDriver(self.holder, 'visibility')
				self.driver = nil
			end
			ClearButton(self.castButton)
			ClearButton(self.lureButton)
			self.holder:Hide()
			E:DisableMover('SNL_FishingMover')
		end
		return
	end
	-- Without secure combat visibility no actionable helper is created.
	if type(_G.RegisterStateDriver) ~= 'function' or type(_G.UnregisterStateDriver) ~= 'function' then
		self.castStatus = db.easyCast and 'unavailable' or 'disabled'
		self.lureStatus = db.useLure and 'unavailable' or 'disabled'
		return
	end
	self:CreateButtons()
	ClearButton(self.castButton)
	ClearButton(self.lureButton)
	if db.easyCast then
		local spellID = self:DiscoverSpell()
		self.castStatus = spellID and 'ready' or 'unavailable'
		self.castButton:SetText(L['Fishing'] .. (spellID and '' or ' - ' .. L['SNL_FISHING_UNAVAILABLE']))
		self.castButton:SetAttribute('type', spellID and 'spell' or nil)
		self.castButton:SetAttribute('spell', spellID)
		self.castButton:Show()
	end
	if db.useLure then
		local id = db.lureItemID
		local countAPI = _G.C_Item and _G.C_Item.GetItemCount or _G.GetItemCount
		local countOK, count
		if Integer(id, 1, 2147483647) then
			countOK, count = Call(countAPI, id)
		end
		local available = countOK and Integer(count, 1, 2147483647)
		self.lureStatus = available and 'ready' or 'unavailable'
		self.lureButton:SetText(L['SNL_FISHING_LURE_BUTTON'] .. (available and '' or ' - ' .. L['SNL_FISHING_UNAVAILABLE']))
		self.lureButton:SetAttribute('type', available and 'item' or nil)
		self.lureButton:SetAttribute('item', available and 'item:' .. id or nil)
		self.lureButton:Show()
	end
	E:EnableMover('SNL_FishingMover')
	if not self.driver then
		RegisterStateDriver(self.holder, 'visibility', '[combat] hide; show')
		self.driver = true
	end
end

Fishing.ToggleOptions = Fishing.ForUpdateAll
function Fishing:Initialize()
	if not SNL.initialized then
		return
	end
	self:ForUpdateAll()
end
SNL:RegisterModule('Fishing')
