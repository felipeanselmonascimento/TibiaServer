SkullNone = 0
SkullYellow = 1
SkullGreen = 2
SkullWhite = 3
SkullRed = 4
SkullBlack = 5
SkullOrange = 6
ShieldNone = 0
ShieldWhiteYellow = 1
ShieldWhiteBlue = 2
ShieldBlue = 3
ShieldYellow = 4
ShieldBlueSharedExp = 5
ShieldYellowSharedExp = 6
ShieldBlueNoSharedExpBlink = 7
ShieldYellowNoSharedExpBlink = 8
ShieldBlueNoSharedExp = 9
ShieldYellowNoSharedExp = 10
EmblemNone = 0
EmblemGreen = 1
EmblemRed = 2
EmblemBlue = 3
NpcIconNone = 0
NpcIconChat = 1
NpcIconTrade = 2
NpcIconQuest = 3
NpcIconTradeQuest = 4
-- 5 = SPEECHBUBBLE_SAILOR do Canary. A arte (`icon_traveler.png`) sempre esteve na pasta,
-- so' o mapa aqui nao tinha a entrada -- os NPCs de barco andavam sem balao nenhum.
NpcIconTraveler = 5
NpcIconHireling = 7
CreatureTypePlayer = 0
CreatureTypeMonster = 1
CreatureTypeNpc = 2
CreatureTypeSummonOwn = 3
CreatureTypeSummonOther = 4

function getNextSkullId(arg_1_0)
	if arg_1_0 == SkullRed or arg_1_0 == SkullBlack then
		return SkullBlack
	end

	return SkullRed
end

function getSkullImagePath(arg_2_0)
	local var_2_0

	if arg_2_0 == SkullYellow then
		var_2_0 = "/images/game/skulls/skull_yellow"
	elseif arg_2_0 == SkullGreen then
		var_2_0 = "/images/game/skulls/skull_green"
	elseif arg_2_0 == SkullWhite then
		var_2_0 = "/images/game/skulls/skull_white"
	elseif arg_2_0 == SkullRed then
		var_2_0 = "/images/game/skulls/skull_red"
	elseif arg_2_0 == SkullBlack then
		var_2_0 = "/images/game/skulls/skull_black"
	elseif arg_2_0 == SkullOrange then
		var_2_0 = "/images/game/skulls/skull_orange"
	end

	return var_2_0
end

function getShieldImagePathAndBlink(arg_3_0)
	local var_3_0
	local var_3_1

	if arg_3_0 == ShieldWhiteYellow then
		var_3_0, var_3_1 = "/images/game/shields/shield_yellow_white", false
	elseif arg_3_0 == ShieldWhiteBlue then
		var_3_0, var_3_1 = "/images/game/shields/shield_blue_white", false
	elseif arg_3_0 == ShieldBlue then
		var_3_0, var_3_1 = "/images/game/shields/shield_blue", false
	elseif arg_3_0 == ShieldYellow then
		var_3_0, var_3_1 = "/images/game/shields/shield_yellow", false
	elseif arg_3_0 == ShieldBlueSharedExp then
		var_3_0, var_3_1 = "/images/game/shields/shield_blue_shared", false
	elseif arg_3_0 == ShieldYellowSharedExp then
		var_3_0, var_3_1 = "/images/game/shields/shield_yellow_shared", false
	elseif arg_3_0 == ShieldBlueNoSharedExpBlink then
		var_3_0, var_3_1 = "/images/game/shields/shield_blue_not_shared", true
	elseif arg_3_0 == ShieldYellowNoSharedExpBlink then
		var_3_0, var_3_1 = "/images/game/shields/shield_yellow_not_shared", true
	elseif arg_3_0 == ShieldBlueNoSharedExp then
		var_3_0, var_3_1 = "/images/game/shields/shield_blue_not_shared", false
	elseif arg_3_0 == ShieldYellowNoSharedExp then
		var_3_0, var_3_1 = "/images/game/shields/shield_yellow_not_shared", false
	elseif arg_3_0 == ShieldGray then
		var_3_0, var_3_1 = "/images/game/shields/shield_gray", false
	end

	return var_3_0, var_3_1
end

function getEmblemImagePath(arg_4_0)
	local var_4_0

	if arg_4_0 == EmblemGreen then
		var_4_0 = "/images/game/emblems/emblem_green"
	elseif arg_4_0 == EmblemRed then
		var_4_0 = "/images/game/emblems/emblem_red"
	elseif arg_4_0 == EmblemBlue then
		var_4_0 = "/images/game/emblems/emblem_blue"
	elseif arg_4_0 == EmblemMember then
		var_4_0 = "/images/game/emblems/emblem_member"
	elseif arg_4_0 == EmblemOther then
		var_4_0 = "/images/game/emblems/emblem_other"
	end

	return var_4_0
end

function getTypeImagePath(arg_5_0)
	local var_5_0

	if arg_5_0 == CreatureTypeSummonOwn then
		var_5_0 = "/images/game/creaturetype/summon_own"
	elseif arg_5_0 == CreatureTypeSummonOther then
		var_5_0 = "/images/game/creaturetype/summon_other"
	end

	return var_5_0
end

function getIconImagePath(arg_6_0)
	local var_6_0

	if arg_6_0 == NpcIconChat then
		var_6_0 = "/images/game/npcicons/icon_chat"
	elseif arg_6_0 == NpcIconTrade then
		var_6_0 = "/images/game/npcicons/icon_trade"
	elseif arg_6_0 == NpcIconQuest then
		var_6_0 = "/images/game/npcicons/icon_quest"
	elseif arg_6_0 == NpcIconTradeQuest then
		var_6_0 = "/images/game/npcicons/icon_tradequest"
	elseif arg_6_0 == NpcIconTraveler then
		var_6_0 = "/images/game/npcicons/icon_traveler"
	elseif arg_6_0 == NpcIconHireling then
		var_6_0 = "/images/game/npcicons/icon_hireling"
	end

	return var_6_0
end

-- Icones de criatura do protocolo 13+ (0x8B): categoria 0 = quests, 1 = modifications
-- (1 HigherDamageReceived, 2 LowerDamageDealt, 3 TurnedMelee, 4 Influenced,
-- 5 Fiendish, 6/7 ReducedHealth, 8 Echo Warden, 9 Empowered — os dois ultimos sao
-- nossos, do port dos Echo Raids). O handler do mehah sumiu no port dos modulos do
-- RubinOT (eles desenhavam em C++), e sem ele o client nao mostrava influenced nem
-- fiendish. O brilho do nome segue o oficial: fiendish laranja, warden vermelho,
-- empowered roxo — cores do wiki, perfil medido no print do client oficial
-- (Creature::drawInformation).
local CREATURE_ICON_ATLAS = {
	[0] = "/images/game/creatureicons/quests",
	[1] = "/images/game/creatureicons/modifications"
}
local CREATURE_NAME_GLOW = {
	[5] = "#ee8413", -- fiendish
	[8] = "#FF2020", -- echo warden
	[9] = "#C850C0" -- empowered
}
local CREATURE_ICON_HIDDEN = { [8] = true, [9] = true } -- oficial nao poe icone, so o nome

function Creature.onIconsChange(creature, icon, category, count)
	local atlas = CREATURE_ICON_ATLAS[category]

	if atlas and icon > 0 and not (category == 1 and CREATURE_ICON_HIDDEN[icon]) then
		creature:setIconsTexture(atlas, torect(((icon - 1) * 11) .. " 0 11 11"), count)
	end

	if not creature.setNameGlowColor or not creature:isMonster() then
		return
	end

	local glow = category == 1 and CREATURE_NAME_GLOW[icon]

	if glow then
		creature:setNameGlowColor(glow)
	elseif category == 1 then
		creature:setNameGlowColor("alpha")
	end
end

function Creature.onSkullChange(arg_7_0, arg_7_1)
	local var_7_0 = getSkullImagePath(arg_7_1)

	if var_7_0 then
		arg_7_0:setSkullTexture(var_7_0)
	end
end

function Creature.onShieldChange(arg_8_0, arg_8_1)
	local var_8_0, var_8_1 = getShieldImagePathAndBlink(arg_8_1)

	if var_8_0 then
		arg_8_0:setShieldTexture(var_8_0, var_8_1)
	end
end

function Creature.onEmblemChange(arg_9_0, arg_9_1)
	local var_9_0 = getEmblemImagePath(arg_9_1)

	if var_9_0 then
		arg_9_0:setEmblemTexture(var_9_0)
	end
end

function Creature.onTypeChange(arg_10_0, arg_10_1)
	local var_10_0 = getTypeImagePath(arg_10_1)

	if var_10_0 then
		arg_10_0:setTypeTexture(var_10_0)
	end
end

function Creature.onIconChange(arg_11_0, arg_11_1)
	local var_11_0 = getIconImagePath(arg_11_1)

	if var_11_0 then
		arg_11_0:setIconTexture(var_11_0)
	end
end

function Creature.setOutfitShader(arg_12_0, arg_12_1)
	local var_12_0 = arg_12_0:getOutfit()

	var_12_0.shader = arg_12_1

	arg_12_0:setOutfit(var_12_0)
end

function Creature.onIconEffectChange(arg_13_0, arg_13_1)
	for iter_13_0, iter_13_1 in pairs(arg_13_1) do
		arg_13_0:updateIconEffectTexture("/images/game/icons/" .. (iter_13_1.modification and "modifications" or "quests") .. "/" .. iter_13_1.id, iter_13_1.id)
	end
end

function Creature.isDruid(arg_14_0)
	return arg_14_0:getVocation() == 4 or arg_14_0:getVocation() == 14
end

function Creature.isSorcerer(arg_15_0)
	return arg_15_0:getVocation() == 3 or arg_15_0:getVocation() == 13
end

function Creature.isPaladin(arg_16_0)
	return arg_16_0:getVocation() == 2 or arg_16_0:getVocation() == 12
end

function Creature.isKnight(arg_17_0)
	return arg_17_0:getVocation() == 1 or arg_17_0:getVocation() == 11
end

function Creature.isMonk(arg_18_0)
	return arg_18_0:getVocation() == 5 or arg_18_0:getVocation() == 15
end
