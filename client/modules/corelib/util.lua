function print(...)
	local var_1_0 = ""
	local var_1_1 = {
		...
	}
	local var_1_2 = #var_1_1 > 1

	for iter_1_0, iter_1_1 in ipairs(var_1_1) do
		var_1_0 = var_1_0 .. tostring(iter_1_1)

		if var_1_2 and iter_1_0 < #var_1_1 then
			var_1_0 = var_1_0 .. "    "
		end
	end

	g_logger.log(LogInfo, var_1_0)
end

function pinfo(arg_2_0)
	g_logger.log(LogInfo, arg_2_0)
end

function perror(arg_3_0)
	g_logger.log(LogError, arg_3_0)
end

function pwarning(arg_4_0)
	g_logger.log(LogWarning, arg_4_0)
end

pwarn = pwarning

function pdebug(arg_5_0)
	g_logger.log(LogDebug, arg_5_0)
end

function fatal(arg_6_0)
	g_logger.log(LogFatal, arg_6_0)
end

function exit()
	g_app.exit()
end

function quit()
	g_app.exit()
end

function connect(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	if __mprofAddCounter then
		__mprofAddCounter("connects", 1)
	end

	local var_9_0
	local var_9_1

	if type(arg_9_1) == "string" then
		var_9_0 = {
			[arg_9_1] = arg_9_2
		}
		var_9_1 = arg_9_3
	else
		var_9_0 = arg_9_1
		var_9_1 = arg_9_2
	end

	var_9_0 = var_9_0 or {}

	for iter_9_0, iter_9_1 in pairs(var_9_0) do
		if not arg_9_0[iter_9_0] then
			local var_9_2 = getmetatable(arg_9_0)

			if var_9_2 and type(arg_9_0) == "userdata" then
				arg_9_0[iter_9_0] = function(...)
					return signalcall(var_9_2[iter_9_0], ...)
				end
			end
		end

		if not arg_9_0[iter_9_0] then
			arg_9_0[iter_9_0] = iter_9_1
		elseif type(arg_9_0[iter_9_0]) == "function" then
			arg_9_0[iter_9_0] = {
				arg_9_0[iter_9_0]
			}
		end

		if type(iter_9_1) ~= "function" then
			perror(debug.traceback("unable to connect a non function value"))
		end

		if type(arg_9_0[iter_9_0]) == "table" then
			if var_9_1 then
				table.insert(arg_9_0[iter_9_0], 1, iter_9_1)
			else
				table.insert(arg_9_0[iter_9_0], #arg_9_0[iter_9_0] + 1, iter_9_1)
			end
		end
	end
end

function disconnect(arg_11_0, arg_11_1, arg_11_2)
	if arg_11_1 == nil then
		return true
	end

	local var_11_0

	if type(arg_11_1) == "string" then
		if arg_11_2 == nil then
			arg_11_0[arg_11_1] = nil

			return
		end

		var_11_0 = {
			[arg_11_1] = arg_11_2
		}
	elseif type(arg_11_1) == "table" then
		var_11_0 = arg_11_1
	else
		perror(debug.traceback("unable to disconnect"))
	end

	for iter_11_0, iter_11_1 in pairs(var_11_0) do
		if not arg_11_0[iter_11_0] then
			-- block empty
		elseif type(arg_11_0[iter_11_0]) == "function" then
			if arg_11_0[iter_11_0] == iter_11_1 then
				arg_11_0[iter_11_0] = nil
			end
		elseif type(arg_11_0[iter_11_0]) == "table" then
			local var_11_1 = false

			for iter_11_2, iter_11_3 in pairs(arg_11_0[iter_11_0]) do
				if iter_11_3 == iter_11_1 then
					var_11_1 = true

					table.remove(arg_11_0[iter_11_0], iter_11_2)

					if #arg_11_0[iter_11_0] == 1 then
						arg_11_0[iter_11_0] = arg_11_0[iter_11_0][1]
					end

					break
				end
			end

			-- Fallback destrutivo do RubinOT REMOVIDO (2026-08-27): quando a
			-- funcao pedida nao estava na tabela, isto apagava o campo INTEIRO,
			-- levando junto os handlers dos OUTROS modulos. Foi o que congelava
			-- o arco de vida/mana (e o updateSize do gameinterface): o
			-- "disconnect antes do connect" do game_levelreward no onGameStart
			-- apagava o onGeometryChange do mapPanel com whenMapResizeChange e
			-- updateSize dentro. Eles sabiam do perigo (a excecao do rootWidget
			-- abaixo era deles); agora disconnect de funcao nao-conectada e' um
			-- no-op para todo widget, como no corelib do mehah.
			--
			-- if type(arg_11_0) == "userdata" and arg_11_0:getId() == rootWidget:getId() then
			-- 	var_11_1 = true
			-- end
			--
			-- if not var_11_1 then
			-- 	arg_11_0[iter_11_0] = nil
			-- end
		end
	end
end

function newclass(arg_12_0)
	if not arg_12_0 then
		perror(debug.traceback("new class has no name."))
	end

	local var_12_0 = {}

	function var_12_0.internalCreate()
		local var_13_0 = {}

		for iter_13_0, iter_13_1 in pairs(var_12_0) do
			var_13_0[iter_13_0] = iter_13_1
		end

		return var_13_0
	end

	var_12_0.create = var_12_0.internalCreate
	var_12_0.__class = arg_12_0

	function var_12_0.getClassName()
		return arg_12_0
	end

	return var_12_0
end

function extends(arg_15_0, arg_15_1)
	if not arg_15_1 then
		perror(debug.traceback("extended class has no name."))
	end

	local var_15_0 = {}

	function var_15_0.internalCreate()
		local var_16_0 = arg_15_0.create()

		for iter_16_0, iter_16_1 in pairs(var_15_0) do
			var_16_0[iter_16_0] = iter_16_1
		end

		return var_16_0
	end

	var_15_0.create = var_15_0.internalCreate
	var_15_0.__class = arg_15_1

	function var_15_0.getClassName()
		return arg_15_1
	end

	return var_15_0
end

function runinsandbox(arg_18_0, ...)
	if type(arg_18_0) == "string" then
		arg_18_0, err = loadfile(resolvepath(arg_18_0, 2))

		if not arg_18_0 then
			error(err)
		end
	end

	local var_18_0 = {}
	local var_18_1 = getfenv(0)

	setmetatable(var_18_0, {
		__index = var_18_1
	})
	setfenv(0, var_18_0)
	setfenv(arg_18_0, var_18_0)
	arg_18_0(...)
	setfenv(0, var_18_1)

	return var_18_0
end

local function var_0_0(arg_19_0)
	local var_19_0 = g_modules.getModule(arg_19_0)

	if not var_19_0 then
		return "\n\tno module '" .. arg_19_0 .. "'"
	end

	return function()
		if not var_19_0:load() then
			error("unable to load required module " .. arg_19_0)
		end

		return var_19_0:getSandbox()
	end
end

table.insert(package.loaders, 1, var_0_0)

function import(arg_21_0)
	assert(type(arg_21_0) == "table")

	local var_21_0 = getfenv(2)

	for iter_21_0, iter_21_1 in pairs(arg_21_0) do
		var_21_0[iter_21_0] = iter_21_1
	end
end

function export(arg_22_0, arg_22_1)
	if arg_22_1 ~= nil then
		_G[arg_22_1] = arg_22_0
	else
		for iter_22_0, iter_22_1 in pairs(arg_22_0) do
			_G[iter_22_0] = iter_22_1
		end
	end
end

function unexport(arg_23_0)
	if type(arg_23_0) == "table" then
		for iter_23_0, iter_23_1 in pairs(arg_23_0) do
			_G[iter_23_1] = nil
		end
	else
		_G[arg_23_0] = nil
	end
end

function getfsrcpath(arg_24_0)
	arg_24_0 = arg_24_0 or 2

	local var_24_0 = debug.getinfo(1 + arg_24_0, "Sn")
	local var_24_1

	if var_24_0.short_src then
		var_24_1 = var_24_0.short_src:match("(.*)/.*")
	end

	if not var_24_1 then
		var_24_1 = "/"
	elseif var_24_1:sub(0, 1) ~= "/" then
		var_24_1 = "/" .. var_24_1
	end

	return var_24_1
end

function resolvepath(arg_25_0, arg_25_1)
	if not arg_25_0 then
		return nil
	end

	arg_25_1 = arg_25_1 or 1

	if arg_25_0 then
		if arg_25_0:sub(0, 1) ~= "/" then
			local var_25_0 = getfsrcpath(arg_25_1 + 1)

			if var_25_0:sub(#var_25_0) ~= "/" then
				var_25_0 = var_25_0 .. "/"
			end

			return var_25_0 .. arg_25_0
		else
			return arg_25_0
		end
	else
		local var_25_1 = getfsrcpath(arg_25_1 + 1)

		if var_25_1:sub(#var_25_1) ~= "/" then
			var_25_1 = var_25_1 .. "/"
		end

		return var_25_1
	end
end

function toboolean(arg_26_0)
	if type(arg_26_0) == "string" then
		arg_26_0 = arg_26_0:trim():lower()

		if arg_26_0 == "1" or arg_26_0 == "true" then
			return true
		end
	elseif type(arg_26_0) == "number" then
		if arg_26_0 == 1 then
			return true
		end
	elseif type(arg_26_0) == "boolean" then
		return arg_26_0
	end

	return false
end

function fromboolean(arg_27_0)
	if arg_27_0 then
		return "true"
	else
		return "false"
	end
end

function booleantonumber(arg_28_0)
	if arg_28_0 then
		return 1
	else
		return 0
	end
end

function numbertoboolean(arg_29_0)
	if arg_29_0 ~= 0 then
		return true
	else
		return false
	end
end

function protectedcall(arg_30_0, ...)
	local var_30_0, var_30_1 = pcall(arg_30_0, ...)

	if var_30_0 then
		return var_30_1
	end

	local var_30_2 = "lua"
	local var_30_3 = debug.getinfo(2, "Sl")

	if var_30_3 then
		var_30_2 = var_30_3.short_src .. ":" .. var_30_3.currentline
	end

	g_logger.error(debug.traceback("(protectedcall Lua Error): ") .. "\n" .. var_30_1 .. "\nOrigin: " .. var_30_2)

	return false
end

function signalcall(arg_31_0, ...)
	local var_31_0 = "lua"
	local var_31_1 = debug.getinfo(2, "Sl")

	if var_31_1 then
		var_31_0 = var_31_1.short_src .. ":" .. var_31_1.currentline
	end

	if type(arg_31_0) == "function" then
		local var_31_2, var_31_3 = pcall(arg_31_0, ...)

		if var_31_2 then
			return var_31_3
		else
			g_logger.error(debug.traceback("(function signalcall Lua Error): ") .. "\n" .. var_31_3 .. "\nOrigin: " .. var_31_0)
		end
	elseif type(arg_31_0) == "table" then
		for iter_31_0, iter_31_1 in pairs(arg_31_0) do
			local var_31_4, var_31_5 = pcall(iter_31_1, ...)

			if var_31_4 then
				if var_31_5 then
					return true
				end
			else
				g_logger.error(debug.traceback("(table signalcall Lua Error): ") .. "\n" .. var_31_5 .. "\nOrigin: " .. var_31_0)
			end
		end
	elseif arg_31_0 ~= nil then
		error("attempt to call a non function value")
	end

	return false
end

function tr(arg_32_0, ...)
	return string.format(arg_32_0, ...)
end

function getOppositeAnchor(arg_33_0)
	if arg_33_0 == AnchorLeft then
		return AnchorRight
	elseif arg_33_0 == AnchorRight then
		return AnchorLeft
	elseif arg_33_0 == AnchorTop then
		return AnchorBottom
	elseif arg_33_0 == AnchorBottom then
		return AnchorTop
	elseif arg_33_0 == AnchorVerticalCenter then
		return AnchorHorizontalCenter
	elseif arg_33_0 == AnchorHorizontalCenter then
		return AnchorVerticalCenter
	end

	return arg_33_0
end

function makesingleton(arg_34_0)
	local var_34_0 = {}

	if arg_34_0.getClassName then
		for iter_34_0, iter_34_1 in pairs(_G[arg_34_0:getClassName()]) do
			if type(iter_34_1) == "function" then
				var_34_0[iter_34_0] = function(...)
					return iter_34_1(arg_34_0, ...)
				end
			end
		end
	end

	return var_34_0
end

function comma_value(arg_36_0)
	local var_36_0 = arg_36_0

	repeat
		var_36_0, k = string.gsub(var_36_0, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0

	return var_36_0
end

function countTableElements(arg_37_0)
	local var_37_0 = 0

	for iter_37_0 in pairs(arg_37_0) do
		var_37_0 = var_37_0 + 1
	end

	return var_37_0
end

function getValues(arg_38_0)
	if type(arg_38_0) ~= "table" then
		return {}
	end

	local var_38_0 = {}

	for iter_38_0, iter_38_1 in pairs(arg_38_0) do
		table.insert(var_38_0, iter_38_1)
	end

	return var_38_0
end

function convertGold(arg_39_0, arg_39_1)
	local var_39_0 = 0

	if arg_39_1 and arg_39_0 > 9999999999 then
		var_39_0 = 1
		arg_39_0 = math.floor(arg_39_0 / 1000)
	end

	local var_39_1 = arg_39_0

	repeat
		var_39_1, k = string.gsub(var_39_1, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0

	if var_39_0 == 1 then
		var_39_1 = var_39_1 .. " k"
	end

	return var_39_1
end

function convertLongGold(arg_40_0, arg_40_1, arg_40_2)
	local var_40_0 = false
	local var_40_1 = false
	local var_40_2 = 0

	if arg_40_2 and arg_40_0 >= 1000000 then
		arg_40_0 = math.floor(arg_40_0 / 1000000)
		var_40_2 = 1
	elseif arg_40_2 and arg_40_0 >= 10000 then
		arg_40_0 = math.floor(arg_40_0 / 1000)
		var_40_2 = 2
	elseif arg_40_1 and arg_40_0 > 10000000 then
		var_40_2 = 1
		arg_40_0 = math.floor(arg_40_0 / 1000000)
	elseif arg_40_1 and arg_40_0 > 1000000 then
		var_40_2 = 2
		arg_40_0 = math.floor(arg_40_0 / 1000)
	elseif arg_40_0 > 999999999 then
		var_40_2 = 1
		arg_40_0 = math.floor(arg_40_0 / 1000000)
	elseif arg_40_0 > 99999999 then
		var_40_2 = 2
		arg_40_0 = math.floor(arg_40_0 / 1000)
	end

	local var_40_3 = arg_40_0

	repeat
		var_40_3, k = string.gsub(var_40_3, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0

	if var_40_2 == 1 then
		var_40_3 = var_40_3 .. " kk"
	elseif var_40_2 == 2 then
		var_40_3 = var_40_3 .. " k"
	end

	return var_40_3
end

function getTotalMoney()
	return g_game.getLocalPlayer():getResourceValue(ResourceBank) + g_game.getLocalPlayer():getResourceValue(ResourceInventary)
end

function openPlataform(arg_42_0)
	local var_42_0 = arg_42_0:getId()

	if var_42_0 == "clickSitePassword" then
		g_platform.openUrl(Services.recoveryPassword)
	elseif var_42_0 == "clickSiteCreateAccount" then
		g_platform.openUrl(Services.createAccount)
	elseif var_42_0 == "logo" then
		g_platform.openUrl(Services.website)
	elseif var_42_0 == "getCoins" then
		g_platform.openUrl(Services.Coins)
	end
end

function numberToStr(arg_43_0)
	if arg_43_0 < 1000 then
		return tostring(arg_43_0)
	end

	return string.format("%.1f", arg_43_0 / 1000):gsub("%.?0+$", "") .. "k"
end

function aggresiveNumberToStr(arg_44_0)
	if arg_44_0 < 10000 then
		return tostring(arg_44_0)
	elseif arg_44_0 < 100000 then
		return string.format("%.0f", arg_44_0 / 1000) .. "k"
	elseif arg_44_0 < 1000000 then
		return string.format("%.0f", arg_44_0 / 1000) .. "k"
	else
		local var_44_0 = arg_44_0 / 1000000
		local var_44_1 = math.floor(var_44_0 * 10) / 10
		local var_44_2 = string.format("%.1f", var_44_1)

		if var_44_2:sub(-2) == ".0" then
			return var_44_2:sub(1, -3) .. "kk"
		else
			return var_44_2 .. "kk"
		end
	end
end

TypingAnimation = {
	instances = {}
}

function TypingAnimation.create(arg_45_0, arg_45_1)
	if arg_45_0.instances[arg_45_1] then
		arg_45_0:destroy(arg_45_1)
	end

	arg_45_0.instances[arg_45_1] = {
		speed = 50,
		currentIndex = 0,
		fullText = "",
		parsedText = {}
	}

	return arg_45_0.instances[arg_45_1]
end

function TypingAnimation.destroy(arg_46_0, arg_46_1)
	local var_46_0 = arg_46_0.instances[arg_46_1]

	if not var_46_0 then
		return
	end

	if var_46_0.event then
		removeEvent(var_46_0.event)
	end

	arg_46_0.instances[arg_46_1] = nil
end

function TypingAnimation.start(arg_47_0, arg_47_1, arg_47_2, arg_47_3, arg_47_4)
	local var_47_0 = arg_47_0:create(arg_47_1)

	var_47_0.targetLabel = arg_47_2
	var_47_0.fullText = arg_47_3
	var_47_0.currentIndex = 0
	var_47_0.speed = arg_47_4 or 50
	var_47_0.parsedText = arg_47_0:parseColorText(arg_47_3)

	arg_47_2:setText("")

	var_47_0.event = cycleEvent(function()
		arg_47_0:processAnimation(arg_47_1)
	end, var_47_0.speed)
end

function TypingAnimation.stop(arg_49_0, arg_49_1)
	arg_49_0:destroy(arg_49_1)
end

function TypingAnimation.hasEvent(arg_50_0, arg_50_1)
	return arg_50_0.instances[arg_50_1]
end

function TypingAnimation.parseColorText(arg_51_0, arg_51_1)
	local var_51_0 = {}
	local var_51_1 = 1
	local var_51_2
	local var_51_3 = {}

	while var_51_1 <= string.len(arg_51_1) do
		local var_51_4 = string.find(arg_51_1, "%[color=#[%w]+%]", var_51_1)

		if var_51_4 == var_51_1 then
			local var_51_5 = string.find(arg_51_1, "%]", var_51_4)
			local var_51_6 = string.sub(arg_51_1, var_51_4, var_51_5)

			var_51_2 = string.match(var_51_6, "#[%w]+")

			table.insert(var_51_3, var_51_2)

			var_51_1 = var_51_5 + 1
		elseif string.sub(arg_51_1, var_51_1, var_51_1 + 7) == "[/color]" then
			table.remove(var_51_3)

			var_51_2 = var_51_3[#var_51_3]
			var_51_1 = var_51_1 + 8
		else
			local var_51_7 = string.sub(arg_51_1, var_51_1, var_51_1)

			table.insert(var_51_0, {
				char = var_51_7,
				color = var_51_2
			})

			var_51_1 = var_51_1 + 1
		end
	end

	return var_51_0
end

function TypingAnimation.buildColoredText(arg_52_0, arg_52_1, arg_52_2)
	local var_52_0 = ""
	local var_52_1
	local var_52_2 = false

	for iter_52_0 = 1, math.min(arg_52_2, #arg_52_1) do
		local var_52_3 = arg_52_1[iter_52_0]

		if var_52_3.color ~= var_52_1 then
			if var_52_2 then
				var_52_0 = var_52_0 .. "[/color]"
				var_52_2 = false
			end

			if var_52_3.color then
				var_52_0 = var_52_0 .. "[color=" .. var_52_3.color .. "]"
				var_52_2 = true
				var_52_1 = var_52_3.color
			else
				var_52_1 = nil
			end
		end

		var_52_0 = var_52_0 .. var_52_3.char
	end

	if var_52_2 then
		var_52_0 = var_52_0 .. "[/color]"
	end

	return var_52_0
end

function TypingAnimation.processAnimation(arg_53_0, arg_53_1)
	local var_53_0 = arg_53_0.instances[arg_53_1]

	if not var_53_0 or not var_53_0.targetLabel or var_53_0.currentIndex >= #var_53_0.parsedText then
		arg_53_0:destroy(arg_53_1)

		return
	end

	var_53_0.currentIndex = var_53_0.currentIndex + 1

	local var_53_1 = arg_53_0:buildColoredText(var_53_0.parsedText, var_53_0.currentIndex)

	if var_53_0.targetLabel.setRichText then
		var_53_0.targetLabel:setRichText(var_53_1)
	else
		var_53_0.targetLabel:setText(var_53_1)
	end
end
