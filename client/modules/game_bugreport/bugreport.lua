local var_0_0 = KeyBind:getKeyBind("Dialogs", "Open Bugreport")

bugReportWindow = nil
bugTextEdit = nil

local var_0_1 = 0
local var_0_2

function init()
	g_ui.importStyle("bugreport")

	bugReportWindow = g_ui.createWidget("BugReportWindow", rootWidget)

	bugReportWindow:hide()

	bugTextEdit = bugReportWindow.contentPanel:getChildById("bugTextEdit")

	var_0_0:active(gameRootPanel)
end

function terminate()
	var_0_0:deactive()
	bugReportWindow:destroy()
end

function doReport()
	g_game.reportBug(var_0_1, bugTextEdit:getText(), var_0_2)
	bugReportWindow:hide()
	modules.game_textmessage.displayGameMessage(tr("Bug report sent."))
end

function hide()
	bugReportWindow:hide()
end

function show(arg_5_0, arg_5_1)
	arg_5_1 = arg_5_1 or 0

	if g_game.isOnline() then
		arg_5_0 = arg_5_0 or g_game.getLocalPlayer():getPosition()
		var_0_2 = arg_5_0

		bugTextEdit:setText("")

		if arg_5_1 == 0 then
			bugReportWindow:recursiveGetChildById("map"):focus()
		elseif arg_5_1 == 1 then
			bugReportWindow:recursiveGetChildById("type"):focus()
		elseif arg_5_1 == 2 then
			bugReportWindow:recursiveGetChildById("technical"):focus()
		elseif arg_5_1 == 3 then
			bugReportWindow:recursiveGetChildById("other"):focus()
		end

		bugReportWindow:show()
		bugReportWindow:raise()
		bugReportWindow:focus()
	end
end

function updateOnStates(arg_6_0, arg_6_1, arg_6_2)
	if arg_6_0:isFocused() then
		var_0_1 = arg_6_2
	end

	arg_6_0:setBackgroundColor(arg_6_0:isFocused() and "$var-textlist-selected" or arg_6_1)
end

function onTextChange(arg_7_0)
	bugReportWindow:recursiveGetChildById("sendButton"):setEnabled(#arg_7_0 > 5 and true or false)
end
