-- Between the Lines Quest (Summer Update 2025): a preparacao por vocacao (Wyrdin,
-- Preparation == 1) antes de entrar no livro.
--
--   * knight: inkwell (3509, do Thomas) numa sword (3264, do Willard) -> Ink-Coated Sword
--   * druid: sling herb (3738) e star herb (3736) nos aparelhos de alquimia do lab do
--     Sinclair (weird machine 8993/8994 — 4 andares acima do Wyrdin — ou qualquer
--     suspicious cauldron 8997/8998) -> jarra vermelha/azul
--   * sorcerer: o fogo de fenix em Kazordoon (51514, perto do Pydar) -> Phoenix Feather Quill
--   * paladin: com o Quentin em Thais (keyword "getema", ja no NPC)
--   * monk: meditar em Blue Valley (movements_quest_gates.lua)
local BTL = Storage.Quest.U15_10.BetweenTheLines

local SWORD, INKWELL, INK_SWORD = 3264, 3509, 51440
local SLING_HERB, STAR_HERB = 3738, 3736
local JAR_RED, JAR_BLUE = 51078, 51079
local QUILL_ITEM = 51439
local CAULDRONS = { [8993] = true, [8994] = true, [8997] = true, [8998] = true }

-- inkwell na sword -> ink-coated sword (knight)
local coatSword = Action()

function coatSword.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.itemid or target.itemid ~= SWORD then
		return false
	end
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.KNIGHT or player:getStorageValue(BTL.Preparation) < 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You have no reason to ruin a good sword with ink.")
		return true
	end
	if player:getItemCount(INK_SWORD) >= 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "One ink-coated sword is enough.")
		return true
	end
	player:removeItem(INKWELL, 1)
	target:transform(INK_SWORD)
	player:getPosition():sendMagicEffect(CONST_ME_LOSEENERGY)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You coat the sword with ink. Now report back to Wyrdin.")
	return true
end

coatSword:id(INKWELL)
coatSword:register()

-- ervas na aparelhagem de alquimia -> jarras de tinta (druid)
local brew = Action()

function brew.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.itemid or not CAULDRONS[target.itemid] then
		return false
	end
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.DRUID or player:getStorageValue(BTL.Preparation) < 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You have no recipe in mind.")
		return true
	end
	local herb = item:getId()
	local jar = herb == SLING_HERB and JAR_RED or JAR_BLUE
	if player:getItemCount(jar) >= 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You already made this colour.")
		return true
	end
	player:removeItem(herb, 1)
	player:addItem(jar, 1)
	toPosition:sendMagicEffect(CONST_ME_MAGIC_GREEN)
	if jar == JAR_RED then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You brew the sling herb into a jar of red colour.")
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You brew the star herb into a jar of blue colour.")
	end
	if player:getItemCount(JAR_RED) >= 1 and player:getItemCount(JAR_BLUE) >= 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Both colours are ready. Report back to Wyrdin.")
	end
	return true
end

-- STAR_HERB (3736) ja e registrada pelo actions_star_herb.lua da Tainted Soul —
-- o ramo do caldeirao do druid foi acrescentado LA (um Action por item id).
brew:id(SLING_HERB)
brew:register()

-- o fogo de fenix de Kazordoon -> Phoenix Feather Quill (sorcerer)
local phoenixFire = Action()

function phoenixFire.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getVocation():getBaseId() ~= VOCATION.BASE_ID.SORCERER or player:getStorageValue(BTL.Preparation) < 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "A strange fire burns here, blessed by the Spark of the Phoenix.")
		return true
	end
	if player:getItemCount(QUILL_ITEM) >= 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You already have a phoenix feather quill.")
		return true
	end
	player:addItem(QUILL_ITEM, 1)
	toPosition:sendMagicEffect(CONST_ME_FIREATTACK)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A glowing feather drifts out of the phoenix fire - a phoenix feather quill! Report back to Wyrdin.")
	return true
end

phoenixFire:position(Position(32631, 31884, 11))
phoenixFire:register()
