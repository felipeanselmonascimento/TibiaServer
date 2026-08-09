local var_0_0 = "exception.dmp"

function init()
	if g_resources.fileExists(var_0_0) then
		local var_1_0 = g_resources.readFileContents(var_0_0)
		local var_1_1 = g_logger.getLastLog()

		HTTP.post(Services.crash, {
			version = APP_VERSION,
			build = g_app.getVersion(),
			os = g_app.getOs(),
			platform = g_window.getPlatformType(),
			crash = base64.encode(var_1_0),
			log = base64.encode(var_1_1)
		}, function(arg_2_0, arg_2_1)
			if arg_2_1 then
				return g_logger.error("Error while reporting crash report: " .. arg_2_1)
			end

			g_resources.deleteFile(var_0_0)
		end)
	end
end
