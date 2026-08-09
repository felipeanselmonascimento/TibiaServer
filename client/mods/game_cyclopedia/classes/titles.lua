Titles = {}
Titles.__index = Titles

local var_0_0
local var_0_1
local var_0_2 = 0
local var_0_3 = 0
local var_0_4 = false
local var_0_5 = {}
local var_0_6 = {
	[true] = "/game_cyclopedia/images/ui/check",
	[false] = "/images/store/icon-no"
}

function Titles.initPanel()
	windowPanel = VisibleCyclopediaPanel:recursiveGetChildById("windowPanel")
	var_0_0 = g_ui.createWidget("CharacterTitles", windowPanel)

	var_0_0:setId("CharacterTitles")
	windowPanel:setImageSource("")

	var_0_3 = 0
	var_0_2 = 0
	var_0_4 = false
	currentTitleLisr = {}

	if var_0_1 then
		var_0_1:destroy()
	end

	var_0_1 = UIRadioGroup.create()

	var_0_1:addWidget(var_0_0:recursiveGetChildById("allBox"))
	var_0_1:addWidget(var_0_0:recursiveGetChildById("permanentBox"))
	var_0_1:addWidget(var_0_0:recursiveGetChildById("temporaryBox"))
	var_0_1:addWidget(var_0_0:recursiveGetChildById("unlockedBox"))
	var_0_1:addWidget(var_0_0:recursiveGetChildById("lockedBox"))
	var_0_1:selectWidget(var_0_0:recursiveGetChildById("allBox"))

	function var_0_1.onSelectionChange(arg_2_0, arg_2_1)
		Titles.show(arg_2_1)
	end
end

function Titles.parseData(arg_3_0, arg_3_1)
	var_0_3 = arg_3_0
	var_0_5 = arg_3_1

	table.sort(arg_3_1, function(arg_4_0, arg_4_1)
		return arg_4_0.name:lower() < arg_4_1.name:lower()
	end)
	Titles.show()
end

function Titles.show(arg_5_0)
	local var_5_0 = var_0_0:recursiveGetChildById("titleListContainer")

	if not var_5_0 or not var_0_0:isVisible() then
		return true
	end

	local var_5_1 = "(No character title selected)"
	local var_5_2 = "allBox"

	if arg_5_0 then
		var_5_2 = arg_5_0:getId()
	end

	local function var_5_3(arg_6_0, arg_6_1)
		if arg_6_0 == "permanentBox" and not arg_6_1.permanent then
			return false
		elseif arg_6_0 == "temporaryBox" and arg_6_1.permanent then
			return false
		elseif arg_6_0 == "unlockedBox" and not arg_6_1.unlocked then
			return false
		elseif arg_6_0 == "lockedBox" and arg_6_1.unlocked then
			return false
		end

		return true
	end

	var_5_0:destroyChildren()

	local var_5_4 = var_0_0:recursiveGetChildById("searchText"):getText()

	for iter_5_0, iter_5_1 in pairs(var_0_5) do
		if type(iter_5_1) ~= "table" or not var_5_3(var_5_2, iter_5_1) then
			-- block empty
		elseif not string.empty(var_5_4) and not matchText(var_5_4, iter_5_1.name) then
			-- block empty
		else
			local var_5_5 = g_ui.createWidget("TitleLabel", var_5_0)

			var_5_5:setBackgroundColor(iter_5_0 % 2 == 0 and "#484848" or "#414141")

			var_5_5.titleData = iter_5_1

			local var_5_6 = var_5_5:recursiveGetChildById("name")
			local var_5_7 = var_5_5:recursiveGetChildById("description")
			local var_5_8 = var_5_5:recursiveGetChildById("permanent")
			local var_5_9 = var_5_5:recursiveGetChildById("unlocked")

			var_5_6:setText(iter_5_1.name)
			var_5_7:setTooltip(iter_5_1.description)
			var_5_7:setVisible(false)
			var_5_8:setImageSource(var_0_6[iter_5_1.permanent])
			var_5_9:setImageSource(var_0_6[iter_5_1.unlocked])

			if iter_5_1.id == var_0_3 then
				var_5_6:setColor("#ff9854")

				var_5_1 = iter_5_1.name
				var_0_4 = iter_5_1.unlocked
			end
		end
	end

	var_5_0.onChildFocusChange = Titles.selectTitle

	if var_0_2 ~= 0 and var_5_0:getChildCount() >= var_0_2 then
		var_5_0:focusChild(var_5_0:getChildByIndex(var_0_2))
	end

	if arg_5_0 then
		return true
	end

	local var_5_10 = var_0_0:recursiveGetChildById("titleLabel")
	local var_5_11 = var_0_0:recursiveGetChildById("removeTitle")
	local var_5_12 = var_0_0:recursiveGetChildById("info")
	local var_5_13 = "#f4f4f4"

	if var_0_3 > 0 and not var_0_4 then
		var_5_13 = "#909090"
	end

	var_5_10:setText(var_5_1)
	var_5_10:setColor(var_5_13)
	var_5_11:setVisible(var_0_3 > 0)
	var_5_12:setVisible(var_0_3 > 0 and not var_0_4)

	local var_5_14 = var_0_3 > 0 and var_0_4 and var_5_1 or ""

	VisibleCyclopediaPanel.outfitWindow.titleLabel:setText(var_5_14)
end

function Titles.selectTitle(arg_7_0, arg_7_1, arg_7_2)
	if arg_7_2 then
		local var_7_0 = arg_7_2:recursiveGetChildById("name")
		local var_7_1 = arg_7_2:recursiveGetChildById("description")
		local var_7_2 = arg_7_2:recursiveGetChildById("editButton")
		local var_7_3 = var_0_3 == arg_7_2.titleData.id and "#ff9854" or "#c0c0c0"

		var_7_0:setColor(var_7_3)
		var_7_2:setVisible(false)
		var_7_1:setVisible(false)
		arg_7_2:setBackgroundColor(arg_7_0:getChildIndex(arg_7_2) % 2 == 0 and "#484848" or "#414141")
	end

	local var_7_4 = arg_7_1:recursiveGetChildById("name")
	local var_7_5 = arg_7_1:recursiveGetChildById("description")
	local var_7_6 = arg_7_1:recursiveGetChildById("editButton")
	local var_7_7 = var_0_3 == arg_7_1.titleData.id and "#ff9854" or "#f4f4f4"
	local var_7_8 = not arg_7_1.titleData.permanent or arg_7_1.titleData.unlocked

	var_7_4:setColor(var_7_7)
	var_7_5:setVisible(true)
	arg_7_1:setBackgroundColor("#585858")
	var_7_6:setVisible(var_7_8)

	var_0_2 = arg_7_0:getChildIndex(arg_7_1)
end

function Titles.onEditTitle()
	local var_8_0 = var_0_0:recursiveGetChildById("titleListContainer")

	if not var_8_0 or not var_0_0:isVisible() then
		return true
	end

	local var_8_1 = var_8_0:getFocusedChild()

	if not var_8_1 then
		return true
	end

	local var_8_2 = var_8_1.titleData
	local var_8_3 = var_8_2.id == var_0_3
	local var_8_4 = g_ui.createWidget("PopupMenu")

	var_8_4:setGameMenu(true)

	if var_8_3 then
		var_8_4:addOption("Remove current character title", function()
			if var_0_4 then
				g_game.updateCharacterTitle(0)
			end

			var_0_3 = 0
			var_0_4 = false

			Titles.show()
		end)
	else
		var_8_4:addOption("Set as character title", function()
			if var_8_2.unlocked then
				g_game.updateCharacterTitle(var_8_2.id)
			end

			var_0_3 = var_8_2.id

			Titles.show()
		end)
	end

	var_8_4:display(mousePos)
end

function Titles.onRemoveTitle()
	g_game.updateCharacterTitle(0)
end

function Titles.onSearchTextChange()
	Titles.show()
end

function Titles.onClearText(arg_13_0)
	local var_13_0 = arg_13_0:getParent()

	if not string.empty(var_13_0:getText()) then
		var_13_0:clearText()
	end
end
