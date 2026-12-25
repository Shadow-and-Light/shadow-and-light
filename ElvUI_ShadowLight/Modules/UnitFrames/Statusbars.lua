local SNL, _, E = unpack(ElvUI_ShadowLight)
local SUF, UF = SNL.UnitFrames, E.UnitFrames
local leases, setterHooks, reapply = {}, {}, {}
local hooked = false
local kinds = {
	power = 'powerbar',
	castbar = 'castbar',
	aurabars = 'aurabar',
	classpower = 'classbar',
	runes = 'classbar',
	additionalpower = 'classbar',
	eclipsebar = 'classbar',
	solarbar = 'classbar',
	thirdpower = 'classbar',
	stagger = 'classbar',
	totems = 'classbar',
}

local function Value(value)
	return SUF:PublicValue(value) and ((type(value) == 'string' and value ~= '') or (type(value) == 'number' and value > 0 and value < math.huge and value % 1 == 0))
end

local function Preferences(kind)
	local options = E.db.snl.unitframe.statusbarTextures
	local db = options[kind]
	local private = E.private.unitframe
	if not SNL.initialized or private.enable ~= true or not db or db.enable ~= true then
		return
	end
	local media = E.LSM or E.Libs and E.Libs.LSM
	if not media or type(media.Fetch) ~= 'function' then
		return
	end
	local ok, texture = pcall(media.Fetch, media, 'statusbar', db.texture, true)
	if ok and Value(texture) then
		return texture
	end
end

local function Current(bar)
	if not SUF:PublicValue(bar) or (type(bar) ~= 'table' and type(bar) ~= 'userdata') then
		return
	end
	if bar.IsForbidden then
		local ok, forbidden = SUF:ReadPublic(bar.IsForbidden, bar)
		if not ok or forbidden ~= false then
			return
		end
	end
	local region, method
	if type(bar.GetStatusBarTexture) == 'function' and type(bar.SetStatusBarTexture) == 'function' then
		local ok, result = SUF:ReadPublic(bar.GetStatusBarTexture, bar)
		if not ok then
			return
		end
		region, method = result, 'SetStatusBarTexture'
	elseif type(bar.GetObjectType) == 'function' and type(bar.SetTexture) == 'function' then
		local ok, objectType = SUF:ReadPublic(bar.GetObjectType, bar)
		if not ok or objectType ~= 'Texture' then
			return
		end
		region, method = bar, 'SetTexture'
	end
	if (type(region) ~= 'table' and type(region) ~= 'userdata') or type(region.GetTexture) ~= 'function' then
		return
	end
	local ok, texture = SUF:ReadPublic(region.GetTexture, region)
	if ok and Value(texture) then
		return texture, method, region
	end
end

local function Transparent(bar)
	if not SUF:PublicValue(bar.isTransparent) or bar.isTransparent then
		return true
	end
	local parent = bar.parent
	if not SUF:PublicValue(parent) then
		return true
	end
	if not parent and type(bar.GetParent) == 'function' then
		local ok, value = SUF:ReadPublic(bar.GetParent, bar)
		if not ok then
			return true
		end
		parent = value
	end
	if parent then
		local value = parent.isTransparent
		return not SUF:PublicValue(value) or value == true
	end
	return false
end

local function Write(bar, lease, texture)
	lease.writing = true
	lease.observedWrites = 0
	local ok = pcall(bar[lease.method], bar, texture)
	lease.writing = false
	return ok
end

local function Release(bar, lease)
	local current = Current(bar)
	if lease.active and current == nil then
		lease.reason = 'unavailable'
		return false
	end
	if lease.active and current == lease.applied and not Write(bar, lease, lease.baseline) then
		if Current(bar) == lease.applied then
			lease.reason = 'unavailable'
			return false
		end
	end
	leases[bar] = nil
	return true
end

local function Expected(texture, current, region)
	if type(texture) == 'number' then
		return texture
	end
	if type(_G.GetFileIDFromPath) == 'function' then
		local ok, id = SUF:ReadPublic(GetFileIDFromPath, texture)
		if ok and Value(id) then
			return texture, id
		end
		-- Addon files need not have a numeric game-asset ID. Their exact
		-- assigned path can still be proven by the texture's public readback.
		if texture:lower():gsub('\\', '/'):match('^interface/addons/') then
			return texture
		end
		if type(region.GetTextureFilePath) == 'function' then
			return texture, nil, true
		end
		return
	end
	if type(current) == 'string' then
		return texture
	end
	if type(region.GetTextureFilePath) == 'function' then
		return texture, nil, true
	end
end

local function Apply(bar, kind, choice, force, core)
	local lease = leases[bar]
	if lease and lease.writing then
		return
	end
	if not choice then
		if lease then
			Release(bar, lease)
		end
		return
	end
	local current, method, region = Current(bar)
	if not current or Transparent(bar) then
		if lease and not Release(bar, lease) then
			return
		end
		leases[bar] = { kind = kind, choice = choice, reason = 'unavailable' }
		return
	end
	if lease and lease.active and current ~= lease.applied then
		lease.active = false
		lease.yielded = true
	end
	if lease and lease.choice == choice and not force then
		if lease.active and not core then
			return
		end
		if lease.yielded and (not core or (lease.changes or 0) > 1) then
			return
		end
	end
	if lease and lease.active then
		if not Release(bar, lease) then
			return
		end
		current, method, region = Current(bar)
	end
	if not current then
		return
	end
	local expected, alternate, checkPath = Expected(choice, current, region)
	if expected == nil then
		leases[bar] = { kind = kind, choice = choice, reason = 'unavailable' }
		return
	end
	lease = { kind = kind, choice = choice, baseline = current, method = method, changes = 0 }
	leases[bar] = lease
	if not setterHooks[bar] then
		hooksecurefunc(bar, method, function()
			local record = leases[bar]
			if record and record.writing then
				record.observedWrites = record.observedWrites + 1
			elseif record then
				record.changes = (record.changes or 0) + 1
				record.active = false
				record.yielded = true
			end
		end)
		setterHooks[bar] = true
	end
	local written = Write(bar, lease, choice)
	local applied = Current(bar)
	local matches = applied ~= nil and (applied == expected or (alternate ~= nil and applied == alternate))
	if checkPath then
		local ok, path = SUF:ReadPublic(region.GetTextureFilePath, region)
		matches = ok and type(path) == 'string' and path == expected
	end
	if not matches or lease.observedWrites ~= 1 then
		if written then
			lease.yielded = true
		else
			lease.reason = 'unavailable'
		end
		return
	end
	lease.applied, lease.active = applied, true
	if not written then
		lease.reason = 'unavailable'
	end
end

function SUF:TextureCoreUpdated(bar)
	local kind = UF and UF.statusbars and kinds[UF.statusbars[bar]]
	if not kind then
		return
	end
	local choice = Preferences(kind)
	if not choice and not leases[bar] then
		return
	end
	if InCombatLockdown() then
		if leases[bar] then
			leases[bar].pendingCore = true
		end
		self:DeferOwnedUpdate()
		return
	end
	Apply(bar, kind, choice, false, true)
end

function SUF:InstallTextureHooks()
	if hooked or not UF or type(UF.Update_StatusBar) ~= 'function' then
		return
	end
	hooksecurefunc(UF, 'Update_StatusBar', function(_, bar)
		SUF:TextureCoreUpdated(bar)
	end)
	hooked = true
end

function SUF:RefreshOwnedTextures(forceAll)
	-- Resolve each selected media name once for this pass, even across raid frames.
	local choices = {}
	for kind in pairs(E.db.snl.unitframe.statusbarTextures) do
		choices[kind] = Preferences(kind)
	end
	local requested = next(choices) ~= nil
	if not requested and not next(leases) and not next(reapply) then
		return false
	end
	if InCombatLockdown() then
		return requested or next(leases) ~= nil
	end
	if requested then
		self:InstallTextureHooks()
	end
	local seen = {}
	for bar, source in pairs(UF and UF.statusbars or {}) do
		local kind = kinds[source]
		if kind then
			seen[bar] = true
			local lease = leases[bar]
			Apply(bar, kind, choices[kind], forceAll or reapply[kind], lease and lease.pendingCore)
			if leases[bar] then
				leases[bar].pendingCore = nil
			end
		end
	end
	for bar, lease in pairs(leases) do
		if not seen[bar] then
			Release(bar, lease)
		end
	end
	for kind in pairs(reapply) do
		reapply[kind] = nil
	end
	return false
end

function SUF:ReapplyTextureType(kind)
	if kind ~= 'powerbar' and kind ~= 'castbar' and kind ~= 'classbar' and kind ~= 'aurabar' then
		return false
	end
	reapply[kind] = true
	self:ForUpdateAll()
	return true
end

function SUF:GetTextureLeaseStatus(kind)
	local result = { active = 0, yielded = 0, unavailable = 0 }
	for _, record in pairs(leases) do
		if record.kind == kind then
			if record.reason then
				result.unavailable = result.unavailable + 1
			elseif record.active then
				result.active = result.active + 1
			elseif record.yielded then
				result.yielded = result.yielded + 1
			else
				result.unavailable = result.unavailable + 1
			end
		end
	end
	return result
end
