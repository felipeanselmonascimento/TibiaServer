local var_0_0

function init()
	var_0_0 = g_ui.displayUI("client_init")

	connect(g_app, {
		onRun = onLoad
	})
end

function onLoad()
	var_0_0:hide()
end

function terminate()
	disconnect(g_app, {
		onRun = onLoad
	})
end
