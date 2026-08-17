Character = {}
Character.__index = Character

local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6 = {}
local var_0_7
local var_0_8
local var_0_9 = {}
local var_0_10 = {}
local var_0_11 = {}
local var_0_12 = {}
local var_0_13 = {}
local var_0_14 = {}
local var_0_15 = {}
local var_0_16 = {}
local var_0_17 = {}
local var_0_18 = {}
local var_0_19 = 1
local var_0_20 = 1
local var_0_21 = 1
local var_0_22 = 1
local var_0_23
local var_0_24 = {}
local var_0_25 = {}
local var_0_26
local var_0_27 = {
	"Magic Level",
	nil,
	nil,
	nil,
	nil,
	"Shielding",
	"Distance",
	"Sword",
	"Club",
	"Axe",
	"Fist",
	nil,
	"Fishing"
}
local var_0_28 = {
	{
		slot = "head",
		offsetleft = 40,
		offsettop = 4
	},
	{
		slot = "neck",
		offsetleft = 4,
		offsettop = 22
	},
	{
		slot = "back",
		offsetleft = 76,
		offsettop = 22
	},
	{
		slot = "body",
		offsetleft = 40,
		offsettop = 40
	},
	{
		slot = "right-hand",
		offsetleft = 76,
		offsettop = 58
	},
	{
		slot = "left-hand",
		offsetleft = 4,
		offsettop = 58
	},
	{
		slot = "legs",
		offsetleft = 40,
		offsettop = 76
	},
	{
		slot = "feet",
		offsetleft = 40,
		offsettop = 112
	},
	{
		slot = "finger",
		offsetleft = 4,
		offsettop = 94
	},
	{
		slot = "ammo",
		offsetleft = 76,
		offsettop = 94
	}
}
local var_0_29 = "%s\n\nInventory: %d, Stash: %d, Depot: %d, Inbox: %d, Store Inbox: %d"

function Character.onResourceBalance()
	if not cyclopediaWindow or not cyclopediaWindow:isVisible() then
		return
	end

	local var_1_0 = g_game.getLocalPlayer()
	local var_1_1 = var_1_0:getResourceValue(ResourceBank)
	local var_1_2 = var_1_0:getResourceValue(ResourceInventary)
	local var_1_3 = var_1_0:getResourceValue(ResourceCharmBalance)
	local var_1_4 = var_1_0:getResourceValue(ResourceEchoeBalance)
	local var_1_5 = var_1_0:getResourceValue(ResourceMaxCharmBalance)
	local var_1_6 = var_1_0:getResourceValue(ResourceMaxEchoeBalance)

	cyclopediaWindow:recursiveGetChildById("minorCharmAmount"):setText(var_1_4 .. " / " .. var_1_6)
	cyclopediaWindow:recursiveGetChildById("charmAmount"):setText(var_1_3 .. " / " .. var_1_5)
	cyclopediaWindow:recursiveGetChildById("coinsAmount"):setText(comma_value(var_1_1 + var_1_2))
end

function Character.initMainWindow()
	if not var_0_11.playerData then
		return
	end

	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")

	Character.onResourceBalance()

	if var_0_12.outfit then
		VisibleCyclopediaPanel.outfitWindow.outfit:setOutfit(var_0_12.outfit)
	end

	VisibleCyclopediaPanel.outfitWindow.titleLabel:setText(var_0_12.title)
	VisibleCyclopediaPanel.outfitWindow.nameLabel:setText(var_0_12.name)
	VisibleCyclopediaPanel.outfitWindow.vocLabel:setText(var_0_12.vocation)
	VisibleCyclopediaPanel.outfitWindow.levelLabel:setText("Level " .. (var_0_12.level and var_0_12.level or 0))
	var_0_0.itemInfor:destroyChildren()

	for iter_2_0, iter_2_1 in pairs(var_0_11.playerData) do
		local var_2_0 = g_ui.createWidget("InspectLabel", var_0_0.itemInfor)

		var_2_0.label:setText(iter_2_1.detail .. ":")
		var_2_0.content:setText(iter_2_1.description)

		if var_2_0.content:isTextWraped() then
			local var_2_1 = var_2_0.content:getWrappedLinesCount()

			if var_2_1 == 1 then
				var_2_0:setSize(tosize("270 " .. 19 * (var_2_1 + 1)))
			else
				var_2_0:setSize(tosize("270 " .. 21 * var_2_1))
			end
		end
	end

	for iter_2_2, iter_2_3 in ipairs(var_0_28) do
		local var_2_2 = g_ui.createWidget("SlotItems", var_0_0.itemsPanel)

		var_2_2:setId(iter_2_2)
		var_2_2:setMarginTop(iter_2_3.offsettop)
		var_2_2:setMarginLeft(iter_2_3.offsetleft)
		var_2_2:setImageSource("/images/game/slots/" .. iter_2_3.slot)

		local var_2_3 = var_0_10[iter_2_2]

		if var_2_3 then
			var_2_2:setImageSource("/data/images/ui/item")
			var_2_2.item:setItem(var_2_3.item)
		end
	end

	local var_2_4 = {
		"General Stats",
		"Battle Results",
		"Achievements",
		"Item Summary",
		"Appearances",
		"Character Titles"
	}

	-- initMainWindow roda de novo a cada volta da inspecao (botao da bagzinha):
	-- sem limpar, cada volta empilhava outro conjunto de 6 botoes por cima do
	-- anterior — menu duplicado/sobreposto, e onChangeCharacterPanel achava os
	-- botoes VELHOS pelo id
	local var_2_7 = g_ui.getRootWidget():recursiveGetChildById("buttonsWindow")

	var_2_7.buttonPanel:destroyChildren()

	for iter_2_4, iter_2_5 in pairs(var_2_4) do
		buttonspack[iter_2_4] = "off"

		local var_2_5 = var_2_7
		local var_2_6 = g_ui.createWidget("OptionsPanel", var_2_5.buttonPanel)

		var_2_6.buttons:setIcon("/game_cyclopedia/images/ui/icon/icon-character-" .. iter_2_4)
		var_2_6.buttons:setText(iter_2_5)
		var_2_6:setId("button" .. iter_2_4)

		if iter_2_4 <= 2 then
			var_2_6.buttons.arrowRef:setVisible(true)
			g_ui.createWidget("ButtonExtraPanel", var_2_6):addAnchor(AnchorTop, "prev", AnchorBottom)
		end

		if iter_2_4 >= 2 then
			var_2_6:addAnchor(AnchorTop, "prev", AnchorBottom)
			var_2_6:setMarginTop(10)
		end

		function var_2_6.buttons.onClick()
			modules.game_cyclopedia.Character.onChangeCharacterPanel(iter_2_4)
		end
	end
end

function Character.onChangeCharacterPanel(arg_4_0)
	local var_4_0 = g_ui.getRootWidget():recursiveGetChildById("button1")
	local var_4_1 = g_ui.getRootWidget():recursiveGetChildById("button2")
	local var_4_2 = g_ui.getRootWidget():recursiveGetChildById("button3")
	local var_4_3 = g_ui.getRootWidget():recursiveGetChildById("button4")
	local var_4_4 = g_ui.getRootWidget():recursiveGetChildById("button5")
	local var_4_5 = g_ui.getRootWidget():recursiveGetChildById("button6")
	local var_4_6 = {
		var_4_0,
		var_4_1,
		var_4_2,
		var_4_3,
		var_4_4,
		var_4_5
	}

	if var_4_6[arg_4_0].buttons:isOn() then
		return
	end

	for iter_4_0, iter_4_1 in ipairs(var_4_6) do
		iter_4_1.buttons:setOn(false)
		iter_4_1:setHeight(22)

		buttonspack[iter_4_0] = "off"

		var_4_0.buttons.arrowRef:setVisible(true)
		var_4_1.buttons.arrowRef:setVisible(true)
		var_4_0.ButtonExtraPanel.buttonsExtra1:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2:setVisible(false)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setVisible(false)
		var_4_1.ButtonExtraPanel.buttonsExtra2:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra1:setText("")
		var_4_0.ButtonExtraPanel.buttonsExtra2:setText("")
		var_4_1.ButtonExtraPanel.buttonsExtra1:setText("")
		var_4_1.ButtonExtraPanel.buttonsExtra2:setText("")

		if iter_4_0 > 2 then
			var_4_6[iter_4_0].buttons.arrowRef:setVisible(false)
		end
	end

	if arg_4_0 == 1 then
		var_0_0:destroyChildren()
		Character.showStats()
		var_4_6[arg_4_0]:setHeight(102)

		buttonspack[arg_4_0] = "on"

		var_4_0.buttons.arrowRef:setVisible(false)

		local var_4_7 = {
			{
				name = "Character Stats",
				icon = 11
			},
			{
				name = "Offence Stats",
				icon = 12
			},
			{
				name = "Defence Stats",
				icon = 13
			},
			{
				name = "Misc. Stats",
				icon = 14
			}
		}

		for iter_4_2 = 1, #var_4_7 do
			local var_4_8 = var_4_0.ButtonExtraPanel:recursiveGetChildById("buttonsExtra" .. iter_4_2)

			var_4_8:setVisible(true)
			var_4_8:setOn(iter_4_2 == 1)
			var_4_8:setText(var_4_7[iter_4_2].name)
			var_4_8.arrowRef:setVisible(iter_4_2 == 1)
			var_4_8:setIcon("/game_cyclopedia/images/ui/icon/icon-character-" .. var_4_7[iter_4_2].icon)
		end
	end

	if arg_4_0 == 2 then
		var_0_0:destroyChildren()
		Character.initRecentDeaths()
		g_game.requestCyclopediaData(3, 30, 1)
		var_4_6[arg_4_0]:setHeight(62)

		buttonspack[arg_4_0] = "on"

		var_4_1.buttons.arrowRef:setVisible(false)
		var_4_1.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(true)
		var_4_1.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(false)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setVisible(true)
		var_4_1.ButtonExtraPanel.buttonsExtra2:setVisible(true)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setOn(true)
		var_4_1.ButtonExtraPanel.buttonsExtra2:setOn(false)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setIcon("/game_cyclopedia/images/ui/icon/icon-character-" .. 21)
		var_4_1.ButtonExtraPanel.buttonsExtra2:setIcon("/game_cyclopedia/images/ui/icon/icon-character-" .. 22)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setText("Recent Deaths")
		var_4_1.ButtonExtraPanel.buttonsExtra2:setText("Recent PvP Kills")
	end

	if arg_4_0 >= 3 and arg_4_0 <= 6 then
		var_4_6[arg_4_0].buttons:setOn(true)
		var_4_6[arg_4_0].buttons.arrowRef:setImageSource("/game_cyclopedia/images/ui/arrow-right")
		var_4_6[arg_4_0].buttons.arrowRef:setVisible(true)

		if arg_4_0 == 3 then
			var_0_0:destroyChildren()
			g_game.requestCyclopediaData(5)
			Character.initAchievements()
		elseif arg_4_0 == 4 then
			var_0_0:destroyChildren()
			Character.initSummary()
			g_game.requestCyclopediaData(6)
		elseif arg_4_0 == 5 then
			var_0_0:destroyChildren()
			Character.initAppearences()
			g_game.requestCyclopediaData(7)
		elseif arg_4_0 == 6 then
			var_0_0:destroyChildren()
			Titles.initPanel()
			g_game.requestCyclopediaData(11)
		end
	end

	function var_4_0.ButtonExtraPanel.buttonsExtra1.onClick()
		var_0_0:destroyChildren()
		Character.showStats()
		var_4_0.ButtonExtraPanel.buttonsExtra1:setOn(true)
		var_4_0.ButtonExtraPanel.buttonsExtra2:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra3:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra4:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(true)
		var_4_0.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra3.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra4.arrowRef:setVisible(false)
	end

	function var_4_0.ButtonExtraPanel.buttonsExtra2.onClick()
		if var_4_0.ButtonExtraPanel.buttonsExtra2.arrowRef:isVisible() then
			return true
		end

		var_0_0:destroyChildren()
		g_game.requestCyclopediaData(13)
		var_4_0.ButtonExtraPanel.buttonsExtra1:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2:setOn(true)
		var_4_0.ButtonExtraPanel.buttonsExtra3:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra4:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(true)
		var_4_0.ButtonExtraPanel.buttonsExtra3.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra4.arrowRef:setVisible(false)
	end

	function var_4_0.ButtonExtraPanel.buttonsExtra3.onClick()
		if var_4_0.ButtonExtraPanel.buttonsExtra3.arrowRef:isVisible() then
			return true
		end

		var_0_0:destroyChildren()
		g_game.requestCyclopediaData(14)
		var_4_0.ButtonExtraPanel.buttonsExtra1:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra3:setOn(true)
		var_4_0.ButtonExtraPanel.buttonsExtra4:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra3.arrowRef:setVisible(true)
		var_4_0.ButtonExtraPanel.buttonsExtra4.arrowRef:setVisible(false)
	end

	function var_4_0.ButtonExtraPanel.buttonsExtra4.onClick()
		if var_4_0.ButtonExtraPanel.buttonsExtra4.arrowRef:isVisible() then
			return true
		end

		var_0_0:destroyChildren()
		g_game.requestCyclopediaData(15)
		var_4_0.ButtonExtraPanel.buttonsExtra1:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra3:setOn(false)
		var_4_0.ButtonExtraPanel.buttonsExtra4:setOn(true)
		var_4_0.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra3.arrowRef:setVisible(false)
		var_4_0.ButtonExtraPanel.buttonsExtra4.arrowRef:setVisible(true)
	end

	function var_4_1.ButtonExtraPanel.buttonsExtra1.onClick()
		var_0_0:destroyChildren()
		Character.initRecentDeaths()
		g_game.requestCyclopediaData(3, 30, 1)
		var_4_1.ButtonExtraPanel.buttonsExtra2:setOn(false)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setOn(true)
		var_4_1.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(true)
		var_4_1.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(false)
	end

	function var_4_1.ButtonExtraPanel.buttonsExtra2.onClick()
		var_0_0:destroyChildren()
		Character.initPvPDeaths()
		g_game.requestCyclopediaData(4, 30, 1)
		var_4_1.ButtonExtraPanel.buttonsExtra1:setOn(false)
		var_4_1.ButtonExtraPanel.buttonsExtra2:setOn(true)
		var_4_1.ButtonExtraPanel.buttonsExtra1.arrowRef:setVisible(false)
		var_4_1.ButtonExtraPanel.buttonsExtra2.arrowRef:setVisible(true)
	end
end

function Character.inspectSelectedItem(arg_11_0)
	if not arg_11_0.item:getItem() then
		return
	end

	if not var_0_0 then
		var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	end

	if var_0_1 then
		var_0_1:setBorderWidth(0)
	end

	arg_11_0:setBorderWidth(1)
	arg_11_0:setBorderColor("white")

	var_0_1 = arg_11_0

	var_0_0.itemInfor:destroyChildren()

	local var_11_0 = var_0_10[tonumber(arg_11_0:getId())]

	if not var_11_0 then
		return
	end

	var_0_0.itemText:setText("You are inspecting: " .. var_11_0.itemName)
	var_0_0.imbuementPanel:destroyChildren()

	local var_11_1 = arg_11_0.item:getItem()
	local var_11_2 = var_11_1:getProficiencyId()

	var_0_0.proficiency:setVisible(var_11_2 > 0)

	if var_11_2 > 0 then
		function var_0_0.proficiency.onClick()
			modules.game_cyclopedia.toggle()
			modules.game_proficiency.requestOpenWindow(var_11_1)
		end
	end

	for iter_11_0, iter_11_1 in ipairs(var_11_0.imbuingSlots) do
		local var_11_3 = g_ui.createWidget("Slot", var_0_0.imbuementPanel)

		if iter_11_1.imbuimentId > 0 then
			var_11_3:setImageSource("/images/game/imbuing/imbuement-icons-64")
			var_11_3:setImageClip(getFramePosition(iter_11_1.imbuimentId, 64, 64, 21) .. " 64 64")
		end
	end

	for iter_11_2, iter_11_3 in ipairs(var_11_0.descriptions) do
		local var_11_4 = g_ui.createWidget("InspectLabel", var_0_0.itemInfor)

		var_11_4.label:setText(iter_11_3.label .. ":")
		var_11_4.content:setText(iter_11_3.content)

		if var_11_4.content:isTextWraped() then
			local var_11_5 = var_11_4.content:getWrappedLinesCount()

			if var_11_5 == 1 then
				var_11_4:setSize(tosize("270 " .. 19 * (var_11_5 + 1)))
			else
				var_11_4:setSize(tosize("270 " .. 22 * var_11_5))
			end
		end
	end
end

function Character.toggleInspectCharacter()
	if not var_0_0 then
		return true
	end

	var_0_0.charButton:setVisible(false)
	var_0_0.backpackButton:setVisible(true)
	var_0_0.itemsPanel:destroyChildren()
	var_0_0.itemInfor:destroyChildren()
	g_ui.createWidget("InspectCreature", var_0_0.itemsPanel):setOutfit(var_0_11.outfit)
	var_0_0.itemText:setText("You are inspecting: " .. var_0_11.name)

	for iter_13_0, iter_13_1 in pairs(var_0_11.playerData) do
		local var_13_0 = g_ui.createWidget("InspectLabel", var_0_0.itemInfor)

		var_13_0.label:setText(iter_13_1.detail .. ":")
		var_13_0.content:setText(iter_13_1.description)

		if var_13_0.content:isTextWraped() then
			local var_13_1 = var_13_0.content:getWrappedLinesCount()

			if var_13_1 == 1 then
				var_13_0:setSize(tosize("270 " .. 19 * (var_13_1 + 1)))
			else
				var_13_0:setSize(tosize("270 " .. 21 * var_13_1))
			end
		end
	end
end

function Character.toggleInspectItems()
	var_0_0.backpackButton:setVisible(false)
	var_0_0.charButton:setVisible(true)
	var_0_0.itemsPanel:destroyChildren()
	Character.initMainWindow()
end

function Character.rebuildPanel()
	VisibleCyclopediaPanel:destroyChildren()

	VisibleCyclopediaPanel = g_ui.createWidget("CharacterDataPanel", cyclopediaWindow.optionsCharacterPanel)

	VisibleCyclopediaPanel:setId("CharacterDataPanel")
	Character.initMainWindow()
end

local var_0_30 = {
	{
		name = "Level",
		offsetleft = 3,
		offsettop = 4
	},
	{
		name = "Experience",
		offsetleft = 3,
		offsettop = 30
	},
	{
		name = "XP Gain Rate",
		offsetleft = 3,
		offsettop = 48
	},
	{
		name = "Hit Points",
		offsetleft = 3,
		offsettop = 87
	},
	{
		name = "Mana",
		offsetleft = 3,
		offsettop = 105
	},
	{
		name = "Soul Points",
		offsetleft = 3,
		offsettop = 122
	},
	{
		name = "Capacity",
		offsetleft = 3,
		offsettop = 141
	},
	{
		name = "Speed",
		offsetleft = 3,
		offsettop = 159
	},
	{
		name = "Food",
		offsetleft = 3,
		offsettop = 177
	},
	{
		name = "Stamina",
		offsetleft = 3,
		offsettop = 195
	},
	{
		name = "Offline Training",
		offsetleft = 3,
		offsettop = 223
	}
}
local var_0_31 = {
	{
		name = "LevelValue",
		offsetright = 4,
		offsettop = 5
	},
	{
		name = "ExperienceValue",
		offsetright = 4,
		offsettop = 30
	},
	{
		name = "XPGainRateValue",
		offsetright = 4,
		offsettop = 48
	},
	{
		name = "HitPointsValue",
		offsetright = 4,
		offsettop = 87
	},
	{
		name = "ManaValue",
		offsetright = 4,
		offsettop = 105
	},
	{
		name = "SoulPointsValue",
		offsetright = 4,
		offsettop = 123
	},
	{
		name = "CapacityValue",
		offsetright = 4,
		offsettop = 141
	},
	{
		name = "SpeedValue",
		offsetright = 4,
		offsettop = 159
	},
	{
		name = "FoodValue",
		offsetright = 4,
		offsettop = 177
	},
	{
		name = "StaminaValue",
		offsetright = 4,
		offsettop = 195
	},
	{
		name = "OfflineTrainingValue",
		offsetright = 4,
		offsettop = 224
	}
}

function Character.showStats()
	var_0_0:setImageSource("/game_cyclopedia/images/ui/panel-background")

	local var_16_0 = g_ui.createWidget("CharacterStats", var_0_0)

	var_16_0:setId("CharacterStats")

	local var_16_1 = g_game.getLocalPlayer()

	for iter_16_0, iter_16_1 in ipairs(var_0_30) do
		local var_16_2 = iter_16_1.name:gsub(" ", "")
		local var_16_3 = g_ui.createWidget("StatsLabelIndex", var_16_0.StatsNmesInfor)

		var_16_3:setId(var_16_2)
		var_16_3:setText(iter_16_1.name)
		var_16_3:setMarginTop(iter_16_1.offsettop)
		var_16_3:setMarginLeft(iter_16_1.offsetleft)
	end

	for iter_16_2, iter_16_3 in ipairs(var_0_31) do
		local var_16_4 = g_ui.createWidget("StatsLabelValue", var_16_0.StatsNmesInfor)

		var_16_4:setId(iter_16_3.name)

		if iter_16_2 == 1 then
			var_16_4:setText(comma_value(var_16_1:getLevel()))
		elseif iter_16_2 == 2 then
			var_16_4:setText(comma_value(var_16_1:getExperience()))
		elseif iter_16_2 == 3 then
			local var_16_5, var_16_6 = Character.getExperienceGainRate(var_16_1)

			var_16_4:setText(var_16_5 .. "%")
			var_16_4:setTooltip(var_16_6)
			var_16_4:setColor("#44ad25")
		elseif iter_16_2 == 4 then
			var_16_4:setText(comma_value(var_16_1:getHealth()))
			var_16_4:setTooltip(tr("You have %s of %s Hit Points left", comma_value(var_16_1:getHealth()), comma_value(var_16_1:getMaxHealth())))
		elseif iter_16_2 == 5 then
			var_16_4:setText(comma_value(var_16_1:getMana()))
			var_16_4:setTooltip(tr("You have %s of %s Mana left", comma_value(var_16_1:getMana()), comma_value(var_16_1:getMaxMana())))
		elseif iter_16_2 == 6 then
			var_16_4:setText(var_16_1:getSoul())
		elseif iter_16_2 == 7 then
			var_16_4:setText(comma_value(math.floor(var_16_1:getFreeCapacity())))
			var_16_4:setTooltip(tr("You have %s of %s Capacity left", comma_value(math.floor(var_16_1:getFreeCapacity())), comma_value(math.floor(var_16_1:getTotalCapacity() / 100))))
		elseif iter_16_2 == 8 then
			var_16_4:setText(var_16_1:getSpeed())
		elseif iter_16_2 == 9 then
			local var_16_7 = var_16_1:getRegenerationTime()

			var_16_4:setText(onRegenerationChange(var_16_1, var_16_7))

			local var_16_8 = "You are hungry.\nEat something to regenerate hit points and mana over time"

			if var_16_7 > 0 then
				local var_16_9 = math.floor(var_16_7 / 60)
				local var_16_10 = var_16_7 % 60

				var_16_8 = tr("You are regenerating hit points and mana for %s minutes and %s seconds", tostring(tonumber(var_16_9)), tostring(tonumber(var_16_10)))
			end

			var_16_4:setTooltip(var_16_8)
		elseif iter_16_2 == 10 then
			local var_16_11 = ""
			local var_16_12 = var_16_1:getStamina()
			local var_16_13 = math.floor(var_16_12 / 60)
			local var_16_14 = var_16_12 % 60

			if var_16_12 > 2400 then
				var_16_11 = tr("You have %s hours and %s minutes left and receive ", tostring(tonumber(var_16_13)), tostring(tonumber(var_16_14))) .. "50% more\nexperience (Premium Only)"
			else
				var_16_11 = tr("You have %s hours and %s minutes left", tostring(tonumber(var_16_13)), tostring(tonumber(var_16_14)))
			end

			var_16_4:setTooltip(var_16_11)
			var_16_4:setText(onStaminaChange(var_16_1, var_16_12))
		elseif iter_16_2 == 11 then
			local var_16_15 = var_16_1:getOfflineTrainingTime()
			local var_16_16 = tostring(tonumber(math.floor(var_16_15 / 60)))
			local var_16_17 = tostring(tonumber(var_16_15 % 60))

			var_16_4:setText(onOfflineTrainingChange(var_16_1, var_16_15))
			var_16_4:setTooltip(tr("You have %s hours and %s minutes of offline training time left", var_16_16, var_16_17))
		end

		var_16_4:setMarginTop(iter_16_3.offsettop)
		var_16_4:setMarginRight(iter_16_3.offsetright)
	end

	local var_16_18 = var_16_0.StatsNmesInfor2:recursiveGetChildById("MagicValue")
	local var_16_19 = var_16_0.StatsNmesInfor2:recursiveGetChildById("MagicProgressBar")
	local var_16_20, var_16_21, var_16_22 = Character.getMagicSkillValue(var_16_1)

	var_16_18:setText(var_16_20)
	var_16_18:setTooltip(var_16_21)
	var_16_18:setColor(var_16_22)
	var_16_19:setPercent(var_16_1:getMagicLevelPercent() / 100)
	var_16_19:setTooltip(var_16_21)

	for iter_16_4 = 0, 6 do
		local var_16_23 = var_16_0.StatsNmesInfor2:recursiveGetChildById("skillValue" .. iter_16_4)
		local var_16_24 = var_16_0.StatsNmesInfor2:recursiveGetChildById("skillProgress" .. iter_16_4)
		local var_16_25, var_16_26, var_16_27 = Character.getSkillValue(var_16_1, iter_16_4)

		var_16_23:setText(var_16_25)
		var_16_23:setTooltip(var_16_26)
		var_16_23:setColor(var_16_27)
		var_16_24:setPercent(var_16_1:getSkillLevelPercent(iter_16_4) / 100)
		var_16_24:setTooltip(var_16_26)
	end

	if var_16_1:canBuyExpBoost() then
		var_16_0.StatsNmesInfor.storeButton:setVisible(true)
	else
		var_16_0.StatsNmesInfor.storeButton:setVisible(false)
	end
end

function onOfflineTrainingChange(arg_17_0, arg_17_1)
	if not g_game.getFeature(GameOfflineTrainingTime) then
		return
	end

	local var_17_0 = math.floor(arg_17_1 / 60)
	local var_17_1 = arg_17_1 % 60

	if var_17_1 < 10 then
		var_17_1 = "0" .. var_17_1
	end

	return tostring(var_17_0 .. ":" .. var_17_1)
end

function onRegenerationChange(arg_18_0, arg_18_1)
	if not g_game.getFeature(GamePlayerRegenerationTime) or arg_18_1 < 0 then
		return
	end

	local var_18_0 = math.floor(arg_18_1 / 60)
	local var_18_1 = arg_18_1 % 60

	if var_18_0 < 10 then
		var_18_0 = "0" .. var_18_0
	end

	if var_18_1 < 10 then
		var_18_1 = "0" .. var_18_1
	end

	return tostring(var_18_0 .. ":" .. var_18_1)
end

function onStaminaChange(arg_19_0, arg_19_1)
	local var_19_0 = math.floor(arg_19_1 / 60)
	local var_19_1 = arg_19_1 % 60

	if var_19_1 < 10 then
		var_19_1 = "0" .. var_19_1
	end

	return tostring(var_19_0 .. ":" .. var_19_1)
end

local function var_0_32(arg_20_0, arg_20_1)
	for iter_20_0, iter_20_1 in pairs(arg_20_1) do
		local var_20_0 = arg_20_0:recursiveGetChildById(iter_20_0)

		if var_20_0 then
			var_20_0.value:setText(iter_20_1.text)
			var_20_0:setVisible(iter_20_1.visible)

			if iter_20_1.icon then
				var_20_0.icon:setImageSource(iter_20_1.icon)
			end

			if iter_20_1.tooltip then
				var_20_0:setTooltip(iter_20_1.tooltip)
			end
		end
	end
end

local function var_0_33(arg_21_0, arg_21_1, arg_21_2)
	local var_21_0 = {}

	for iter_21_0 = 1, 3 do
		var_21_0[arg_21_1 .. iter_21_0] = {
			text = "",
			visible = false
		}
	end

	local var_21_1 = 1

	for iter_21_1, iter_21_2 in pairs(arg_21_0.elementMap) do
		if var_21_1 > 3 then
			break
		end

		local var_21_2 = string.format("+%d%% for %s Spells and Runes", iter_21_2, getElementName(iter_21_1))

		var_21_0[arg_21_1 .. var_21_1] = {
			visible = true,
			text = short_text(var_21_2, 25),
			tooltip = var_21_2
		}
		var_21_1 = var_21_1 + 1
	end

	var_0_32(arg_21_2:recursiveGetChildById("rightInfoPanel0"), var_21_0)
end

local function var_0_34(arg_22_0, arg_22_1, arg_22_2, arg_22_3)
	local var_22_0 = {}

	for iter_22_0 = 1, 3 do
		var_22_0[arg_22_1 .. iter_22_0] = {
			text = "",
			visible = false
		}
	end

	local var_22_1 = 1
	local var_22_2 = 0

	for iter_22_1, iter_22_2 in pairs(arg_22_0) do
		if var_22_1 > 3 then
			break
		end

		local var_22_3 = var_0_27[iter_22_1]

		if iter_22_1 ~= 1 and iter_22_1 ~= 6 then
			var_22_3 = var_22_3 .. " Fighting"
		end

		local var_22_4 = string.format("%d from %s", iter_22_2.second, var_22_3)

		var_22_0[arg_22_1 .. var_22_1] = {
			visible = true,
			text = short_text(var_22_4, 25),
			tooltip = string.format("Spell deal damage equal to %d%% of your %s.", iter_22_2.first, var_22_3)
		}
		var_22_1 = var_22_1 + 1
		var_22_2 = var_22_2 + iter_22_2.second
	end

	var_0_32(arg_22_3:recursiveGetChildById(arg_22_2), var_22_0)

	return var_22_2
end

local function var_0_35(arg_23_0, arg_23_1)
	local var_23_0 = {}

	for iter_23_0 = 1, 3 do
		var_23_0["againstBestiary_" .. iter_23_0] = {
			text = "",
			visible = false
		}
	end

	local var_23_1 = 1

	for iter_23_1, iter_23_2 in pairs(arg_23_0.bestiaryDamage) do
		if var_23_1 > 3 then
			break
		end

		local var_23_2 = string.format("+%d%% against %s", iter_23_2, iter_23_1)

		var_23_0["againstBestiary_" .. var_23_1] = {
			visible = true,
			text = short_text(var_23_2, 25),
			tooltip = var_23_2
		}
		var_23_1 = var_23_1 + 1
	end

	var_23_0.againstPowerfulFoes = {
		text = "+" .. arg_23_0.powerfulFoeDamage .. "% against powerful foes",
		visible = arg_23_0.powerfulFoeDamage ~= 0
	}

	var_0_32(arg_23_1:recursiveGetChildById("infoPanel5"), var_23_0)
end

function Character.onCyclopediaOffence(arg_24_0, arg_24_1, arg_24_2, arg_24_3, arg_24_4, arg_24_5, arg_24_6, arg_24_7, arg_24_8, arg_24_9, arg_24_10, arg_24_11, arg_24_12, arg_24_13, arg_24_14)
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")

	var_0_0:setImageSource("/game_cyclopedia/images/ui/panel-background")

	local var_24_0 = g_ui.createWidget("OffenseStats", var_0_0)

	var_0_32(var_24_0:recursiveGetChildById("infoPanel0"), {
		flatDamage = {
			visible = true,
			text = arg_24_3
		},
		flatFromCharacter = {
			text = arg_24_4 .. " from Character Level",
			visible = arg_24_4 ~= 0 and arg_24_5 ~= 0
		},
		flatFromWheel = {
			text = arg_24_5 .. " from Wheel of Destiny",
			visible = arg_24_5 ~= 0
		}
	})
	var_0_32(var_24_0:recursiveGetChildById("infoPanel1"), {
		attackValue = {
			visible = true,
			text = arg_24_6.value,
			icon = "/game_cyclopedia/images/icons/stats/element_" .. arg_24_6.valueElement
		},
		attackFlat = {
			text = arg_24_6.valueFlat .. " from Flat Bonus",
			visible = arg_24_6.valueFlat ~= 0
		},
		attackEquipment = {
			text = arg_24_6.valueEquipment .. " from Equipment",
			visible = arg_24_6.valueEquipment ~= 0
		},
		attackSkill = {
			text = arg_24_6.valueFromSkill .. " from " .. var_0_27[arg_24_6.valueSkill] .. " Fighting",
			visible = arg_24_6.valueFromSkill ~= 0
		},
		attackCombatTatics = {
			text = arg_24_6.valueMastery .. " from Offensive Tatics",
			visible = arg_24_6.valueMastery ~= 0
		},
		convertedDamage = {
			text = "+" .. arg_24_6.valueConverted .. "%",
			visible = arg_24_6.valueConverted ~= 0,
			icon = "/game_cyclopedia/images/icons/stats/element_" .. arg_24_6.valueConvertedElement
		}
	})

	local var_24_1 = arg_24_0[1]

	var_0_32(var_24_0:recursiveGetChildById("infoPanel2"), {
		lifeValue = {
			text = "+" .. var_24_1.skillPercent .. "%",
			visible = var_24_1.skillPercent ~= 0
		},
		lifeEquipment = {
			text = "+" .. var_24_1.fromEquipment .. "% from Equipment",
			visible = var_24_1.fromEquipment ~= 0
		},
		lifeImbuement = {
			text = "+" .. var_24_1.fromImbuement .. "% from Imbuement",
			visible = var_24_1.fromImbuement ~= 0 and (var_24_1.fromSkillWheel ~= 0 or var_24_1.fromEvent ~= 0)
		},
		lifeWheel = {
			text = "+" .. var_24_1.fromSkillWheel .. "% from Wheel of Destiny",
			visible = var_24_1.fromSkillWheel ~= 0
		},
		lifeEvent = {
			text = "+" .. var_24_1.fromEvent .. "% from Event Bonus",
			visible = var_24_1.fromEvent ~= 0
		}
	})

	local var_24_2 = arg_24_0[2]

	var_0_32(var_24_0:recursiveGetChildById("infoPanel3"), {
		manaValue = {
			text = "+" .. var_24_2.skillPercent .. "%",
			visible = var_24_2.skillPercent ~= 0
		},
		manaEquipment = {
			text = "+" .. var_24_2.fromEquipment .. "% from Equipment",
			visible = var_24_2.fromEquipment ~= 0
		},
		manaImbuement = {
			text = "+" .. var_24_2.fromImbuement .. "% from Imbuement",
			visible = var_24_2.fromImbuement ~= 0 and (var_24_2.fromSkillWheel ~= 0 or var_24_2.fromEvent ~= 0)
		},
		manaWheel = {
			text = "+" .. var_24_2.fromSkillWheel .. "% from Wheel of Destiny",
			visible = var_24_2.fromSkillWheel ~= 0
		},
		manaEvent = {
			text = "+" .. var_24_2.fromEvent .. "% from Event Bonus",
			visible = var_24_2.fromEvent ~= 0
		}
	})
	var_0_32(var_24_0:recursiveGetChildById("infoPanel3"), {
		manaOnHit = {
			text = arg_24_11.manaOnHit,
			visible = arg_24_11.manaOnHit ~= 0
		},
		manaOnKill = {
			text = arg_24_11.manaOnKill,
			visible = arg_24_11.manaOnKill ~= 0
		}
	})
	var_0_32(var_24_0:recursiveGetChildById("infoPanel2"), {
		lifeOnHit = {
			text = arg_24_11.healthOnHit,
			visible = arg_24_11.healthOnHit ~= 0
		},
		lifeOnKill = {
			text = arg_24_11.healthOnKill,
			visible = arg_24_11.healthOnKill ~= 0
		}
	})
	var_24_0:recursiveGetChildById("damageAgainst"):setVisible(arg_24_8.powerfulFoeDamage ~= 0 or table.size(arg_24_8.bestiaryDamage) > 0)
	var_0_35(arg_24_8, var_24_0)

	local var_24_3 = var_24_0:recursiveGetChildById("autoAttackExtraDmg")
	local var_24_4 = var_0_34(arg_24_12, "fromMeleeSkill_", "infoPanel6", var_24_0)

	var_24_3:setVisible(not table.empty(arg_24_12))
	var_24_3:getChildById("value"):setText(var_24_4)

	local var_24_5 = var_24_0:recursiveGetChildById("spellExtraDmg")
	local var_24_6 = var_0_34(arg_24_13, "fromSpellSkill_", "infoPanel7", var_24_0)

	var_24_5:setVisible(not table.empty(arg_24_13))
	var_24_5:getChildById("value"):setText(var_24_6)

	local var_24_7 = var_24_0:recursiveGetChildById("spellExtraHeal")
	local var_24_8 = var_0_34(arg_24_14, "fromHealingSkill_", "infoPanel8", var_24_0)

	var_24_7:setVisible(not table.empty(arg_24_14))
	var_24_7:getChildById("value"):setText(var_24_8)

	local var_24_9 = arg_24_0[3]

	var_24_0:recursiveGetChildById("criticalData"):recursiveGetChildById("chanceValue"):setText("+" .. var_24_9.skillPercent .. "%")
	var_0_32(var_24_0:recursiveGetChildById("rightInfoPanel0"), {
		criticalFlatBonus = {
			text = "+" .. var_24_9.fromFlatBonus .. "% from Flat Bonus",
			visible = var_24_9.fromFlatBonus ~= 0 and (var_24_9.fromSkillWheel ~= 0 or var_24_9.fromConcoction ~= 0)
		},
		criticalEquipment = {
			text = "+" .. var_24_9.fromEquipment .. "% from Equipment",
			visible = var_24_9.fromEquipment ~= 0 and (var_24_9.fromSkillWheel ~= 0 or var_24_9.fromConcoction ~= 0)
		},
		criticalImbuement = {
			text = "+" .. var_24_9.fromImbuement .. "% from Imbuement",
			visible = var_24_9.fromImbuement ~= 0 and (var_24_9.fromSkillWheel ~= 0 or var_24_9.fromConcoction ~= 0)
		},
		criticalWheel = {
			text = "+" .. var_24_9.fromSkillWheel .. "% from Wheel of Destiny",
			visible = var_24_9.fromSkillWheel ~= 0
		},
		criticalConcoction = {
			text = "+" .. var_24_9.fromConcoction .. "% from Concoction",
			visible = var_24_9.fromConcoction ~= 0
		}
	})

	local var_24_10 = arg_24_0[4]

	var_24_0:recursiveGetChildById("criticalExtraDmg"):recursiveGetChildById("extraValue"):setText("+" .. var_24_10.skillPercent .. "%")
	var_0_32(var_24_0:recursiveGetChildById("rightInfoPanel0"), {
		criticalFlatBonus = {
			text = "+" .. var_24_10.fromFlatBonus .. "% from Flat Bonus",
			visible = var_24_10.fromFlatBonus ~= 0 and (var_24_10.fromSkillWheel ~= 0 or var_24_10.fromConcoction ~= 0)
		},
		criticalEquipment = {
			text = "+" .. var_24_10.fromEquipment .. "% from Equipment",
			visible = var_24_10.fromEquipment ~= 0 and (var_24_10.fromSkillWheel ~= 0 or var_24_10.fromConcoction ~= 0)
		},
		criticalImbuement = {
			text = "+" .. var_24_10.fromImbuement .. "% from Imbuement",
			visible = var_24_10.fromImbuement ~= 0 and (var_24_10.fromSkillWheel ~= 0 or var_24_10.fromConcoction ~= 0)
		},
		criticalWheel = {
			text = "+" .. var_24_10.fromSkillWheel .. "% from Wheel of Destiny",
			visible = var_24_10.fromSkillWheel ~= 0
		},
		criticalConcoction = {
			text = "+" .. var_24_10.fromConcoction .. "% from Concoction",
			visible = var_24_10.fromConcoction ~= 0
		}
	})
	var_24_0:recursiveGetChildById("criticalChanceType"):setVisible(arg_24_9.runeCritical ~= 0 or arg_24_9.meleeCritical ~= 0 or table.size(arg_24_9.elementMap) > 0)
	var_0_33(arg_24_9, "chanceFromSpells_", var_24_0)
	var_0_32(var_24_0:recursiveGetChildById("rightInfoPanel0"), {
		chanceFromRunes = {
			text = "+" .. arg_24_9.runeCritical .. "% for Offensive Runes",
			visible = arg_24_9.runeCritical ~= 0
		},
		chanceAutoAttack = {
			text = "+" .. arg_24_9.meleeCritical .. "% for Auto-Attack",
			visible = arg_24_9.meleeCritical ~= 0
		}
	})
	var_24_0:recursiveGetChildById("criticalDamageType"):setVisible(arg_24_10.runeCritical ~= 0 or arg_24_10.meleeCritical ~= 0 or table.size(arg_24_10.elementMap) > 0)
	var_0_33(arg_24_10, "damageFromSpells_", var_24_0)
	var_0_32(var_24_0:recursiveGetChildById("rightInfoPanel0"), {
		damageFromRunes = {
			text = "+" .. arg_24_10.runeCritical .. "% for Offensive Runes",
			visible = arg_24_10.runeCritical ~= 0
		},
		damageAutoAttack = {
			text = "+" .. arg_24_10.meleeCritical .. "% for Auto-Attack",
			visible = arg_24_10.meleeCritical ~= 0
		}
	})
	var_0_32(var_24_0:recursiveGetChildById("rightInfoPanel1"), {
		cleaveValue = {
			text = "+" .. arg_24_1 .. "%",
			visible = arg_24_1 ~= 0
		}
	})

	local var_24_11 = var_24_0:recursiveGetChildById("rightInfoPanel2")

	if #arg_24_7 <= 1 then
		local var_24_12 = arg_24_7[1] or 0

		var_0_32(var_24_11, {
			distanceAccuracy = {
				text = "+" .. var_24_12 .. "%",
				visible = var_24_12 ~= 0
			}
		})
	else
		var_24_11:recursiveGetChildById("distanceAccuracy"):setVisible(true)
		var_24_11:recursiveGetChildById("distanceAccuracy"):setMarginBottom(3)

		for iter_24_0, iter_24_1 in pairs(arg_24_7) do
			g_ui.createWidget("InfoMidLabel", var_24_11).value:setText(iter_24_1 .. "% from Range " .. iter_24_0)
		end
	end

	local var_24_13 = var_24_0:recursiveGetChildById("rightInfoPanel3")

	for iter_24_2, iter_24_3 in pairs(arg_24_2) do
		if iter_24_3 ~= 0 then
			var_24_13:recursiveGetChildById("perfectShotLabel"):setVisible(true)
			var_24_13:recursiveGetChildById("shotValue"):setVisible(true)
			var_24_13:recursiveGetChildById("shotValue").value:setText("+" .. iter_24_3 .. " from Range " .. iter_24_2)

			break
		end
	end
end

function Character.onCyclopediaDefence(arg_25_0, arg_25_1, arg_25_2, arg_25_3, arg_25_4, arg_25_5, arg_25_6, arg_25_7, arg_25_8, arg_25_9)
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")

	var_0_0:setImageSource("/game_cyclopedia/images/ui/panel-background")

	local var_25_0 = g_ui.createWidget("DefenseStats", var_0_0)

	local function var_25_1(arg_26_0, arg_26_1)
		for iter_26_0, iter_26_1 in pairs(arg_26_1) do
			local var_26_0 = arg_26_0:recursiveGetChildById(iter_26_0)

			if var_26_0 then
				var_26_0.value:setText(iter_26_1.text)
				var_26_0:setVisible(iter_26_1.visible)

				if iter_26_1.icon then
					var_26_0.icon:setImageSource(iter_26_1.icon)
				end
			end
		end
	end

	var_25_1(var_25_0:recursiveGetChildById("infoPanel0"), {
		defenseValue = {
			visible = true,
			text = arg_25_6.value
		},
		defenceEquipment = {
			text = arg_25_6.valueEquipment .. " from Equipment",
			visible = arg_25_6.valueEquipment ~= 0
		},
		defenceSkill = {
			text = arg_25_6.valueFromSkill .. " from " .. var_0_27[arg_25_6.valueSkill] .. " Fighting",
			visible = arg_25_6.valueFromSkill ~= 0
		},
		defenceWheel = {
			text = arg_25_6.valueMastery .. " from Wheel of Destiny",
			visible = arg_25_6.valueMastery ~= 0
		}
	})
	var_25_1(var_25_0:recursiveGetChildById("infoPanel1"), {
		armorValue = {
			visible = true,
			text = arg_25_5
		}
	})
	var_25_1(var_25_0:recursiveGetChildById("mantraPanel"), {
		mantraValue = {
			text = arg_25_9,
			visible = arg_25_9 > 0
		}
	})
	var_25_1(var_25_0:recursiveGetChildById("infoPanel2"), {
		mitigationValue = {
			visible = true,
			text = "+" .. arg_25_7.skillPercent .. "%"
		},
		mitigationDefense = {
			text = "+" .. arg_25_7.fromDefense .. "% from Defence",
			visible = arg_25_7.fromDefense ~= 0
		},
		mitigationShielding = {
			text = "+" .. arg_25_7.fromShielding .. "% from Shielding",
			visible = arg_25_7.fromShielding ~= 0 and arg_25_7.fromDefense ~= 0
		},
		mitigationEquipment = {
			text = "* " .. arg_25_7.fromEquipment .. "% from Equipment",
			visible = arg_25_7.fromEquipment ~= 100
		},
		mitigationWheel = {
			text = "* " .. arg_25_7.fromSkillWheel .. "% from Wheel of Destiny",
			visible = arg_25_7.fromSkillWheel ~= 0
		}
	})
	var_25_1(var_25_0:recursiveGetChildById("infoPanel3"), {
		magicShield = {
			text = arg_25_1,
			visible = arg_25_1 ~= 0
		},
		directBonus = {
			text = arg_25_2 .. " from Direct Bonus",
			visible = arg_25_2 ~= 0
		},
		percentBonusBonus = {
			text = "* " .. arg_25_3 .. "% from Percentage Bo...",
			visible = arg_25_3 ~= 0
		}
	})
	var_25_1(var_25_0:recursiveGetChildById("infoPanel4"), {
		dodgeValue = {
			text = "+" .. arg_25_0.skillPercent .. "%",
			visible = arg_25_0.skillPercent ~= 0
		},
		fromEquipment = {
			text = "+" .. arg_25_0.fromEquipment .. "% from Equipment",
			visible = arg_25_0.fromEquipment ~= 0 and (arg_25_0.fromSkillWheel ~= 0 or arg_25_0.fromAmplification ~= 0)
		},
		fromAmplification = {
			text = "+" .. arg_25_0.fromAmplification .. "% from Amplification",
			visible = arg_25_0.fromAmplification ~= 0
		},
		fromWheel = {
			text = "+" .. arg_25_0.fromSkillWheel .. "% from Wheel of Destiny",
			visible = arg_25_0.fromSkillWheel ~= 0
		},
		fromEventBonus = {
			text = "+" .. arg_25_0.fromEvent .. "% from Event Bonus",
			visible = arg_25_0.fromEvent ~= 0
		}
	})
	var_25_1(var_25_0:recursiveGetChildById("infoPanel5"), {
		damageReflection = {
			text = arg_25_4,
			visible = arg_25_4 ~= 0
		}
	})

	for iter_25_0 = 0, 11 do
		local var_25_2 = arg_25_8[iter_25_0 + 1] or 0
		local var_25_3 = var_25_0:recursiveGetChildById("element_" .. iter_25_0)

		if var_25_3 then
			local var_25_4 = "#c0c0c0"

			if var_25_2 < 0 then
				var_25_4 = "#ff9854"
			elseif var_25_2 > 0 then
				var_25_4 = "#44ad25"
			end

			var_25_3:recursiveGetChildById("value"):setText(var_25_2 < 0 and var_25_2 .. "%" or "+" .. var_25_2 .. "%")
			var_25_3:recursiveGetChildById("value"):setColor(var_25_4)

			local var_25_5 = var_25_2 < 0 and "increased" or "reduced"
			local var_25_6 = specialTooltips.protection_note

			var_25_3:setTooltip(tr(specialTooltips.protection, getCombatName(iter_25_0), var_25_5, var_25_2, var_25_6))

			if iter_25_0 == 9 or iter_25_0 == 10 then
				var_25_3:setVisible(var_25_2 ~= 0)
			end
		end
	end
end

function Character.onCyclopediaMisc(arg_27_0, arg_27_1, arg_27_2, arg_27_3, arg_27_4, arg_27_5, arg_27_6)
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")

	var_0_0:setImageSource("/game_cyclopedia/images/ui/panel-background")

	local var_27_0 = g_ui.createWidget("MiscStats", var_0_0)

	local function var_27_1(arg_28_0, arg_28_1)
		for iter_28_0, iter_28_1 in pairs(arg_28_1) do
			local var_28_0 = arg_28_0:recursiveGetChildById(iter_28_0)

			if var_28_0 then
				var_28_0.value:setText(iter_28_1.text)
				var_28_0:setVisible(iter_28_1.visible)

				if iter_28_1.icon then
					var_28_0.icon:setImageSource(iter_28_1.icon)
				end
			end
		end
	end

	var_27_1(var_27_0:recursiveGetChildById("infoPanel0"), {
		momentumValue = {
			text = tr("+%s%%", arg_27_0.skillPercent),
			visible = arg_27_0.skillPercent ~= 0
		},
		momentumEquipment = {
			text = tr("+%s%% from Equipment", arg_27_0.fromEquipment),
			visible = arg_27_0.fromEquipment ~= 0
		},
		momentumAmplification = {
			text = tr("+%s%% from Amplification", arg_27_0.fromAmplification),
			visible = arg_27_0.fromAmplification ~= 0
		},
		momentumWheel = {
			text = tr("+%s%% from Wheel of Destiny", arg_27_0.fromSkillWheel),
			visible = arg_27_0.fromSkillWheel ~= 0
		},
		momentumEvent = {
			text = tr("+%s%% from Event Bonus", arg_27_0.fromEvent),
			visible = arg_27_0.fromEvent ~= 0
		}
	})
	var_27_1(var_27_0:recursiveGetChildById("infoPanel1"), {
		transcendenceValue = {
			text = tr("+%s%%", arg_27_1.skillPercent),
			visible = arg_27_1.skillPercent ~= 0
		},
		transcendenceEquipment = {
			text = tr("+%s%% from Equipment", arg_27_1.fromEquipment),
			visible = arg_27_1.fromEquipment ~= 0
		},
		transcendenceAmplification = {
			text = tr("+%s%% from Amplification", arg_27_1.fromAmplification),
			visible = arg_27_1.fromAmplification ~= 0
		},
		transcendenceEvent = {
			text = tr("+%s%% from Event Bonus", arg_27_1.fromEvent),
			visible = arg_27_1.fromEvent ~= 0
		}
	})
	var_27_1(var_27_0:recursiveGetChildById("infoPanel2"), {
		amplificationValue = {
			text = tr("+%s%%", arg_27_2.skillPercent),
			visible = arg_27_2.skillPercent ~= 0
		},
		amplificationEquipment = {
			text = tr("+%s%% from Equipment", arg_27_2.fromEquipment),
			visible = arg_27_2.fromEquipment ~= 0 and arg_27_2.fromEvent ~= 0
		},
		amplificationEvent = {
			text = tr("+%s%% from Event Bonus", arg_27_2.fromEvent),
			visible = arg_27_2.fromEvent ~= 0
		}
	})
	var_27_1(var_27_0:recursiveGetChildById("infoPanel3"), {
		blessingValue = {
			visible = true,
			text = tr("%s/%s", arg_27_3, arg_27_4)
		}
	})

	local var_27_2 = var_27_0:recursiveGetChildById("concoctions")

	var_27_2:destroyChildren()
	var_27_2:getParent():setVisible(not table.empty(arg_27_5))

	for iter_27_0, iter_27_1 in pairs(arg_27_5) do
		local var_27_3 = g_ui.createWidget("MiscItems", var_27_2)

		var_27_3.item:setItemId(iter_27_0)
		var_27_3.item:setVirtualTimer(os.time() + iter_27_1)

		local var_27_4 = g_things.getThingType(iter_27_0):getMarketData().name

		if not var_27_4 or string.empty(var_27_4) then
			var_27_4 = "unkown item"
		end

		var_27_3:setTooltip(tr("%s: %s", var_27_4, getTimeInWords(iter_27_1)))
	end

	local var_27_5 = var_27_0:recursiveGetChildById("cooldowns")

	var_27_5:destroyChildren()
	var_27_5:getParent():setVisible(not table.empty(arg_27_6))

	for iter_27_2, iter_27_3 in pairs(arg_27_6) do
		local var_27_6 = g_ui.createWidget("MiscItems", var_27_5)

		var_27_6.item:setItemId(iter_27_2)
		var_27_6.item:setVirtualTimer(os.time() + iter_27_3)

		local var_27_7 = g_things.getThingType(iter_27_2):getMarketData().name

		if not var_27_7 or string.empty(var_27_7) then
			var_27_7 = "unkown item"
		end

		var_27_6:setTooltip(tr("%s: %s", var_27_7, getTimeInWords(iter_27_3)))
	end
end

function Character.initRecentDeaths()
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	var_0_7 = g_ui.createWidget("RecentDeaths", var_0_0)

	var_0_7:setId("RecentDeaths")
	var_0_0:setImageSource("")
end

function Character.showRecentDeaths(arg_30_0, arg_30_1, arg_30_2)
	if not var_0_7 or not var_0_7:isVisible() then
		return true
	end

	var_0_19 = arg_30_0 == 0 and 1 or arg_30_0
	var_0_20 = arg_30_1 == 0 and 1 or arg_30_1

	var_0_7.pageText:setText(tr("Page %s / %s", var_0_19, var_0_20))
	var_0_7.listDeaths:destroyChildren()

	var_0_9 = {}

	if var_0_19 == var_0_20 then
		var_0_7.nextButton:disable()
	else
		var_0_7.nextButton:enable()
	end

	if var_0_19 == 1 then
		var_0_7.previousButton:disable()
	else
		var_0_7.previousButton:enable()
	end

	local var_30_0 = {}

	for iter_30_0, iter_30_1 in pairs(arg_30_2) do
		table.insert(var_30_0, {
			timestamp = iter_30_0,
			-- o server (imagem atual) manda "<b>(soloed)</b>" na causa da morte;
			-- nosso client nao renderiza rich text, entao removemos as tags
			name = tostring(iter_30_1):gsub("<[^>]->", "")
		})
	end

	table.sort(var_30_0, function(arg_31_0, arg_31_1)
		return arg_31_0.timestamp > arg_31_1.timestamp
	end)

	local var_30_1 = 0

	for iter_30_2, iter_30_3 in ipairs(var_30_0) do
		local var_30_2 = g_ui.createWidget("RecentDeath", var_0_7.listDeaths)

		if var_30_1 == 0 then
			Character.onSelectRecentWidget(var_30_2.rank)
		end

		var_30_2.rank:setText(os.date("%Y-%m-%d, %H:%M:%S", iter_30_3.timestamp))
		var_30_2.name:setText(short_text(iter_30_3.name, 46))

		if #iter_30_3.name > 45 then
			var_30_2.name:setTooltip(iter_30_3.name)
		end

		local var_30_3 = var_30_1 % 2 == 0 and "#484848" or "#414141"

		var_30_1 = var_30_1 + 1

		var_30_2:setBackgroundColor(var_30_3)
	end
end

function Character.changeRecentDeathPage(arg_32_0)
	local var_32_0 = var_0_19

	if arg_32_0 then
		if var_32_0 + 1 <= var_0_20 then
			var_32_0 = var_32_0 + 1
		end
	elseif var_32_0 - 1 >= 1 then
		var_32_0 = var_32_0 - 1
	end

	g_game.requestCyclopediaData(3, 30, var_32_0)
end

function Character.onSelectRecentWidget(arg_33_0)
	local var_33_0 = arg_33_0:getParent()

	for iter_33_0, iter_33_1 in pairs(var_0_9) do
		iter_33_1.widget:setBackgroundColor(iter_33_1.color)
		iter_33_1.widget.rank:setColor("#c0c0c0")
		iter_33_1.widget.name:setColor("#c0c0c0")
	end

	local var_33_1 = var_33_0:getBackgroundColor()

	var_33_0:setBackgroundColor("#585858")
	var_33_0.rank:setColor("#f4f4f4")
	var_33_0.name:setColor("#f4f4f4")

	var_0_9 = {
		{
			widget = var_33_0,
			color = var_33_1
		}
	}
end

function Character.initPvPDeaths()
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	var_0_8 = g_ui.createWidget("RecentPvpKills", var_0_0)

	var_0_8:setId("RecentPvpKills")
	var_0_0:setImageSource("")
end

function Character.showPvPDeaths(arg_35_0, arg_35_1, arg_35_2)
	var_0_21 = arg_35_0 == 0 and 1 or arg_35_0
	var_0_22 = arg_35_1 == 0 and 1 or arg_35_1

	var_0_8.pageText:setText(tr("Page %s / %s", var_0_21, var_0_22))
	var_0_8.listDeaths:destroyChildren()

	var_0_9 = {}

	if var_0_21 == var_0_22 then
		var_0_8.nextButton:disable()
	else
		var_0_8.nextButton:enable()
	end

	if var_0_21 == 1 then
		var_0_8.previousButton:disable()
	else
		var_0_8.previousButton:enable()
	end

	local var_35_0 = {}

	for iter_35_0, iter_35_1 in pairs(arg_35_2) do
		table.insert(var_35_0, {
			timestamp = iter_35_1[1],
			name = iter_35_1[2],
			status = iter_35_1[3]
		})
	end

	table.sort(var_35_0, function(arg_36_0, arg_36_1)
		return arg_36_0.timestamp > arg_36_1.timestamp
	end)

	local var_35_1 = 0

	for iter_35_2, iter_35_3 in ipairs(var_35_0) do
		local var_35_2 = g_ui.createWidget("RecentPvPDeath", var_0_8.listDeaths)

		if var_35_1 == 0 then
			Character.onSelectRecentWidget(var_35_2.rank)
		end

		var_35_2.rank:setText(os.date("%Y-%m-%d, %H:%M:%S", iter_35_3.timestamp))
		var_35_2.name:setText(short_text(iter_35_3.name, 46))

		if #iter_35_3.name > 45 then
			var_35_2.name:setTooltip(iter_35_3.name)
		end

		if iter_35_3.status == 0 then
			var_35_2.status:setText("Justified")
			var_35_2.status:setColor("#44ad25")
		else
			var_35_2.status:setText("Unjustified")
			var_35_2.status:setColor("#d33c3c")
		end

		local var_35_3 = var_35_1 % 2 == 0 and "#484848" or "#414141"

		var_35_1 = var_35_1 + 1

		var_35_2:setBackgroundColor(var_35_3)
	end
end

function Character.changePvPDeathPage(arg_37_0)
	local var_37_0 = var_0_21

	if arg_37_0 then
		if var_37_0 + 1 <= var_0_22 then
			var_37_0 = var_37_0 + 1
		end
	elseif var_37_0 - 1 >= 1 then
		var_37_0 = var_37_0 - 1
	end

	g_game.requestCyclopediaData(4, 30, var_37_0)
end

function Character.initAchievements()
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	var_0_23 = g_ui.createWidget("Achievements", var_0_0)

	var_0_23:setId("Achievements")
	var_0_0:setImageSource("")

	if var_0_26 then
		var_0_26:destroy()

		var_0_26 = nil
	end

	var_0_26 = UIRadioGroup.create()

	var_0_26:addWidget(var_0_23:recursiveGetChildById("allAchievements"))
	var_0_26:addWidget(var_0_23:recursiveGetChildById("lockedAchievements"))
	var_0_26:addWidget(var_0_23:recursiveGetChildById("accomplished"))
	var_0_26:selectWidget(var_0_23:recursiveGetChildById("accomplished"))

	var_0_26.onSelectionChange = AchievementSelectionChange
end

function Character.initSummary()
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	var_0_2 = g_ui.createWidget("Summary", var_0_0)

	var_0_2:setId("Summary")
	var_0_0:setImageSource("")
end

function Character.initAppearences()
	var_0_0 = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	var_0_4 = g_ui.createWidget("Appearances", var_0_0)

	var_0_4:setId("Appearances")
	var_0_0:setImageSource("")

	var_0_5 = UIRadioGroup.create()

	var_0_5:addWidget(var_0_4:recursiveGetChildById("outfits"))
	var_0_5:addWidget(var_0_4:recursiveGetChildById("mounts"))
	var_0_5:addWidget(var_0_4:recursiveGetChildById("familiars"))
	var_0_5:selectWidget(var_0_4:recursiveGetChildById("outfits"))
end

function Character.getExperienceGainRate(arg_41_0)
	local var_41_0 = arg_41_0:getBaseExpRate()
	local var_41_1 = arg_41_0:getLowLevelRate()
	local var_41_2 = arg_41_0:getExpBoostRate()
	local var_41_3 = arg_41_0:getStaminaRate()
	local var_41_4 = (var_41_0 + var_41_1 + var_41_2) * var_41_3 / 100
	local var_41_5 = tr("Your current XP gain rate amounts to %s%s.", var_41_4, "%") .. "\nYour XP gain rate is calculated as follows:\n" .. tr("- Base XP gain rate: %s%s", var_41_0, "%")

	if var_41_1 ~= 0 then
		var_41_5 = tr("%s\n- Low level bonus: +%s%s ", var_41_5, var_41_1, "%") .. "(until level 50)"
	end

	if var_41_2 ~= 0 then
		var_41_5 = tr("%s\n- XP boost: +%s%s ", var_41_5, var_41_2, "%") .. tr("(%s h remaining)", formatTimeBySeconds(arg_41_0:getStoreExpBoostTime()))
	end

	if var_41_3 > 100 then
		local var_41_6 = tostring(var_41_3)

		formattedStr = var_41_6:sub(1, 1) .. "." .. var_41_6:sub(2)
		finalStr = tostring(tonumber(formattedStr))
		var_41_5 = tr("%s\n- Stamina bonus: x%s ", var_41_5, finalStr) .. tr("(%s h remaining)", formatTimeByMinutes(arg_41_0:getStamina() - 2340))
	end

	return var_41_4, var_41_5
end

function Character.getSkillValue(arg_42_0, arg_42_1)
	local var_42_0 = ""
	local var_42_1 = "#bbbbbb"
	local var_42_2 = arg_42_0:getSkillBaseLevel(arg_42_1)
	local var_42_3 = arg_42_0:getSkillLoyalty(arg_42_1)
	local var_42_4 = arg_42_0:getSkillLevel(arg_42_1)
	local var_42_5 = arg_42_0:getSkillLevelPercent(arg_42_1)
	local var_42_6 = var_42_2 + var_42_3
	local var_42_7 = var_42_4 + var_42_3

	if var_42_2 < var_42_4 or var_42_2 < var_42_6 then
		var_42_0 = tr("%s = %s", var_42_7, var_42_2)

		if var_42_2 < var_42_4 then
			var_42_0 = tr("%s +%s", var_42_0, var_42_4 - var_42_2)
			var_42_1 = "#44ad25"
		end

		if var_42_3 > 0 then
			var_42_0 = tr("%s (+%s Loyalty)", var_42_0, var_42_3)
		end
	elseif var_42_4 < var_42_2 then
		var_42_1 = "#c00000"
		var_42_0 = var_42_2 .. " " .. var_42_4 - var_42_2
	else
		var_42_1 = "#bbbbbb"
	end

	if #var_42_0 == 0 then
		var_42_0 = tr("You have %s percent to go", convertSkillPercent(10000 - var_42_5))
	else
		var_42_0 = tr("%s\nYou have %s percent to go", var_42_0, convertSkillPercent(10000 - var_42_5))
	end

	return var_42_7, var_42_0, var_42_1
end

function Character.getMagicSkillValue(arg_43_0)
	local var_43_0 = ""
	local var_43_1 = "#bbbbbb"
	local var_43_2 = arg_43_0:getBaseMagicLevel()
	local var_43_3 = arg_43_0:getMagicLoyalty()
	local var_43_4 = arg_43_0:getMagicLevel()
	local var_43_5 = arg_43_0:getMagicLevelPercent()
	local var_43_6 = var_43_2 + var_43_3
	local var_43_7 = var_43_4 + var_43_3

	if var_43_2 < var_43_4 or var_43_2 < var_43_6 then
		var_43_0 = tr("%s = %s", var_43_7, var_43_2)

		if var_43_2 < var_43_4 then
			var_43_0 = tr("%s +%s", var_43_0, var_43_4 - var_43_2)
			var_43_1 = "#44ad25"
		end

		if var_43_3 > 0 then
			var_43_0 = tr("%s (+%s Loyalty)", var_43_0, var_43_3)
		end
	elseif var_43_4 < var_43_2 then
		var_43_1 = "#c00000"

		skill:setTooltip(var_43_2 .. " " .. var_43_4 - var_43_2)
	else
		var_43_1 = "#bbbbbb"
	end

	if #var_43_0 == 0 then
		var_43_0 = tr("You have %s percent to go", convertSkillPercent(10000 - var_43_5))
	else
		var_43_0 = tr("%s\nYou have %s percent to go", var_43_0, convertSkillPercent(10000 - var_43_5))
	end

	return var_43_7, var_43_0, var_43_1
end

function Character.onCyclopediaBaseInformation(arg_44_0, arg_44_1, arg_44_2, arg_44_3, arg_44_4)
	var_0_12 = {
		name = arg_44_0,
		vocation = arg_44_1,
		level = arg_44_2,
		outfit = arg_44_3,
		title = arg_44_4
	}
end

function Character.onCyclopediaInspect(arg_45_0, arg_45_1, arg_45_2, arg_45_3)
	var_0_11 = {
		name = arg_45_1,
		outfit = arg_45_2,
		playerData = arg_45_3
	}
	var_0_10 = arg_45_0
end

function Character.onChangeView()
	if var_0_2:recursiveGetChildById("showasgrid"):isChecked() then
		Character.showItemSummaryGrid()
	else
		Character.showItemSummaryList()
	end

	var_0_2:recursiveGetChildById("searchSummary"):clearText()
end

function Character.onCyclopediaItemSummary(arg_47_0, arg_47_1, arg_47_2, arg_47_3, arg_47_4)
	if not var_0_2 then
		return true
	end

	var_0_14 = arg_47_0
	var_0_15 = arg_47_1
	var_0_16 = arg_47_2
	var_0_17 = arg_47_3
	var_0_18 = arg_47_4

	var_0_2:recursiveGetChildById("inventory"):setChecked(true)
	Character.showItemSummaryList()
	var_0_2:recursiveGetChildById("searchSummary"):clearText()

	if not var_0_3 then
		var_0_3 = UIRadioGroup.create()

		var_0_3:addWidget(var_0_2:recursiveGetChildById("showaslist"))
		var_0_3:addWidget(var_0_2:recursiveGetChildById("showasgrid"))
		var_0_3:selectWidget(var_0_2:recursiveGetChildById("showaslist"))
	end
end

function Character.showItemSummaryGrid(arg_48_0)
	local var_48_0 = var_0_2:recursiveGetChildById("inventory")
	local var_48_1 = var_0_2:recursiveGetChildById("depot")
	local var_48_2 = var_0_2:recursiveGetChildById("inbox")
	local var_48_3 = var_0_2:recursiveGetChildById("supplystash")
	local var_48_4 = var_0_2:recursiveGetChildById("storeinbox")

	var_0_2.listView:setVisible(false)
	var_0_2.gridView:setVisible(true)
	var_0_2.gridView.grid:destroyChildren()

	local function var_48_5(arg_49_0, arg_49_1)
		local var_49_0 = var_0_14[arg_49_1] and var_0_14[arg_49_1][3] or 0
		local var_49_1 = var_0_15[arg_49_1] and var_0_15[arg_49_1][3] or 0
		local var_49_2 = var_0_16[arg_49_1] and var_0_16[arg_49_1][2] or 0
		local var_49_3 = var_0_17[arg_49_1] and var_0_17[arg_49_1][3] or 0
		local var_49_4 = var_0_18[arg_49_1] and var_0_18[arg_49_1][3] or 0

		return var_0_29:format(arg_49_0, var_49_0, var_49_2, var_49_3, var_49_4, var_49_1)
	end

	if var_48_0:isChecked() then
		for iter_48_0, iter_48_1 in pairs(var_0_14) do
			local var_48_6 = getGeneralItemName(iter_48_1[1])

			if arg_48_0 and not matchText(arg_48_0, var_48_6) then
				-- block empty
			else
				local var_48_7 = g_ui.createWidget("ItemGridView", var_0_2.gridView.grid)

				var_48_7.item:setItemId(iter_48_0)
				var_48_7.item:setItemCount(iter_48_1[3])
				var_48_7.item:setTooltip(var_48_5(var_48_6, iter_48_0))
			end
		end
	end

	if var_48_4:isChecked() then
		for iter_48_2, iter_48_3 in pairs(var_0_15) do
			local var_48_8 = getGeneralItemName(iter_48_2)

			if arg_48_0 and not matchText(arg_48_0, var_48_8) then
				-- block empty
			else
				local var_48_9 = g_ui.createWidget("ItemGridView", var_0_2.gridView.grid)

				var_48_9.item:setItemId(iter_48_2)
				var_48_9.item:setItemCount(iter_48_3[3])
				var_48_9.item:setTooltip(var_48_5(var_48_8, iter_48_2))
			end
		end
	end

	if var_48_3:isChecked() then
		for iter_48_4, iter_48_5 in pairs(var_0_16) do
			local var_48_10 = getGeneralItemName(iter_48_4)

			if arg_48_0 and not matchText(arg_48_0, var_48_10) then
				-- block empty
			else
				local var_48_11 = g_ui.createWidget("ItemGridView", var_0_2.gridView.grid)

				var_48_11.item:setItemId(iter_48_4)
				var_48_11.item:setItemCount(iter_48_5[2])
				var_48_11.item:setTooltip(var_48_5(var_48_10, iter_48_4))
			end
		end
	end

	if var_48_1:isChecked() then
		for iter_48_6, iter_48_7 in pairs(var_0_17) do
			local var_48_12 = getGeneralItemName(iter_48_6)

			if arg_48_0 and not matchText(arg_48_0, var_48_12) then
				-- block empty
			else
				local var_48_13 = g_ui.createWidget("ItemGridView", var_0_2.gridView.grid)

				var_48_13.item:setItemId(iter_48_6)
				var_48_13.item:setItemCount(iter_48_7[3])
				var_48_13.item:setTooltip(var_48_5(var_48_12, iter_48_6))
			end
		end
	end

	if var_48_2:isChecked() then
		for iter_48_8, iter_48_9 in pairs(var_0_18) do
			local var_48_14 = getGeneralItemName(iter_48_8)

			if arg_48_0 and not matchText(arg_48_0, var_48_14) then
				-- block empty
			else
				local var_48_15 = g_ui.createWidget("ItemGridView", var_0_2.gridView.grid)

				var_48_15.item:setItemId(iter_48_8)
				var_48_15.item:setItemCount(iter_48_9[3])
				var_48_15.item:setTooltip(var_48_5(var_48_14, iter_48_8))
			end
		end
	end
end

function Character.showItemSummaryList(arg_50_0)
	local var_50_0 = var_0_2:recursiveGetChildById("inventory")
	local var_50_1 = var_0_2:recursiveGetChildById("depot")
	local var_50_2 = var_0_2:recursiveGetChildById("inbox")
	local var_50_3 = var_0_2:recursiveGetChildById("supplystash")
	local var_50_4 = var_0_2:recursiveGetChildById("storeinbox")

	var_0_2.listView:setVisible(true)
	var_0_2.gridView:setVisible(false)
	var_0_2.listView.listSummary:destroyChildren()

	if var_50_0:isChecked() then
		for iter_50_0, iter_50_1 in pairs(var_0_14) do
			local var_50_5 = getGeneralItemName(iter_50_0)

			if arg_50_0 and not matchText(arg_50_0, var_50_5) then
				-- block empty
			else
				local var_50_6 = g_ui.createWidget("ItemListView", var_0_2.listView.listSummary)

				var_50_6.name:setText(var_50_5)
				var_50_6.item:setItemId(iter_50_0)
				var_50_6.count:setText(iter_50_1[3])
			end
		end
	end

	if var_50_4:isChecked() then
		for iter_50_2, iter_50_3 in pairs(var_0_15) do
			local var_50_7 = getGeneralItemName(iter_50_2)

			if arg_50_0 and not matchText(arg_50_0, var_50_7) then
				-- block empty
			else
				local var_50_8 = g_ui.createWidget("ItemListView", var_0_2.listView.listSummary)

				var_50_8.name:setText(var_50_7)
				var_50_8.item:setItemId(iter_50_2)
				var_50_8.count:setText(iter_50_3[3])
			end
		end
	end

	if var_50_3:isChecked() then
		for iter_50_4, iter_50_5 in pairs(var_0_16) do
			local var_50_9 = getGeneralItemName(iter_50_4)

			if arg_50_0 and not matchText(arg_50_0, var_50_9) then
				-- block empty
			else
				local var_50_10 = g_ui.createWidget("ItemListView", var_0_2.listView.listSummary)

				var_50_10.name:setText(var_50_9)
				var_50_10.item:setItemId(iter_50_4)
				var_50_10.count:setText(iter_50_5[2])
			end
		end
	end

	if var_50_1:isChecked() then
		for iter_50_6, iter_50_7 in pairs(var_0_17) do
			local var_50_11 = getGeneralItemName(iter_50_6)

			if arg_50_0 and not matchText(arg_50_0, var_50_11) then
				-- block empty
			else
				local var_50_12 = g_ui.createWidget("ItemListView", var_0_2.listView.listSummary)

				var_50_12.name:setText(var_50_11)
				var_50_12.item:setItemId(iter_50_6)
				var_50_12.count:setText(iter_50_7[3])
			end
		end
	end

	if var_50_2:isChecked() then
		for iter_50_8, iter_50_9 in pairs(var_0_18) do
			local var_50_13 = getGeneralItemName(iter_50_9[1])

			if arg_50_0 and not matchText(arg_50_0, var_50_13) then
				-- block empty
			else
				local var_50_14 = g_ui.createWidget("ItemListView", var_0_2.listView.listSummary)

				var_50_14.name:setText(var_50_13)
				var_50_14.item:setItemId(iter_50_8)
				var_50_14.count:setText(iter_50_9[3])
			end
		end
	end
end

function Character.onSummarySearch(arg_51_0)
	if var_0_2:recursiveGetChildById("showasgrid"):isChecked() then
		Character.showItemSummaryGrid(arg_51_0:getText())
	else
		Character.showItemSummaryList(arg_51_0:getText())
	end
end

function Character.onCyclopediaAppearances(arg_52_0, arg_52_1, arg_52_2, arg_52_3, arg_52_4)
	var_0_6 = {
		outfitList = arg_52_0,
		outfitColors = arg_52_1,
		mountList = arg_52_2,
		mountColors = arg_52_3,
		familiarList = arg_52_4
	}

	Character.onShowAppearances()
end

function Character.onShowAppearances(arg_53_0)
	local var_53_0 = var_0_4:recursiveGetChildById("outfits"):isChecked()
	local var_53_1 = var_0_4:recursiveGetChildById("mounts"):isChecked()
	local var_53_2 = var_0_4:recursiveGetChildById("familiars"):isChecked()
	local var_53_3 = var_53_0 and var_0_6.outfitList or var_53_1 and var_0_6.mountList or var_0_6.familiarList

	if not var_53_3 then
		return true
	end

	if not arg_53_0 then
		local var_53_4 = {
			outfit = {
				"Show All",
				"Show Standard Outfits",
				"Show Quest Outfits",
				"Show Store Outfits",
				"Show Custom Outfits",
				"Show Battlepass Outfits"
			},
			mount = {
				"Show All",
				"Show Quest Mounts",
				"Show Store Mounts"
			},
			familiar = {
				"Show All",
				"Show Standard Familiars",
				"Show Quest Familiars"
			}
		}
		local var_53_5 = var_0_4:recursiveGetChildById("showAllBox")

		var_53_5:clear()

		if var_53_0 then
			for iter_53_0, iter_53_1 in pairs(var_53_4.outfit) do
				var_53_5:addOption(iter_53_1, nil, true)
			end

			var_53_5:setCurrentOption(var_53_4.outfit[1], nil, true)
		elseif var_53_1 then
			for iter_53_2, iter_53_3 in pairs(var_53_4.mount) do
				var_53_5:addOption(iter_53_3, nil, true)
			end

			var_53_5:setCurrentOption(var_53_4.mount[1], nil, true)
		elseif var_53_2 then
			for iter_53_4, iter_53_5 in pairs(var_53_4.familiar) do
				var_53_5:addOption(iter_53_5, nil, true)
			end

			var_53_5:setCurrentOption(var_53_4.familiar[1], nil, true)
		end
	end

	var_0_4.listOutfit:destroyChildren()

	for iter_53_6, iter_53_7 in pairs(var_53_3) do
		if not Character.appearanceSort(iter_53_7) then
			-- block empty
		else
			local var_53_6 = g_ui.createWidget("CreatureAppearance", var_0_4.listOutfit)

			if var_53_0 or var_53_1 then
				var_53_6.outfit:setOutfitId(iter_53_7[1], iter_53_7[3])
				var_53_6.name:setText(iter_53_7[2])

				if var_53_0 then
					var_53_6.store:setVisible(iter_53_7[4] == 2)
					var_53_6.outfit:setOutfitColors(var_0_6.outfitColors[1][1], var_0_6.outfitColors[1][2], var_0_6.outfitColors[1][3], var_0_6.outfitColors[1][4])
				elseif var_53_1 then
					var_53_6.store:setVisible(iter_53_7[3] == 2)
					var_53_6.outfit:setOutfitColors(var_0_6.mountColors[1][1], var_0_6.mountColors[1][2], var_0_6.mountColors[1][3], var_0_6.mountColors[1][4])
				end
			end

			if var_53_2 then
				var_53_6.outfit:setOutfitId(iter_53_7[1])
				var_53_6.name:setText(iter_53_7[2])

				if iter_53_7[3] == 2 then
					var_53_6.store:setVisible(true)
				end
			end
		end
	end
end

function Character.appearanceSort(arg_54_0)
	local var_54_0 = var_0_4:recursiveGetChildById("outfits"):isChecked()
	local var_54_1 = var_0_4:recursiveGetChildById("mounts"):isChecked()
	local var_54_2 = var_0_4:recursiveGetChildById("familiars"):isChecked()
	local var_54_3 = var_0_0:recursiveGetChildById("showAllBox"):getCurrentOption()

	if var_54_0 then
		if var_54_3 == "Show Standard Outfits" and arg_54_0[4] ~= 1 then
			return false
		elseif var_54_3 == "Show Quest Outfits" and arg_54_0[4] ~= 1 then
			return false
		elseif var_54_3 == "Show Store Outfits" and arg_54_0[4] ~= 2 then
			return false
		elseif var_54_3 == "Show Custom Outfits" and arg_54_0[4] ~= 3 then
			return false
		elseif var_54_3 == "Show Battlepass Outfits" and arg_54_0[4] ~= 4 then
			return false
		end
	elseif var_54_1 then
		if var_54_3 == "Show Quest Mounts" and arg_54_0[3] ~= 1 then
			return false
		elseif var_54_3 == "Show Store Mounts" and arg_54_0[3] ~= 2 then
			return false
		end
	elseif var_54_2 then
		if var_54_3 == "Show Standard Familiars" and arg_54_0[3] ~= 0 then
			return false
		elseif var_54_3 == "Show Quest Familiars" and arg_54_0[3] ~= 2 then
			return false
		end
	end

	return true
end

function Character.onCyclopediaAchievements(arg_55_0, arg_55_1, arg_55_2)
	var_0_26:selectWidget(var_0_23:recursiveGetChildById("accomplished"), true)

	var_0_24 = arg_55_2

	var_0_23:recursiveGetChildById("achievementpointsvalue"):setText(arg_55_0)

	local var_55_0 = {
		0,
		0,
		0,
		0
	}
	local var_55_1 = 0
	local var_55_2 = 0

	var_0_25 = {}

	for iter_55_0, iter_55_1 in pairs(var_0_24) do
		local var_55_3 = iter_55_1.grade

		if not var_55_3 or not var_55_0[var_55_3] then
			-- block empty
		else
			var_55_0[var_55_3] = var_55_0[var_55_3] + 1

			if iter_55_1.secret then
				var_55_2 = var_55_2 + 1
			else
				var_55_1 = var_55_1 + 1
			end

			var_0_25[#var_0_25 + 1] = iter_55_1
		end
	end

	for iter_55_2 = 1, 4 do
		var_0_23:recursiveGetChildById("gradevalue" .. iter_55_2):setText(var_55_0[iter_55_2])
	end

	local var_55_4 = table.size(g_things.getAchievementList())

	var_0_23:recursiveGetChildById("regularLabel"):setText(var_55_1 .. "/" .. var_55_4)
	var_0_23:recursiveGetChildById("regularProgress"):setPercent(var_55_1 / var_55_4 * 100)
	var_0_23:recursiveGetChildById("secretLabel"):setText(var_55_2 .. "/" .. arg_55_1)
	var_0_23:recursiveGetChildById("secretProgress"):setPercent(var_55_2 / arg_55_1 * 100)
	Character.createAchievementList(var_0_25)
end

function Character.createAchievementList(arg_56_0)
	var_0_23.listAchievements:destroyChildren()

	var_0_23:recursiveGetChildById("sortBox").onOptionChange = function(arg_57_0, arg_57_1, arg_57_2)
		var_0_25 = arg_56_0

		if arg_57_1 == "Alphabetically" then
			table.sort(var_0_25, function(arg_58_0, arg_58_1)
				return arg_58_0.name < arg_58_1.name
			end)
		elseif arg_57_1 == "By Grade" then
			table.sort(var_0_25, function(arg_59_0, arg_59_1)
				return arg_59_0.grade > arg_59_1.grade
			end)
		elseif arg_57_1 == "By Unlock Date" then
			table.sort(var_0_25, function(arg_60_0, arg_60_1)
				return arg_60_0.timestamp > arg_60_1.timestamp
			end)
		end

		Character.createAchievementList(var_0_25)
	end

	for iter_56_0, iter_56_1 in pairs(arg_56_0) do
		local var_56_0 = g_ui.createWidget("AchievementBox", var_0_23.listAchievements)
		local var_56_1 = iter_56_1.grade

		for iter_56_2 = 1, var_56_1 do
			g_ui.createWidget("AchievementStar", var_56_0.AchievementsStars)
		end

		var_56_0.achievementName:setText(iter_56_1.name)
		var_56_0.achievementDescription:setText(iter_56_1.description)
		var_56_0.achievementDate:setText(os.date("%Y-%m-%d", iter_56_1.timestamp))
		var_56_0.achievementDate:setVisible(iter_56_1.timestamp > 0)
		var_56_0.achievementSecret:setVisible(iter_56_1.secret)
	end
end

function AchievementSelectionChange(arg_61_0, arg_61_1)
	if not arg_61_1 then
		return
	end

	var_0_25 = {}

	if arg_61_1:getId() == "accomplished" then
		for iter_61_0, iter_61_1 in pairs(var_0_24) do
			var_0_25[#var_0_25 + 1] = iter_61_1
		end

		Character.createAchievementList(var_0_25)
	elseif arg_61_1:getId() == "lockedAchievements" then
		for iter_61_2, iter_61_3 in pairs(g_things.getAchievementList()) do
			if not var_0_24[iter_61_3.id] then
				var_0_25[#var_0_25 + 1] = iter_61_3
			end
		end

		Character.createAchievementList(var_0_25)
	elseif arg_61_1:getId() == "allAchievements" then
		for iter_61_4, iter_61_5 in pairs(g_things.getAchievementList()) do
			if not var_0_24[iter_61_5.id] then
				var_0_25[#var_0_25 + 1] = iter_61_5
			else
				var_0_25[#var_0_25 + 1] = var_0_24[iter_61_5.id]
			end
		end

		Character.createAchievementList(var_0_25)
	end
end
