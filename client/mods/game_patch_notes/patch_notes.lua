patchNotes = nil

local var_0_0
local var_0_1
local var_0_2
local var_0_3 = {
	title = "",
	patchNote = "1.0",
	notes = {}
}
local var_0_4 = {
	title = "",
	patchNote = "1.0",
	notes = {}
}
local var_0_5 = false
local var_0_6 = false

local function var_0_7(arg_1_0, arg_1_1)
	arg_1_1 = arg_1_1 or 0
	arg_1_0 = arg_1_0 or 250

	local var_1_0 = 0.85

	var_0_2:setOpacity(math.min(arg_1_1 / arg_1_0, 1) * var_1_0)
	var_0_2:setVisible(true)
	removeEvent(var_0_2.fadeEvent)

	if arg_1_1 < arg_1_0 then
		var_0_2.fadeEvent = scheduleEvent(function()
			var_0_7(arg_1_0, arg_1_1 + 30)
		end, 30)
	else
		var_0_2.fadeEvent = nil
	end
end

local function var_0_8(arg_3_0, arg_3_1)
	arg_3_1 = arg_3_1 or 0
	arg_3_0 = arg_3_0 or 200

	local var_3_0 = var_0_2:getOpacity()

	removeEvent(var_0_2.fadeEvent)

	local var_3_1 = var_3_0 * math.max((arg_3_0 - arg_3_1) / arg_3_0, 0)

	var_0_2:setOpacity(var_3_1)

	if arg_3_1 < arg_3_0 then
		var_0_2.fadeEvent = scheduleEvent(function()
			var_0_8(arg_3_0, arg_3_1 + 30)
		end, 30)
	else
		var_0_2.fadeEvent = nil

		var_0_2:hide()
		var_0_2:setOpacity(0)
	end
end

function init()
	patchNotes = g_ui.displayUI("patch_notes")
	var_0_2 = g_ui.createWidget("Panel", rootWidget)

	var_0_2:setId("patchNotesOverlay")
	var_0_2:setBackgroundColor("#000000")
	var_0_2:setOpacity(0)
	var_0_2:fill("parent")
	var_0_2:hide()
	loadPatchNotes()
	loadPatchNotesServer()
	hide()
end

function terminate()
	removeEvent(var_0_0)
	removeEvent(var_0_1)

	var_0_0 = nil
	var_0_1 = nil

	if var_0_2 then
		removeEvent(var_0_2.fadeEvent)
		var_0_2:destroy()

		var_0_2 = nil
	end

	if patchNotes then
		patchNotes:destroy()

		patchNotes = nil
	end
end

function show()
	var_0_2:raise()
	var_0_7(250)

	-- celular (browser, paisagem ~1080x500 logicos): a janela de 824x682 nao cabe
	-- e o botao CLOSE ficava fora da tela — encolhe para a tela e reduz o logo
	if g_app.isMobile() then
		local root = g_ui.getRootWidget()
		patchNotes:setSize({
			width = math.min(824, root:getWidth() - 40),
			height = math.min(682, root:getHeight() - 24)
		})

		local logo = patchNotes:recursiveGetChildById("logo")

		if logo then
			logo:setImageAutoResize(false)
			logo:setSize({ width = 130, height = 60 })
			logo:setMarginTop(10)
		end
	end

	patchNotes:setOpacity(0)
	patchNotes:show()
	patchNotes:raise()
	patchNotes:focus()
	g_effects.fadeIn(patchNotes, 250)

	local var_7_0 = patchNotes:recursiveGetChildById("closeButton")

	if var_7_0 then
		var_7_0:setEnabled(false)
		buttonCountdown(var_7_0, 5)
	end

	modules.client_login.toggleLogo(false)
	modules.client_login.hideLoadAfterPanel()
	modules.client_login.hideBottomBar()

	if EnterGame then
		modules.client_login.EnterGame.hide()
	end
end

function hide()
	g_effects.fadeOut(patchNotes, 200, 0, true)
	var_0_8(200)
end

function close()
	if var_0_3.patchNote then
		g_settings.set("patchNote", var_0_3.patchNote)
	end

	local var_9_0 = patchNotes:recursiveGetChildById("closeButton")

	if var_9_0 and var_9_0:isEnabled() then
		hide()
		var_9_0:setEnabled(false)
		modules.client_login.showBottomBar()

		if modules.client_login.CharacterList.isVisible() then
			-- block empty
		else
			modules.client_login.toggleLogo(true)
			modules.client_login.showLoadAfterPanel()

			if EnterGame then
				modules.client_login.EnterGame.show()
			end
		end
	end
end

-- feed proprio: os JSON moram em client/data/changelog/ (versionados no repo e
-- publicados junto com o client) e sao servidos pelo mesmo nginx do updater —
-- local http://127.0.0.1:8090, producao updates.elysera.online. Editar o JSON
-- e subir ja atualiza as notas de todo mundo, sem patch de client.
local CHANGELOG_BASE = (TIBIASERVER_UPDATES_URL or "http://127.0.0.1:8090") .. "/data/changelog"

-- os labels renderizam latin-1; JSON e' UTF-8 — sem isto acento vira "Ã¡"
-- (era o bug visivel ate no feed original do RubinOT)
local function utf8ToLatin1(arg_s_0)
	local var_s_0 = {}
	local var_s_1 = 1

	while var_s_1 <= #arg_s_0 do
		local var_s_2 = arg_s_0:byte(var_s_1)

		if var_s_2 < 0x80 then
			var_s_0[#var_s_0 + 1] = string.char(var_s_2)
			var_s_1 = var_s_1 + 1
		elseif var_s_2 == 0xC2 then
			var_s_0[#var_s_0 + 1] = string.char(arg_s_0:byte(var_s_1 + 1) or 63)
			var_s_1 = var_s_1 + 2
		elseif var_s_2 == 0xC3 then
			var_s_0[#var_s_0 + 1] = string.char((arg_s_0:byte(var_s_1 + 1) or 23) + 0x40)
			var_s_1 = var_s_1 + 2
		else
			var_s_0[#var_s_0 + 1] = "?"
			var_s_1 = var_s_1 + (var_s_2 >= 0xF0 and 4 or var_s_2 >= 0xE0 and 3 or 2)
		end
	end

	return table.concat(var_s_0)
end

function loadPatchNotes()
	HTTP.getJSON(CHANGELOG_BASE .. "/client.json", onDownloadClientJson)
end

function loadPatchNotesServer()
	HTTP.getJSON(CHANGELOG_BASE .. "/server.json", onDownloadServerJson)
end

function hasSeenPatchNote()
	return g_settings.get("patchNote", "") == (var_0_3 and var_0_3.patchNote or "")
end

local function var_0_9(arg_13_0)
	local var_13_0 = arg_13_0:gsub("&#10;", "\n")
	local var_13_1 = var_13_0:match("[Vv]ersion[:%s]*([%d%.]+)") or ""
	local var_13_2 = var_13_0:match("[Dd]ate[:%s]*([%d/]+)") or ""

	return var_13_1, var_13_2
end

local var_0_10 = {
	"#2a2a2a",
	"#242424"
}

local function var_0_11(arg_14_0, arg_14_1, arg_14_2)
	local var_14_0 = g_ui.createWidget("PatchSectionTitle", arg_14_0)

	var_14_0:recursiveGetChildById("sectionTitle"):setText(arg_14_1)
	var_14_0:recursiveGetChildById("sectionInfo"):setText(arg_14_2)
end

local function var_0_12(arg_15_0, arg_15_1, arg_15_2, arg_15_3)
	for iter_15_0, iter_15_1 in ipairs(arg_15_1) do
		local var_15_0 = utf8ToLatin1(iter_15_1.text):gsub("&#10;", "\n")
		local var_15_1 = g_ui.createWidget("PatchNote", arg_15_0)

		var_15_1:recursiveGetChildById("noteIcon"):setImageSource(arg_15_2)
		var_15_1:recursiveGetChildById("noteText"):setText(var_15_0)
		var_15_1:setBackgroundColor(var_0_10[arg_15_3 % 2 + 1])

		arg_15_3 = arg_15_3 + 1
	end

	return arg_15_3
end

function rebuildPatchList()
	if not patchNotes then
		return
	end

	local var_16_0 = patchNotes:recursiveGetChildById("patchList")

	if not var_16_0 then
		return
	end

	local var_16_1 = var_16_0:getChildren()

	for iter_16_0 = #var_16_1, 1, -1 do
		var_16_1[iter_16_0]:destroy()
	end

	local var_16_2 = ""
	local var_16_3 = ""

	if var_0_5 then
		var_16_2, var_16_3 = var_0_9(var_0_3.title or "")
	end

	local var_16_4 = ""

	if var_16_2 ~= "" then
		var_16_4 = "VERSION: " .. var_16_2
	end

	if var_16_3 ~= "" then
		var_16_4 = var_16_4 .. "  " .. var_16_3
	end

	var_0_11(var_16_0, "Elysera Patch Notes", var_16_4)

	local var_16_5 = 0

	if var_0_5 then
		var_16_5 = var_0_12(var_16_0, var_0_3.notes, "/images/ui/entergame/pnotes/RTC", var_16_5)
	end

	if var_0_6 then
		local var_16_6 = var_0_12(var_16_0, var_0_4.notes, "/images/ui/entergame/pnotes/server", var_16_5)
	end
end

function onDownloadClientJson(arg_17_0, arg_17_1)
	if g_game.isOnline() then
		return
	end

	if arg_17_1 then
		var_0_0 = scheduleEvent(loadPatchNotes, 60000)

		return
	end

	if not arg_17_0 then
		return
	end

	var_0_3 = arg_17_0
	var_0_5 = true

	rebuildPatchList()
end

function onDownloadServerJson(arg_18_0, arg_18_1)
	if g_game.isOnline() then
		return
	end

	if arg_18_1 then
		var_0_1 = scheduleEvent(loadPatchNotesServer, 60000)

		return
	end

	if not arg_18_0 then
		return
	end

	var_0_4 = arg_18_0
	var_0_6 = true

	rebuildPatchList()
end

function buttonCountdown(arg_19_0, arg_19_1)
	if arg_19_1 > 0 then
		arg_19_0:setText(arg_19_1 .. "s")
		arg_19_0:setColor("#b0a090")
		scheduleEvent(function()
			buttonCountdown(arg_19_0, arg_19_1 - 1)
		end, 1000)
	else
		arg_19_0:setEnabled(true)
		arg_19_0:setColor("#f6ede5")
		arg_19_0:setText("CLOSE")
	end
end
