-- Lesser Proficiency Catalyst do Herald of Fire: "can be looted once per
-- character" (wiki: "first only" na Loot Statistics, 2.2%). O item saiu da
-- tabela de loot do monstro e rola AQUI, so para o dono do corpo que nunca
-- recebeu um; a marca so e gravada no kv quando o catalyst realmente cai.
-- Mesmo padrao do eventcallbacks_corruptor_loot.lua (Newhaven).

local CATALYST_ID = 54266 -- lesser proficiency catalyst
local CATALYST_CHANCE = 2222 -- por 100000 (Loot Statistics: 2.2%)

local callback = EventCallback("MonsterOnDropLootHeraldCatalyst")

function callback.monsterOnDropLoot(monster, corpse)
	if not monster or not corpse then
		return
	end

	if monster:getName():lower() ~= "herald of fire" then
		return
	end

	local player = Player(corpse:getCorpseOwner())
	if not player then
		return
	end

	local kv = player:kv():scoped("targuna")
	if kv:get("herald-catalyst") then
		return
	end

	if math.random(100000) > CATALYST_CHANCE then
		return
	end

	corpse:addItem(CATALYST_ID, 1)
	kv:set("herald-catalyst", true)
end

callback:register()
