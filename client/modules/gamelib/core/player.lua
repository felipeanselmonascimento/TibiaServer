if not LoadedPlayer then
	LoadedPlayer = {
		playerVocation = 0,
		playerName = "",
		playerId = 0
	}
	LoadedPlayer.__index = LoadedPlayer
end

function LoadedPlayer.getId(arg_1_0)
	return arg_1_0.playerId
end

function LoadedPlayer.getName(arg_2_0)
	return arg_2_0.playerName
end

function LoadedPlayer.getVocation(arg_3_0)
	return arg_3_0.playerVocation
end

function LoadedPlayer.isLoaded(arg_4_0)
	return arg_4_0.playerId > 0
end

function LoadedPlayer.setId(arg_5_0, arg_5_1)
	arg_5_0.playerId = arg_5_1
end

function LoadedPlayer.setName(arg_6_0, arg_6_1)
	arg_6_0.playerName = arg_6_1
end

function LoadedPlayer.setVocation(arg_7_0, arg_7_1)
	arg_7_0.playerVocation = arg_7_1
end

SUPPLY_STASH_ACTION_STOW_ITEM = 0
SUPPLY_STASH_ACTION_STOW_CONTAINER = 1
SUPPLY_STASH_ACTION_STOW_STACK = 2
SUPPLY_STASH_ACTION_WITHDRAW = 3

local var_0_0 = {}

function LocalPlayer.hasCondition(arg_8_0, arg_8_1)
	return bit.band(arg_8_0:getStates(), arg_8_1) > 0
end

function LocalPlayer.isPoisioned(arg_9_0)
	return arg_9_0:hasCondition(PlayerStates.Poison)
end

function LocalPlayer.isBurning(arg_10_0)
	return arg_10_0:hasCondition(PlayerStates.Burn)
end

function LocalPlayer.isEnergized(arg_11_0)
	return arg_11_0:hasCondition(PlayerStates.Energy)
end

function LocalPlayer.isDrunk(arg_12_0)
	return arg_12_0:hasCondition(PlayerStates.Drunk)
end

function LocalPlayer.hasManaShield(arg_13_0)
	return arg_13_0:hasCondition(PlayerStates.ManaShield)
end

function LocalPlayer.isParalyzed(arg_14_0)
	return arg_14_0:hasCondition(PlayerStates.Paralyze)
end

function LocalPlayer.hasHaste(arg_15_0)
	return arg_15_0:hasCondition(PlayerStates.Haste)
end

function LocalPlayer.hasSwords(arg_16_0)
	return arg_16_0:hasCondition(PlayerStates.Swords)
end

function LocalPlayer.isInFight(arg_17_0)
	return arg_17_0:hasCondition(PlayerStates.Swords)
end

function LocalPlayer.canLogout(arg_18_0)
	return not arg_18_0:hasCondition(PlayerStates.Swords)
end

function LocalPlayer.isDrowning(arg_19_0)
	return arg_19_0:hasCondition(PlayerStates.Drowning)
end

function LocalPlayer.isFreezing(arg_20_0)
	return arg_20_0:hasCondition(PlayerStates.Freezing)
end

function LocalPlayer.isDazzled(arg_21_0)
	return arg_21_0:hasCondition(PlayerStates.Dazzled)
end

function LocalPlayer.isCursed(arg_22_0)
	return arg_22_0:hasCondition(PlayerStates.Cursed)
end

function LocalPlayer.hasPartyBuff(arg_23_0)
	return arg_23_0:hasCondition(PlayerStates.PartyBuff)
end

function LocalPlayer.hasPzLock(arg_24_0)
	return arg_24_0:hasCondition(PlayerStates.PzBlock)
end

function LocalPlayer.hasPzBlock(arg_25_0)
	return arg_25_0:hasCondition(PlayerStates.PzBlock)
end

function LocalPlayer.isPzLocked(arg_26_0)
	return arg_26_0:hasCondition(PlayerStates.PzBlock)
end

function LocalPlayer.isPzBlocked(arg_27_0)
	return arg_27_0:hasCondition(PlayerStates.PzBlock)
end

function LocalPlayer.isInProtectionZone(arg_28_0)
	return arg_28_0:hasCondition(PlayerStates.Pz)
end

function LocalPlayer.hasPz(arg_29_0)
	return arg_29_0:hasCondition(PlayerStates.Pz)
end

function LocalPlayer.isInPz(arg_30_0)
	return arg_30_0:hasCondition(PlayerStates.Pz)
end

function LocalPlayer.isBleeding(arg_31_0)
	return arg_31_0:hasCondition(PlayerStates.Bleeding)
end

function LocalPlayer.isHungry(arg_32_0)
	return arg_32_0:hasCondition(PlayerStates.Hungry)
end

function LocalPlayer.isRooted(arg_33_0)
	return arg_33_0:hasCondition(PlayerStates.Rooted)
end

function LocalPlayer.cap(arg_34_0)
	return arg_34_0:getCapacity()
end

function LocalPlayer.freecap(arg_35_0)
	return arg_35_0:getFreeCapacity()
end

function LocalPlayer.maxcap(arg_36_0)
	return arg_36_0:getTotalCapacity()
end

function LocalPlayer.capmax(arg_37_0)
	return arg_37_0:getTotalCapacity()
end

function LocalPlayer.lvl(arg_38_0)
	return arg_38_0:getLevel()
end

function isPlayerLoaded()
	return LoadedPlayer:isLoaded()
end

function doLoadedPlayer(arg_40_0, arg_40_1, arg_40_2)
	LoadedPlayer:setId(arg_40_0)
	LoadedPlayer:setName(arg_40_1)
	LoadedPlayer:setVocation(arg_40_2)
end

function playerLoadedId()
	return LoadedPlayer:getId()
end

-- No client deles o `doLoadedPlayer` e chamado pelo C++ quando o personagem entra;
-- aqui nada chamava, entao `LoadedPlayer:isLoaded()` era falso para sempre (playerId 0)
-- e TODO modulo que se guarda nele desistia em silencio: o game_topbar saia do
-- `online()` antes de ler o statusBarData.json (barra de experiencia e skills nasciam
-- invisiveis, porque o `refresh()` acabava vindo do onVocationChange com a config
-- vazia) e os analisadores liam/gravavam em /characterdata/0/.
--
-- A carga e PREGUICOSA de proposito: um `connect(g_game, onGameStart)` aqui perderia
-- a corrida para os modulos que se conectam antes (game_topbar e autoload). Assim
-- quem perguntar primeiro popula, e "personagem carregado" passa a ser exatamente
-- "existe local player" -- que e o que o nome sempre quis dizer.
local function ensureLoadedPlayer()
	if LoadedPlayer.playerId > 0 then
		return
	end

	local player = g_game.getLocalPlayer()

	if player then
		doLoadedPlayer(player:getId(), player:getName(), player:getVocation())
	end
end

local rawIsLoaded = LoadedPlayer.isLoaded
local rawGetId = LoadedPlayer.getId
local rawGetName = LoadedPlayer.getName
local rawGetVocation = LoadedPlayer.getVocation

function LoadedPlayer.isLoaded(arg_4_0)
	ensureLoadedPlayer()

	return rawIsLoaded(arg_4_0)
end

function LoadedPlayer.getId(arg_1_0)
	ensureLoadedPlayer()

	return rawGetId(arg_1_0)
end

function LoadedPlayer.getName(arg_2_0)
	ensureLoadedPlayer()

	return rawGetName(arg_2_0)
end

function LoadedPlayer.getVocation(arg_3_0)
	ensureLoadedPlayer()

	return rawGetVocation(arg_3_0)
end

connect(g_game, {
	onGameEnd = function()
		doLoadedPlayer(0, "", 0)
	end
})

-- a vocacao so chega depois do onGameStart no login
connect(LocalPlayer, {
	onVocationChange = function(player, vocation)
		LoadedPlayer:setVocation(vocation)
	end
})

function isPoisioned()
	local var_42_0 = g_game.getLocalPlayer()

	return var_42_0 and var_42_0:hasCondition(PlayerStates.Poison) or false
end

function isBurning()
	local var_43_0 = g_game.getLocalPlayer()

	return var_43_0 and var_43_0:hasCondition(PlayerStates.Burn) or false
end

function isEnergized()
	local var_44_0 = g_game.getLocalPlayer()

	return var_44_0 and var_44_0:hasCondition(PlayerStates.Energy) or false
end

function isDrunk()
	local var_45_0 = g_game.getLocalPlayer()

	return var_45_0 and var_45_0:hasCondition(PlayerStates.Drunk) or false
end

function hasManaShield()
	local var_46_0 = g_game.getLocalPlayer()

	return var_46_0 and var_46_0:hasCondition(PlayerStates.ManaShield) or false
end

function isParalyzed()
	local var_47_0 = g_game.getLocalPlayer()

	return var_47_0 and var_47_0:hasCondition(PlayerStates.Paralyze) or false
end

function hasHaste()
	local var_48_0 = g_game.getLocalPlayer()

	return var_48_0 and var_48_0:hasCondition(PlayerStates.Haste) or false
end

function hasSwords()
	local var_49_0 = g_game.getLocalPlayer()

	return var_49_0 and var_49_0:hasCondition(PlayerStates.Swords) or false
end

function isInFight()
	local var_50_0 = g_game.getLocalPlayer()

	return var_50_0 and var_50_0:hasCondition(PlayerStates.Swords) or false
end

function canLogout()
	local var_51_0 = g_game.getLocalPlayer()

	return var_51_0 and var_51_0:hasCondition(PlayerStates.Swords) or false
end

function isDrowning()
	local var_52_0 = g_game.getLocalPlayer()

	return var_52_0 and var_52_0:hasCondition(PlayerStates.Drowning) or false
end

function isFreezing()
	local var_53_0 = g_game.getLocalPlayer()

	return var_53_0 and var_53_0:hasCondition(PlayerStates.Freezing) or false
end

function isDazzled()
	local var_54_0 = g_game.getLocalPlayer()

	return var_54_0 and var_54_0:hasCondition(PlayerStates.Dazzled) or false
end

function isCursed()
	local var_55_0 = g_game.getLocalPlayer()

	return var_55_0 and var_55_0:hasCondition(PlayerStates.Cursed) or false
end

function hasPartyBuff()
	local var_56_0 = g_game.getLocalPlayer()

	return var_56_0 and var_56_0:hasCondition(PlayerStates.PartyBuff) or false
end

function hasPzLock()
	local var_57_0 = g_game.getLocalPlayer()

	return var_57_0 and var_57_0:hasCondition(PlayerStates.PzBlock) or false
end

function hasPzBlock()
	local var_58_0 = g_game.getLocalPlayer()

	return var_58_0 and var_58_0:hasCondition(PlayerStates.PzBlock) or false
end

function isPzLocked()
	local var_59_0 = g_game.getLocalPlayer()

	return var_59_0 and var_59_0:hasCondition(PlayerStates.PzBlock) or false
end

function isPzBlocked()
	local var_60_0 = g_game.getLocalPlayer()

	return var_60_0 and var_60_0:hasCondition(PlayerStates.PzBlock) or false
end

function isInProtectionZone()
	local var_61_0 = g_game.getLocalPlayer()

	return var_61_0 and var_61_0:hasCondition(PlayerStates.Pz) or false
end

function hasPz()
	local var_62_0 = g_game.getLocalPlayer()

	return var_62_0 and var_62_0:hasCondition(PlayerStates.Pz) or false
end

function isInPz()
	local var_63_0 = g_game.getLocalPlayer()

	return var_63_0 and var_63_0:hasCondition(PlayerStates.Pz) or false
end

function isBleeding()
	local var_64_0 = g_game.getLocalPlayer()

	return var_64_0 and var_64_0:hasCondition(PlayerStates.Bleeding) or false
end

function isHungry()
	local var_65_0 = g_game.getLocalPlayer()

	return var_65_0 and var_65_0:hasCondition(PlayerStates.Hungry) or false
end

function cap()
	local var_66_0 = g_game.getLocalPlayer()

	return var_66_0 and var_66_0:getCapacity() or 0
end

function freecap()
	local var_67_0 = g_game.getLocalPlayer()

	return var_67_0 and var_67_0:getFreeCapacity() or 0
end

function maxcap()
	local var_68_0 = g_game.getLocalPlayer()

	return var_68_0 and var_68_0:getTotalCapacity() or 0
end

function capmax()
	local var_69_0 = g_game.getLocalPlayer()

	return var_69_0 and var_69_0:getTotalCapacity() or 0
end

function lvl()
	local var_70_0 = g_game.getLocalPlayer()

	return var_70_0 and var_70_0:getLevel() or 0
end

function LocalPlayer.setResourceInfo(arg_71_0, arg_71_1, arg_71_2)
	var_0_0[arg_71_1] = arg_71_2
end

function LocalPlayer.getResourceInfo(arg_72_0, arg_72_1)
	return var_0_0[arg_72_1] or 0
end
