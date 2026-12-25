local SNL, _, E = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
Pr.ProcessingData = { salvage = {}, disenchantable = {}, nondisenchantable = {}, disenchanting = {}, openable = {}, keys = {} }
local IsSpellKnown = C_SpellBook and C_SpellBook.IsSpellKnown or IsPlayerSpell or IsSpellKnown
local GetSpellInfo = C_Spell and C_Spell.GetSpellInfo or GetSpellInfo
local spellBank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player

local function Known(id)
	if not IsSpellKnown then
		return false
	end
	local known = IsSpellKnown(id, spellBank)
	return not E:IsSecretValue(known) and known == true
end

local function SpellName(id)
	if not GetSpellInfo then
		return
	end
	local info = GetSpellInfo(id)
	if E:IsSecretValue(info) then
		return
	end
	local name = type(info) == 'table' and info.name or info
	if not E:IsSecretValue(name) and type(name) == 'string' and name ~= '' then
		return name
	end
end

Pr.ProcessingActions = {
	{ key = 'disenchant', id = 13262, field = 'DEname' },
	{ key = 'lockpick', id = 1804, field = 'LOCKname' },
	{ key = 'prospect', id = 31252, field = 'PROSPECTname' },
	{ key = 'mill', id = 51005, field = 'MILLname' },
}
function Pr:GetProcessingConfig()
	return E.db.snl.professions.processing
end
function Pr:UpdateSkills()
	local enabled = self:GetProcessingConfig().enable
	for _, action in ipairs(self.ProcessingActions) do
		self[action.field] = false
		if enabled and Known(action.id) then
			self[action.field] = SpellName(action.id) or false
		end
	end
end
function Pr:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end
SNL:RegisterModule('Professions')
