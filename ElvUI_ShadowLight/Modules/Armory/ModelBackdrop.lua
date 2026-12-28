local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local Backdrop = {}
SNL.ArmoryModelBackdrop = Backdrop
local states = {}

local function Read(object, method, ...)
	if E:IsSecretValue(object) or not object or type(object[method]) ~= 'function' then
		return
	end
	local ok, value = pcall(object[method], object, ...)
	if not ok then
		return
	end
	if not E:IsSecretValue(value) then
		return value
	end
end

local function Region(target, model)
	if
		E:IsSecretValue(target)
		or not target
		or Read(target, 'IsForbidden') ~= false
		or Read(target, 'GetParent') ~= model
		or type(target.Show) ~= 'function'
		or type(target.Hide) ~= 'function'
		or type((Read(target, 'IsShown'))) ~= 'boolean'
	then
		return
	end
	local protected = Read(target, 'IsProtected')
	if protected ~= false and not (protected == nil and Read(target, 'IsObjectType', 'Texture') == true and Read(model, 'IsProtected') == false) then
		return
	end
	return target
end

function Backdrop:GetTarget(model)
	local target = model and model.backdrop
	if Region(target, model) and Read(target, 'IsObjectType', 'Frame') == true then
		return target
	end
end

function Backdrop:Available(model)
	return self:GetTarget(model) ~= nil
end

local function Observe(state)
	for _, method in ipairs({ 'Show', 'Hide', 'SetShown' }) do
		if type(state.target[method]) == 'function' then
			_G.hooksecurefunc(state.target, method, function()
				if state.writing then
					state.calls = state.calls + 1
				elseif state.wanted then
					-- Even a same-value foreign Hide owns that visibility decision.
					state.lease, state.yielded = nil, true
				end
			end)
		end
	end
end

local function Write(state, shown)
	state.writing, state.calls = true, 0
	local ok = pcall(state.target[shown and 'Show' or 'Hide'], state.target)
	state.writing = nil
	return ok and state.calls == 1 and Read(state.target, 'IsShown') == shown
end

local function Release(state)
	if state.lease and Region(state.target, state.model) and Read(state.target, 'IsShown') == false then
		Write(state, true)
	end
	state.lease = nil
end

function Backdrop:Sync()
	for _, which in ipairs({ 'Character', 'Inspect' }) do
		local key = which == 'Character' and 'character' or 'inspect'
		local armory = E.db.snl.armory
		local config = armory and armory[key] and armory[key].modelStyle
		local root = _G[which .. 'Frame']
		local view = SNL.ArmoryModelStyleView
		local onRoot = config and view and view:HasWholeBackground(which, root)
		local drawn = onRoot or (config and view and view:HasWholeBackground(which, _G[which == 'Character' and 'PaperDollFrame' or 'InspectPaperDollFrame']))
		local whole = drawn or (config and view and view:UsesFrame(config.coverage))
		local eligible = config
			and (config.hideModelBackdrop == true or whole)
			and SNL:GetArmoryElementStatus(which, 'modelStyle')
			and Read(root, 'IsShown') == true
		local model = eligible and view and view:GetTarget(which, root)
		eligible = model and Read(model, 'IsVisible') == true
		local wanted = {}
		if eligible and config.hideModelBackdrop == true then
			local target = self:GetTarget(model)
			if target then
				wanted[target] = model
			end
		end
		if eligible and whole and config.enable == true then
			-- Render checks the entire frame tree before showing the artwork.
			-- Between renders only the native regions we adjust need checking.
			local caps = not drawn and view:GetCapabilities(which, root)
			if drawn or (caps.background and caps.frame and caps.layoutAvailable) then
				-- Lease only known scenery and covering fills. Actor, controls and
				-- outer decorative borders remain unchanged.
				for _, suffix in ipairs({ 'BackgroundOverlay', 'BackgroundTopLeft', 'BackgroundTopRight', 'BackgroundBotLeft', 'BackgroundBotRight' }) do
					local target = model[suffix] or _G[(key == 'character' and 'CharacterModelFrame' or 'InspectModelFrame') .. suffix]
					if Region(target, model) and Read(target, 'IsObjectType', 'Texture') == true then
						wanted[target] = model
					end
				end
				if onRoot then
					-- Root-owned artwork sits behind the stock root/inset fills.
					-- Hide only their known background textures after our image/fill
					-- is actually shown; their frames and controls remain.
					local inset = root.Inset or _G[which .. 'FrameInset']
					-- Whole-frame artwork crosses the inset's top rail. Keep the
					-- outer frame trim, but remove this interior divider only.
					local nine = inset and inset.NineSlice
					local edge = nine and nine.TopEdge
					local classicBar = _G[which .. 'FrameButtonBottomBorder']
					local classic = classicBar and Read(classicBar, 'GetParent') == root
					local native = Read(edge, 'GetAtlas') == '_UI-Frame-InnerTopTile'
					if (config.coverage == 'FRAME' or config.coverage == 'PAPERDOLL') and (native or classic) and Region(edge, nine) and Read(edge, 'IsObjectType', 'Texture') == true then
						wanted[edge] = nine
					end
					-- ElvUI can apply its template directly to InspectFrame. Its
					-- center fill then draws above our image on the same frame.
					local center = not E:IsSecretValue(root.template)
						and root.template == 'Transparent'
						and Read(SNL.ArmoryItemLevelView, 'GetTheme', key) == 'elvui'
						and Read(root.Center, 'GetDrawLayer') == 'BACKGROUND'
						and root.Center
					for _, pair in ipairs({
						{ root.Bg or _G[which .. 'FrameBg'], root },
						{ root.Background, root },
						{ inset and (inset.Bg or _G[which .. 'FrameInsetBg']), inset },
						{ center, root },
					}) do
						local target, owner = pair[1], pair[2]
						if Region(target, owner) and Read(target, 'IsObjectType', 'Texture') == true then
							wanted[target] = owner
						end
					end
				end
			end
		end
		local records = states[which] or {}
		states[which] = records
		for target, state in pairs(records) do
			if not wanted[target] then
				state.wanted = false
				if InCombatLockdown() and state.lease and not Region(target, state.model) then
					state.pending = true
				else
					Release(state)
					state.pending, state.yielded = nil, nil
				end
			end
		end
		for target, owner in pairs(wanted) do
			local state = records[target]
			if not state then
				state = { target = target, model = owner }
				records[target] = state
				Observe(state)
			end
			-- Region already excludes protected and forbidden targets.
			state.wanted, state.pending = true, nil
			if not state.yielded and not state.lease and Read(target, 'IsShown') == true then
				if Write(state, false) then
					state.lease = true
				else
					state.yielded = true
				end
			end
		end
	end
end

function Backdrop:HasPending()
	for _, records in pairs(states) do
		for _, state in pairs(records) do
			if state.pending then
				return true
			end
		end
	end
	return false
end
