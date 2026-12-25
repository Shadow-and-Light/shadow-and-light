local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

local function configTable()
	if not SNL.initialized then
		return
	end
	local modules = E.Options.args.snl.args.modules.args
	local options = modules.minimap or ACH:Group(L['Minimap'], nil, 1, 'tab')
	modules.minimap = options
	options.childGroups = 'tab'
	-- Preserve independently registered instance/travel groups in either load order.
	options.args.elvuibars = ACH:Group(L['General'], nil, 3)
	options.args.elvuibars.args.rectangle = ACH:Toggle(L['Rectangle Minimap'], L['SNL_MINIMAP_CROP_DESC'], 2, nil, nil, nil, function()
		return E.db.snl.minimap.rectangle
	end, function(_, value)
		E.db.snl.minimap.rectangle = value
		SNL.RectangleMinimap:ForUpdateAll()
	end, function()
		return not E.private.general.minimap.enable or not SNL.RectangleMinimap.ForUpdateAll
	end)
	options.args.elvuibars.args.status = ACH:Description(function()
		local module = SNL.RectangleMinimap
		local state, reason = 'unavailable', nil
		if module.GetStatus then
			state, reason = module:GetStatus()
		end
		if reason == 'release-pending' then
			return L['SNL_MINIMAP_CROP_RELEASE_PENDING']
		end
		local keys = {
			combat = 'SNL_MINIMAP_CROP_COMBAT',
			yielded = 'SNL_MINIMAP_CROP_YIELDED',
			circle = 'SNL_MINIMAP_CROP_CIRCLE',
			unavailable = 'SNL_MINIMAP_CROP_UNAVAILABLE',
		}
		return keys[state] and L[keys[state]] or ''
	end, 3)
end

tinsert(SNL.Configs, configTable)
