reportWindow = nil
stepOne = nil
stepTwoName = nil
stepTwoStatement = nil
stepTwoText = nil
reportTwoSoftware = nil
stepThreeBot = nil
stepThree = nil
stepThreeText = nil
ReportSystemMacro = {}
ReportSystemName = {}
ReportSystemStatement = {}
ReportSystemText = {}
REPORT_TYPE_NAME = 0
REPORT_TYPE_STATEMENT = 1
REPORT_TYPE_BOT = 2
REPORT_TYPE_TEXT = 4

function init()
	reportWindow = g_ui.displayUI("report")
	stepOne = reportWindow:getChildById("stepOne")
	stepTwoName = reportWindow:getChildById("stepTwoName")
	stepTwoStatement = reportWindow:getChildById("stepTwoStatement")
	stepTwoText = reportWindow:getChildById("stepTwoText")
	reportTwoSoftware = reportWindow:getChildById("stepTwoSoftware")
	stepThreeBot = reportWindow:getChildById("stepThreeBot")
	stepThree = reportWindow:getChildById("stepThree")
	stepThreeState = reportWindow:getChildById("stepThreeState")
	stepThreeText = reportWindow:getChildById("stepThreeText")

	reportWindow:hide()
	loadReportBot()
	loadReportName()
	loadReportStatement()
	loadReportText()
	connect(g_game, {
		onGameEnd = onGameEnd
	})
end

function terminate()
	if reportWindow then
		reportWindow:destroy()

		reportWindow = nil
	end

	disconnect(g_game, {
		onGameEnd = onGameEnd
	})
end

function onGameEnd()
	if reportWindow:isVisible() then
		g_client.setInputLockWidget(nil)
		reportWindow:hide()
	end
end

function toggle()
	if reportWindow:isVisible() then
		reportWindow:hide()
	else
		reportWindow:show()
	end
end

function hide()
	g_client.setInputLockWidget(nil)
	reportWindow:hide()
end

function show()
	g_client.setInputLockWidget(reportWindow)
	reportWindow:show()
end

function loadReportBot()
	local var_7_0 = "/data/json/report-bot.json"

	if g_resources.fileExists(var_7_0) then
		local var_7_1, var_7_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_7_0))
		end)

		if not var_7_1 then
			return g_logger.error("Error while reading report file. Details: " .. var_7_2)
		end

		ReportSystemMacro = var_7_2
	end
end

function loadReportName()
	local var_9_0 = "/data/json/report-name.json"

	if g_resources.fileExists(var_9_0) then
		local var_9_1, var_9_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_9_0))
		end)

		if not var_9_1 then
			return g_logger.error("Error while reading report file. Details: " .. var_9_2)
		end

		ReportSystemName = var_9_2
	end
end

function loadReportStatement()
	local var_11_0 = "/data/json/report-statement.json"

	if g_resources.fileExists(var_11_0) then
		local var_11_1, var_11_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_11_0))
		end)

		if not var_11_1 then
			return g_logger.error("Error while reading report file. Details: " .. var_11_2)
		end

		ReportSystemStatement = var_11_2
	end
end

function loadReportText()
	local var_13_0 = "/data/json/report-text.json"

	if g_resources.fileExists(var_13_0) then
		local var_13_1, var_13_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_13_0))
		end)

		if not var_13_1 then
			return g_logger.error("Error while reading report file. Details: " .. var_13_2)
		end

		ReportSystemText = var_13_2
	end
end
