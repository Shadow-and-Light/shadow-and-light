local SNL, _, E = unpack(ElvUI_ShadowLight)
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local Legacy = {}
SNL.ArmoryLegacyDetails = Legacy
local scanner, scannerName, busy, emptySocketAssets

local socketGlobals = {
	'EMPTY_SOCKET_META',
	'EMPTY_SOCKET_BLUE',
	'EMPTY_SOCKET_RED',
	'EMPTY_SOCKET_YELLOW',
	'EMPTY_SOCKET_NO_COLOR',
	'EMPTY_SOCKET_PRISMATIC',
	'EMPTY_SOCKET_COGWHEEL',
	'EMPTY_SOCKET_HYDRAULIC',
	'EMPTY_SOCKET_TINKER',
	'EMPTY_SOCKET_DOMINATION',
	'EMPTY_SOCKET_PUNCHCARD_RED',
	'EMPTY_SOCKET_PUNCHCARD_YELLOW',
	'EMPTY_SOCKET_PUNCHCARD_BLUE',
	'EMPTY_SOCKET_CYPHER',
}

local function Escape(text)
	return (text:gsub('([%(%)%.%+%-%*%?%[%]%^%$%%])', '%%%1'))
end

local function ModernAPI()
	return _G.C_TooltipInfo and type(C_TooltipInfo.GetHyperlink) == 'function'
end

local function Unknown(state)
	return {
		state = state,
		source = 'legacy-game-tooltip',
		enchant = { state = 'unknown' },
		sockets = { state = 'unknown', ordering = 'unknown', entries = {} },
	}
end

local function ItemID(link)
	if type(link) ~= 'string' then
		return
	end
	local payload = link:match('^item:(%d+)[%d:%-]*$') or link:match('|Hitem:(%d+)[%d:%-]*|h')
	local id = payload and tonumber(payload)
	if id and id > 0 and id <= 9007199254740991 then
		return id
	end
end

local function Text(value)
	return type(value) == 'string' and value ~= ''
end

local function Icon(value)
	return (type(value) == 'number' and value > 0 and value < math.huge and value == math.floor(value)) or Text(value)
end

function Legacy:GetCapabilities()
	local available = not ModernAPI()
	local gemAPI = _G.C_Item and C_Item.GetItemGem or _G.GetItemGem
	local iconAPI = _G.C_Item and C_Item.GetItemIconByID or _G.GetItemIcon
	return {
		source = 'legacy-game-tooltip',
		enchant = 'localized-tooltip',
		sockets = 'tooltip-textures',
		completeSockets = available and type(gemAPI) == 'function' and type(iconAPI) == 'function',
		observedGems = available and type(gemAPI) == 'function' and type(iconAPI) == 'function',
		available = available,
	}
end

local function EnchantPattern()
	local template = _G.ENCHANTED_TOOLTIP_LINE
	if E:IsSecretValue(template) then
		return nil, 'restricted'
	end
	if not Text(template) then
		return
	end
	-- A single localized string substitution; every literal pattern character
	-- is escaped before inserting an anchored capture.
	local start, finish = template:find('%%s')
	if not start or template:find('%%s', finish + 1) then
		return
	end

	return '^' .. Escape(template:sub(1, start - 1)) .. '(.+)' .. Escape(template:sub(finish + 1)) .. '$'
end

local function SocketNames()
	local names = {}
	for _, key in ipairs(socketGlobals) do
		local text = _G[key]
		if E:IsSecretValue(text) then
			return nil, 'restricted'
		end
		if Text(text) then
			if names[text] then
				names[text].socketType = nil
			else
				names[text] = { socketType = key:sub(14) }
			end
		end
	end
	return names
end

local function Acquire()
	if scanner then
		return scanner
	end
	if not _G.UIParent then
		return
	end
	for index = 1, 100 do
		local name = 'SNL_ArmoryLegacyScanner' .. index
		if _G[name] == nil then
			scanner = CreateFrame('GameTooltip', name, _G.UIParent, 'GameTooltipTemplate')
			scannerName = name
			-- No addon events, polling, or visible tooltip. These are exclusively
			-- owned settings; no existing/native tooltip object is borrowed.
			scanner:UnregisterAllEvents()
			scanner:SetScript('OnUpdate', nil)
			scanner:SetAlpha(0)
			scanner:Hide()
			return scanner
		end
	end
end

local function Cleanup()
	if scanner then
		scanner:Hide()
		scanner:UnregisterAllEvents()
	end
end

local function GemFacts(link, sockets)
	sockets.knownGems = {}
	local api = _G.C_Item and C_Item.GetItemGem or _G.GetItemGem
	if type(api) ~= 'function' then
		sockets.reason = 'metadata-unavailable'
		return
	end
	local iconAPI = _G.C_Item and C_Item.GetItemIconByID or _G.GetItemIcon
	-- Four serialized gem positions are observable metadata, not a declaration
	-- that this item has four sockets or a complete positional socket row.
	for index = 1, 4 do
		local ok, name, gemLink = pcall(api, link, index)
		if not ok then
			sockets.reason = 'metadata-unavailable'
			return
		end
		if E:IsSecretValue(name) or E:IsSecretValue(gemLink) then
			return 'restricted'
		end
		if name ~= nil or gemLink ~= nil then
			local entry = { state = 'unknown', gemIndex = index }
			if Text(name) then
				entry.text = name
			end
			if ItemID(gemLink) then
				entry.link = gemLink
			end
			if entry.text and entry.link and type(iconAPI) == 'function' then
				local iconOK, icon = pcall(iconAPI, gemLink)
				if iconOK then
					if E:IsSecretValue(icon) then
						return 'restricted'
					end
					if Icon(icon) then
						entry.state, entry.icon = 'filled', icon
						-- A confirmed inserted gem is displayable independently of
						-- the unknown total/ordering of the item's socket row.
						sockets.knownGems[#sockets.knownGems + 1] = { state = 'filled', icon = icon, gemIndex = index }
					end
				end
			end
			sockets.entries[#sockets.entries + 1] = entry
		end
	end
end

local function TexturePath(value)
	if type(value) == 'string' then
		return value:lower():gsub('/', '\\'):gsub('%.blp$', ''):gsub('%.tga$', '')
	end
end

local function OrderedSockets(sockets)
	if sockets.reason == 'metadata-unavailable' then
		return
	end
	local emptyAssets = emptySocketAssets or {}
	if not emptySocketAssets then
		for _, key in ipairs(socketGlobals) do
			local kind = key:sub(14)
			local path = 'Interface\\ItemSocketingFrame\\UI-EmptySocket-' .. kind
			emptyAssets[TexturePath(path)] = kind
			if type(_G.GetFileIDFromPath) == 'function' then
				local ok, id = pcall(GetFileIDFromPath, path)
				if E:IsSecretValue(id) then
					return 'restricted'
				end
				if ok and type(id) == 'number' and id > 0 then
					emptyAssets[id] = kind
				end
			end
		end
		emptySocketAssets = emptyAssets
	end
	local gems, entries, used = {}, {}, {}
	for _, gem in ipairs(sockets.entries) do
		if gem.gemIndex then
			gems[gem.gemIndex] = gem
		end
	end
	local gap = false
	-- Same named texture sequence used by ElvUI's ScanTooltipTextures. Every
	-- visible texture must agree with an empty asset or that position's gem;
	-- unrelated icons, gaps, and incomplete metadata cannot establish a row.
	for index = 1, 10 do
		local texture = _G[scannerName .. 'Texture' .. index]
		local shown = texture and texture:IsShown()
		if E:IsSecretValue(shown) then
			return 'restricted'
		end
		if shown then
			local icon = texture:GetTexture()
			if E:IsSecretValue(icon) then
				return 'restricted'
			end
			if gap or index > 4 or not Icon(icon) then
				return
			end
			local kind = emptyAssets[TexturePath(icon) or icon]
			local gem = gems[index]
			if kind and not gem then
				entries[index] = { state = 'empty', socketType = kind }
			elseif not kind and gem and gem.state == 'filled' and (icon == gem.icon or (TexturePath(icon) and TexturePath(icon) == TexturePath(gem.icon))) then
				entries[index] = gem
				used[index] = true
			else
				return
			end
		else
			gap = true
		end
	end
	if #entries == 0 then
		return
	end
	for index in pairs(gems) do
		if not used[index] then
			return
		end
	end
	local emptyCount = 0
	for _, entry in ipairs(entries) do
		if entry.state == 'empty' then
			emptyCount = emptyCount + 1
		end
	end
	local declarations = 0
	for _, entry in ipairs(sockets.entries) do
		if entry.sourceLine then
			declarations = declarations + 1
		end
	end
	if declarations ~= emptyCount then
		return
	end
	sockets.state, sockets.ordering, sockets.count = 'ready', 'tooltip', #entries
	sockets.entries, sockets.reason = entries, nil
end

local function Scan(link, wantSockets)
	local pattern, reason = EnchantPattern()
	if reason then
		return Unknown(reason)
	end
	local names
	if wantSockets then
		names, reason = SocketNames()
		if reason then
			return Unknown(reason)
		end
	end
	local tip = Acquire()
	if not tip or type(tip.SetHyperlink) ~= 'function' or type(tip.NumLines) ~= 'function' or type(tip.GetItem) ~= 'function' then
		return Unknown('unavailable')
	end
	tip:SetOwner(_G.UIParent, 'ANCHOR_NONE')
	tip:ClearLines()
	-- These textures belong to our scanner. Clear pooled values before each
	-- population so a previous item's sockets cannot leak into this item.
	for index = 1, 10 do
		local texture = _G[scannerName .. 'Texture' .. index]
		if texture then
			texture:Hide()
			texture:SetTexture(nil)
		end
	end
	tip:SetHyperlink(link)
	local itemName, itemLink = tip:GetItem()
	if E:IsSecretValue(itemName) or E:IsSecretValue(itemLink) then
		return Unknown('restricted')
	end
	if itemName == nil or itemLink == nil then
		return Unknown('loading')
	end
	if not Text(itemName) or ItemID(itemLink) ~= ItemID(link) then
		return Unknown('unavailable')
	end
	local count = tip:NumLines()
	if E:IsSecretValue(count) then
		return Unknown('restricted')
	end
	if type(count) ~= 'number' or count < 0 or count > 512 or count % 1 ~= 0 then
		return Unknown('unavailable')
	end
	if count == 0 then
		return Unknown('loading')
	end
	local result = Unknown('ready')
	if wantSockets then
		result.sockets.reason = 'legacy-ordering-unproven'
	end
	local first
	for index = 1, count do
		for _, side in ipairs({ 'Left', 'Right' }) do
			local region = _G[scannerName .. 'Text' .. side .. index]
			if region then
				local text = region:GetText()
				if E:IsSecretValue(text) then
					return Unknown('restricted')
				end
				if text ~= nil and type(text) ~= 'string' then
					return Unknown('unavailable')
				end
				if text == _G.RETRIEVING_ITEM_INFO then
					return Unknown('loading')
				end
				if index == 1 and side == 'Left' then
					first = text
				end
				if Text(text) then
					local name = pattern and text:match(pattern)
					if name then
						if result.enchant.state == 'ready' and result.enchant.sourceText ~= text then
							-- Conflicting names still establish that an enchant line exists.
							result.enchant = { state = 'unknown', present = true }
							pattern = nil
						else
							result.enchant = { state = 'ready', text = name, sourceText = text }
						end
					end
					local declaration = names and names[text]
					if declaration then
						result.sockets.entries[#result.sockets.entries + 1] = {
							state = declaration.socketType and 'empty' or 'unknown',
							socketType = declaration.socketType,
							text = text,
							sourceText = text,
							sourceLine = index,
						}
					end
				end
			elseif side == 'Left' then
				return Unknown('loading')
			end
		end
	end
	if not Text(first) then
		return Unknown('loading')
	end
	if wantSockets then
		local failure = GemFacts(link, result.sockets)
		if failure then
			return Unknown(failure)
		end
		failure = OrderedSockets(result.sockets)
		if failure then
			return Unknown(failure)
		end
	end
	-- Unknown count is intentional, including when no socket facts were found.
	return result
end

local function ReadCached(link, wantSockets)
	local ok, name, cachedLink = pcall(GetItemInfo, link)
	if not ok then
		return Unknown('unavailable')
	end
	if E:IsSecretValue(name) or E:IsSecretValue(cachedLink) then
		return Unknown('restricted')
	end
	if name == nil then
		return Unknown('loading')
	end
	if not Text(name) then
		return Unknown('unavailable')
	end
	if cachedLink ~= nil and ItemID(cachedLink) ~= ItemID(link) then
		return Unknown('unavailable')
	end
	return Scan(link, wantSockets)
end

function Legacy:Read(link, options)
	-- This adapter never becomes a second route around a failed/restricted
	-- modern read. The parent should select it only when the API is absent.
	if ModernAPI() then
		return Unknown('unavailable')
	end
	if E:IsSecretValue(link) or E:IsSecretValue(options) then
		return Unknown('restricted')
	end
	if not ItemID(link) or (options ~= nil and type(options) ~= 'table') then
		return Unknown('unavailable')
	end
	local wantSockets = options and options.sockets
	if E:IsSecretValue(wantSockets) then
		return Unknown('restricted')
	end
	if busy then
		return Unknown('unavailable')
	end
	busy = true
	local scanned, result = pcall(ReadCached, link, wantSockets == true)
	local cleaned = pcall(Cleanup)
	busy = false
	if not scanned or not cleaned then
		return Unknown('unavailable')
	end
	return result
end
