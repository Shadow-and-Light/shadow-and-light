local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])

-- ElvUI owns client detection. Keep a family key for catalogs and snapshots.
local clients = {
	{ 'retail', 'Retail' },
	{ 'classic', 'Classic' },
	{ 'tbc', 'TBC' },
	{ 'wrath', 'Wrath' },
	{ 'cata', 'Cata' },
	{ 'mists', 'Mists' },
	{ 'forever', 'Forever' },
}

SNL.Client = 'unknown'
for _, client in ipairs(clients) do
	if E[client[2]] then
		SNL.Client = client[1]
		break
	end
end
