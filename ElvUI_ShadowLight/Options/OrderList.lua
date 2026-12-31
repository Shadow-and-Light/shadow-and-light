local SNL, _, E = unpack(ElvUI_ShadowLight)
local dropList

-- ElvUI passes the label to the drag preview and the numeric key to GetUserData.
-- Use the key for moves so identical labels are safe.
function SNL:OrderList(name, order, values, move, click)
	local labels, profile, source, target
	local list = E.Libs.ACH:MultiSelect(name, nil, order, function()
		labels = values()
		profile, source, target = E.db.snl, nil, nil
		return labels
	end, nil, 'full', function(_, index)
		return labels[index]
	end, E.noop)
	-- ElvUI uses dragdrop for numbered buttons. Only movable lists need drag handlers.
	list.dragdrop = true
	if click then
		list.dragOnClick = function(frame, mouse)
			if profile == E.db.snl then
				click(frame.obj:GetUserData('value'), mouse)
			end
		end
	end
	if not move then return list end

	list.dragOnLeave = E.noop
	list.dragOnMouseDown = function(frame)
		source, target, dropList = frame.obj:GetUserData('value'), nil, nil
	end
	list.dragOnEnter = function(frame)
		target, dropList = frame.obj:GetUserData('value'), list
	end
	list.dragOnMouseUp = function()
		if dropList == list and profile == E.db.snl and source and target and source ~= target then
			move(source, target)
		end
		source, target, dropList = nil, nil, nil
	end
	return list
end
