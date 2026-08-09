ReportMacroVar = {}
ReportMacroVar.playerId = 0
ReportMacroVar.playerName = ""
ReportMacroVar.ruleIndex = 0
ReportMacroVar.ruleText = ""
ReportMacroVar.reportComment = ""

function doReportMacro(arg_1_0, arg_1_1)
	local var_1_0 = g_settings.getNumber("lastReportTime", 0)
	local var_1_1 = 600

	if var_1_1 > os.time() - var_1_0 then
		local var_1_2 = math.floor((var_1_1 - (os.time() - var_1_0)) / 60)

		modules.game_textmessage.displayFailureMessage(tr("You must wait " .. var_1_2 .. " minutes to report again."))

		return
	end

	ReportMacroVar.playerId = arg_1_0
	ReportMacroVar.playerName = arg_1_1
	ReportMacroVar.ruleIndex = 13
	ReportMacroVar.ruleText = ""
	ReportMacroVar.reportComment = ""

	reportWindow:show()
	g_client.setInputLockWidget(reportWindow)
	stepOne:setVisible(true)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	stepThreeText:setVisible(false)

	local var_1_3 = stepOne:recursiveGetChildById("rulesList")

	var_1_3:destroyChildren()

	for iter_1_0, iter_1_1 in pairs(ReportSystemMacro) do
		if iter_1_0 == "13" then
			for iter_1_2, iter_1_3 in pairs(iter_1_1) do
				iter_1_0 = tonumber(iter_1_0)

				local var_1_4 = g_ui.createWidget("RuleLabel", var_1_3)

				var_1_4:setId(iter_1_0)
				var_1_4:setText(iter_1_2)

				var_1_4.color = iter_1_0 % 2 and "$var-textlist-even" or "$var-textlist-odd"

				var_1_4:setBackgroundColor(var_1_4.color)

				if iter_1_0 == 13 then
					var_1_4:focus()
				end
			end
		end
	end

	stepOne:recursiveGetChildById("nextButton").onClick = setReportTwoSoftware
end

function onRuleFocusChange(arg_2_0)
	arg_2_0:setBackgroundColor(arg_2_0:isFocused() and "$var-textlist-selected" or arg_2_0.color)

	ReportMacroVar.ruleText = arg_2_0:getText()
	ReportMacroVar.ruleIndex = tonumber(arg_2_0:getId())

	local var_2_0 = ReportSystemMacro[arg_2_0:getId()][arg_2_0:getText()]

	stepOne:recursiveGetChildById("ruleInfoList"):setText(var_2_0)
end

function setReportTwoSoftware()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(true)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	reportTwoSoftware:recursiveGetChildById("playerDetailsLabel"):setText(string.format("Add details on the report of \"%s\".", ReportMacroVar.playerName))
	reportTwoSoftware:recursiveGetChildById("statementList"):setText("")

	reportTwoSoftware:recursiveGetChildById("prevButton").onClick = function()
		doReportMacro(ReportMacroVar.playerId, ReportMacroVar.playerName)
	end
	reportTwoSoftware:recursiveGetChildById("nextButton").onClick = setThreeMacro
end

function onReportTextChange(arg_5_0)
	reportTwoSoftware:recursiveGetChildById("charactersLeft"):setText(string.format("%d characters left", 300 - #arg_5_0))
	reportTwoSoftware:recursiveGetChildById("nextButton"):setEnabled(#arg_5_0 > 0)

	ReportMacroVar.reportComment = arg_5_0
end

function setThreeMacro()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(true)
	stepThreeBot:recursiveGetChildById("name"):setText(ReportMacroVar.playerName)
	stepThreeBot:recursiveGetChildById("reason"):setText(ReportMacroVar.ruleText)
	stepThreeBot:recursiveGetChildById("commentList"):setText(ReportMacroVar.reportComment)

	stepThreeBot:recursiveGetChildById("nextButton").onClick = function()
		g_game.reportRuleViolation(REPORT_TYPE_BOT, ReportMacroVar.ruleIndex, ReportMacroVar.playerName, ReportMacroVar.reportComment, "", 0)
		g_settings.set("lastReportTime", os.time())
		modules.game_report.hide()
		g_client.setInputLockWidget(nil)
	end
end
