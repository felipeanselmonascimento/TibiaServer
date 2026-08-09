HTTP = {
	imageId = 1000,
	agent = "Mozilla/5.0",
	websocketTimeout = 15,
	timeout = 5,
	images = {},
	operations = {}
}

function HTTP.get(arg_1_0, arg_1_1, arg_1_2)
	if not g_http or not g_http.get then
		return error("HTTP.get is not supported")
	end

	arg_1_2 = arg_1_2 or {}

	local var_1_0 = g_http.get(arg_1_0, HTTP.timeout, arg_1_2)

	HTTP.operations[var_1_0] = {
		type = "get",
		url = arg_1_0,
		callback = arg_1_1
	}

	return var_1_0
end

function HTTP.getJSON(arg_2_0, arg_2_1, arg_2_2)
	if not g_http or not g_http.get then
		return error("HTTP.getJSON is not supported")
	end

	arg_2_2 = arg_2_2 or {}
	arg_2_2.Accept = "application/json"

	local var_2_0 = g_http.get(arg_2_0, HTTP.timeout, arg_2_2)

	HTTP.operations[var_2_0] = {
		json = true,
		type = "get",
		url = arg_2_0,
		callback = arg_2_1
	}

	return var_2_0
end

function HTTP.post(arg_3_0, arg_3_1, arg_3_2, arg_3_3)
	if not g_http or not g_http.post then
		return error("HTTP.post is not supported")
	end

	if type(arg_3_1) == "table" then
		arg_3_1 = json.encode(arg_3_1)
	end

	arg_3_3 = arg_3_3 or {}

	local var_3_0 = g_http.post(arg_3_0, arg_3_1, HTTP.timeout, arg_3_3)

	HTTP.operations[var_3_0] = {
		type = "post",
		url = arg_3_0,
		callback = arg_3_2
	}

	return var_3_0
end

function HTTP.postJSON(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	if not g_http or not g_http.post then
		return error("HTTP.postJSON is not supported")
	end

	if type(arg_4_1) == "table" then
		arg_4_1 = json.encode(arg_4_1)
	end

	arg_4_3 = arg_4_3 or {}
	arg_4_3.Accept = "application/json"
	arg_4_3["Content-Type"] = "application/json"

	local var_4_0 = g_http.post(arg_4_0, arg_4_1, HTTP.timeout, arg_4_3)

	HTTP.operations[var_4_0] = {
		json = true,
		type = "post",
		url = arg_4_0,
		callback = arg_4_2
	}

	return var_4_0
end

function HTTP.download(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4)
	if not g_http or not g_http.download then
		return error("HTTP.download is not supported")
	end

	arg_5_4 = arg_5_4 or {}

	local var_5_0 = g_http.download(arg_5_0, arg_5_1, HTTP.timeout, arg_5_4)

	HTTP.operations[var_5_0] = {
		type = "download",
		url = arg_5_0,
		file = arg_5_1,
		callback = arg_5_2,
		progressCallback = arg_5_3
	}

	return var_5_0
end

function HTTP.downloadImage(arg_6_0, arg_6_1, arg_6_2)
	if not g_http or not g_http.download then
		return error("HTTP.downloadImage is not supported")
	end

	if HTTP.images[arg_6_0] ~= nil then
		if arg_6_1 then
			arg_6_1("/downloads/" .. HTTP.images[arg_6_0], nil)
		end

		return
	end

	local var_6_0 = "autoimage_" .. HTTP.imageId .. ".png"

	HTTP.imageId = HTTP.imageId + 1
	arg_6_2 = arg_6_2 or {}

	local var_6_1 = g_http.download(arg_6_0, var_6_0, HTTP.timeout, arg_6_2)

	HTTP.operations[var_6_1] = {
		type = "image",
		url = arg_6_0,
		file = var_6_0,
		callback = arg_6_1
	}

	return var_6_1
end

function HTTP.downloadConditionalImage(arg_7_0, arg_7_1, arg_7_2, arg_7_3)
	if not g_http or not g_http.download then
		return error("HTTP.downloadImage is not supported")
	end

	if HTTP.images[arg_7_0] ~= nil then
		if arg_7_2 then
			arg_7_2("/downloads/" .. HTTP.images[arg_7_0], nil)
		end

		return
	end

	local var_7_0 = "autoimage_" .. HTTP.imageId .. ".png"

	if arg_7_1.id then
		var_7_0 = "autoimage_" .. arg_7_1.id .. ".png"
	end

	if type(arg_7_1) == "table" then
		arg_7_1 = json.encode(arg_7_1)
	end

	arg_7_3 = arg_7_3 or {}
	HTTP.imageId = HTTP.imageId + 1

	local var_7_1 = g_http.download(arg_7_0, var_7_0, arg_7_1, HTTP.timeout, arg_7_3)

	HTTP.operations[var_7_1] = {
		type = "image",
		imageid = arg_7_1.id,
		url = arg_7_0,
		file = var_7_0,
		callback = arg_7_2
	}

	return var_7_1
end

function HTTP.webSocket(arg_8_0, arg_8_1, arg_8_2, arg_8_3)
	if not g_http or not g_http.ws then
		return error("WebSocket is not supported")
	end

	if not arg_8_2 or arg_8_2 < 1 then
		arg_8_2 = HTTP.websocketTimeout
	end

	local var_8_0 = g_http.ws(arg_8_0, arg_8_2)

	HTTP.operations[var_8_0] = {
		type = "ws",
		json = arg_8_3,
		url = arg_8_0,
		callbacks = arg_8_1
	}

	return {
		id = var_8_0,
		url = arg_8_0,
		close = function()
			g_http.wsClose(var_8_0)
		end,
		send = function(arg_10_0)
			if type(arg_10_0) == "table" then
				arg_10_0 = json.encode(arg_10_0)
			end

			g_http.wsSend(var_8_0, arg_10_0)
		end
	}
end

HTTP.WebSocket = HTTP.webSocket

function HTTP.webSocketJSON(arg_11_0, arg_11_1, arg_11_2)
	return HTTP.webSocket(arg_11_0, arg_11_1, arg_11_2, true)
end

HTTP.WebSocketJSON = HTTP.webSocketJSON

function HTTP.cancel(arg_12_0)
	if not g_http or not g_http.cancel then
		return
	end

	HTTP.operations[arg_12_0] = nil

	return g_http.cancel(arg_12_0)
end

function HTTP.onGet(arg_13_0, arg_13_1, arg_13_2, arg_13_3)
	local var_13_0 = HTTP.operations[arg_13_0]

	if not var_13_0 then
		return
	end

	if arg_13_2 == "" then
		arg_13_2 = nil
	end

	if arg_13_3 and arg_13_3.error == "" then
		arg_13_3.error = nil
	end

	local var_13_1 = arg_13_3 and arg_13_3.body or ""

	arg_13_2 = arg_13_3 and arg_13_3.error or arg_13_2

	if var_13_0.json then
		local var_13_2 = #var_13_1 > 0 and var_13_1 or "null"
		local var_13_3, var_13_4 = pcall(json.decode, var_13_2)

		if var_13_3 then
			var_13_1 = var_13_4
		else
			arg_13_2 = "JSON ERROR: " .. var_13_4

			if #var_13_1 > 0 then
				arg_13_2 = arg_13_2 .. " (" .. var_13_1:sub(1, 100) .. ")"
			end
		end
	end

	if var_13_0.callback then
		var_13_0.callback(var_13_1, arg_13_2, arg_13_3)
	end

	HTTP.operations[arg_13_0] = nil
end

function HTTP.onGetProgress(arg_14_0, arg_14_1, arg_14_2)
	if HTTP.operations[arg_14_0] == nil then
		return
	end
end

function HTTP.onPost(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
	local var_15_0 = HTTP.operations[arg_15_0]

	if not var_15_0 then
		return
	end

	if arg_15_2 == "" then
		arg_15_2 = nil
	end

	if arg_15_3 and arg_15_3.error == "" then
		arg_15_3.error = nil
	end

	local var_15_1 = arg_15_3 and arg_15_3.body or ""

	arg_15_2 = arg_15_3 and arg_15_3.error or arg_15_2

	if var_15_0.json then
		local var_15_2 = #var_15_1 > 0 and var_15_1 or "null"
		local var_15_3, var_15_4 = pcall(json.decode, var_15_2)

		if var_15_3 then
			var_15_1 = var_15_4
		else
			arg_15_2 = "JSON ERROR: " .. var_15_4

			if #var_15_1 > 0 then
				arg_15_2 = arg_15_2 .. " (" .. var_15_1:sub(1, 100) .. ")"
			end
		end
	end

	if var_15_0.callback then
		var_15_0.callback(var_15_1, arg_15_2, arg_15_3)
	end

	HTTP.operations[arg_15_0] = nil
end

function HTTP.onPostProgress(arg_16_0, arg_16_1, arg_16_2)
	if HTTP.operations[arg_16_0] == nil then
		return
	end
end

function HTTP.onDownload(arg_17_0, arg_17_1, arg_17_2, arg_17_3, arg_17_4)
	local var_17_0 = HTTP.operations[arg_17_0]

	if var_17_0 == nil then
		return
	end

	if arg_17_2 and arg_17_2:len() == 0 then
		arg_17_2 = nil
	end

	if var_17_0.callback then
		if var_17_0.type == "image" then
			if not arg_17_2 then
				if not string.find(arg_17_1, "8081") then
					HTTP.images[arg_17_1] = arg_17_3
				elseif var_17_0.imageid then
					HTTP.images[var_17_0.imageid] = arg_17_3
				end
			end

			var_17_0.callback("/downloads/" .. arg_17_3, arg_17_2)
		else
			var_17_0.callback(arg_17_3, arg_17_4, arg_17_2)
		end
	end

	HTTP.operations[arg_17_0] = nil
end

function HTTP.onDownloadProgress(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	local var_18_0 = HTTP.operations[arg_18_0]

	if var_18_0 == nil then
		return
	end

	if var_18_0.progressCallback then
		var_18_0.progressCallback(arg_18_2, arg_18_3)
	end
end

function HTTP.onWsOpen(arg_19_0, arg_19_1)
	local var_19_0 = HTTP.operations[arg_19_0]

	if var_19_0 == nil then
		return
	end

	if var_19_0.callbacks.onOpen then
		var_19_0.callbacks.onOpen(arg_19_1, arg_19_0)
	end
end

function HTTP.onWsMessage(arg_20_0, arg_20_1)
	local var_20_0 = HTTP.operations[arg_20_0]

	if var_20_0 == nil then
		return
	end

	if var_20_0.callbacks.onMessage then
		if var_20_0.json then
			if arg_20_1:len() == 0 then
				arg_20_1 = "null"
			end

			local var_20_1, var_20_2 = pcall(function()
				return json.decode(arg_20_1)
			end)
			local var_20_3

			if not var_20_1 then
				var_20_3 = "JSON ERROR: " .. var_20_2

				if arg_20_1 and arg_20_1:len() > 0 then
					var_20_3 = var_20_3 .. " (" .. arg_20_1:sub(1, 100) .. ")"
				end
			end

			if var_20_3 then
				if var_20_0.callbacks.onError then
					var_20_0.callbacks.onError(var_20_3, arg_20_0)
				end
			else
				var_20_0.callbacks.onMessage(var_20_2, arg_20_0)
			end
		else
			var_20_0.callbacks.onMessage(arg_20_1, arg_20_0)
		end
	end
end

function HTTP.onWsClose(arg_22_0, arg_22_1)
	local var_22_0 = HTTP.operations[arg_22_0]

	if var_22_0 == nil then
		return
	end

	if var_22_0.callbacks.onClose then
		var_22_0.callbacks.onClose(arg_22_1, arg_22_0)
	end

	HTTP.operations[arg_22_0] = nil
end

function HTTP.onWsError(arg_23_0, arg_23_1)
	local var_23_0 = HTTP.operations[arg_23_0]

	if var_23_0 == nil then
		return
	end

	if var_23_0.callbacks.onError then
		var_23_0.callbacks.onError(arg_23_1, arg_23_0)
	end
end

connect(g_http, {
	onGet = HTTP.onGet,
	onGetProgress = HTTP.onGetProgress,
	onPost = HTTP.onPost,
	onPostProgress = HTTP.onPostProgress,
	onDownload = HTTP.onDownload,
	onDownloadProgress = HTTP.onDownloadProgress,
	onWsOpen = HTTP.onWsOpen,
	onWsMessage = HTTP.onWsMessage,
	onWsClose = HTTP.onWsClose,
	onWsError = HTTP.onWsError
})
g_http.setUserAgent(HTTP.agent)
