PlayerStates = {
	Feared = 1048576,
	Rooted = 524288,
	SufferringGreaterHex = 262144,
	SufferringIntenserHex = 131072,
	SufferringLesserHex = 65536,
	Bleeding = 32768,
	Pz = 16384,
	PzBlock = 8192,
	PartyBuff = 4096,
	Cursed = 2048,
	Dazzled = 1024,
	Freezing = 512,
	Drowning = 256,
	Swords = 128,
	Haste = 64,
	Paralyze = 32,
	ManaShield = 16,
	Drunk = 8,
	Energy = 4,
	Burn = 2,
	Poison = 1,
	None = 0,
	Hungry = -1,
	Mentored = 536870912,
	Powerless = 268435456,
	Agony = 134217728,
	NewMagicShield = 67108864,
	CurseV = 33554432,
	CurseIV = 16777216,
	CurseIII = 8388608,
	CurseII = 4194304,
	CurseI = 2097152
}
TaintsDescriptions = {
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* 6% chance that a melee foe will switch positions with a nearby character.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* 6% chance that a melee foe will switch positions with a nearby character.\n* 6.25% chance that an even more powerful foe will rise from the corpse of a killed monster.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* 6% chance that a melee foe will switch positions with a nearby character.\n* 6.25% chance that an even more powerful foe will rise from the corpse of a killed monster.\n* Monsters gain additional abilities.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* 6% chance that a melee foe will switch positions with a nearby character.\n* 6.25% chance that an even more powerful foe will rise from the corpse of a killed monster.\n* Monsters gain additional abilities.\n* Total damage taken by characters is increased by 14%.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* Due to the influence of Bakragore, all penalties are increased, but in return, the loot is improved.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* Due to the influence of Bakragore, all penalties are increased, but in return, the loot is improved.\n* 9% chance that a melee foe will switch positions with a nearby character.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* Due to the influence of Bakragore, all penalties are increased, but in return, the loot is improved.\n* 9% chance that a melee foe will switch positions with a nearby character.\n* 9.375% chance that an even more powerful foe will rise from the corpse of a killed monster.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* Due to the influence of Bakragore, all penalties are increased, but in return, the loot is improved.\n* 9% chance that a melee foe will switch positions with a nearby character.\n* 9.375% chance that an even more powerful foe will rise from the corpse of a killed monster.\n* Monsters gain additional abilities.",
	"Since you are in Bakragore's lairs, you are suffering from the following penalties:\n* Due to the influence of Bakragore, all penalties are increased, but in return, the loot is improved.\n* 9% chance that a melee foe will switch positions with a nearby character.\n* 9.375% chance that an even more powerful foe will rise from the corpse of a killed monster.\n* Monsters gain additional abilities.\n* Total damage taken by characters is increased by 21%."
}
Icons = {}
Icons[PlayerStates.Poison] = {
	path = "/images/game/states/poisoned",
	id = "condition_poisoned",
	tooltip = tr("You are poisoned")
}
Icons[PlayerStates.Burn] = {
	path = "/images/game/states/burning",
	id = "condition_burning",
	tooltip = tr("You are burning")
}
Icons[PlayerStates.Energy] = {
	path = "/images/game/states/electrified",
	id = "condition_electrified",
	tooltip = tr("You are electrified")
}
Icons[PlayerStates.Drunk] = {
	path = "/images/game/states/drunk",
	id = "condition_drunk",
	tooltip = tr("You are drunk")
}
Icons[PlayerStates.ManaShield] = {
	path = "/images/game/states/magic_shield",
	id = "condition_magic_shield",
	tooltip = tr("You are protected by a magic shield")
}
Icons[PlayerStates.Paralyze] = {
	path = "/images/game/states/slowed",
	id = "condition_slowed",
	tooltip = tr("You are paralysed")
}
Icons[PlayerStates.Haste] = {
	path = "/images/game/states/haste",
	id = "condition_haste",
	tooltip = tr("You are hasted")
}
Icons[PlayerStates.Swords] = {
	path = "/images/game/states/logout_block",
	id = "condition_logout_block",
	tooltip = tr("You may not logout during a fight")
}
Icons[PlayerStates.Drowning] = {
	path = "/images/game/states/drowning",
	id = "condition_drowning",
	tooltip = tr("You are drowning")
}
Icons[PlayerStates.Freezing] = {
	path = "/images/game/states/freezing",
	id = "condition_freezing",
	tooltip = tr("You are freezing")
}
Icons[PlayerStates.Dazzled] = {
	path = "/images/game/states/dazzled",
	id = "condition_dazzled",
	tooltip = tr("You are dazzled")
}
Icons[PlayerStates.Cursed] = {
	path = "/images/game/states/cursed",
	id = "condition_cursed",
	tooltip = tr("You are cursed")
}
Icons[PlayerStates.PartyBuff] = {
	path = "/images/game/states/strengthened",
	id = "condition_strengthened",
	tooltip = tr("You are strengthened")
}
Icons[PlayerStates.PzBlock] = {
	path = "/images/game/states/protection_zone_block",
	id = "condition_protection_zone_block",
	tooltip = tr("You may not logout or enter a protection zone")
}
Icons[PlayerStates.Pz] = {
	path = "/images/game/states/protection_zone",
	id = "condition_protection_zone",
	tooltip = tr("You are within a protection zone")
}
Icons[PlayerStates.Bleeding] = {
	path = "/images/game/states/bleeding",
	id = "condition_bleeding",
	tooltip = tr("You are bleeding")
}
Icons[PlayerStates.Hungry] = {
	path = "/images/game/states/hungry",
	id = "condition_hungry",
	tooltip = tr("You are hungry")
}
Icons[PlayerStates.SufferringLesserHex] = {
	path = "/images/game/states/sufferringlesserhex",
	id = "condition_sufferringlesserhex",
	tooltip = tr("You are sufferring lesser hex")
}
Icons[PlayerStates.SufferringIntenserHex] = {
	path = "/images/game/states/sufferringintenserhex",
	id = "condition_sufferringintenserhex",
	tooltip = tr("You are sufferring intenser hex")
}
Icons[PlayerStates.SufferringGreaterHex] = {
	path = "/images/game/states/sufferringgreaterhex",
	id = "condition_sufferringgreaterhex",
	tooltip = tr("You are sufferring greater hex")
}
Icons[PlayerStates.Rooted] = {
	path = "/images/game/states/rooted",
	id = "condition_rooted",
	tooltip = tr("You are rooted")
}
Icons[PlayerStates.Feared] = {
	path = "/images/game/states/feared",
	id = "condition_feared",
	tooltip = tr("You are feared")
}
Icons[PlayerStates.CurseI] = {
	path = "/images/game/states/cursei",
	id = "condition_cursei",
	tooltip = tr("If you are in Goshnar's lairs, you are sufferring from the following penalty:\n- 10%% chance that a creature teleports near you")
}
Icons[PlayerStates.CurseII] = {
	path = "/images/game/states/curseii",
	id = "condition_curseii",
	tooltip = tr("If you are in Goshnar's lairs, you are sufferring from the following penalty:\n- 10%% chance that a creature teleports near you\n 0.5%% chance that a new creature spawns near you if you hit another creature")
}
Icons[PlayerStates.CurseIII] = {
	path = "/images/game/states/curseiii",
	id = "condition_curseiii",
	tooltip = tr("If you are in Goshnar's lairs, you are sufferring from the following penalty:\n- 10%% chance that a creature teleports near you\n 0.5%% chance that a new creature spawns near you if you hit another creature\n- received damage increased by 15%%")
}
Icons[PlayerStates.CurseIV] = {
	path = "/images/game/states/curseiv",
	id = "condition_curseiv",
	tooltip = tr("If you are in Goshnar's lairs, you are sufferring from the following penalty:\n- 10%% chance that a creature teleports near you\n 0.5%% chance that a new creature spawns near you if you hit another creature\n- received damage increased by 15%%\n - 10%% chance that a creature will fully heal itself instead of dying")
}
Icons[PlayerStates.CurseV] = {
	path = "/images/game/states/cursev",
	id = "condition_cursev",
	tooltip = tr("If you are in Goshnar's lairs, you are sufferring from the following penalty:\n- 10%% chance that a creature teleports near you\n 0.5%% chance that a new creature spawns near you if you hit another creature\n- received damage increased by 15%% \n - 10%% chance that a creature will fully heal itself instead of dying\n- loss of 10%% of your hit points and your mana every 10 seconds")
}
Icons[PlayerStates.NewMagicShield] = {
	path = "/images/game/states/magic_shield",
	id = "condition_new_magic_shield",
	tooltip = tr("You are protected by a magic shield")
}
Icons[PlayerStates.Agony] = {
	path = "/images/game/states/agony",
	id = "condition_agony",
	tooltip = tr("You are in agony")
}
Icons[PlayerStates.Powerless] = {
	path = "/images/game/states/sufferringpowerless",
	id = "condition_powerless",
	tooltip = tr("You are Powerless")
}
Icons[PlayerStates.Mentored] = {
	path = "/images/game/states/mentored",
	id = "condition_mentored",
	tooltip = tr("You are empowered by Monk's Virtue")
}
SkullIcons = {}
SkullIcons[SkullGreen] = {
	path = "/images/game/states/skullgreen",
	id = "skullIcon",
	tooltip = tr("You are a member of a party")
}
SkullIcons[SkullWhite] = {
	path = "/images/game/states/skullwhite",
	id = "skullIcon",
	tooltip = tr("You have attacked an unmarked player")
}
SkullIcons[SkullRed] = {
	path = "/images/game/states/skullred",
	id = "skullIcon",
	tooltip = tr("You have killed too many unmarked players")
}
SkullIcons[SkullOrange] = {
	path = "/images/game/states/skullorange",
	id = "skullIcon",
	tooltip = tr("You may suffer revenge from your former victim")
}
InventorySlotOther = 0
InventorySlotHead = 1
InventorySlotNeck = 2
InventorySlotBack = 3
InventorySlotBody = 4
InventorySlotRight = 5
InventorySlotLeft = 6
InventorySlotLeg = 7
InventorySlotFeet = 8
InventorySlotFinger = 9
InventorySlotAmmo = 10
InventorySlotPurse = 11
InventorySlotBattlePass = 12
InventorySlotFirst = 1
InventorySlotLast = 10

-- Os modulos vindos do RubinOT chamam getResourceValue (nome do bind deles); o nosso
-- C++ registra o mesmo getter como getResourceBalance. Sem este alias a chamada e nil
-- e ABORTA a funcao inteira que a usa -- era o que matava o show() do game_prey no
-- meio (saldo de gold/wildcard zerado e o cycleEvent do cronometro de reroll nunca
-- chegava a ser criado). Tambem usado por game_npctrade, corelib/util e cyclopedia.
function LocalPlayer.getResourceValue(self, resourceType)
	return self:getResourceBalance(resourceType)
end

function Player.isPartyLeader(arg_1_0)
	local var_1_0 = arg_1_0:getShield()

	return var_1_0 == ShieldYellow or var_1_0 == ShieldYellowSharedExp or var_1_0 == ShieldYellowNoSharedExpBlink or var_1_0 == ShieldYellowNoSharedExp
end

function Player.isPartyMember(arg_2_0)
	local var_2_0 = arg_2_0:getShield()

	return var_2_0 == ShieldYellow or var_2_0 == ShieldYellowSharedExp or var_2_0 == ShieldYellowNoSharedExpBlink or var_2_0 == ShieldYellowNoSharedExp or var_2_0 == ShieldBlueSharedExp or var_2_0 == ShieldBlueNoSharedExpBlink or var_2_0 == ShieldBlueNoSharedExp or var_2_0 == ShieldBlue
end

function Player.isInSameParty(arg_3_0, arg_3_1)
	local var_3_0 = g_minimap.getPartyMembersData()

	if table.empty(var_3_0) then
		return false
	end

	for iter_3_0, iter_3_1 in pairs(var_3_0) do
		if iter_3_1.name == arg_3_1 then
			return true
		end
	end
end

function Player.getPartyCreatureId(arg_4_0, arg_4_1)
	local var_4_0 = g_minimap.getPartyMembersData()

	if table.empty(var_4_0) then
		return 0
	end

	for iter_4_0, iter_4_1 in pairs(var_4_0) do
		if iter_4_1.name == arg_4_1 then
			return iter_4_1.id
		end
	end
end

function Player.isPartySharedExperienceActive(arg_5_0)
	local var_5_0 = arg_5_0:getShield()

	return var_5_0 == ShieldYellowSharedExp or var_5_0 == ShieldYellowNoSharedExpBlink or var_5_0 == ShieldYellowNoSharedExp or var_5_0 == ShieldBlueSharedExp or var_5_0 == ShieldBlueNoSharedExpBlink or var_5_0 == ShieldBlueNoSharedExp
end

function Player.hasVip(arg_6_0, arg_6_1)
	for iter_6_0, iter_6_1 in pairs(g_game.getVips()) do
		if iter_6_1[1] == arg_6_1 then
			return true
		end
	end

	return false
end

function Player.isMounted(arg_7_0)
	local var_7_0 = arg_7_0:getOutfit()

	return var_7_0.mount ~= nil and var_7_0.mount > 0
end

function Player.toggleMount(arg_8_0)
	if g_game.getFeature(GamePlayerMounts) then
		g_game.mount(not arg_8_0:isMounted())
	end
end

function Player.mount(arg_9_0)
	if g_game.getFeature(GamePlayerMounts) then
		g_game.mount(true)
	end
end

function Player.dismount(arg_10_0)
	if g_game.getFeature(GamePlayerMounts) then
		g_game.mount(false)
	end
end

function Player.getItem(arg_11_0, arg_11_1, arg_11_2)
	return g_game.findPlayerItem(arg_11_1, arg_11_2 or -1)
end

function Player.getItems(arg_12_0, arg_12_1, arg_12_2)
	local var_12_0 = {}
	local var_12_1, var_12_2 = tryCatch(g_game.findItems, arg_12_1, arg_12_2 or -1)

	if var_12_1 then
		var_12_0 = var_12_1
	end

	return var_12_0
end

function Player.getItemsCount(arg_13_0, arg_13_1)
	local var_13_0 = arg_13_0:getItems(arg_13_1)
	local var_13_1 = 0

	for iter_13_0 = 1, #var_13_0 do
		var_13_1 = var_13_1 + var_13_0[iter_13_0]:getCount()
	end

	return var_13_1
end

function Player.hasState(arg_14_0, arg_14_1, arg_14_2)
	arg_14_2 = arg_14_2 or arg_14_0:getStates()

	for iter_14_0 = 1, 32 do
		local var_14_0 = math.pow(2, iter_14_0 - 1)

		if arg_14_2 < var_14_0 then
			break
		end

		if bit32.band(arg_14_2, var_14_0) == arg_14_1 then
			return true
		end
	end

	return false
end

if not Analyzer then
	Analyzer = {}
end

if not Analyzer.analyzers then
	Analyzer.analyzers = {
		rarityFrames = true,
		lootChannel = true,
		trackedLoot = {},
		customPrices = {}
	}
end
