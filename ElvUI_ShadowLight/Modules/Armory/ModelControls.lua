local SNL, _, E = unpack(ElvUI_ShadowLight)
local Controls = {}
SNL.ArmoryModelControls = Controls
local states, observed = {}, setmetatable({}, { __mode = 'k' })
local pending
local anchors = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5, TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
local function Read(object, method)
	if not object or not SNL.ArmorySlotLayout:Public(object) or type(object[method]) ~= 'function' then
		return
	end
	local ok, value = pcall(object[method], object)
	if ok and SNL.ArmorySlotLayout:Public(value) then
		return value
	end
end
local function Number(value, fallback, low, high)
	return SNL.ArmorySlotLayout:Number(value, fallback, low, high)
end
local function Points(object)
	local points = {}
	for i = 1, object:GetNumPoints() do
		points[i] = { object:GetPoint(i) }
	end
	return points
end
local function Same(a, b)
	if #a ~= #b then
		return false
	end
	for i, point in ipairs(a) do
		for part = 1, 5 do
			local x, y = point[part], b[i][part]
			if type(x) == 'number' and type(y) == 'number' then
				if math.abs(x - y) > 0.01 then
					return false
				end
			elseif x ~= y then
				return false
			end
		end
	end
	return true
end
local function Place(object, points)
	object:ClearAllPoints()
	for _, point in ipairs(points) do
		object:SetPoint(unpack(point))
	end
end
local function Safe(object)
	return Read(object, 'IsForbidden') == false
		and Read(object, 'IsProtected') ~= true
		and type(object.GetNumPoints) == 'function'
		and type(object.GetPoint) == 'function'
		and type(object.ClearAllPoints) == 'function'
		and type(object.SetPoint) == 'function'
		and type(object.GetAlpha) == 'function'
		and type(object.SetAlpha) == 'function'
		and Number(Read(object, 'GetWidth'), nil, 1, 1000) ~= nil
end
local function Descends(object, model)
	for _ = 1, 8 do
		if object == model then
			return true
		end
		object = Read(object, 'GetParent')
		if not object then
			return false
		end
	end
	return false
end
local function AddControl(targets, model, object)
	if object and Safe(object) and Descends(object, model) then
		for _, existing in ipairs(targets) do
			if existing == object then
				return
			end
		end
		targets[#targets + 1] = object
	end
end

function Controls:GetCapabilities(which)
	local root = _G[which .. 'Frame']
	local view = SNL.ArmoryModelStyleView
	local model = view and view:GetTarget(which, root)
	local targets = {}

	if model then
		AddControl(targets, model, model.ControlFrame or model.controlFrame)
		if #targets == 0 then
			local prefix = which == 'Character' and 'CharacterModelFrame' or 'InspectModelFrame'
			for _, suffix in ipairs({ 'RotateRightButton', 'RotateLeftButton', 'ZoomInButton', 'ZoomOutButton' }) do
				AddControl(targets, model, model[suffix] or _G[prefix .. suffix])
			end
		end
	end
	return { available = #targets > 0, targets = targets, model = model, root = root, hover = model and (type(model.IsMouseOver) == 'function' or type(_G.MouseIsOver) == 'function') }
end
local function Release(state)
	local restore = {}
	for _, record in ipairs(state.records) do
		local object = record.object
		if Safe(object) then
			if record.points and Same(Points(object), record.points) then
				restore[#restore + 1] = record
			end
			if record.alpha ~= nil and Read(object, 'GetAlpha') == record.alpha then
				object:SetAlpha(record.beforeAlpha)
			end
			if record.shown and object.IsShown and object:IsShown() then
				if record.beforeShown then object:Show() else object:Hide() end
			end
		end
	end
	-- Native skins can anchor these buttons in the opposite order to our layout.
	-- Detach the whole owned group before restoring any of its dependencies.
	for _, record in ipairs(restore) do
		record.object:ClearAllPoints()
	end
	for _, record in ipairs(restore) do
		Place(record.object, record.beforePoints)
	end
end
local function Config(which)
	local armory = E.db.snl.armory
	local page = armory[which == 'Character' and 'character' or 'inspect']
	return page and page.controls or {}
end
local function Hover(object)
	local query = object.IsMouseOver or _G.MouseIsOver
	if not query then return false end
	local ok, value = pcall(query, object)
	return ok and SNL.ArmorySlotLayout:Public(value) and value == true
end
local function Observe(object)
	if observed[object] or type(object.HookScript) ~= 'function' then
		return
	end
	observed[object] = true
	for _, event in ipairs({ 'OnEnter', 'OnLeave', 'OnShow', 'OnHide' }) do
		object:HookScript(event, function()
			Controls:Sync()
		end)
	end
end
local syncing
function Controls:Sync()
	if syncing then
		return
	end
	syncing = true
	pending = nil
	local combat = InCombatLockdown()
	for _, which in ipairs({ 'Character', 'Inspect' }) do
		local config, caps = Config(which), self:GetCapabilities(which)
		local desired = config.enable == true and SNL:GetArmoryElementStatus(which, 'controls') and caps.available and Read(caps.model, 'IsVisible') == true
		local state = states[which]
		local anchor = config.anchor or 'DEFAULT'
		local x, y = Number(config.x, 0, -300, 300), Number(config.y, 0, -300, 300)
		local changed = state
			and (
				state.model ~= caps.model
				or state.anchor ~= anchor
				or state.x ~= x
				or state.y ~= y
				or state.visibility ~= config.visibility
				or #state.records ~= #caps.targets
			)
		if state and not changed then
			for i, record in ipairs(state.records) do
				if record.object ~= caps.targets[i] then
					changed = true
				end
			end
		end
		-- New controls are already filtered by Safe. A previously managed
		-- control can become protected before its original anchors are restored.
		local locked = false
		if combat and state and (changed or not desired) then
			for _, record in ipairs(state.records) do
				if not Safe(record.object) then locked = true break end
			end
		end
		if locked then
			pending = true
		else
			if state and (not desired or changed) then
				Release(state)
				states[which] = nil
				state = nil
			end
			if desired then
				if not state then
					state = { model = caps.model, anchor = anchor, x = x, y = y, visibility = config.visibility, records = {} }
					states[which] = state
					for _, target in ipairs(caps.targets) do
						state.records[#state.records + 1] =
							{ object = target, beforePoints = Points(target), beforeAlpha = Number(Read(target, 'GetAlpha'), 1, 0, 1), beforeShown = Read(target, 'IsShown') }
						Observe(target)
					end
					Observe(caps.model)
				end
				local hovered = config.visibility == 'MODEL' and caps.hover and Hover(caps.model) or false
				if caps.hover then
					for _, target in ipairs(caps.targets) do
						hovered = hovered or Hover(target)
					end
				end
				local visible = not caps.hover or (config.visibility ~= 'MODEL' and config.visibility ~= 'CONTROLS') or hovered
				local width = 0
				for _, target in ipairs(caps.targets) do
					width = width + target:GetWidth() + 4
				end
				width = width - 4
				for index, record in ipairs(state.records) do
					local target = record.object
					if record.points and not Same(Points(target), record.points) then
						record.yielded = true
					end
					if not record.yielded then
						local points = {}
						if anchor == 'DEFAULT' or not anchors[anchor] then
							for _, point in ipairs(record.beforePoints) do
								local follows = false
								for _, other in ipairs(caps.targets) do
									if point[2] == other then
										follows = true
									end
								end
								points[#points + 1] = { point[1], point[2], point[3], point[4] + (follows and 0 or x), point[5] + (follows and 0 or y) }
							end
						elseif index == 1 then
							points = { { anchor, caps.model, anchor, x - anchors[anchor] * (width - target:GetWidth()), y } }
						else
							points = { { 'LEFT', caps.targets[index - 1], 'RIGHT', 4, 0 } }
						end
						if not Same(Points(target), points) then
							Place(target, points)
						end
						record.points = points
					end
					-- Retail's legacy model mixin hides its controlFrame on mouse leave.
					-- Keep the hit area shown and let our selected hover mode set alpha.
					if target.Show and target.IsShown then
						target:Show()
						record.shown = true
					end
					local alpha = visible and 1 or 0
					if Read(target, 'GetAlpha') ~= alpha then
						target:SetAlpha(alpha)
					end
					record.alpha = alpha
				end
			end
		end
	end
	syncing = nil
end
function Controls:HasPending()
	return pending == true
end
