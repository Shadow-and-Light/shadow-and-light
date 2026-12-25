local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local BG = SNL.Backgrounds
local selectedPanel
local presets = {
	['show'] = L['SNL_BG_ALWAYS'],
	['[combat] show; hide'] = L['SNL_BG_COMBAT'],
	['[combat] hide; show'] = L['SNL_BG_NO_COMBAT'],
	['[group] hide; show'] = L['SNL_BG_SOLO'],
	['[group] show; hide'] = L['SNL_BG_GROUP'],
	['[group:party] show; hide'] = L['SNL_BG_PARTY'],
	['[group:raid] show; hide'] = L['SNL_BG_RAID'],
}

local function AtLimit()
	return not BG:NextPanelID()
end

local function AddPanel(copyID)
	local id = BG:AddPanel(nil, copyID)
	if id then
		selectedPanel = id
		BG:RefreshOptions()
	end
end

local function CreatePanelOptions(id)
	local function Get(info)
		return BG:GetPanel(id)[info[#info]]
	end
	local function Set(info, value)
		BG:GetPanel(id)[info[#info]] = value
		BG:ForUpdateAll()
	end
	local group = ACH:Group(BG:GetPanelName(id), nil, 5, nil, Get, Set)
	group.inline = true
	local args = group.args
	args.name = ACH:Input(L['Name'], nil, 1, nil, 'full', nil, nil, nil, nil, function(_, value)
		return #value <= 64 and not value:find('[%c|]')
	end)
	args.enabled = ACH:Toggle(L['Enable'], nil, 2)
	args.duplicate = ACH:Execute(L['SNL_BG_DUPLICATE'], L['SNL_BG_DUPLICATE_DESC'], 2.5, function()
		AddPanel(id)
	end, nil, nil, nil, nil, nil, AtLimit)
	args.delete = ACH:Execute(L['Delete'], nil, 3, function()
		BG:RemovePanel(id)
	end, nil, true)
	args.settings = ACH:Group(L['Panel Options'], nil, 4, nil, Get, Set)
	args.settings.inline = true
	args = args.settings.args
	args.width = ACH:Range(L['Width'], L['Sets width of the frame'], 1, { min = 50, max = math.ceil(E.screenWidth), step = 1 })
	args.height = ACH:Range(L['Height'], L['Sets height of the frame'], 2, { min = 20, max = math.ceil(E.screenHeight), step = 1 })
	args.texture = ACH:Input(L['Texture'], L['Set the texture to use in this frame. Requirements are the same as the chat textures.'] .. '\n' .. L['SNL_BG_TEXTURE_DESC'], 3, nil, 'full', nil, nil, nil, nil, function(_, value)
		return value == '' or BG:PanelTexture(value) and true or L['SNL_BG_TEXTURE_DESC']
	end)
	args.preview = ACH:Description(
		L['SNL_BG_PREVIEW'],
		3.5,
		nil,
		function()
			local panel = BG:GetPanel(id)
			local width, height = BG:PanelSize(panel)
			local scale = math.min(224 / width, 100 / height)
			return BG:PanelTexture(panel.texture), math.max(1, math.floor(width * scale + 0.5)), math.max(1, math.floor(height * scale + 0.5))
		end,
		nil,
		nil,
		nil,
		'full',
		function()
			return not BG:PanelTexture(BG:GetPanel(id).texture)
		end
	)
	args.template = ACH:Select(L['Backdrop Template'], nil, 4, { Default = DEFAULT, Transparent = L['Transparent'] })
	args.pethide = ACH:Toggle(L['Hide in Pet Battle'], L['Show/Hide this frame during Pet Battles.'], 5, nil, nil, nil, nil, nil, function()
		return not (C_PetBattles and type(C_PetBattles.IsInBattle) == 'function')
	end)
	args.clickthrough = ACH:Toggle(L['Click Through'], nil, 6)
	args.alpha = ACH:Range(L['Alpha'], nil, 7, { isPercent = true, min = 0, max = 1, step = 0.01 })
	args.preset = ACH:Select(
		L['SNL_BG_VISIBILITY_PRESET'],
		L['SNL_BG_VISIBILITY_DESC'],
		7.5,
		function()
			local visibility = BG:GetPanel(id).visibility
			if not BG:ValidateVisibility(visibility) or presets[visibility] then
				return presets
			end
			local values = { [visibility] = _G.CUSTOM or L['Custom'] }
			for condition, label in pairs(presets) do
				values[condition] = label
			end
			return values
		end,
		nil,
		nil,
		function()
			local visibility = BG:GetPanel(id).visibility
			return BG:ValidateVisibility(visibility) and visibility or nil
		end,
		function(_, value)
			if presets[value] then
				BG:GetPanel(id).visibility = value
				BG:ForUpdateAll()
			end
		end
	)
	args.visibility = ACH:Input(L['Visibility State'], nil, 8, nil, 'full', nil, nil, nil, nil, function(_, value)
		return BG:ValidateVisibility(value) or L['SNL_BG_VISIBILITY_INVALID']
	end)
	return group
end

function BG:RefreshOptions()
	local snl = E.Options and E.Options.args and E.Options.args.snl
	local modules = snl and snl.args.modules
	local options = modules and modules.args.backgrounds
	if not options then
		return
	end
	if not selectedPanel or not self:GetPanel(selectedPanel) then
		selectedPanel = nil
		for id = 1, self.MAX_PANELS do
			if self:GetPanel(id) then
				selectedPanel = id
				break
			end
		end
	end
	options.args.panel = selectedPanel and CreatePanelOptions(selectedPanel) or nil
end

local function configTable()
	if not SNL.initialized then
		return
	end
	local options = ACH:Group(L['Backgrounds'], nil, 1)
	E.Options.args.snl.args.modules.args.backgrounds = options
	local args = options.args
	args.intro = ACH:Description(L['BG_DESC'], 1)
	args.limit = ACH:Description(string.format(L['SNL_BG_PANEL_LIMIT'], BG.MAX_PANELS), 2)
	args.selectPanel = ACH:Select(
		L['Backgrounds'],
		nil,
		3,
		function()
			local values = {}
			for id = 1, BG.MAX_PANELS do
				if BG:GetPanel(id) then
					values[id] = BG:GetPanelName(id)
				end
			end
			return values
		end,
		nil,
		nil,
		function()
			return selectedPanel
		end,
		function(_, value)
			selectedPanel = value
			BG:RefreshOptions()
		end,
		function()
			return not selectedPanel
		end
	)
	args.add = ACH:Execute(L['New Panel'], nil, 4, function()
		AddPanel()
	end, nil, nil, nil, nil, nil, AtLimit)
	BG:RefreshOptions()
end

table.insert(SNL.Configs, configTable)
