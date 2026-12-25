local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local M = SNL.Viewport

local ceil = ceil

local function Get(info)
	return E.db.snl.misc.viewport[info[#info]]
end

local function Set(info, value)
	E.db.snl.misc.viewport[info[#info]] = value
	M:ForUpdateAll()
end

local function configTable()
	local width = ceil(E.screenWidth) / 2
	local height = ceil(E.screenHeight) / 2
	local options = ACH:Group(L['Viewport'], nil, 1, nil, nil, nil, nil, function()
		return not E.global.snl.advanced.general
	end)
	E.Options.args.snl.args.modules.args.viewport = options
	options.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, Get, Set, function()
		return M:IsViewportBlocked()
	end)

	local offsets = ACH:Group(L['Viewport'], nil, 2, nil, Get, Set, function()
		return M:IsViewportBlocked() or not E.db.snl.misc.viewport.enable
	end)
	options.args.viewport = offsets
	offsets.inline = true
	offsets.args.left = ACH:Range(L['Left Offset'], L['Set the offset from the left border of the screen.'], 1, { min = 0, max = width, step = 1 })
	offsets.args.right = ACH:Range(L['Right Offset'], L['Set the offset from the right border of the screen.'], 2, { min = 0, max = width, step = 1 })
	offsets.args.top = ACH:Range(L['Top Offset'], L['Set the offset from the top border of the screen.'], 3, { min = 0, max = height, step = 1 })
	offsets.args.bottom = ACH:Range(L['Bottom Offset'], L['Set the offset from the bottom border of the screen.'], 4, { min = 0, max = height, step = 1 })
end

tinsert(SNL.Configs, configTable)
