ReportNameVar = {}
ReportNameVar.playerName = ""
ReportNameVar.ruleIndex = 0
ReportNameVar.ruleText = ""
ReportNameVar.reportTranslate = ""
ReportNameVar.reportComment = ""
ReportNameVar.worldId = 0

function doReportName(arg_1_0, arg_1_1)
	local var_1_0 = g_settings.getNumber("lastReportTime", 0)
	local var_1_1 = 600

	if var_1_1 > os.time() - var_1_0 then
		local var_1_2 = math.floor((var_1_1 - (os.time() - var_1_0)) / 60)

		modules.game_textmessage.displayFailureMessage(tr("You must wait " .. var_1_2 .. " minutes to report again."))

		return
	end

	ReportNameVar.playerName = arg_1_0
	ReportNameVar.ruleIndex = 13
	ReportNameVar.ruleText = ""
	ReportNameVar.reportTranslate = ""
	ReportNameVar.reportComment = ""
	ReportNameVar.worldId = arg_1_1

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

	for iter_1_0, iter_1_1 in pairs(ReportSystemName) do
		var_1_4 = var_1_4 + 1

		local var_1_5 = ReportSystemName[iter_1_0]

		for iter_1_2, iter_1_3 in pairs(var_1_5) do
			local var_1_6 = g_ui.createWidget("RuleLabel", var_1_3)

			var_1_6:setId(iter_1_0)
			var_1_6:setText(iter_1_2)

			var_1_6.color = var_1_4 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd"

			var_1_6:setBackgroundColor(var_1_6.color)

			var_1_6.onFocusChange = onRuleNameFocusChange

			if iter_1_0 == 1 then
				var_1_6:focus()
			end
		end
	end

	stepOne:recursiveGetChildById("nextButton").onClick = setReportTwoName
end

function onRuleNameFocusChange(arg_2_0)
	arg_2_0:setBackgroundColor(arg_2_0:isFocused() and "$var-textlist-selected" or arg_2_0.color)

	ReportNameVar.ruleText = arg_2_0:getText()
	ReportNameVar.ruleIndex = tonumber(arg_2_0:getId())

	local var_2_0 = ReportSystemName[arg_2_0:getId()][arg_2_0:getText()]

	stepOne:recursiveGetChildById("ruleInfoList"):setText(var_2_0 .. "\n")
end

function setReportTwoName()
	stepOne:setVisible(false)
	stepTwoName:setVisible(true)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(false)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	stepThreeText:setVisible(false)
	stepTwoName:recursiveGetChildById("playerDetailsLabel"):setText(string.format("Add details on the report of \"%s\".", ReportNameVar.playerName))
	stepTwoName:recursiveGetChildById("detailsList"):setText("")
	stepTwoName:recursiveGetChildById("translateList"):setText("")

	stepTwoName:recursiveGetChildById("prevButton").onClick = function()
		doReportName(ReportNameVar.playerName, ReportNameVar.worldId)
	end
	stepTwoName:recursiveGetChildById("nextButton").onClick = setReportThreeName
end

function onReportNameTranslateTextChange(arg_5_0)
	stepTwoName:recursiveGetChildById("charactersLeft"):setText(string.format("%d characters left", 300 - #arg_5_0))

	ReportNameVar.reportTranslate = arg_5_0
end

function onReportNameDetailTextChange(arg_6_0)
	stepTwoName:recursiveGetChildById("detailsInfoLabel"):setText(#arg_6_0 > 0 and string.format("%d characters left", 300 - #arg_6_0) or "Please enter a comment.")
	stepTwoName:recursiveGetChildById("detailsInfoLabel"):setColor(#arg_6_0 > 0 and "$var-text-cip-color" or "$var-text-cip-store-red")
	stepTwoName:recursiveGetChildById("nextButton"):setEnabled(#arg_6_0 > 0)

	ReportNameVar.reportComment = arg_6_0
end

function setReportThreeName()
	stepOne:setVisible(false)
	stepTwoName:setVisible(false)
	stepTwoStatement:setVisible(false)
	reportTwoSoftware:setVisible(false)
	stepThree:setVisible(true)
	stepThreeBot:setVisible(false)
	stepThreeState:setVisible(false)
	stepThree:recursiveGetChildById("name"):setText(ReportNameVar.playerName)
	stepThree:recursiveGetChildById("reason"):setText(ReportNameVar.ruleText)
	stepThree:recursiveGetChildById("translationList"):setText(ReportNameVar.reportTranslate)
	stepThree:recursiveGetChildById("commentList"):setText(ReportNameVar.reportComment)

	stepThree:recursiveGetChildById("prevButton").onClick = setReportTwoName
	stepThree:recursiveGetChildById("nextButton").onClick = function()
		g_game.reportRuleViolation(REPORT_TYPE_NAME, ReportNameVar.ruleIndex, ReportNameVar.playerName, ReportNameVar.reportComment, ReportNameVar.reportTranslate, 0, ReportNameVar.worldId)
		g_settings.set("lastReportTime", os.time())
		modules.game_report.hide()
		g_client.setInputLockWidget(nil)
	end
end
