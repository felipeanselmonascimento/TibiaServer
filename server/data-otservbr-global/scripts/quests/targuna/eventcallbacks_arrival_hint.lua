-- Popup de chegada ao continente (Targuna): na PRIMEIRA vez que o recem-
-- desembarcado sai da area de protecao (o dock e a vila sao PZ), o client abre
-- o popup do RubinOT — pergaminho de vinhetas + mapa-mundi com "You are here"
-- em Targuna + banner "Welcome to the Main Continent" + botao Journey on
-- (a TMainContinentHint deles, remontada em modules/game_tutorialhint).
--
-- O gatilho e por TOWN (a Anna faz setTown(TARGUNA) no embarque), entao vale
-- para qualquer personagem cuja cidade e Targuna, uma unica vez. O id 35 e
-- nosso, na faixa 30+ (os baixos ja circulam no datapack — ver o comentario
-- no eventcallbacks_vocation_hint da Newhaven).

local ARRIVAL_HINT = 35

local callback = EventCallback("TargunaArrivalHintOnChangeZone")

function callback.playerOnChangeZone(player, zone)
	if not player or zone == ZONE_PROTECTION then
		return
	end

	local town = player:getTown()
	if not town or town:getId() ~= TOWNS_LIST.TARGUNA then
		return
	end

	-- Abre a quest line "Targuna Quest" no quest log (catalogo 053_targuna);
	-- cruzar o startValue dispara o banner "Quest started" do client. Fora da
	-- guarda do ArrivalHint de proposito: personagem que chegou antes desta
	-- storage existir ganha a linha na proxima saida de PZ.
	if player:getStorageValue(Storage.Quest.U15_12.Targuna.Questline) < 1 then
		player:setStorageValue(Storage.Quest.U15_12.Targuna.Questline, 1)
	end

	if player:getStorageValue(Storage.Quest.U15_12.Targuna.ArrivalHint) == 1 then
		return
	end

	player:setStorageValue(Storage.Quest.U15_12.Targuna.ArrivalHint, 1)
	player:sendTutorial(ARRIVAL_HINT)
end

callback:register()
