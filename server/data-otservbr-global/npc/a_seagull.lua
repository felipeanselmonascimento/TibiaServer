local internalNpcName = "A Seagull"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 3000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 223, -- o mesmo da seagull do bestiario
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 20000,
	chance = 40,
	{ text = "Kraaa!", yell = false },
}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

-- NAO viaja. No datapack oficial (e no crystalserver, de onde sai o nosso port
-- da ilha) esta gaivota e a passagem sem volta para Rookgaard — e la ela troca o
-- town do jogador e limpa as storages da Newhaven junto.
--
-- Aqui a viagem foi TIRADA de proposito (decisao do Felipe, 2026-08-23): a
-- Elysera tem um caminho de iniciante so, Newhaven -> Targuna -> continente, e
-- Rookgaard e conteudo velho para onde ninguem deveria cair por engano — ainda
-- mais com uma conversa de um "yes" so. A gaivota fica pelas falas.
--
-- Se um dia a viagem voltar, ela PRECISA fazer o que o oficial faz, senao o
-- jogador vira um morador da Newhaven preso em Rookgaard: `player:setTown(
-- Town(TOWNS_LIST.ROOKGAARD))` mais `Citizen`/`TutorialHunting`/
-- `LootTheCorruptor` em -1. Sem isso ele morre em Rookgaard e acorda na praia
-- da ilha, e nunca recebe o kit de primeiro login.

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "rookgaard") or MsgContains(message, "passage") then
		npcHandler:say("Kraaa! There is an older island, further away, where the first adventurers learned to hold a sword. But my wings do not go that way anymore. Your road runs east, past the goblins.", npc, creature)
		npcHandler:setTopic(player:getId(), 0)
		return true
	end

	return false
end

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! I see what the wind sees. Ask me about {Rookgaard}." })
keywordHandler:addKeyword({ "bird" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! A bird, yes. And older than this village." })
keywordHandler:addKeyword({ "newhaven" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! New wood, new names. The sea does not care." })
keywordHandler:addKeyword({ "future" }, StdModule.say, { npcHandler = npcHandler, text = "Kraaa! I see a ship, and a shore you cannot return from." })

npcHandler:setMessage(MESSAGE_GREET, "Kraaa! You can hear me, |PLAYERNAME|? Then you are not like the others. Ask me about {Rookgaard}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Kraaa!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Kraaa!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)
