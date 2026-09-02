-- Between the Lines Quest (Summer Update 2025): as ferramentas do Book World.
--
-- O mundo do livro funciona com pena e tinta (TibiaWiki, spoiler):
--   * pena crescendo do pergaminho (51379, espalhadas pelos 4 capitulos) -> colher = Dip Pen 51376
--   * mergulhar a pena em tinta (pocas 51489-91/51369, fontes 51565-67/51676) -> 51377
--   * escrever com a pena molhada no chao de pergaminho -> o item depende da AREA:
--       arco/flecha do paladin (cap. II), bandagens do druid (cap. II), Boat Ticket (cap. III),
--       item de vocacao nas celas do familiar, e Painted Torch em qualquer outro lugar
--   * tocha nas flores de fogo (50611) queima o chao -> desce de capitulo
--   * tocha nas velas do cap. IV = missao do sorcerer (44,15% do HP atual por vela!)
--   * arco nos alvos (em cima de um selo de cera) = missao do paladin
--   * bandagens saturadas no veado branco = missao do druid
--   * item de vocacao no marcador selado (51621/51622) abre a cela do familiar
--
-- BTL.LionHydraKills (49227) e o contador generico da missao do Quill: abates do knight,
-- bitmask dos alvos do paladin e bitmask das velas do sorcerer (uma vocacao por player).
local BTL = Storage.Quest.U15_10.BetweenTheLines

local DIP_PEN, DIP_PEN_INK, TORCH = 51376, 51377, 51236
local BOW, ARROW = 51381, 51380
local BANDAGES, HERBS, SATURATED, BRUSH = 51511, 51510, 51512, 51623
local TICKET, INK_SWORD, QUILL_ITEM = 51568, 51440, 51439
local PAGES_DOOR = { [51621] = true, [51622] = true }
local INK_SOURCES = { [51369] = true, [51489] = true, [51490] = true, [51491] = true, [51565] = true, [51566] = true, [51567] = true, [51676] = true }
local WAX_SEALS = { 50641, 50642, 50643, 50644, 50645 }
local PEN_PLANT = 51379

local CHAPTER = {
	[2] = Position(32526, 32513, 9),
	[3] = Position(32552, 32596, 10),
}
-- flor de fogo -> capitulo que ela abre (cap. III -> IV e de barco)
local FIRE_FLOWERS = {
	["32518,32516,8"] = 2,
	["32544,32609,9"] = 3,
}
-- velas do sorcerer no cap. IV: posicao -> bit
local CANDLES = {
	["32586,32517,11"] = 1,
	["32645,32520,11"] = 2,
	["32616,32557,11"] = 4,
}
-- alvos do paladin no cap. II: posicao -> bit (51635 x2 + 51658)
local TARGETS = {
	["32542,32522,9"] = 1,
	["32553,32537,9"] = 2,
	["32531,32540,9"] = 4,
}
-- pes de painted healing herbs (51417) no cap. II
local HERB_PLANTS = {
	Position(32517, 32576, 9),
	Position(32532, 32553, 9),
	Position(32540, 32582, 9),
	Position(32544, 32599, 9),
	Position(32557, 32582, 9),
}
local DEER_POS = Position(32548, 32565, 9)
local TREASURY_POS = Position(32543, 32585, 10) -- tesouro do imperador Kruzak (cap. III)
local FIGURINES = { 51751, 51752, 51753, 51754, 51755 }

local function inBox(pos, z, x0, y0, x1, y1)
	return pos.z == z and pos.x >= x0 and pos.x <= x1 and pos.y >= y0 and pos.y <= y1
end

local function inBookWorld(pos)
	return pos.z >= 8 and pos.z <= 11 and pos.x >= 32500 and pos.x <= 32660 and pos.y >= 32500 and pos.y <= 32650
end

local function posKey(pos)
	return string.format("%d,%d,%d", pos.x, pos.y, pos.z)
end

-- ---------------------------------------------------------------------------
-- pena crescendo do chao -> Dip Pen
local penPlant = Action()

function penPlant.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getItemCount(DIP_PEN) + player:getItemCount(DIP_PEN_INK) >= 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You already carry a dip pen.")
		return true
	end
	player:addItem(DIP_PEN, 1)
	item:getPosition():sendMagicEffect(CONST_ME_POFF)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You harvest a dip pen out of the parchment.")
	return true
end

penPlant:id(PEN_PLANT)
penPlant:register()

-- ---------------------------------------------------------------------------
-- Dip Pen + tinta -> Dip Pen with Ink
local dipPen = Action()

function dipPen.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local dipped = target and target.itemid and INK_SOURCES[target.itemid]
	if not dipped and toPosition then
		local tile = Tile(toPosition)
		if tile then
			for id in pairs(INK_SOURCES) do
				if tile:getItemById(id) then
					dipped = true
					break
				end
			end
		end
	end
	if not dipped then
		player:sendTextMessage(MESSAGE_FAILURE, "Dip the pen into an ink pool, fountain or blot.")
		return true
	end
	item:transform(DIP_PEN_INK)
	toPosition:sendMagicEffect(CONST_ME_LOSEENERGY)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The pen is now dripping with ink.")
	return true
end

dipPen:id(DIP_PEN)
dipPen:register()

-- ---------------------------------------------------------------------------
-- Dip Pen with Ink: escreve no pergaminho (o produto depende da area) ou abre a
-- cela do familiar (monge). A tinta acaba ao escrever (volta a Dip Pen).
local VOC = VOCATION.BASE_ID

local function cellDoorOpen(player, item, target, toPosition)
	-- "use a different item on the sealed door depending on your vocation"
	local base = player:getVocation():getBaseId()
	local required = {
		[VOC.KNIGHT] = { id = INK_SWORD, text = "You break the magical wax seal with your ink-coated sword!" },
		[VOC.PALADIN] = { id = BOW, text = "You shoot the magical symbols in perfect order. The seal breaks!" },
		[VOC.DRUID] = { id = BRUSH, text = "You paint a door with the deer fur brush - and open it!" },
		[VOC.SORCERER] = { id = QUILL_ITEM, text = "You write the opening spell with the phoenix feather quill. The seal breaks!" },
		[VOC.MONK] = { id = DIP_PEN_INK, text = "You mentally end the existence of the barrier. The seal breaks!" },
	}
	local need = required[base]
	if not need or item:getId() ~= need.id then
		player:sendTextMessage(MESSAGE_FAILURE, "This is not how your path opens this seal.")
		return true
	end
	if base == VOC.PALADIN and player:getItemCount(ARROW) < 3 then
		player:sendTextMessage(MESSAGE_FAILURE, "You need three painted arrows to hit all the magical symbols.")
		return true
	end
	-- passa o jogador para o outro lado do marcador (a camara do familiar fica ao norte)
	local dest = Position(toPosition.x, player:getPosition().y > toPosition.y and toPosition.y - 2 or toPosition.y + 2, toPosition.z)
	player:teleportTo(dest)
	dest:sendMagicEffect(CONST_ME_OPEN_BOOKSPELL)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, need.text)
	return true
end

local inkPen = Action()

function inkPen.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target and target.itemid and PAGES_DOOR[target.itemid] then
		return cellDoorOpen(player, item, target, toPosition)
	end
	if not toPosition or not inBookWorld(toPosition) then
		player:sendTextMessage(MESSAGE_FAILURE, "The parchment floor of the world of the written word is needed for writing.")
		return true
	end

	local base = player:getVocation():getBaseId()
	local mission = player:getStorageValue(BTL.QuillMission)
	local give, text

	if base == VOC.PALADIN and mission >= 1 and inBox(toPosition, 9, 32530, 32508, 32545, 32520) then
		if player:getItemCount(BOW) < 1 then
			give, text = { { BOW, 1 } }, "You write a bow into existence!"
		else
			give, text = { { ARROW, 3 } }, "You write a few arrows into existence!"
		end
	elseif base == VOC.PALADIN and mission >= 1 and inBox(toPosition, 9, 32528, 32530, 32542, 32545) then
		give, text = { { ARROW, 3 } }, "You write a few arrows into existence!"
	elseif base == VOC.DRUID and mission >= 1 and inBox(toPosition, 9, 32535, 32552, 32550, 32570) and player:getItemCount(BANDAGES) < 1 and player:getItemCount(SATURATED) < 1 then
		give, text = { { BANDAGES, 1 } }, "You write a set of bandages into existence!"
	elseif inBox(toPosition, 10, 32585, 32560, 32600, 32575) then
		if player:getItemCount(TICKET) >= 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "You already have a boat ticket.")
			return true
		end
		give, text = { { TICKET, 1 } }, "You write a boat ticket into existence!"
	elseif inBox(toPosition, 11, 32538, 32615, 32652, 32636) and mission >= 1 then
		-- dentro das celas: repoe o item de vocacao que abre o selo
		local byVoc = {
			[VOC.KNIGHT] = INK_SWORD,
			[VOC.PALADIN] = player:getItemCount(BOW) < 1 and BOW or ARROW,
			[VOC.DRUID] = BRUSH,
			[VOC.SORCERER] = QUILL_ITEM,
		}
		local id = byVoc[base]
		if not id then
			player:sendTextMessage(MESSAGE_FAILURE, "Your path needs nothing more than the pen itself.")
			return true
		end
		if id ~= ARROW and player:getItemCount(id) >= 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "You already carry what your path requires.")
			return true
		end
		give, text = { { id, id == ARROW and 3 or 1 } }, "You write down what your path requires!"
	else
		if player:getItemCount(TORCH) >= 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "You already carry a painted torch.")
			return true
		end
		give, text = { { TORCH, 1 } }, "You describe how you are finding a torch - and one appears!"
	end

	for _, pair in ipairs(give) do
		player:addItem(pair[1], pair[2])
	end
	item:transform(DIP_PEN)
	toPosition:sendMagicEffect(CONST_ME_OPEN_BOOKSPELL)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	return true
end

inkPen:id(DIP_PEN_INK)
inkPen:register()

-- ---------------------------------------------------------------------------
-- Painted Torch: flores de fogo (desce de capitulo) e velas do sorcerer
local torch = Action()

function torch.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not toPosition then
		return false
	end
	local key = posKey(toPosition)

	local chapter = FIRE_FLOWERS[key]
	if chapter then
		toPosition:sendMagicEffect(CONST_ME_HITBYFIRE)
		player:teleportTo(CHAPTER[chapter])
		player:getPosition():sendMagicEffect(CONST_ME_FIREAREA)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The parchment burns away and you fall into the next chapter of the story.")
		return true
	end

	local bit = CANDLES[key]
	if bit then
		if player:getVocation():getBaseId() ~= VOC.SORCERER or player:getStorageValue(BTL.QuillMission) ~= 1 then
			player:sendTextMessage(MESSAGE_FAILURE, "The candles do not react.")
			return true
		end
		local mask = math.max(player:getStorageValue(BTL.LionHydraKills), 0)
		if bit.band(mask, bit) ~= 0 then
			player:sendTextMessage(MESSAGE_FAILURE, "You have already lit these candles.")
			return true
		end
		-- wiki: acender custa 44,15% do HP ATUAL, como dano de fogo
		local damage = math.floor(player:getHealth() * 0.4415)
		doTargetCombatHealth(0, player, COMBAT_FIREDAMAGE, -damage, -damage, CONST_ME_HITBYFIRE)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_RED)
		mask = mask + bit
		player:setStorageValue(BTL.LionHydraKills, mask)
		if mask == 7 then
			player:setStorageValue(BTL.QuillMission, 2)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "As the third candles flare up, the opening spell burns itself into your mind. You are ready to face Sir Leonard!")
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The candles flare up in arcane light. You sense there are more to be lit.")
		end
		return true
	end

	return false
end

torch:id(TORCH)
torch:register()

-- ---------------------------------------------------------------------------
-- Painted Bow nos alvos (paladin, em cima de um selo de cera; consome uma flecha)
local bow = Action()

function bow.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target and target.itemid and PAGES_DOOR[target.itemid] then
		return cellDoorOpen(player, item, target, toPosition)
	end
	if not toPosition then
		return false
	end
	local bit = TARGETS[posKey(toPosition)]
	if not bit then
		player:sendTextMessage(MESSAGE_FAILURE, "Aim at one of the target boards.")
		return true
	end
	if player:getVocation():getBaseId() ~= VOC.PALADIN or player:getStorageValue(BTL.QuillMission) ~= 1 then
		return true
	end
	local standing = Tile(player:getPosition())
	local onSeal = false
	if standing then
		for _, sealId in ipairs(WAX_SEALS) do
			if standing:getItemById(sealId) then
				onSeal = true
				break
			end
		end
	end
	if not onSeal then
		player:sendTextMessage(MESSAGE_FAILURE, "You must shoot while standing on one of the wax seals.")
		return true
	end
	if player:getItemCount(ARROW) < 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You have no painted arrows left. Write new ones into existence.")
		return true
	end
	local mask = math.max(player:getStorageValue(BTL.LionHydraKills), 0)
	if bit.band(mask, bit) ~= 0 then
		player:sendTextMessage(MESSAGE_FAILURE, "You have already mastered this target.")
		return true
	end
	player:removeItem(ARROW, 1)
	player:getPosition():sendDistanceEffect(toPosition, CONST_ANI_ARROW)
	toPosition:sendMagicEffect(CONST_ME_BLOCKHIT)
	mask = mask + bit
	player:setStorageValue(BTL.LionHydraKills, mask)
	if mask == 7 then
		player:setStorageValue(BTL.QuillMission, 2)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Bullseye! You have mastered the amazons' archery technique. You are ready to face Sir Leonard!")
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Bullseye! Find the remaining targets and their wax seals.")
	end
	return true
end

bow:id(BOW)
bow:register()

-- ---------------------------------------------------------------------------
-- pes de painted healing herbs -> colher (druid)
local herbPlant = Action()

function herbPlant.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getVocation():getBaseId() ~= VOC.DRUID or player:getStorageValue(BTL.QuillMission) ~= 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "Delicate painted herbs. You have no use for them.")
		return true
	end
	if player:getItemCount(HERBS) >= 3 then
		player:sendTextMessage(MESSAGE_FAILURE, "You have gathered enough painted healing herbs.")
		return true
	end
	player:addItem(HERBS, 1)
	item:getPosition():sendMagicEffect(CONST_ME_GREEN_RINGS)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You gather some painted healing herbs.")
	return true
end

for _, pos in ipairs(HERB_PLANTS) do
	herbPlant:position(pos)
end
herbPlant:register()

-- herbs (3x) + bandagens -> bandagens saturadas
local combine = Action()

function combine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.itemid or target.itemid ~= BANDAGES then
		return false
	end
	if player:getItemCount(HERBS) < 3 then
		player:sendTextMessage(MESSAGE_FAILURE, "You need three painted healing herbs to saturate the bandages.")
		return true
	end
	player:removeItem(HERBS, 3)
	target:transform(SATURATED)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You saturate the bandages with the healing herbs.")
	return true
end

combine:id(HERBS)
combine:register()

-- bandagens saturadas no veado branco -> Deer Fur Brush (missao do druid feita)
local deer = Action()

function deer.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not toPosition or posKey(toPosition) ~= posKey(DEER_POS) then
		return false
	end
	if player:getVocation():getBaseId() ~= VOC.DRUID or player:getStorageValue(BTL.QuillMission) ~= 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "The white deer watches you calmly.")
		return true
	end
	player:removeItem(SATURATED, 1)
	player:addItem(BRUSH, 1)
	DEER_POS:sendMagicEffect(CONST_ME_HEARTS)
	player:setStorageValue(BTL.QuillMission, 2)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You tend to the white deer's wounds. In gratitude, it lets you collect fur for a brush. You are ready to face Sir Leonard!")
	return true
end

deer:id(SATURATED)
deer:register()

-- ---------------------------------------------------------------------------
-- tesouro do imperador Kruzak (cap. III): o bau dos figurines dos familiares.
-- O Quill libera a tesouraria quando a missao esta feita ("You may also enter
-- Emperor Kruzak's treasury now").
local treasury = Action()

function treasury.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(BTL.QuillMission) < 2 then
		player:sendTextMessage(MESSAGE_FAILURE, "Emperor Kruzak's treasure is magically protected. Quill's mission would surely earn you the right to it.")
		return true
	end
	local kv = player:kv():scoped("quest.btl")
	if kv:get("figurines") then
		player:sendTextMessage(MESSAGE_FAILURE, "You have already claimed the emperor's figurines.")
		return true
	end
	kv:set("figurines", true)
	for _, id in ipairs(FIGURINES) do
		player:addItem(id, 1)
	end
	toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Among the emperor's gold you find five lovely familiar figurines!")
	return true
end

treasury:position(TREASURY_POS)
treasury:register()

-- ---------------------------------------------------------------------------
-- os outros itens de vocacao tambem abrem o selo da cela (o do monge/paladin ja
-- esta em inkPen/bow acima, que dividem o mesmo id de item)
local doorItems = Action()

function doorItems.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target and target.itemid and PAGES_DOOR[target.itemid] then
		return cellDoorOpen(player, item, target, toPosition)
	end
	return false
end

doorItems:id(INK_SWORD, BRUSH, QUILL_ITEM)
doorItems:register()
