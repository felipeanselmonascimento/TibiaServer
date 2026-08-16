-- Libera todas as auras para todo personagem (decisao de 2026-08-16: aura e cosmetico
-- aberto, nao recompensa). A janela de outfit so lista aura que o jogador "domou"
-- (bitmask em PSTRG_AURA_RANGE_START), entao sem isto a aba Aura aparece vazia para
-- quem nao e GM. Os ids sao os de server/data/XML/attachedeffects.xml — a arte e o
-- registro no client saem de tools/auras/add_aura.py.

local AURA_COUNT = 8

local aurasLogin = CreatureEvent("AurasLogin")

function aurasLogin.onLogin(player)
	for id = 1, AURA_COUNT do
		player:addCustomOutfit("aura", id)
	end
	return true
end

aurasLogin:register()
