local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local FL, ACH, Social = SNL.FriendsList, E.Libs.ACH, SNL.Datatexts.Social
local selected, selectedGroup
local search = ''

local function Refresh()
	FL:Refresh()
	Social:Refresh('friends')
end

local function AddChoice(values, key, name)
	if not key then return end
	local contact = E.global.snl.friendsList.contacts[key]
	local label = contact and contact.nickname and contact.nickname .. '  (' .. name .. ')' or name
	if search == '' or label:lower():find(search:lower(), 1, true) then
		values[key] = label
	end
end

-- Only enumerate the roster when editing contacts. Don't persist names from the roster.
local function FriendValues()
	local values = {}
	for key in pairs(E.global.snl.friendsList.contacts) do
		AddChoice(values, key, key)
	end
	local count = BNGetNumFriends and Social:Number(BNGetNumFriends())
	for index = 1, count or 0 do
		local account = FL:Account(index)
		if account then
			local tag = FL:ContactKey(account)
			AddChoice(values, tag, tag)
		end
	end
	count = C_FriendList and Social:Number(C_FriendList.GetNumFriends())
	for index = 1, count or 0 do
		local friend = FL:WoWFriend(index)
		local name = friend and Social:Identity(friend.name)
		if name then AddChoice(values, FL:ContactKey(nil, friend.guid), name) end
	end
	return values
end

local function GroupValues()
	local values = {}
	for group in pairs(E.global.snl.friendsList.groups) do values[group] = group end
	return values
end

local function Clean(value)
	return value:match('^ *(.-) *$')
end

local function Validate(_, value)
	if value:find('[%z\1-\31\127|]') or strlenutf8(Clean(value)) > 32 then return L['SNL_FRIENDS_INVALID'] end
	return true
end

local function ValidateGroup(info, value)
	local valid = Validate(info, value)
	if valid ~= true then return valid end
	local name = Clean(value)
	if name == '' then return L['SNL_FRIENDS_INVALID'] end
	if E.global.snl.friendsList.groups[name] then return L['SNL_FRIENDS_EXISTS'] end
	return true
end

local function NoFriend()
	return not selected
end

local function NoGroup()
	return not selectedGroup or not E.global.snl.friendsList.groups[selectedGroup]
end

local function GetField(info)
	local contact = E.global.snl.friendsList.contacts[selected]
	return contact and contact[info[#info]] or ''
end

local function SetField(info, value)
	if not selected then return end
	local field, saved = info[#info], E.global.snl.friendsList
	value = Clean(value)
	if field == 'group' and value ~= '' and not saved.groups[value] then return end
	local contact = saved.contacts[selected] or {}
	contact[field] = value ~= '' and value or nil
	saved.contacts[selected] = next(contact) and contact or nil
	Refresh()
end

local function ChangeGroup(name)
	if NoGroup() then return end
	local saved = E.global.snl.friendsList
	saved.groups[selectedGroup] = nil
	if name then saved.groups[name] = true end
	for key, contact in pairs(saved.contacts) do
		if contact.group == selectedGroup then
			contact.group = name
			if not contact.nickname and not name then saved.contacts[key] = nil end
		end
	end
	selectedGroup = name
	Refresh()
end

function FL:ContactOptions()
	local options = ACH:Group(L['SNL_FRIENDS_CONTACTS'], nil, 30)
	local args = options.args
	args.help = ACH:Description(L['SNL_FRIENDS_CONTACTS_DESC'], 1)

	args.groups = ACH:Header(L['SNL_FRIENDS_GROUPS'], 2)
	args.new = ACH:Input(L['SNL_FRIENDS_NEW_GROUP'], nil, 3, nil, nil, function() return '' end, function(_, value)
		selectedGroup = Clean(value)
		E.global.snl.friendsList.groups[selectedGroup] = true
	end, nil, nil, ValidateGroup)
	args.selectedGroup = ACH:Select(L['SNL_FRIENDS_EDIT_GROUP'], nil, 4, GroupValues, nil, nil,
		function() return selectedGroup end, function(_, value) selectedGroup = value end, nil, nil, true)
	args.rename = ACH:Input(L['SNL_FRIENDS_RENAME_GROUP'], nil, 5, nil, nil, function() return selectedGroup or '' end,
		function(_, value) ChangeGroup(Clean(value)) end, NoGroup, nil, ValidateGroup)
	args.delete = ACH:Execute(L['SNL_FRIENDS_DELETE_GROUP'], nil, 6, function() ChangeGroup(nil) end,
		nil, L['SNL_FRIENDS_DELETE_CONFIRM'], nil, nil, nil, NoGroup)

	args.friends = ACH:Header(L['Friends'], 10)
	args.search = ACH:Input(L['SNL_FRIENDS_SEARCH'], nil, 11, nil, nil, function() return search end, function(_, value)
		search, selected = Clean(value), nil
	end)
	args.friend = ACH:Select(L['SNL_FRIENDS_SELECT'], L['SNL_FRIENDS_SELECT_DESC'], 12, FriendValues, nil, 'double',
		function() return selected end, function(_, value) selected = value end, nil, nil, true)
	args.identity = ACH:Group(L['SNL_FRIENDS_SELECTED'], nil, 13)
	args.identity.inline = true
	local fields = args.identity.args
	fields.nickname = ACH:Input(L['SNL_FRIENDS_NICKNAME'], L['SNL_FRIENDS_NICKNAME_DESC'], 1, nil, nil,
		GetField, SetField, NoFriend, nil, Validate)
	fields.group = ACH:Select(L['SNL_FRIENDS_GROUP'], nil, 2, function()
		local values = GroupValues()
		values[''] = L['None']
		return values
	end, nil, nil, GetField, SetField, NoFriend, nil, true)
	fields.clear = ACH:Execute(L['SNL_FRIENDS_CLEAR'], nil, 3, function()
		E.global.snl.friendsList.contacts[selected] = nil
		Refresh()
	end, nil, L['SNL_FRIENDS_CLEAR_CONFIRM'], nil, nil, nil, function()
		return not E.global.snl.friendsList.contacts[selected]
	end)
	return options
end
