local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local M = SNL:NewModule('PetBattleLayout', 'AceEvent-3.0')
SNL.PetBattleLayout = M

local Number = T.IsPublicNumber

local function Read(func, ...)
	if type(func) ~= 'function' then
		return
	end
	local ok, a, b, c, d, e = pcall(func, ...)
	if ok then
		return true, a, b, c, d, e
	end
end

local function Allowed()
	local skin = E.private.skins.blizzard
	return E.db.snl.skins.petbattles.enable and skin.enable and skin.petbattleui
end

local function Points(object)
	if not object then
		return
	end
	local ok, count = Read(object.GetNumPoints, object)
	if not ok or not T.IsPublicInteger(count, 0, 8) then
		return
	end
	local result = {}
	for index = 1, count do
		local pointOK, point, relative, relativePoint, x, y = Read(object.GetPoint, object, index)
		if not pointOK or E:IsSecretValue(point) or type(point) ~= 'string' or E:IsSecretValue(relative) or E:IsSecretValue(relativePoint) or type(relativePoint) ~= 'string' or not Number(x, -1e6, 1e6) or not Number(y, -1e6, 1e6) then
			return
		end
		result[index] = { point, relative, relativePoint, x, y }
	end
	return result
end

local function Same(a, b, tolerance)
	if not a or not b or #a ~= #b then
		return false
	end
	for index, point in ipairs(a) do
		local other = b[index]
		for field = 1, 3 do
			if point[field] ~= other[field] then
				return false
			end
		end
		if tolerance then
			if math.abs(point[4] - other[4]) > tolerance or math.abs(point[5] - other[5]) > tolerance then
				return false
			end
		elseif point[4] ~= other[4] or point[5] ~= other[5] then
			return false
		end
	end
	return true
end

local function Write(object, points, acquiring)
	if InCombatLockdown() or (acquiring and not Allowed()) then
		error('pet battle anchor policy changed')
	end
	object:ClearAllPoints()
	for _, point in ipairs(points) do
		if InCombatLockdown() or (acquiring and not Allowed()) then
			error('pet battle anchor policy changed')
		end
		object:SetPoint(unpack(point, 1, 5))
	end
end

local function Release(group)
	if InCombatLockdown() then
		return false
	end
	local retained = {}
	for _, lease in ipairs(group.leases or {}) do
		if Same(Points(lease.object), lease.applied) then
			local ok = pcall(Write, lease.object, lease.original)
			if not ok then
				local actual = Points(lease.object)
				if actual and (#actual == 0 or Same(actual, lease.applied)) then
					lease.applied = actual
					retained[#retained + 1] = lease
				end
			end
		end
	end
	group.leases = retained
	if group.holder and (not InCombatLockdown()) and #retained == 0 then
		group.holder:Hide()
		E:DisableMover(group.mover)
	end
	return #retained == 0
end

local function ObjectsMatch(group, plan)
	if not group.objects or #group.objects ~= #plan then
		return false
	end
	for index, entry in ipairs(plan) do
		if group.objects[index] ~= entry.object then
			return false
		end
	end
	return true
end

local function Scale(value)
	if type(E.Scale) ~= 'function' then
		return value
	end
	local ok, number = Read(E.Scale, E, value)
	return ok and Number(number, -1e6, 1e6) and number or nil
end

local function One(point, relative, relativePoint, x, y)
	return { { point, relative, relativePoint, x, y } }
end

local function Acquire(group, plan, createHolder)
	if not Allowed() or InCombatLockdown() then
		M.refreshAgain = true
		return 'pending'
	end
	if not ObjectsMatch(group, plan) then
		Release(group)
		group.blocked = false
		group.objects = {}
		for index, entry in ipairs(plan) do
			group.objects[index] = entry.object
		end
	end
	if group.blocked then
		return 'conflict'
	end
	if group.leases and #group.leases > 0 then
		for _, lease in ipairs(group.leases) do
			if lease.object.mover or not Same(Points(lease.object), lease.applied) then
				Release(group)
				group.blocked = true
				return 'conflict'
			end
		end
		group.holder:Show()
		E:EnableMover(group.mover)
		return 'ready'
	end
	-- Acquire only the source-backed core/native layout, never another mover's
	-- current anchors. Read every baseline before writing any group property.
	local baselines = {}
	for index, entry in ipairs(plan) do
		local original = Points(entry.object)
		if not entry.object or entry.object.mover or not Same(original, entry.expected, 0.01) then
			return 'conflict'
		end
		baselines[index] = original
	end
	if not Allowed() or InCombatLockdown() then
		M.refreshAgain = true
		return 'pending'
	end
	if not group.holder then
		createHolder(group)
	end
	if not Allowed() or InCombatLockdown() then
		M.refreshAgain = true
		return 'pending'
	end
	group.holder:Show()
	group.leases = {}
	for index, entry in ipairs(plan) do
		local desired = entry.desired(group.holder)
		local ok = pcall(Write, entry.object, desired, true)
		local actual = Points(entry.object)
		if not ok or not Same(actual, desired, 0.01) then
			-- Roll back only an empty/recognizably own partial write. A foreign
			-- post-write anchor remains its owner's property.
			if actual and (#actual == 0 or Same(actual, desired, 0.01)) then
				group.leases[#group.leases + 1] = { object = entry.object, original = baselines[index], applied = actual }
			end
			Release(group)
			if not Allowed() or InCombatLockdown() then
				M.refreshAgain = true
				return 'pending'
			end
			group.blocked = true
			return 'conflict'
		end
		group.leases[#group.leases + 1] = { object = entry.object, original = baselines[index], applied = actual }
	end
	E:EnableMover(group.mover)
	return 'ready'
end
local status = { mover = 'SNL_PetBattleStatusMover', leases = {} }
local action = { mover = 'SNL_PetBattleActionMover', leases = {} }

local function Plans()
	local frame, bar = _G.PetBattleFrame, _G.ElvUIPetBattleActionBar
	local ally = frame and frame.ActiveAlly
	local enemy = frame and frame.ActiveEnemy
	if
		not frame
		or not bar
		or not ally
		or not enemy
		or not ally.Icon
		or not enemy.Icon
		or not ally.PetTypeFrame
		or not enemy.PetTypeFrame
		or not ally.FirstAttack
		or not enemy.FirstAttack
		or not ally.Icon.backdrop
		or not enemy.Icon.backdrop
		or not frame.TopArtLeft
		or not frame.TopArtRight
		or not frame.TopVersusText
		or not frame.AllyBuffFrame
		or not frame.EnemyBuffFrame
		or not frame.AllyPadBuffFrame
		or not frame.EnemyPadBuffFrame
	then
		return
	end
	local parentOK, parent = Read(bar.GetParent, bar)
	local sizeOK, width, height = Read(bar.GetSize, bar)
	local versusY, barY = Scale(-35), Scale(4)
	if not parentOK or parent ~= frame or not sizeOK or not Number(width, 1, 2000) or not Number(height, 1, 500) or versusY == nil or barY == nil then
		return
	end
	local plan = {
		{
			object = ally,
			expected = One('TOPLEFT', frame.TopArtLeft, 'TOPLEFT', 115, -5),
			desired = function(holder)
				return One('LEFT', holder, 'LEFT', 0, 0)
			end,
		},
		{
			object = enemy,
			expected = One('TOPRIGHT', frame.TopArtRight, 'TOPRIGHT', -115, -5),
			desired = function(holder)
				return One('RIGHT', holder, 'RIGHT', 0, 0)
			end,
		},
		{
			object = frame.TopVersusText,
			expected = One('TOP', frame, 'TOP', 0, versusY),
			desired = function(holder)
				return One('CENTER', holder, 'CENTER', 0, 0)
			end,
		},
		{
			object = frame.AllyBuffFrame,
			expected = One('TOPLEFT', frame.TopArtLeft, 'BOTTOMLEFT', 70, 20),
			desired = function()
				return One('TOPLEFT', ally.Icon, 'BOTTOMLEFT', 0, -5)
			end,
		},
		{
			object = frame.AllyPadBuffFrame,
			expected = One('TOPRIGHT', frame.TopArtLeft, 'BOTTOMLEFT', 400, 20),
			desired = function()
				return One('TOPLEFT', frame.AllyBuffFrame, 'TOPRIGHT', 2, 0)
			end,
		},
		{
			object = frame.EnemyBuffFrame,
			expected = One('TOPRIGHT', frame.TopArtRight, 'BOTTOMRIGHT', -70, 20),
			desired = function()
				return One('TOPRIGHT', enemy.Icon, 'BOTTOMRIGHT', 0, -5)
			end,
		},
		{
			object = frame.EnemyPadBuffFrame,
			expected = One('TOPLEFT', frame.TopArtRight, 'BOTTOMRIGHT', -400, 20),
			desired = function()
				return One('TOPRIGHT', frame.EnemyBuffFrame, 'TOPLEFT', -2, 0)
			end,
		},
	}
	return frame, bar, plan, {
		{
			object = bar,
			expected = One('BOTTOM', E.UIParent, 'BOTTOM', 0, barY),
			desired = function(holder)
				return One('CENTER', holder, 'CENTER', 0, 0)
			end,
		},
	}, width, height, barY
end

function M:IsSupported()
	return E.Skins and type(E.Skins.PetBattleFrame) == 'function' or false
end
function M:GetStatus()
	return { state = self.state or 'disabled', status = self.statusState, action = self.actionState, pending = self.pending == true }
end

local function InstallObserver()
	local skins = E.Skins
	if M.skinHooked or not skins or type(skins.PetBattleFrame) ~= 'function' then
		return
	end
	hooksecurefunc(skins, 'PetBattleFrame', function()
		if Allowed() then
			M:ForUpdateAll()
		end
	end)
	M.skinHooked = true
end

local function Refresh(self)
	self:UnregisterAllEvents()
	local wanted = Allowed()
	if not wanted and #status.leases == 0 and #action.leases == 0 and not status.holder and not action.holder then
		status.blocked, action.blocked = false, false
		self.state, self.pending = 'disabled', false
		return
	end
	local combat = InCombatLockdown()
	if combat then
		self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		self.pending = true
		self.state = 'pending-combat'
		return
	end
	self.pending = false
	if not wanted then
		local releasedStatus, releasedAction = Release(status), Release(action)
		if not releasedStatus or not releasedAction then
			self.refreshAgain = true
			return
		end
		status.blocked, action.blocked = false, false
		self.statusState, self.actionState = 'disabled', 'disabled'
		self.state = 'disabled'
		return
	end
	InstallObserver()
	if not self:IsSupported() then
		self.state = 'unsupported'
		return
	end
	for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'PET_BATTLE_OPENING_START', 'PET_BATTLE_OPENING_DONE', 'PET_BATTLE_CLOSE' }) do
		self:RegisterEvent(event, 'ForUpdateAll')
	end
	local frame, bar, statusPlan, actionPlan, width, height, barY = Plans()
	if not frame then
		Release(status)
		Release(action)
		self:RegisterEvent('ADDON_LOADED', 'ForUpdateAll')
		self.state = 'waiting-for-skin'
		return
	end
	self.statusState = Acquire(status, statusPlan, function(group)
		group.holder = CreateFrame('Frame', 'SNL_PetBattleStatusAnchor', E.UIParent)
		group.holder:Size(918, 80)
		group.holder:Point('TOP', frame, 'TOP', 0, 0)
		E:CreateMover(group.holder, group.mover, L['Pet Battle Status'], nil, nil, nil, 'ALL,S&L')
	end)
	self.actionState = Acquire(action, actionPlan, function(group)
		group.holder = CreateFrame('Frame', 'SNL_PetBattleActionAnchor', E.UIParent)
		group.holder:SetSize(width, height)
		group.holder:SetPoint('BOTTOM', E.UIParent, 'BOTTOM', 0, barY)
		E:CreateMover(group.holder, group.mover, L['Pet Battle AB'], nil, nil, nil, 'ALL,S&L')
	end)
	self.state = self.statusState == 'ready' and self.actionState == 'ready' and 'ready' or 'conflict'
end

function M:ForUpdateAll(event, addon)
	if event == 'ADDON_LOADED' and addon ~= 'Blizzard_PetBattleUI' then
		return
	end
	if self.refreshing then
		self.refreshAgain = true
		return
	end
	self.refreshing = true
	-- A callback may change options while a mover is being created. Resolve the
	-- newest policy once, without an unbounded recursive refresh loop.
	for attempt = 1, 2 do
		self.refreshAgain = false
		local ok, err = pcall(Refresh, self)
		if not ok then
			self.state = 'unavailable'
			local handlerOK, handler = Read(_G.geterrorhandler)
			if handlerOK and type(handler) == 'function' then
				pcall(handler, err)
			end
			break
		end
		if not self.refreshAgain then
			break
		end
	end
	self.refreshing = false
end

function M:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end

SNL:RegisterModule('PetBattleLayout')
