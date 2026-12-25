local SNL, T, E = unpack(ElvUI_ShadowLight)
local LT = SNL.Loot
local Integer = T.IsPublicInteger

local function EventSupported(event)
	local api = _G.C_EventUtils
	return not api or type(api.IsEventValid) ~= 'function' or api.IsEventValid(event) == true
end
local function ChatAPI()
	local util = _G.ChatFrameUtil
	if util and type(util.AddMessageEventFilter) == 'function' and type(util.RemoveMessageEventFilter) == 'function' then
		return util.AddMessageEventFilter, util.RemoveMessageEventFilter
	end
	return _G.ChatFrame_AddMessageEventFilter, _G.ChatFrame_RemoveMessageEventFilter
end
function LT:IsIconChannelSupported(event)
	return EventSupported(event)
end
local function RollCapable()
	return EventSupported('START_LOOT_ROLL') and type(_G.GetLootRollItemInfo) == 'function' and type(_G.RollOnLoot) == 'function'
end
local function RollEnabled()
	local db = E.db.snl.loot
	local roll = db.autoroll
	return db.enable and roll and roll.enable and (roll.autogreed or roll.autode)
end

function LT:HandleRoll(_, id)
	if not RollEnabled() or not RollCapable() or IsShiftKeyDown() or not Integer(id, 0, 2147483647) then
		return
	end
	if self.rolls and self.rolls[id] then
		return
	end
	local db = E.db.snl.loot.autoroll
	-- Only auto-roll at the current expansion's maximum level.
	local level = _G.UnitLevel('player')
	local maximum = E.expansionLevelMax
	if not Integer(maximum, 1, 1000) then
		local api = _G.GetMaxLevelForPlayerExpansion or _G.GetMaxPlayerLevel
		if type(api) ~= 'function' then
			return
		end
		maximum = api()
	end
	if not Integer(level, 1, 1000) or not Integer(maximum, 1, 1000) or level < maximum then
		return
	end
	local _, name, _, quality, _, need, greed, disenchant, _, _, _, _, transmog = _G.GetLootRollItemInfo(id)
	if E:IsSecretValue(name) or type(name) ~= 'string' or not Integer(quality, 2, 4) then
		return
	end
	if not Integer(db.autoqlty, 2, 4) or quality > db.autoqlty then
		return
	end
	-- Classic rolls omit the Transmog flag. Both automatic choices yield to manual upgrades.
	if E:IsSecretValue(need) or need ~= false or E:IsSecretValue(transmog) or transmog then
		return
	end
	if E:IsSecretValue(greed) or E:IsSecretValue(disenchant) then
		return
	end
	local choice
	if db.autode and disenchant == true then
		choice = 3
	elseif db.autogreed and greed == true then
		choice = 2
	end
	if not choice then
		return
	end
	self.rolls = self.rolls or {}
	self.rolls[id] = true
	local rolled = pcall(_G.RollOnLoot, id, choice)
	if not rolled then
		self.rolls[id] = nil
	end
end
function LT:CANCEL_LOOT_ROLL(_, id)
	if Integer(id, 0, 2147483647) and self.rolls then
		self.rolls[id] = nil
	end
end
function LT:PLAYER_ENTERING_WORLD()
	self.rolls = {}
end

LT.IconChannels = {
	'CHAT_MSG_LOOT',
	'CHAT_MSG_SYSTEM',
	'CHAT_MSG_CHANNEL',
	'CHAT_MSG_EMOTE',
	'CHAT_MSG_GUILD',
	'CHAT_MSG_INSTANCE_CHAT',
	'CHAT_MSG_INSTANCE_CHAT_LEADER',
	'CHAT_MSG_OFFICER',
	'CHAT_MSG_PARTY',
	'CHAT_MSG_PARTY_LEADER',
	'CHAT_MSG_RAID',
	'CHAT_MSG_RAID_LEADER',
	'CHAT_MSG_RAID_WARNING',
	'CHAT_MSG_SAY',
	'CHAT_MSG_YELL',
	'CHAT_MSG_WHISPER',
	'CHAT_MSG_WHISPER_INFORM',
	'CHAT_MSG_BN_WHISPER',
	'CHAT_MSG_BN_WHISPER_INFORM',
}
function LT:FormatLootIcons(event, message, ...)
	local db = E.db.snl.loot.looticons
	if not db.enable or not db.channels or not db.channels[event] or E:IsSecretValue(message) or type(message) ~= 'string' then
		return false, message, ...
	end
	local api = _G.C_Item and _G.C_Item.GetItemIconByID or _G.GetItemIcon
	if type(api) ~= 'function' then
		return false, message, ...
	end
	local size = Integer(db.size, 8, 32) and db.size or 12
	local result = message:gsub('(|Hitem:[^|]+|h.-|h)', function(link)
		local ok, texture = pcall(api, link)
		if not ok or not Integer(texture, 1, 2147483647) then
			return link
		end
		local icon = string.format('|T%d:%d:%d:0:0:64:64:4:60:4:60|t', texture, size, size)
		return db.position == 'RIGHT' and link .. icon or icon .. link
	end)
	return false, result, ...
end
local function Filter(_, event, message, ...)
	return LT:FormatLootIcons(event, message, ...)
end

function LT:GetStatus()
	local icon = _G.C_Item and _G.C_Item.GetItemIconByID or _G.GetItemIcon
	local add, remove = ChatAPI()
	return {
		roll = RollCapable() and 'available' or 'unavailable',
		icons = type(icon) == 'function' and type(add) == 'function' and type(remove) == 'function' and 'available' or 'unavailable',
	}
end
function LT:ForUpdateAll()
	self:UnregisterAllEvents()
	local status = self:GetStatus()
	if status.roll == 'available' and RollEnabled() then
		self:RegisterEvent('START_LOOT_ROLL', 'HandleRoll')
		self:RegisterEvent('CANCEL_LOOT_ROLL')
		self:RegisterEvent('PLAYER_ENTERING_WORLD')
	else
		self.rolls = {}
	end
	local config = E.db.snl.loot.looticons
	self.filters = self.filters or {}
	local add, remove = ChatAPI()
	for _, event in ipairs(self.IconChannels) do
		local wanted = status.icons == 'available' and EventSupported(event) and config and config.enable and config.channels and config.channels[event] and type(add) == 'function' and type(remove) == 'function'
		local active = self.filters[event]
		if active and (not wanted or active.add ~= add or active.remove ~= remove) then
			active.remove(event, Filter)
			self.filters[event] = nil
			active = nil
		end
		if wanted and not active then
			add(event, Filter)
			self.filters[event] = { add = add, remove = remove }
		end
	end
end
function LT:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule('Loot')
