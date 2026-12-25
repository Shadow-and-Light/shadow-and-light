local SNL = unpack(ElvUI_ShadowLight)
local Layout = SNL.ArmoryCharacterLayout
local equipmentExtra, statsReduction = 120, 20
Layout.PaneHostExtraWidth = equipmentExtra - statsReduction
-- CharacterFrameMixin:SetUIPanelAttribute adds this spacing to frame width.
Layout.PaneHostPanelPadding = 82

function Layout:ApplyPaneHost(record)
	local frame = _G.CharacterFrame

	-- Slots follow the host; preserve the model's camera aspect and center.
	local model = _G.CharacterModelScene
	local modelWidth = model:GetWidth()
	local modelHeight = model:GetHeight()
	local point = Layout.Points(model)[1]
	point[4] = point[4] + equipmentExtra / 2
	record(frame.LeftPaneHost, 'width', frame.LeftPaneHost:GetWidth() + equipmentExtra)
	record(frame.RightPaneHost, 'width', frame.RightPaneHost:GetWidth() - statsReduction)
	-- Native opposing anchors override SetWidth/SetHeight. Keep one anchor
	-- while Armory owns the layout; the lease restores all native anchors.
	record(model, 'points', { point })
	record(model, 'width', modelWidth)
	record(model, 'height', modelHeight + Layout.EquipmentHeight + Layout.FooterPadding)
end
