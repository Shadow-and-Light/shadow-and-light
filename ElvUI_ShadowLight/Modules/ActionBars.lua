local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local A, AB = SNL.Actionbars, E.ActionBars
local GetActionSpell = C_ActionBar and C_ActionBar.GetSpell
local GetTargetSpellID = C_Spell and C_Spell.GetTargetSpellID
local SpellIsTargeting = SpellIsTargeting
local records, hooked, waiting = {}, false, false
local targetEvents, targetSpellID
local previewAnchors = setmetatable({}, { __mode = 'k' })

function A:IsSupported()
	return AB and AB.Initialized and type(AB.handledBars) == 'table' and type(AB.PositionAndSizeBar) == 'function' or false
end

function A:GetStatus()
	return { supported = self:IsSupported(), pending = waiting }
end

local function Requested()
	local db = E.db.snl.actionbar
	return SNL.initialized and E.private.actionbar.enable and db.checkedtexture == true and A:IsSupported()
end

local function Hide(record)
	for _, edge in ipairs(record.edges) do
		edge:Hide()
	end
end

local function Wait(enabled)
	if enabled and not waiting then
		A:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		waiting = true
	elseif not enabled and waiting then
		A:UnregisterEvent('PLAYER_REGEN_ENABLED')
		waiting = false
	end
end

local function Number(value, default, minimum, maximum)
	if not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= minimum and value <= maximum then
		return value
	end
	return default
end

local function Color(color)
	local values = type(color) == 'table' and { color.r, color.g, color.b, color.a }
	if values then
		for index = 1, 4 do
			local value = values[index]
			if E:IsSecretValue(value) or type(value) ~= 'number' or value ~= value or value < 0 or value > 1 then
				return 0, 1, 0, 0.3
			end
		end
		return unpack(values)
	end
	return 0, 1, 0, 0.3
end

function A:GetBarNames()
	local names = {}
	for name in pairs(AB and AB.handledBars or {}) do
		if type(name) == 'string' and name:match('^bar%d+$') then
			names[#names + 1] = name
		end
	end
	table.sort(names, function(a, b)
		return tonumber(a:match('%d+')) < tonumber(b:match('%d+'))
	end)
	return names
end

function A:GetBorderStyle(barName)
	local db = E.db.snl.actionbar
	local custom = db.checkedBars[barName]
	local style = custom and custom.override == true and custom or db
	local r, g, b, a = Color(style.checkedColor)
	if style.checkedClassColor and E.myClassColor then
		-- Class color replaces RGB only; the user's opacity remains in effect.
		r, g, b = Color({ r = E.myClassColor.r, g = E.myClassColor.g, b = E.myClassColor.b, a = a })
	end
	return { checkedWidth = Number(style.checkedWidth, 2, 1, 6), checkedInset = Number(style.checkedInset, 0, 0, 8), checkedClassColor = style.checkedClassColor == true, checkedColor = { r = r, g = g, b = b, a = a } }
end

local anchors = { { 'TOPLEFT', 'TOPRIGHT' }, { 'BOTTOMLEFT', 'BOTTOMRIGHT' }, { 'TOPLEFT', 'BOTTOMLEFT' }, { 'TOPRIGHT', 'BOTTOMRIGHT' } }

local function Layout(record, button, style)
	local inset, width = style.checkedInset, style.checkedWidth
	local buttonWidth = type(button.GetWidth) == 'function' and Number(button:GetWidth(), 32, 1, 4096) or 32
	local buttonHeight = type(button.GetHeight) == 'function' and Number(button:GetHeight(), 32, 1, 4096) or 32
	inset = math.min(inset, math.max(0, (math.min(buttonWidth, buttonHeight) - width) / 2))
	-- The targeting reticle uses OVERLAY sublevels 2 and 3.
	local sublevel = button.TargetReticleAnimFrame and (E.db.snl.actionbar.checkedTargeting and 4 or 0)
	for index, edge in ipairs(record.edges) do
		if sublevel then
			edge:SetDrawLayer('OVERLAY', sublevel)
		end
		edge:ClearAllPoints()
		for _, point in ipairs(anchors[index]) do
			local x = point:find('LEFT') and inset or -inset
			local y = point:find('TOP') and -inset or inset
			edge:Point(point, button, point, x, y)
		end
		if index <= 2 then
			edge:Height(width)
		else
			edge:Width(width)
		end
	end
	record.width, record.inset = width, style.checkedInset
end

local function Edges(button)
	local record = { edges = {}, active = true }
	for index = 1, 4 do
		record.edges[index] = button:CreateTexture(nil, 'OVERLAY')
	end
	return record
end

local function SafeButton(button)
	if not button or type(button.GetChecked) ~= 'function' or type(button.CreateTexture) ~= 'function' then
		return false
	end
	if type(button.IsForbidden) == 'function' then
		local forbidden = button:IsForbidden()
		if E:IsSecretValue(forbidden) or forbidden ~= false then
			return false
		end
	end
	return true
end

local function MatchesTarget(button)
	if not targetSpellID then return false end

	-- LibActionButton resolves spells and spell macros on the active page.
	local id = button.GetSpellId and button:GetSpellId()
	if E:IsSecretValue(id) then return false end
	if id then return id == targetSpellID end

	-- Item actions can also place a ground target.
	local slot = button.action
	if not GetActionSpell or E:IsSecretValue(slot) or type(slot) ~= 'number' or slot <= 0 then return false end
	id = GetActionSpell(slot)
	return not E:IsSecretValue(id) and id == targetSpellID
end

function A:UpdateCheckedBorder(button, targetChanged)
	local record = records[button]
	if not record then
		return
	end
	if not record.active or not Requested() or not SafeButton(button) then
		Hide(record)
		return
	end
	local targeting = MatchesTarget(button)
	if targetChanged and not targeting and not record.targeting then return end
	record.targeting = targeting
	local checked = button:GetChecked()
	if not targeting and (E:IsSecretValue(checked) or checked ~= true) then
		Hide(record)
		return
	end
	local r, g, b, a = Color(self:GetBorderStyle(record.barName).checkedColor)
	for _, edge in ipairs(record.edges) do
		edge:SetColorTexture(r, g, b, a)
		edge:Show()
	end
end

-- Follow the player's targeting cursor independently of ElvUI's visual effects.
local function OnTargetingEvent(_, event, _, _, spellID, sentSpellID)
	if not targetSpellID and event ~= 'UNIT_SPELLCAST_RETICLE_TARGET' then return end
	-- SENT has a target name before the cast GUID and spell ID.
	if event == 'UNIT_SPELLCAST_SENT' then spellID = sentSpellID end
	local id = Number(spellID, nil, 1, 2147483647)
	local nextID
	if event == 'UNIT_SPELLCAST_RETICLE_TARGET' then
		nextID = id
		if not nextID and GetTargetSpellID then
			nextID = Number(GetTargetSpellID(), nil, 1, 2147483647)
		end
	elseif id and id ~= targetSpellID then
		return
	elseif not id and event ~= 'UNIT_SPELLCAST_RETICLE_CLEAR' and event ~= 'PLAYER_LEAVING_WORLD' then
		local aiming = SpellIsTargeting()
		if not E:IsSecretValue(aiming) and aiming then return end
	end

	if targetSpellID == nextID then return end
	targetSpellID = nextID
	for button, record in pairs(records) do
		if record.active and (targetSpellID or record.targeting) then
			A:UpdateCheckedBorder(button, true)
		end
	end
end

local function WatchTargeting(enabled)
	if not enabled then
		targetSpellID = nil
		if targetEvents then targetEvents:UnregisterAllEvents() end
		return
	end
	if not targetEvents then
		targetEvents = CreateFrame('Frame')
		targetEvents:SetScript('OnEvent', OnTargetingEvent)
	end
	if targetEvents:IsEventRegistered('UNIT_SPELLCAST_RETICLE_TARGET') then return end
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_RETICLE_TARGET', 'player')
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_RETICLE_CLEAR', 'player')
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_SENT', 'player')
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_FAILED', 'player')
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_SUCCEEDED', 'player')
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_STOP', 'player')
	targetEvents:RegisterUnitEvent('UNIT_SPELLCAST_INTERRUPTED', 'player')
	targetEvents:RegisterEvent('PLAYER_LEAVING_WORLD')
end

local function CreateBorder(button)
	local record = Edges(button)
	records[button] = record
	-- SetChecked is a widget post-hook; native action/checked logic runs first.
	hooksecurefunc(button, 'SetChecked', function()
		A:UpdateCheckedBorder(button)
	end)
end

function A:ForUpdateAll()
	if not self:IsSupported() or not E.private.actionbar.enable then
		self:HidePreview()
	end
	self:RefreshPreview()
	local enabled = Requested()
	WatchTargeting(enabled and E.db.snl.actionbar.checkedTargeting)
	if not enabled then
		Wait(false)
		for _, record in pairs(records) do
			record.active = false
			Hide(record)
		end
		return
	end
	if not hooked then
		hooksecurefunc(AB, 'PositionAndSizeBar', function()
			A:ForUpdateAll()
		end)
		hooked = true
	end
	local combat = InCombatLockdown()
	local seen, pending = {}, false
	-- Stable order also gives duplicated button references a deterministic owner.
	for _, barName in ipairs(self:GetBarNames()) do
		local bar = AB.handledBars[barName]
		local style = self:GetBorderStyle(barName)
		for _, button in pairs(bar.buttons or {}) do
			if not seen[button] and SafeButton(button) then
				seen[button] = true
				if not records[button] then
					if combat then
						pending = true
					else
						CreateBorder(button)
					end
				end
				if records[button] then
					local record = records[button]
					record.active, record.barName = true, barName
					if not combat then
						Layout(record, button, style)
					elseif record.width ~= style.checkedWidth or record.inset ~= style.checkedInset then
						pending = true
					end
				end
				self:UpdateCheckedBorder(button)
			end
		end
	end
	for button, record in pairs(records) do
		if not seen[button] then
			record.active = false
			Hide(record)
		end
	end
	Wait(pending)
end

function A:RefreshPreview()
	local preview = self.preview
	if not preview or not preview:IsShown() then
		return
	end
	if self.previewBar then
		local name = L['SNL_ACTIONBAR_BORDER_BAR'] .. ' ' .. self.previewBar:match('%d+')
		preview.widget:SetTitle(string.format(L['SNL_ACTIONBAR_BORDER_PREVIEW_BAR'], name))
		local db = E.db.snl.actionbar
		local custom = db.checkedBars[self.previewBar]
		preview.scope:SetText(custom and custom.override == true and L['SNL_ACTIONBAR_BORDER_PREVIEW_OVERRIDE'] or L['SNL_ACTIONBAR_BORDER_PREVIEW_INHERITED'])
	else
		preview.widget:SetTitle(L['SNL_ACTIONBAR_BORDER_PREVIEW_SHARED'])
		preview.scope:SetText(L['SNL_ACTIONBAR_BORDER_PREVIEW_SHARED_DESC'])
	end
	local style = self:GetBorderStyle(self.previewBar)
	Layout(preview.border, preview.sample, style)
	local r, g, b, a = Color(style.checkedColor)
	for _, edge in ipairs(preview.border.edges) do
		edge:SetColorTexture(r, g, b, a)
		edge:Show()
	end
end

function A:HidePreview()
	if self.preview then
		self.preview:Hide()
	end
end

function A:ShowPreview(barName)
	if not self:IsSupported() or InCombatLockdown() then
		return
	end
	local gui = E.Libs and E.Libs.AceGUI
	if not gui or type(gui.Create) ~= 'function' then
		return
	end
	if not self.preview then
		-- Native AceGUI supplies both the unskinned frame and ElvUI's optional
		-- Ace3 skin, including the title and Close button.
		local widget = gui:Create('Frame')
		local preview = widget.frame
		if preview.SetResizeBounds then
			preview:SetResizeBounds(220, 160)
		elseif preview.SetMinResize then
			preview:SetMinResize(220, 160)
		end
		widget:SetWidth(260)
		widget:SetHeight(190)
		widget:EnableResize(false)
		widget:SetStatusText('')
		-- This small preview has no status bar. Keep the native skin while
		-- giving its title breathing room and centering the existing Close button.
		widget.statustext:GetParent():Hide()
		if E.private.skins.ace3Enable then
			widget.titlebg:ClearAllPoints()
			widget.titlebg:Point('TOP', preview, 'TOP', 0, -2)
		end
		for _, child in ipairs({ preview:GetChildren() }) do
			if child.obj == widget and type(child.GetText) == 'function' and child:GetText() == _G.CLOSE then
				child:ClearAllPoints()
				child:Point('BOTTOM', preview, 'BOTTOM', 0, 17)
				break
			end
		end
		widget:SetCallback('OnClose', function()
			self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		end)
		preview.widget = widget
		preview:SetClampedToScreen(true)
		preview.scope = widget.content:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
		preview.scope:Point('TOPLEFT', widget.content, 'TOPLEFT', 4, -4)
		preview.scope:Point('TOPRIGHT', widget.content, 'TOPRIGHT', -4, -4)
		preview.scope:Height(36)
		preview.scope:SetJustifyH('CENTER')
		local sample = CreateFrame('Frame', nil, widget.content)
		sample:Size(48, 48)
		sample:Point('CENTER', widget.content, 'CENTER', 0, -10)
		local fill = sample:CreateTexture(nil, 'ARTWORK')
		fill:SetAllPoints()
		fill:SetColorTexture(0.25, 0.25, 0.25, 1)
		preview.sample, preview.border = sample, Edges(sample)
		self.preview = preview
	end
	self.previewBar = barName
	local dialog = E.Libs.AceConfigDialog
	local config = dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI
	local anchor = config and config.frame
	local preview = self.preview
	self.previewAnchor = anchor
	preview:ClearAllPoints()
	if anchor then
		if not previewAnchors[anchor] then
			anchor:HookScript('OnHide', function()
				if self.previewAnchor == anchor then
					self:HidePreview()
				end
			end)
			previewAnchors[anchor] = true
		end
		preview:Point('TOPLEFT', anchor, 'TOPRIGHT', 12, 0)
		preview:SetFrameStrata(anchor:GetFrameStrata())
		preview:SetFrameLevel(anchor:GetFrameLevel() + 10)
	else
		preview:Point('RIGHT', E.UIParent or _G.UIParent, 'RIGHT', -24, 0)
	end
	self.preview:Show()
	self:RegisterEvent('PLAYER_REGEN_DISABLED', 'HidePreview')
	self:RefreshPreview()
end

function A:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(A:GetName())
