rvreasons = {}
rvreasons[1] = tr("1a) Offensive Name")
rvreasons[2] = tr("1b) Invalid Name Format")
rvreasons[3] = tr("1c) Unsuitable Name")
rvreasons[4] = tr("1d) Name Inciting Rule Violation")
rvreasons[5] = tr("2a) Offensive Statement")
rvreasons[6] = tr("2b) Spamming")
rvreasons[7] = tr("2c) Illegal Advertising")
rvreasons[8] = tr("2d) Off-Topic Public Statement")
rvreasons[9] = tr("2e) Non-English Public Statement")
rvreasons[10] = tr("2f) Inciting Rule Violation")
rvreasons[11] = tr("3a) Bug Abuse")
rvreasons[12] = tr("3b) Game Weakness Abuse")
rvreasons[13] = tr("3c) Using Unofficial Software to Play")
rvreasons[14] = tr("3d) Hacking")
rvreasons[15] = tr("3e) Multi-Clienting")
rvreasons[16] = tr("3f) Account Trading or Sharing")
rvreasons[17] = tr("4a) Threatening Gamemaster")
rvreasons[18] = tr("4b) Pretending to Have Influence on Rule Enforcement")
rvreasons[19] = tr("4c) False Report to Gamemaster")
rvreasons[20] = tr("Destructive Behaviour")
rvreasons[21] = tr("Excessive Unjustified Player Killing")
rvactions = {}
rvactions[0] = tr("Notation")
rvactions[1] = tr("Name Report")
rvactions[2] = tr("Banishment")
rvactions[3] = tr("Name Report + Banishment")
rvactions[4] = tr("Banishment + Final Warning")
rvactions[5] = tr("Name Report + Banishment + Final Warning")
rvactions[6] = tr("Statement Report")
ruleViolationWindow = nil
reasonsTextList = nil
actionsTextList = nil

function init()
	connect(g_game, {
		onGMActions = loadReasons
	})

	ruleViolationWindow = g_ui.displayUI("ruleviolation")

	ruleViolationWindow:setVisible(false)

	reasonsTextList = ruleViolationWindow:getChildById("reasonList")
	actionsTextList = ruleViolationWindow:getChildById("actionList")

	g_keyboard.bindKeyDown("Ctrl+Y", function()
		show()
	end)

	if g_game.isOnline() then
		loadReasons()
	end
end

function terminate()
	disconnect(g_game, {
		onGMActions = loadReasons
	})
	g_keyboard.unbindKeyDown("Ctrl+Y")
	ruleViolationWindow:destroy()
end

function hasWindowAccess()
	return reasonsTextList:getChildCount() > 0
end

function loadReasons()
	reasonsTextList:destroyChildren()
	actionsTextList:destroyChildren()

	local var_5_0 = g_game.getGMActions()

	for iter_5_0, iter_5_1 in pairs(var_5_0) do
		local var_5_1 = g_ui.createWidget("RVListLabel", reasonsTextList)

		var_5_1.onFocusChange = onSelectReason

		var_5_1:insertLuaCall("onFocusChange")
		var_5_1:setText(rvreasons[iter_5_0])

		var_5_1.reasonId = iter_5_0
		var_5_1.actionFlags = iter_5_1
	end

	if not hasWindowAccess() and ruleViolationWindow:isVisible() then
		hide()
	end
end

function show(arg_6_0, arg_6_1)
	if g_game.isOnline() and hasWindowAccess() then
		if arg_6_0 then
			ruleViolationWindow:getChildById("nameText"):setText(arg_6_0)
		end

		if arg_6_1 then
			ruleViolationWindow:getChildById("statementText"):setText(arg_6_1)
		end

		ruleViolationWindow:show()
		ruleViolationWindow:raise()
		ruleViolationWindow:focus()
		ruleViolationWindow:getChildById("commentText"):focus()
	end
end

function hide()
	ruleViolationWindow:hide()
	clearForm()
end

function onSelectReason(arg_8_0, arg_8_1)
	if arg_8_0.actionFlags and arg_8_1 then
		actionsTextList:destroyChildren()

		for iter_8_0 = 0, #rvactions do
			local var_8_0 = rvactions[iter_8_0]

			if bit32.band(arg_8_0.actionFlags, math.pow(2, iter_8_0)) > 0 then
				local var_8_1 = g_ui.createWidget("RVListLabel", actionsTextList)

				var_8_1:setText(var_8_0)

				var_8_1.actionId = iter_8_0
			end
		end
	end
end

function report()
	local var_9_0 = reasonsTextList:getFocusedChild()

	if not var_9_0 then
		displayErrorBox(tr("Error"), tr("You must select a reason."))

		return
	end

	local var_9_1 = actionsTextList:getFocusedChild()

	if not var_9_1 then
		displayErrorBox(tr("Error"), tr("You must select an action."))

		return
	end

	local var_9_2 = ruleViolationWindow:getChildById("nameText"):getText()
	local var_9_3 = var_9_0.reasonId
	local var_9_4 = var_9_1.actionId
	local var_9_5 = ruleViolationWindow:getChildById("commentText"):getText()
	local var_9_6 = ruleViolationWindow:getChildById("statementText"):getText()
	local var_9_7 = 0
	local var_9_8 = ruleViolationWindow:getChildById("ipBanCheckBox"):isChecked()

	if var_9_4 == 6 and var_9_6 == "" then
		displayErrorBox(tr("Error"), tr("No statement has been selected."))
	elseif var_9_5 == "" then
		displayErrorBox(tr("Error"), tr("You must enter a comment."))
	else
		g_game.reportRuleViolation(var_9_2, var_9_3, var_9_4, var_9_5, var_9_6, var_9_7, var_9_8)
		hide()
	end
end

function clearForm()
	ruleViolationWindow:getChildById("nameText"):clearText()
	ruleViolationWindow:getChildById("commentText"):clearText()
	ruleViolationWindow:getChildById("statementText"):clearText()
	ruleViolationWindow:getChildById("ipBanCheckBox"):setChecked(false)
end
