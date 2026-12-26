local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local Progress, Compare = SNL.Datatexts.raidProgress, SNL.RaidComparison
local tooltip, UnitGUID = _G.GameTooltip, UnitGUID
local View = {}
SNL.ArmoryInspectProgress = View

function View:ShowData(data)
	local button = self.button
	if tooltip:IsForbidden() or not tooltip:IsOwned(button) then return end
	tooltip:ClearLines()
	local id = data and data.ids and data.ids[button.page]
	if id then
		tooltip:AddDoubleLine(Progress:RaidName(id), Compare:Counts(data, id, nil, true), 1, 0.82, 0, 1, 1, 1)
		tooltip:AddLine(' ')
		for i, boss in ipairs(Progress.raids[id].bosses) do
			tooltip:AddDoubleLine(Progress:BossName(boss), Compare:Counts(data, id, i, true), 1, 1, 1, 1, 1, 1)
		end
	else
		tooltip:AddLine(L['SNL_DT_RAID_PROGRESS'])
		if data and data.ids then
			for _, raid in ipairs(data.ids) do
				tooltip:AddDoubleLine(Progress:RaidName(raid), Compare:Counts(data, raid, nil, true), 1, 1, 1, 1, 1, 1)
			end
		else
			tooltip:AddLine(data and L['SNL_DT_UNAVAILABLE'] or L['SNL_RAID_LOADING'], 1, 1, 1)
		end
	end
	if data and data.ids then
		tooltip:AddLine(' ')
		local color = E.media.hexvaluecolor
		tooltip:AddDoubleLine(color .. L['SNL_DT_CURRENCY_HINT_LEFT'] .. '|r', L['SNL_RAID_NEXT'], 1, 1, 1, 1, 1, 1)
		tooltip:AddDoubleLine(color .. L['SNL_DT_CURRENCY_HINT_RIGHT'] .. '|r', L['SNL_RAID_PREVIOUS'], 1, 1, 1, 1, 1, 1)
	end
	tooltip:Show()
end

local function Leave(button)
	if not tooltip:IsForbidden() and tooltip:IsOwned(button) then tooltip:Hide() end
end

local function Show(button, click)
	if tooltip:IsForbidden() then return end
	local unit = T.PublicText(_G.InspectFrame.unit)
	if not unit or not button.guid or T.PublicText(UnitGUID(unit)) ~= button.guid then
		Leave(button)
		return
	end
	local data = Compare:Lookup(button.guid)
	if click and data and data.ids then
		button.page = (button.page + (click == 'RightButton' and -1 or 1)) % (#data.ids + 1)
	end
	View:ShowData(data)
end

local function Enter(button)
	if tooltip:IsForbidden() then return end
	button.page = 0
	tooltip:SetOwner(button, 'ANCHOR_BOTTOMRIGHT')
	Show(button)
end

function View:Hide()
	local button = self.button
	if button and button.guid then
		Leave(button)
		button.guid = nil
		button:Hide()
	end
end

function View:Render(frame, guid)
	local paper = _G.InspectPaperDollFrame
	if not paper or not E.db.snl.armory.inspect.raidProgress.enable or not Compare:IsSupported() then
		self:Hide()
		return
	end
	local skinned = SNL.ArmoryItemLevelView:GetTheme('Inspect') == 'elvui'
	local x = skinned and 9 or 74
	-- Reserve the native portrait and the centered Dressing Room or title area.
	local middle = paper.ViewButton and paper.ViewButton:GetWidth() or E:Scale(150)
	local space = (frame:GetWidth() - middle) / 2 - E:Scale(x + 4)
	if space < E:Scale(24) then
		self:Hide()
		return
	end
	local button = self.button
	if not button or button:GetParent() ~= paper then
		self:Hide()
		button = CreateFrame('Button', nil, paper, 'UIPanelButtonTemplate')
		self.button = button
		if skinned then E:GetModule('Skins'):HandleButton(button) end
		button:Point('TOPLEFT', paper, 'TOPLEFT', x, -39)
		button:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
		button:SetScript('OnEnter', Enter)
		button:SetScript('OnLeave', Leave)
		button:SetScript('OnClick', Show)
	end
	if button.guid and button.guid ~= guid then Leave(button) end
	button.guid = guid
	local compact = space < E:Scale(102)
	button:Size(compact and 24 or 102, 22)
	button:SetText(compact and '|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:14:14|t' or L['SNL_DT_RAID_PROGRESS'])
	button:Show()
end
