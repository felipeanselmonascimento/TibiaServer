-- Libera todas as auras para todo personagem (decisao de 2026-08-16: aura e cosmetico
-- aberto, nao recompensa). A janela de outfit so lista aura que o jogador "domou"
-- (bitmask em PSTRG_AURA_RANGE_START), entao sem isto a aba Aura aparece vazia para
-- quem nao e GM. Os ids sao os de server/data/XML/attachedeffects.xml — a arte e o
-- registro no client saem de tools/auras/add_aura.py.

local AURA_COUNT = 8

-- Persistencia da aura entre logins: o Canary nao salva lookAura no banco (a tabela
-- players nao tem coluna) e a lista de attached effects morre com a creature no logout;
-- o storage PSTRG_AURA_CURRENTAURA sobrevive mas nao distingue "ligada" de "desligada"
-- (o detach nao o zera). O espelho do estado real fica em kv "aura-active", gravado
-- pelo Creature:onChangeOutfit de data/events/scripts/creature.lua (o EventCallback
-- creatureOnChangeOutfit registrado via revscripts nao dispara neste engine — testado);
-- aqui so re-aplicamos no login.

local aurasLogin = CreatureEvent("AurasLogin")

function aurasLogin.onLogin(player)
	for id = 1, AURA_COUNT do
		player:addCustomOutfit("aura", id)
	end

	local auraId = player:kv():get("aura-active") or 0
	if auraId > 0 then
		-- replica o que Game::playerChangeOutfit faz ao marcar a aura na janela:
		-- restaura lookAura no defaultOutfit (isAuraed() volta a valer) e re-anexa
		local outfit = player:getOutfit()
		outfit.lookAura = auraId
		player:setOutfit(outfit)
		player:attachEffectById(auraId)
	end
	return true
end

aurasLogin:register()
