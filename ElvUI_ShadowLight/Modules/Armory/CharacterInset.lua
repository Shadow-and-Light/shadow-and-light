local SNL, _, E = unpack(ElvUI_ShadowLight)
local Layout = SNL.ArmoryCharacterLayout

-- ElvUI templates each Mists category directly. Fading the frame would also
-- fade the heading, toolbar and rows. Non-pixel mode adds two extra borders.
local backdropParts = {
	'Center', 'TopEdge', 'BottomEdge', 'LeftEdge', 'RightEdge',
	'TopLeftCorner', 'TopRightCorner', 'BottomLeftCorner', 'BottomRightCorner',
	'iborder', 'oborder',
}

function Layout:HideCategoryBackdrops(category, hide)
	local index = 1
	while category do
		if category.template == 'Transparent' then
			for _, key in ipairs(backdropParts) do
				local part = category[key]
				if part then hide(part) end
			end
		end
		index = index + 1
		category = _G['CharacterStatsPaneCategory' .. index]
	end
end

function Layout:ApplyInset(gearWidth, record)
	local frame = _G.CharacterFrame

	local points, found = Layout.Points(frame.Inset)
	for _, point in ipairs(points) do
		if point[1]:find('RIGHT', 1, true) then
			local relative = point[3] or point[1]
			-- Right anchors to the root already inherit its added width.
			-- Left-relative native/skin anchors need the full increment.
			local follows = point[2] == frame and (relative:find('RIGHT', 1, true) and gearWidth
				or not relative:find('LEFT', 1, true) and gearWidth / 2 or 0) or 0
			point[4] = point[4] + gearWidth - follows
			found = true
		end
	end
	if found then
		record(frame.Inset, 'points', points)
	else
		-- Fixed-size inset variants have only a left anchor.
		record(frame.Inset, 'width', frame.Inset:GetWidth() + gearWidth)
	end
	-- Camera zoom limits assume Blizzard's original viewport width.
	local scene, main = _G.CharacterModelScene, _G.CharacterMainHandSlot
	local extraHeight = Layout.EquipmentHeight + Layout.FooterPadding
	local shift = gearWidth / 2
	Layout:Shift(scene, shift, record)
	record(scene, 'height', scene:GetHeight() + extraHeight)
	if E.Mists then
		-- Mists gives the stats list a fixed height and anchors the scrollbar to it.
		local scroll = _G.CharacterStatsPane and _G.CharacterStatsPane.ScrollBox
		if scroll and scroll:GetNumPoints() == 1 then
			record(scroll, 'height', scroll:GetHeight() + extraHeight)
		end
		-- ElvUI uses the three-slot starting position even without a ranged slot.
		local offhand, ranged = _G.CharacterSecondaryHandSlot, _G.CharacterRangedSlot
		if offhand and offhand:IsShown() and not (ranged and ranged:IsShown()) then
			local center, left, right = scene:GetCenter(), main:GetLeft(), offhand:GetRight()
			if center and left and right then shift = center - (left + right) / 2 end
		end
	end
	Layout:Shift(main, shift, record)
end
