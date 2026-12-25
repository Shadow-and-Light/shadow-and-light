local SNL = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

LP:AddMageDestination(176248, 176246, 'Alliance', { mapID = 622 }) -- Stormshield
LP:AddMageDestination(176242, 176244, 'Horde', { mapID = 624 }) -- Warspear
LP:AddMageDestination(224869, 224871) -- Dalaran, Broken Isles
LP:AddMageDestination(281403, 281400, 'Alliance', { mapID = 1161 }) -- Boralus
LP:AddMageDestination(281404, 281402, 'Horde', { mapID = 1165 }) -- Dazar'alor
LP:AddMageDestination(344587, 344597, nil, { mapID = 1670 }) -- Oribos
LP:AddMageDestination(395277, 395289, nil, { mapID = 2112 }) -- Valdrakken
LP:AddMageDestination(446540, 446534, nil, { mapID = 2339 }) -- Dornogal
LP.Spells.MAGE = { 193759 } -- Hall of the Guardian
tinsert(LP.Spells.DRUID, 193753) -- Dreamwalk
LP.Spells.racials.DarkIronDwarf = { 265225 } -- Mole Machine
LP.Spells.racials.Vulpera = { 312370, 312372 } -- Make Camp and Return to Camp

tinsert(LP.Hearthstones, { id = 142542, toy = true }) -- Tome of Town Portal (Diablo Event)
tinsert(LP.Hearthstones, { id = 162973, toy = true }) -- Winter HS
tinsert(LP.Hearthstones, { id = 163045, toy = true }) -- Hallow HS
tinsert(LP.Hearthstones, { id = 165669, toy = true }) -- Lunar HS
tinsert(LP.Hearthstones, { id = 165670, toy = true }) -- Love HS
tinsert(LP.Hearthstones, { id = 165802, toy = true }) -- Noblegarden HS
tinsert(LP.Hearthstones, { id = 166746, toy = true }) -- Midsummer HS
tinsert(LP.Hearthstones, { id = 166747, toy = true }) -- Brewfest HS
tinsert(LP.Hearthstones, { id = 168907, toy = true }) -- Holographic Digitalization Hearthstone
tinsert(LP.Hearthstones, { id = 172179, toy = true }) -- Eternal Traveller
tinsert(LP.Hearthstones, { id = 183716, toy = true }) -- Sinstone
tinsert(LP.Hearthstones, { id = 182773, toy = true }) -- Necrolord HS
tinsert(LP.Hearthstones, { id = 180290, toy = true }) -- Night Fae HS
tinsert(LP.Hearthstones, { id = 184353, toy = true }) -- Kyrian HS
tinsert(LP.Hearthstones, { id = 188952, toy = true }) -- Dominated HS
tinsert(LP.Hearthstones, { id = 190196, toy = true }) -- Enlightened Hearthstone
tinsert(LP.Hearthstones, { id = 190237, toy = true }) -- Broker Translocation Matrix
tinsert(LP.Hearthstones, { id = 208704, toy = true }) -- Deepdweller's Earthen Hearthstone
tinsert(LP.Hearthstones, { id = 209035, toy = true }) -- Hearthstone of the Flame
tinsert(LP.Hearthstones, { id = 212337, toy = true }) -- Stone of the Hearth (Hearthstone 10th Anniversary)
tinsert(LP.Hearthstones, { id = 210455, toy = true }) -- Draenic Hologem
tinsert(LP.Hearthstones, { id = 193588, toy = true }) -- Timewalker's Hearthstone

tinsert(LP.PortItems, { id = 110560, toy = true }) -- Garrison Hearthstone
tinsert(LP.PortItems, { id = 128353 }) -- Admiral's Compass
tinsert(LP.PortItems, { id = 140192, toy = true }) -- Dalaran Hearthstone
tinsert(LP.PortItems, { id = 141605 }) -- Flight Master's Whistle
tinsert(LP.PortItems, { id = 128502 }) -- Hunter's Seeking Crystal
tinsert(LP.PortItems, { id = 128503 }) -- Master Hunter's Seeking Crystal
tinsert(LP.PortItems, { id = 140324, toy = true }) -- Mobile Telemancy Beacon
tinsert(LP.PortItems, { id = 129276 }) -- Beginner's Guide to Dimensional Rifting
tinsert(LP.PortItems, { id = 140493 }) -- Adept's Guide to Dimensional Rifting
tinsert(LP.PortItems, { id = 180817 }) -- Cypher of Relocation
tinsert(LP.PortItems, { id = 151016 }) -- Fractured Necrolyte Skull
tinsert(LP.PortItems, { id = 211788, toy = true }) -- Tess's Peacebloom (Gilneas)

tinsert(LP.EngineerItems, { id = 112059, toy = true, mapID = 572 }) -- Wormhole Centrifuge
tinsert(LP.EngineerItems, { id = 151652, toy = true, mapID = 905 }) -- Wormhole Generator: Argus
tinsert(LP.EngineerItems, { id = 168807, toy = true, mapID = 876 }) -- Wormhole Generator: Kul Tiras
tinsert(LP.EngineerItems, { id = 168808, toy = true, mapID = 875 }) -- Wormhole Generator: Zandalar
tinsert(LP.EngineerItems, { id = 172924, toy = true, mapID = 1550 }) -- Wormhole Generator: Shadowlands
tinsert(LP.EngineerItems, { id = 198156, toy = true, mapID = 1978 }) -- Wyrmhole Generator (Dragonflight)
tinsert(LP.EngineerItems, { id = 221966, toy = true, mapID = 2274 }) -- Wormhole Generator: Khaz Algar
tinsert(LP.EngineerItems, { id = 248485, toy = true, mapID = 2537 }) -- Wormhole Generator: Quel'Thalas

local challenge = LP.Spells.challenge
tinsert(challenge, 159895) -- Bloodmaul Slag Mines (Path of the Bloodmaul)
tinsert(challenge, 159902) -- Upper Blackrock Spire (Path of the Burning Mountain)
tinsert(challenge, 159899) -- Shadowmoon Burial Grounds (Path of the Crescent Moon)
tinsert(challenge, 159900) -- Grimrail Depot (Path of the Dark Rail)
tinsert(challenge, 159896) -- Iron Docks (Path of the Iron Prow)
tinsert(challenge, 159898) -- Skyreach (Path of the Skies)
tinsert(challenge, 159901) -- Everbloom (Path of the Verdant)
tinsert(challenge, 159897) -- Auchindoun (Path of the Vigilant)
tinsert(challenge, 354468) -- De Other Side (Path of the Scheming Loa)
tinsert(challenge, 354465) -- Halls of Atonement (Path of the Sinful Soul)
tinsert(challenge, 354464) -- Mists of Tirna Scithe (Path of the Misty Forest)
tinsert(challenge, 354463) -- Plaguefall (Path of the Plagued)
tinsert(challenge, 354469) -- Sanguine Depths (Path of the Stone Warden)
tinsert(challenge, 354466) -- Spires of Ascension (Path of the Ascendant)
tinsert(challenge, 354462) -- Necrotic Wake (Path of the Courageous)
tinsert(challenge, 354467) -- Theater of Pain (Path of the Undefeated)
tinsert(challenge, 367416) -- Tazavesh, the Veiled Market (Path of the Streetwise Merchant)
tinsert(challenge, 373274) -- Mechagon (Path of the Scrappy Prince)
tinsert(challenge, 373262) -- Karazhan (Path of the Fallen Guardian)
tinsert(challenge, 373190) -- Castle Nathria (Path of the Sire)
tinsert(challenge, 373191) -- Sanctum of Domination (Path of the Tormented Soul)
tinsert(challenge, 373192) -- Sepulcher of the First Ones (Path of the First Ones)
tinsert(challenge, 393222) -- Uldaman: Legacy of Tyr (Path of the Watcher's Legacy)
tinsert(challenge, 393256) -- Ruby Life Pools (Path of the Clutch Defender)
tinsert(challenge, 393262) -- The Nokhud Offensive (Path of the Windswept Plains)
tinsert(challenge, 393267) -- Brackenhide (Path of the Rotting Woods)
tinsert(challenge, 393273) -- Algeth'ar Academy (Path of the Draconic Diploma)
tinsert(challenge, 393276) -- Neltharus (Path of the Obsidian Hoard)
tinsert(challenge, 393279) -- Azur Vault (Path of Arcane Secrets)
tinsert(challenge, 393283) -- Halls of Infusion (Path of the Titanic Reservoir)
tinsert(challenge, 393764) -- Halls of Valor (Path of Proven Worth)
tinsert(challenge, 393766) -- Court of Stars (Path of the Grand Magistrix)
tinsert(challenge, 410071) -- Freehold (Path of the Freebooter)
tinsert(challenge, 410074) -- Underrot (Path of the Festering Rot)
tinsert(challenge, 410078) -- Neltharion's Lair (Path of the Earth-Warder)
tinsert(challenge, 410080) -- The Vortex Pinnacle (Path of Wind's Domain)
tinsert(challenge, 424142) -- Teleport to Throne of the Tides (Path of the Tidehunter)
tinsert(challenge, 424153) -- Teleport to Black Rock Hold (Path of Ancient Horrors)
tinsert(challenge, 424163) -- Teleport to Darkheart Thicket (Path of the Nightmare Lord)
tinsert(challenge, 424167) -- Teleport to Waycrest Manor (Path of Heart's Bane)
tinsert(challenge, 424187) -- Teleport to Atal'Dazar (Path of the Golden Tomb)
tinsert(challenge, 424197) -- Teleport to Dawn of the Infinite (Path of Twisted Time)
