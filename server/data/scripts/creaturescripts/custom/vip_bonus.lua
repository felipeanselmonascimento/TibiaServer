-- Bonus do VIP Account (loja, categoria Premium Services — espelho do RubinOT):
-- regen extra de 10 hp / 20 mana a cada 3 s enquanto for VIP (premium comprado;
-- vipSystemEnabled no config). O +10% de XP e' nativo do engine (vipBonusExp) e
-- o +10% de exercise speed fica em exercise_training_weapons.lua.
-- A condicao e' infinita e reavaliada a cada login: quem perdeu o VIP entra sem.
--
-- Sem mensagem de login: o status vai por extended opcode 114 (segundos de VIP
-- restantes; 0 = sem VIP) e o client mostra na janela de skills ("Account VIP").

local VIP_REGEN_SUBID = 77
local OPCODE = 114

-- Envio cru (0x32 = GameServerExtendedOpcode), mesmo motivo do level_reward_gift:
-- o helper Player:sendExtendedOpcode recusa OS fora da faixa otclient.
local function sendVipStatusOpcode(player)
	local remaining = 0
	if player:isVip() then
		remaining = math.max((player:getVipTime() or 0) - os.time(), 0)
	end
	local msg = NetworkMessage()
	msg:addByte(0x32)
	msg:addByte(OPCODE)
	msg:addString(tostring(remaining), "vipBonus - buffer")
	msg:sendToPlayer(player)
	msg:delete()
end

local vipBonus = CreatureEvent("VipBonusLogin")

function vipBonus.onLogin(player)
	player:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, VIP_REGEN_SUBID)
	if player:isVip() then
		local condition = Condition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
		condition:setParameter(CONDITION_PARAM_SUBID, VIP_REGEN_SUBID)
		condition:setParameter(CONDITION_PARAM_TICKS, -1)
		condition:setParameter(CONDITION_PARAM_HEALTHGAIN, 10)
		condition:setParameter(CONDITION_PARAM_HEALTHTICKS, 3000)
		condition:setParameter(CONDITION_PARAM_MANAGAIN, 20)
		condition:setParameter(CONDITION_PARAM_MANATICKS, 3000)
		player:addCondition(condition)
	end
	-- pequeno atraso: no login imediato o client ainda esta' registrando os modulos
	addEvent(function(playerId)
		local p = Player(playerId)
		if p then
			sendVipStatusOpcode(p)
		end
	end, 2000, player:getId())
	return true
end

vipBonus:register()
