-- A UICreature do RubinOT tem mais API do que a daqui (o fork do mehah so expoe
-- setOutfit/setCreature/setCenter/setDirection). Os modulos portados de la chamam os
-- nomes de la, entao a traducao mora aqui em vez de espalhar adaptacao por modulo.

local function var_0_0(arg_1_0)
	local var_1_0 = arg_1_0:getCreature()

	if not var_1_0 then
		arg_1_0:setOutfit({
			type = 0
		})

		var_1_0 = arg_1_0:getCreature()
	end

	return var_1_0
end

-- setOutfit() cria a criatura interna, mas quem so leu o widget ainda nao tem uma.
function UICreature.getOutfit(arg_2_0)
	local var_2_0 = var_0_0(arg_2_0)

	return var_2_0 and var_2_0:getOutfit() or {}
end

-- Aba Appearances da Cyclopedia (e o r_exchange/offset): la' se troca so o looktype
-- do preview, mantendo as cores ja postas. Montaria e familiar entram como `type`
-- mesmo -- o widget desenha a criatura crua, sem personagem por baixo.
function UICreature.setOutfitId(arg_9_0, arg_9_1, arg_9_2)
	local var_9_0 = arg_9_0:getOutfit() or {}

	var_9_0.type = arg_9_1 or 0
	var_9_0.addons = arg_9_2 or 0
	var_9_0.mount = 0

	arg_9_0:setOutfit(var_9_0)
end

function UICreature.setOutfitColors(arg_10_0, arg_10_1, arg_10_2, arg_10_3, arg_10_4)
	local var_10_0 = arg_10_0:getOutfit() or {}

	var_10_0.head = arg_10_1 or 0
	var_10_0.body = arg_10_2 or 0
	var_10_0.legs = arg_10_3 or 0
	var_10_0.feet = arg_10_4 or 0

	arg_10_0:setOutfit(var_10_0)
end

-- A loja deles escala o preview da montaria por fator (`setScaleToFit`) ou volta
-- ao padrao (`setScale(1)`). Aqui a UICreature nao tem escala livre: ela desenha
-- no rect inteiro (setFit) ou no padding rect. Sem estes dois a Offers.lua
-- ESTOURAVA no meio do painel de detalhe de QUALQUER oferta de montaria -- a arte
-- ja estava aplicada, mas o botao Buy ficava sem texto e o preco parava no '0'
-- que vem do proprio .otui (styles/offers.otui, price1).
function UICreature.setScaleToFit(arg_11_0, arg_11_1)
	arg_11_0:setFit(true)
	-- a loja deles desliga o centro antes de chamar isto (setForceCenter(false)).
	-- O nosso getFitRect ja centra o RECT, mas o Creature::draw precisa do centro
	-- ligado para por o CONTEUDO no meio do framebuffer -- sem ele o canvas grande
	-- (Frozen Vulpes, 4x4) sai encolhido e colado no canto.
	arg_11_0:setCenter(true)
end

function UICreature.setScale(arg_12_0, arg_12_1)
	-- so existe o padrao: qualquer valor volta ao desenho normal
	arg_12_0:setFit(false)
end

function UICreature.setForceCenter(arg_3_0, arg_3_1)
	arg_3_0:setCenter(arg_3_1)
end

-- La sao dois interruptores (animacao de caminhada e animacao parada); aqui a criatura
-- so tem canAnimate, entao ela anima se qualquer um dos dois estiver ligado.
local function var_0_1(arg_4_0)
	local var_4_0 = arg_4_0:getCreature()

	if var_4_0 then
		var_4_0:setAnimate(arg_4_0.animateWalk or arg_4_0.animateIdle or false)
	end
end

function UICreature.setAnimate(arg_5_0, arg_5_1)
	arg_5_0.animateWalk = arg_5_1

	var_0_1(arg_5_0)
end

function UICreature.setIdleAnimate(arg_6_0, arg_6_1)
	arg_6_0.animateIdle = arg_6_1

	var_0_1(arg_6_0)
end

-- Creature::setStaticWalking espera a duracao do passo em ms; do RubinOT vem booleano.
function UICreature.setStaticWalking(arg_7_0, arg_7_1)
	local var_7_0 = var_0_0(arg_7_0)

	if not var_7_0 then
		return
	end

	if type(arg_7_1) == "boolean" then
		arg_7_1 = arg_7_1 and 1000 or 0
	end

	var_7_0:setStaticWalking(arg_7_1)
end

-- Montaria sem camada de mascara nao tem o que tingir: a janela cobre a palheta.
function UICreature.isColoredMount(arg_8_0)
	local var_8_0 = arg_8_0:getOutfit()
	local var_8_1 = var_8_0 and var_8_0.mount or 0

	if var_8_1 == 0 then
		var_8_1 = var_8_0 and var_8_0.type or 0
	end

	if var_8_1 == 0 then
		return false
	end

	local var_8_2 = g_things.getThingType(var_8_1, ThingCategoryCreature)

	return var_8_2 ~= nil and var_8_2:getLayers() > 1
end
