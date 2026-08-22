Bazaar = {}
Bazaar.__index = Bazaar
Bazaar.name = ""
Bazaar.level = 0
Bazaar.vocationId = 0
Bazaar.outfit = {}
Bazaar.worldType = 0
Bazaar.minDuration = 0
Bazaar.maxDuration = 0
Bazaar.minValue = 0
Bazaar.requeriments = {}
Bazaar.characterItems = {}
Bazaar.characterStoreItems = {}
Bazaar.arguments = {}
Bazaar.selectedSlotItem = nil
Bazaar.selectedSlotArgument = nil
Bazaar.selectedArgumentId = -1
Bazaar.setArguments = {}
Bazaar.setItems = {}
Bazaar.tempWidgets = {}
Bazaar.tempWidgetDays = {}
Bazaar.selectedDay = ""
Bazaar.selectedSlotDay = 0
Bazaar.step = 0
Bazaar.sellValue = 0
Bazaar.initialFee = 50
selectedItemRadio = nil

function Bazaar.onCharacterBazarRequeriments(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4, arg_1_5, arg_1_6, arg_1_7, arg_1_8)
	Bazaar.name = arg_1_0
	Bazaar.level = arg_1_1
	Bazaar.vocationId = arg_1_2
	Bazaar.outfit = arg_1_3
	Bazaar.worldType = arg_1_4
	Bazaar.minDuration = arg_1_5
	Bazaar.maxDuration = arg_1_6
	Bazaar.minValue = arg_1_7
	Bazaar.requeriments = arg_1_8
	Bazaar.selectedArgumentId = -1
	Bazaar.setArguments = {}
	Bazaar.setItems = {}
	Bazaar.tempWidgets = {}
	Bazaar.selectedDay = ""
	Bazaar.selectedSlotDay = 0
	Bazaar.step = 0
	Bazaar.sellValue = 0

	Bazaar:resetArguments()
	Bazaar:showRules()
end

function Bazaar.onCharacterBazarItems(arg_2_0)
	Bazaar.characterItems = arg_2_0

	local var_2_0 = bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("content")

	var_2_0.itemButton0:setEnabled(#Bazaar.characterItems > 0)
	var_2_0.itemButton1:setEnabled(#Bazaar.characterItems > 0)
	var_2_0.itemButton2:setEnabled(#Bazaar.characterItems > 0)
	var_2_0.itemButton3:setEnabled(#Bazaar.characterItems > 0)
end

function Bazaar.onCharacterBazarStoreItems(arg_3_0)
	Bazaar.characterStoreItems = arg_3_0
end

function Bazaar.onCharacterBazarInformations(arg_4_0)
	Bazaar.arguments = arg_4_0
end

function closeBazar()
	bazaarWindow:hide()
	showStoreWindow()
end

function Bazaar.showRules(arg_6_0)
	bazaarWindow.contentPanel.rulesPanel:setVisible(true)
	bazaarWindow.contentPanel.characterPanel:setVisible(false)
	bazaarWindow:setText(tr("Character Auction Settings (1/3)"))
	bazaarWindow:focus()

	local var_6_0 = bazaarWindow.contentPanel.rulesPanel.bazaarPanel.rules

	var_6_0:destroyChildren()

	local var_6_1 = true

	for iter_6_0, iter_6_1 in pairs(Bazaar.requeriments) do
		local var_6_2 = g_ui.createWidget("RulesText", var_6_0)

		var_6_2.text:setText(iter_6_0)
		var_6_2.icon:setImageSource("/images/store/icon-" .. (iter_6_1 and "yes" or "no"))

		if not iter_6_1 then
			var_6_1 = false
		end
	end

	if var_6_1 then
		g_game.doThing(false)
		g_game.requestCharacterInformation()
		g_game.doThing(true)
	end

	g_game.doThing(false)
	g_game.requestCharacterCheckInformations()
	g_game.doThing(true)
	bazaarWindow.contentPanel.rulesPanel.next:setEnabled(var_6_1)

	function bazaarWindow.contentPanel.rulesPanel.next.onClick()
		Bazaar:showCharacterInfo()
	end
end

local function var_0_0(arg_8_0)
	if arg_8_0 == 1 then
		return "Knight"
	elseif arg_8_0 == 2 then
		return "Paladin"
	elseif arg_8_0 == 3 then
		return "Sorcerer"
	elseif arg_8_0 == 4 then
		return "Druid"
	elseif arg_8_0 == 5 then
		return "Monk"
	end

	return "None"
end

function Bazaar.showCharacterInfo(arg_9_0)
	bazaarWindow.contentPanel.rulesPanel:setVisible(false)
	bazaarWindow.contentPanel.characterPanel:setVisible(true)
	bazaarWindow:setText(tr("Character Auction Settings (2/3)"))

	local var_9_0 = bazaarWindow:recursiveGetChildById("title")
	local var_9_1 = string.format("%s (%d) | %s | WorldType", Bazaar.name, Bazaar.level, var_0_0(Bazaar.vocationId))

	var_9_0:setText(var_9_1)
	bazaarWindow:recursiveGetChildById("outfitPlaceholder"):setOutfit(Bazaar.outfit)
	bazaarWindow:recursiveGetChildById("priceInputBox"):setText(Bazaar.minValue)

	local var_9_2 = os.date("!*t", Bazaar.minDuration)

	var_9_2.hour = var_9_2.hour + 2

	bazaarWindow:recursiveGetChildById("localDateTimeLabel"):setText(os.date("%Y-%m-%d, %H:%M CEST", os.time(var_9_2)))
	bazaarWindow:recursiveGetChildById("auctionEndDateTimeLabel"):setText(os.date("%Y-%m-%d, %H:%M", Bazaar.maxDuration))
	Bazaar:showInfo()
	bazaarWindow.contentPanel.characterPanel.next:setEnabled(true)
	bazaarWindow.contentPanel.characterPanel.previous:setEnabled(true)
end

function Bazaar.showInfo(arg_10_0)
	bazaarWindow:recursiveGetChildById("infoLabel"):setVisible(true)
	bazaarWindow:recursiveGetChildById("calendarPanel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterItens"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterArguments"):setVisible(false)
	bazaarWindow:recursiveGetChildById("bazaarConfirmation"):setVisible(false)
	Bazaar:setEditEnabled(true)
	bazaarWindow.contentPanel.characterPanel.previous:setEnabled(true)
	bazaarWindow.contentPanel.characterPanel.previous:setVisible(true)

	function bazaarWindow.contentPanel.characterPanel.previous.onClick()
		Bazaar:showRules()
	end

	bazaarWindow.contentPanel.characterPanel.next:setText("Next")
	bazaarWindow.contentPanel.characterPanel.next:setImageSource("/images/ui/buttons")

	function bazaarWindow.contentPanel.characterPanel.next.onClick()
		Bazaar:openConfirmation()
	end

	function bazaarWindow.contentPanel.characterPanel.cancel.onClick()
		closeBazar()
	end

	bazaarWindow:setText(tr("Character Auction Settings (2/3)"))

	local var_10_0 = bazaarWindow:recursiveGetChildById("priceInputBox"):getText()

	Bazaar:checkPriceInput(var_10_0)
end

function Bazaar.openCalendar(arg_14_0)
	bazaarWindow:recursiveGetChildById("infoLabel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("calendarPanel"):setVisible(true)
	bazaarWindow:recursiveGetChildById("characterItens"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterArguments"):setVisible(false)
	bazaarWindow:recursiveGetChildById("bazaarConfirmation"):setVisible(false)
	Bazaar:setEditEnabled(false)
	bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("searchInputBox"):setText("", false)
	bazaarWindow.contentPanel.characterPanel.previous:setVisible(false)
	bazaarWindow.contentPanel.characterPanel.next:setEnabled(true)
	bazaarWindow.contentPanel.characterPanel.next:setText("Ok")

	bazaarWindow.contentPanel.characterPanel.next.onClick = Bazaar.addDayArgument

	function bazaarWindow.contentPanel.characterPanel.cancel.onClick()
		Bazaar:showInfo()
	end

	local var_14_0 = os.date("*t", Bazaar.maxDuration)

	if Bazaar.selectedDay == "" then
		Bazaar.selectedDay = var_14_0.day .. "." .. var_14_0.month .. "." .. var_14_0.year
		Bazaar.selectedSlotDay = Bazaar.maxDuration
	end

	Bazaar:makeCalendar(Bazaar.selectedSlotDay)
	bazaarWindow:recursiveGetChildById("dateLimitLabel"):setText(os.date("%Y-%m-%d, %H:%M", Bazaar.minDuration) .. " and " .. os.date("%Y-%m-%d, %H:%M", Bazaar.maxDuration))
end

function Bazaar.hasSetItem(arg_16_0, arg_16_1)
	for iter_16_0, iter_16_1 in pairs(Bazaar.setItems) do
		if iter_16_1 == arg_16_1 then
			return true
		end
	end

	return false
end

function Bazaar.openItemArgument(arg_17_0, arg_17_1)
	Bazaar.selectedSlotItem = arg_17_1

	bazaarWindow:recursiveGetChildById("infoLabel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("calendarPanel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterItens"):setVisible(true)
	bazaarWindow:recursiveGetChildById("characterArguments"):setVisible(false)
	bazaarWindow:recursiveGetChildById("bazaarConfirmation"):setVisible(false)
	Bazaar:setEditEnabled(false)

	if selectedItemRadio then
		selectedItemRadio:destroy()
	end

	selectedItemRadio = UIRadioGroup.create()

	selectedItemRadio:clearSelected()
	connect(selectedItemRadio, {
		onSelectionChange = Bazaar.onSelectionChange
	})

	local var_17_0 = bazaarWindow:recursiveGetChildById("characterItens").itemCheckList

	var_17_0:destroyChildren()

	for iter_17_0, iter_17_1 in pairs(Bazaar.characterItems) do
		if not Bazaar:hasSetItem(iter_17_1[1]) then
			local var_17_1 = g_ui.createWidget("CharacterBazarItem", var_17_0)

			var_17_1:setItemId(iter_17_1[1])
			var_17_1:setId(iter_17_1[1])

			if iter_17_1[2] ~= 0 then
				var_17_1:setTier(iter_17_1[2])
			end

			var_17_1:setItemCount(iter_17_1[3])

			var_17_1.onDoubleClick = Bazaar.addItemArgument

			selectedItemRadio:addWidget(var_17_1)

			if not selectedItemRadio.selectedWidget then
				selectedItemRadio:selectWidget(var_17_1)
			end
		end
	end

	bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("searchInputBox"):setText("", false)
	bazaarWindow.contentPanel.characterPanel.previous:setVisible(false)

	if selectedItemRadio.selectedWidget then
		bazaarWindow.contentPanel.characterPanel.next:setEnabled(true)
		bazaarWindow.contentPanel.characterPanel.next:setText("Ok")

		bazaarWindow.contentPanel.characterPanel.next.onClick = Bazaar.addItemArgument

		function bazaarWindow.contentPanel.characterPanel.cancel.onClick()
			Bazaar:showInfo()
		end
	end
end

function Bazaar.onSearchItem(arg_19_0, arg_19_1)
	local var_19_0 = #arg_19_1 < 3 and "" or arg_19_1
	local var_19_1 = bazaarWindow:recursiveGetChildById("characterItens").itemCheckList

	for iter_19_0, iter_19_1 in pairs(var_19_1:getChildren()) do
		local var_19_2 = getItemServerName(iter_19_1:getItemId())

		if var_19_0 ~= "" and not string.find(var_19_2, var_19_0) then
			iter_19_1:setVisible(false)
		else
			iter_19_1:setVisible(true)
		end
	end
end

function Bazaar.addItemArgument(arg_20_0)
	local var_20_0 = bazaarWindow:recursiveGetChildById("itemButton" .. Bazaar.selectedSlotItem - 1)

	if var_20_0 then
		var_20_0:setItemId(selectedItemRadio.selectedWidget:getItemId())
		var_20_0:setTier(selectedItemRadio.selectedWidget:getTier())
		var_20_0:setItemCount(selectedItemRadio.selectedWidget:getItemCount())
		var_20_0:setImageSource("/images/ui/34-button")
		var_20_0:setImageClip("0 0 34 34")

		Bazaar.setItems[Bazaar.selectedSlotItem] = var_20_0:getItemId()

		function var_20_0.onClick()
			return
		end
	end

	local var_20_1 = Bazaar.selectedSlotItem
	local var_20_2 = bazaarWindow:recursiveGetChildById("trash" .. Bazaar.selectedSlotItem - 1)

	if var_20_2 then
		var_20_2:setVisible(true)

		function var_20_2.onClick()
			Bazaar:deleteItemArgument(var_20_1)
		end
	end

	Bazaar:showInfo()
end

function Bazaar.deleteItemArgument(arg_23_0, arg_23_1)
	local var_23_0 = bazaarWindow:recursiveGetChildById("itemButton" .. arg_23_1 - 1)

	if var_23_0 then
		var_23_0:setTier(0)
		var_23_0:setItemCount(0)
		var_23_0:setItemId(0)
		var_23_0:setImageSource("/images/store/bazaar-add-item")
		var_23_0:setImageClip("0 0 34 34")

		function var_23_0.onClick()
			Bazaar:openItemArgument(arg_23_1)
		end
	end

	local var_23_1 = bazaarWindow:recursiveGetChildById("trash" .. arg_23_1 - 1)

	if var_23_1 then
		var_23_1:setVisible(false)

		function var_23_1.onClick()
			return
		end
	end

	Bazaar.setItems[arg_23_1] = nil
end

function Bazaar.resetArguments(arg_26_0)
	for iter_26_0 = 1, 4 do
		Bazaar:deleteItemArgument(iter_26_0)
	end

	Bazaar.setItems = {}
	Bazaar.selectedArgumentId = -1
	Bazaar.setArguments = {}

	for iter_26_1 = 1, 5 do
		Bazaar:removeSlotArgument(iter_26_1)
	end

	Bazaar.selectedSlotDay = 0
end

function Bazaar.openCharacterArgument(arg_27_0, arg_27_1)
	Bazaar.selectedSlotArgument = arg_27_1

	bazaarWindow:recursiveGetChildById("infoLabel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("calendarPanel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterItens"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterArguments"):setVisible(true)
	bazaarWindow:recursiveGetChildById("bazaarConfirmation"):setVisible(false)
	Bazaar:setEditEnabled(false)
	bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("searchInputBox"):setText("", false)
	bazaarWindow.contentPanel.characterPanel.previous:setVisible(false)
	bazaarWindow.contentPanel.characterPanel.next:setEnabled(true)
	bazaarWindow.contentPanel.characterPanel.next:setText("Ok")

	bazaarWindow.contentPanel.characterPanel.next.onClick = Bazaar.addArgument

	function bazaarWindow.contentPanel.characterPanel.cancel.onClick()
		Bazaar:showInfo()
	end

	local var_27_0 = bazaarWindow:recursiveGetChildById("characterArguments"):recursiveGetChildById("itemCheckList")

	var_27_0:destroyChildren()
	table.sort(Bazaar.arguments, function(arg_29_0, arg_29_1)
		return arg_29_0[2] < arg_29_1[2]
	end)

	Bazaar.tempWidgets = {}

	for iter_27_0, iter_27_1 in ipairs(Bazaar.arguments) do
		local var_27_1 = iter_27_1[2]
		local var_27_2 = "ArgumentBestiary"

		if var_27_1 == "Skills" then
			var_27_2 = "ArgumentSkills"
		elseif var_27_1 == "Gold" then
			var_27_2 = "ArgumentGold"
		elseif var_27_1 == "Blessings" then
			var_27_2 = "ArgumentBlessing"
		elseif var_27_1 == "Bestiary" then
			var_27_2 = "ArgumentBestiary"
		elseif var_27_1 == "Exaltation Forge" then
			var_27_2 = "ArgumentForge"
		elseif var_27_1 == "Bosstiary" then
			var_27_2 = "ArgumentBosstiary"
		end

		local var_27_3 = g_ui.createWidget(var_27_2, var_27_0)
		local var_27_4 = 42

		for iter_27_2, iter_27_3 in pairs(iter_27_1[3]) do
			if not Bazaar:hasSetArgument(iter_27_2) then
				local var_27_5 = g_ui.createWidget("ArgumentLabel", var_27_3.list)

				var_27_5.icon:setImageClip(iter_27_1[1] * 10 .. " 0 10 10")
				var_27_5.text:setText(iter_27_3)

				var_27_4 = var_27_4 + var_27_5:getHeight()

				var_27_5:setId("Argument_" .. iter_27_2)
				var_27_5:setActionId(iter_27_2)

				if Bazaar.selectedArgumentId == -1 then
					Bazaar.selectedArgumentId = iter_27_2

					var_27_5:setBackgroundColor("#585858")
				end
			end
		end

		var_27_3:setHeight(var_27_4 - 14)

		if var_27_4 == 42 then
			var_27_3:destroy()

			var_27_3 = nil
		else
			table.insert(Bazaar.tempWidgets, var_27_3)
		end
	end
end

function Bazaar.onSelectionChange(arg_30_0, arg_30_1, arg_30_2)
	if arg_30_2 and arg_30_2 ~= arg_30_1 then
		arg_30_2:setBorderWidth(0)
	end

	arg_30_1:setBorderWidth(1)
	arg_30_1:setBorderColor("white")
end

function Bazaar.setEditEnabled(arg_31_0, arg_31_1)
	local var_31_0 = bazaarWindow.contentPanel.characterPanel:recursiveGetChildById("content")

	var_31_0.itemButton0:setEnabled(arg_31_1)
	var_31_0.itemButton1:setEnabled(arg_31_1)
	var_31_0.itemButton2:setEnabled(arg_31_1)
	var_31_0.itemButton3:setEnabled(arg_31_1)
	var_31_0.trash0:setEnabled(arg_31_1)
	var_31_0.trash1:setEnabled(arg_31_1)
	var_31_0.trash2:setEnabled(arg_31_1)
	var_31_0.trash3:setEnabled(arg_31_1)
	var_31_0.priceInputBox:setEnabled(arg_31_1)
	var_31_0.dateTimeButton:setEnabled(arg_31_1)
	var_31_0.salesArgumentButton1:setEnabled(arg_31_1)
	var_31_0.salesArgumentButton2:setEnabled(arg_31_1)
	var_31_0.salesArgumentButton3:setEnabled(arg_31_1)
	var_31_0.salesArgumentButton4:setEnabled(arg_31_1)
	var_31_0.salesArgumentButton5:setEnabled(arg_31_1)
	var_31_0.salesArgumentLabel1:setEnabled(arg_31_1)
	var_31_0.salesArgumentLabel2:setEnabled(arg_31_1)
	var_31_0.salesArgumentLabel3:setEnabled(arg_31_1)
	var_31_0.salesArgumentLabel4:setEnabled(arg_31_1)
	var_31_0.salesArgumentLabel5:setEnabled(arg_31_1)
end

function clearSearchButton(arg_32_0)
	if arg_32_0 == "searchInputBox" then
		bazaarWindow.contentPanel.characterPanel:recursiveGetChildById(arg_32_0):setText("")
	end
end

function Bazaar.selectArgumentId(arg_33_0, arg_33_1)
	if Bazaar.selectedArgumentId ~= -1 then
		local var_33_0 = bazaarWindow:recursiveGetChildById("Argument_" .. Bazaar.selectedArgumentId)

		if var_33_0 then
			var_33_0:setBackgroundColor("#484848")
		end
	end

	local var_33_1 = bazaarWindow:recursiveGetChildById("Argument_" .. arg_33_1)

	if var_33_1 then
		Bazaar.selectedArgumentId = arg_33_1

		var_33_1:setBackgroundColor("#585858")
	end
end

function Bazaar.getArgumentById(arg_34_0, arg_34_1)
	for iter_34_0, iter_34_1 in ipairs(Bazaar.arguments) do
		for iter_34_2, iter_34_3 in pairs(iter_34_1[3]) do
			if iter_34_2 == arg_34_1 then
				return iter_34_1
			end
		end
	end

	return {}
end

function Bazaar.hasSetArgument(arg_35_0, arg_35_1)
	for iter_35_0, iter_35_1 in ipairs(Bazaar.setArguments) do
		if iter_35_1 == arg_35_1 then
			return true
		end
	end

	return false
end

function Bazaar.addArgument(arg_36_0)
	local var_36_0 = bazaarWindow:recursiveGetChildById("salesArgumentLabel" .. Bazaar.selectedSlotArgument)

	if var_36_0 then
		local var_36_1 = bazaarWindow:recursiveGetChildById("Argument_" .. Bazaar.selectedArgumentId)

		if not var_36_1 then
			Bazaar.selectedSlotArgument = -1

			Bazaar:showInfo()

			return
		end

		var_36_0:setText("")
		var_36_0:setTextAutoResize(false)
		var_36_0:setSize("420 20")

		local var_36_2 = Bazaar:getArgumentById(Bazaar.selectedArgumentId)

		var_36_0:setHTML("<img src=\"/images/store/icons-charactertrade-highlights\" width=\"10\" height=\"10\" clip=\"" .. var_36_2[1] * 10 .. " 0 10 10\" offset=\"0 4\" />" .. var_36_1.text:getText())

		Bazaar.setArguments[Bazaar.selectedSlotArgument] = Bazaar.selectedArgumentId
	end

	local var_36_3 = Bazaar.selectedSlotArgument
	local var_36_4 = bazaarWindow:recursiveGetChildById("salesArgumentButton" .. Bazaar.selectedSlotArgument)

	if var_36_4 then
		var_36_4:setImageSource("/images/store/trash-button")

		function var_36_4.onClick()
			Bazaar:removeSlotArgument(var_36_3)
		end
	end

	Bazaar.selectedSlotArgument = -1

	Bazaar:showInfo()
end

function Bazaar.removeSlotArgument(arg_38_0, arg_38_1)
	local var_38_0 = bazaarWindow:recursiveGetChildById("salesArgumentLabel" .. arg_38_1)

	if var_38_0 then
		var_38_0:setText("Add sales argument #" .. arg_38_1)
		var_38_0:setTextAutoResize(true)
		var_38_0:setHTML("")
	end

	local var_38_1 = bazaarWindow:recursiveGetChildById("salesArgumentButton" .. arg_38_1)

	if var_38_1 then
		var_38_1:setImageSource("/images/store/augments-button")

		function var_38_1.onClick()
			Bazaar:openCharacterArgument(arg_38_1)
		end
	end

	Bazaar.setArguments[arg_38_1] = nil
end

function Bazaar.onSearchArgument(arg_40_0, arg_40_1)
	local var_40_0 = #arg_40_1 < 3 and "" or arg_40_1

	for iter_40_0, iter_40_1 in pairs(Bazaar.tempWidgets) do
		local var_40_1 = string.searchEscape(iter_40_1.title:getText():lower())

		if var_40_0 ~= "" and not string.find(var_40_1, var_40_0:lower()) then
			local var_40_2 = 42

			for iter_40_2, iter_40_3 in pairs(iter_40_1.list:getChildren()) do
				local var_40_3 = iter_40_3.text:getText():lower()

				if not string.find(string.searchEscape(var_40_3), var_40_0:lower()) then
					iter_40_3:setVisible(false)
				else
					iter_40_3:setVisible(true)

					var_40_2 = var_40_2 + iter_40_3:getHeight()
				end
			end

			if var_40_2 == 42 then
				iter_40_1:setVisible(false)
			else
				iter_40_1:setHeight(var_40_2 - 14)
				iter_40_1:setVisible(true)
			end
		else
			iter_40_1:setVisible(true)

			local var_40_4 = 42

			for iter_40_4, iter_40_5 in pairs(iter_40_1.list:getChildren()) do
				iter_40_5:setVisible(true)

				var_40_4 = var_40_4 + iter_40_5:getHeight()
			end

			iter_40_1:setHeight(var_40_4 - 14)
		end
	end
end

local function var_0_1(arg_41_0)
	return os.date("*t", arg_41_0).wday
end

function Bazaar.makeCalendar(arg_42_0, arg_42_1)
	local var_42_0 = os.date("*t", arg_42_1)

	var_42_0.day = 1

	local var_42_1 = var_0_1(os.time({
		day = 1,
		year = var_42_0.year,
		month = var_42_0.month
	})) - 1

	if var_42_1 == 0 then
		var_42_1 = 8
	end

	bazaarWindow:recursiveGetChildById("DaysButton"):destroyChildren()
	bazaarWindow:recursiveGetChildById("monthName"):setText(os.date("%B %Y", arg_42_1))

	local var_42_2 = 1
	local var_42_3 = 1
	local var_42_4 = var_42_0.month
	local var_42_5 = var_42_0.year

	for iter_42_0 = 1, 42 do
		local var_42_6 = g_ui.createWidget("DaysButton", bazaarWindow:recursiveGetChildById("DaysButton"))

		if var_42_4 == var_42_0.month and dayExistsInMonth(var_42_2, var_42_4, var_42_5) then
			var_42_6:setImageClip("0 26 36 26")

			if iter_42_0 == var_42_1 then
				var_42_6.day:setText(var_42_2)
				var_42_6:setId(string.format("%d.%d.%d", var_42_2, var_42_4, var_42_5))

				if Bazaar.selectedDay == string.format("%d.%d.%d", var_42_2, var_42_4, var_42_5) then
					var_42_6:setImageClip("0 0 36 26")
				end

				var_42_6.time = os.time({
					year = var_42_0.year,
					month = var_42_4,
					day = var_42_2
				})

				var_42_6:setActionId(var_42_6.time)

				var_42_2 = var_42_2 + 1

				if var_42_6.time > Bazaar.maxDuration or var_42_6.time < Bazaar.minDuration then
					var_42_6:setEnabled(false)
				end
			elseif var_42_2 ~= 1 and dayExistsInMonth(var_42_2, var_42_4, var_42_5) then
				if Bazaar.selectedDay == string.format("%d.%d.%d", var_42_2, var_42_4, var_42_5) then
					var_42_6:setImageClip("0 0 36 26")
				end

				var_42_6.time = os.time({
					year = var_42_0.year,
					month = var_42_4,
					day = var_42_2
				})

				var_42_6.day:setText(var_42_2)
				var_42_6:setId(string.format("%d.%d.%d", var_42_2, var_42_4, var_42_5))
				var_42_6:setActionId(var_42_6.time)

				var_42_2 = var_42_2 + 1

				if var_42_6.time > Bazaar.maxDuration or var_42_6.time < Bazaar.minDuration then
					var_42_6:setEnabled(false)
				end
			else
				local var_42_7 = os.time({
					year = var_42_5,
					month = var_42_4,
					day = var_42_2
				}) - (var_42_1 - iter_42_0) * 86400

				var_42_6:setId(os.date("%d.%m.%Y", var_42_7))

				var_42_6.time = var_42_7

				var_42_6:setActionId(var_42_7)
				var_42_6.day:setText(os.date("%d", var_42_7))
				var_42_6:setImageClip("0 52 36 26")

				if var_42_6.time > Bazaar.minDuration then
					var_42_6:setEnabled(true)

					function var_42_6.onClick()
						Bazaar:setSelectedDay(var_42_6)
						Bazaar:makeCalendar(var_42_6.time)
					end
				else
					var_42_6:setEnabled(false)
				end
			end
		else
			if not dayExistsInMonth(var_42_2, var_42_4, var_42_5) then
				var_42_2 = 1
				var_42_4 = var_42_4 + 1

				if var_42_4 > 12 then
					var_42_4 = 1
					var_42_5 = var_42_5 + 1
				end
			end

			local var_42_8 = os.time({
				year = var_42_5,
				month = var_42_4,
				day = var_42_2
			}) + var_42_3 * 86400

			var_42_6:setId(string.format("%d.%d.%d", var_42_3, var_42_4, var_42_5))
			var_42_6:setActionId(var_42_8)
			var_42_6.day:setText(var_42_3)

			var_42_3 = var_42_3 + 1

			var_42_6:setImageClip("0 52 36 26")

			var_42_6.time = var_42_8

			if var_42_6.time < Bazaar.maxDuration then
				var_42_6:setEnabled(true)

				function var_42_6.onClick()
					Bazaar:setSelectedDay(var_42_6)
					Bazaar:makeCalendar(var_42_6.time)
				end
			else
				var_42_6:setEnabled(false)
			end
		end
	end
end

function dayExistsInMonth(arg_45_0, arg_45_1, arg_45_2)
	local var_45_0 = os.time({
		year = arg_45_2,
		month = arg_45_1,
		day = arg_45_0
	})
	local var_45_1 = os.date("*t", var_45_0)

	return var_45_1.year == arg_45_2 and var_45_1.month == arg_45_1 and var_45_1.day == arg_45_0
end

function Bazaar.setSelectedDay(arg_46_0, arg_46_1)
	local var_46_0 = Bazaar.selectedDay

	if arg_46_1 then
		Bazaar.selectedDay = arg_46_1:getId()
		Bazaar.selectedSlotDay = arg_46_1:getActionId()
	end

	Bazaar:refreshCalendar(var_46_0)
end

function Bazaar.refreshCalendar(arg_47_0, arg_47_1)
	local var_47_0 = bazaarWindow:recursiveGetChildById(arg_47_1)

	if var_47_0 then
		var_47_0:setImageClip("0 26 36 26")
	end

	local var_47_1 = bazaarWindow:recursiveGetChildById(Bazaar.selectedDay)

	if var_47_1 then
		var_47_1:setImageClip("0 0 36 26")
	end
end

function Bazaar.nextMonth(arg_48_0)
	local var_48_0 = os.date("*t")

	Bazaar.step = Bazaar.step + 1

	local var_48_1 = var_48_0.month + Bazaar.step
	local var_48_2 = var_48_0.year

	if var_48_1 > 12 then
		var_48_1 = var_48_1 - 12
		var_48_2 = var_48_2 + 1
	end

	local var_48_3 = os.time({
		day = 1,
		year = var_48_2,
		month = var_48_1
	})

	Bazaar:makeCalendar(var_48_3)
end

function Bazaar.backMonth(arg_49_0)
	local var_49_0 = os.date("*t")

	Bazaar.step = Bazaar.step - 1

	local var_49_1 = var_49_0.month + Bazaar.step
	local var_49_2 = var_49_0.year

	if var_49_1 < 1 then
		var_49_1 = var_49_1 + 12

		local var_49_3 = var_49_2 - 1
	end

	local var_49_4 = os.time({
		day = var_49_0.day,
		year = var_49_0.year,
		month = var_49_1
	})

	Bazaar:makeCalendar(var_49_4)
end

function Bazaar.addDayArgument(arg_50_0)
	local var_50_0 = bazaarWindow:recursiveGetChildById("dateTimeButton")
	local var_50_1 = tonumber(bazaarWindow:recursiveGetChildById("minute"):getCurrentOption().text) or 30
	local var_50_2 = tonumber(bazaarWindow:recursiveGetChildById("hour"):getCurrentOption().text) or 14
	local var_50_3 = os.date("*t", Bazaar.selectedSlotDay)

	Bazaar.selectedSlotDay = os.time({
		year = var_50_3.year,
		month = var_50_3.month,
		day = var_50_3.day,
		hour = var_50_2,
		min = var_50_1
	})

	bazaarWindow:recursiveGetChildById("auctionEndDateTimeLabel"):setText(os.date("%Y-%m-%d, %H:%M", Bazaar.selectedSlotDay))

	Bazaar.selectedDay = os.date("%d.%m.%Y", Bazaar.selectedSlotDay)

	Bazaar:showInfo()
end

function Bazaar.checkPriceInput(arg_51_0, arg_51_1)
	arg_51_1 = tonumber(arg_51_1) or 0

	bazaarWindow.contentPanel.characterPanel.next:setEnabled(arg_51_1 >= Bazaar.initialFee)
	bazaarWindow:recursiveGetChildById("priceInputBox"):setColor(arg_51_1 >= Bazaar.initialFee and "$var-text-cip-color-white" or "$var-text-cip-store-red")

	Bazaar.sellValue = arg_51_1
end

function Bazaar.openConfirmation(arg_52_0)
	bazaarWindow:setText(tr("Character Auction Settings (3/3)"))
	bazaarWindow:recursiveGetChildById("infoLabel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("calendarPanel"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterItens"):setVisible(false)
	bazaarWindow:recursiveGetChildById("characterArguments"):setVisible(false)
	bazaarWindow:recursiveGetChildById("bazaarConfirmation"):setVisible(true)

	if Bazaar.selectedSlotDay == 0 then
		Bazaar.selectedSlotDay = Bazaar.maxDuration
	end

	Bazaar:setEditEnabled(false)
	bazaarWindow.contentPanel.characterPanel.previous:setVisible(false)
	bazaarWindow.contentPanel.characterPanel.next:setEnabled(true)
	bazaarWindow.contentPanel.characterPanel.next:setText("Confirm")
	bazaarWindow.contentPanel.characterPanel.next:setImageSource("/images/ui/buttons-blue")

	function bazaarWindow.contentPanel.characterPanel.next.onClick()
		local var_53_0 = {}
		local var_53_1 = {}
		local var_53_2 = {}

		for iter_53_0 = 1, 4 do
			local var_53_3 = bazaarWindow:recursiveGetChildById("itemButton" .. iter_53_0 - 1)

			if var_53_3 then
				local var_53_4 = var_53_3:getItem()

				if var_53_4 then
					table.insert(var_53_0, var_53_4)
				end
			end
		end

		for iter_53_1 = 1, 5 do
			local var_53_5 = Bazaar.setArguments[iter_53_1]

			if var_53_5 then
				table.insert(var_53_2, var_53_5)
			end
		end

		g_game.sendCharacterAuctionConfirm(Bazaar.sellValue, Bazaar.selectedSlotDay, var_53_0, var_53_1, var_53_2)
	end

	function bazaarWindow.contentPanel.characterPanel.cancel.onClick()
		Bazaar:showInfo()
	end

	local var_52_0 = bazaarWindow:recursiveGetChildById("checkList")

	var_52_0:destroyChildren()

	local var_52_1 = "<table><tbody><tr><td style=\"padding-right: 5px;\"><img src=\"%s\" width=\"12\" height=\"12\" offset=\"2 2\" /></td><td>%s</td></tr></tbody></table>"
	local var_52_2 = g_ui.createWidget("Label", var_52_0)

	var_52_2:setId("check1")
	var_52_2:setColor("$var-text-cip-color")
	var_52_2:setSize("715 15")

	local var_52_3 = " You will be auctioning your character<font color=\"white\">" .. Bazaar.name .. "</font> with a starting price of<font color=\"white\">" .. Bazaar.sellValue .. " </font><img src=\"/images/store/icon-rubinotcointransferable\" width=\"12\" height=\"12\" offset=\"0 2\" />."

	var_52_2:setHTML(string.format(var_52_1, "/images/store/icon-yes", var_52_3))

	local var_52_4 = g_ui.createWidget("Label", var_52_0)

	var_52_4:setId("check2")
	var_52_4:setColor("$var-text-cip-color")
	var_52_4:setSize("715 15")

	local var_52_5 = " The auction will start at the next server save and end on<font color=\"white\">" .. os.date("%Y-%m-%d, %H:%M", Bazaar.selectedSlotDay) .. "</font>"

	var_52_4:setHTML(string.format(var_52_1, "/images/store/icon-yes", var_52_5))

	local var_52_6 = g_ui.createWidget("Label", var_52_0)

	var_52_6:setId("check3")
	var_52_6:setColor("$var-text-cip-color")
	var_52_6:setSize("715 45")

	local var_52_7 = " By confirming the auction, an auction fee of " .. Bazaar.initialFee .. "<img src=\"/images/store/icon-rubinotcointransferable\" width=\"12\" height=\"12\" offset=\"0 2\" /> becomes due which will be deducted from your account's<p>Elysera Coins balance. Further, 8% of the auction's sales revenue will be kept by Elysera as commission.</p>"

	var_52_6:setHTML(string.format(var_52_1, "/images/store/icon-yes", var_52_7))

	local var_52_8 = g_ui.createWidget("Label", var_52_0)

	var_52_8:setId("check4")
	var_52_8:setColor("$var-text-cip-color")
	var_52_8:setSize("715 15")

	local var_52_9 = "<table><tbody><tr><td style=\"padding-right: 5px;\"><img src=\"%s\" width=\"4\" height=\"9\" offset=\"2 2\" /></td><td>%s</td></tr></tbody></table>"
	local var_52_10 = "  Important: Note that the Elysera Coins you receive for selling your character may be partly or completely non-transferable up to 120 days after the auction has ended. Non-transferable Elysera Coins cannot be sold in the Market or gifted to other accounts.\n"

	var_52_8:setHTML(string.format(var_52_9, "/images/store/icon-exclamationmark", var_52_10))

	local var_52_11 = g_ui.createWidget("Label", var_52_0)

	var_52_11:setId("check5")
	var_52_11:setColor("$var-text-cip-color")
	var_52_11:setSize("715 15")

	local var_52_12 = "<table><tbody><tr><td style=\"padding-right: 5px;\"><img src=\"%s\" width=\"4\" height=\"9\" offset=\"2 2\" /></td><td>%s</td></tr></tbody></table>"
	local var_52_13 = "  The 14 days refund period for certain services purchased in the Store expires by putting this character on auction.\n"

	var_52_11:setHTML(string.format(var_52_12, "/images/store/icon-exclamationmark", var_52_13))

	local var_52_14 = g_ui.createWidget("Label", var_52_0)

	var_52_14:setId("check6")
	var_52_14:setColor("$var-text-cip-color")
	var_52_14:setSize("715 15")

	local var_52_15 = "<table><tbody><tr><td style=\"padding-right: 5px;\"><img src=\"%s\" width=\"4\" height=\"9\" offset=\"2 2\" /></td><td>%s</td></tr></tbody></table>"
	local var_52_16 = "  Finally, make sure to remove all items (e.g., letters or other writable documents) with sensitive data (addresses, passwords, etc.) your character may have in its depot or inventory before you confirm the auction.\n"

	var_52_14:setHTML(string.format(var_52_15, "/images/store/icon-exclamationmark", var_52_16))
end
