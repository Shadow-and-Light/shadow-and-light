local SNL, T, E, L, V, P, G = unpack(ElvUI_ShadowLight)

local CLOSE = CLOSE
local ACCEPT = ACCEPT
local CANCEL = CANCEL
local ReloadUI = ReloadUI

--Version check
E.PopupDialogs['SNL_VERSION_MISMATCH'] = {
	text = format(L['MSG_SLE_ELV_OUTDATED'], SNL.elvV, SNL.elvR),
	button1 = CLOSE,
	timeout = 0,
	whileDead = 1,
	preferredIndex = 3,
}

E.PopupDialogs['SLE_APPLY_FONT_WARNING'] = {
	text = L['SNL_MEDIA_STYLE_CONFIRM'],
	OnAccept = function(_, request)
		local ok, reason = SNL.Media:ApplyTextStyle(
			request.profile, request.font, request.fontSize, request.fontOutline, request.sections, request.relative
		)
		if not ok then
			SNL:Print(L['SNL_MEDIA_STYLE_FAILED'], 'warning')
		elseif reason == 'refresh-failed' then
			SNL:Print(L['SNL_MEDIA_STYLE_RELOAD'], 'warning')
		end
	end,
	button1 = ACCEPT,
	button2 = CANCEL,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = true,
}

E.PopupDialogs['SLE_RESET_ALL'] = {
	text = L['SNL_RESET_PROFILE_CONFIRM'],
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function()
		SNL:Reset('all')
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = false,
}
