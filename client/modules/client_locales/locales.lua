dofile("neededtranslations")

local var_0_0 = "en"
local var_0_1
local var_0_2
local var_0_3 = {}

function createWindow()
	localesWindow = g_ui.displayUI("locales")

	local var_1_0 = localesWindow:getChildById("localesPanel")
	local var_1_1 = var_1_0:getLayout()
	local var_1_2 = var_1_1:getCellSpacing()
	local var_1_3 = var_1_1:getCellSize()
	local var_1_4 = 0

	for iter_1_0, iter_1_1 in pairs(var_0_1) do
		local var_1_5 = g_ui.createWidget("LocalesButton", var_1_0)

		var_1_5:setImageSource("/images/flags/" .. iter_1_0 .. "")
		var_1_5:setText(iter_1_1.languageName)

		function var_1_5.onClick()
			selectFirstLocale(iter_1_0)
		end

		var_1_4 = var_1_4 + 1
	end

	local var_1_6 = math.max(1, math.min(var_1_4, 3))

	var_1_0:setWidth(var_1_3.width * var_1_6 + var_1_2 * (var_1_6 - 1))
	addEvent(function()
		addEvent(function()
			localesWindow:raise()
			localesWindow:focus()
		end)
	end)
end

function selectFirstLocale(arg_5_0)
	if localesWindow then
		localesWindow:destroy()

		localesWindow = nil
	end

	if setLocale(arg_5_0) then
		g_modules.reloadModules()
	end

	g_settings.save()
end

function init()
	var_0_1 = {}

	installLocales("/locales")

	local var_6_0 = g_settings.get("locale", "false")

	if var_6_0 ~= "false" and setLocale(var_6_0) then
		pdebug("Using configured locale: " .. var_6_0)
	else
		setLocale(var_0_0)
	end
end

function terminate()
	var_0_1 = nil
	var_0_2 = nil
end

function generateNewTranslationTable(arg_8_0)
	local var_8_0 = var_0_1[arg_8_0]

	for iter_8_0, iter_8_1 in pairs(neededTranslations) do
		local var_8_1 = var_8_0.translation[iter_8_1]

		iter_8_1 = iter_8_1:gsub("\n", "\\n")
		iter_8_1 = iter_8_1:gsub("\t", "\\t")
		iter_8_1 = iter_8_1:gsub("\"", "\\\"")

		if var_8_1 then
			var_8_1 = var_8_1:gsub("\n", "\\n")
			var_8_1 = var_8_1:gsub("\t", "\\t")
			var_8_1 = var_8_1:gsub("\"", "\\\"")
		end

		if not var_8_1 then
			print("    [\"" .. iter_8_1 .. "\"]" .. " = false,")
		else
			print("    [\"" .. iter_8_1 .. "\"]" .. " = \"" .. var_8_1 .. "\",")
		end
	end
end

function installLocale(arg_9_0)
	if not arg_9_0 or not arg_9_0.name then
		error("Unable to install locale.")
	end

	if _G.allowedLocales and not _G.allowedLocales[arg_9_0.name] then
		return
	end

	if arg_9_0.name ~= var_0_0 then
		local var_9_0 = {}

		for iter_9_0, iter_9_1 in pairs(neededTranslations) do
			if arg_9_0.translation[iter_9_1] == nil then
				var_9_0[#var_9_0 + 1] = iter_9_1
			end
		end

		if #var_9_0 > 0 then
			pdebug("Locale '" .. arg_9_0.name .. "' is missing " .. #var_9_0 .. " translations.")

			for iter_9_2, iter_9_3 in pairs(var_9_0) do
				pdebug("[\"" .. iter_9_3 .. "\"] = \"\",")
			end
		end
	end

	local var_9_1 = var_0_1[arg_9_0.name]

	if var_9_1 then
		for iter_9_4, iter_9_5 in pairs(arg_9_0.translation) do
			var_9_1.translation[iter_9_4] = iter_9_5
		end
	else
		var_0_1[arg_9_0.name] = arg_9_0
	end
end

function installLocales(arg_10_0)
	dofiles(arg_10_0)
end

function setLocale(arg_11_0)
	local var_11_0 = var_0_1[arg_11_0]

	if var_11_0 == var_0_2 then
		return
	end

	if not var_11_0 then
		pwarning("Locale " .. arg_11_0 .. " does not exist.")

		return false
	end

	var_0_2 = var_11_0

	g_settings.set("locale", arg_11_0)

	if onLocaleChanged then
		onLocaleChanged(arg_11_0)
	end

	return true
end

function getInstalledLocales()
	return var_0_1
end

function getCurrentLocale()
	return var_0_2
end

function _G.tr(arg_14_0, ...)
	if not var_0_2 then
		return arg_14_0
	end

	if tonumber(arg_14_0) and var_0_2.formatNumbers then
		local var_14_0 = tostring(arg_14_0):split(".")
		local var_14_1 = ""
		local var_14_2 = var_14_0[1]:reverse()

		for iter_14_0 = 1, #var_14_2 do
			var_14_1 = var_14_1 .. var_14_2:sub(iter_14_0, iter_14_0)

			if iter_14_0 % 3 == 0 and iter_14_0 ~= #var_14_2 then
				var_14_1 = var_14_1 .. var_0_2.thousandsSeperator
			end
		end

		if var_14_0[2] then
			var_14_1 = var_14_0[2] .. var_0_2.decimalSeperator .. var_14_1
		end

		return var_14_1:reverse()
	end

	arg_14_0 = tostring(arg_14_0)

	local var_14_3 = var_0_2.translation
	local var_14_4 = var_14_3[arg_14_0]

	if var_14_4 then
		return string.format(var_14_4, ...)
	end

	for iter_14_1, iter_14_2 in pairs(var_14_3) do
		if type(iter_14_1) == "string" and iter_14_1:find("%(") then
			local var_14_5 = {
				arg_14_0:match(iter_14_1)
			}

			if #var_14_5 > 0 then
				for iter_14_3, iter_14_4 in ipairs(var_14_5) do
					var_14_5[iter_14_3] = tr(iter_14_4)
				end

				return iter_14_2:gsub("%%(%d)", function(arg_15_0)
					return var_14_5[tonumber(arg_15_0)] or ""
				end)
			end
		end
	end

	if var_0_2.name ~= var_0_0 and not var_0_3[arg_14_0] then
		pdebug("Unable to translate: \"" .. arg_14_0 .. "\"")

		var_0_3[arg_14_0] = true
	end

	return string.format(arg_14_0, ...)
end
