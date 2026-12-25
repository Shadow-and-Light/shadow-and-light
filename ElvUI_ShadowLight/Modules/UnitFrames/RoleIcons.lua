local SNL, _, E = unpack(ElvUI_ShadowLight)
local SUF, UF = SNL.UnitFrames, E.UnitFrames
local hooked = false

function SUF:ApplyRoleIcon(frame)
	local db = E.db.snl.media.roleIcons
	if not E.private.unitframe.enable or not db.unitframe or not frame then
		return
	end
	local icon = frame.GroupRoleIndicator
	if not icon or type(icon.IsShown) ~= 'function' then
		return
	end
	local shownOK, shown = pcall(icon.IsShown, icon)
	if not shownOK or E:IsSecretValue(shown) or shown ~= true then
		return
	end
	-- Core has already resolved allowRoles, forced preview, unit existence,
	-- combat visibility, and per-role settings. Only its public result is used.
	local role = frame.role
	if E:IsSecretValue(role) or (role ~= 'TANK' and role ~= 'HEALER' and role ~= 'DAMAGER') then
		return
	end
	local textures = SNL.rolePaths and SNL.rolePaths[db.style]
	local texture = textures and textures[role]
	if type(texture) == 'string' and type(icon.SetTexture) == 'function' then
		icon:SetTexture(texture)
	end
end

function SUF:InstallRoleIconHook()
	if hooked or not E.private.unitframe.enable or not E.db.snl.media.roleIcons.unitframe then
		return
	end
	if not UF or type(UF.UpdateRoleIcon) ~= 'function' then
		return
	end
	hooksecurefunc(UF, 'UpdateRoleIcon', function(frame)
		SUF:ApplyRoleIcon(frame)
	end)
	hooked = true
end

local function Update(frame, visited)
	if type(frame) ~= 'table' or visited[frame] or not frame.GroupRoleIndicator or not frame.db then
		return
	end
	visited[frame] = true
	-- The normal core update restores its texture/visibility when SNL is off.
	UF.UpdateRoleIcon(frame)
end

function SUF:RefreshRoleIcons()
	if not E.private.unitframe.enable or not UF or type(UF.UpdateRoleIcon) ~= 'function' then
		return
	end
	self:InstallRoleIconHook()
	local visited = {}

	for _, frame in pairs(E.oUF and E.oUF.objects or {}) do
		Update(frame, visited)
	end
	for _, frame in pairs(UF.units or {}) do
		Update(frame, visited)
	end
	for unit in pairs(UF.groupunits or {}) do
		Update(UF[unit], visited)
	end
end
