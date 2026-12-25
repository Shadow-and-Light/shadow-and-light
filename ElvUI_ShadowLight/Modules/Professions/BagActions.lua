local SNL, _, E = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local watched = {}
local icons = { disenchant = 132853, lockpick = 136058, prospect = 134071, mill = 236229, key = 134239 }

local function Tooltip(button)
	GameTooltip:SetOwner(button, 'ANCHOR_TOP')
	GameTooltip:SetText(button.actionName)
	GameTooltip:Show()
end
local function HideTooltip()
	GameTooltip:Hide()
end
local function BagVisibility()
	if Pr:GetProcessingConfig().enable and not InCombatLockdown() then
		Pr:ForUpdateAll()
	end
end
function Pr:GetActionBag()
	if E.private.bags.enable then
		return E.Bags.BagFrame, true
	end
	local combined = _G.ContainerFrameCombinedBags
	if combined and combined:IsShown() then
		return combined, false
	end
	-- ContainerFrame1 is the backpack on older clients. Modern clients assign
	-- individual bag frames dynamically, so select bag zero explicitly.
	for index = 1, _G.NUM_CONTAINER_FRAMES or 13 do
		local bag = _G['ContainerFrame' .. index]
		if bag and (bag.GetID and bag:GetID() == 0 or index == 1 and not bag.GetID) then
			return bag, false
		end
	end
end
local function Watch(bag)
	if bag and not watched[bag] then
		watched[bag] = true
		bag:HookScript('OnShow', BagVisibility)
		bag:HookScript('OnHide', BagVisibility)
		if bag.UpdateSearchBox then
			hooksecurefunc(bag, 'UpdateSearchBox', BagVisibility)
		end
	end
end
function Pr:WatchActionBags()
	Watch(E.Bags and E.Bags.BagFrame)
	Watch(_G.ContainerFrameCombinedBags)
	for index = 1, _G.NUM_CONTAINER_FRAMES or 13 do
		Watch(_G['ContainerFrame' .. index])
	end
end
function Pr:ReleaseActionBag()
	local search = self.actionSearch
	if search then
		if search.box:GetParent() == search.bag then
			search.box:ClearAllPoints()
			for _, point in ipairs(search.points) do
				search.box:SetPoint(unpack(point))
			end
			search.box:SetWidth(search.width)
			if search.sort then
				search.sort:ClearAllPoints()
				for _, point in ipairs(search.sortPoints) do
					search.sort:SetPoint(unpack(point))
				end
			end
		end
		self.actionSearch = nil
	end
	local saved = self.actionToolbar
	if saved then
		local _, relative = saved.button:GetPoint(1)
		if relative == self.actionHolder then
			saved.button:ClearAllPoints()
			for _, point in ipairs(saved.points) do
				saved.button:SetPoint(unpack(point))
			end
		end
		self.actionToolbar = nil
	end
end
function Pr:PlaceActionBag(bag, elvui)
	self:ReleaseActionBag()
	local holder = self.actionHolder
	holder:ClearAllPoints()
	holder:SetFrameRef('bag', bag)
	holder:SetFrameStrata(elvui and bag:GetFrameStrata() or 'DIALOG')
	holder:SetFrameLevel(bag:GetFrameLevel() + 5)
	if elvui and bag.bagsButton and bag.vendorGraysButton then
		holder:Point('RIGHT', bag.bagsButton, 'LEFT', -5, 0)
		local button, points = bag.vendorGraysButton, {}
		for index = 1, button:GetNumPoints() do
			points[index] = { button:GetPoint(index) }
		end
		self.actionToolbar = { button = button, points = points }
		button:ClearAllPoints()
		button:Point('RIGHT', holder, 'LEFT', -5, 0)
	elseif not elvui and _G.BagItemSearchBox and _G.BagItemSearchBox:GetParent() == bag then
		local box = _G.BagItemSearchBox
		local sort = _G.BagItemAutoSortButton
		local point, relative, relativePoint, x, y = box:GetPoint(1)
		-- The search box is parented before Blizzard anchors it during login.
		-- UpdateSearchBox's posthook retries placement once that layout is ready.
		if not point or not sort or bag:GetWidth() <= 0 then
			holder:Hide()
			return
		end
		local points = {}
		for index = 1, box:GetNumPoints() do
			points[index] = { box:GetPoint(index) }
		end
		local width = box:GetWidth()
		local reserved = holder:GetWidth() + E:Scale(4)
		self.actionSearch = { box = box, bag = bag, points = points, width = width }
		local sortPoints = {}
		for index = 1, sort:GetNumPoints() do
			sortPoints[index] = { sort:GetPoint(index) }
		end
		self.actionSearch.sort, self.actionSearch.sortPoints = sort, sortPoints
		-- Use bag-relative geometry even before screen coordinates resolve on reload.
		local rightPadding = E:Scale(9)
		holder:SetPoint('RIGHT', bag, 'TOPRIGHT', -rightPadding, y + E:Scale(3) - sort:GetHeight() / 2)
		sort:ClearAllPoints()
		sort:SetPoint('TOPRIGHT', bag, 'TOPRIGHT', -rightPadding - reserved, y + E:Scale(3))
		local searchRight = bag:GetWidth() - rightPadding - reserved - sort:GetWidth() - E:Scale(4)
		local leftSpace = math.min(math.max(0, x - E:Scale(10)), math.max(0, E:Scale(24) + x - searchRight))
		box:ClearAllPoints()
		box:SetPoint(point, relative, relativePoint, x - leftSpace, y)
		box:SetWidth(math.max(E:Scale(24), searchRight - x + leftSpace))
	else
		-- Older clients without a search row keep controls inside the header.
		holder:Point('TOPRIGHT', bag, 'TOPRIGHT', -32, -8)
	end
	holder:SetShown(bag:IsShown())
end
function Pr:StyleActionButton(button, action)
	button:Size(20)
	button.actionName = action.name
	button.actionKey = action.key
	if not button.icon then
		local blizzard = E.private.skins.blizzard
		local skinned = E.private.bags.enable or blizzard.enable and blizzard.bags
		if skinned then
			button:SetTemplate()
			button:StyleButton()
		elseif SNL.Client == 'retail' then
			button:SetNormalAtlas('UI-HUD-ActionBar-IconFrame')
			button:GetNormalTexture():Size(24)
			button:GetNormalTexture():SetPoint('CENTER')
			button:SetPushedAtlas('UI-HUD-ActionBar-IconFrame-Down')
			button:SetHighlightAtlas('UI-HUD-ActionBar-IconFrame-Mouseover', 'ADD')
		else
			button:SetNormalTexture([[Interface\Buttons\UI-Quickslot2]])
			button:GetNormalTexture():Size(32)
			button:GetNormalTexture():SetPoint('CENTER')
			button:SetPushedTexture([[Interface\Buttons\UI-Quickslot-Depress]])
			button:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], 'ADD')
		end
		button.icon = button:CreateTexture(nil, 'ARTWORK')
		button.icon:SetInside()
		button.icon:SetTexCoord(unpack(E.TexCoords))
		button:SetScript('OnEnter', Tooltip)
		button:SetScript('OnLeave', HideTooltip)
		button:HookScript('PostClick', function(clicked)
			Pr:StartActionHover(clicked.actionKey)
		end)
	end
	button.icon:SetTexture(icons[action.key])
end
