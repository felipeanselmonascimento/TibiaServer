function init()
	camViewerWindow = g_ui.displayUI("client_camviewer")

	camViewerWindow:hide()

	availableCamsList = camViewerWindow.contentPanel:getChildById("availableCams")

	connect(g_game, {
		onRecordEnd = onRecordEnd
	})
end

function show()
	load()
	camViewerWindow:show(true)
	camViewerWindow:raise()
	camViewerWindow:focus()
end

function toggle()
	if camViewerWindow:isVisible() then
		hide()

		return
	end

	load()
	show()
	camViewerWindow:focus()
end

function hide()
	camViewerWindow:hide()
end

function onRecordEnd()
	modules.client_login.EnterGame.show()
end

function load()
	local var_6_0 = {}
	local var_6_1 = 0
	local var_6_2 = g_resources.listDirectoryFiles("/records", false, true)

	for iter_6_0, iter_6_1 in ipairs(var_6_2) do
		var_6_1 = var_6_1 + 1
		var_6_0[var_6_1] = iter_6_1
	end

	local var_6_3 = {}

	availableCamsList:destroyChildren()

	if not table.empty(var_6_0) then
		var_6_3 = var_6_0
	end

	if not table.empty(var_6_3) then
		for iter_6_2, iter_6_3 in pairs(var_6_3) do
			local var_6_4 = formatCamName(iter_6_3)
			local var_6_5 = g_ui.createWidget("CamListLabel", availableCamsList)

			var_6_5:setText(short_text(var_6_4, 34))

			var_6_5.camName = iter_6_3
		end
	end
end

function formatCamName(arg_7_0)
	local var_7_0 = string.match(arg_7_0, "(.-)%..+$")
	local var_7_1, var_7_2, var_7_3, var_7_4, var_7_5, var_7_6, var_7_7, var_7_8 = string.match(var_7_0, "(.-)_(.-)_(%d%d%d%d)(%d%d)(%d%d)(%d%d)(%d%d)(%d%d)")

	if var_7_1 and var_7_2 and var_7_3 and var_7_4 and var_7_5 and var_7_6 and var_7_7 then
		return (string.format("%s | %s [%s/%s/%s | %s:%s]", var_7_1, var_7_2, var_7_5, var_7_4, var_7_3, var_7_6, var_7_7))
	else
		return var_7_0
	end
end

function renameCam()
	if not availableCamsList:getFocusedChild() then
		displayErrorBox(tr("Error"), tr("You must select a recording to rename."))

		return
	end
end

function deleteCam()
	local var_9_0 = availableCamsList:getFocusedChild()

	if not var_9_0 then
		displayErrorBox(tr("Error"), tr("You must select a recording to delete."))

		return
	end

	local var_9_1 = var_9_0.camName
	local var_9_2 = "Are you sure you want to delete this recording?"

	local function var_9_3()
		check:destroy()
		g_resources.deleteFile("/records/" .. var_9_1)
		load()
	end

	local function var_9_4()
		check:destroy()
	end

	check = displayGeneralBox(tr("Confirm Deletion"), var_9_2, {
		{
			text = tr("Yes"),
			callback = var_9_3
		},
		{
			text = tr("No"),
			callback = var_9_4
		}
	}, var_9_3, var_9_4)
end

function playCam()
	local var_12_0 = availableCamsList:getFocusedChild()

	if not var_12_0 then
		errorBox = displayErrorBox(tr("Error"), tr("You must select a reason."))

		function errorBox.onOk()
			errorBox = nil

			modules.client_login.EnterGame.show()
		end

		return
	end

	local var_12_1 = var_12_0.camName

	g_settings.setNode("things", {})
	g_game.playRecord(var_12_1)
end
