-- !paralyzetest — apoio da sonda do auto haste (tools/webclient/probe_paralyze.sh).
-- So god (o runner eleva a conta de teste durante a sonda). Aplica paralyze no PROPRIO
-- personagem por 20 s, com a mesma formula da magia de monstro (-70% de velocidade), para
-- provar que o Helper relanca a haste na hora ao ver o icone de paralisado.
local paralyzeTest = TalkAction("!paralyzetest")

function paralyzeTest.onSay(player, words, param)
	logCommand(player, words, param)
	local condition = Condition(CONDITION_PARALYZE)
	condition:setParameter(CONDITION_PARAM_TICKS, 20000)
	condition:setFormula(-0.7, 0, -0.7, 0)
	player:addCondition(condition)
	player:sendTextMessage(MESSAGE_STATUS, "paralyzetest: paralisado por 20 s.")
	return false
end

paralyzeTest:separator(" ")
paralyzeTest:groupType("god")
paralyzeTest:register()
