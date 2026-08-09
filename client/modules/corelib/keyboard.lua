g_keyboard = {}

function translateKeyCombo(arg_1_0)
	if not arg_1_0 or #arg_1_0 == 0 then
		return nil
	end

	local var_1_0 = ""
	local var_1_1 = {
		[23] = "Alt",
		[25] = "Meta",
		[21] = "Ctrl",
		[22] = "Shift"
	}

	for iter_1_0, iter_1_1 in pairs(arg_1_0) do
		if not iter_1_1 then
			return nil
		end

		if var_1_1[iter_1_1] then
			var_1_0 = var_1_0 .. "+" .. var_1_1[iter_1_1]
		elseif #iter_1_1 == 1 and iter_1_1:match("%a") then
			var_1_0 = var_1_0 .. "+" .. iter_1_1:upper()
		else
			var_1_0 = var_1_0 .. "+" .. iter_1_1
		end
	end

	return (var_1_0:sub(2))
end

function getKeyCode(arg_2_0)
	for iter_2_0, iter_2_1 in pairs(KeyCodeDescs) do
		if iter_2_1:lower() == arg_2_0:trim():lower() then
			return iter_2_0
		end
	end
end

function getKeyDesc(arg_3_0)
	for iter_3_0, iter_3_1 in pairs(KeyCodeDescs) do
		if arg_3_0 == iter_3_0 then
			return iter_3_1
		end
	end
end

function retranslateKeyComboDesc(arg_4_0)
	if arg_4_0 == nil then
		error("Unable to translate key combo '" .. arg_4_0 .. "'")
	end

	if type(arg_4_0) == "number" then
		arg_4_0 = tostring(arg_4_0)
	end

	local var_4_0 = {}

	for iter_4_0, iter_4_1 in ipairs(arg_4_0:split("+")) do
		table.insert(var_4_0, iter_4_1)
	end

	return translateKeyCombo(var_4_0)
end

function g_keyboard.determineKeyComboDescription(arg_5_0, arg_5_1, arg_5_2)
	local var_5_0 = {}

	arg_5_1 = arg_5_1 or KeyboardNoModifier

	if not arg_5_2 or string.empty(arg_5_2) or arg_5_0 >= KeyNum0 and arg_5_0 <= KeyNumSlash then
		arg_5_2 = KeyCodeDescs[arg_5_0]
	end

	if arg_5_0 == KeyCtrl or arg_5_0 == KeyShift or arg_5_0 == KeyAlt or arg_5_0 == KeyMeta then
		table.insert(var_5_0, arg_5_0)
	elseif arg_5_2 then
		if bit32.band(arg_5_1, KeyboardCtrlModifier) ~= 0 then
			table.insert(var_5_0, KeyCtrl)
		end

		if bit32.band(arg_5_1, KeyboardMetaModifier) ~= 0 then
			table.insert(var_5_0, KeyMeta)
		end

		if bit32.band(arg_5_1, KeyboardAltModifier) ~= 0 then
			table.insert(var_5_0, KeyAlt)
		end

		if bit32.band(arg_5_1, KeyboardShiftModifier) ~= 0 then
			table.insert(var_5_0, KeyShift)
		end

		table.insert(var_5_0, arg_5_2)
	end

	return translateKeyCombo(var_5_0)
end

determineKeyComboDesc = g_keyboard.determineKeyComboDescription

local function var_0_0(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	if not arg_6_3 or string.empty(arg_6_3) then
		arg_6_3 = KeyCodeDescs[arg_6_1]
	end

	if arg_6_1 == KeyUnknown then
		return false
	end

	local var_6_0 = arg_6_0.boundAloneKeyDownCombos[g_keyboard.determineKeyComboDescription(arg_6_1, KeyboardNoModifier, arg_6_3)]

	signalcall(var_6_0, arg_6_0, arg_6_1)

	local var_6_1 = arg_6_0.boundKeyDownCombos[g_keyboard.determineKeyComboDescription(arg_6_1, arg_6_2, arg_6_3)]

	return signalcall(var_6_1, arg_6_0, arg_6_1, arg_6_3)
end

local function var_0_1(arg_7_0, arg_7_1, arg_7_2)
	if arg_7_1 == KeyUnknown then
		return false
	end

	local var_7_0 = arg_7_0.boundAloneKeyUpCombos[g_keyboard.determineKeyComboDescription(arg_7_1, KeyboardNoModifier)]

	signalcall(var_7_0, arg_7_0, arg_7_1)

	local var_7_1 = arg_7_0.boundKeyUpCombos[g_keyboard.determineKeyComboDescription(arg_7_1, arg_7_2)]

	return signalcall(var_7_1, arg_7_0, arg_7_1)
end

local function var_0_2(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4)
	if not arg_8_4 or string.empty(arg_8_4) then
		arg_8_4 = KeyCodeDescs[arg_8_1]
	end

	if arg_8_1 == KeyUnknown then
		return false
	end

	local var_8_0 = arg_8_0.boundKeyPressCombos[g_keyboard.determineKeyComboDescription(arg_8_1, arg_8_2, arg_8_4)]

	return signalcall(var_8_0, arg_8_0, arg_8_1, arg_8_3, arg_8_4)
end

local function var_0_3(arg_9_0)
	if arg_9_0.boundKeyDownCombos then
		return
	end

	connect(arg_9_0, {
		onKeyDown = var_0_0
	})

	arg_9_0.boundKeyDownCombos = {}
	arg_9_0.boundAloneKeyDownCombos = {}
end

local function var_0_4(arg_10_0)
	if arg_10_0.boundKeyUpCombos then
		return
	end

	connect(arg_10_0, {
		onKeyUp = var_0_1
	})

	arg_10_0.boundKeyUpCombos = {}
	arg_10_0.boundAloneKeyUpCombos = {}
end

local function var_0_5(arg_11_0)
	if arg_11_0.boundKeyPressCombos then
		return
	end

	connect(arg_11_0, {
		onKeyPress = var_0_2
	})

	arg_11_0.boundKeyPressCombos = {}
end

function g_keyboard.bindKeyDown(arg_12_0, arg_12_1, arg_12_2, arg_12_3)
	if not arg_12_0 then
		return true
	end

	arg_12_2 = arg_12_2 or rootWidget

	var_0_3(arg_12_2)

	local var_12_0 = retranslateKeyComboDesc(arg_12_0)

	if arg_12_0 == "Num+NumLock" then
		var_12_0 = arg_12_0
	elseif arg_12_0 == "NumDel" then
		var_12_0 = arg_12_0
	end

	if arg_12_3 then
		connect(arg_12_2.boundAloneKeyDownCombos, var_12_0, arg_12_1)
	else
		connect(arg_12_2.boundKeyDownCombos, var_12_0, arg_12_1)
	end
end

function g_keyboard.bindKeyUp(arg_13_0, arg_13_1, arg_13_2, arg_13_3)
	if not arg_13_0 then
		return true
	end

	arg_13_2 = arg_13_2 or rootWidget

	var_0_4(arg_13_2)

	local var_13_0 = retranslateKeyComboDesc(arg_13_0)

	if arg_13_3 then
		connect(arg_13_2.boundAloneKeyUpCombos, var_13_0, arg_13_1)
	else
		connect(arg_13_2.boundKeyUpCombos, var_13_0, arg_13_1)
	end
end

function g_keyboard.bindKeyPress(arg_14_0, arg_14_1, arg_14_2)
	if not arg_14_0 then
		return true
	end

	arg_14_2 = arg_14_2 or rootWidget

	var_0_5(arg_14_2)

	local var_14_0 = retranslateKeyComboDesc(arg_14_0)

	connect(arg_14_2.boundKeyPressCombos, var_14_0, arg_14_1)
end

local function var_0_6(arg_15_0, arg_15_1)
	local var_15_0
	local var_15_1

	if type(arg_15_0) == "function" then
		var_15_0 = arg_15_0
	elseif type(arg_15_1) == "function" then
		var_15_0 = arg_15_1
	end

	if type(arg_15_0) == "userdata" then
		var_15_1 = arg_15_0
	elseif type(arg_15_1) == "userdata" then
		var_15_1 = arg_15_1
	end

	var_15_1 = var_15_1 or rootWidget

	return var_15_0, var_15_1
end

function g_keyboard.unbindKeyDown(arg_16_0, arg_16_1, arg_16_2, arg_16_3)
	if not arg_16_0 then
		return true
	end

	local var_16_0, var_16_1 = var_0_6(arg_16_1, arg_16_2)
	local var_16_2 = retranslateKeyComboDesc(arg_16_0)

	if arg_16_3 then
		if var_16_1.boundAloneKeyDownCombos == nil then
			return
		end

		disconnect(var_16_1.boundAloneKeyDownCombos, var_16_2, var_16_0)
	else
		if var_16_1.boundKeyDownCombos == nil then
			return
		end

		disconnect(var_16_1.boundKeyDownCombos, var_16_2, var_16_0)
	end
end

function g_keyboard.unbindKeyUp(arg_17_0, arg_17_1, arg_17_2, arg_17_3)
	if not arg_17_0 then
		return true
	end

	local var_17_0, var_17_1 = var_0_6(arg_17_1, arg_17_2)
	local var_17_2 = retranslateKeyComboDesc(arg_17_0)

	if arg_17_3 then
		if var_17_1.boundAloneKeyUpCombos == nil then
			return
		end

		disconnect(var_17_1.boundAloneKeyUpCombos, var_17_2, var_17_0)
	else
		if var_17_1.boundKeyUpCombos == nil then
			return
		end

		disconnect(var_17_1.boundKeyUpCombos, var_17_2, var_17_0)
	end
end

function g_keyboard.unbindKeyPress(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	if not arg_18_0 then
		return true
	end

	local var_18_0, var_18_1 = var_0_6(arg_18_1, arg_18_2)
	local var_18_2 = retranslateKeyComboDesc(arg_18_0)

	if arg_18_3 then
		if var_18_1.boundKeyPressCombos == nil then
			return
		end

		disconnect(var_18_1.boundKeyPressCombos, var_18_2, var_18_0)
	else
		if var_18_1.boundKeyPressCombos == nil then
			return
		end

		disconnect(var_18_1.boundKeyPressCombos, var_18_2, var_18_0)
	end
end

function g_keyboard.getModifiers()
	return g_window.getKeyboardModifiers()
end

function g_keyboard.isKeyPressed(arg_20_0)
	if type(arg_20_0) == "string" then
		arg_20_0 = getKeyCode(arg_20_0)
	end

	return g_window.isKeyPressed(arg_20_0)
end

function g_keyboard.areKeysPressed(arg_21_0)
	for iter_21_0, iter_21_1 in ipairs(arg_21_0:split("+")) do
		for iter_21_2, iter_21_3 in pairs(KeyCodeDescs) do
			if iter_21_3:lower() == iter_21_1:trim():lower() then
				if iter_21_3:lower() == "ctrl" then
					if not g_keyboard.isCtrlPressed() then
						return false
					end
				elseif iter_21_3:lower() == "shift" then
					if not g_keyboard.isShiftPressed() then
						return false
					end
				elseif iter_21_3:lower() == "alt" then
					if not g_keyboard.isAltPressed() then
						return false
					end
				elseif not g_window.isKeyPressed(iter_21_2) then
					return false
				end
			end
		end
	end

	return true
end

function g_keyboard.isKeySetPressed(arg_22_0, arg_22_1)
	arg_22_1 = arg_22_1 or false

	local var_22_0 = {}

	for iter_22_0, iter_22_1 in pairs(arg_22_0) do
		if type(iter_22_1) == "string" then
			iter_22_1 = getKeyCode(iter_22_1)
		end

		if g_window.isKeyPressed(iter_22_1) then
			if not arg_22_1 then
				return true
			end

			table.insert(var_22_0, true)
		end
	end

	return #var_22_0 == #arg_22_0
end

function g_keyboard.isInUse()
	for iter_23_0 = FirstKey, LastKey do
		if g_window.isKeyPressed(key) then
			return true
		end
	end

	return false
end

function g_keyboard.isCtrlPressed()
	return bit32.band(g_window.getKeyboardModifiers(), KeyboardCtrlModifier) ~= 0
end

local var_0_7

local function var_0_8()
	if var_0_7 == nil then
		var_0_7 = g_app and g_app.getOs and g_app.getOs() == "mac" or false
	end

	return var_0_7
end

g_keyboard.macKeySymbols = {
	Meta = "⌃",
	Alt = "⌥",
	Shift = "⇧",
	Ctrl = "⌘"
}

function g_keyboard.displayCombo(arg_26_0)
	if arg_26_0 == nil or not var_0_8() then
		return arg_26_0
	end

	local var_26_0 = ""

	for iter_26_0, iter_26_1 in ipairs(tostring(arg_26_0):split("+")) do
		local var_26_1 = g_keyboard.macKeySymbols[iter_26_1]

		if var_26_1 then
			var_26_0 = var_26_0 .. var_26_1
		elseif var_26_0 == "" then
			var_26_0 = iter_26_1
		else
			var_26_0 = var_26_0 .. iter_26_1
		end
	end

	return var_26_0
end

function g_keyboard.parseDisplayCombo(arg_27_0)
	if arg_27_0 == nil or not var_0_8() then
		return arg_27_0
	end

	local var_27_0 = tostring(arg_27_0)
	local var_27_1 = ""

	for iter_27_0, iter_27_1 in ipairs({
		"Ctrl",
		"Meta",
		"Alt",
		"Shift"
	}) do
		local var_27_2 = g_keyboard.macKeySymbols[iter_27_1]

		if var_27_0:find(var_27_2, 1, true) then
			var_27_0 = var_27_0:gsub(var_27_2, "")
			var_27_1 = var_27_1 .. iter_27_1 .. "+"
		end
	end

	return var_27_1 .. var_27_0
end

function g_keyboard.useSymbolFont(arg_28_0, arg_28_1)
	if arg_28_0 and var_0_8() then
		arg_28_0:setFont(arg_28_1 or "verdanab-ttf-11")
	end
end

function g_keyboard.setComboLabel(arg_29_0, arg_29_1, arg_29_2)
	if not arg_29_0 then
		return
	end

	g_keyboard.useSymbolFont(arg_29_0, arg_29_2)
	arg_29_0:setText(g_keyboard.displayCombo(arg_29_1) or "")
end

local var_0_9 = {
	["Ctrl+Alt+D"] = "Ctrl+Alt+Shift+D"
}

function g_keyboard.unreservedCombo(arg_30_0)
	if arg_30_0 == nil or not var_0_8() then
		return arg_30_0
	end

	return var_0_9[arg_30_0] or arg_30_0
end

function g_keyboard.isMetaPressed()
	return bit32.band(g_window.getKeyboardModifiers(), KeyboardMetaModifier) ~= 0
end

function g_keyboard.isAltPressed()
	return bit32.band(g_window.getKeyboardModifiers(), KeyboardAltModifier) ~= 0
end

function g_keyboard.isShiftPressed()
	return bit32.band(g_window.getKeyboardModifiers(), KeyboardShiftModifier) ~= 0
end

function g_keyboard.bindWalkKey(arg_34_0, arg_34_1)
	if type(arg_34_1) == "function" then
		arg_34_1 = arg_34_1()
	end

	local function var_34_0()
		local var_35_0 = g_game.getLocalPlayer()

		if var_35_0 ~= nil and var_35_0:isSteeringLocked() or KeybindManager.keybindsMuted == true then
			return
		end

		modules.game_playercontrols.changeWalkDir(arg_34_1)
	end

	local function var_34_1()
		local var_36_0 = g_game.getLocalPlayer()

		if var_36_0 ~= nil and var_36_0:isSteeringLocked() or KeybindManager.keybindsMuted == true then
			return
		end

		modules.game_playercontrols.changeWalkDir(arg_34_1, true)
	end

	local function var_34_2()
		local var_37_0 = g_game.getLocalPlayer()

		if var_37_0 ~= nil and var_37_0:isSteeringLocked() or KeybindManager.keybindsMuted == true then
			return
		end

		modules.game_playercontrols.smartWalk(arg_34_1)
	end

	if arg_34_1 == NorthEast or arg_34_1 == SouthEast or arg_34_1 == NorthWest or arg_34_1 == SouthWest then
		g_ui.addDiagonalKey(getKeyCode(arg_34_0))
	end

	g_keyboard.bindKeyDown(arg_34_0, var_34_0, rootWidget:getChildById("gameRootPanel"), true)
	g_keyboard.bindKeyUp(arg_34_0, var_34_1, rootWidget:getChildById("gameRootPanel"), true)
	g_keyboard.bindKeyPress(arg_34_0, var_34_2, rootWidget:getChildById("gameRootPanel"))
end

function g_keyboard.unbindWalkKey(arg_38_0)
	if g_ui.isDiagonalKey(getKeyCode(arg_38_0)) then
		g_ui.removeDiagonalKey(getKeyCode(arg_38_0))
	end

	g_keyboard.unbindKeyDown(arg_38_0, rootWidget:getChildById("gameRootPanel"))
	g_keyboard.unbindKeyUp(arg_38_0, rootWidget:getChildById("gameRootPanel"))
	g_keyboard.unbindKeyPress(arg_38_0, rootWidget:getChildById("gameRootPanel"))
end
