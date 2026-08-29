-- TIBIASERVER-OVERRIDES-BEGIN
-- Overrides do config.lua aplicados pelo entrypoint do compose a cada boot:
-- o bloco anterior é removido e este arquivo é anexado ao fim do config.lua.
-- Como o config.lua é executado de cima para baixo, o que está aqui vence.
-- NÃO editar dentro do container — editar este arquivo e recriar o serviço
-- (docker compose up -d server).

-- false: magia libera pelo level/vocação, sem precisar comprar/aprender no NPC
toggleLearnSpells = false

-- usa as faixas de data/stages.lua (tabela idêntica aos Server Rates do RubinOT:
-- 50x/80x no início caindo até 1.2x no 1401+; skill 10x->2x; magic 10x->2x)
rateUseStages = true

-- ambiente local: todo mundo premium (magias premium como Haste funcionam)
freePremium = true

-- === Server Rates (espelho do RubinOT) ===================================
-- Loot 2.5x: rateLoot é inteiro no engine (loadIntConfig trunca 2.5 -> 2);
-- a taxa REAL vem de RATE_LOOT_OVERRIDE = 2.5 em data/global.lua. O valor
-- aqui serve só para o protocolo de status/server list.
rateLoot = 2
-- Bestiary 2x
bestiaryKillMultiplier = 2

-- Blessings: as 5 bênçãos são grátis até o level 50 (o engine compara com <,
-- então 51 é o que inclui o level 50)
adventurersBlessingLevel = 51

-- O mundo do RubinOT que espelhamos é OPTIONAL PVP
worldType = "no-pvp"

-- O toggle "retro" fica ligado SÓ pelo lado das bênçãos, que é o que ele
-- controla no Canary: 7 bênçãos (sem Twist of Fate, que nem faz sentido em
-- optional) e fator 6.31 de redução por bênção na morte. As regras retro de
-- PvP que ele também zera (party protection/secure mode) não têm efeito com
-- worldType no-pvp.
toggleServerIsRetroPVP = true

-- === Frags / Skulls (RubinOT) =============================================
-- ATENÇÃO à unidade: apesar do config.lua.dist escrever "* 1000", o engine
-- compara timeToDecreaseFrags em SEGUNDOS (iologindata_load_player.cpp:384).
-- Frag expira em 12 horas:
timeToDecreaseFrags = 12 * 60 * 60
dayKillsToRedSkull = 7
weekKillsToRedSkull = 14
monthKillsToRedSkull = 21
-- black skull = 2x os thresholds acima (14/28/42, hardcoded no engine)
redSkullDuration = 5 -- dias
blackSkullDuration = 14 -- dias

-- === Houses (RubinOT) =====================================================
houseBuyLevel = 300 -- level mínimo para dar lance
daysToCloseBid = 2 -- duração do leilão
houseRentPeriod = "weekly" -- aluguel a cada 7 dias
-- RubinOT: 7 dias offline (free) / 10 (VIP). O engine só tem um valor único.
houseLoseAfterInactivity = 7 -- dias

-- === Stamina (RubinOT) ====================================================
-- Offline: +1 min a cada 3 min (laranja) / 6 min (verde) — já é o padrão
-- do datapack (regenerate_stamina.lua). Aqui entram trainer e PZ:
staminaTrainer = true
staminaTrainerDelay = 6 -- +1 min de stamina a cada 6 min batendo no trainer
staminaTrainerGain = 1
staminaPz = true
staminaOrangeDelay = 3 -- +1 min a cada 3 min em PZ (stamina laranja/normal)
staminaGreenDelay = 5 -- +1 min a cada 5 min em PZ (stamina verde, 39h+)
staminaPzGain = 1

-- === VIP Account (RubinOT) ================================================
-- "VIP" da loja = premium time. O isVip() do engine exige dias COMPRADOS
-- (getPremiumDays > 0 — o freePremium do local NAO conta), entao os bonus
-- valem so para quem comprou VIP mesmo com todo mundo premium.
-- Os outros dois bonus da loja moram no datapack: regen 10 hp/20 mana por 3 s
-- (creaturescripts/custom/vip_bonus.lua) e +10% exercise speed
-- (actions/items/exercise_training_weapons.lua).
vipSystemEnabled = true
vipBonusExp = 10 -- +10% monster experience

-- === Anti-flood de pacotes ================================================
-- O default do Canary (25/s, média por janela de ~2s no Connection::parseHeader)
-- derrubava o GOD depois do fix do New Walking (6645a6a3): sem os +25ms por
-- passo, char com speed de staff anda a ~30+ passos/s e cada passo é um 0x45 —
-- "disconnected for exceeding packet per second limit" a cada ~20s de seta
-- segurada (visto 2026-08-21, 4 quedas seguidas). Char normal (~7 passos/s)
-- nem chega perto. 100/s segue barrando flood de verdade.
maxPacketsPerSecond = 100

-- === Autenticação =========================================================
-- "session": o login HTTP (login-server) cria uma sessão em account_sessions
-- e o game server valida a SESSÃO, não a senha. É o que permite o login via
-- Google (gauth/): o token só precisa ser validado no login-server — o game
-- server aceita a sessão criada, sem C++ novo. Suportado pelo Canary 3.6.1
-- stock (inclusive a imagem do VPS). Efeito colateral: login pelas portas
-- legadas 7174/7175 (clients 8.60/11.00, localhost/diagnóstico) deixa de
-- autenticar em modo session.
authType = "session"

-- === Game Store ===========================================================
-- URL base das imagens da loja (o client baixa <url>13/<icone>, <url>64/<icone>
-- e <url><banner>); serve do nginx de updates (compose monta server/store-images
-- em /store). O endereço é PÚBLICO de propósito: o servidor manda essa string ao
-- client e é o CLIENT quem baixa — com 127.0.0.1 cada jogador tentava baixar da
-- própria máquina e a loja abria sem ícone nenhum (era o caso do live até
-- 2026-08-29). https confirmado no g_http do client (ixwebsocket + mbedTLS).
coinImagesURL = "https://updates.elysera.online/store/"
coinPacketSize = 25


-- === Loot Pouch / auto loot ==============================================
-- No RubinOT a Loot Pouch (item 23721, 390 coins na loja) é o interruptor da
-- auto loot: clique direito nela → "Enable/Disable auto loot", e o loot do que
-- você mata cai direto lá dentro. O motor JÁ existe no Canary — o
-- Player::checkAutoLoot lê o KV features/autoloot (o mesmo que a talkaction
-- !autoloot grava) e o Creature::onDeath chama playerQuickLootCorpse — mas
-- vinha desligado por config, então nada acontecia e o !autoloot gravava um
-- valor que ninguém lia.
autoLoot = true

-- A pouch precisa segurar LOOT, não só as três moedas: sem isto a auto loot não
-- teria onde pôr o resto e a bolsa recusaria tudo com "You can only place gold,
-- platinum and crystal coins in your gold pouch."
toggleGoldPouchAllowAnything = true

-- A ponte do menu de contexto é o extended opcode 116
-- (scripts/creaturescripts/others/loot_pouch.lua). NÃO se usa a ação 6 do 0x90,
-- que o RubinOT reaproveitou: no Canary ela já é playerOpenManagedContainer.

-- Identidade do servidor no protocolo de status (porta 7173), que e o que os
-- OT lists (OTServList e afins) consultam e exibem na ficha do servidor. O
-- config.lua do upstream responde com os dados do OpenTibiaBR — docs.opentibiabr.com
-- e opentibiabr@outlook.com apareciam como se fossem nossos. Conferido com
-- `printf '\x06\x00\xff\xffinfo' | nc <ip> 7173`, que devolve o XML <serverinfo>.
-- ownerEmail fica VAZIO de proposito: o e-mail ali e' publico e raspado por
-- bot; se um dia existir uma caixa de contato do dominio, e' so preencher.
ownerName = "Elysera"
ownerEmail = ""
url = "https://elysera.online"

-- === Tempo de inatividade =================================================
-- Default do Canary: 15 min parado = aviso, 16 min = kick (player.cpp,
-- Player::onThink). Aqui vai para 2 HORAS: aviso aos 120 min ("You will be
-- disconnected in one minute...") e queda aos 121. Tile com NOLOGOUT (PZ de
-- depot/templo), exercise training, GOD e VIP com vipStayOnline nunca caem.
-- O mesmo valor manda no tempo que o corpo fica na tela de morte antes de
-- ser desconectado (Game::playerCheckActivity).
kickIdlePlayerAfterMinutes = 120
