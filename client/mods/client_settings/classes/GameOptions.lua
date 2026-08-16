if not GameOptions then
	GameOptions = {
		loadedWindows = {},
		options = dofile("dataset.lua")
	}
	GameOptions.__index = GameOptions
end

function GameOptions.setLoadedWindow(arg_1_0, arg_1_1)
	arg_1_0.loadedWindows = arg_1_1
end

function GameOptions.getLoadedWindow(arg_2_0, arg_2_1)
	return arg_2_0.loadedWindows[arg_2_1]
end

function GameOptions.setupStart(arg_3_0)
	for iter_3_0, iter_3_1 in pairs(arg_3_0.options) do
		g_settings.setDefault(iter_3_0, iter_3_1.value)
	end

	g_logger.info("> All default options have been set.")
end

function GameOptions.loadSettings(arg_4_0)
	-- padrao novo dos arcos (2026-08-16): ligado, Small, 10%, 100%. One-shot:
	-- o loadSettings grava TODOS os defaults no primeiro boot, entao config
	-- existente ja tem os valores velhos salvos — forca o padrao novo uma vez;
	-- depois disso o que o jogador escolher sempre vence.
	if not g_settings.exists("arcsDefaultApplied") then
		g_settings.set("showHealthManaCircle", true)
		g_settings.set("sizeBox", 1)
		g_settings.set("distanceArc", 10)
		g_settings.set("opacityArc", 100)
		g_settings.set("arcsDefaultApplied", true)
	end

	for iter_4_0, iter_4_1 in pairs(arg_4_0.options) do
		-- chave nunca salva: manter o default do dataset. No engine nosso,
		-- getNumber/getBoolean de chave inexistente devolvem 0/false e isso
		-- sobrescrevia TODOS os defaults no primeiro boot (classicControl 1->0
		-- matava o mouse; displayNames true->false apagava os nomes).
		if not g_settings.exists(iter_4_0) then
			arg_4_0:setOption(iter_4_0, iter_4_1.value)
		elseif type(iter_4_1.value) == "boolean" then
			arg_4_0:setOption(iter_4_0, g_settings.getBoolean(iter_4_0))
		elseif type(iter_4_1.value) == "number" then
			arg_4_0:setOption(iter_4_0, g_settings.getNumber(iter_4_0))
		elseif type(iter_4_1.value) == "string" then
			arg_4_0:setOption(iter_4_0, g_settings.getString(iter_4_0))
		end
	end

	-- migracao: configs gravados antes do guard acima tem classicControl 0
	-- (valor invalido — o processMouseAction so aceita 1/2/3 e o mouse morre)
	if arg_4_0.options.classicControl and arg_4_0:getOption("classicControl") == 0 then
		arg_4_0:setOption("classicControl", 1)
	end

	g_logger.info("> All local options have been set.")
end

function GameOptions.getOption(arg_5_0, arg_5_1)
	if not arg_5_0.options[arg_5_1] then
		g_logger.error("[GameOptions::getOption] Option not found: " .. arg_5_1)
	end

	return arg_5_0.options[arg_5_1] and arg_5_0.options[arg_5_1].value or false
end

function GameOptions.getDataSet(arg_6_0, arg_6_1)
	return arg_6_0.options[arg_6_1]
end

function GameOptions.setOption(arg_7_0, arg_7_1, arg_7_2)
	if arg_7_0.options[arg_7_1].apply and not arg_7_0.options[arg_7_1].apply(arg_7_2) then
		g_logger.warning("Failed to apply option: " .. arg_7_1)

		return
	end

	arg_7_0.options[arg_7_1].value = arg_7_2

	g_settings.set(arg_7_1, arg_7_2)

	for iter_7_0, iter_7_1 in pairs(arg_7_0.loadedWindows) do
		local var_7_0 = iter_7_1:recursiveGetChildById(arg_7_1)

		if var_7_0 then
			if arg_7_1 == "antialiasing" then
				if arg_7_2 == 1 then
					var_7_0:setCurrentOption("None")

					break
				end

				if arg_7_2 == 2 then
					var_7_0:setCurrentOption("Antialiasing")

					break
				end

				if arg_7_2 == 3 then
					var_7_0:setCurrentOption("Smooth Retro")
				end

				break
			end

			if var_7_0:getStyle().__class == "UICheckBox" then
				var_7_0:setChecked(arg_7_2)

				break
			end

			if var_7_0:getStyle().__class == "UIScrollBar" then
				var_7_0:setValue(arg_7_2)

				break
			end

			if var_7_0:getStyle().__class == "UIComboBox" then
				if type(arg_7_2) == "string" then
					var_7_0:setCurrentOption(arg_7_2, true)

					break
				end

				if arg_7_2 == nil or arg_7_2 < 1 then
					arg_7_2 = 1
				end

				if var_7_0.currentIndex ~= arg_7_2 then
					var_7_0:setCurrentIndex(arg_7_2, true)
				end
			end

			break
		end
	end
end

function GameOptions.getOptions(arg_8_0)
	return arg_8_0.options
end
