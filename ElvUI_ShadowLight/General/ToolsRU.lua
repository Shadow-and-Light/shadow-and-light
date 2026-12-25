local SNL, _, E = unpack(ElvUI_ShadowLight)
local registered = {}
local function Register(alias, callback)
	if registered[alias] or type(callback) ~= 'function' then
		return
	end
	local upper = alias:upper()
	local hash = _G.hash_SlashCmdList
	if hash and hash['/' .. upper] then
		return
	end
	if _G.SlashCmdList and SlashCmdList['ACECONSOLE_' .. upper] then
		return
	end
	SNL:RegisterChatCommand(alias, callback)
	registered[alias] = true
end
local function Method(alias, owner, name)
	if not owner or type(owner[name]) ~= 'function' then
		return
	end
	Register(alias, function(input, editBox)
		if type(owner[name]) == 'function' then
			owner[name](owner, input, editBox)
		end
	end)
end
function SNL:CyrCommands()
	if _G.ReloadUI then
		Register('кд', function()
			ReloadUI()
		end)
	end
	for _, entry in ipairs({
		{ 'шт', 'DelayScriptCall' },
		{ 'ус', 'ToggleOptions' },
		{ 'удмгш', 'ToggleOptions' },
		{ 'ипыефеы', 'BGStats' },
		{ 'руддщлшеен', 'HelloKittyToggle' },
		{ 'руддщлшеенашч', 'HelloKittyFix' },
		{ 'рфкдуьыфлу', 'HarlemShakeToggle' },
		{ 'упкшв', 'Grid' },
		{ 'ьщмугш', 'ToggleMoveMode' },
		{ 'куыуегш', 'ResetUI' },
	}) do
		Method(entry[1], E, entry[2])
	end
	Method('ли', E.ActionBars, 'ActivateBindMode')
end
function SNL:CyrDevCommands()
	for _, entry in ipairs({ { 'акфьу', 'FRAME' }, { 'акфьудшые', 'FRAMELIST' }, { 'еучдшые', 'TEXLIST' } }) do
		local name = entry[2]
		if _G.SlashCmdList and type(SlashCmdList[name]) == 'function' then
			Register(entry[1], function(input, editBox)
				local callback = _G.SlashCmdList and SlashCmdList[name]
				if type(callback) == 'function' then
					callback(input, editBox)
				end
			end)
		end
	end
	for _, entry in ipairs({
		{ 'дгфуккщк', 'LuaError' },
		{ 'сзгшьзфсе', 'GetCPUImpact' },
		{ 'сзггыфпу', 'GetTopCPUFunc' },
		{ 'утфидуидшяяфкв', 'EnableBlizzardAddOns' },
	}) do
		Method(entry[1], E, entry[2])
	end
end
function SNL:CyrillicsInit()
	self.Russian = GetLocale() == 'ruRU'
	if self.Russian then
		self.RuMonths = {
			'Января',
			'Февраля',
			'Марта',
			'Апреля',
			'Мая',
			'Июня',
			'Июля',
			'Августа',
			'Сентября',
			'Октября',
			'Ноября',
			'Декабря',
		}
		self.RuWeek =
			{ 'Воскресенье', 'Понедельник', 'Вторник', 'Среда', 'Четверг', 'Пятница', 'Суббота' }
	end
	local config = E.private.snl.cyrillics
	if self.Russian or config.commands then
		self:CyrCommands()
	end
	if self.Russian or config.devCommands then
		self:CyrDevCommands()
	end
end
