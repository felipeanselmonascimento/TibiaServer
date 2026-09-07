-- !forgetest — apoio das sondas da Exaltation Forge (client web: tools/webclient/probe_m3_forge.sh).
-- So god (o runner eleva a conta de teste durante a sonda, como no !imbuetest). "seed" entrega
-- duas sanguine blades tier 1 (fundiveis) mais uma tier 2 e um cudgel tier 0 (transferencia),
-- dust e saldo, e abre a forja; "open" so reabre a janela.
local forgeTest = TalkAction("!forgetest")

local BLADE_ID = 43864 -- sanguine blade (classe 4)
local CUDGEL_ID = 43866 -- sanguine cudgel (mesma classe, receptor de tier)

local function give(player, itemId, tier)
	local item = player:addItem(itemId, 1)
	if item and tier and tier > 0 then
		item:setTier(tier)
	end
	return item
end

function forgeTest.onSay(player, words, param)
	logCommand(player, words, param)
	param = param:trim():lower()

	if param == "seed" then
		if not player:getSlotItem(CONST_SLOT_BACKPACK) then
			player:addItem(2854, 1) -- backpack
		end
		give(player, BLADE_ID, 1)
		give(player, BLADE_ID, 1)
		give(player, BLADE_ID, 2)
		give(player, CUDGEL_ID, 0)
		player:setForgeDusts(300)
		player:setBankBalance(100000000)
		player:openForge()
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "forgetest: seeded.")
		return true
	elseif param == "open" then
		player:openForge()
		return true
	end

	player:sendCancelMessage("Usage: !forgetest seed|open")
	return true
end

forgeTest:separator(" ")
forgeTest:groupType("god")
forgeTest:register()
