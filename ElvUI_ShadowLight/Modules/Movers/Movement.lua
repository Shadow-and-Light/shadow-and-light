local SNL, _, E = unpack(ElvUI_ShadowLight)
local M = SNL.Movers

local abs, min, max = math.abs, math.min, math.max
local GetCursorPosition, InCombatLockdown, IsShiftKeyDown = GetCursorPosition, InCombatLockdown, IsShiftKeyDown
local UIParent = UIParent

-- Keep one set of starting positions. Every member gets the same translation,
-- including when an outside edge hits the screen or a sticky target.
local selected = {}
M.selected = selected
local undo, redo = {}, {}
M.undo, M.redo = undo, redo

-- Adjacent frames use the spacing of the outside buttons. Centering, edge
-- alignment and screen clamping use the actual size of the selection.
local function Include(axis, low, high, offset)
	if not axis then
		return { low = low, high = high, outerLow = low + offset, outerHigh = high - offset }
	end

	axis.low, axis.high = min(axis.low, low), max(axis.high, high)
	axis.outerLow, axis.outerHigh = min(axis.outerLow, low + offset), max(axis.outerHigh, high - offset)
	return axis
end

function M:Measure()
	local horizontal, vertical
	local width, height = 0, 0
	for mover, origin in pairs(selected) do
		local x, y = mover:GetLeft(), mover:GetBottom()
		if not x or not y then
			self.bounds = nil
			return
		end

		origin.x, origin.y = x, y
		-- ElvUI saves the active mover before our nudge hook runs.
		origin.saved = E.db.movers and E.db.movers[mover.name]
		width, height = width + mover:GetWidth(), height + mover:GetHeight()
		horizontal = Include(horizontal, x, mover:GetRight(), mover.snapOffset)
		vertical = Include(vertical, y, mover:GetTop(), mover.snapOffset)
	end

	self.bounds = horizontal and { x = horizontal, y = vertical }
	if horizontal then
		horizontal.space = horizontal.high - horizontal.low - width
		vertical.space = vertical.high - vertical.low - height
	end
end

local function SnapTargets(scale)
	local targets = {}
	for _, frame in ipairs(E.snapBars) do
		if not selected[frame] and frame:IsVisible() and frame:GetLeft() then
			local ratio = frame:GetEffectiveScale() / scale
			targets[#targets + 1] = {
				left = frame:GetLeft() * ratio, right = frame:GetRight() * ratio,
				bottom = frame:GetBottom() * ratio, top = frame:GetTop() * ratio,
				screen = frame == E.UIParent or frame == UIParent,
			}
		end
	end
	return targets
end

local function Nearest(best, delta, range)
	if abs(delta) <= range and (not best or abs(delta) < abs(best)) then
		return delta
	end
	return best
end

local function SnapAxis(best, axis, delta, targetLow, targetHigh, screen, drag)
	local low, high = axis.low + delta, axis.high + delta
	local inset = screen and drag.inset or 0
	best = Nearest(best, (targetLow + targetHigh - low - high) * 0.5, drag.range)
	best = Nearest(best, targetLow + inset - low, drag.range)
	best = Nearest(best, targetHigh - inset - high, drag.range)
	if not screen then
		best = Nearest(best, targetHigh - axis.outerLow - delta, drag.range)
		best = Nearest(best, targetLow - axis.outerHigh - delta, drag.range)
	end
	return best
end

local function Snap(bounds, drag, dx, dy)
	local left, right = bounds.x.low + dx, bounds.x.high + dx
	local bottom, top = bounds.y.low + dy, bounds.y.high + dy
	local x, y
	for _, target in ipairs(drag.targets) do
		if bottom <= target.top and top >= target.bottom then
			x = SnapAxis(x, bounds.x, dx, target.left, target.right, target.screen, drag)
		end
		if left <= target.right and right >= target.left then
			y = SnapAxis(y, bounds.y, dy, target.bottom, target.top, target.screen, drag)
		end
	end
	return dx + (x or 0), dy + (y or 0)
end

local function Clamp(bounds, dx, dy)
	return max(-bounds.x.low, min(dx, UIParent:GetWidth() - bounds.x.high)),
		max(-bounds.y.low, min(dy, UIParent:GetHeight() - bounds.y.high))
end

local function Translate(bounds, dx, dy)
	dx, dy = Clamp(bounds, dx, dy)
	for mover, origin in pairs(selected) do
		mover:ClearAllPoints()
		mover:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', origin.x + dx, origin.y + dy)
	end
end

local function FinishMove(movers, anchor, dragged)
	if dragged then
		for mover in pairs(movers) do
			if type(mover.postdrag) == 'function' then
				E:CallLoadFunc(mover.postdrag, mover, E:GetScreenQuadrant(mover))
			end
		end
	end
	M:Measure()
	if anchor and anchor:IsVisible() then E:UpdateNudgeFrame(anchor) end
	M:UpdateTools()
end

local function SavePositions(anchor, dragged, movers)
	movers = movers or selected
	local changes = {}
	-- Normalize each point exactly as a standalone ElvUI drag would. Finish
	-- saving the whole group before a module's postdrag can change its layout.
	for mover, origin in pairs(movers) do
		local x, y, point = E:CalculateMoverPoints(mover)
		mover:ClearAllPoints()
		mover:SetPoint(point, UIParent, point, x, y)
		E:SaveMoverPosition(mover.name)
		mover:SetUserPlaced(false)
		local saved = E.db.movers[mover.name]
		if origin.saved ~= saved then
			changes[mover] = { before = origin.saved, after = saved }
		end
	end

	if next(changes) then
		wipe(redo)
		undo[#undo + 1] = changes
		if #undo > 50 then table.remove(undo, 1) end
	end
	FinishMove(movers, anchor, dragged)
end

function M:RestoreMove(forward)
	if not self.open or self.drag or InCombatLockdown() then return end
	local from, to = forward and redo or undo, forward and undo or redo
	local changes = from[#from]
	if not changes then return end
	local current, target = forward and 'before' or 'after', forward and 'after' or 'before'
	-- Never overwrite newer individual edits or apply only part of a group.
	for mover, change in pairs(changes) do
		local holder = E.CreatedMovers[mover.name]
		if not holder or holder.mover ~= mover or not E.db.movers or E.db.movers[mover.name] ~= change[current] then
			self:ClearHistory()
			return
		end
	end
	to[#to + 1] = table.remove(from)
	for mover, change in pairs(changes) do
		E.db.movers[mover.name] = change[target]
		E:SetMoverPoints(mover.name)
	end
	FinishMove(changes, E.MoverNudgeFrame.child, true)
end

function M:ClearHistory()
	wipe(undo)
	wipe(redo)
	self:UpdateTools()
end

local function Earlier(a, b)
	if a.start == b.start then return a.mover.name < b.mover.name end
	return a.start < b.start
end

-- Align against the selection bounds, or spread the actual gaps between
-- differently sized movers while preserving the extreme edges.
function M:Arrange(axis, alignment)
	if not self.open or self.drag or InCombatLockdown() then return end
	self:Measure()
	if not self.bounds then return end
	local bounds = self.bounds[axis]
	local items = {}
	for mover, origin in pairs(selected) do
		local size = axis == 'x' and mover:GetWidth() or mover:GetHeight()
		items[#items + 1] = { mover = mover, start = origin[axis], size = size }
	end
	if #items < 2 then return end
	local gap, position
	if not alignment then
		if #items < 3 or bounds.space < 0 then return end
		table.sort(items, Earlier)
		gap, position = bounds.space / (#items - 1), bounds.low
	end
	local moved = {}
	for _, item in ipairs(items) do
		local origin = selected[item.mover]
		local at = position or bounds.low + (bounds.high - bounds.low - item.size) * alignment
		if abs(at - item.start) > 0.001 then
			local x, y = axis == 'x' and at or origin.x, axis == 'y' and at or origin.y
			item.mover:ClearAllPoints()
			item.mover:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', x, y)
			moved[item.mover] = origin
		end
		if position then position = position + item.size + gap end
	end
	if next(moved) then SavePositions(E.MoverNudgeFrame.child, true, moved) end
end

function M:Nudge(dx, dy)
	local mover = E.MoverNudgeFrame.child
	if self.drag or not selected[mover] or not self.bounds or InCombatLockdown() then return end

	-- ElvUI already moved the active mover. Use the group's pre-nudge
	-- positions so a clamped follower also stops the active mover.
	Translate(self.bounds, dx or 0, dy or 0)
	SavePositions(mover)
end

local function UpdateDrag()
	local drag = M.drag
	if not drag or InCombatLockdown() then return end

	local x, y = GetCursorPosition()
	local sticky = E.db.general.stickyFrames and not IsShiftKeyDown()
	if drag.lastX == x and drag.lastY == y and drag.sticky == sticky then return end
	drag.lastX, drag.lastY, drag.sticky = x, y, sticky

	local dx, dy = (x - drag.x) / drag.scale, (y - drag.y) / drag.scale
	if sticky then
		drag.targets = drag.targets or SnapTargets(drag.scale)
		dx, dy = Snap(M.bounds, drag, Clamp(M.bounds, dx, dy))
	end
	Translate(M.bounds, dx, dy)
	E:UpdateNudgeFrame(drag.mover)
end

function M:StartDrag(mover, x, y)
	if self.drag or not selected[mover] or InCombatLockdown() then return end
	self:Measure()
	if not self.bounds then return end

	self.drag = {
		mover = mover, x = x, y = y, scale = UIParent:GetEffectiveScale(),
		range = E:Scale(15), inset = E:Scale(4),
	}
	self.bar:SetScript('OnUpdate', UpdateDrag)
end

function M:RestorePositions()
	self.bar:UnregisterEvent('PLAYER_REGEN_ENABLED')
	for mover in pairs(self.restore) do
		E:SetMoverPoints(mover.name)
	end
	self.restore = nil
end

function M:StopDrag(save)
	local drag = self.drag
	if not drag then return end
	self.bar:SetScript('OnUpdate', nil)
	if save and not InCombatLockdown() then
		UpdateDrag()
		self.drag = nil
		SavePositions(drag.mover, true)
	else
		self.drag = nil
		-- Mover mode can close mid-drag on combat entry. Only restore the
		-- interrupted drag, leaving all previously saved moves intact.
		self.restore = {}
		for mover in pairs(selected) do
			self.restore[mover] = true
		end
		if InCombatLockdown() then
			self.bar:RegisterEvent('PLAYER_REGEN_ENABLED')
		else
			self:RestorePositions()
		end
	end
end
