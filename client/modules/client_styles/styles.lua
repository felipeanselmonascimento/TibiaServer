function init()
	local var_1_0
	local var_1_1 = {}
	local var_1_2 = g_resources:getLayout()
	local var_1_3 = {}

	if var_1_2:len() > 0 then
		var_1_1 = {}

		local var_1_4 = g_resources.listDirectoryFiles("/layouts/" .. var_1_2 .. "/styles")

		for iter_1_0, iter_1_1 in pairs(var_1_4) do
			if g_resources.isFileType(iter_1_1, "otui") then
				table.insert(var_1_3, iter_1_1)

				var_1_1[iter_1_1] = true
			end
		end
	end

	local var_1_5 = g_resources.listDirectoryFiles("/data/styles")

	for iter_1_2, iter_1_3 in pairs(var_1_5) do
		if g_resources.isFileType(iter_1_3, "otui") and not var_1_1[iter_1_3] then
			table.insert(var_1_3, iter_1_3)
		end
	end

	-- COMPAT: no client deles o 40-console.otui e' montado em C++ e injetado aqui; no
	-- nosso port esses estilos vivem dentro do proprio game_console (console.otui)
	-- table.insert(var_1_3, "40-console.otui")
	table.sort(var_1_3)

	for iter_1_4, iter_1_5 in pairs(var_1_3) do
		if g_resources.isFileType(iter_1_5, "otui") then
			g_ui.importStyle("/styles/" .. iter_1_5)
		end
	end

	if var_1_2:len() > 0 then
		local var_1_6 = g_resources.listDirectoryFiles("/layouts/" .. var_1_2 .. "/fonts")

		var_1_1 = {}

		for iter_1_6, iter_1_7 in pairs(var_1_6) do
			if g_resources.isFileType(iter_1_7, "otfont") then
				g_fonts.importFont("/layouts/" .. var_1_2 .. "/fonts/" .. iter_1_7)

				var_1_1[iter_1_7] = true
			end
		end
	end

	local var_1_7 = g_resources.listDirectoryFiles("/data/fonts")

	for iter_1_8, iter_1_9 in pairs(var_1_7) do
		if g_resources.isFileType(iter_1_9, "otfont") and not var_1_1[iter_1_9] then
			g_fonts.importFont("/data/fonts/" .. iter_1_9)
		end
	end

	-- COMPAT: no client deles as fontes do mundo (nome de criatura, texto estatico,
	-- dano animado, contador de item) sao resolvidas em C++; aqui elas so' saem do
	-- limbo quando o g_gameConfig relê /data/setup DEPOIS do importFont acima. Sem
	-- esta linha os ponteiros ficam nulos e nada disso desenha — nome de personagem
	-- e de NPC simplesmente somem do mapa, sem erro nenhum no log.
	g_gameConfig.loadFonts()

	g_mouse.loadCursors("/data/cursors/cursors")

	if var_1_2:len() > 0 and g_resources.directoryExists("/layouts/" .. var_1_2 .. "/cursors/cursors") then
		g_mouse.loadCursors("/layouts/" .. var_1_2 .. "/cursors/cursors")
	end
end

function terminate()
	return
end
