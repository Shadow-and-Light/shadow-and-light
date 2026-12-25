local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local Setup, state = {}, {}
SNL.Setup = Setup
local Presets = SNL.AuthorPresets
local authors = { darth = L["Darth's Config"], repooc = L["Repooc's Config"] }
local messages = {
	combat = 'SNL_PRESET_COMBAT',
	unavailable = 'SNL_PRESET_CLIENT_UNAVAILABLE',
	backend = 'SNL_PRESET_BACKEND',
	failed = 'SNL_PRESET_FAILED',
	selection = 'SNL_PRESET_SELECT_LAYOUT',
}

local function Page(number)
	E.PluginInstaller:SetPage(number, _G.PluginInstallFrame.CurrentPage)
end
local function Text(title, first, second, third)
	local frame = _G.PluginInstallFrame
	frame.SubTitle:SetText(title)
	frame.Desc1:SetText(first or '')
	frame.Desc2:SetText(second or '')
	frame.Desc3:SetText(third or '')
end
local function Button(index, label, callback, enabled)
	local button = _G.PluginInstallFrame['Option' .. index]
	-- ElvUI's SetupReset hides options but does not reset their enabled state.
	button:SetEnabled(enabled ~= false)
	button:SetText(label)
	button:SetScript('OnClick', callback)
	button:Show()
end

function Setup:Reset()
	state = {}
end

function Setup:Finish()
	E.private.snl.install_complete = true
	E.PluginInstaller:CloseInstall()
end

function Setup:SelectAuthor(author)
	if not authors[author] then
		return false
	end
	state.author, state.layout, state.error = author, nil, nil
	return true
end

function Setup:SelectLayout(id)
	local layout = Presets:Get(id)
	if not layout or layout.author ~= state.author or not layout.available then
		return false
	end
	state.layout, state.error = id, nil
	return true
end

function Setup:ApplySelected()
	local layout = Presets:Get(state.layout)
	if not layout or layout.author ~= state.author then
		state.error = 'selection'
		return false
	end
	if not layout.available then
		state.error = 'unavailable'
		return false
	end
	if state.applied and state.applied.id == layout.id and Presets:CurrentProfile() == state.applied.name then
		return true, state.applied.name
	end
	local ok, result = Presets:Apply(layout.id)
	if ok then
		state.applied, state.error = { id = layout.id, name = result }, nil
	else
		state.error = result
	end
	return ok, result
end

function Setup:SetArmory(enabled)
	if InCombatLockdown() then
		state.armoryError = 'combat'
		return false
	end
	local armory = E.db.snl.armory
	for _, page in ipairs({ 'character', 'inspect' }) do
		armory[page].enable = enabled
		armory[page].ilvl.enable = enabled
	end
	state.armoryError = nil
	SNL.Armory:ForUpdateAll()
	return true
end

local function ArmoryStatus()
	if state.armoryError then
		return L[messages[state.armoryError] or 'SNL_PRESET_FAILED']
	end
	for _, page in ipairs({ 'Character', 'Inspect' }) do
		local _, reason = SNL:GetArmoryItemLevelStatus(page)
		if reason == 'reforgedarmory' then
			return L['SNL_ARMORY_OTHER_RA']
		end
		if reason == 'elvui' then
			return L['SNL_ARMORY_OTHER_ELVUI']
		end
	end
	local db = E.db.snl.armory
	return db.character.enable and db.character.ilvl.enable and db.inspect.enable and db.inspect.ilvl.enable and L['Enabled'] or L['Disabled']
end

SNL.installTable = {
	Name = SNL.Title,
	Title = L['|cff9482c9Shadow & Light|r Installation'],
	tutorialImage = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Shared\Logos\ShadowLight\Banner]],
	tutorialImageSize = { 400, 100 },
	Pages = {
		function()
			if _G.PluginInstallFrame.PrevPage == 0 then
				Setup:Reset()
			end
			Text(format(L['Welcome to |cff9482c9Shadow & Light|r version %s!'], SNL.version), L['SNL_SETUP_INTRO'], L['SNL_SETUP_FEATURES'])
			Button(1, L['Skip Process'], function()
				Setup:Finish()
			end)
		end,
		function()
			Text(L['Author Presets'], L['SNL_PRESET_AUTHOR_DESC'], L['SNL_PRESET_REPOOC_UNAVAILABLE'])
			Button(1, authors.darth, function()
				Setup:SelectAuthor('darth')
				Page(3)
			end)
			Button(2, authors.repooc, function()
				Setup:SelectAuthor('repooc')
				Page(3)
			end)
			Button(3, L['SNL_PRESET_KEEP_CURRENT'], function()
				state.layout = nil
				Page(5)
			end)
		end,
		function()
			local available = Presets:List(state.author)
			local layout = available[1]
			local reason = not state.author and L['SNL_PRESET_SELECT_AUTHOR']
				or not layout and L['SNL_PRESET_REPOOC_UNAVAILABLE']
				or not layout.available and L['SNL_PRESET_CLIENT_UNAVAILABLE']
				or L['SNL_PRESET_LAYOUT_DESC']
			Text(authors[state.author] or L['Author Presets'], reason, L['SNL_PRESET_MODULES'])
			if layout then
				Button(1, L["Darth's Default Set"], function()
					if Setup:SelectLayout(layout.id) then
						Page(4)
					end
				end, layout.available)
			else
				Button(1, L['Author Presets'], function()
					Page(2)
				end)
			end
			Button(2, L['SNL_PRESET_KEEP_CURRENT'], function()
				state.layout = nil
				Page(5)
			end)
		end,
		function()
			local layout = Presets:Get(state.layout)
			local selected = layout and layout.available and layout.author == state.author
			local applied = selected and state.applied and state.applied.id == layout.id and Presets:CurrentProfile() == state.applied.name
			local status = state.error and L[messages[state.error] or 'SNL_PRESET_FAILED']
				or applied and format(L['SNL_PRESET_APPLIED'], state.applied.name)
				or L['SNL_PRESET_MODULES']
			Text(L['SNL_PRESET_REVIEW'], selected and authors[state.author] or L['SNL_PRESET_SELECT_LAYOUT'], L['SNL_PRESET_REVIEW_DESC'], status)
			Button(1, L['SNL_PRESET_APPLY'], function()
				Setup:ApplySelected()
				Page(4)
			end, selected and not applied or false)
			Button(2, L['SNL_PRESET_KEEP_CURRENT'], function()
				Page(5)
			end)
		end,
		function()
			Text(L['Armory Mode'], L['SNL_SETUP_ARMORY'], L['SNL_ARMORY_RELEASE_DESC'], ArmoryStatus())
			Button(1, L['Enable'], function()
				Setup:SetArmory(true)
				Page(5)
			end)
			Button(2, L['Disable'], function()
				Setup:SetArmory(false)
				Page(5)
			end)
		end,
		function()
			Text(L['Installation Complete'], L['SNL_SETUP_FINISH'])
			Button(1, L['Finished'], function()
				Setup:Finish()
			end)
		end,
	},
	StepTitles = { L['General'], L['Author Presets'], L['Layout'], L['SNL_PRESET_REVIEW'], L['Armory Mode'], L['Finished'] },
	StepTitlesColorSelected = { 0.53, 0.53, 0.93 },
}
