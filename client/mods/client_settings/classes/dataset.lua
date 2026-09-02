return {
	layout = {
		value = DEFAULT_LAYOUT
	},
	graphicalCooldown = {
		value = true,
		apply = function(arg_1_0)
			modules.game_actionbar.toggleCooldownOption()

			return true
		end
	},
	showSecondTimestampsInConsole = {
		value = true,
		apply = function(arg_2_0)
			modules.game_console.updateCurrentTab()

			return true
		end
	},
	displayText = {
		value = true,
		apply = function(arg_3_0)
			m_interface.getMapPanel():setDrawTexts(arg_3_0)

			return true
		end
	},
	allActionBar46 = {
		value = false,
		apply = function(arg_4_0)
			local var_4_0 = {
				"actionBarShowLeft1",
				"actionBarShowLeft2",
				"actionBarShowLeft3"
			}

			for iter_4_0, iter_4_1 in pairs(var_4_0) do
				local var_4_1 = GameOptions:getLoadedWindow("actionsBars"):recursiveGetChildById(iter_4_1)

				modules.game_actionbar.configureActionBar(iter_4_1, arg_4_0 and var_4_1:isChecked())
			end

			return true
		end,
		tempApply = function(arg_5_0)
			local var_5_0 = {
				"actionBarShowLeft1",
				"actionBarShowLeft2",
				"actionBarShowLeft3"
			}

			for iter_5_0, iter_5_1 in pairs(var_5_0) do
				local var_5_1 = GameOptions:getLoadedWindow("actionsBars"):recursiveGetChildById(iter_5_1)

				if var_5_1 then
					var_5_1:setColor(arg_5_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
				end
			end

			return true
		end
	},
	timeInventory = {
		value = true,
		apply = function(arg_6_0)
			g_game.enableTimerInvetory(arg_6_0)

			return true
		end
	},
	showOwnHealth = {
		value = true,
		apply = function(arg_7_0)
			m_interface.getMapPanel():setDrawOwnHealth(arg_7_0)

			return true
		end
	},
	storeAskBeforeBuyingProducts = {
		value = true
	},
	openPrivateMessageInNewTab = {
		value = true
	},
	showOthersMarks = {
		value = false
	},
	showNPC = {
		value = true,
		apply = function(arg_8_0)
			m_interface.getMapPanel():setDrawNpcIcon(arg_8_0)

			return true
		end
	},
	actionBarShowBottom1 = {
		value = true,
		apply = function(arg_9_0)
			local var_9_0 = "allActionBar13"
			local var_9_1

			if TempOptions:getOption(var_9_0) ~= nil then
				var_9_1 = TempOptions:getOption(var_9_0)
			elseif GameOptions:getOption(var_9_0) ~= nil then
				var_9_1 = GameOptions:getOption(var_9_0)
			else
				var_9_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowBottom1", var_9_1 and arg_9_0)

			return true
		end,
		tempApply = function(arg_10_0)
			handleTmpActionBarShow("actionBarShowBottom1", arg_10_0, "allActionBar13")

			return true
		end
	},
	actionBarShowBottom2 = {
		value = false,
		apply = function(arg_11_0)
			local var_11_0 = "allActionBar13"
			local var_11_1

			if TempOptions:getOption(var_11_0) ~= nil then
				var_11_1 = TempOptions:getOption(var_11_0)
			elseif GameOptions:getOption(var_11_0) ~= nil then
				var_11_1 = GameOptions:getOption(var_11_0)
			else
				var_11_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowBottom2", var_11_1 and arg_11_0)

			return true
		end,
		tempApply = function(arg_12_0)
			handleTmpActionBarShow("actionBarShowBottom2", arg_12_0, "allActionBar13")

			return true
		end
	},
	actionBarShowBottom3 = {
		value = false,
		apply = function(arg_13_0)
			local var_13_0 = "allActionBar13"
			local var_13_1

			if TempOptions:getOption(var_13_0) ~= nil then
				var_13_1 = TempOptions:getOption(var_13_0)
			elseif GameOptions:getOption(var_13_0) ~= nil then
				var_13_1 = GameOptions:getOption(var_13_0)
			else
				var_13_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowBottom3", var_13_1 and arg_13_0)

			return true
		end,
		tempApply = function(arg_14_0)
			handleTmpActionBarShow("actionBarShowBottom3", arg_14_0, "allActionBar13")

			return true
		end
	},
	actionBarShowLeft1 = {
		value = false,
		apply = function(arg_15_0)
			local var_15_0 = "allActionBar46"
			local var_15_1

			if TempOptions:getOption(var_15_0) ~= nil then
				var_15_1 = TempOptions:getOption(var_15_0)
			elseif GameOptions:getOption(var_15_0) ~= nil then
				var_15_1 = GameOptions:getOption(var_15_0)
			else
				var_15_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowLeft1", var_15_1 and arg_15_0)

			return true
		end,
		tempApply = function(arg_16_0)
			handleTmpActionBarShow("actionBarShowLeft1", arg_16_0, "allActionBar46")

			return true
		end
	},
	actionBarShowLeft2 = {
		value = false,
		apply = function(arg_17_0)
			local var_17_0 = "allActionBar46"
			local var_17_1

			if TempOptions:getOption(var_17_0) ~= nil then
				var_17_1 = TempOptions:getOption(var_17_0)
			elseif GameOptions:getOption(var_17_0) ~= nil then
				var_17_1 = GameOptions:getOption(var_17_0)
			else
				var_17_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowLeft2", var_17_1 and arg_17_0)

			return true
		end,
		tempApply = function(arg_18_0)
			handleTmpActionBarShow("actionBarShowLeft2", arg_18_0, "allActionBar46")

			return true
		end
	},
	actionBarShowLeft3 = {
		value = false,
		apply = function(arg_19_0)
			local var_19_0 = "allActionBar46"
			local var_19_1

			if TempOptions:getOption(var_19_0) ~= nil then
				var_19_1 = TempOptions:getOption(var_19_0)
			elseif GameOptions:getOption(var_19_0) ~= nil then
				var_19_1 = GameOptions:getOption(var_19_0)
			else
				var_19_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowLeft3", var_19_1 and arg_19_0)

			return true
		end,
		tempApply = function(arg_20_0)
			handleTmpActionBarShow("actionBarShowLeft3", arg_20_0, "allActionBar46")

			return true
		end
	},
	actionBarShowRight1 = {
		value = false,
		apply = function(arg_21_0)
			local var_21_0 = "allActionBar79"
			local var_21_1

			if TempOptions:getOption(var_21_0) ~= nil then
				var_21_1 = TempOptions:getOption(var_21_0)
			elseif GameOptions:getOption(var_21_0) ~= nil then
				var_21_1 = GameOptions:getOption(var_21_0)
			else
				var_21_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowRight1", var_21_1 and arg_21_0)

			return true
		end,
		tempApply = function(arg_22_0)
			handleTmpActionBarShow("actionBarShowRight1", arg_22_0, "allActionBar79")

			return true
		end
	},
	actionBarShowRight2 = {
		value = false,
		apply = function(arg_23_0)
			local var_23_0 = "allActionBar79"
			local var_23_1

			if TempOptions:getOption(var_23_0) ~= nil then
				var_23_1 = TempOptions:getOption(var_23_0)
			elseif GameOptions:getOption(var_23_0) ~= nil then
				var_23_1 = GameOptions:getOption(var_23_0)
			else
				var_23_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowRight2", var_23_1 and arg_23_0)

			return true
		end,
		tempApply = function(arg_24_0)
			handleTmpActionBarShow("actionBarShowRight2", arg_24_0, "allActionBar79")

			return true
		end
	},
	actionBarShowRight3 = {
		value = false,
		apply = function(arg_25_0)
			local var_25_0 = "allActionBar79"
			local var_25_1

			if TempOptions:getOption(var_25_0) ~= nil then
				var_25_1 = TempOptions:getOption(var_25_0)
			elseif GameOptions:getOption(var_25_0) ~= nil then
				var_25_1 = GameOptions:getOption(var_25_0)
			else
				var_25_1 = false
			end

			modules.game_actionbar.configureActionBar("actionBarShowRight3", var_25_1 and arg_25_0)

			return true
		end,
		tempApply = function(arg_26_0)
			handleTmpActionBarShow("actionBarShowRight3", arg_26_0, "allActionBar79")

			return true
		end
	},
	profile = {
		value = "1"
	},
	ambientLight = {
		value = 100,
		apply = function(arg_27_0)
			local var_27_0 = m_interface.getMapPanel()

			var_27_0:setMinimumAmbientLight(arg_27_0 / 100)
			var_27_0:setDrawLights(GameOptions:getOption("enableLights") and arg_27_0 < 100)

			return true
		end,
		tempApply = function(arg_28_0)
			local var_28_0 = GameOptions:getLoadedWindow("effects")
			local var_28_1 = var_28_0:recursiveGetChildById("enableLights")

			if var_28_1 and not var_28_1:isChecked() then
				return true
			end

			local var_28_2 = var_28_0:recursiveGetChildById("ambientLabel")

			if var_28_2 then
				var_28_2:setText(tr("Ambient Light: %d %%", arg_28_0))
			end

			return true
		end
	},
	hidePlayerBars = {
		value = false,
		apply = function(arg_29_0)
			m_interface.getMapPanel():setDrawPlayerBars(arg_29_0)

			return true
		end
	},
	storeNotification = {
		value = true
	},
	containerPanel = {
		value = 8
	},
	containerMoveToManagedContainerRecursive = {
		value = false
	},
	showStatusOthersMessagesInConsole = {
		value = true
	},
	walkTeleportDelay = {
		value = 200
	},
	optimizationLevel = {
		value = 1,
		apply = function(arg_30_0)
			g_adaptiveRenderer.setLevel(arg_30_0 - 2)

			return true
		end
	},
	musicSoundVolume = {
		value = 100,
		apply = function(arg_31_0)
			if g_sounds ~= nil then
				g_sounds.getChannel(SoundChannels.Music):setGain(arg_31_0 / 100)
			end

			return true
		end
	},
	hotkeyDelay = {
		value = 120,
		apply = function(arg_32_0)
			local var_32_0 = GameOptions:getLoadedWindow("controls"):recursiveGetChildById("delayLabel")

			if var_32_0 then
				var_32_0:setText(tr("Keyboard Delay: %d ms", arg_32_0))

				if arg_32_0 < 50 then
					var_32_0:setColor("$var-text-cip-store-red")
				elseif arg_32_0 < 250 then
					var_32_0:setColor("$var-text-cip-color-orange")
				else
					var_32_0:setColor("$var-text-cip-color")
				end

				if not m_settings.getOption("hotkeyDelayNative") then
					rootWidget:getChildById("gameRootPanel"):setAutoRepeatDelay(math.max(0, tonumber(arg_32_0)))
				end
			end

			if m_settings.getOption("hotkeyDelayNative") then
				var_32_0:setColor("$var-cip-inactive-color")
			end

			return true
		end,
		tempApply = function(arg_33_0)
			local var_33_0 = GameOptions:getLoadedWindow("controls"):recursiveGetChildById("delayLabel")

			if var_33_0 then
				var_33_0:setText(tr("Keyboard Delay: %d ms", arg_33_0))

				if arg_33_0 < 50 then
					var_33_0:setColor("$var-text-cip-store-red")
				elseif arg_33_0 < 250 then
					var_33_0:setColor("$var-text-cip-color-orange")
				else
					var_33_0:setColor("$var-text-cip-color")
				end

				if not m_settings.getOption("hotkeyDelayNative") then
					rootWidget:getChildById("gameRootPanel"):setAutoRepeatDelay(math.max(0, tonumber(arg_33_0)))
				end
			end

			return true
		end
	},
	walkTurnDelay = {
		value = 100
	},
	showLevelsInConsole = {
		value = true,
		apply = function(arg_34_0)
			modules.game_console.updateCurrentTab()

			return true
		end
	},
	allActionBar13 = {
		value = false,
		apply = function(arg_35_0)
			local var_35_0 = {
				"actionBarShowBottom1",
				"actionBarShowBottom2",
				"actionBarShowBottom3"
			}

			for iter_35_0, iter_35_1 in pairs(var_35_0) do
				local var_35_1 = GameOptions:getLoadedWindow("actionsBars"):recursiveGetChildById(iter_35_1)

				modules.game_actionbar.configureActionBar(iter_35_1, arg_35_0 and var_35_1:isChecked())
			end

			return true
		end,
		tempApply = function(arg_36_0)
			local var_36_0 = {
				"actionBarShowBottom1",
				"actionBarShowBottom2",
				"actionBarShowBottom3"
			}

			for iter_36_0, iter_36_1 in pairs(var_36_0) do
				local var_36_1 = GameOptions:getLoadedWindow("actionsBars"):recursiveGetChildById(iter_36_1)

				if var_36_1 then
					var_36_1:setColor(arg_36_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
				end
			end

			return true
		end
	},
	cacheMap = {
		value = false,
		apply = function(arg_37_0)
			m_interface.refreshViewMode()

			return true
		end
	},
	showRightHorizontalPanel = {
		value = false,
		apply = function(arg_38_0)
			m_interface.showRightHorizontalPanel(arg_38_0)

			return true
		end
	},
	nativeMouseCursor = {
		value = false,
		apply = function(arg_39_0)
			g_window.setUseNativeCursor(arg_39_0)

			return true
		end
	},
	autoChaseOverride = {
		value = true
	},
	stayLoggedInforSession = {
		value = false
	},
	chatModeOn = {
		value = true
	},
	ctrlDragCheckBox = {
		value = false
	},
	alwaysTurnTowardsMoveDirection = {
		value = true
	},
	actionbarLock = {
		value = false
	},
	classicView = {
		value = true,
		apply = function(arg_40_0)
			m_interface.refreshViewMode()

			return true
		end
	},
	cooldownSecond = {
		value = true,
		apply = function(arg_41_0)
			modules.game_actionbar.toggleCooldownOption()

			return true
		end
	},
	hotkeyDelayNative = {
		value = true,
		apply = function(arg_42_0)
			local var_42_0 = GameOptions:getLoadedWindow("controls")
			local var_42_1 = var_42_0:recursiveGetChildById("hotkeyDelay")

			if var_42_1 then
				var_42_1:setEnabled(not arg_42_0)
				var_42_1:setColor(not arg_42_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			local var_42_2 = var_42_0:recursiveGetChildById("delayLabel")

			if var_42_2 then
				var_42_2:setText(tr("Keyboard Delay: %d ms", getOption("hotkeyDelay")))
				var_42_2:setColor(not arg_42_0 and "$var-text-cip-color" or "$var-cip-inactive-color")

				if not arg_42_0 then
					if getOption("hotkeyDelay") < 50 then
						var_42_2:setColor("$var-text-cip-store-red")
					elseif getOption("hotkeyDelay") < 250 then
						var_42_2:setColor("$var-text-cip-color-orange")
					else
						var_42_2:setColor("$var-text-cip-color")
					end
				end

				rootWidget:getChildById("gameRootPanel"):setAutoRepeatDelay(arg_42_0 and 250 or math.max(0, tonumber(getOption("hotkeyDelay"))))
			end

			return true
		end,
		tempApply = function(arg_43_0)
			local var_43_0 = GameOptions:getLoadedWindow("controls")

			if not var_43_0 then
				return true
			end

			local var_43_1 = var_43_0:recursiveGetChildById("hotkeyDelay")

			if var_43_1 then
				var_43_1:setEnabled(not arg_43_0)
				var_43_1:setColor(not arg_43_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			local var_43_2 = var_43_0:recursiveGetChildById("delayLabel")

			if var_43_2 then
				local var_43_3 = GameOptions:getLoadedWindow("controls"):recursiveGetChildById("hotkeyDelay")

				var_43_2:setText(tr("Keyboard Delay: %d ms", var_43_3:getValue()))
				var_43_2:setColor(not arg_43_0 and "$var-text-cip-color" or "$var-cip-inactive-color")

				if not arg_43_0 then
					local var_43_4 = GameOptions:getOption("hotkeyDelay")

					if var_43_4 < 50 then
						var_43_2:setColor("$var-text-cip-store-red")
					elseif var_43_4 < 250 then
						var_43_2:setColor("$var-text-cip-color-orange")
					else
						var_43_2:setColor("$var-text-cip-color")
					end
				end
			end

			return true
		end
	},
	showBoostedMessagesInConsole = {
		value = true
	},
	opacityArc = {
		value = 100,
		apply = function(arg_44_0)
			g_map.setArcOpacity(arg_44_0 / 100)

			local var_44_0 = GameOptions:getLoadedWindow("hud"):recursiveGetChildById("opacityLabel")

			if var_44_0 then
				var_44_0:setText(tr("Opacity: %d%%", arg_44_0))
			end

			return true
		end,
		tempApply = function(arg_45_0)
			local var_45_0 = GameOptions:getLoadedWindow("hud"):recursiveGetChildById("opacityLabel")

			if var_45_0 then
				var_45_0:setText(tr("Opacity: %d%%", arg_45_0))
			end

			return true
		end
	},
	displayNames = {
		value = true,
		apply = function(arg_46_0)
			m_interface.getMapPanel():setDrawNames(arg_46_0)

			return true
		end
	},
	topHealtManaBar = {
		value = true,
		apply = function(arg_47_0)
			if not g_app.isMobile() then
				return true
			end

			modules.game_healthinfo.topHealthBar:setVisible(arg_47_0)
			modules.game_healthinfo.topManaBar:setVisible(arg_47_0)

			return true
		end
	},
	showTimestampsInConsole = {
		value = true,
		apply = function(arg_48_0)
			modules.game_console.updateCurrentTab()

			return true
		end
	},
	leftPanels = {
		value = 0,
		apply = function(arg_49_0)
			m_interface.refreshViewMode()

			return true
		end
	},
	altCheckBox = {
		value = false,
		apply = function(arg_50_0)
			local var_50_0 = Options.isChatOnEnabled

			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_50_0 and "chatOn" or "chatOff")
			modules.game_walking.configureRotateKeys("altCheckBox", arg_50_0)

			return true
		end
	},
	showPing = {
		value = true,
		apply = function(arg_51_0)
			modules.client_topmenu.setPingVisible(arg_51_0)

			if modules.game_stats and modules.game_stats.ui.ping then
				modules.game_stats.ui.ping:setVisible(arg_51_0)
			end

			return true
		end
	},
	textualEffect = {
		value = true,
		apply = function(arg_52_0)
			g_map.setTextureTextEnabled(arg_52_0)

			return true
		end
	},
	containerMoveToManagedContainerRecursiveWarning = {
		value = false
	},
	containerSortRecursive = {
		value = false
	},
	timeUnnused = {
		value = true,
		apply = function(arg_53_0)
			g_game.enableTimerUnnused(arg_53_0)

			return true
		end
	},
	showPrivateMessagesInConsole = {
		value = true
	},
	quickLogin = {
		value = false
	},
	fullscreen = {
		value = true,
		apply = function(arg_54_0)
			if g_app.isMobile() then
				g_window.setFullscreen(false)
				g_window.setBorderless(false)

				return true
			end

			g_window.setBorderless(false)
			g_window.setFullscreen(arg_54_0)
			GameOptions:setOption("windowMode", arg_54_0 and 1 or 2)

			return true
		end
	},
	dontStretchShrink = {
		value = false,
		apply = function(arg_55_0)
			addEvent(function()
				m_interface.updateStretchShrink()
			end)

			return true
		end
	},
	upscaledSprites = {
		value = 1,
		apply = function(arg_57_0)
			g_app.setUpscaling(arg_57_0 == 2)

			return true
		end,
		tempApply = function(arg_58_0)
			g_app.setUpscaling(arg_58_0 == 2)

			return true
		end
	},
	showInfoMessagesInConsole = {
		value = true
	},
	rightPanels = {
		value = 1,
		apply = function(arg_59_0)
			m_interface.refreshViewMode()

			return true
		end
	},
	showFps = {
		value = true,
		apply = function(arg_60_0)
			modules.client_topmenu.setFpsVisible(arg_60_0)

			if modules.game_stats and modules.game_stats.ui.fps then
				modules.game_stats.ui.fps:setVisible(arg_60_0)
			end

			return true
		end
	},
	deviceSettingCombo = {
		value = "None",
		apply = function(arg_61_0)
			if arg_61_0 ~= nil and arg_61_0 ~= "None" and g_sounds then
				g_sounds.setDevice(arg_61_0)
			end

			return true
		end
	},
	stackEffects = {
		value = true,
		apply = function(arg_62_0)
			g_map.enableStackEffects(arg_62_0)

			return true
		end
	},
	containerSortBackpacksFirst = {
		value = false
	},
	lootControl = {
		value = 1
	},
	showHealthManaCircle = {
		value = true,
		apply = function(arg_63_0)
			m_interface.getMapPanel():setShowArcs(arg_63_0)

			return true
		end,
		tempApply = function(arg_64_0)
			local var_64_0 = GameOptions:getLoadedWindow("hud")

			if var_64_0 then
				var_64_0:recursiveGetChildById("sizeBox"):setEnabled(arg_64_0)
				var_64_0:recursiveGetChildById("distanceLabel"):setEnabled(arg_64_0)
				var_64_0:recursiveGetChildById("distanceArc"):setEnabled(arg_64_0)
				var_64_0:recursiveGetChildById("opacityLabel"):setEnabled(arg_64_0)
				var_64_0:recursiveGetChildById("opacityArc"):setEnabled(arg_64_0)

				local var_64_1 = var_64_0:recursiveGetChildById("harmonyHealth")
				local var_64_2 = var_64_0:recursiveGetChildById("harmonyMana")

				if var_64_1 and var_64_2 then
					var_64_1:setEnabled(arg_64_0)
					var_64_2:setEnabled(arg_64_0)

					if arg_64_0 then
						local var_64_3 = getTmpOption("harmonyArcSide") or getOption("harmonyArcSide")

						var_64_1:setChecked(var_64_3)
						var_64_2:setChecked(not var_64_3)
						m_interface.getMapPanel():setHarmonyLeftDraw(var_64_3)
					end
				end
			end

			m_interface.getMapPanel():setShowArcs(arg_64_0)

			return true
		end
	},
	sizeBox = {
		value = 1,
		apply = function(arg_65_0)
			g_map.setArcStyle(arg_65_0 - 1)

			return true
		end
	},
	trainingProgress = {
		value = true
	},
	topBar = {
		value = false
	},
	classicControl = {
		value = 1,
		apply = function(arg_66_0)
			local var_66_0 = GameOptions:getLoadedWindow("controls")

			if var_66_0 then
				var_66_0:recursiveGetChildById("lootControl"):setVisible(arg_66_0 == 1)
			end

			return true
		end,
		TempApply = function(arg_67_0)
			local var_67_0 = GameOptions:getLoadedWindow("controls")

			if var_67_0 then
				var_67_0:recursiveGetChildById("lootControl"):setVisible(arg_67_0 == 1)
			end

			return true
		end
	},
	backgroundFrameRate = {
		value = 500,
		apply = function(arg_68_0)
			if GameOptions:getOption("noFrameCheckBox") then
				g_app.setMaxFps(0)
			else
				local var_68_0 = arg_68_0
				local var_68_1 = arg_68_0

				if arg_68_0 <= 0 or arg_68_0 >= 501 then
					local var_68_2 = "max"

					var_68_1 = 0
				end

				g_app.setMaxFps(var_68_1)
			end

			return true
		end,
		tempApply = function(arg_69_0)
			local var_69_0 = GameOptions:getLoadedWindow("graphics")
			local var_69_1 = var_69_0:recursiveGetChildById("noFrameCheckBox")

			if var_69_1 and var_69_1:isChecked() then
				return false
			end

			local var_69_2 = var_69_0:recursiveGetChildById("frameRateLabel")

			if var_69_2 then
				var_69_2:setText(tr("Frame Rate Limit: %d", arg_69_0))
			end

			return true
		end
	},
	showStatusMessagesInConsole = {
		value = true
	},
	potionSoundEffect = {
		value = true
	},
	showLootMessagesInConsole = {
		value = true,
		apply = function(arg_70_0)
			local var_70_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("showLootMessagesInConsole")

			if var_70_0 then
				local var_70_1 = GameOptions:getOption("showMessages")

				var_70_0:setEnabled(var_70_1)
				var_70_0:setColor(var_70_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end,
		tempApply = function(arg_71_0)
			local var_71_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("showLootMessagesInConsole")

			if var_71_0 then
				local var_71_1 = GameOptions:getOption("showMessages")

				var_71_0:setEnabled(var_71_1)
				var_71_0:setColor(var_71_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end
	},
	displayHealthOnTop = {
		value = false,
		apply = function(arg_72_0)
			m_interface.getMapPanel():setDrawHealthBarsOnTop(arg_72_0)

			return true
		end
	},
	floorFading = {
		value = 0,
		apply = function(arg_73_0)
			m_interface.getMapPanel():setFloorFading(arg_73_0)

			return true
		end
	},
	showOwnName = {
		value = true,
		apply = function(arg_74_0)
			m_interface.getMapPanel():setDrawOwnName(arg_74_0)

			return true
		end
	},
	optimiseConnectionStability = {
		value = false
	},
	displayHealth = {
		value = true,
		apply = function(arg_75_0)
			m_interface.getMapPanel():setDrawHealthBars(arg_75_0)

			return true
		end
	},
	engine = {
		value = -1,
		apply = function(arg_76_0)
			if getOption("engine") ~= -1 and arg_76_0 ~= getOption("engine") then
				displayInfoBox("Info", "You have selected a different graphics engine. Restart RTC for this change to take effect.")
			end

			return true
		end
	},
	antialiasing = {
		value = 3,
		apply = function(arg_77_0)
			if arg_77_0 == 2 then
				g_app.setSmooth(true)
			else
				g_app.setSmooth(false)
			end

			return true
		end
	},
	showSpells = {
		value = true,
		apply = function(arg_78_0)
			local var_78_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("showSpells")

			if var_78_0 then
				local var_78_1 = getOption("showMessages")

				var_78_0:setEnabled(var_78_1)
				var_78_0:setColor(var_78_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end,
		tempApply = function(arg_79_0)
			local var_79_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("showSpells")

			if var_79_0 then
				local var_79_1 = getOption("showMessages")

				var_79_0:setEnabled(var_79_1)
				var_79_0:setColor(var_79_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end
	},
	containerMoveToManagedContainerRecursiveShowWarningAgain = {
		value = false
	},
	timeContainers = {
		value = true,
		apply = function(arg_80_0)
			g_game.enableTimerContainer(arg_80_0)
			GameOptions:getLoadedWindow("interface"):recursiveGetChildById("timeUnnused"):setEnabled(true)

			return true
		end,
		tempApply = function(arg_81_0)
			local var_81_0 = GameOptions:getLoadedWindow("interface")
			local var_81_1 = var_81_0:recursiveGetChildById("timeUnnused")

			var_81_1:setEnabled(true)
			var_81_1:setColor("$var-text-cip-color")

			if not arg_81_0 and not var_81_0:recursiveGetChildById("timeInventory"):isChecked() then
				var_81_1:setEnabled(false)
				var_81_1:setColor("$var-cip-inactive-color")
			end

			return true
		end
	},
	displayMana = {
		-- chave orfa: nao tem checkbox em options/hud.otui (o "Show Mana" de la' e' o
		-- showOwnMana). Ficou gravada como false em config.otml antigo e apagava a
		-- barra de mana sem jeito de religar pela UI — o setDrawManaBar mudou para o
		-- showOwnMana e aqui nao se aplica mais nada.
		value = true
	},
	ctrlCheckBox = {
		value = true,
		apply = function(arg_83_0)
			local var_83_0 = Options.isChatOnEnabled

			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_83_0 and "chatOn" or "chatOff")
			modules.game_walking.configureRotateKeys("ctrlCheckBox", arg_83_0)

			return true
		end
	},
	highlightThingsUnderCursor = {
		value = true,
		apply = function(arg_84_0)
			m_interface.getMapPanel():setCrosshairVisible(arg_84_0)

			return true
		end
	},
	vsync = {
		value = true,
		apply = function(arg_85_0)
			local var_85_0 = GameOptions:getLoadedWindow("graphics")
			local var_85_1 = arg_85_0 and "$var-cip-inactive-color" or "$var-text-cip-color"

			var_85_0:recursiveGetChildById("noFrameCheckBox"):setEnabled(not arg_85_0)
			var_85_0:recursiveGetChildById("backgroundFrameRate"):setEnabled(not arg_85_0)
			var_85_0:recursiveGetChildById("frameRateLabel"):setColor(var_85_1)
			var_85_0:recursiveGetChildById("noFrameCheckBox"):setColor(var_85_1)
			g_window.setVerticalSync(arg_85_0)

			if arg_85_0 then
				g_app.setMaxFps(200)
			else
				local var_85_2 = var_85_0:recursiveGetChildById("backgroundFrameRate"):getValue() or 200
				local var_85_3 = var_85_0:recursiveGetChildById("noFrameCheckBox")

				if var_85_3 and var_85_3:isChecked() then
					var_85_2 = 0
				end

				g_app.setMaxFps(var_85_2)
			end

			return true
		end,
		tempApply = function(arg_86_0)
			local var_86_0 = GameOptions:getLoadedWindow("graphics")
			local var_86_1 = arg_86_0 and "$var-cip-inactive-color" or "$var-text-cip-color"

			var_86_0:recursiveGetChildById("noFrameCheckBox"):setEnabled(not arg_86_0)
			var_86_0:recursiveGetChildById("backgroundFrameRate"):setEnabled(not arg_86_0)
			var_86_0:recursiveGetChildById("frameRateLabel"):setColor(var_86_1)
			var_86_0:recursiveGetChildById("noFrameCheckBox"):setColor(var_86_1)

			return true
		end
	},
	enableMusicSound = {
		value = false,
		apply = function(arg_87_0)
			if g_sounds ~= nil then
				g_sounds.getChannel(SoundChannels.Music):setEnabled(arg_87_0)
			end

			return true
		end
	},
	opacityEffects = {},
	ignoreSpecialEffects = {
		value = false,
		apply = function(arg_88_0)
			g_client.setIgnoreSpecialEffects(arg_88_0)

			return true
		end
	},
	showMessages = {
		value = true,
		apply = function(arg_89_0)
			g_map.setShowMessageEnabled(arg_89_0)

			local var_89_0 = GameOptions:getLoadedWindow("gameWindow")
			local var_89_1 = {
				"showPrivateMessagesOnScreen",
				"potionSoundEffect",
				"showSpells",
				"spellsOthers",
				"showHotkeyMessagesInConsole",
				"showLootMessagesInConsole",
				"showBoostedMessagesInConsole",
				"trainingProgress",
				"storeNotification"
			}

			for iter_89_0, iter_89_1 in pairs(var_89_1) do
				local var_89_2 = var_89_0:recursiveGetChildById(iter_89_1)

				if var_89_2 then
					var_89_2:setEnabled(arg_89_0)
					var_89_2:setColor(arg_89_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
				end
			end

			return true
		end,
		tempApply = function(arg_90_0)
			local var_90_0 = GameOptions:getLoadedWindow("gameWindow")
			local var_90_1 = {
				"showPrivateMessagesOnScreen",
				"potionSoundEffect",
				"showSpells",
				"spellsOthers",
				"showHotkeyMessagesInConsole",
				"showLootMessagesInConsole",
				"showBoostedMessagesInConsole",
				"trainingProgress",
				"storeNotification"
			}

			for iter_90_0, iter_90_1 in pairs(var_90_1) do
				local var_90_2 = var_90_0:recursiveGetChildById(iter_90_1)

				if var_90_2 then
					var_90_2:setEnabled(arg_90_0)
					var_90_2:setColor(arg_90_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
				end
			end

			return true
		end
	},
	showOwnMana = {
		value = true,
		apply = function(arg_91_0)
			local var_91_0 = m_interface.getMapPanel()

			var_91_0:setDrawOwnManaBar(arg_91_0)
			var_91_0:setDrawOwnManaShieldBar(arg_91_0)
			-- no engine deles setDrawManaBar e' das OUTRAS criaturas e o proprio
			-- personagem tem os setDrawOwn* (que aqui sao no-op). No nosso a barra de
			-- mana do mapa so' existe para o local player (creature.cpp: isLocalPlayer),
			-- entao e' este checkbox que tem de acionar ela.
			var_91_0:setDrawManaBar(arg_91_0)

			return true
		end
	},
	showHarmony = {
		value = true,
		apply = function(arg_92_0)
			m_interface.getMapPanel():setDrawHarmonyBar(arg_92_0)

			return true
		end
	},
	markTargetVisually = {
		value = 1,
		apply = function(arg_93_0)
			g_game.setHighlightingTarget(arg_93_0 == 1 or arg_93_0 == 3)
			g_game.setFramingTarget(arg_93_0 == 1 or arg_93_0 == 2)

			return true
		end
	},
	smartWalk = {
		value = false
	},
	walkCtrlTurnDelay = {
		value = 150
	},
	windowMode = {
		value = 1,
		apply = function(arg_94_0)
			if g_app.isMobile() then
				g_window.setFullscreen(false)
				g_window.setBorderless(false)

				return true
			end

			if arg_94_0 == 3 then
				arg_94_0 = 2
			end

			if arg_94_0 == 1 then
				g_window.setBorderless(false)
				g_window.setFullscreen(true)
			elseif arg_94_0 == 2 then
				g_window.setFullscreen(false)
				g_window.setBorderless(false)
			end

			return true
		end
	},
	stowContainer = {
		value = true
	},
	dash = {
		value = false,
		apply = function(arg_95_0)
			if arg_95_0 then
				g_game.setMaxPreWalkingSteps(2)
			else
				g_game.setMaxPreWalkingSteps(1)
			end

			return true
		end
	},
	ownHUDCharacter = {
		value = true,
		apply = function(arg_96_0)
			m_interface.getMapPanel():setDrawOwnHUD(arg_96_0)

			return true
		end,
		tempApply = function(arg_97_0)
			local var_97_0 = {
				"showOwnBars",
				"showOwnName",
				"showOwnHealth",
				"showOwnMana"
			}

			for iter_97_0, iter_97_1 in pairs(var_97_0) do
				local var_97_1 = selectedWindow:recursiveGetChildById(iter_97_1)

				if var_97_1 then
					var_97_1:setEnabled(arg_97_0)
				end
			end

			return true
		end
	},
	combatFrames = {
		value = true
	},
	showMarks = {
		value = true,
		apply = function(arg_98_0)
			m_interface.getMapPanel():setDrawMarks(arg_98_0)

			return true
		end
	},
	showLeftHorizontalPanel = {
		value = false,
		apply = function(arg_99_0)
			m_interface.showLeftHorizontalPanel(arg_99_0)

			return true
		end
	},
	distanceArc = {
		value = 10,
		apply = function(arg_100_0)
			g_map.setArcDistance(arg_100_0 / 100)

			local var_100_0 = GameOptions:getLoadedWindow("hud"):recursiveGetChildById("distanceLabel")

			if var_100_0 then
				var_100_0:setText(tr("Distance: %d%%", arg_100_0))
			end

			return true
		end,
		tempApply = function(arg_101_0)
			local var_101_0 = GameOptions:getLoadedWindow("hud"):recursiveGetChildById("distanceLabel")

			if var_101_0 then
				var_101_0:setText(tr("Distance: %d%%", arg_101_0))
			end

			return true
		end
	},
	harmonyArcSide = {
		value = true,
		apply = function(arg_102_0)
			m_interface.getMapPanel():setHarmonyLeftDraw(arg_102_0)

			return true
		end,
		tempApply = function(arg_103_0)
			m_interface.getMapPanel():setHarmonyLeftDraw(arg_103_0)

			return true
		end
	},
	showHotkeyMessagesInConsole = {
		value = true,
		tempApply = function(arg_104_0)
			local var_104_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("showHotkeyMessagesInConsole")

			if var_104_0 then
				local var_104_1 = getOption("showMessages")

				var_104_0:setEnabled(var_104_1)
				var_104_0:setColor(var_104_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end
	},
	maxEffects = {
		value = false,
		apply = function(arg_105_0)
			local var_105_0 = GameOptions:getLoadedWindow("effects"):recursiveGetChildById("effectLimitLabel")

			if var_105_0 and not arg_105_0 then
				var_105_0:setColor("$var-text-cip-color")
				var_105_0:setText(tr("Effects Limits: %d", getOption("limitEffects")))
			elseif var_105_0 then
				var_105_0:setText(tr("Effects Limits: %d", getOption("limitEffects")))
				var_105_0:setColor("$var-cip-inactive-color")
			end

			g_map.setUnlimitEffects(arg_105_0)

			return true
		end,
		tempApply = function(arg_106_0)
			local var_106_0 = GameOptions:getLoadedWindow("effects")
			local var_106_1 = var_106_0:recursiveGetChildById("effectLimitLabel")
			local var_106_2 = var_106_0:recursiveGetChildById("limitEffects")

			if var_106_1 and not arg_106_0 then
				var_106_1:setColor("$var-text-cip-color")
				var_106_2:enable()
			elseif var_106_1 then
				var_106_1:setColor("$var-cip-inactive-color")
				var_106_2:disable()
			end

			return true
		end
	},
	containerSortRecursiveShowWarningAgain = {
		value = false
	},
	limitEffects = {
		value = 400,
		apply = function(arg_107_0)
			local var_107_0 = GameOptions:getLoadedWindow("effects")
			local var_107_1 = math.max(10, math.min(arg_107_0, 1000))

			g_map.setLimitEffects(var_107_1)

			local var_107_2 = var_107_0:recursiveGetChildById("effectLimitLabel")

			if var_107_2 then
				var_107_2:setText(tr("Effects Limits: %d", var_107_1))
			end

			return true
		end,
		tempApply = function(arg_108_0)
			local var_108_0 = GameOptions:getLoadedWindow("effects")
			local var_108_1 = var_108_0:recursiveGetChildById("maxEffects")

			if var_108_1 and var_108_1:isChecked() then
				return false
			end

			local var_108_2 = var_108_0:recursiveGetChildById("effectLimitLabel")

			if var_108_2 then
				var_108_2:setText(tr("Effects Limits: %d", arg_108_0))
			end

			return true
		end
	},
	lootHighlight = {
		value = true
	},
	spellsOthers = {
		value = false,
		tempApply = function(arg_109_0)
			local var_109_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("spellsOthers")

			if var_109_0 then
				local var_109_1 = GameOptions:getOption("showMessages")

				var_109_0:setEnabled(var_109_1)
				var_109_0:setColor(var_109_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end
	},
	colouriseLootColor = {
		value = 2,
		apply = function(arg_110_0)
			g_game.setLootValueState(arg_110_0 - 1)

			return true
		end
	},
	showOwnBars = {
		value = true,
		apply = function(arg_111_0)
			m_interface.getMapPanel():setDrawOwnBars(arg_111_0)

			return true
		end
	},
	showEventMessagesInConsole = {
		value = true
	},
	allActionBar79 = {
		value = false,
		apply = function(arg_112_0)
			local var_112_0 = {
				"actionBarShowRight1",
				"actionBarShowRight2",
				"actionBarShowRight3"
			}

			for iter_112_0, iter_112_1 in pairs(var_112_0) do
				local var_112_1 = GameOptions:getLoadedWindow("actionsBars"):recursiveGetChildById(iter_112_1)

				modules.game_actionbar.configureActionBar(iter_112_1, arg_112_0 and var_112_1:isChecked())
			end

			return true
		end,
		tempApply = function(arg_113_0)
			local var_113_0 = {
				"actionBarShowRight1",
				"actionBarShowRight2",
				"actionBarShowRight3"
			}

			for iter_113_0, iter_113_1 in pairs(var_113_0) do
				local var_113_1 = GameOptions:getLoadedWindow("actionsBars"):recursiveGetChildById(iter_113_1)

				if var_113_1 then
					var_113_1:setColor(arg_113_0 and "$var-text-cip-color" or "$var-cip-inactive-color")
				end
			end

			return true
		end
	},
	noFrameCheckBox = {
		value = false,
		apply = function(arg_114_0)
			local var_114_0 = GameOptions:getLoadedWindow("graphics")
			local var_114_1 = var_114_0:recursiveGetChildById("frameRateLabel")

			if var_114_1 and not arg_114_0 then
				var_114_1:setColor("$var-text-cip-color")
			elseif var_114_1 then
				var_114_1:setColor("$var-cip-inactive-color")
			end

			if arg_114_0 then
				g_app.setMaxFps(0)
			else
				local var_114_2 = var_114_0:recursiveGetChildById("vsync")

				if var_114_2 and var_114_2:isChecked() then
					g_window.setVerticalSync(true)
					g_app.setMaxFps(300)
				else
					local var_114_3 = TempOptions:getOption("backgroundFrameRate") ~= nil and TempOptions:getOption("backgroundFrameRate") or nil

					var_114_3 = var_114_3 or GameOptions:getOption("backgroundFrameRate") ~= nil and GameOptions:getOption("backgroundFrameRate") or nil

					g_app.setMaxFps(var_114_3 and var_114_3 or 200)
				end
			end

			local var_114_4 = var_114_0:recursiveGetChildById("backgroundFrameRate")

			if var_114_4 and not arg_114_0 then
				var_114_4:setEnabled(true)
			elseif var_114_4 then
				var_114_4:setEnabled(false)
			end

			return true
		end,
		tempApply = function(arg_115_0)
			local var_115_0 = GameOptions:getLoadedWindow("graphics")
			local var_115_1 = var_115_0:recursiveGetChildById("frameRateLabel")

			if var_115_1 and not arg_115_0 then
				var_115_1:setColor("$var-text-cip-color")
			elseif var_115_1 then
				var_115_1:setColor("$var-cip-inactive-color")
			end

			local var_115_2 = var_115_0:recursiveGetChildById("backgroundFrameRate")

			if var_115_2 and not arg_115_0 then
				var_115_2:setEnabled(true)
			elseif var_115_2 then
				var_115_2:setEnabled(false)
			end

			return true
		end
	},
	actionTooltip = {
		value = true,
		apply = function(arg_116_0)
			modules.game_actionbar.updateVisibleOptions("tooltip", arg_116_0)

			return true
		end
	},
	actionNewSpells = {
		value = true
	},
	showSpellParameters = {
		value = true,
		apply = function(arg_117_0)
			modules.game_actionbar.updateVisibleOptions("parameter", arg_117_0)

			return true
		end
	},
	showPrivateMessagesOnScreen = {
		value = true,
		tempApply = function(arg_118_0)
			local var_118_0 = GameOptions:getLoadedWindow("gameWindow"):recursiveGetChildById("showPrivateMessagesOnScreen")

			if var_118_0 then
				local var_118_1 = getOption("showMessages")

				var_118_0:setEnabled(var_118_1)
				var_118_0:setColor(var_118_1 and "$var-text-cip-color" or "$var-cip-inactive-color")
			end

			return true
		end
	},
	showHKObjectsBars = {
		value = true,
		apply = function(arg_119_0)
			modules.game_actionbar.updateVisibleOptions("amount", arg_119_0)

			return true
		end
	},
	enableAudio = {
		value = true,
		apply = function(arg_120_0)
			if g_sounds ~= nil then
				g_sounds.setAudioEnabled(arg_120_0)
			end

			return true
		end
	},
	turnDelay = {
		value = 30
	},
	otherHUDCreatures = {
		value = true,
		apply = function(arg_121_0)
			m_interface.getMapPanel():setDrawOtherHUD(arg_121_0)

			return true
		end,
		tempApply = function(arg_122_0)
			local var_122_0 = {
				"displayNames",
				"displayHealth",
				"showOthersMarks",
				"showNPC"
			}

			for iter_122_0, iter_122_1 in pairs(var_122_0) do
				local var_122_1 = GameOptions:getLoadedWindow("hud"):recursiveGetChildById(iter_122_1)

				if var_122_1 then
					var_122_1:setEnabled(arg_122_0)
				end
			end

			return true
		end
	},
	autoSwitchHotkey = {
		value = false,
		apply = function(arg_123_0)
			Options.array.hotkeyOptions.autoSwitchHotkeyPreset = arg_123_0

			return true
		end
	},
	pvpFrames = {
		value = true
	},
	prestigeEmblem = {
		value = true,
		apply = function(arg_124_0)
			g_game.enableShowPrestigeTexture(arg_124_0)

			return true
		end
	},
	walkStairsDelay = {
		value = 50
	},
	walkFirstStepDelay = {
		value = 200
	},
	wsadWalking = {
		value = false
	},
	showAssignedHKButton = {
		value = true,
		apply = function(arg_125_0)
			modules.game_actionbar.updateVisibleOptions("hotkey", arg_125_0)

			return true
		end
	},
	showCooldown = {
		value = true,
		apply = function(arg_126_0)
			modules.game_cooldown.toggleVisible(arg_126_0)

			return true
		end
	},
	shiftCheckBox = {
		value = false,
		apply = function(arg_127_0)
			local var_127_0 = Options.isChatOnEnabled

			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_127_0 and "chatOn" or "chatOff")
			modules.game_walking.configureRotateKeys("shiftCheckBox", arg_127_0)

			return true
		end
	},
	customisableBars = {
		value = true,
		apply = function(arg_128_0)
			modules.game_topbar.toggle(arg_128_0)

			return true
		end
	},
	statusBars = {
		value = true,
		apply = function(arg_129_0)
			if not g_game.isOnline() then
				return true
			end

			if arg_129_0 then
				modules.game_healthinfo.getHealthInfoWindow():show()
			else
				modules.game_healthinfo.getHealthInfoWindow():hide()
			end

			return true
		end
	},
	linkCopyWarning = {
		value = true
	},
	enableLights = {
		value = false,
		apply = function(arg_130_0)
			local var_130_0 = GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ambientLabel")

			if var_130_0 and arg_130_0 then
				var_130_0:setColor("$var-text-cip-color")
			elseif var_130_0 then
				var_130_0:setColor("$var-cip-inactive-color")
			end

			m_interface.getMapPanel():setDrawLights(arg_130_0 and GameOptions:getOption("ambientLight") < 100)

			return true
		end,
		tempApply = function(arg_131_0)
			local var_131_0 = GameOptions:getLoadedWindow("effects")
			local var_131_1 = var_131_0:recursiveGetChildById("ambientLabel")
			local var_131_2 = var_131_0:recursiveGetChildById("ambientLight")

			if var_131_1 and arg_131_0 then
				var_131_1:setColor("$var-text-cip-color")
				var_131_2:enable()
			elseif var_131_1 then
				var_131_1:setColor("$var-cip-inactive-color")
				var_131_2:disable()
			end

			return true
		end
	},
	enableShaders = {
		value = true,
		apply = function(arg_132_0)
			modules.game_shaders.clearMapShader()

			if arg_132_0 and g_game.isOnline() then
				modules.game_shaders.onPositionChange(_, g_game.getLocalPlayer():getPosition(), _)
			end

			return true
		end
	},
	autoScreenshot = {
		value = true,
		apply = function(arg_133_0)
			local var_133_0 = GameOptions:getLoadedWindow("screenshot")

			if var_133_0 then
				local var_133_1 = var_133_0:getChildById("autoScreenshot")

				if var_133_1 then
					var_133_1:setEnabled(arg_133_0)
				end
			end

			return true
		end,
		tempApply = function(arg_134_0)
			local var_134_0 = GameOptions:getLoadedWindow("screenshot")

			if var_134_0 then
				local var_134_1 = var_134_0:getChildById("autoScreenshot")

				if var_134_1 then
					var_134_1:setEnabled(arg_134_0)
				end
			end

			return true
		end
	},
	gameWindowScreen = {
		value = false,
		apply = function(arg_135_0)
			return true
		end
	},
	-- ausente no dataset do Elysera (bug herdado): o checkbox "Keep Backlog..."
	-- do painel Screenshot e' SettingsCheckBox, entao o onCheckChange chama
	-- setTempOption('screenshotCombo') e estourava no getDataSet nil. O backlog
	-- de 5s em si e' C++ deles (nao portado); a entrada guarda a preferencia.
	screenshotCombo = {
		value = false
	},
	screenshotLevelUp = {
		value = true,
		apply = function(arg_136_0)
			return true
		end
	},
	screenshotSkillUp = {
		value = true,
		apply = function(arg_137_0)
			return true
		end
	},
	screenshotAchievement = {
		value = true,
		apply = function(arg_138_0)
			return true
		end
	},
	screenshotBestiaryUnlocked = {
		value = false,
		apply = function(arg_139_0)
			return true
		end
	},
	screenshotBestiaryComplete = {
		value = false,
		apply = function(arg_140_0)
			return true
		end
	},
	screenshotTreasure = {
		value = false,
		apply = function(arg_141_0)
			return true
		end
	},
	screenshotValuableLoot = {
		value = false,
		apply = function(arg_142_0)
			return true
		end
	},
	screenshotBossDefeated = {
		value = false,
		apply = function(arg_143_0)
			return true
		end
	},
	screenshotDeathPve = {
		value = true,
		apply = function(arg_144_0)
			return true
		end
	},
	screenshotDeathPvp = {
		value = false,
		apply = function(arg_145_0)
			return true
		end
	},
	screenshotPlayerKill = {
		value = false,
		apply = function(arg_146_0)
			return true
		end
	},
	screenshotPlayerKillAssist = {
		value = false,
		apply = function(arg_147_0)
			return true
		end
	},
	screenshotPlayerAttacking = {
		value = false,
		apply = function(arg_148_0)
			return true
		end
	},
	screenshotHighestDamage = {
		value = false,
		apply = function(arg_149_0)
			return true
		end
	},
	screenshotHighestHealing = {
		value = false,
		apply = function(arg_150_0)
			return true
		end
	},
	screenshotLowHealth = {
		value = false,
		apply = function(arg_151_0)
			return true
		end
	},
	screenshotGiftOfLife = {
		value = true,
		apply = function(arg_152_0)
			return true
		end
	},
	uiSounds = {
		value = true,
		apply = function(arg_153_0)
			if g_sounds ~= nil then
				g_sounds.getChannel(ENumericSoundType.UI):setEnabled(arg_153_0)
			end

			return true
		end
	},
	uiVolumeScrollBar = {
		value = 0,
		apply = function(arg_154_0)
			if g_sounds ~= nil then
				g_sounds.getChannel(ENumericSoundType.UI):setGain(arg_154_0 / 100)
			end

			local var_154_0 = GameOptions:getLoadedWindow("uiSounds")

			if var_154_0 then
				local var_154_1 = var_154_0:recursiveGetChildById("uiVolumeLabel")

				if var_154_1 then
					var_154_1:setText(tr("UI Volume: %d%%", arg_154_0))
				end
			end

			return true
		end,
		tempApply = function(arg_155_0)
			local var_155_0 = GameOptions:getLoadedWindow("uiSounds")

			if var_155_0 then
				local var_155_1 = var_155_0:recursiveGetChildById("uiVolumeLabel")

				if var_155_1 then
					var_155_1:setText(tr("UI Volume: %d%%", arg_155_0))
				end
			end

			return true
		end
	},
	masterVolumeScrollBar = {
		value = 10,
		apply = function(arg_156_0)
			if g_sounds ~= nil then
				g_sounds.setMasterGain(arg_156_0 / 100)
			end

			g_settings.set("masterVolumeScrollBar", arg_156_0)

			if modules.client_login and modules.client_login.syncMasterVolume then
				modules.client_login.syncMasterVolume(arg_156_0)
			end

			local var_156_0 = GameOptions:getLoadedWindow("sound")
			local var_156_1 = {
				"masterVolumeLabel",
				"masterVolumeScrollBar",
				"deviceSettingCombo",
				"masterVolumePanel"
			}

			if var_156_0 then
				local var_156_2 = arg_156_0 == 0
				local var_156_3 = var_156_0:getChildren()

				for iter_156_0 = 2, #var_156_3 do
					local var_156_4 = var_156_3[iter_156_0]

					if var_156_4.setEnabled and not table.contains(var_156_1, var_156_4:getId()) then
						var_156_4:setEnabled(not var_156_2)
					end
				end
			end

			return true
		end,
		tempApply = function(arg_157_0)
			local var_157_0 = GameOptions:getLoadedWindow("sound")

			if var_157_0 then
				local var_157_1 = var_157_0:recursiveGetChildById("masterVolumeLabel")

				if var_157_1 then
					if arg_157_0 == 0 then
						var_157_1:setText(tr("Master Volume: 0 %% (off)"))
					else
						var_157_1:setText(tr("Master Volume: %d%%", arg_157_0))
					end
				end

				if g_sounds ~= nil then
					g_sounds.setMasterGain(arg_157_0 / 100)
				end

				local var_157_2 = arg_157_0 == 0
				local var_157_3 = var_157_0:getChildren()
				local var_157_4 = {
					"masterVolumeLabel",
					"masterVolumeScrollBar",
					"deviceSettingCombo",
					"masterVolumePanel"
				}

				for iter_157_0 = 2, #var_157_3 do
					local var_157_5 = var_157_3[iter_157_0]

					if var_157_5.setEnabled and not table.contains(var_157_4, var_157_5:getId()) then
						var_157_5:setEnabled(not var_157_2)
					end
				end
			end

			g_settings.set("masterVolumeScrollBar", arg_157_0)

			if modules.client_login and modules.client_login.syncMasterVolume then
				modules.client_login.syncMasterVolume(arg_157_0)
			end

			return true
		end
	},
	musicVolumeScrollBar = {
		value = 10,
		apply = function(arg_158_0)
			g_sounds.getChannel(SoundChannels.Music):setGain(arg_158_0 / 100)
			g_settings.set("musicVolumeScrollBar", arg_158_0)

			return true
		end,
		tempApply = function(arg_159_0)
			local var_159_0 = GameOptions:getLoadedWindow("sound")

			if var_159_0 then
				local var_159_1 = var_159_0:recursiveGetChildById("musicVolumeLabel")

				if var_159_1 then
					if arg_159_0 == 0 then
						var_159_1:setText(tr("Music Volume: 0 %% (off)"))
					else
						var_159_1:setText(tr("Music Volume: %d%%", arg_159_0))
					end
				end

				g_sounds.getChannel(SoundChannels.Music):setGain(arg_159_0 / 100)
			end

			g_settings.set("musicVolumeScrollBar", arg_159_0)

			return true
		end
	},
	loginScreenMusic = {
		value = true,
		apply = function(arg_160_0)
			if not g_game.isOnline() then
				if not arg_160_0 then
					g_sounds.getChannel(SoundChannels.Music):stop()
				else
					g_sounds.getChannel(SoundChannels.Music):enqueue("/data/sounds/login_screen", 1)
				end
			end

			if modules.client_login and modules.client_login.applyMuteState then
				modules.client_login.applyMuteState(arg_160_0)
			end

			return true
		end
	},
	quickAllCorpses = {
		value = false
	},
	showInHudCheckBox = {
		value = true,
		apply = function(arg_161_0)
			m_interface.getMapPanel():setDrawHUDStatus(arg_161_0)
			ConditionsHUD:setShowInHudEnabled(arg_161_0)

			return true
		end,
		tempApply = function(arg_162_0)
			ConditionsHUD:setShowInHudEnabled(arg_162_0)

			return true
		end
	},
	showInBarCheckBox = {
		value = true,
		apply = function(arg_163_0)
			ConditionsHUD:setShowInBarEnabled(arg_163_0)

			return true
		end,
		tempApply = function(arg_164_0)
			ConditionsHUD:setShowInBarEnabled(arg_164_0)

			return true
		end
	},
	showSpellChat = {
		value = true,
		apply = function(arg_165_0)
			if not g_game.isOnline() then
				return true
			end

			local var_165_0 = modules.game_console

			if arg_165_0 then
				var_165_0.openSpellChannel()
			else
				var_165_0.closeSpellChannel()
			end

			return true
		end,
		tempApply = function(arg_166_0)
			return true
		end
	},
	showRaidChat = {
		value = true,
		apply = function(arg_167_0)
			if not g_game.isOnline() then
				return true
			end

			local var_167_0 = modules.game_console

			if arg_167_0 then
				var_167_0.openRaidsChannel()
			else
				var_167_0.closeRaidsChannel()
			end

			return true
		end,
		tempApply = function(arg_168_0)
			return true
		end
	},
	ownSpellEffects = {
		value = 100,
		apply = function(arg_169_0)
			g_client.setOwnerEffectAlpha(arg_169_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ownSpellEffectLimitLabel"):setText(tr("Own Spell Effects: %s%%", arg_169_0))

			return true
		end,
		tempApply = function(arg_170_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ownSpellEffectLimitLabel"):setText(tr("Own Spell Effects: %s%%", arg_170_0))

			return true
		end
	},
	otherSpellEffects = {
		value = 100,
		apply = function(arg_171_0)
			g_client.setOtherEffectAlpha(arg_171_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("otherSpellEffectLimitLabel"):setText(tr("Other Players' Effects: %s%%", arg_171_0))

			return true
		end,
		tempApply = function(arg_172_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("otherSpellEffectLimitLabel"):setText(tr("Other Players' Effects: %s%%", arg_172_0))

			return true
		end
	},
	creatureSpellEffects = {
		value = 100,
		apply = function(arg_173_0)
			g_client.setMonsterEffectAlpha(arg_173_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("creatureSpellEffectLimitLabel"):setText(tr("Creature Spell Effects: %s%%", arg_173_0))

			return true
		end,
		tempApply = function(arg_174_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("creatureSpellEffectLimitLabel"):setText(tr("Creature Spell Effects: %s%%", arg_174_0))

			return true
		end
	},
	bossAreaEffectLimit = {
		value = 100,
		apply = function(arg_175_0)
			g_client.setBossEffectAlpha(arg_175_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("bossAreaEffectLimitLabel"):setText(tr("Boss Area Creature Spell Effects: %s%%", arg_175_0))

			return true
		end,
		tempApply = function(arg_176_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("bossAreaEffectLimitLabel"):setText(tr("Boss Area Creature Spell Effects: %s%%", arg_176_0))

			return true
		end
	},
	infoBanner = {
		value = true
	},
	meleeAttacks = {
		value = true,
		apply = function(arg_melee_0)
			-- animacoes de auto-attack melee (efeitos oficiais 304..309, 15.12);
			-- o gate e no draw do Effect, o servidor manda sempre
			g_client.setDrawMeleeAttackAnimations(arg_melee_0)

			return true
		end
	},
	showNpcDialogInNewWindow = {
		value = true
	},
	showSpellPreviewTooltips = {
		value = true
	},
	mountTrails = {
		value = true
	},
	ownMountTrailsEffects = {
		value = 100,
		apply = function(arg_177_0)
			g_client.setOwnerMountEffectAlpha(arg_177_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ownMountTrailsEffectLimitLabel"):setText(tr("Own Mount Trails Effects: %s%%", arg_177_0))

			return true
		end,
		tempApply = function(arg_178_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ownMountTrailsEffectLimitLabel"):setText(tr("Own Mount Trails Effects: %s%%", arg_178_0))

			return true
		end
	},
	otherMountTrailsEffects = {
		value = 100,
		apply = function(arg_179_0)
			g_client.setOthersMountEffectAlpha(arg_179_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("otherMountTrailsEffectLimitLabel"):setText(tr("Other Mount Trails Effects: %s%%", arg_179_0))

			return true
		end,
		tempApply = function(arg_180_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("otherMountTrailsEffectLimitLabel"):setText(tr("Other Mount Trails Effects: %s%%", arg_180_0))

			return true
		end
	},
	ownAuraEffects = {
		value = 100,
		apply = function(arg_181_0)
			g_client.setOwnerAuraEffectAlpha(arg_181_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ownAuraEffectLimitLabel"):setText(tr("Own Aura Effects: %s%%", arg_181_0))

			return true
		end,
		tempApply = function(arg_182_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("ownAuraEffectLimitLabel"):setText(tr("Own Aura Effects: %s%%", arg_182_0))

			return true
		end
	},
	otherAuraEffects = {
		value = 100,
		apply = function(arg_183_0)
			g_client.setOthersAuraEffectAlpha(arg_183_0 / 100)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("otherAuraEffectLimitLabel"):setText(tr("Other Players' Aura Effects: %s%%", arg_183_0))

			return true
		end,
		tempApply = function(arg_184_0)
			GameOptions:getLoadedWindow("effects"):recursiveGetChildById("otherAuraEffectLimitLabel"):setText(tr("Other Players' Aura Effects: %s%%", arg_184_0))

			return true
		end
	},
	clipAutoRecord = {
		value = false,
		apply = function(arg_185_0)
			local var_185_0 = modules.game_cliprecorder

			if var_185_0 and var_185_0.setAutoRecord then
				var_185_0.setAutoRecord(arg_185_0)
			end

			return true
		end,
		tempApply = function(arg_186_0)
			return true
		end
	},
	exitlagdebugconfigenabled = {
		value = true,
		apply = function(arg_187_0)
			if not arg_187_0 then
				return false
			end

			return true
		end
	}
}
