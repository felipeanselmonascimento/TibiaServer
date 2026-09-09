-- Monumento de offline training do RubinOT (item custom 52963; na Targuna fica
-- em 31949,31907,7, veio no transplante do cache). Diferente das estatuas
-- oficiais (skill_trainer.lua, uma skill por estatua), e' UM monumento para
-- todas: o use abre a janela de escolha e a selecao desloga treinando aquela
-- skill — mesma mecanica do setOfflineTrainingSkill + remove do stock.

local SKILLS = {
	{ name = "Sword Fighting", skill = SKILL_SWORD },
	{ name = "Axe Fighting", skill = SKILL_AXE },
	{ name = "Club Fighting", skill = SKILL_CLUB },
	{ name = "Fist Fighting", skill = SKILL_FIST },
	{ name = "Distance Fighting", skill = SKILL_DISTANCE },
	{ name = "Magic Level", skill = SKILL_MAGLEVEL },
}

local function sendTrainingModal(player)
	local window = ModalWindow({
		title = "Offline Training",
		message = "Choose the skill you would like to train.\nShielding is always included. You will be logged out.",
	})

	for _, entry in ipairs(SKILLS) do
		window:addChoice(entry.name, function(player, button, choice)
			if button.name ~= "Train" then
				return true
			end

			if player:isPzLocked() then
				return true
			end

			player:setOfflineTrainingSkill(entry.skill)
			player:remove(false)
		end)
	end

	window:addButton("Train")
	window:addButton("Close")
	-- `setDefaultEnterButton` quer o ID do botao, e o `addButton` numera a partir de 1
	-- (modal_window_helper.lua). Com 0/1 o Enter nao casava com botao nenhum e o ESCAPE
	-- caia no "Train": fechar a janela deslogava o jogador treinando.
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(2)
	window:sendToPlayer(player)
end

local monument = Action()

function monument.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not player:isPremium() then
		player:sendCancelMessage(RETURNVALUE_YOUNEEDPREMIUMACCOUNT)
		return true
	end

	sendTrainingModal(player)
	return true
end

monument:id(52963)
monument:register()
