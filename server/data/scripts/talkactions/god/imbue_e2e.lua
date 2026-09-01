-- !imbuetest — apoio do E2E de Imbuement (tools/e2e/run_imbue_probe.ps1).
-- So god (o runner eleva a conta de teste durante o probe). "seed" entrega uma sanguine
-- blade limpa, 2 blank imbuement scrolls, vampire teeth e saldo, e abre a janela do
-- shrine; "open" so reabre a janela.
local imbueTest = TalkAction("!imbuetest")

local BLADE_ID = 43864 -- sanguine blade (3 slots de imbuement)
local BLANK_SCROLL_ID = 51442
local TEETH_ID = 9685

local function findBlade(player)
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack then
		return nil
	end
	for _, item in ipairs(backpack:getItems(true) or {}) do
		if item:getId() == BLADE_ID then
			return item
		end
	end
	return nil
end

function imbueTest.onSay(player, words, param)
	logCommand(player, words, param)
	param = param:trim():lower()

	if param == "seed" then
		if not player:getSlotItem(CONST_SLOT_BACKPACK) then
			player:addItem(2854, 1) -- backpack
		end
		if not findBlade(player) then
			player:addItem(BLADE_ID, 1)
		end
		player:addItem(BLANK_SCROLL_ID, 2)
		player:addItem(TEETH_ID, 100)
		player:addItem(9633, 50) -- fontes do Powerful Vampirism (inscricao do scroll)
		player:addItem(9663, 50)
		player:setBankBalance(10000000)
		player:openImbuementWindow()
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "imbuetest: seeded.")
		return true
	elseif param == "open" then
		player:openImbuementWindow()
		return true
	end

	player:sendCancelMessage("Usage: !imbuetest seed|open")
	return true
end

imbueTest:separator(" ")
imbueTest:groupType("god")
imbueTest:register()
