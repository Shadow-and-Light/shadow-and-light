local SNL, _, E = unpack(ElvUI_ShadowLight)
local Details = {}
SNL.ArmoryDetails = Details

local function Unknown(state)
	return { state = state, enchant = { state = 'unknown' }, sockets = { state = 'unknown', entries = {} } }
end

local function EnchantText(text)
	local template = _G.ENCHANTED_TOOLTIP_LINE
	if type(template) == 'string' then
		local pattern = template:gsub('([%(%)%.%+%-%*%?%[%]%^%$%%])', '%%%1')
		pattern = pattern:gsub('%%%%s', '(.+)')
		local name = text:match('^' .. pattern .. '$')
		if name and name ~= '' then
			return name
		end
	end
	return text
end

function Details:GetCapabilities()
	local api = _G.C_TooltipInfo
	if not api or type(api.GetHyperlink) ~= 'function' then
		return SNL.ArmoryLegacyDetails and SNL.ArmoryLegacyDetails:GetCapabilities() or { source = 'unavailable', available = false, completeSockets = false }
	end
	local types = _G.Enum and _G.Enum.TooltipDataLineType
	return { source = 'structured-tooltip', available = types ~= nil, completeSockets = types ~= nil and types.GemSocket ~= nil }
end

local function Read(link, options)
	if E:IsSecretValue(link) then
		return Unknown('restricted')
	end
	if type(link) ~= 'string' or not (link:match('^item:%d+') or link:match('|Hitem:%d+')) then
		return Unknown('unavailable')
	end
	local api = _G.C_TooltipInfo
	if not api or type(api.GetHyperlink) ~= 'function' then
		return SNL.ArmoryLegacyDetails and SNL.ArmoryLegacyDetails:Read(link, options) or Unknown('unavailable')
	end
	local types = _G.Enum and _G.Enum.TooltipDataLineType
	if not types then
		return Unknown('unavailable')
	end
	local ok, data = pcall(api.GetHyperlink, link)
	if not ok then
		return Unknown('unavailable')
	end
	if E:IsSecretValue(data) then
		return Unknown('restricted')
	end
	if data == nil then
		return Unknown('loading')
	end
	if type(data) ~= 'table' then
		return Unknown('unavailable')
	end
	local lines = data.lines
	if E:IsSecretValue(lines) then
		return Unknown('restricted')
	end
	if type(lines) ~= 'table' or #lines == 0 then
		return Unknown('loading')
	end
	if #lines > 512 then
		return Unknown('unavailable')
	end
	local result = Unknown('ready')
	local socketType, enchantType = types.GemSocket, types.ItemEnchantmentPermanent
	local readSockets = not options or options.sockets ~= false
	if readSockets and socketType ~= nil then
		result.sockets.state = 'ready'
	end
	for _, line in ipairs(lines) do
		if E:IsSecretValue(line) then
			return Unknown('restricted')
		end
		if type(line) ~= 'table' then
			return Unknown('unavailable')
		end
		local kind, text = line.type, line.leftText
		if E:IsSecretValue(kind) or E:IsSecretValue(text) then
			return Unknown('restricted')
		end
		if kind ~= nil and type(kind) ~= 'number' then
			return Unknown('unavailable')
		end
		if text ~= nil and type(text) ~= 'string' then
			return Unknown('unavailable')
		end
		if text and text == _G.RETRIEVING_ITEM_INFO then
			return Unknown('loading')
		end
		if kind == nil then
			-- Untyped lines cannot prove that all sockets were declared.
			result.sockets.state = 'unknown'
		elseif enchantType ~= nil and kind == enchantType then
			if text and text ~= '' then
				result.enchant = { state = 'ready', text = EnchantText(text), sourceText = text }
			else
				result.enchant.present = true
			end
		elseif readSockets and socketType ~= nil and kind == socketType then
			local icon, socket = line.gemIcon, line.socketType
			if E:IsSecretValue(icon) or E:IsSecretValue(socket) then
				return Unknown('restricted')
			end
			local entry = { state = 'unknown' }
			if (type(icon) == 'number' and icon > 0 and icon < math.huge) or (type(icon) == 'string' and icon ~= '') then
				entry.state, entry.icon = 'filled', icon
			elseif icon == nil and type(socket) == 'string' and socket ~= '' then
				entry.state = 'empty'
			end
			if type(socket) == 'string' and socket ~= '' then
				entry.socketType = socket
			end
			if text and text ~= '' then
				entry.text = text
			end
			if entry.state == 'unknown' then
				result.sockets.state = 'unknown'
			end
			result.sockets.entries[#result.sockets.entries + 1] = entry
		end
	end
	if result.sockets.state == 'ready' then
		result.sockets.count = #result.sockets.entries
	end
	return result
end

function Details:Read(link, options)
	if E:IsSecretValue(options) then
		return Unknown('restricted')
	end
	if options ~= nil and type(options) ~= 'table' then
		return Unknown('unavailable')
	end
	local result = Read(link, options)
	local requested = options and options.enchantNames
	if E:IsSecretValue(requested) or requested ~= true or not SNL.ArmoryEnchantNames then
		return result
	end
	local api = _G.C_TooltipInfo
	local types = _G.Enum and Enum.TooltipDataLineType
	local unavailable = not api or type(api.GetHyperlink) ~= 'function' or not types or types.ItemEnchantmentPermanent == nil
	if result.state == 'unavailable' and not unavailable then
		return result
	end
	local name = SNL.ArmoryEnchantNames:ResolveLink(link, result)
	if name.state == 'ready' then
		result.enchant = {
			state = 'ready',
			text = name.text,
			enchantID = name.enchantID,
			source = 'enchant-id-database',
			nameSource = name.source,
			locale = name.locale,
			localized = name.localized,
			fallback = true,
		}
	end
	return result
end
