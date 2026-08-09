local var_0_0

function init()
	var_0_0 = g_ui.displayUI("compendium")

	hide()
end

function terminate()
	g_client.setInputLockWidget(nil)
	var_0_0:destroy()
end

function hide()
	var_0_0:hide()
	g_client.setInputLockWidget(nil)
end

function show()
	var_0_0:show(true)
	var_0_0:focus()
	g_client.setInputLockWidget(var_0_0)
end
