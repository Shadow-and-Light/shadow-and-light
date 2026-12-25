-- LibGetEnchant by Xelectra; maintained additions by Repooc.
-- Shadow & Light private-namespace fork; see LICENSE and README.md.
local MAJOR, MINOR = 'LibGetEnchant-1.0-ShadowLight', 1
assert(LibStub, MAJOR..' requires LibStub')
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end
lib._loadDatabase = 1

function lib.GetEnchant(enchantID)
	local enchant = tonumber(enchantID)
	if not lib.LibGetEnchantDB[enchant] then return end

	return lib.LibGetEnchantDB[enchant]
end
