local SNL = unpack(ElvUI_ShadowLight)

-- Presence is runtime information, not a verdict that two addons conflict.
-- Do not cache false: load-on-demand addons can appear after our startup.
function SNL:IsCompatibilityAddOnLoaded(addon)
	if type(addon) ~= 'string' or addon == '' then
		return false
	end
	local query = C_AddOns and C_AddOns.IsAddOnLoaded or _G.IsAddOnLoaded
	return type(query) == 'function' and query(addon) == true or false
end

SNL._Compatibility = setmetatable({}, {
	__index = function(_, addon)
		return SNL:IsCompatibilityAddOnLoaded(addon)
	end,
})

-- Kept for legacy feature callers. A shared surface can be reported without
-- offering to disable another addon, editing settings, or forcing a reload.
function SNL:IncompatibleAddOn(addon)
	return self:IsCompatibilityAddOnLoaded(addon), 'overlap-unverified'
end
