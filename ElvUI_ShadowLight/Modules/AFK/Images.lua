local SNL, _, E, _, _, P = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver
local alignment = {
	TOPLEFT = { 0, 0 },
	TOP = { 0.5, 0 },
	TOPRIGHT = { 1, 0 },
	LEFT = { 0, 0.5 },
	CENTER = { 0.5, 0.5 },
	RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 1 },
	BOTTOM = { 0.5, 1 },
	BOTTOMRIGHT = { 1, 1 },
}

function S:PrepareAFKGraphic(graphic)
	-- User-created numeric records do not receive fixed AceDB defaults.
	for _, key in ipairs({ 'fit', 'layer', 'aspect', 'inset', 'mirrorX', 'mirrorY', 'faction' }) do
		if graphic[key] == nil then
			graphic[key] = P.snl.afk.graphics[1][key]
		end
	end
	return graphic
end

function S:StyleAFKImage(region, frame, image)
	region:ClearAllPoints()
	if image.fit == 'FREE' then
		region:Point(image.point, frame, image.relativePoint, image.xOffset, image.yOffset)
		region:Size(image.width, image.height)
		region:SetTexCoord(image.mirrorX and 1 or 0, image.mirrorX and 0 or 1, image.mirrorY and 1 or 0, image.mirrorY and 0 or 1)
		return
	end
	local width, height = frame:GetWidth(), frame:GetHeight()
	local inset = math.min(E:Scale(image.inset), math.max(0, math.min(width, height) / 2 - 1))
	width, height = math.max(1, width - inset * 2), math.max(1, height - inset * 2)
	local aspect = image.kind == 'custom' and image.aspect or image.kind:find('Logo', 1, true) and 2 or 1
	local x, y = unpack(alignment[image.point] or alignment.CENTER)
	local left, right, top, bottom = 0, 1, 0, 1
	local containerAspect = width / height
	if image.fit == 'FIT' then
		if containerAspect > aspect then
			width = height * aspect
		else
			height = width / aspect
		end
	elseif image.fit == 'FILL' then
		if containerAspect > aspect then
			local visible = aspect / containerAspect
			top, bottom = (1 - visible) * y, (1 - visible) * y + visible
		else
			local visible = containerAspect / aspect
			left, right = (1 - visible) * x, (1 - visible) * x + visible
		end
	end
	region:ClearAllPoints()
	region:SetPoint(image.point, frame, image.point, (0.5 - x) * inset * 2, (y - 0.5) * inset * 2)
	region:SetSize(width, height)
	region:SetTexCoord(image.mirrorX and right or left, image.mirrorX and left or right, image.mirrorY and bottom or top, image.mirrorY and top or bottom)
end
