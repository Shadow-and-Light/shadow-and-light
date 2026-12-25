local SNL, T, E = unpack(ElvUI_ShadowLight)

local _G = _G
local type, strjoin = type, strjoin

local C_Container_GetContainerNumSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
local C_Container_GetContainerItemID = C_Container and C_Container.GetContainerItemID or GetContainerItemID
-- Keep restricted input out of comparisons and arithmetic.
function T.IsPublicNumber(value, minimum, maximum)
	return not E:IsSecretValue(value) and type(value) == 'number' and value >= minimum and value <= maximum
end

function T.IsPublicInteger(value, minimum, maximum)
	return T.IsPublicNumber(value, minimum, maximum) and value == math.floor(value)
end

-- Names, labels and item links may arrive before their data is available.
function T.PublicText(value)
	if not E:IsSecretValue(value) and type(value) == 'string' and #value > 0 and #value <= 4096 then
		return value
	end
end

function SNL:BagSearch(itemId)
	if not T.IsPublicInteger(itemId, 1, 2147483647) or not T.IsPublicInteger(NUM_BAG_SLOTS, 0, 16) or type(C_Container_GetContainerNumSlots) ~= 'function' or type(C_Container_GetContainerItemID) ~= 'function' then
		return
	end
	for container = 0, NUM_BAG_SLOTS do
		local count = C_Container_GetContainerNumSlots(container)
		if T.IsPublicInteger(count, 0, 200) then
			for slot = 1, count do
				local found = C_Container_GetContainerItemID(container, slot)
				if T.IsPublicInteger(found, 1, 2147483647) and itemId == found then
					return container, slot
				end
			end
		end
	end
end

--S&L print
function SNL:Print(msg, msgtype)
	if msgtype == 'error' then
		(_G[E.db.general.messageRedirect] or DEFAULT_CHAT_FRAME):AddMessage(strjoin('', '|cffff0000S&L Error:|r ', msg))
	elseif msgtype == 'warning' then
		(_G[E.db.general.messageRedirect] or DEFAULT_CHAT_FRAME):AddMessage(strjoin('', '|cffd3cf00S&L Warning:|r ', msg))
	elseif msgtype == 'info' then
		(_G[E.db.general.messageRedirect] or DEFAULT_CHAT_FRAME):AddMessage(strjoin('', '|cff14adcdS&L Info:|r ', msg))
	else
		(_G[E.db.general.messageRedirect] or DEFAULT_CHAT_FRAME):AddMessage(strjoin('', E['media'].hexvaluecolor, 'S&L Message:|r ', msg))
	end
end
