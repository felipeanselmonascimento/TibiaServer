-- Task Board (port do RubinOT / Tibia oficial Winter Update 2025).
--
-- Tres sistemas numa janela: Bounty Tasks (3 ofertas, dificuldade beginner/adept/
-- expert/master, variantes silver/gold, preferred/unwanted list, reroll tokens,
-- Bounty Talisman), Weekly Tasks (6+6 kill/delivery por semana, 9+9 com expansao,
-- XP na hora e Hunting Task Points + Soulseals no acerto de segunda-feira) e o
-- Hunting Task Shop (montarias, outfit Beastmaster, decoracao, boosts e os
-- promotion scrolls da Wheel — os "Bonus Promotion Points" ate 50).
--
-- Espelho do map_donate: extended opcode em string, NetworkMessage cru no
-- server->client. Opcode 115 (110 huntfinder, 111 !target, 112 market avg,
-- 113 doacao de mapa, 114 vip bonus, 56 level reward).
--
-- Persistencia toda em kv por jogador (player:kv():scoped("taskboard")) — o kv
-- do Canary aceita tabela aninhada (ArrayType/MapType do ValueWrapper).
--
-- Protocolo (client -> server, pipe):
--   get                                  snapshot completo
--   daily                                resgata o reroll token diario
--   bounty_diff|<difficulty>             troca a dificuldade (vale no prox. roll)
--   bounty_select|<1..3>                 ativa uma das 3 ofertas
--   bounty_claim                         entrega a task ativa completa
--   bounty_reroll                        gasta 1 token e rola 3 ofertas novas
--   pref|<lista>|<slot>|<nome>           lista = preferred|unwanted
--   prefclear|<lista>|<slot>
--   prefunlock|<lista>                   destrava o proximo slot da lista
--   talisman|<track>                     damage|leech|loot|bestiary
--   weekly_choice|<difficulty>           re-rola as kill tasks ainda nao ativas
--   weekly_select|<kill|delivery>|<n>    ativa o slot
--   weekly_claim|<kill|delivery>|<n>     entrega (XP na hora)
--   deliver|<n>                          entrega itens do slot de delivery
--   weekly_unlock|<kill|delivery>        expansao permanente 6 -> 9
--   buy|<offerId>                        compra no Hunting Task Shop
-- server -> client:
--   json|<snapshot em JSON>
--   prog|<bountyDone>|<weeklyKillsCsv>   avanco de kills (janela aberta atualiza)

local OPCODE = 115

-- ============================================================================
-- Config (tunaveis)
-- ============================================================================

local DIFFICULTIES = { "beginner", "adept", "expert", "master" }

local DIFF_CONFIG = {
	-- valores do TibiaWiki (Task Board): bounty points 3/7/16/27, kills
	-- 50-100/100-200/200-400/300-600, cap de XP das weekly kill tasks
	-- 200k/800k/3kk/sem cap. xpPerKill da bounty e' calibracao nossa.
	-- weeklyKills e' o BASE do tier: o need de cada weekly sai dele pelos
	-- fatores WEEKLY_KILL_MIN/MAX_FACTOR (e 10x nas "Any Creature").
	-- (level minimo por tier e' do RubinOT; o oficial nao especifica)
	beginner = { level = 0, killMin = 50, killMax = 100, xpPerKill = 250, points = 3, weeklyKills = 100, weeklyHtp = 25, weeklyXpCap = 200000 },
	adept = { level = 30, killMin = 100, killMax = 200, xpPerKill = 1500, points = 7, weeklyKills = 200, weeklyHtp = 50, weeklyXpCap = 800000 },
	expert = { level = 150, killMin = 200, killMax = 400, xpPerKill = 10000, points = 16, weeklyKills = 300, weeklyHtp = 100, weeklyXpCap = 3000000 },
	master = { level = 400, killMin = 300, killMax = 600, xpPerKill = 40000, points = 27, weeklyKills = 400, weeklyHtp = 110, weeklyXpCap = 0 },
}

-- Pools montados do BESTIARIO (regra do TibiaWiki, dpl da pagina Task Board):
--   beginner = Easy (2*), so Common/Uncommon
--   adept    = Easy+Medium (2-3*), Common/Uncommon/Rare
--   expert   = Medium+Hard (3-4*), Common/Uncommon/Rare
--   master   = Hard+Challenging (4-5*), Common/Uncommon/Rare
-- (occurrence: 0=Common 1=Uncommon 2=Rare 3=Very Rare; Very Rare nunca entra)
local POOL_RULES = {
	beginner = { stars = { 2, 2 }, maxOcc = 1 },
	adept = { stars = { 2, 3 }, maxOcc = 2 },
	expert = { stars = { 3, 4 }, maxOcc = 2 },
	master = { stars = { 4, 5 }, maxOcc = 2 },
}
local POOLS = nil
local poolMessage = nil -- "pool|Nome:look,..." pro client (fora do JSON: e' grande)

-- silver/gold (TibiaWiki): 2x e 4x de XP e Bounty Points; toda task da 1 token
local SILVER_CHANCE, GOLD_CHANCE = 10, 3
local TIER_MULT = { normal = { xp = 1, points = 1 }, silver = { xp = 2, points = 2 }, gold = { xp = 4, points = 4 } }

local MAX_REROLL_TOKENS = 10
local PREF_SLOTS = 5
local PREF_UNLOCK_COSTS = { 0, 300, 600, 900, 1200 } -- bounty points; linha 1 gratis (valores do board do RubinOT)
local PREF_CLEAR_COST = 10 -- bounty points para limpar um slot ocupado (painel de clear deles mostra 10)
local PREFERRED_WEIGHT = 5

-- Bounty Talisman: 4 trilhas de 10 niveis (efeito so contra a criatura da task ativa)
local TALISMAN_TRACKS = { "damage", "leech", "loot", "bestiary" }
-- calibrado pelo print do RubinOT (2026-08-27, char level 14): o talisman ja
-- COMECA no nivel 1 de graca (2.50%; bestiary 5.00% — char de la sem upgrade
-- mostrava esses valores com 0 BP de saldo); cada upgrade custa 5 BP flat e
-- sobe +0.50% (bestiary +1.00%, "Upgrade to 3.00%"/"6.00%"). Nos caps
-- oficiais (50% / 100%) as duas escalas fecham em 96 niveis.
local TALISMAN = {
	damage = { base = 2.5, step = 0.5, label = "Damage Against Creatures" }, -- % de dano a mais
	leech = { base = 2.5, step = 0.5, label = "Life Leech" }, -- % do dano vira vida
	loot = { base = 2.5, step = 0.5, label = "More Loot" }, -- % chance de um roll extra de loot
	bestiary = { base = 5.0, step = 1.0, label = "Chance for Double Bestiary Progress" },
}
local TALISMAN_MAX_LEVEL = 96
local TALISMAN_UPGRADE_COST = 5 -- bounty points, flat (RubinOT)

-- Weekly
local WEEKLY_BASE_SLOTS = 6
local WEEKLY_EXP_SLOTS = 9
local WEEKLY_EXPANSION_COST = 10000000 -- gold (banco), por tipo, permanente
local DELIVERY_HTP = 75
-- O need das weekly NAO e' fixo. Kills: o TibiaWiki nao publica a faixa, entao
-- a calibracao vem da amostra do board do RubinOT em beginner (base 100):
-- 23, 33, 50, 56, 58 => 20%..60% do base do tier; "Any Creature" = 1000 = 10x.
-- Deliveries: faixa POR ITEM, da pagina Delivery Task do wiki (o "145" deles
-- e' Necromantic Rust 100-200) — ver taskboard_delivery_pool.lua (gerado).
local WEEKLY_KILL_MIN_FACTOR = 0.20
local WEEKLY_KILL_MAX_FACTOR = 0.60
local WEEKLY_ANY_FACTOR = 10 -- task "Any Creature" pede 10x o base do tier
-- multiplicador por tasks completas na semana (aplicado no acerto de segunda)
local function weeklyMultiplier(completed)
	if completed >= 16 then
		return 8
	elseif completed >= 12 then
		return 5
	elseif completed >= 8 then
		return 3
	elseif completed >= 4 then
		return 2
	end
	return 1
end

-- Pool de delivery: resolvido do TASKBOARD_DELIVERY_POOL (gerado do wiki por
-- tools/taskboard_delivery_pool.py) na primeira necessidade — ItemType() por
-- nome, descartando o que nao existe no items.xml (itens 15.30+ etc).
local DELIVERY_POOL = nil
local function ensureDeliveryPool()
	if DELIVERY_POOL then
		return DELIVERY_POOL
	end
	DELIVERY_POOL = {}
	for _, entry in ipairs(TASKBOARD_DELIVERY_POOL or {}) do
		local iType = ItemType(entry.name)
		if iType and iType:getId() > 0 and iType:isPickupable() then
			DELIVERY_POOL[#DELIVERY_POOL + 1] = { item = iType:getId(), name = entry.name, min = entry.min, max = entry.max }
		end
	end
	if #DELIVERY_POOL == 0 then
		logger.error("[taskboard] pool de delivery vazio (taskboard_delivery_pool.lua ausente?)")
		DELIVERY_POOL = { { item = 5897, name = "Wolf Paw", min = 25, max = 50 } }
	end
	logger.info(string.format("[taskboard] pool de delivery: %d itens do wiki resolvidos", #DELIVERY_POOL))
	return DELIVERY_POOL
end

-- Hunting Task Shop — catalogo IDENTICO ao RubinOT (fotos 2026-08-27 do
-- client deles + ids do task_board_shop.lua do crystalserver, que implementa
-- a mesma loja com os mesmos precos). cat: mount|outfit|decoration|boost
-- (controla a bandeirinha do card). Preco em HTP.
local TROPHY_DESC = "A trophy from Walter Jaeger, commemorating your mastery in the wilds."
local DOLL_DESC = "A doll for skilled hunters, honouring your proven prowess in battle."
local PET_DESC = "A pet for decorative purposes."
local SHOP_OFFERS = {
	-- outfits (base 100k, addons 35k)
	{ id = "outfit_feral_trapper", cat = "outfit", name = "Feral Trapper (Base Outfit)", price = 100000, lookMale = 1907, lookFemale = 1906, desc = "The newest fashion from Walter Jaeger." },
	{ id = "outfit_feral_trapper_addon1", cat = "outfit", name = "Feral Trapper (Addon 1)", price = 35000, lookMale = 1907, lookFemale = 1906, addon = 1, requires = "outfit_feral_trapper", desc = "Spice up your outfit for long hunts." },
	{ id = "outfit_feral_trapper_addon2", cat = "outfit", name = "Feral Trapper (Addon 2)", price = 35000, lookMale = 1907, lookFemale = 1906, addon = 2, requires = "outfit_feral_trapper", desc = "Spice up your outfit for long hunts." },
	{ id = "outfit_falconer", cat = "outfit", name = "Falconer (Base Outfit)", price = 100000, lookMale = 1282, lookFemale = 1283, desc = "Show off your hunting skills wearing this fashionable outfit." },
	{ id = "outfit_falconer_addon1", cat = "outfit", name = "Falconer (Addon 1)", price = 35000, lookMale = 1282, lookFemale = 1283, addon = 1, requires = "outfit_falconer", desc = "Bear-ed running around without a helmet." },
	{ id = "outfit_falconer_addon2", cat = "outfit", name = "Falconer (Addon 2)", price = 35000, lookMale = 1282, lookFemale = 1283, addon = 2, requires = "outfit_falconer", desc = "Add flair to your falconry gear with this stylish enhancement." },
	-- montarias (145k)
	{ id = "mount_tidal_predator", cat = "mount", name = "Tidal Seawater Predator (Mount)", price = 145000, mountId = 251, clientId = 1908, desc = "Swim through a sea of prey." },
	{ id = "mount_ashen_predator", cat = "mount", name = "Ashen Coast Predator (Mount)", price = 145000, mountId = 252, clientId = 1909, desc = "Swim through a sea of prey." },
	{ id = "mount_crimson_predator", cat = "mount", name = "Crimson Bay Predator (Mount)", price = 145000, mountId = 253, clientId = 1910, desc = "Swim through a sea of prey." },
	{ id = "mount_antelope", cat = "mount", name = "Antelope (Mount)", price = 145000, mountId = 163, clientId = 1281, desc = "A true hunter's loyal companion." },
	-- pets/trofeus/dolls/cama (Store inbox)
	{ id = "deco_falcon_pet", cat = "decoration", name = "Falcon Pet", price = 135000, itemId = 36753, repeatable = true, desc = PET_DESC },
	{ id = "deco_cerberus_puppy", cat = "decoration", name = "Cerberus Champion Puppy", price = 75000, itemId = 31465, repeatable = true, desc = PET_DESC },
	{ id = "deco_hellflayer_trophy", cat = "decoration", name = "Hellflayer Trophy", price = 80000, itemId = 32753, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_gold_hunter_trophy", cat = "decoration", name = "Gold Hunter Trophy", price = 80000, itemId = 32756, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_brachiodemon_trophy", cat = "decoration", name = "Brachiodemon Trophy", price = 80000, itemId = 36748, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_many_faces_trophy", cat = "decoration", name = "Many Faces Trophy", price = 50000, itemId = 36749, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_sea_serpent_trophy", cat = "decoration", name = "Sea Serpent Trophy", price = 15000, itemId = 32752, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_silver_hunter_trophy", cat = "decoration", name = "Silver Hunter Trophy", price = 15000, itemId = 32755, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_bronze_hunter_trophy", cat = "decoration", name = "Bronze Hunter Trophy", price = 3000, itemId = 32754, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_gozzler_trophy", cat = "decoration", name = "Gozzler Trophy", price = 3000, itemId = 32751, repeatable = true, desc = TROPHY_DESC },
	{ id = "deco_demon_doll", cat = "decoration", name = "Demon Doll", price = 37500, itemId = 32918, repeatable = true, desc = DOLL_DESC },
	{ id = "deco_vexclaw_doll", cat = "decoration", name = "Vexclaw Doll", price = 37500, itemId = 32943, repeatable = true, desc = DOLL_DESC },
	{ id = "deco_bone_bed", cat = "decoration", name = "Bone Bed", price = 35000, itemId = 32795, itemId2 = 32796, repeatable = true, desc = "A bed carved from the bones of your fallen foes." },
	-- Bonus Promotion Points: custo CRESCENTE (TibiaWiki) — o n-esimo ponto
	-- custa promoPrice(n) = 100 + 50*n*(n-1); price aqui e' so o do 1o.
	{ id = "promo_bonus", cat = "boost", name = "Bonus Promotion Points", price = 100, promoPoints = 1, repeatable = true, maxBuy = 50, desc = "Earn up to 50 Promotion Points to spend in your Wheel of Destiny." },
}

-- preco do n-esimo Bonus Promotion Point (wiki: 100, 200, 400, 700, ...,
-- 122.600 no 50o; acumulado 2.087.500)
local function promoPrice(n)
	return 100 + 50 * n * (n - 1)
end

-- ============================================================================
-- JSON (so encode; o client manda comandos em pipe)
-- ============================================================================

local function jsonEncode(v)
	local t = type(v)
	if t == "nil" then
		return "null"
	elseif t == "boolean" then
		return v and "true" or "false"
	elseif t == "number" then
		if v % 1 == 0 then
			return string.format("%d", v)
		end
		return string.format("%.4f", v)
	elseif t == "string" then
		return '"' .. v:gsub('[%z\1-\31\\"]', function(c)
			if c == '"' then
				return '\\"'
			elseif c == "\\" then
				return "\\\\"
			end
			return string.format("\\u%04x", c:byte())
		end) .. '"'
	elseif t == "table" then
		-- array se tiver [1] ou for vazia com marcador __array
		local isArray = rawget(v, 1) ~= nil or (next(v) == nil and rawget(getmetatable(v) or {}, "__array"))
		if rawget(v, 1) ~= nil then
			local parts = {}
			for i = 1, #v do
				parts[#parts + 1] = jsonEncode(v[i])
			end
			return "[" .. table.concat(parts, ",") .. "]"
		elseif next(v) == nil then
			return isArray and "[]" or "[]" -- tabela vazia: lista vazia serve pros dois lados
		else
			local parts = {}
			for k, val in pairs(v) do
				parts[#parts + 1] = jsonEncode(tostring(k)) .. ":" .. jsonEncode(val)
			end
			return "{" .. table.concat(parts, ",") .. "}"
		end
	end
	return "null"
end

-- ============================================================================
-- Helpers
-- ============================================================================

local function kvScope(player)
	return player:kv():scoped("taskboard")
end

local function weekId()
	return os.date("%G-%V") -- ano-semana ISO (semana comeca na segunda)
end

local function dayId()
	return os.date("%Y-%m-%d")
end

local function daysRemainingInWeek()
	-- dias ate a proxima segunda (1..7); wday: 1=domingo
	local wday = tonumber(os.date("%w")) -- 0=domingo
	local daysLeft = (8 - wday) % 7
	if daysLeft == 0 then
		daysLeft = 7
	end
	return daysLeft
end

local function monsterLook(name)
	local mType = MonsterType(name)
	if not mType then
		return 0
	end
	local outfit = mType:outfit()
	return outfit and (outfit.lookType or 0) or 0, outfit
end

-- looktype sozinho nao carrega cor: monstro montado sobre template de outfit
-- (Lizard Magician = lookType 1928 + head/body/legs/feet) nasce CINZA no
-- preview do client. Vai junto como "h.b.l.f" -- ponto, porque a virgula
-- separa as entradas do "pool|".
local function monsterColors(name)
	local _, outfit = monsterLook(name)
	if not outfit then
		return nil
	end
	local h, b, l, f = outfit.lookHead or 0, outfit.lookBody or 0, outfit.lookLegs or 0, outfit.lookFeet or 0
	if h == 0 and b == 0 and l == 0 and f == 0 then
		return nil
	end
	return string.format("%d.%d.%d.%d", h, b, l, f)
end

-- monta os pools do bestiario na primeira necessidade (e o "pool|" do client)
local function ensurePools()
	if POOLS then
		return POOLS
	end
	POOLS = { beginner = {}, adept = {}, expert = {}, master = {} }
	local parts = {}
	-- ATENCAO: Game.getBestiaryList empurra a tabela-resultado ANTES de checar
	-- lua_gettop — com 2 argumentos cai no ramo de busca por nome e volta vazio.
	-- Chamar com no maximo 1 argumento; o retorno pode ser raceId ou nome,
	-- e o construtor MonsterType aceita os dois.
	for _, entry in ipairs(Game.getBestiaryList(true)) do
		local mType = MonsterType(entry)
		if mType then
			local name = mType:name()
			local stars = mType:BestiaryStars() or 0
			local occ = mType:BestiaryOccurrence() or 0
			local used = false
			for diff, rule in pairs(POOL_RULES) do
				if stars >= rule.stars[1] and stars <= rule.stars[2] and occ <= rule.maxOcc then
					table.insert(POOLS[diff], name)
					used = true
				end
			end
			if used then
				parts[#parts + 1] = string.format("%s:%d:%s", name, monsterLook(name), monsterColors(name) or "")
			end
		end
	end
	table.sort(parts)
	poolMessage = "pool|" .. table.concat(parts, ",")
	logger.info(string.format("[taskboard] pools do bestiario: beginner=%d adept=%d expert=%d master=%d",
		#POOLS.beginner, #POOLS.adept, #POOLS.expert, #POOLS.master))
	return POOLS
end

local function getBalances(player)
	local kv = kvScope(player)
	return {
		htp = kv:get("htp") or 0,
		bp = kv:get("bounty-points") or 0,
		ss = kv:get("soulseals") or 0,
		rt = kv:get("reroll-tokens") or 0,
	}
end

local function addBalance(player, key, amount)
	local kv = kvScope(player)
	kv:set(key, math.max(0, (kv:get(key) or 0) + amount))
end

-- cache em memoria: guid -> nome (lower) da criatura da bounty ativa (pro hook de combate)
local activeBountyCache = {}
-- dedupe do onKill (lastHit e mostDamage podem ser o mesmo player)
local lastKillId = {}

-- ============================================================================
-- Bounty
-- ============================================================================

local function playerDifficulty(player, wanted)
	local cfg = DIFF_CONFIG[wanted]
	if not cfg or player:getLevel() < cfg.level then
		return "beginner"
	end
	return wanted
end

-- prefs: linhas 1..5, cada uma com um slot preferred e um avoided; a linha
-- inteira destrava junto (igual oficial)
local function getPrefs(player)
	local kv = kvScope(player)
	local prefs = kv:get("prefs")
	if not prefs then
		prefs = { preferred = { "", "", "", "", "" }, unwanted = { "", "", "", "", "" }, unlocked = 1 }
		kv:set("prefs", prefs)
	end
	return prefs
end

-- exclude: criaturas ja sorteadas na mesma mesa (as 3 ofertas nao repetem)
local function rollBountyOffer(player, difficulty, exclude)
	local pool = ensurePools()[difficulty]
	local cfg = DIFF_CONFIG[difficulty]
	local prefs = getPrefs(player)

	local unwanted, preferred = {}, {}
	for i = 1, PREF_SLOTS do
		if prefs.unwanted[i] and prefs.unwanted[i] ~= "" then
			unwanted[prefs.unwanted[i]:lower()] = true
		end
		if prefs.preferred[i] and prefs.preferred[i] ~= "" then
			preferred[prefs.preferred[i]:lower()] = true
		end
	end

	-- monta a lista ponderada (preferred x5, unwanted e repetidos fora)
	local weighted = {}
	for _, name in ipairs(pool) do
		if not unwanted[name:lower()] and not (exclude and exclude[name:lower()]) then
			local weight = preferred[name:lower()] and PREFERRED_WEIGHT or 1
			for _ = 1, weight do
				weighted[#weighted + 1] = name
			end
		end
	end
	if #weighted == 0 then
		weighted = pool -- tudo excluido: ignora as listas
	end
	if #weighted == 0 then
		-- bestiario indisponivel: nao deixa o roll estourar
		logger.error("[taskboard] pool de bounty vazio para " .. difficulty)
		weighted = { "Troll" }
	end

	local name = weighted[math.random(#weighted)]
	local tier = "normal"
	local roll = math.random(100)
	if roll <= GOLD_CHANCE then
		tier = "gold"
	elseif roll <= GOLD_CHANCE + SILVER_CHANCE then
		tier = "silver"
	end

	local look = monsterLook(name)
	local mult = TIER_MULT[tier]
	local need = math.random(cfg.killMin, cfg.killMax)
	return {
		name = name,
		look = look,
		need = need,
		done = 0,
		tier = tier,
		xp = math.floor(need * cfg.xpPerKill * mult.xp),
		pts = cfg.points * mult.points,
		tokens = 1,
	}
end

local function rollBountyOffers(player)
	local kv = kvScope(player)
	local difficulty = playerDifficulty(player, kv:get("bounty-difficulty") or "beginner")
	local offers = {}
	local seen = {}
	for i = 1, 3 do
		offers[i] = rollBountyOffer(player, difficulty, seen)
		seen[offers[i].name:lower()] = true
	end
	local bounty = { offers = offers, active = 0, rolledFor = difficulty }
	kv:set("bounty", bounty)
	activeBountyCache[player:getGuid()] = nil
	return bounty
end

local function getBounty(player)
	local kv = kvScope(player)
	local bounty = kv:get("bounty")
	if not bounty or not bounty.offers or #bounty.offers == 0 then
		bounty = rollBountyOffers(player)
	end
	return bounty
end

local function saveBounty(player, bounty)
	kvScope(player):set("bounty", bounty)
	local guid = player:getGuid()
	if bounty.active and bounty.active > 0 then
		activeBountyCache[guid] = bounty.offers[bounty.active].name:lower()
	else
		activeBountyCache[guid] = nil
	end
end

-- ============================================================================
-- Talisman
-- ============================================================================

local function getTalisman(player)
	local kv = kvScope(player)
	local tal = kv:get("talisman")
	if not tal then
		tal = {}
	end
	-- nivel 1 e' de graca (RubinOT): tal de char novo — e kv antigo com 0 —
	-- normaliza para 1, ja com efeito em combate
	local changed = false
	for _, track in ipairs(TALISMAN_TRACKS) do
		if (tal[track] or 0) < 1 then
			tal[track] = 1
			changed = true
		end
	end
	if changed then
		kv:set("talisman", tal)
	end
	return tal
end

-- nivel minimo e' 1 (de graca; getTalisman normaliza o kv) — guarda extra aqui
local function talismanPct(track, level)
	local lvl = math.max(1, level or 0)
	return TALISMAN[track].base + TALISMAN[track].step * (lvl - 1)
end

-- ============================================================================
-- Weekly
-- ============================================================================

local function weeklySlots(player, taskType)
	local kv = kvScope(player)
	local unlocked = kv:get("exp-" .. taskType)
	return unlocked and WEEKLY_EXP_SLOTS or WEEKLY_BASE_SLOTS
end

-- XP das weekly: formula FECHADA do TibiaWiki (pagina Task Board) — 50% de
-- um level ate o 82, ROUND(1994.008*L) no meio (linear, NAO percentual) e
-- 4% de um level do 1000 em diante; kill tasks tem cap por tier, delivery
-- nao tem cap. WEEKLY_XP_SCALE escala a curva inteira: 1.4 => 70% de um
-- level ate o 82 (ajuste nosso pro OT; oficial = 1.0). Os caps por tier
-- NAO escalam de proposito — seguram o exagero em level alto.
local WEEKLY_XP_SCALE = 1.4
local function weeklyTaskXp(player, cap)
	local level = player:getLevel()
	local xp
	if level <= 82 then
		xp = 25 * level * level - 75 * level + 100
	elseif level < 1000 then
		xp = math.floor(1994.008 * level + 0.5)
	else
		xp = 2 * level * level - 6 * level + 8
	end
	xp = math.floor(xp * WEEKLY_XP_SCALE)
	if cap and cap > 0 then
		xp = math.min(xp, cap)
	end
	return math.max(1, xp)
end

-- XP VIVO de uma weekly task: o oficial paga proporcional ao level ATUAL, nao
-- ao level da hora do sorteio (task rolada no level 1 pagava 50 XP pra sempre).
-- O xp gravado no kv pelo roll fica so como historico.
local function weeklyTaskLiveXp(player, task, isKill)
	local cap = 0
	if isKill and task.tier and DIFF_CONFIG[task.tier] then
		cap = DIFF_CONFIG[task.tier].weeklyXpCap
	end
	return weeklyTaskXp(player, cap)
end


-- weekly tasks sao todas ativas desde o roll (igual oficial): matar/entregar
-- ja conta, e o XP entra sozinho quando a task completa.
-- exclude: nomes ja usados na grade (nao repete criatura na mesma semana)
local function rollWeeklyKillTask(player, difficulty, forceAny, exclude)
	local cfg = DIFF_CONFIG[difficulty]
	local need = math.random(math.floor(cfg.weeklyKills * WEEKLY_KILL_MIN_FACTOR),
		math.floor(cfg.weeklyKills * WEEKLY_KILL_MAX_FACTOR))
	local isAny = forceAny or math.random(100) <= 20 -- ~20% das tasks sao "Any Creature"
	if isAny and not (exclude and exclude.any) then
		return { name = "any", look = 0, need = cfg.weeklyKills * WEEKLY_ANY_FACTOR, done = 0, tier = difficulty, claimed = false, xp = weeklyTaskXp(player, cfg.weeklyXpCap), htp = cfg.weeklyHtp }
	end
	local fullPool = ensurePools()[difficulty]
	local pool = {}
	for _, entry in ipairs(fullPool) do
		if not (exclude and exclude[entry:lower()]) then
			pool[#pool + 1] = entry
		end
	end
	if #pool == 0 then
		pool = fullPool
	end
	if #pool == 0 then
		-- bestiario indisponivel: cai numa task "Any Creature" em vez de estourar
		logger.error("[taskboard] pool weekly vazio para " .. difficulty)
		return { name = "any", look = 0, need = cfg.weeklyKills * WEEKLY_ANY_FACTOR, done = 0, tier = difficulty, claimed = false, xp = weeklyTaskXp(player, cfg.weeklyXpCap), htp = cfg.weeklyHtp }
	end
	local name = pool[math.random(#pool)]
	return { name = name, look = monsterLook(name), need = need, done = 0, tier = difficulty, claimed = false, xp = weeklyTaskXp(player, cfg.weeklyXpCap), htp = cfg.weeklyHtp }
end

local function weeklySeen(weekly)
	local seen = {}
	for _, task in ipairs(weekly.kills or {}) do
		if task.name == "any" then
			seen.any = true
		else
			seen[task.name:lower()] = true
		end
	end
	return seen
end

local function rollWeeklyDeliveryTask(player)
	local pool = ensureDeliveryPool()
	local pick = pool[math.random(#pool)]
	return { item = pick.item, itemName = pick.name, need = math.random(pick.min, pick.max), done = 0, claimed = false, xp = weeklyTaskXp(player, 0), htp = DELIVERY_HTP }
end

local function computeWeekPoints(weekly)
	-- soma dos pontos-base das tasks completas + contagens por tipo
	local killPts, delivPts = 0, 0
	local killsDone, delivDone = 0, 0
	for _, task in ipairs(weekly.kills or {}) do
		if task.claimed then
			killsDone = killsDone + 1
			killPts = killPts + task.htp
		end
	end
	for _, task in ipairs(weekly.deliveries or {}) do
		if task.claimed then
			delivDone = delivDone + 1
			delivPts = delivPts + task.htp
		end
	end
	return killsDone + delivDone, killPts + delivPts, killPts, delivPts, killsDone, delivDone
end

local function settleWeek(player, weekly)
	-- credita HTP e soulseals da semana que fechou e guarda o resultado
	-- (mostrado no overlay de escolha de dificuldade da semana nova)
	local completed, base, _, _, killsDone, delivDone = computeWeekPoints(weekly)
	local mult = weeklyMultiplier(completed)
	local htp = base * mult
	if completed > 0 then
		addBalance(player, "htp", htp)
		addBalance(player, "soulseals", completed)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
			"Weekly Tasks settled: you earned %d Hunting Task Points (x%d multiplier) and %d Soulseal%s.",
			htp, mult, completed, completed > 1 and "s" or ""))
	end
	local kv = kvScope(player)
	kv:set("weekly-results", { kills = killsDone, deliveries = delivDone, htp = htp, ss = completed,
		kt = #(weekly.kills or {}), dt = #(weekly.deliveries or {}) })
	kv:set("weekly-choice-pending", true)
end

local function rollWeek(player)
	local kv = kvScope(player)
	local choice = playerDifficulty(player, kv:get("weekly-choice") or "beginner")
	local kills, deliveries = {}, {}
	local seen = {}
	for i = 1, weeklySlots(player, "kill") do
		kills[i] = rollWeeklyKillTask(player, choice, false, seen)
		if kills[i].name == "any" then
			seen.any = true
		else
			seen[kills[i].name:lower()] = true
		end
	end
	for i = 1, weeklySlots(player, "delivery") do
		deliveries[i] = rollWeeklyDeliveryTask(player)
	end
	local weekly = { week = weekId(), kills = kills, deliveries = deliveries }
	kv:set("weekly", weekly)
	return weekly
end

local function getWeekly(player)
	local kv = kvScope(player)
	local weekly = kv:get("weekly")
	if not weekly or weekly.week ~= weekId() then
		if weekly and weekly.week then
			settleWeek(player, weekly) -- semana virou: acerta a anterior
		else
			-- primeira vez no board: a escolha de dificuldade abre pendente,
			-- SEM resultados (o client esconde as linhas — showResults=false,
			-- como no RubinOT/oficial)
			kv:set("weekly-choice-pending", true)
		end
		weekly = rollWeek(player)
	end
	return weekly
end

local function saveWeekly(player, weekly)
	kvScope(player):set("weekly", weekly)
end

-- ============================================================================
-- Snapshot
-- ============================================================================

local function buildShopSnapshot(player)
	local kv = kvScope(player)
	local purchases = kv:get("shop") or {}
	local offers = {}
	local promoTotal = 0
	for _, offer in ipairs(SHOP_OFFERS) do
		if offer.promoPoints then
			promoTotal = promoTotal + offer.promoPoints * (purchases[offer.id] or 0)
		end
	end
	for _, offer in ipairs(SHOP_OFFERS) do
		local bought = purchases[offer.id] or 0
		local owned = false
		local locked = nil
		if offer.mountId then
			owned = player:hasMount(offer.mountId)
		elseif offer.addon then
			local addonBit = offer.addon == 1 and 1 or 2
			owned = player:hasOutfit(offer.lookMale, addonBit) or player:hasOutfit(offer.lookFemale, addonBit)
			if (purchases[offer.requires] or 0) == 0 and not player:hasOutfit(offer.lookMale, 0) and not player:hasOutfit(offer.lookFemale, 0) then
				locked = "Requires the base outfit."
			end
		elseif offer.lookMale then
			owned = player:hasOutfit(offer.lookMale, 0) or player:hasOutfit(offer.lookFemale, 0)
		elseif offer.promoPoints then
			owned = bought >= (offer.maxBuy or 1)
		end
		offers[#offers + 1] = {
			id = offer.id,
			cat = offer.cat,
			name = offer.name,
			desc = offer.desc or "",
			price = offer.promoPoints and promoPrice(bought + 1) or offer.price,
			itemId = offer.itemId or 0,
			itemId2 = offer.itemId2 or 0,
			clientId = offer.clientId or 0,
			look = (player:getSex() == PLAYERSEX_FEMALE and offer.lookFemale or offer.lookMale) or 0,
			addon = offer.addon or 0,
			bought = bought,
			owned = owned,
			repeatable = offer.repeatable or false,
			promo = offer.promoPoints or 0,
			locked = locked,
		}
	end
	return offers, promoTotal
end

local function buildSnapshot(player)
	local kv = kvScope(player)
	local bounty = getBounty(player)
	local weekly = getWeekly(player)
	local tal = getTalisman(player)
	local prefs = getPrefs(player)
	local completed, base, killPts, delivPts, killsDone, delivDone = computeWeekPoints(weekly)
	local shop, promoTotal = buildShopSnapshot(player)

	local talOut = {}
	for _, track in ipairs(TALISMAN_TRACKS) do
		local level = tal[track] or 0
		talOut[track] = {
			lvl = level,
			pct = talismanPct(track, level),
			nextPct = level < TALISMAN_MAX_LEVEL and talismanPct(track, level + 1) or 0,
			cost = level < TALISMAN_MAX_LEVEL and TALISMAN_UPGRADE_COST or 0,
		}
	end

	-- as ofertas ficam no kv desde o roll (sem cor): a cor entra na copia
	local offersOut = {}
	for i, offer in ipairs(bounty.offers or {}) do
		local out = {}
		for k, v in pairs(offer) do
			out[k] = v
		end
		out.colors = monsterColors(offer.name)
		offersOut[i] = out
	end

	local diffOut = {}
	for _, d in ipairs(DIFFICULTIES) do
		diffOut[#diffOut + 1] = { id = d, level = DIFF_CONFIG[d].level, ok = player:getLevel() >= DIFF_CONFIG[d].level }
	end

	-- kills com XP recalculado no level atual (o valor do roll envelhece)
	local killsOut = {}
	for i, task in ipairs(weekly.kills or {}) do
		killsOut[i] = {
			name = task.name,
			look = task.look,
			colors = task.name ~= "any" and monsterColors(task.name) or nil,
			need = task.need,
			done = task.done or 0,
			tier = task.tier,
			claimed = task.claimed or false,
			xp = weeklyTaskLiveXp(player, task, true),
			htp = task.htp,
		}
	end

	-- quantos itens de cada delivery o jogador carrega agora (mochila + stash)
	local deliveriesOut = {}
	for i, task in ipairs(weekly.deliveries or {}) do
		deliveriesOut[i] = {
			item = task.item,
			itemName = task.itemName,
			need = task.need,
			done = task.done or 0,
			claimed = task.claimed or false,
			xp = weeklyTaskLiveXp(player, task, false),
			htp = task.htp,
			avail = player:getItemCount(task.item) + (player:getStashItemCount(task.item) or 0),
		}
	end

	local snapshot = {
		bal = getBalances(player),
		daily = (kv:get("daily-claim") or "") == dayId(),
		diffs = diffOut,
		bounty = {
			difficulty = kv:get("bounty-difficulty") or "beginner",
			rolledFor = bounty.rolledFor or "beginner",
			active = bounty.active or 0,
			offers = offersOut,
		},
		prefs = {
			preferred = prefs.preferred,
			unwanted = prefs.unwanted,
			unlocked = prefs.unlocked or 1,
			costs = PREF_UNLOCK_COSTS,
			clearCost = PREF_CLEAR_COST,
		},
		talisman = talOut,
		weekly = {
			days = daysRemainingInWeek(),
			choice = kv:get("weekly-choice") or "beginner",
			choicePending = kv:get("weekly-choice-pending") or false,
			results = kv:get("weekly-results"),
			completed = completed,
			killsDone = killsDone,
			delivDone = delivDone,
			mult = weeklyMultiplier(completed),
			killPts = killPts,
			delivPts = delivPts,
			pendingHtp = base * weeklyMultiplier(completed),
			kills = killsOut,
			deliveries = deliveriesOut,
			killsExp = kv:get("exp-kill") or false,
			deliveryExp = kv:get("exp-delivery") or false,
			expCost = WEEKLY_EXPANSION_COST,
			thresholds = { 4, 8, 12, 16 },
			factors = { 1, 2, 3, 5, 8 },
		},
		shop = shop,
		promoTotal = promoTotal,
	}
	return snapshot
end

local function sendRaw(player, str)
	local msg = NetworkMessage()
	msg:addByte(0x32) -- GameServerExtendedOpcode
	msg:addByte(OPCODE)
	msg:addString(str, "taskboard - payload")
	msg:sendToPlayer(player)
	msg:delete()
end

local function sendSnapshot(player)
	sendRaw(player, "json|" .. jsonEncode(buildSnapshot(player)))
end

local function sendProgress(player, bounty, weekly)
	local bountyDone = 0
	if bounty.active and bounty.active > 0 then
		bountyDone = bounty.offers[bounty.active].done or 0
	end
	local parts = {}
	for i, task in ipairs(weekly.kills or {}) do
		parts[#parts + 1] = string.format("%d:%d", i, task.done or 0)
	end
	sendRaw(player, string.format("prog|%d|%s", bountyDone, table.concat(parts, ",")))
end

-- ============================================================================
-- Acoes
-- ============================================================================

local function actionDaily(player)
	local kv = kvScope(player)
	if (kv:get("daily-claim") or "") == dayId() then
		player:sendTextMessage(MESSAGE_FAILURE, "Already claimed today.")
		return
	end
	local tokens = kv:get("reroll-tokens") or 0
	if tokens >= MAX_REROLL_TOKENS then
		player:sendTextMessage(MESSAGE_FAILURE, "You can store up to " .. MAX_REROLL_TOKENS .. " Reroll Tokens at a time.")
		return
	end
	kv:set("daily-claim", dayId())
	kv:set("reroll-tokens", tokens + 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You claimed your daily Reroll Token.")
end

local function actionBountyDifficulty(player, difficulty)
	if not DIFF_CONFIG[difficulty] then
		return
	end
	if player:getLevel() < DIFF_CONFIG[difficulty].level then
		player:sendTextMessage(MESSAGE_FAILURE, string.format("Requires level %d.", DIFF_CONFIG[difficulty].level))
		return
	end
	kvScope(player):set("bounty-difficulty", difficulty)
	-- vale a partir do proximo roll (igual ao oficial)
end

local function actionBountySelect(player, index)
	local bounty = getBounty(player)
	if bounty.active and bounty.active > 0 then
		player:sendTextMessage(MESSAGE_FAILURE, "You already have an active Bounty Task.")
		return
	end
	if not bounty.offers[index] then
		return
	end
	bounty.active = index
	saveBounty(player, bounty)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Bounty Task started: defeat %d %s.", bounty.offers[index].need, bounty.offers[index].name .. "s"))
end

local function actionBountyClaim(player)
	local bounty = getBounty(player)
	local task = bounty.active and bounty.active > 0 and bounty.offers[bounty.active]
	if not task then
		player:sendTextMessage(MESSAGE_FAILURE, "No active Bounty Task.")
		return
	end
	if (task.done or 0) < task.need then
		player:sendTextMessage(MESSAGE_FAILURE, "This Bounty Task is not finished yet.")
		return
	end
	player:addExperience(task.xp, true)
	addBalance(player, "bounty-points", task.pts)
	local tokens = task.tokens or 1
	local kv = kvScope(player)
	kv:set("reroll-tokens", math.min(MAX_REROLL_TOKENS, (kv:get("reroll-tokens") or 0) + tokens))
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"Bounty Task complete! You earned %d experience and %d Bounty Points%s.",
		task.xp, task.pts, tokens > 0 and string.format(" and %d Reroll Token%s", tokens, tokens > 1 and "s" or "") or ""))
	rollBountyOffers(player)
end

local function actionBountyReroll(player)
	local kv = kvScope(player)
	local tokens = kv:get("reroll-tokens") or 0
	if tokens < 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "You do not have any Reroll Tokens.")
		return
	end
	kv:set("reroll-tokens", tokens - 1)
	rollBountyOffers(player)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your Bounty Tasks have been rerolled.")
end

local function actionPrefAssign(player, list, slot, creature)
	local prefs = getPrefs(player)
	local slots = list == "preferred" and prefs.preferred or prefs.unwanted
	if slot < 1 or slot > (prefs.unlocked or 1) then
		return
	end
	-- valida a criatura contra os pools
	local valid = false
	for _, diff in ipairs(DIFFICULTIES) do
		for _, name in ipairs(POOLS[diff]) do
			if name:lower() == creature:lower() then
				valid, creature = true, name
				break
			end
		end
	end
	if not valid then
		return
	end
	-- nao deixa a mesma criatura nas duas listas / dois slots
	for i = 1, PREF_SLOTS do
		if prefs.preferred[i] == creature then
			prefs.preferred[i] = ""
		end
		if prefs.unwanted[i] == creature then
			prefs.unwanted[i] = ""
		end
	end
	slots[slot] = creature
	kvScope(player):set("prefs", prefs)
end

local function actionPrefClear(player, list, slot)
	local prefs = getPrefs(player)
	local slots = list == "preferred" and prefs.preferred or prefs.unwanted
	if not slots[slot] or slots[slot] == "" then
		return
	end
	local kv = kvScope(player)
	local bp = kv:get("bounty-points") or 0
	if bp < PREF_CLEAR_COST then
		player:sendTextMessage(MESSAGE_FAILURE, "Not enough Bounty Points.")
		return
	end
	kv:set("bounty-points", bp - PREF_CLEAR_COST)
	slots[slot] = ""
	kv:set("prefs", prefs)
end

local function actionPrefUnlock(player)
	local prefs = getPrefs(player)
	local current = prefs.unlocked or 1
	if current >= PREF_SLOTS then
		return
	end
	local cost = PREF_UNLOCK_COSTS[current + 1]
	local kv = kvScope(player)
	local bp = kv:get("bounty-points") or 0
	if bp < cost then
		player:sendTextMessage(MESSAGE_FAILURE, "Not enough Bounty Points.")
		return
	end
	kv:set("bounty-points", bp - cost)
	prefs.unlocked = current + 1
	kv:set("prefs", prefs)
end

local function actionTalismanUpgrade(player, track)
	if not TALISMAN[track] then
		return
	end
	local tal = getTalisman(player)
	local level = tal[track] or 0
	if level >= TALISMAN_MAX_LEVEL then
		player:sendTextMessage(MESSAGE_FAILURE, "This bonus is already at its maximum.")
		return
	end
	local cost = TALISMAN_UPGRADE_COST
	local kv = kvScope(player)
	local bp = kv:get("bounty-points") or 0
	if bp < cost then
		player:sendTextMessage(MESSAGE_FAILURE, "Not enough Bounty Points.")
		return
	end
	kv:set("bounty-points", bp - cost)
	tal[track] = level + 1
	kv:set("talisman", tal)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"Bounty Talisman upgraded: %s is now %.1f%%.", TALISMAN[track].label, talismanPct(track, level + 1)))
end

-- completa uma weekly task: XP na hora; HTP/soulseal ficam pro acerto semanal
local function completeWeeklyTask(player, task, what)
	task.claimed = true
	local xp = weeklyTaskLiveXp(player, task, what == "Kill")
	player:addExperience(xp, true)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"Weekly %s Task complete! You earned %s experience. %d Hunting Task Points and 1 Soulseal will be settled at the weekly reset.",
		what, tostring(xp), task.htp))
end

local function actionWeeklyChoice(player, difficulty)
	if not DIFF_CONFIG[difficulty] then
		return
	end
	if player:getLevel() < DIFF_CONFIG[difficulty].level then
		player:sendTextMessage(MESSAGE_FAILURE, string.format("Requires level %d.", DIFF_CONFIG[difficulty].level))
		return
	end
	local kv = kvScope(player)
	kv:set("weekly-choice", difficulty)
	kv:set("weekly-choice-pending", false)
	-- re-rola as kill tasks sem progresso nessa dificuldade (sem repetir)
	local weekly = getWeekly(player)
	for i, task in ipairs(weekly.kills) do
		if not task.claimed and (task.done or 0) == 0 then
			weekly.kills[i] = { name = "__placeholder" }
		end
	end
	local seen = weeklySeen(weekly)
	for i, task in ipairs(weekly.kills) do
		if task.name == "__placeholder" then
			weekly.kills[i] = rollWeeklyKillTask(player, difficulty, false, seen)
			if weekly.kills[i].name == "any" then
				seen.any = true
			else
				seen[weekly.kills[i].name:lower()] = true
			end
		end
	end
	saveWeekly(player, weekly)
end

local function actionDeliver(player, index)
	local weekly = getWeekly(player)
	local task = weekly.deliveries[index]
	if not task or task.claimed then
		return
	end
	local missing = task.need - (task.done or 0)
	if missing <= 0 then
		return
	end
	-- oficial (TibiaWiki BR): itens do Stash valem sem precisar sacar. Consome
	-- primeiro o que esta na mochila, depois completa do stash.
	local carried = player:getItemCount(task.item)
	local stashed = player:getStashItemCount(task.item) or 0
	local toDeliver = math.min(missing, carried + stashed)
	if toDeliver <= 0 then
		player:sendTextMessage(MESSAGE_FAILURE, string.format("You are not carrying any %s.", task.itemName))
		return
	end
	local fromBag = math.min(toDeliver, carried)
	if fromBag > 0 and not player:removeItem(task.item, fromBag) then
		return
	end
	local fromStash = toDeliver - fromBag
	if fromStash > 0 and not player:removeStashItem(task.item, fromStash) then
		toDeliver = fromBag -- stash falhou: entrega so o que saiu da mochila
		if toDeliver <= 0 then
			return
		end
	end
	task.done = (task.done or 0) + toDeliver
	if task.done >= task.need then
		completeWeeklyTask(player, task, "Delivery")
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
			"You delivered %d %s (%d/%d).", toDeliver, task.itemName, task.done, task.need))
	end
	saveWeekly(player, weekly)
end

local function actionWeeklyUnlock(player, taskType)
	if taskType ~= "kill" and taskType ~= "delivery" then
		return
	end
	local kv = kvScope(player)
	if kv:get("exp-" .. taskType) then
		return
	end
	if not player:removeMoneyBank(WEEKLY_EXPANSION_COST) then
		player:sendTextMessage(MESSAGE_FAILURE, "You do not have enough gold in your bank account.")
		return
	end
	kv:set("exp-" .. taskType, true)
	-- estende a semana atual com os slots novos
	local weekly = getWeekly(player)
	local list = taskType == "kill" and weekly.kills or weekly.deliveries
	local choice = playerDifficulty(player, kv:get("weekly-choice") or "beginner")
	local seen = weeklySeen(weekly)
	for i = #list + 1, WEEKLY_EXP_SLOTS do
		if taskType == "kill" then
			list[i] = rollWeeklyKillTask(player, choice, false, seen)
			if list[i].name == "any" then
				seen.any = true
			else
				seen[list[i].name:lower()] = true
			end
		else
			list[i] = rollWeeklyDeliveryTask(player)
		end
	end
	saveWeekly(player, weekly)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"Weekly %s Tasks expanded permanently: you can now complete up to %d per week.", taskType == "kill" and "Kill" or "Delivery", WEEKLY_EXP_SLOTS))
end

local function actionBuy(player, offerId)
	local offer
	for _, o in ipairs(SHOP_OFFERS) do
		if o.id == offerId then
			offer = o
			break
		end
	end
	if not offer then
		return
	end

	local kv = kvScope(player)
	local purchases = kv:get("shop") or {}
	local bought = purchases[offer.id] or 0

	-- checks de posse/pre-requisito
	if offer.mountId and player:hasMount(offer.mountId) then
		player:sendTextMessage(MESSAGE_FAILURE, "You have already unlocked this mount.")
		return
	end
	local look = player:getSex() == PLAYERSEX_FEMALE and offer.lookFemale or offer.lookMale
	if offer.lookMale and not offer.addon and (player:hasOutfit(offer.lookMale, 0) or player:hasOutfit(offer.lookFemale, 0)) then
		player:sendTextMessage(MESSAGE_FAILURE, "You have already unlocked this outfit.")
		return
	end
	if offer.addon then
		if not player:hasOutfit(offer.lookMale, 0) and not player:hasOutfit(offer.lookFemale, 0) then
			player:sendTextMessage(MESSAGE_FAILURE, "You need to unlock this outfit first before purchasing it.")
			return
		end
		local addonBit = offer.addon == 1 and 1 or 2
		if player:hasOutfit(offer.lookMale, addonBit) or player:hasOutfit(offer.lookFemale, addonBit) then
			player:sendTextMessage(MESSAGE_FAILURE, "You have already purchased this item.")
			return
		end
	end
	if offer.promoPoints and bought >= (offer.maxBuy or 1) then
		player:sendTextMessage(MESSAGE_FAILURE, "You have already purchased this item.")
		return
	end

	local price = offer.promoPoints and promoPrice(bought + 1) or offer.price
	local htp = kv:get("htp") or 0
	if htp < price then
		player:sendTextMessage(MESSAGE_FAILURE, "You don't have enough Hunting Task Points.")
		return
	end

	-- entrega
	if offer.mountId then
		player:addMount(offer.mountId)
	elseif offer.lookMale and not offer.addon then
		player:addOutfit(offer.lookMale)
		player:addOutfit(offer.lookFemale)
	elseif offer.addon then
		player:addOutfitAddon(offer.lookMale, offer.addon)
		player:addOutfitAddon(offer.lookFemale, offer.addon)
	elseif offer.xpBoost then
		local current = player:getXpBoostTime() or 0
		player:setXpBoostPercent(50)
		player:setXpBoostTime(current + 3600)
	elseif offer.itemId then
		local inbox = player:getStoreInbox()
		local delivered = inbox and inbox:addItem(offer.itemId, 1, INDEX_WHEREEVER, FLAG_NOLIMIT)
		if not delivered then
			delivered = player:addItem(offer.itemId, 1)
		end
		if not delivered then
			player:sendTextMessage(MESSAGE_FAILURE, "Could not deliver the item. Free up some space and try again.")
			return
		end
		-- Bone Bed: a segunda metade (footboard) vai junto
		if offer.itemId2 then
			local delivered2 = inbox and inbox:addItem(offer.itemId2, 1, INDEX_WHEREEVER, FLAG_NOLIMIT)
			if not delivered2 then
				player:addItem(offer.itemId2, 1)
			end
		end
	end

	kv:set("htp", htp - price)
	purchases[offer.id] = bought + 1
	kv:set("shop", purchases)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You purchased %s for %d Hunting Task Points.", offer.name, price))
end

-- ============================================================================
-- Contagem de kills
-- ============================================================================

local function onMonsterKilled(player, monsterName, monsterId)
	local guid = player:getGuid()
	if lastKillId[guid] == monsterId then
		return -- lastHit e mostDamage no mesmo player: conta uma vez
	end
	lastKillId[guid] = monsterId

	local lowered = monsterName:lower()
	local changed = false

	local bounty = getBounty(player)
	if bounty.active and bounty.active > 0 then
		local task = bounty.offers[bounty.active]
		if task.name:lower() == lowered and (task.done or 0) < task.need then
			task.done = (task.done or 0) + 1
			changed = true
			saveBounty(player, bounty)
			if task.done == task.need then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Bounty Task complete! Open the Task Board to claim your reward.")
			end
			-- talisman: chance de bestiary em dobro no kill contado da bounty
			local tal = getTalisman(player)
			local bestiaryLevel = tal.bestiary or 0
			if bestiaryLevel > 0 and math.random(100) <= talismanPct("bestiary", bestiaryLevel) then
				player:addBestiaryKill(monsterName)
			end
		end
	end

	local weekly = getWeekly(player)
	local weeklyChanged = false
	for _, task in ipairs(weekly.kills or {}) do
		if not task.claimed and (task.done or 0) < task.need then
			if task.name == "any" or task.name:lower() == lowered then
				task.done = (task.done or 0) + 1
				weeklyChanged = true
				if task.done >= task.need then
					completeWeeklyTask(player, task, "Kill")
				end
			end
		end
	end
	if weeklyChanged then
		saveWeekly(player, weekly)
	end

	if changed or weeklyChanged then
		sendProgress(player, bounty, weekly)
	end
end

local taskBoardKill = CreatureEvent("TaskBoardKill")

function taskBoardKill.onKill(player, target)
	if not player:isPlayer() then
		return true
	end
	local monster = target and target:getMonster()
	if not monster or monster:getMaster() then
		return true
	end
	onMonsterKilled(player, monster:getName(), monster:getId())
	return true
end

taskBoardKill:register()

-- ============================================================================
-- Efeitos do Talisman (valem contra a criatura da Bounty Task ativa)
-- ============================================================================

local talismanCombat = EventCallback("TaskBoardTalismanCombat")

function talismanCombat.playerOnCombat(player, target, item, damage)
	if not target or not target:isMonster() then
		return
	end
	local activeName = activeBountyCache[player:getGuid()]
	if not activeName or target:getName():lower() ~= activeName then
		return
	end
	local tal = getTalisman(player)
	local dmgLevel = tal.damage or 0
	local leechLevel = tal.leech or 0
	if dmgLevel > 0 and damage.primary.value ~= 0 then
		damage.primary.value = math.floor(damage.primary.value * (1 + talismanPct("damage", dmgLevel) / 100))
		if damage.secondary.value ~= 0 then
			damage.secondary.value = math.floor(damage.secondary.value * (1 + talismanPct("damage", dmgLevel) / 100))
		end
	end
	if leechLevel > 0 then
		local total = math.abs(damage.primary.value) + math.abs(damage.secondary.value)
		local heal = math.floor(total * talismanPct("leech", leechLevel) / 100)
		if heal > 0 then
			player:addHealth(heal)
		end
	end
end

talismanCombat:register()

local talismanLoot = EventCallback("TaskBoardTalismanLoot")

function talismanLoot.monsterOnDropLoot(monster, corpse)
	local player = Player(corpse:getCorpseOwner())
	if not player or not player:canReceiveLoot() then
		return
	end
	local activeName = activeBountyCache[player:getGuid()]
	if not activeName or monster:getName():lower() ~= activeName then
		return
	end
	local tal = getTalisman(player)
	local lootLevel = tal.loot or 0
	if lootLevel <= 0 or math.random(100) > talismanPct("loot", lootLevel) then
		return
	end
	local mType = monster:getType()
	if not mType then
		return
	end
	corpse:addLoot(mType:generateLootRoll({ factor = 1.0, gut = false }, {}, player))
	local existingSuffix = corpse:getAttribute(ITEM_ATTRIBUTE_LOOTMESSAGE_SUFFIX) or ""
	corpse:setAttribute(ITEM_ATTRIBUTE_LOOTMESSAGE_SUFFIX, existingSuffix .. (string.len(existingSuffix) > 0 and ", " or "") .. "active bounty talisman")
end

talismanLoot:register()

-- ============================================================================
-- Opcode + login
-- ============================================================================

local taskBoardOpcode = CreatureEvent("TaskBoardOpcode")

function taskBoardOpcode.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= OPCODE then
		return true
	end

	if buffer == "get" then
		-- lista de criaturas (preferred list) vai numa mensagem propria:
		-- com o bestiario inteiro ela nao cabe no snapshot JSON
		ensurePools()
		sendRaw(player, poolMessage)
		-- getWeekly ja acerta semana virada
		sendSnapshot(player)
		return true
	elseif buffer == "daily" then
		actionDaily(player)
	elseif buffer == "bounty_claim" then
		actionBountyClaim(player)
	elseif buffer == "bounty_reroll" then
		actionBountyReroll(player)
	else
		local cmd, a, b, c = buffer:match("^([%w_]+)|([^|]*)|?([^|]*)|?(.*)$")
		if cmd == "bounty_diff" then
			actionBountyDifficulty(player, a)
		elseif cmd == "bounty_select" then
			actionBountySelect(player, tonumber(a) or 0)
		elseif cmd == "pref" then
			actionPrefAssign(player, a, tonumber(b) or 0, c)
		elseif cmd == "prefclear" then
			actionPrefClear(player, a, tonumber(b) or 0)
		elseif cmd == "prefunlock" then
			actionPrefUnlock(player)
		elseif cmd == "talisman" then
			actionTalismanUpgrade(player, a)
		elseif cmd == "weekly_choice" then
			actionWeeklyChoice(player, a)
		elseif cmd == "deliver" then
			actionDeliver(player, tonumber(a) or 0)
		elseif cmd == "weekly_unlock" then
			actionWeeklyUnlock(player, a)
		elseif cmd == "buy" then
			actionBuy(player, a)
		else
			return true
		end
	end

	-- toda acao devolve o snapshot novo (a janela re-renderiza)
	sendSnapshot(player)
	return true
end

taskBoardOpcode:register()

local taskBoardLogin = CreatureEvent("TaskBoardLogin")

function taskBoardLogin.onLogin(player)
	player:registerEvent("TaskBoardOpcode")
	player:registerEvent("TaskBoardKill")
	player:registerEvent("TaskBoardLogout")

	-- semana virou enquanto offline: acerta e re-rola sem esperar abrir a janela
	getWeekly(player)

	-- repovoa o cache da bounty ativa (efeitos do talisman)
	local bounty = kvScope(player):get("bounty")
	if bounty and bounty.active and bounty.active > 0 and bounty.offers and bounty.offers[bounty.active] then
		activeBountyCache[player:getGuid()] = bounty.offers[bounty.active].name:lower()
	end
	return true
end

taskBoardLogin:register()

local taskBoardLogout = CreatureEvent("TaskBoardLogout")

function taskBoardLogout.onLogout(player)
	local guid = player:getGuid()
	activeBountyCache[guid] = nil
	lastKillId[guid] = nil
	return true
end

taskBoardLogout:register()
