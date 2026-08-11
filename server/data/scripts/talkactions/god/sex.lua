-- /sex male|female [, nome do personagem]
--
-- Existe porque a janela de outfit só lista os outfits do sexo do personagem
-- (Outfits::getOutfits(player->getSex())), então não dá para conferir a arte
-- feminina de um outfit customizado sem um personagem feminino.
--
-- Troca também o looktype para o Citizen do novo sexo: manter o looktype antigo
-- deixa o personagem com um outfit que o servidor não lista mais para ele.

local CITIZEN = { [PLAYERSEX_FEMALE] = 136, [PLAYERSEX_MALE] = 128 }

local setSex = TalkAction("/sex")

function setSex.onSay(player, words, param)
	logCommand(player, words, param)

	local params = param:split(",")
	local wanted = (params[1] or ""):lower():trimSpace()
	local sex = wanted == "female" and PLAYERSEX_FEMALE or wanted == "male" and PLAYERSEX_MALE
	if not sex then
		player:sendCancelMessage("Usage: /sex male|female[, playerName]")
		return true
	end

	local target = player
	if params[2] then
		local name = params[2]:trimSpace()
		target = Player(name)
		if not target then
			player:sendCancelMessage("Player " .. name .. " is not online.")
			return true
		end
	end

	target:setSex(sex)

	local outfit = target:getOutfit()
	outfit.lookType = CITIZEN[sex]
	target:setOutfit(outfit)
	target:sendOutfitWindow()

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
		target:getName() .. " is now " .. wanted .. ".")
	return true
end

setSex:separator(" ")
setSex:groupType("god")
setSex:register()
