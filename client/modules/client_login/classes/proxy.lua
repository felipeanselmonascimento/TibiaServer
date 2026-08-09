if not Proxy then
	Proxy = {
		host = "",
		priority = 0,
		port = 0
	}
end

function Proxy.new(arg_1_0, arg_1_1)
	local var_1_0 = setmetatable({}, {
		__index = arg_1_0
	})

	var_1_0.host = arg_1_1.host or arg_1_0.host
	var_1_0.port = arg_1_1.port or arg_1_0.port
	var_1_0.priority = arg_1_1.priority or arg_1_0.priority

	return var_1_0
end

function Proxy.getPort(arg_2_0)
	return arg_2_0.port
end

function Proxy.getHost(arg_3_0)
	return arg_3_0.host
end

function Proxy.getPriority(arg_4_0)
	return arg_4_0.priority
end

function Proxy.setPort(arg_5_0, arg_5_1)
	arg_5_0.port = arg_5_1
end

if not Proxies then
	Proxies = {
		currentPort = 0,
		proxyList = {}
	}
end

function Proxies.loadProxyConfig(arg_6_0, arg_6_1)
	g_proxy.clear()

	arg_6_0.currentPort = 0
	arg_6_0.proxyList = {}

	if not arg_6_1 or not arg_6_1.proxies then
		return
	end

	for iter_6_0, iter_6_1 in pairs(arg_6_1.proxies) do
		local var_6_0 = Proxy:new(iter_6_1)

		arg_6_0.proxyList[var_6_0.host] = var_6_0
		arg_6_0.currentPort = var_6_0.port

		g_proxy.addProxy(var_6_0:getHost(), var_6_0:getPort(), var_6_0:getPriority())
	end
end

function Proxies.changePort(arg_7_0, arg_7_1)
	g_proxy.clear()

	local var_7_0 = arg_7_1:getProtectedPort()
	local var_7_1 = arg_7_0.proxyList

	if #arg_7_1:getProxies() ~= 0 then
		var_7_1 = arg_7_1:getProxies()
	end

	for iter_7_0, iter_7_1 in pairs(var_7_1) do
		if type(iter_7_1) == "table" and iter_7_1:getPort() > 0 then
			iter_7_1:setPort(var_7_0)
			g_proxy.addProxy(iter_7_1:getHost(), iter_7_1:getPort(), iter_7_1:getPriority())
		end
	end
end
