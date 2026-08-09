local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11
local var_0_12 = {
	allowPartyMember = false,
	allowGuildMember = false,
	allowAllExiva = false,
	allowGuildWhiteList = false,
	allowCharacterWhiteList = false,
	allowVipList = false,
	characterWhiteList = {},
	removeCharacter = {},
	guildWhiteList = {},
	removeGuild = {}
}

function init()
	var_0_0 = g_ui.displayUI("exiva_option")
	var_0_1 = UIRadioGroup.create()

	var_0_1:addWidget(var_0_0:recursiveGetChildById("allowAllCheckBox"))
	var_0_1:addWidget(var_0_0:recursiveGetChildById("allowOnlyCheckBox"))

	var_0_1.onSelectionChange = onAllowTypeChange
	var_0_2 = var_0_0:recursiveGetChildById("membersOfGuildCheckBox")
	var_0_3 = var_0_0:recursiveGetChildById("membersOfPartyCheckBox")
	var_0_4 = var_0_0:recursiveGetChildById("allVipCheckBox")
	var_0_5 = var_0_0:recursiveGetChildById("charWhiteListCheckBox")
	var_0_6 = var_0_0:recursiveGetChildById("charWhiteListTextEdit")
	var_0_7 = var_0_0:recursiveGetChildById("guildWhiteListCheckBox")
	var_0_8 = var_0_0:recursiveGetChildById("guildwhiteListTextEdit")
	var_0_9 = var_0_0:recursiveGetChildById("noteLabel")
	var_0_10 = var_0_0:recursiveGetChildById("charWhiteListLabel")
	var_0_11 = var_0_0:recursiveGetChildById("guildWhiteListLabel")

	hide()
	connect(g_game, {
		onGameEnd = offline,
		onGameStart = online,
		onReceiveExivaOptions = onReceiveExivaOptions
	})
end

function terminate()
	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	disconnect(g_game, {
		onGameEnd = offline,
		onGameStart = online,
		onReceiveExivaOptions = onReceiveExivaOptions
	})
end

function online()
	local var_3_0 = g_game.canUseExivaRestrictions()
	local var_3_1 = m_interface.getRootPanel():recursiveGetChildById("exivaOption")

	if not var_3_1 then
		return
	end

	if var_3_0 then
		var_3_1:setTooltip("Select Characters that can Exiva you")
	else
		var_3_1:setTooltip("Exiva Options are only available on Optional Pvp game worlds")
	end

	var_3_1:setOn(var_3_0)
end

function offline()
	if var_0_0:isVisible() then
		hide()
	end
end

function toggle()
	if var_0_0:isVisible() then
		var_0_0:hide()
	else
		var_0_0:show()
	end
end

function show()
	var_0_0:show()
	g_client.setInputLockWidget(var_0_0)
end

function hide()
	var_0_0:hide()
	g_client.setInputLockWidget(nil)
end

function onRequestExivaOptions()
	updateExivaOptions()
	show()
end

function onReceiveExivaOptions(arg_9_0, arg_9_1, arg_9_2, arg_9_3, arg_9_4, arg_9_5, arg_9_6, arg_9_7, arg_9_8, arg_9_9)
	var_0_12.allowAllExiva = arg_9_0
	var_0_12.allowGuildMember = arg_9_1
	var_0_12.allowPartyMember = arg_9_2
	var_0_12.allowVipList = arg_9_3
	var_0_12.allowCharacterWhiteList = arg_9_4
	var_0_12.allowGuildWhiteList = arg_9_5
	var_0_12.characterWhiteList = arg_9_6
	var_0_12.removeCharacter = arg_9_7
	var_0_12.guildWhiteList = arg_9_8
	var_0_12.removeGuild = arg_9_9

	if var_0_0:isVisible() then
		updateExivaOptions()
	end
end

function updateExivaOptions()
	if var_0_12.allowAllExiva then
		var_0_1:selectWidget(var_0_0:recursiveGetChildById("allowAllCheckBox"))
	else
		var_0_1:selectWidget(var_0_0:recursiveGetChildById("allowOnlyCheckBox"))
	end

	var_0_2:setChecked(var_0_12.allowGuildMember)
	var_0_3:setChecked(var_0_12.allowPartyMember)
	var_0_4:setChecked(var_0_12.allowVipList)
	var_0_5:setChecked(var_0_12.allowCharacterWhiteList)
	var_0_7:setChecked(var_0_12.allowGuildWhiteList)
	var_0_6:clearText()

	for iter_10_0 = 1, #var_0_12.characterWhiteList do
		local var_10_0 = var_0_6:getText()

		if iter_10_0 > 1 then
			var_10_0 = var_10_0 .. "\n"
		end

		local var_10_1 = var_10_0 .. var_0_12.characterWhiteList[iter_10_0]

		var_0_6:setText(var_10_1)
	end

	var_0_8:clearText()

	for iter_10_1 = 1, #var_0_12.guildWhiteList do
		local var_10_2 = var_0_8:getText()

		if iter_10_1 > 1 then
			var_10_2 = var_10_2 .. "\n"
		end

		local var_10_3 = var_10_2 .. var_0_12.guildWhiteList[iter_10_1]

		var_0_8:setText(var_10_3)
	end
end

function onAllowTypeChange(arg_11_0, arg_11_1)
	local var_11_0 = arg_11_1:getId() == "allowOnlyCheckBox"

	var_0_2:setEnabled(var_11_0)
	var_0_3:setEnabled(var_11_0)
	var_0_4:setEnabled(var_11_0)
	var_0_5:setEnabled(var_11_0)
	var_0_6:setEnabled(var_11_0)
	var_0_7:setEnabled(var_11_0)
	var_0_8:setEnabled(var_11_0)
	var_0_9:setEnabled(var_11_0)
	var_0_10:setEnabled(var_11_0)
	var_0_11:setEnabled(var_11_0)
end

local function var_0_13(arg_12_0, arg_12_1)
	local var_12_0 = {}
	local var_12_1 = {}
	local var_12_2 = 0

	for iter_12_0 in arg_12_0:gmatch("[^\r\n]+") do
		if var_12_2 >= 200 then
			break
		end

		table.insert(var_12_0, iter_12_0)

		var_12_2 = var_12_2 + 1
	end

	local var_12_3 = {}

	for iter_12_1, iter_12_2 in ipairs(var_12_0) do
		var_12_3[iter_12_2] = true
	end

	for iter_12_3, iter_12_4 in ipairs(arg_12_1) do
		if not var_12_3[iter_12_4] then
			table.insert(var_12_1, iter_12_4)
		end
	end

	return var_12_0, var_12_1
end

function onApply()
	local var_13_0 = var_0_6:getText()
	local var_13_1 = var_0_12.characterWhiteList
	local var_13_2, var_13_3 = var_0_13(var_13_0, var_13_1)

	var_0_12.characterWhiteList = var_13_2
	var_0_12.removeCharacter = var_13_3

	local var_13_4 = var_0_8:getText()
	local var_13_5 = var_0_12.guildWhiteList
	local var_13_6, var_13_7 = var_0_13(var_13_4, var_13_5)

	var_0_12.guildWhiteList = var_13_6
	var_0_12.removeGuild = var_13_7
	var_0_12.allowGuildMember = var_0_2:isChecked()
	var_0_12.allowPartyMember = var_0_3:isChecked()
	var_0_12.allowVipList = var_0_4:isChecked()
	var_0_12.allowCharacterWhiteList = var_0_5:isChecked()
	var_0_12.allowGuildWhiteList = var_0_7:isChecked()

	local var_13_8 = var_0_1:getSelectedWidget()

	if var_13_8 then
		var_0_12.allowAllExiva = var_13_8:getId() == "allowAllCheckBox"
	end

	sendToServer()
end

function onOkay()
	onApply()
	hide()
end

function sendToServer()
	g_game.sendExivaOptions(var_0_12.allowAllExiva, var_0_12.allowGuildMember, var_0_12.allowPartyMember, var_0_12.allowVipList, var_0_12.allowCharacterWhiteList, var_0_12.allowGuildWhiteList, var_0_12.characterWhiteList, var_0_12.removeCharacter, var_0_12.guildWhiteList, var_0_12.removeGuild)
end
