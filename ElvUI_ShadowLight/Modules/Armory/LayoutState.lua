local SNL, _, E = unpack(ElvUI_ShadowLight)
local State = {}
SNL.ArmoryLayoutState = State

-- Both paper dolls change native regions while their equipment tab is visible.
-- Track the original and expected values together, including repeated edits.
local function Points(object)
	local points = {}
	for index = 1, object:GetNumPoints() do
		points[index] = { object:GetPoint(index) }
	end
	return points
end

local function SameValue(a, b)
	if type(a) == 'number' and type(b) == 'number' then
		if E:IsSecretValue(a) or E:IsSecretValue(b) then return false end
		return math.abs(a - b) < 0.01
	end
	return a == b
end

local function SamePoints(a, b)
	if #a ~= #b then
		return false
	end
	for index, point in ipairs(a) do
		for part = 1, 5 do
			if not SameValue(point[part], b[index][part]) then
				return false
			end
		end
	end
	return true
end

local function PanelWidth(frame)
	if frame:GetAttribute('UIPanelLayout-defined') then
		return frame:GetAttribute('UIPanelLayout-width')
	end
	local panel = _G.UIPanelWindows[frame == _G.InspectFrame and 'InspectFrame' or 'CharacterFrame']
	return panel and panel.width
end

local function Read(object, property)
	if property == 'points' then
		return Points(object)
	elseif property == 'font' then
		return { object:GetFont() }
	elseif property == 'color' then
		local r, g, b, a = object:GetTextColor()
		if E:IsSecretValue(r) or E:IsSecretValue(g) or E:IsSecretValue(b) or E:IsSecretValue(a) or not r then return end
		return { r, g, b, a }
	elseif property == 'shown' then
		return object:IsShown()
	elseif property == 'parent' then
		return object:GetParent()
	elseif property == 'panelWidth' then
		return PanelWidth(object)
	elseif property == 'width' then
		-- Preserve explicit FontString dimensions, including zero (auto-size).
		-- Its rendered rectangle changes as Blizzard replaces the text.
		if object.GetFont then return object:GetWidth(true) end
		return object:GetWidth()
	end
	if object.GetFont then return object:GetHeight(true) end
	return object:GetHeight()
end

local function Write(object, property, value)
	if property == 'points' then
		object:ClearAllPoints()
		for _, point in ipairs(value) do
			object:SetPoint(unpack(point))
		end
	elseif property == 'font' then
		object:SetFont(unpack(value))
	elseif property == 'color' then
		object:SetTextColor(unpack(value))
	elseif property == 'shown' then
		if value then
			object:Show()
		else
			object:Hide()
		end
	elseif property == 'parent' then
		object:SetParent(value)
	elseif property == 'panelWidth' then
		_G.SetUIPanelAttribute(object, 'width', value)
	elseif property == 'width' then
		object:SetWidth(value)
	else
		object:SetHeight(value)
	end
end

local function Flags(value)
	local flags = {}
	for flag in (value or ''):gmatch('[%a]+') do
		flags[#flags + 1] = flag
	end
	table.sort(flags)
	return table.concat(flags, ',')
end

local function Matches(record)
	local current = Read(record.object, record.property)
	if record.property == 'color' then
		if not current then return false end
		for index = 1, 4 do if not SameValue(current[index], record.value[index]) then return false end end
		return true
	end
	if record.property == 'font' then
		return current[1] == record.value[1] and SameValue(current[2], record.value[2]) and Flags(current[3]) == Flags(record.value[3])
	end
	return record.property == 'points' and SamePoints(current, record.value) or SameValue(current, record.value)
end

function State.Writer(records, which)
	return function(object, property, value)
		local record
		for _, existing in ipairs(records) do
			if existing.object == object and existing.property == property then
				record = existing
				break
			end
		end
		if record then
			record.value = value
		else
			record = { object = object, property = property, before = Read(object, property), value = value }
			if property == 'color' and not record.before then return end
			records[#records + 1] = record
		end
		Write(object, property, value)
		-- Retain the intended value, not a synchronous foreign writer's replacement.
		if not Matches(record) then
			error(('%s Armory could not set %s.%s'):format(which, object.GetDebugName and object:GetDebugName() or tostring(object), property))
		end
		return record
	end
end

function State.Conflict(records)
	for _, record in ipairs(records) do
		-- A name or stat color can change independently of the panel layout.
		if record.property ~= 'color' and not Matches(record) then return record end
	end
end

function State.Restore(records)
	for index = #records, 1, -1 do
		local record = records[index]
		-- A later addon writer owns its replacement; restore only our values.
		if Matches(record) then
			Write(record.object, record.property, record.before)
		end
	end
end

State.Points = Points
State.SamePoints = SamePoints
State.PanelWidth = PanelWidth
State.Read = Read
State.Write = Write
