-- Abrir a Exaltation Forge a pedido do client (opcode estendido 119).
--
--   C->S  "open"   o servidor manda a janela (0x86 config + 0x87 itens)
--
-- Por que existe: o protocolo nao tem "pedir a forja". A janela so' e' enviada
-- quando o jogador USA a bigorna (actions/objects/exaltation_forge.lua), entao o
-- botao de Forja do client nao tinha como carregar a lista de itens de longe.
--
-- Isso NAO afrouxa regra nenhuma: fundir, transferir e converter ja' funcionam de
-- qualquer lugar — `Game::playerForgeFuseItems` e `Player::forgeFuseItems` so'
-- checam exaustao de UI, espaco na mochila, os itens no inventario e o custo
-- (dust/cores/gold). Nao ha' checagem de distancia nem de zona em lugar nenhum do
-- caminho. O que este script faz e' so' mandar a MESMA janela que a bigorna manda.

local OPCODE = 119

local forgeOpen = CreatureEvent("WebclientForgeOpen")

function forgeOpen.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= OPCODE then
		return true
	end
	if buffer ~= "open" then
		return true
	end
	player:openForge()
	return true
end

forgeOpen:register()

local forgeOpenLogin = CreatureEvent("WebclientForgeOpenLogin")

function forgeOpenLogin.onLogin(player)
	player:registerEvent("WebclientForgeOpen")
	return true
end

forgeOpenLogin:type("login")
forgeOpenLogin:register()
