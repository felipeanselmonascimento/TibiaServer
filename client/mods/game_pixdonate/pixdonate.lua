local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14
local var_0_15
local var_0_16
local var_0_17
local var_0_18 = {}
local var_0_19 = -1
local var_0_20 = ""
local var_0_21
local var_0_22 = 0
local var_0_23 = {
	10,
	30,
	50,
	100,
	300,
	500,
	1000,
	2500
}
local var_0_24 = 900
local var_0_25 = 272

function init()
	connect(g_game, {
		onRecvPixData = onRecvPixData,
		onRecvPixURL = onRecvPixURL,
		onGameEnd = onGameEnd
	})
end

function terminate()
	disconnect(g_game, {
		onRecvPixData = onRecvPixData,
		onRecvPixURL = onRecvPixURL,
		onGameEnd = onGameEnd
	})
	stopCountdown()

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end
end

local function var_0_26()
	if var_0_0 then
		return
	end

	var_0_0 = g_ui.displayUI("pixdonate")
	var_0_1 = var_0_0:recursiveGetChildById("mainWindow")
	var_0_2 = var_0_0:recursiveGetChildById("formFieldsPanel")
	var_0_3 = var_0_0:recursiveGetChildById("selectedInfoPanel")
	var_0_4 = var_0_0:recursiveGetChildById("qrResultPanel")
	var_0_5 = var_0_0:recursiveGetChildById("characterNameInput")
	var_0_6 = var_0_0:recursiveGetChildById("cpfInput")
	var_0_7 = var_0_0:recursiveGetChildById("termsCheckbox")
	var_0_8 = var_0_0:recursiveGetChildById("generateButton")
	var_0_9 = var_0_0:recursiveGetChildById("packagesContainer")
	var_0_10 = var_0_0:recursiveGetChildById("selectedPreviewImage")
	var_0_11 = var_0_0:recursiveGetChildById("selectedCoins")
	var_0_12 = var_0_0:recursiveGetChildById("selectedDiscount")
	var_0_13 = var_0_0:recursiveGetChildById("qrCodeImage")
	var_0_14 = var_0_0:recursiveGetChildById("pixKeyText")
	var_0_15 = var_0_0:recursiveGetChildById("countdownLabel")
	var_0_16 = var_0_0:recursiveGetChildById("progressBar")
	var_0_17 = var_0_0:recursiveGetChildById("pixOverlay")
end

function show()
	if not var_0_0 then
		var_0_26()
	end

	loadUserData()
	showFormPanel()
	updateFormState()
	var_0_0:setVisible(true)

	if var_0_17 then
		var_0_17:setOpacity(0)

		local var_4_0 = 0

		local function var_4_1()
			var_4_0 = var_4_0 + 16

			local var_5_0 = math.min(var_4_0 / 200, 1)

			if var_0_17 then
				var_0_17:setOpacity(var_5_0)
			end

			if var_5_0 < 1 then
				scheduleEvent(var_4_1, 16)
			end
		end

		var_4_1()
	end

	if var_0_1 then
		var_0_1:show()
		var_0_1:raise()
		var_0_1:focus()
	end
end

function hide()
	if not var_0_0 then
		return
	end

	stopCountdown()
	saveUserData()

	if var_0_17 then
		local var_6_0 = 0

		local function var_6_1()
			var_6_0 = var_6_0 + 16

			local var_7_0 = math.min(var_6_0 / 200, 1)

			if var_0_17 then
				var_0_17:setOpacity(1 - var_7_0)
			end

			if var_7_0 >= 1 then
				if var_0_0 then
					var_0_0:setVisible(false)
				end
			else
				scheduleEvent(var_6_1, 16)
			end
		end

		var_6_1()
	else
		var_0_0:setVisible(false)
	end
end

function showFormPanel()
	if var_0_2 then
		var_0_2:setVisible(true)
	end

	if var_0_4 then
		var_0_4:setVisible(false)
	end

	stopCountdown()
	updateFormState()
end

function showQRCodePanel()
	if var_0_2 then
		var_0_2:setVisible(false)
	end

	if var_0_3 then
		var_0_3:setVisible(false)
	end

	if var_0_4 then
		var_0_4:setVisible(true)
	end
end

local function var_0_27(arg_10_0, arg_10_1)
	if not var_0_9 then
		return
	end

	local var_10_0 = arg_10_1 % 4
	local var_10_1 = math.floor(arg_10_1 / 4)
	local var_10_2 = 148
	local var_10_3 = 164
	local var_10_4 = 5
	local var_10_5 = var_10_0 * (var_10_2 + var_10_4)
	local var_10_6 = var_10_1 * (var_10_3 + var_10_4)
	local var_10_7 = string.format("/images/store/pix/p-%d", arg_10_0.coins)
	local var_10_8 = g_ui.createWidget("PixPackageCard", var_0_9)

	var_10_8:setId("package_" .. arg_10_1)
	var_10_8:setSize({
		width = var_10_2,
		height = var_10_3
	})
	var_10_8:addAnchor(AnchorTop, "parent", AnchorTop)
	var_10_8:addAnchor(AnchorLeft, "parent", AnchorLeft)
	var_10_8:setMarginTop(var_10_6)
	var_10_8:setMarginLeft(var_10_5)
	var_10_8:setImageSource(var_10_7)
	var_10_8:setEnabled(false)

	function var_10_8.onClick()
		onPackageClick(arg_10_1)
	end

	return var_10_8
end

function onPackageClick(arg_12_0)
	if not var_0_9 then
		return
	end

	local var_12_0 = var_0_9:getChildById("package_" .. arg_12_0)

	if not var_12_0 or not var_12_0:isEnabled() then
		return
	end

	if var_0_4 and var_0_4:isVisible() then
		stopCountdown()
		showFormPanel()
	end

	clearAllPackageSelections()

	local var_12_1 = var_12_0:getChildById("selectedIcon")

	if var_12_1 then
		var_12_1:setVisible(true)
	end

	local var_12_2 = var_12_0:getChildById("selectedBorder")

	if var_12_2 then
		var_12_2:setVisible(true)
	end

	var_0_19 = arg_12_0

	updateSelectedInfo()
	updateFormState()
end

function clearAllPackageSelections()
	if not var_0_9 then
		return
	end

	for iter_13_0 = 0, #var_0_18 - 1 do
		local var_13_0 = var_0_9:getChildById("package_" .. iter_13_0)

		if var_13_0 then
			local var_13_1 = var_13_0:getChildById("selectedIcon")

			if var_13_1 then
				var_13_1:setVisible(false)
			end

			local var_13_2 = var_13_0:getChildById("selectedBorder")

			if var_13_2 then
				var_13_2:setVisible(false)
			end
		end
	end
end

function updateSelectedInfo()
	if var_0_19 < 0 or var_0_19 >= #var_0_18 then
		if var_0_3 then
			var_0_3:setVisible(false)
		end

		return
	end

	local var_14_0 = var_0_18[var_0_19 + 1]

	if var_0_3 then
		var_0_3:setVisible(true)
	end

	if var_0_10 then
		local var_14_1 = math.floor(var_14_0.priceInCents / 100)
		local var_14_2 = var_0_23[1]

		for iter_14_0, iter_14_1 in ipairs(var_0_23) do
			if iter_14_1 <= var_14_1 then
				var_14_2 = iter_14_1
			end
		end

		var_0_10:setImageSource(string.format("/images/ui/payment/offers/small-%d", var_14_2))
	end

	if var_0_11 then
		var_0_11:setText(formatCoins(var_14_0.coins) .. " Elysera Coins")
	end

	if var_0_12 then
		if var_14_0.bonusPercent and var_14_0.bonusPercent > 0 then
			var_0_12:setText(string.format("aproveite %d%% OFF", var_14_0.bonusPercent))
			var_0_12:setVisible(true)
		else
			var_0_12:setVisible(false)
		end
	end
end

function onFormFieldChange()
	updateFormState()
end

function onCpfChange()
	if not var_0_6 then
		return
	end

	local var_16_0 = var_0_6:getText()
	local var_16_1 = var_16_0:gsub("%D", "")

	if #var_16_1 > 11 then
		var_16_1 = var_16_1:sub(1, 11)
	end

	local var_16_2 = formatCPF(var_16_1)

	if var_16_2 ~= var_16_0 then
		var_0_6:setText(var_16_2, false)
	end

	updateFormState()
end

function updateFormState()
	local var_17_0 = var_0_5 and var_0_5:getText():len() > 0
	local var_17_1 = false

	if var_0_6 then
		var_17_1 = #stripCPF(var_0_6:getText()) == 11
	end

	local var_17_2 = var_0_19 >= 0
	local var_17_3 = var_17_0 and var_17_1

	if var_0_9 then
		for iter_17_0 = 0, #var_0_18 - 1 do
			local var_17_4 = var_0_9:getChildById("package_" .. iter_17_0)

			if var_17_4 then
				var_17_4:setEnabled(var_17_3)
			end
		end
	end

	if var_0_7 then
		var_0_7:setEnabled(var_17_3 and var_17_2)
	end

	local var_17_5 = var_17_3 and var_17_2 and var_0_7 and var_0_7:isChecked()

	if var_0_8 then
		var_0_8:setEnabled(var_17_5)
	end
end

function generateQRCode()
	if not validateForm() then
		return
	end

	local var_18_0 = stripCPF(var_0_6:getText())
	local var_18_1 = var_0_18[var_0_19 + 1].coins

	saveUserData()

	if var_0_8 then
		var_0_8:setEnabled(false)
	end

	if var_0_15 then
		var_0_15:setText("AGUARDANDO RESPOSTA...")
	end

	if var_0_14 then
		var_0_14:setText("", false)
	end

	if var_0_13 then
		var_0_13:setImageSource("")
	end

	if var_0_16 then
		var_0_16:setWidth(var_0_25)
	end

	showQRCodePanel()
	g_game.requestPixURL(var_18_1, var_18_0)
end

function validateForm()
	if not var_0_5 or var_0_5:getText():len() == 0 then
		return false
	end

	if not var_0_6 then
		return false
	end

	if #stripCPF(var_0_6:getText()) ~= 11 then
		return false
	end

	if var_0_19 < 0 or var_0_19 >= #var_0_18 then
		return false
	end

	if not var_0_7 or not var_0_7:isChecked() then
		return false
	end

	return true
end

function onRecvPixData(arg_20_0)
	var_0_18 = {}
	var_0_19 = -1

	if not var_0_0 then
		var_0_26()
	end

	if var_0_9 then
		var_0_9:destroyChildren()
	end

	local var_20_0 = {}

	for iter_20_0, iter_20_1 in pairs(arg_20_0) do
		table.insert(var_20_0, {
			coins = iter_20_0,
			price = iter_20_1
		})
	end

	table.sort(var_20_0, function(arg_21_0, arg_21_1)
		return arg_21_0.price < arg_21_1.price
	end)

	local var_20_1 = 0
	local var_20_2 = 0

	if #var_20_0 > 0 then
		var_20_1 = var_20_0[1].price
		var_20_2 = var_20_0[1].coins
	end

	for iter_20_2, iter_20_3 in ipairs(var_20_0) do
		local var_20_3 = {
			bonusPercent = 0,
			coins = iter_20_3.coins,
			priceInCents = iter_20_3.price
		}

		if var_20_2 > 0 and var_20_1 > 0 and iter_20_3.coins ~= var_20_2 then
			local var_20_4 = iter_20_3.coins * var_20_1 / var_20_2
			local var_20_5 = iter_20_3.price

			if var_20_5 < var_20_4 then
				var_20_3.bonusPercent = math.floor((var_20_4 - var_20_5) / var_20_4 * 100)
			end
		end

		table.insert(var_0_18, var_20_3)
		var_0_27(var_20_3, iter_20_2 - 1)
	end

	show()
end

function onRecvPixURL(arg_22_0, arg_22_1)
	if not var_0_0 or not var_0_0:isVisible() then
		return
	end

	if not arg_22_0 or arg_22_0 == "" then
		if var_0_8 then
			var_0_8:setEnabled(true)
		end

		showFormPanel()

		return
	end

	var_0_20 = arg_22_1 or ""

	if var_0_8 then
		var_0_8:setEnabled(true)
	end

	if var_0_14 then
		var_0_14:setText(var_0_20, false)
	end

	HTTP.downloadImage(arg_22_0, function(arg_23_0, arg_23_1)
		if arg_23_1 then
			g_logger.warning("PIX Donate: Failed to download QR image: " .. tostring(arg_23_1))

			return
		end

		if var_0_13 then
			var_0_13:setImageSource(arg_23_0, false)
		end
	end)
	startCountdown(var_0_24)
end

function startCountdown(arg_24_0)
	stopCountdown()

	var_0_22 = arg_24_0

	updateCountdownDisplay()

	local function var_24_0()
		var_0_22 = var_0_22 - 1

		if var_0_22 <= 0 then
			var_0_22 = 0

			updateCountdownDisplay()

			if var_0_15 then
				var_0_15:setText("TEMPO EXPIRADO")
			end

			var_0_21 = nil

			return
		end

		updateCountdownDisplay()

		var_0_21 = scheduleEvent(var_24_0, 1000)
	end

	var_0_21 = scheduleEvent(var_24_0, 1000)
end

function stopCountdown()
	if var_0_21 then
		removeEvent(var_0_21)

		var_0_21 = nil
	end
end

function updateCountdownDisplay()
	local var_27_0 = math.floor(var_0_22 / 60)
	local var_27_1 = var_0_22 % 60

	if var_0_15 then
		var_0_15:setText(string.format("PAGUE EM %02d:%02d MINUTOS", var_27_0, var_27_1))
	end

	if var_0_16 then
		local var_27_2 = math.floor(var_0_25 * (var_0_22 / var_0_24))

		var_0_16:setWidth(var_27_2)
	end
end

function copyPixCode()
	if var_0_20 and var_0_20 ~= "" then
		g_window.setClipboardText(var_0_20)
	end
end

function openTermsURL()
	g_platform.openUrl("https://rubinot.com.br/?subtopic=legaldocuments&page=extendedagreement")
end

function openPrivacyURL()
	g_platform.openUrl("https://rubinot.com.br/?subtopic=legaldocuments&page=agreementmembership")
end

function formatCPF(arg_31_0)
	local var_31_0 = ""

	for iter_31_0 = 1, #arg_31_0 do
		if iter_31_0 == 4 or iter_31_0 == 7 then
			var_31_0 = var_31_0 .. "."
		elseif iter_31_0 == 10 then
			var_31_0 = var_31_0 .. "-"
		end

		var_31_0 = var_31_0 .. arg_31_0:sub(iter_31_0, iter_31_0)
	end

	return var_31_0
end

function stripCPF(arg_32_0)
	return arg_32_0:gsub("%D", "")
end

function formatCoins(arg_33_0)
	local var_33_0 = tostring(arg_33_0)
	local var_33_1 = ""
	local var_33_2 = 0

	for iter_33_0 = #var_33_0, 1, -1 do
		var_33_1 = var_33_0:sub(iter_33_0, iter_33_0) .. var_33_1
		var_33_2 = var_33_2 + 1

		if var_33_2 % 3 == 0 and iter_33_0 > 1 then
			var_33_1 = "." .. var_33_1
		end
	end

	return var_33_1
end

function saveUserData()
	if var_0_5 then
		g_settings.set("pix-donate-character-name", var_0_5:getText())
	end

	if var_0_6 then
		g_settings.set("pix-donate-cpf", var_0_6:getText())
	end
end

function loadUserData()
	if var_0_5 then
		local var_35_0 = g_settings.get("pix-donate-character-name", "")

		if var_35_0 ~= "" then
			var_0_5:setText(var_35_0, false)
		end
	end

	if var_0_6 then
		local var_35_1 = g_settings.get("pix-donate-cpf", "")

		if var_35_1 ~= "" then
			var_0_6:setText(var_35_1, false)
		end
	end
end

function onGameEnd()
	if var_0_0 and var_0_0:isVisible() then
		hide()
	end
end
