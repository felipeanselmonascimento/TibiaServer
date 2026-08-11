-- Pegadas de montaria (o "Mount Trails" do RubinOT).
--
-- Como funciona: quando uma criatura MONTADA muda de posicao, solta-se um efeito
-- na tile que ela deixou. O efeito ja tem 16 quadros desbotando (loop_type
-- COUNTED, toca uma vez), entao nao ha fade nem timer aqui -- ele aparece, apaga
-- sozinho e some.
--
-- Por que no client e nao no servidor: e como o RubinOT faz (o cliente deles tem
-- a opcao `mountTrails` e as chamadas `setOwnerMountEffectAlpha` /
-- `setOthersMountEffectAlpha` no binario). A vantagem e nao gastar um pacote por
-- passo de cada jogador montado na tela; a desvantagem e que um client alterado
-- pode desligar, o que aqui nao tem custo nenhum -- e enfeite.
--
-- O vinculo montaria -> pegada NAO existe nos assets do RubinOT: nem o dat nem o
-- appearances guardam isso. A tabela abaixo e decisao nossa.

-- Cada direcao tem DOIS efeitos porque o passo alterna (par dianteiro/traseiro);
-- foi assim que o RubinOT desenhou -- oito efeitos, nao quatro.
--
-- ATENCAO aos nomes das pastas em tools/mounts/source: os rotulos sul_*/leste_*
-- da extracao estao TROCADOS (os efeitos 535-542 deles seguem a ordem padrao
-- N,N,E,E,S,S,W,W; a extracao assumiu N,N,S,S,E,E,W,W). Conferido pela arte:
-- os dedos de 402/403 apontam para LESTE e os de 404/405 para o SUL. O mapa
-- abaixo ja compensa -- nao "arrume" para a sequencia dos ids.
local TRAILS = {
	[2660] = {                     -- Frozen Vulpes
		[North] = { 400, 401 },
		[East] = { 402, 403 },
		[South] = { 404, 405 },
		[West] = { 406, 407 },
	},
}

local passo = {}                   -- id da criatura -> alterna A/B

-- Offset de desenho SO da montaria (o cavaleiro nao acompanha) — bind custom
-- setMountOffset, ver thingtype.h. Positivo desce/empurra para a direita.
--
-- O client do RubinOT ancora a BBOX DECLARADA do dat na tile e deixa a arte
-- transbordar; na Frozen Vulpes a bbox diz (0,0,96,96) num canvas de 128, ou
-- seja, deslocamento de (32,32) — conferido no dat deles via rubinot_mount.py.
-- O anchor() da extracao so conseguiu (13,13) sem perder pixel (a arte vai ate
-- 115); os 19 restantes de cada eixo entram aqui, transbordando o canvas por
-- baixo/direita — pode, porque o chao renderiza antes de qualquer criatura
-- (DrawOrder do drawpool), entao nada cobre as patas no tile ao sul.
local MOUNT_OFFSETS = {
	[2660] = { x = 19, y = 19 },   -- Frozen Vulpes: 32 - 13 do anchor()
}

local function applyMountOffsets()
	for looktype, off in pairs(MOUNT_OFFSETS) do
		local thingType = g_things.getThingType(looktype, ThingCategoryCreature)
		if thingType then
			thingType:setMountOffset(topoint(off.x .. ' ' .. off.y))
		end
	end
end

function init()
	-- nos DOIS de proposito: o Creature nao disparou sozinho (confirmado por
	-- sonda no log), e o LocalPlayer e o caminho que o proprio client usa para
	-- seguir a posicao do jogador (ver game_interface/gameinterface.lua)
	connect(Creature, { onPositionChange = onPositionChange })
	connect(LocalPlayer, { onPositionChange = onPositionChange })
	connect(g_game, { onGameEnd = onGameEnd })

	-- os ThingTypes sao recriados a cada load dos assets (login); reaplicar
	connect(g_game, { onGameStart = applyMountOffsets })
	if g_game.isOnline() then
		applyMountOffsets()        -- reload do modulo com o jogo aberto
	end
end

function terminate()
	disconnect(Creature, { onPositionChange = onPositionChange })
	disconnect(LocalPlayer, { onPositionChange = onPositionChange })
	disconnect(g_game, { onGameEnd = onGameEnd })
	disconnect(g_game, { onGameStart = applyMountOffsets })
	passo = {}
end

function onGameEnd()
	passo = {}
end

-- Liga/desliga. A opcao na tela de efeitos (com as duas opacidades, como o
-- RubinOT tem) fica para um passo seguinte; por ora quem quiser desligar chama
-- modules.game_mount_trails.setEnabled(false).
local ligado = true

function isEnabled()
	return ligado
end

function setEnabled(valor)
	ligado = valor and true or false
end

function onPositionChange(creature, newPos, oldPos)
	if not oldPos or not newPos or not isEnabled() then
		return
	end

	-- teleporte e troca de andar nao deixam pegada
	if oldPos.z ~= newPos.z or math.abs(newPos.x - oldPos.x) > 1 or math.abs(newPos.y - oldPos.y) > 1 then
		return
	end

	local outfit = creature:getOutfit()
	local trail = outfit and outfit.mount and TRAILS[outfit.mount]
	if not trail then
		return
	end

	local porDirecao = trail[creature:getDirection()]
	if not porDirecao then
		return
	end

	local id = creature:getId()
	passo[id] = (passo[id] or 0) + 1

	local efeitoId = porDirecao[passo[id] % #porDirecao + 1]
	local efeito = Effect.create()
	efeito:setId(efeitoId)
	g_map.addThing(efeito, oldPos)
end
