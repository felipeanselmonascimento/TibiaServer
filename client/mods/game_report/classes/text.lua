ReportTextVar = {}
ReportTextVar.playerName = ""
ReportTextVar.ruleIndex = 0
ReportTextVar.ruleText = ""
ReportTextVar.reportTranslate = ""
ReportTextVar.reportComment = ""
ReportTextVar.message = ""

function doReportText(arg_1_0, arg_1_1)
	local var_1_0 = g_settings.getNumber("lastReportTime", 0)
	local var_1_1 = 600

	if var_1_1 > os.time() - var_1_0 then
		local var_1_2 = math.floor((var_1_1 - (os.time() - var_1_0)) / 60)

		modules.game_textmessage.displayFailureMessage(tr("You must wait " .. var_1_2 .. " minutes to report again."))

		return
	end

	ReportTextVar.playerName = arg_1_0
	ReportTextVar.message = arg_1_1
	ReportTextVar.ruleIndex = 13
	ReportTextVar.ruleText = ""
	ReportTextVar.reportTranslate = ""
	ReportTextVar.reportComment = ""

	reportWindow:show()
	g_client.setInputLockWidget(reportWindow)
	stepOne:setVisible(true)
	stepTwoName:setVisible(false)
	stepTwoText:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)

	local var_1_3 = stepOne:recursiveGetChildById("rulesList")

	var_1_3:destroyChildren()

	local var_1_4 = 0

	for iter_1_0, iter_1_1 in pairs(ReportSystemText) do
		local var_1_5 = ReportSystemText[iter_1_0]

		var_1_4 = var_1_4 + 1

		for iter_1_2, iter_1_3 in pairs(var_1_5) do
			local var_1_6 = g_ui.createWidget("RuleLabel", var_1_3)

			var_1_6:setId(iter_1_0)
			var_1_6:setText(iter_1_2)

			var_1_6.color = var_1_4 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd"

			var_1_6:setBackgroundColor(var_1_6.color)

			var_1_6.onFocusChange = onRuleTextFocusChange

			if iter_1_0 == 1 then
				var_1_6:focus()
			end
		end
	end

	stepOne:recursiveGetChildById("nextButton").onClick = setReportTwoText
end

function onRuleTextFocusChange(arg_2_0)
	arg_2_0:setBackgroundColor(arg_2_0:isFocused() and "$var-textlist-selected" or arg_2_0.color)

	ReportTextVar.ruleText = arg_2_0:getText()
	ReportTextVar.ruleIndex = tonumber(arg_2_0:getId())

	local var_2_0 = ReportSystemStatement[arg_2_0:getId()][arg_2_0:getText()]

	stepOne:recursiveGetChildById("ruleInfoList"):setText(var_2_0 .. "\n")
end

function setReportTwoText()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoText:setVisible(true)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	stepTwoText:recursiveGetChildById("playerDetailsLabel"):setText(string.format("Add details on the text report."))
	stepTwoText:recursiveGetChildById("textList"):setText(ReportTextVar.message)
	stepTwoText:recursiveGetChildById("detailsList"):setText("")
	stepTwoText:recursiveGetChildById("translateList"):setText("")

	stepTwoText:recursiveGetChildById("prevButton").onClick = function()
		doReportText(ReportTextVar.playerName, ReportTextVar.message)
	end
	stepTwoText:recursiveGetChildById("nextButton").onClick = setReportThreeText
end

function onReportTextTranslateTextChange(arg_5_0)
	stepTwoText:recursiveGetChildById("charactersLeft"):setText(string.format("%d characters left", 300 - #arg_5_0))

	ReportTextVar.reportTranslate = arg_5_0
end

function onReportTextDetailTextChange(arg_6_0)
	stepTwoText:recursiveGetChildById("detailsInfoLabel"):setText(#arg_6_0 > 0 and string.format("%d characters left", 300 - #arg_6_0) or "Please enter a comment.")
	stepTwoText:recursiveGetChildById("detailsInfoLabel"):setColor(#arg_6_0 > 0 and "$var-text-cip-color" or "$var-text-cip-store-red")
	stepTwoText:recursiveGetChildById("nextButton"):setEnabled(#arg_6_0 > 0)

	ReportTextVar.reportComment = arg_6_0
end

function setReportThreeText()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoText:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThreeText:setVisible(true)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	stepThreeText:recursiveGetChildById("name"):setText(ReportTextVar.playerName)
	stepThreeText:recursiveGetChildById("reason"):setText(ReportTextVar.ruleText)
	stepThreeText:recursiveGetChildById("textList"):setText(ReportTextVar.message)
	stepThreeText:recursiveGetChildById("translationList"):setText(ReportTextVar.reportTranslate)
	stepThreeText:recursiveGetChildById("commentList"):setText(ReportTextVar.reportComment)

	stepThreeText:recursiveGetChildById("prevButton").onClick = setReportTwoText
	stepThreeText:recursiveGetChildById("nextButton").onClick = function()
		g_game.reportRuleViolation(REPORT_TYPE_TEXT, ReportTextVar.ruleIndex, ReportTextVar.playerName, ReportTextVar.reportComment, ReportTextVar.message, 0)
		g_settings.set("lastReportTime", os.time())
		modules.game_report.hide()
		g_client.setInputLockWidget(nil)
	end
end
