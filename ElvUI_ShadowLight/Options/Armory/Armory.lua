local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions

local function Get(info)
	return Armory.Page(info).enable
end

local function Set(info, value)
	Armory.Page(info).enable = value
	Armory.Refresh()
end

local function Layout(info)
	return info[4] == 'character' and SNL.ArmoryCharacterLayout or SNL.ArmoryInspectLayout
end

local function ProviderHidden(info)
	if type(SNL.GetArmoryPageStatus) ~= 'function' then
		return true
	end
	local _, reason = SNL:GetArmoryPageStatus(Armory.PageName(info))
	return reason ~= 'reforgedarmory'
end

local function LayoutAvailable(info)
	local layout = Layout(info)
	return Armory.PageDisabled(info) or (layout and layout:GetCapabilities().supported == true)
end

local function NoConflict(info)
	local layout = Layout(info)
	return Armory.PageDisabled(info) or not layout or not layout:HasConflict()
end

local function PageOptions(which, order)
	local character = which == 'Character'
	local group = ACH:Group(character and L['Character Armory'] or L['Inspect Armory'], nil, order, 'tree')
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_RELEASE_DESC"], 1, nil, nil, nil, Get, Set)
	group.args.preview = ACH:Toggle(L["SNL_ARMORY_PREVIEW"], L["SNL_ARMORY_PREVIEW_DESC"], 2, nil, nil, nil, function()
		return SNL.Armory.preview == which
	end, function(_, value)
		SNL.Armory:PreviewGear(which, value)
	end, Armory.PageDisabled)
	group.args.provider = ACH:Description(L["SNL_ARMORY_OTHER_RA"], 3, nil, nil, nil, nil, nil, nil, ProviderHidden)
	group.args.layoutUnavailable = ACH:Description(L["SNL_ARMORY_LAYOUT_UNAVAILABLE"], 4, nil, nil, nil, nil, nil, nil, LayoutAvailable)
	group.args.layoutConflict = ACH:Description(L["SNL_ARMORY_LAYOUT_YIELDED"], 5, nil, nil, nil, nil, nil, nil, NoConflict)

	group.args.modelStyle = Armory.Background()
	group.args.enchant = Armory.EnchantText()
	group.args.gem = Armory.GemSockets()
	group.args.itemLevel = Armory.ItemLevel(which)
	group.args.quality = Armory.ItemQuality()
	group.args.controls = Armory.Model()
	group.args.decoration = Armory.SlotDecorations()
	group.args.appearance = Armory.Transmog(which)
	group.args.warningIndicator = Armory.WarningIndicator()
	group.args.identity = Armory.NameAndDetails()

	if character then
		group.args.durability = Armory.Durability()
		group.args.stats = Armory.Stats()
	end
	return group
end

local function configTable()
	if not SNL.initialized then return end

	local group = ACH:Group(L['Armory Mode'], L["SNL_ARMORY_NATIVE_DESC"], 1, 'tab')
	E.Options.args.snl.args.modules.args.armory = group
	group.args.character = PageOptions('Character', 3)
	group.args.inspect = PageOptions('Inspect', 4)
	group.args.enchantText = Armory.EnchantTextRules()
	group.args.styling = Armory.Appearance()
end

tinsert(SNL.Configs, configTable)
