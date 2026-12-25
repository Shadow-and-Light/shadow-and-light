local SNL = unpack(ElvUI_ShadowLight)
local Sk = SNL.Skins

-- Only feature-owned presentation is refreshed here. Shared tooltip libraries
-- and foreign scrollbars are not an ownership boundary for permanent skins.
function Sk:Media()
	if SNL.MerchantCompanion then
		SNL.MerchantCompanion:ForUpdateAll()
	end
end
function Sk:Initialize() end
SNL:RegisterModule(Sk:GetName())
