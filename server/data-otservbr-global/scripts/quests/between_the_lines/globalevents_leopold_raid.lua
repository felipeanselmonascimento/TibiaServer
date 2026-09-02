-- Between the Lines Quest (Summer Update 2025): a raid mensal do Sir Leopold.
--
-- TibiaWiki: "It spawns on the 23rd day of each month, exactly 30 minutes after Server
-- Boot", no cap. III do Book World, com avisos em 0/10/20 minutos e o boss aos 30.
-- Aqui: um GlobalEvent de 1 min detecta o dia 23 (uma vez por mes, kv global) e roda a
-- sequencia de avisos; o boss nasce no ponto oficial (127.24,127.9,10).
local SPAWN = Position(32536, 32521, 10)
local ANNOUNCE = "Once more, the sinister Sir Leopold leads his henchmen out of the book pages to wreak havoc."

local raid = GlobalEvent("btl.leopold.Raid")

local function spawnLeopold()
	-- se o anterior ainda esta vivo (mes passado?), nao empilha
	for _, spectator in ipairs(Game.getSpectators(SPAWN, false, false, 30, 30, 30, 30)) do
		if spectator:isMonster() and spectator:getName():lower() == "sir leopold" then
			return
		end
	end
	local boss = Game.createMonster("Sir Leopold", SPAWN, true, true)
	if boss then
		SPAWN:sendMagicEffect(CONST_ME_MORTAREA)
		boss:say("Four seasons? Ha! Red is for blood, blue is for tears, green is for poison and yellow is for sweat! With those inks I will write your fate.", TALKTYPE_MONSTER_YELL)
	end
end

function raid.onThink(interval)
	if tonumber(os.date("%d")) ~= 23 then
		return true
	end
	local scope = kv.scoped("quest.btl")
	local month = os.date("%Y-%m")
	if scope:get("leopold-raid") == month then
		return true
	end
	scope:set("leopold-raid", month)
	Game.broadcastMessage(ANNOUNCE, MESSAGE_EVENT_ADVANCE)
	addEvent(Game.broadcastMessage, 10 * 60 * 1000, ANNOUNCE, MESSAGE_EVENT_ADVANCE)
	addEvent(Game.broadcastMessage, 20 * 60 * 1000, ANNOUNCE, MESSAGE_EVENT_ADVANCE)
	addEvent(spawnLeopold, 30 * 60 * 1000)
	return true
end

raid:interval(60000)
raid:register()
