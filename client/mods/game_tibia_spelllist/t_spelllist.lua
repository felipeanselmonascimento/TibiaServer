t_spelllist = nil

local var_0_0 = {}
local var_0_1
local var_0_2
local var_0_3 = {}
local var_0_4
local learntSpellIds = {}

-- a lista mostra TODAS as magias da tabela local (o servidor so manda as da
-- vocacao do personagem, e magia "learnable" nao aprendida vem como id 0)
local function buildSpellList()
	var_0_0 = {}

	for iter_0_0, iter_0_1 in pairs(SpellInfo.Default) do
		if iter_0_1.id and iter_0_1.icon and SpellIcons[iter_0_1.icon] then
			table.insert(var_0_0, iter_0_1)
		end
	end

	table.sort(var_0_0, function(arg_0_0, arg_0_1)
		return arg_0_0.name < arg_0_1.name
	end)
end

function init()
	t_spelllist = g_ui.displayUI("t_spelllist")

	t_spelllist:setup()
	t_spelllist:hide()
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	connect(LocalPlayer, {
		onSpellsChange = onSpellsChange,
		onLevelChange = onLevelChange
	})
end

function terminate()
	if t_spelllist then
		t_spelllist:destroy()

		t_spelllist = nil
	end

	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	disconnect(LocalPlayer, {
		onSpellsChange = onSpellsChange,
		onLevelChange = onLevelChange
	})
end

function toggle()
	if t_spelllist:isVisible() then
		t_spelllist:close()
	else
		if t_spelllist:getHeight() < t_spelllist:getMinimumHeight() and not t_spelllist.minimized then
			t_spelllist:setHeight(t_spelllist:getMinimumHeight())
		end

		if m_interface.addToPanels(t_spelllist) then
			t_spelllist:getParent():moveChildToIndex(t_spelllist, #t_spelllist:getParent():getChildren())
			t_spelllist:open()
		else
			modules.game_sidebuttons.setButtonVisible("spellListWidget", false)
		end
	end
end

function online()
	var_0_1 = m_interface.getRootPanel()
	var_0_4 = g_game.getLocalPlayer()
	var_0_3 = modules.game_sidebars.getSpellListConfig()

	buildSpellList()

	if var_0_4 and var_0_4.getSpells then
		onSpellsChange(var_0_4, var_0_4:getSpells())
	end

	if table.empty(var_0_3) then
		var_0_3 = {
			showAttackSpellGroup = true,
			showUnkownSpells = true,
			showSupportSpellGroup = true,
			showMonkSpells = true,
			showSorcererSpells = true,
			showPremiumOnlySpells = true,
			showPaladinSpells = true,
			showOnlyCurrentVocation = false,
			showOnlyCurrentLevel = false,
			showKnightSpells = true,
			showHealingSpellGroup = true,
			showFreeSpells = true,
			showDruidSpells = true
		}
	end

	onConfigureList()
end

function offline()
	var_0_0 = {}
	var_0_1 = nil
	var_0_2 = nil
	learntSpellIds = {}

	modules.game_sidebars.registerSpellListConfig(var_0_3)
	modules.game_sidebars.saveConfigJson(true)

	var_0_3 = {}

	t_spelllist:close()
end

function onMiniWindowClose()
	modules.game_sidebuttons.setButtonVisible("spellListWidget", false)
end

function move(arg_7_0, arg_7_1, arg_7_2)
	t_spelllist:setParent(arg_7_0)
	t_spelllist:open()

	if arg_7_2 then
		t_spelllist:setHeight(arg_7_1)
		t_spelllist:minimize()
	else
		t_spelllist:maximize()
		t_spelllist:setHeight(arg_7_1)
	end

	modules.game_sidebuttons.setButtonVisible("spellListWidget", true)

	return t_spelllist
end

function getSpellListData()
	return var_0_0
end

function onSpellsChange(arg_9_0, arg_9_1)
	learntSpellIds = {}

	for iter_9_0, iter_9_1 in pairs(arg_9_1) do
		if iter_9_1 > 0 then
			learntSpellIds[iter_9_1] = true
		end
	end

	if not table.empty(var_0_0) then
		onConfigureList()
	end
end

function onUpdateSpellListLevel()
	local var_11_0 = g_game.getLocalPlayer()
	local var_11_1 = t_spelllist:recursiveGetChildById("contentsPanel")

	for iter_11_0, iter_11_1 in pairs(var_11_1:getChildren()) do
		iter_11_1:recursiveGetChildById("gray"):setVisible(var_11_0:getLevel() < iter_11_1.spellData.level)
	end
end

function onConfigureList()
	local var_12_0 = g_game.getLocalPlayer()
	local var_12_1 = t_spelllist:recursiveGetChildById("contentsPanel")

	var_12_1.onChildFocusChange = nil

	var_12_1:destroyChildren()

	for iter_12_0, iter_12_1 in ipairs(var_0_0) do
		local var_12_2 = matchFilter(iter_12_1)

		if not var_12_2 then
			-- block empty
		else
			var_12_2 = g_ui
			var_12_2 = var_12_2.createWidget
			var_12_2 = var_12_2("SpellListData", var_12_1)

			local var_12_3 = var_12_2:recursiveGetChildById("fixedImage")
			local var_12_4 = var_12_2:recursiveGetChildById("moveableImage")
			local var_12_5 = var_12_2:recursiveGetChildById("name")
			local var_12_6 = var_12_2:recursiveGetChildById("words")
			local var_12_7 = var_12_2:recursiveGetChildById("gray")

			function var_12_4.onDragEnter(arg_13_0, arg_13_1)
				onUpdateDragSpell(arg_13_0, arg_13_1)
			end

			function var_12_4.onDragLeave(arg_14_0, arg_14_1)
				onLeaveDragSpell(arg_14_0, arg_14_1, var_12_2)
			end

			var_12_2.spellData = iter_12_1
			var_12_4.words = iter_12_1.words

			local var_12_8 = SpellIcons[iter_12_1.icon][1]
			local var_12_9 = SpelllistSettings.Default.iconsFolder
			local var_12_10 = Spells.getImageClipNormal(var_12_8, "Default")

			var_12_3:setImageClip(var_12_10)
			var_12_4:setImageClip(var_12_10)
			var_12_5:setText(short_text(iter_12_1.name, 15))
			var_12_6:setText(short_text(iter_12_1.words, 17))
			var_12_7:setVisible(var_12_0:getLevel() < iter_12_1.level)
			var_12_2:setSpellPreviewTooltipById(iter_12_1.id, iter_12_1.name .. "\n" .. iter_12_1.words)
		end
	end

	onSelectedSpell(var_12_1, var_12_1:getFirstChild(), nil)

	var_12_1.onChildFocusChange = onSelectedSpell
end

function onSelectedSpell(arg_15_0, arg_15_1, arg_15_2)
	if not arg_15_1 then
		return
	end

	if arg_15_2 then
		arg_15_2:setBackgroundColor("alpha")
		arg_15_2:recursiveGetChildById("words"):setColor("#c0c0c0")
		arg_15_2:recursiveGetChildById("name"):setColor("#c0c0c0")
	end

	arg_15_1:setBackgroundColor("#585858")
	arg_15_1:recursiveGetChildById("words"):setColor("#f4f4f4")
	arg_15_1:recursiveGetChildById("name"):setColor("#f4f4f4")
	t_spelllist:recursiveGetChildById("spellName"):setText(short_text(arg_15_1.spellData.name, 19))
	t_spelllist:recursiveGetChildById("spellName"):setTooltip("")

	if #arg_15_1.spellData.name > 18 then
		t_spelllist:recursiveGetChildById("spellName"):setTooltip(arg_15_1.spellData.name)
	end

	t_spelllist:recursiveGetChildById("formula"):setText(arg_15_1.spellData.words)
	t_spelllist:recursiveGetChildById("type"):setText(arg_15_1.spellData.type)
	t_spelllist:recursiveGetChildById("mana"):setText(tr("%s / %s", arg_15_1.spellData.mana or 0, arg_15_1.spellData.soul or 0))
	t_spelllist:recursiveGetChildById("lvlMin"):setText(arg_15_1.spellData.level or 0)
	t_spelllist:recursiveGetChildById("price"):setText(arg_15_1.spellData.price or 0)

	local var_15_0 = (arg_15_1.spellData.exhaustion or 0) / 1000
	local var_15_1 = var_15_0 > 60 and var_15_0 / 60 .. "min 0s" or var_15_0 .. "s"
	local var_15_2 = ""
	local var_15_3 = ""

	for iter_15_0, iter_15_1 in pairs(arg_15_1.spellData.group or {}) do
		var_15_1 = var_15_1 .. " / " .. numtostr(iter_15_1 / 1000) .. "s"
		var_15_2 = var_15_2 .. SpellGroups[iter_15_0] .. ", "
	end

	t_spelllist:recursiveGetChildById("cooldown"):setText(short_text(var_15_1, 10))
	t_spelllist:recursiveGetChildById("cooldown"):setTooltip("")

	if #var_15_1 > 10 then
		t_spelllist:recursiveGetChildById("cooldown"):setTooltip(var_15_1)
	end

	local var_15_4 = string.sub(var_15_2, 1, -3)

	t_spelllist:recursiveGetChildById("group"):setTooltip("")
	t_spelllist:recursiveGetChildById("group"):setText(short_text(var_15_4, 9))

	if #var_15_1 > 9 then
		t_spelllist:recursiveGetChildById("group"):setTooltip(var_15_4)
	end

	local var_15_5 = 1

	for iter_15_2, iter_15_3 in pairs(arg_15_1.spellData.vocations) do
		local var_15_6 = VocationNames[iter_15_3]

		if var_15_6 then
			var_15_3 = var_15_3 .. var_15_6 .. ", "
		end
	end

	local var_15_7 = string.sub(var_15_3, 1, -3)

	if #arg_15_1.spellData.vocations == 8 then
		var_15_7 = "All"
	end

	t_spelllist:recursiveGetChildById("vocation"):setText(short_text(var_15_7, 10))
	t_spelllist:recursiveGetChildById("vocation"):setTooltip("")

	if #var_15_7 > 9 then
		t_spelllist:recursiveGetChildById("vocation"):setTooltip(var_15_7)
	end
end

function onUpdateDragSpell(arg_16_0, arg_16_1)
	local var_16_0 = var_0_1:getParent()

	arg_16_0:setPhantom(true)
	arg_16_0:setParent(var_16_0)
	arg_16_0:setX(arg_16_1.x)
	arg_16_0:setY(arg_16_1.y)

	if var_0_2 then
		var_0_2:setBorderWidth(0)
		var_0_2:setBorderColor("alpha")
	end

	local var_16_1 = var_16_0:recursiveGetChildByPos(arg_16_1, false)
	local var_16_2 = {
		"^item$",
		"^spellButton%d*$",
		"^attackSpellButton%d*$",
		"^spellTrainingButton%d*$",
		"^hasteButton%d*$"
	}

	local function var_16_3(arg_17_0, arg_17_1)
		for iter_17_0, iter_17_1 in ipairs(arg_17_1) do
			if string.match(arg_17_0, iter_17_1) then
				return true
			end
		end

		return false
	end

	if not var_16_1 or not var_16_3(var_16_1:getId(), var_16_2) then
		if var_0_2 and var_16_3(var_0_2:getId(), var_16_2) and var_0_2:getId() ~= "item" then
			var_0_2:setBorderColorTop("#1b1b1b")
			var_0_2:setBorderColorLeft("#1b1b1b")
			var_0_2:setBorderColorRight("#757575")
			var_0_2:setBorderColorBottom("#757575")
			var_0_2:setBorderWidth(1)
		end

		var_0_2 = nil

		return true
	end

	var_0_2 = var_16_1

	var_0_2:setBorderWidth(1)
	var_0_2:setBorderColor("white")
end

function onLeaveDragSpell(arg_18_0, arg_18_1, arg_18_2)
	local var_18_0 = g_ui.createWidget("DraggableSpellIcon", arg_18_2)

	arg_18_2:moveChildToIndex(var_18_0, 2)
	var_18_0:addAnchor(AnchorTop, "parent", AnchorTop)
	var_18_0:addAnchor(AnchorLeft, "parent", AnchorLeft)
	var_18_0:setImageSource(arg_18_0:getImageSource())
	var_18_0:setImageClip(arg_18_0:getImageClip())
	var_18_0:setMarginTop(2)
	var_18_0:setMarginLeft(2)

	var_18_0.words = arg_18_0.words

	function var_18_0.onDragEnter(arg_19_0, arg_19_1)
		onUpdateDragSpell(arg_19_0, arg_19_1)
	end

	function var_18_0.onDragLeave(arg_20_0, arg_20_1)
		onLeaveDragSpell(arg_20_0, arg_20_1, arg_18_2)
	end

	arg_18_0:destroy()

	if var_0_2 then
		modules.game_actionbar.onDragSpellLeave(arg_18_1, var_18_0.words, var_0_2)
		modules.game_helper.onDropSpell(var_0_2, var_18_0.words)

		if var_0_2:getId() == "item" then
			var_0_2:setBorderWidth(0)
			var_0_2:setBorderColor("alpha")
		else
			var_0_2:setBorderColorTop("#1b1b1b")
			var_0_2:setBorderColorLeft("#1b1b1b")
			var_0_2:setBorderColorRight("#757575")
			var_0_2:setBorderColorBottom("#757575")
			var_0_2:setBorderWidth(1)
		end

		var_0_2 = nil
	end
end

function onExtraMenu()
	local var_21_0 = g_window.getMousePosition()

	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	local var_21_1 = g_ui.createWidget("PopupMenu")

	var_21_1:setGameMenu(true)
	var_21_1:addCheckBoxOption("Character Vocation", function()
		setSpellOption("showOnlyCurrentVocation", not getSpellOption("showOnlyCurrentVocation"))
		onConfigureList()
	end, "", var_0_3.showOnlyCurrentVocation)
	var_21_1:addCheckBoxOption("Character Level", function()
		setSpellOption("showOnlyCurrentLevel", not getSpellOption("showOnlyCurrentLevel"))
		onConfigureList()
	end, "", var_0_3.showOnlyCurrentLevel)
	var_21_1:addCheckBoxOption("Learnt Spells", function()
		setSpellOption("showUnkownSpells", not getSpellOption("showUnkownSpells"))
		onConfigureList()
	end, "", not var_0_3.showUnkownSpells)
	var_21_1:addSeparator()
	var_21_1:addCheckBoxOption("Druid", function()
		setSpellOption("showDruidSpells", not getSpellOption("showDruidSpells"))
		onConfigureList()
	end, "", var_0_3.showDruidSpells)
	var_21_1:addCheckBoxOption("Knight", function()
		setSpellOption("showKnightSpells", not getSpellOption("showKnightSpells"))
		onConfigureList()
	end, "", var_0_3.showKnightSpells)
	var_21_1:addCheckBoxOption("Paladin", function()
		setSpellOption("showPaladinSpells", not getSpellOption("showPaladinSpells"))
		onConfigureList()
	end, "", var_0_3.showPaladinSpells)
	var_21_1:addCheckBoxOption("Sorcerer", function()
		setSpellOption("showSorcererSpells", not getSpellOption("showSorcererSpells"))
		onConfigureList()
	end, "", var_0_3.showSorcererSpells)
	var_21_1:addCheckBoxOption("Monk", function()
		setSpellOption("showMonkSpells", not getSpellOption("showMonkSpells"))
		onConfigureList()
	end, "", var_0_3.showMonkSpells)
	var_21_1:addCheckBoxOption("All Vocations", function()
		checkAllVocations()
		onConfigureList()
	end, "", canCheckAllVocations())
	var_21_1:addSeparator()
	var_21_1:addCheckBoxOption("Attack", function()
		setSpellOption("showAttackSpellGroup", not getSpellOption("showAttackSpellGroup"))
		onConfigureList()
	end, "", var_0_3.showAttackSpellGroup)
	var_21_1:addCheckBoxOption("Healing", function()
		setSpellOption("showHealingSpellGroup", not getSpellOption("showHealingSpellGroup"))
		onConfigureList()
	end, "", var_0_3.showHealingSpellGroup)
	var_21_1:addCheckBoxOption("Support", function()
		setSpellOption("showSupportSpellGroup", not getSpellOption("showSupportSpellGroup"))
		onConfigureList()
	end, "", var_0_3.showSupportSpellGroup)
	var_21_1:addCheckBoxOption("All Spell Groups", function()
		checkAllGroups()
		onConfigureList()
	end, "", canCheckAllGroups())
	var_21_1:addSeparator()
	var_21_1:addCheckBoxOption("Premium Account", function()
		setSpellOption("showPremiumOnlySpells", not getSpellOption("showPremiumOnlySpells"))
		onConfigureList()
	end, "", var_0_3.showPremiumOnlySpells)
	var_21_1:addCheckBoxOption("Free Account", function()
		setSpellOption("showFreeSpells", not getSpellOption("showFreeSpells"))
		onConfigureList()
	end, "", var_0_3.showFreeSpells)
	var_21_1:display(var_21_0)

	return true
end

function matchFilter(arg_37_0)
	local var_37_0 = g_game.getLocalPlayer()

	if getSpellOption("showOnlyCurrentVocation") and arg_37_0.vocations and not table.contains(arg_37_0.vocations, translateVocation(var_37_0:getVocation())) then
		return false
	end

	if getSpellOption("showOnlyCurrentLevel") and var_37_0:getLevel() < arg_37_0.level then
		return false
	end

	if not canCheckAllVocations() then
		if not getSpellOption("showDruidSpells") and arg_37_0.vocations and table.contains(arg_37_0.vocations, translateVocation(14)) then
			return false
		end

		if not getSpellOption("showKnightSpells") and arg_37_0.vocations and table.contains(arg_37_0.vocations, translateVocation(11)) then
			return false
		end

		if not getSpellOption("showSorcererSpells") and arg_37_0.vocations and table.contains(arg_37_0.vocations, translateVocation(13)) then
			return false
		end

		if not getSpellOption("showPaladinSpells") and arg_37_0.vocations and table.contains(arg_37_0.vocations, translateVocation(12)) then
			return false
		end

		if not getSpellOption("showMonkSpells") and arg_37_0.vocations and table.contains(arg_37_0.vocations, translateVocation(15)) then
			return false
		end
	end

	if not canCheckAllGroups() then
		local var_37_1 = {
			{
				name = "showAttackSpellGroup",
				type = "Attack"
			},
			{
				name = "showHealingSpellGroup",
				type = "Healing"
			},
			{
				name = "showSupportSpellGroup",
				type = "Support"
			}
		}

		for iter_37_0, iter_37_1 in pairs(var_37_1) do
			if not getSpellOption(iter_37_1.name) then
				local var_37_2 = false

				for iter_37_2, iter_37_3 in pairs(arg_37_0.group or {}) do
					if SpellGroups[iter_37_2] == iter_37_1.type then
						var_37_2 = true

						break
					end
				end

				if var_37_2 then
					return false
				end
			end
		end
	end

	-- "Learnt Spells" marcado = so o que o servidor listou para o personagem
	if not getSpellOption("showUnkownSpells") and not learntSpellIds[arg_37_0.id] then
		return false
	end

	if arg_37_0.premium and not getSpellOption("showPremiumOnlySpells") then
		return false
	end

	if not arg_37_0.premium and not getSpellOption("showFreeSpells") then
		return false
	end

	return true
end

function setSpellOption(arg_38_0, arg_38_1)
	var_0_3[arg_38_0] = arg_38_1
end

function getSpellOption(arg_39_0)
	return var_0_3[arg_39_0]
end

function canCheckAllVocations()
	local var_40_0 = getSpellOption("showDruidSpells")
	local var_40_1 = getSpellOption("showKnightSpells")
	local var_40_2 = getSpellOption("showPaladinSpells")
	local var_40_3 = getSpellOption("showSorcererSpells")
	local var_40_4 = getSpellOption("showMonkSpells")

	return var_40_0 and var_40_1 and var_40_2 and var_40_3 and var_40_4
end

function canCheckAllGroups()
	local var_41_0 = getSpellOption("showAttackSpellGroup")
	local var_41_1 = getSpellOption("showHealingSpellGroup")
	local var_41_2 = getSpellOption("showSupportSpellGroup")

	return var_41_0 and var_41_1 and var_41_2
end

function checkAllVocations()
	local var_42_0 = not canCheckAllVocations()

	setSpellOption("showDruidSpells", var_42_0)
	setSpellOption("showKnightSpells", var_42_0)
	setSpellOption("showPaladinSpells", var_42_0)
	setSpellOption("showSorcererSpells", var_42_0)
	setSpellOption("showMonkSpells", var_42_0)
end

function checkAllGroups()
	local var_43_0 = not canCheckAllGroups()

	setSpellOption("showAttackSpellGroup", var_43_0)
	setSpellOption("showHealingSpellGroup", var_43_0)
	setSpellOption("showSupportSpellGroup", var_43_0)
end

function onLevelChange(arg_44_0, arg_44_1, arg_44_2, arg_44_3, arg_44_4)
	if arg_44_1 ~= arg_44_3 then
		onUpdateSpellListLevel()
	end
end
