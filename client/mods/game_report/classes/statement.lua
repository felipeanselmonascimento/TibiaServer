ReportStatementVar = {}
ReportStatementVar.statementId = 0
ReportStatementVar.playerName = ""
ReportStatementVar.ruleIndex = 0
ReportStatementVar.ruleText = ""
ReportStatementVar.reportTranslate = ""
ReportStatementVar.reportComment = ""
ReportStatementVar.message = ""
ReportStatementVar.worldId = 0

function doReportStatement(arg_1_0, arg_1_1, arg_1_2, arg_1_3)
	local var_1_0 = g_settings.getNumber("lastReportTime", 0)
	local var_1_1 = 600

	if var_1_1 > os.time() - var_1_0 then
		local var_1_2 = math.floor((var_1_1 - (os.time() - var_1_0)) / 60)

		modules.game_textmessage.displayFailureMessage(tr("You must wait " .. var_1_2 .. " minutes to report again."))

		return
	end

	ReportStatementVar.statementId = arg_1_0
	ReportStatementVar.playerName = arg_1_1
	ReportStatementVar.message = arg_1_2
	ReportStatementVar.worldId = arg_1_3
	ReportStatementVar.ruleIndex = 13
	ReportStatementVar.ruleText = ""
	ReportStatementVar.reportTranslate = ""
	ReportStatementVar.reportComment = ""

	reportWindow:show()
	g_client.setInputLockWidget(reportWindow)
	stepOne:setVisible(true)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)

	local var_1_3 = stepOne:recursiveGetChildById("rulesList")

	var_1_3:destroyChildren()

	local var_1_4 = 0

	for iter_1_0, iter_1_1 in pairs(ReportSystemStatement) do
		local var_1_5 = ReportSystemStatement[iter_1_0]

		var_1_4 = var_1_4 + 1

		for iter_1_2, iter_1_3 in pairs(var_1_5) do
			local var_1_6 = g_ui.createWidget("RuleLabel", var_1_3)

			var_1_6:setId(iter_1_0)
			var_1_6:setText(iter_1_2)

			var_1_6.color = var_1_4 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd"

			var_1_6:setBackgroundColor(var_1_6.color)

			var_1_6.onFocusChange = onRuleStatementFocusChange

			if iter_1_0 == 1 then
				var_1_6:focus()
			end
		end
	end

	stepOne:recursiveGetChildById("nextButton").onClick = setReportTwoStatement
end

function onRuleStatementFocusChange(arg_2_0)
	arg_2_0:setBackgroundColor(arg_2_0:isFocused() and "$var-textlist-selected" or arg_2_0.color)

	ReportStatementVar.ruleText = arg_2_0:getText()
	ReportStatementVar.ruleIndex = tonumber(arg_2_0:getId())

	local var_2_0 = ReportSystemStatement[arg_2_0:getId()][arg_2_0:getText()]

	stepOne:recursiveGetChildById("ruleInfoList"):setText(var_2_0 .. "\n")
end

function setReportTwoStatement()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(true)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	stepTwoStatement:recursiveGetChildById("playerDetailsLabel"):setText(string.format("Add details on the report of \"%s\".", ReportStatementVar.playerName))
	stepTwoStatement:recursiveGetChildById("statementList"):setText(ReportStatementVar.message)
	stepTwoStatement:recursiveGetChildById("detailsList"):setText("")
	stepTwoStatement:recursiveGetChildById("translateList"):setText("")

	stepTwoStatement:recursiveGetChildById("prevButton").onClick = function()
		doReportStatement(ReportStatementVar.statementId, ReportStatementVar.playerName, ReportStatementVar.message, ReportStatementVar.worldId)
	end
	stepTwoStatement:recursiveGetChildById("nextButton").onClick = setReportThreeStatement
end

function onReportStatementTranslateTextChange(arg_5_0)
	stepTwoStatement:recursiveGetChildById("charactersLeft"):setText(string.format("%d characters left", 300 - #arg_5_0))

	ReportStatementVar.reportTranslate = arg_5_0
end

function onReportStatementDetailTextChange(arg_6_0)
	stepTwoStatement:recursiveGetChildById("detailsInfoLabel"):setText(#arg_6_0 > 0 and string.format("%d characters left", 300 - #arg_6_0) or "Please enter a comment.")
	stepTwoStatement:recursiveGetChildById("detailsInfoLabel"):setColor(#arg_6_0 > 0 and "$var-text-cip-color" or "$var-text-cip-store-red")
	stepTwoStatement:recursiveGetChildById("nextButton"):setEnabled(#arg_6_0 > 0)

	ReportStatementVar.reportComment = arg_6_0
end

function setReportThreeStatement()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeState:setVisible(true)
	stepThreeBot:setVisible(false)
	stepThreeText:setVisible(false)
	stepThreeState:recursiveGetChildById("name"):setText(ReportStatementVar.playerName)
	stepThreeState:recursiveGetChildById("reason"):setText(ReportStatementVar.ruleText)
	stepThreeState:recursiveGetChildById("statementList"):setText(ReportStatementVar.message)
	stepThreeState:recursiveGetChildById("translationList"):setText(ReportStatementVar.reportTranslate)
	stepThreeState:recursiveGetChildById("commentList"):setText(ReportStatementVar.reportComment)

	stepThreeState:recursiveGetChildById("prevButton").onClick = setReportTwoStatement
	stepThreeState:recursiveGetChildById("nextButton").onClick = function()
		g_game.reportRuleViolation(REPORT_TYPE_STATEMENT, ReportStatementVar.ruleIndex, ReportStatementVar.playerName, ReportStatementVar.reportComment, ReportStatementVar.reportTranslate, ReportStatementVar.statementId, ReportStatementVar.worldId)
		g_settings.set("lastReportTime", os.time())
		modules.game_report.hide()
		g_client.setInputLockWidget(nil)
	end
end
