local SNL, _, E = unpack(ElvUI_ShadowLight)

local modules, initialized = {}, {}
local started, starting, updating, pending = false, false, false, false
SNL.RegisteredModules = {}

local function Initialize(module)
	if initialized[module] ~= nil then
		return
	end

	-- Mark the attempt before calling code that might register more modules.
	initialized[module] = false
	if module.Initialize then
		initialized[module] = E:CallLoadFunc(module.Initialize, module)
	else
		initialized[module] = true
	end
end

function SNL:RegisterModule(name)
	if type(name) ~= 'string' or name == '' then
		return false
	end
	if modules[name] then
		return true
	end

	local module = self:GetModule(name, true)
	if not module then
		return false
	end

	modules[name] = module
	self.RegisteredModules[#self.RegisteredModules + 1] = name
	if started and not starting then
		Initialize(module)
	end

	return true
end

function SNL:InitializeModules()
	if not self.initialized or starting then
		return
	end

	started, starting = true, true
	-- Include modules registered by an initializer without nesting startup calls.
	local index = 1
	while index <= #self.RegisteredModules do
		Initialize(modules[self.RegisteredModules[index]])
		index = index + 1
	end
	starting = false
end

function SNL:UpdateAll()
	-- ElvUI secure hooks may pass E as self.
	if not SNL.initialized or not started or starting then
		return
	end
	if updating then
		pending = true
		return
	end

	updating = true
	-- Allow one follow-up when a module requests a refresh during this pass.
	for pass = 1, 2 do
		pending = false
		local count = #SNL.RegisteredModules
		for index = 1, count do
			local module = modules[SNL.RegisteredModules[index]]
			if initialized[module] and module.ForUpdateAll then
				E:CallLoadFunc(module.ForUpdateAll, module)
			end
		end
		if not pending then
			break
		end
	end
	updating, pending = false, false
end
