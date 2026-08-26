KeyBinds = {}
KeyBind = {}

local var_0_0 = {}
local var_0_1 = {
	"Go North",
	"Go South",
	"Go East",
	"Go West"
}
local var_0_2 = 0

function canPerformAction(arg_1_0)
	if arg_1_0 == nil then
		arg_1_0 = false
	end

	if not arg_1_0 and not rootWidget:getChildById("gameRootPanel"):isFocused() then
		return false
	end

	if var_0_2 > g_clock.millis() then
		return false
	end

	var_0_2 = g_clock.millis() + 10

	return true
end

local function var_0_3(arg_2_0)
	return function()
		if canPerformAction() then
			arg_2_0()
		end
	end
end

local function var_0_4(arg_4_0)
	return var_0_3(function()
		m_settings.toggleOption(arg_4_0)
	end)
end

KeyBinds.Hotkeys = {
	["Action Bar"] = {
		["Show/hide Bottom Action Bar 1"] = {
			jsonName = "ToggleActionBar1",
			bindKeyDown = var_0_4("actionBarShowBottom1")
		},
		["Show/hide Bottom Action Bar 2"] = {
			jsonName = "ToggleActionBar2",
			bindKeyDown = var_0_4("actionBarShowBottom2")
		},
		["Show/hide Bottom Action Bar 3"] = {
			jsonName = "ToggleActionBar3",
			bindKeyDown = var_0_4("actionBarShowBottom3")
		},
		["Show/hide Bottom Action Bars"] = {
			jsonName = "ToggleBottomActionBars",
			bindKeyDown = var_0_4("allActionBar13")
		},
		["Show/hide Left Action Bar 1"] = {
			jsonName = "ToggleLeftActionBar1",
			bindKeyDown = var_0_4("actionBarShowLeft1")
		},
		["Show/hide Left Action Bar 2"] = {
			jsonName = "ToggleLeftActionBar2",
			bindKeyDown = var_0_4("actionBarShowLeft2")
		},
		["Show/hide Left Action Bar 3"] = {
			jsonName = "ToggleLeftActionBar3",
			bindKeyDown = var_0_4("actionBarShowLeft3")
		},
		["Show/hide Left Action Bars"] = {
			jsonName = "ToggleLeftActionBars",
			bindKeyDown = var_0_4("allActionBar46")
		},
		["Show/hide Right Bar 1"] = {
			jsonName = "ToggleRightActionBar1",
			bindKeyDown = var_0_4("actionBarShowRight1")
		},
		["Show/hide Right Bar 2"] = {
			jsonName = "ToggleRightActionBar2",
			bindKeyDown = var_0_4("actionBarShowRight2")
		},
		["Show/hide Right Bar 3"] = {
			jsonName = "ToggleRightActionBar3",
			bindKeyDown = var_0_4("actionBarShowRight3")
		},
		["Show/hide Right Bars"] = {
			jsonName = "ToggleRightActionBars",
			bindKeyDown = var_0_4("allActionBar79")
		}
	},
	["Battle List"] = {
		["Attack First Target"] = {
			jsonName = "AttackFirstTarget",
			bindKeyDown = function()
				if var_0_2 > g_clock.millis() then
					return
				end

				var_0_2 = g_clock.millis() + 50

				modules.game_battle.chooseFirstCreature()
			end
		},
		["Attack Next Target"] = {
			jsonName = "AttackNextTarget",
			bindKeyDown = function()
				if var_0_2 > g_clock.millis() then
					return
				end

				var_0_2 = g_clock.millis() + 50

				modules.game_battle.chooseNextCreature()
			end
		},
		["Attack Previous Target"] = {
			jsonName = "AttackPreviousTarget",
			bindKeyDown = function()
				if var_0_2 > g_clock.millis() then
					return
				end

				var_0_2 = g_clock.millis() + 50

				modules.game_battle.choosePrevCreature()
			end
		}
	},
	["Chat Channel"] = {
		["Close Current Channel"] = {
			jsonName = "CloseCurrentChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.removeCurrentTab()
			end
		},
		["Next Channel"] = {
			jsonName = "NextChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.nextChannel()
			end
		},
		["Open Channel List"] = {
			jsonName = "OpenChannelList",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				g_game.requestChannels()
			end
		},
		["Open Support Channel"] = {
			jsonName = "OpenHelpChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.openHelp()
			end
		},
		["Open Loot Channel"] = {
			jsonName = "OpenLootChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.openLootChannel()
			end
		},
		["Open NPC Channel"] = {
			jsonName = "OpenNPCChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.openNPCChannel()
			end
		},
		["Open Server Channel"] = {
			jsonName = "OpenServerChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.openServerChannel()
			end
		},
		["Previous Channel"] = {
			jsonName = "PreviousChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.prevChannel()
			end
		},
		["Show Default Channel"] = {
			jsonName = "ShowDefaultChannel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.selectDefault()
			end
		}
	},
	["Chat Mode"] = {
		["Set To Chat Off"] = {
			jsonName = "ChatModeOff",
			bindKeyDown = function()
				if not canPerformAction() or modules.game_interface.isInternalLocked() then
					return
				end

				modules.game_console.toggleChat(true)
			end
		},
		["Set To Chat On"] = {
			jsonName = "ChatModeOn",
			bindKeyDown = function()
				if not canPerformAction() or modules.game_interface.isInternalLocked() then
					return
				end

				modules.game_console.toggleChat()
			end
		},
		["Set To Chat On*"] = {
			jsonName = "ChatModeTemporaryOnEnter",
			bindKeyDown = function()
				if not g_game.isOnline() then
					return
				end

				if var_0_2 > g_clock.millis() or modules.game_interface.isInternalLocked() then
					return
				end

				var_0_2 = g_clock.millis() + 50

				modules.game_console.onEnterPressed()
			end
		}
	},
	["Chat Text"] = {
		["Copy to clipboard"] = {
			jsonName = "Copy",
			bindKeyDown = function()
				return
			end
		},
		["Select All"] = {
			jsonName = "SelectAll",
			bindKeyPress = function(arg_22_0, arg_22_1, arg_22_2)
				if not canPerformAction() then
					return
				end

				modules.game_console.clearOrSelectText()
			end
		}
	},
	Chat = {
		["Send current chat line"] = {
			jsonName = "PressEnterInChat",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.sendCurrentMessage(true)
			end
		},
		["Show/hide Show Server messages in current channel"] = {
			jsonName = "ToggleShowServermessagesInCurrentChannel",
			bindKeyDown = function()
				return
			end
		}
	},
	Combat = {
		["Toggle Chase Mode"] = {
			jsonName = "ToggleChaseOpponents",
			bindKeyDown = function()
				local var_25_0 = g_game.getChaseMode()

				g_game.setChaseMode(var_25_0 == ChaseOpponent and DontChase or ChaseOpponent)
			end
		},
		["Toggle Secure Mode"] = {
			jsonName = "ToggleSecureMode",
			bindKeyDown = function()
				g_game.setSafeFight(not g_game.isSafeFight())
			end
		}
	},
	Containers = {
		["Toggle Manual Sort Mode"] = {
			jsonName = "ToggleManualSortMode",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_containers.toggleManualSort()
			end
		}
	},
	Dialogs = {
		["Open Bugreport"] = {
			jsonName = "Bugreport",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_bugreport.show(nil, 3)
			end
		},
		["Open Compendium"] = {
			jsonName = "ShowCompendium",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_compendium.show()
			end
		},
		["Open Cyclopedia - Bestiary"] = {
			jsonName = "ShowBestiary",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_cyclopedia.toggleRedirect("Bestiary")
			end
		},
		["Open Cyclopedia - Character"] = {
			jsonName = "ShowCharacterInfo",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_cyclopedia.toggleRedirect("Character")
			end
		},
		["Open Cyclopedia - Charms"] = {
			jsonName = "ShowCharms",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_cyclopedia.toggleRedirect("Charm")
			end
		},
		["Open Cyclopedia - Items"] = {
			jsonName = "ShowItemInformation",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_cyclopedia.toggleRedirect("Items")
			end
		},
		["Open Cyclopedia - Map"] = {
			jsonName = "ShowCyclopediaMap",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_cyclopedia.toggleRedirect("Map")
			end
		},
		["Open Exaltation Forge"] = {
			jsonName = "OpenExaltationForgeDialog",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_forge:toggle()
			end
		},
		["Open Exiva Options"] = {
			jsonName = "ShowExivaOptions",
			bindKeyDown = function()
				return
			end
		},
		["Open Ignore List"] = {
			jsonName = "ShowIgnorelist",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_console.Communication:onClickIgnoreButton()
			end
		},
		["Open Manage Containers"] = {
			jsonName = "OpenManageLootContainer",
			bindKeyDown = function()
				return
			end
		},
		["Open Options"] = {
			jsonName = "ShowOptions",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				m_settings.openOptions()
			end
		},
		["Open Options - Custom Hotkeys"] = {
			jsonName = "ShowOptionsHotkeys",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				m_settings.toggleHotkeys()
			end
		},
		["Open Prey Dialog"] = {
			jsonName = "ShowPrey",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_prey:show()
			end
		},
		["Open Questlog"] = {
			jsonName = "ShowQuestlog",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_questlog:toggle()
			end
		},
		["Open Reward Wall"] = {
			jsonName = "OpenRewardWall",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				g_game.openDailyReward()
			end
		},
		["Open Social - Assemble Team"] = {
			jsonName = "AssembleTeam",
			bindKeyDown = function()
				return
			end
		},
		["Open Social - Badges"] = {
			jsonName = "Badges",
			bindKeyDown = function()
				return
			end
		},
		["Open Social - Friend List"] = {
			jsonName = "FriendList",
			bindKeyDown = function()
				return
			end
		},
		["Open Social - Friend Config"] = {
			jsonName = "FriendsConfiguration",
			bindKeyDown = function()
				return
			end
		},
		["Open Social - Friend Invitations"] = {
			jsonName = "FriendInvites",
			bindKeyDown = function()
				return
			end
		},
		["Open Social - Friend Search"] = {
			jsonName = "AccountSearch",
			bindKeyDown = function()
				return
			end
		},
		["Open Social - Join Team"] = {
			jsonName = "JoinTeam",
			bindKeyDown = function()
				return
			end
		},
		["Open Wheel of Destiny"] = {
			jsonName = "OpenOwnSkillWheel",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_wheel:toggle()
			end
		}
	},
	Loot = {
		["Quick Loot Nearby Corpses"] = {
			jsonName = "QuickLootAreaAtPlayer",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				g_game.quickLootArea()
			end
		}
	},
	Minimap = {
		Center = {
			jsonName = "MinimapCenter",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				local var_53_0 = modules.game_minimap.minimapWidget

				if var_53_0 then
					var_53_0:center()
				end
			end
		},
		["One Floor Down"] = {
			jsonName = "MinimapFloorDown",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				local var_54_0 = modules.game_minimap.minimapWidget

				if var_54_0 then
					var_54_0:floorDown(1)
				end
			end
		},
		["One Floor Up"] = {
			jsonName = "MinimapFloorUp",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				local var_55_0 = modules.game_minimap.minimapWidget

				if var_55_0 then
					var_55_0:floorUp(1)
				end
			end
		},
		["Scroll East"] = {
			jsonName = "MinimapScrollEast",
			bindKeyPress = function()
				if not canPerformAction() then
					return
				end

				local var_56_0 = modules.game_minimap.minimapWidget

				if var_56_0 then
					var_56_0:move(-1, 0)
				end
			end
		},
		["Scroll North"] = {
			jsonName = "MinimapScrollNorth",
			bindKeyPress = function()
				if not canPerformAction() then
					return
				end

				local var_57_0 = modules.game_minimap.minimapWidget

				if var_57_0 then
					var_57_0:move(0, 1)
				end
			end
		},
		["Scroll South"] = {
			jsonName = "MinimapScrollSouth",
			bindKeyPress = function()
				if not canPerformAction() then
					return
				end

				local var_58_0 = modules.game_minimap.minimapWidget

				if var_58_0 then
					var_58_0:move(0, -1)
				end
			end
		},
		["Scroll West"] = {
			jsonName = "MinimapScrollWest",
			bindKeyPress = function()
				if not canPerformAction() then
					return
				end

				local var_59_0 = modules.game_minimap.minimapWidget

				if var_59_0 then
					var_59_0:move(1, 0)
				end
			end
		},
		["Zoom In"] = {
			jsonName = "MinimapZoomIn",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				local var_60_0 = modules.game_minimap.minimapWidget

				if var_60_0 then
					var_60_0:zoomIn()
				end
			end
		},
		["Zoom Out"] = {
			jsonName = "MinimapZoomOut",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				local var_61_0 = modules.game_minimap.minimapWidget

				if var_61_0 then
					var_61_0:zoomOut()
				end
			end
		},
		Show = {
			jsonName = "MinimapShow",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_minimap:toggle()
			end
		}
	},
	Helper = {
		["Enable/Disable Helper"] = {
			jsonName = "HelperStatus",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_helper:botStatus()
			end
		},
		["Enable/Disable Auto Target"] = {
			jsonName = "HelperTarget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_helper.toggleAutoTarget()
			end
		},
		["Enable/Disable Magic Shooter"] = {
			jsonName = "HelperShooter",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_helper.toggleMagicShooter()
			end
		},
		["Change Shooter Preset"] = {
			jsonName = "HelperPreset",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_helper.toggleShooterPreset()
			end
		},
		["Enable/Disable Target and Magic Shooter"] = {
			jsonName = "HelperTargetShooter",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_helper.toggleMagicShooter()
				modules.game_helper.toggleAutoTarget()
			end
		},
		["Show Helper"] = {
			jsonName = "ShowHelper",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_helper.toggle()
			end
		}
	},
	["Misc."] = {
		["Activate Lenshelp"] = {
			jsonName = "ShowLenshelp",
			bindKeyDown = function()
				return
			end
		},
		["Allow/disallow all character to Exiva me"] = {
			jsonName = "ToggleExiaAllowAll",
			bindKeyDown = function()
				return
			end
		},
		["Change Character"] = {
			jsonName = "ChangeCharacter",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.client_login.EnterGame.openWindow()
			end
		},
		["Clear oldest message from Game Window"] = {
			jsonName = "ClearOldestMessage",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				g_map.cleanTexts()
				modules.game_textmessage.clearMessages()
			end
		},
		["Customise Character"] = {
			jsonName = "RequestOutfitsFromServer",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				g_game.requestOutfit(0)
			end
		},
		Logout = {
			jsonName = "Logout",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				m_interface.tryLogout(false)
			end
		},
		["Next Hotkey Preset"] = {
			jsonName = "NextHotkeyPreset",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				m_settings.toggleNextPreset()
			end
		},
		["Previous Hotkey Preset"] = {
			jsonName = "PreviousHotkeyPreset",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				m_settings.togglePreviousPreset()
			end
		},
		["Take Screenshot"] = {
			jsonName = "TakeScreenshot",
			bindKeyDown = function()
				if not canPerformAction(true) then
					return
				end

				m_settings.takeScreenshot(false)
			end
		},
		["Take Map Screenshot"] = {
			jsonName = "TakeMapScreenshot",
			bindKeyDown = function()
				if not canPerformAction(true) then
					return
				end

				m_settings.takeScreenshot(true)
			end
		}
	},
	Movement = {
		["Go East"] = {
			jsonName = "GoEast",
			dontBindChatoff = true,
			bindKeyDown = function(arg_79_0, arg_79_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(East)
					else
						modules.game_walking.walk(East)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_79_1))
					end
				end
			end,
			bindKeyUp = function()
				if not rootWidget:getChildById("gameRootPanel"):isFocused() or modules.game_console:isChatEnabled() then
					return
				end

				modules.game_walking.changeWalkDir(East, true)
			end,
			bindKeyPress = function(arg_81_0, arg_81_1, arg_81_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(East, arg_81_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_81_1))
					modules.game_walking.walk(East, arg_81_2)
				end
			end
		},
		["Go North"] = {
			jsonName = "GoNorth",
			dontBindChatoff = true,
			bindKeyDown = function(arg_82_0, arg_82_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(North)
					else
						modules.game_walking.walk(North)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_82_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(North, true)
			end,
			bindKeyPress = function(arg_84_0, arg_84_1, arg_84_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(North, arg_84_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_84_1))
					modules.game_walking.walk(North, arg_84_2)
				end
			end
		},
		["Go West"] = {
			jsonName = "GoWest",
			dontBindChatoff = true,
			bindKeyDown = function(arg_85_0, arg_85_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(West)
					else
						modules.game_walking.walk(West)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_85_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(West, true)
			end,
			bindKeyPress = function(arg_87_0, arg_87_1, arg_87_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(West, arg_87_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_87_1))
					modules.game_walking.walk(West, arg_87_2)
				end
			end
		},
		["Go South"] = {
			jsonName = "GoSouth",
			dontBindChatoff = true,
			bindKeyDown = function(arg_88_0, arg_88_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(South)
					else
						modules.game_walking.walk(South)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_88_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(South, true)
			end,
			bindKeyPress = function(arg_90_0, arg_90_1, arg_90_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(South, arg_90_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_90_1))
					modules.game_walking.walk(South, arg_90_2)
				end
			end
		},
		["Go North-East"] = {
			jsonName = "GoNorthEast",
			dontBindChatoff = true,
			bindKeyDown = function(arg_91_0, arg_91_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(NorthEast)
					else
						modules.game_walking.walk(NorthEast)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_91_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(NorthEast, true)
			end,
			bindKeyPress = function(arg_93_0, arg_93_1, arg_93_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(NorthEast, arg_93_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_93_1))
					modules.game_walking.walk(NorthEast, arg_93_2)
				end
			end
		},
		["Go North-West"] = {
			jsonName = "GoNorthWest",
			dontBindChatoff = true,
			bindKeyDown = function(arg_94_0, arg_94_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(NorthWest)
					else
						modules.game_walking.walk(NorthWest)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_94_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(NorthWest, true)
			end,
			bindKeyPress = function(arg_96_0, arg_96_1, arg_96_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(NorthWest, arg_96_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_96_1))
					modules.game_walking.walk(NorthWest, arg_96_2)
				end
			end
		},
		["Go South-East"] = {
			jsonName = "GoSouthEast",
			dontBindChatoff = true,
			bindKeyDown = function(arg_97_0, arg_97_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(SouthEast)
					else
						modules.game_walking.walk(SouthEast)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_97_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(SouthEast, true)
			end,
			bindKeyPress = function(arg_99_0, arg_99_1, arg_99_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(SouthEast, arg_99_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_99_1))
					modules.game_walking.walk(SouthEast, arg_99_2)
				end
			end
		},
		["Go South-West"] = {
			jsonName = "GoSouthWest",
			dontBindChatoff = true,
			bindKeyDown = function(arg_100_0, arg_100_1)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if g_keyboard.getModifiers() == KeyboardNoModifier then
					if m_settings.getOption("smartWalk") then
						modules.game_walking.changeWalkDir(SouthWest)
					else
						modules.game_walking.walk(SouthWest)
						modules.game_walking.checkPressedWalkKeys(getKeyDesc(arg_100_1))
					end
				end
			end,
			bindKeyUp = function()
				if modules.game_walking.isBlockWalk() then
					return
				end

				modules.game_walking.changeWalkDir(SouthWest, true)
			end,
			bindKeyPress = function(arg_102_0, arg_102_1, arg_102_2)
				if modules.game_walking.isBlockWalk() then
					return
				end

				if m_settings.getOption("smartWalk") then
					modules.game_walking.smartWalk(SouthWest, arg_102_2)
				else
					checkPressedWalkKeys(getKeyDesc(arg_102_1))
					modules.game_walking.walk(SouthWest, arg_102_2)
				end
			end
		},
		["Mount/dismount"] = {
			jsonName = "ToggleMounted",
			bindKeyDown = function(arg_103_0, arg_103_1, arg_103_2)
				if not canPerformAction() then
					return
				end

				modules.game_playermount.toggleMount()
			end
		},
		["Stop All Actions"] = {
			jsonName = "StopPlayer",
			bindKeyDown = function()
				if not canPerformAction() or g_ui.isUsedCallEscapeKey() then
					return
				end

				m_interface.cancelAll()
			end
		}
	},
	["PvP Mode"] = {
		["Set to Dove"] = {
			jsonName = "SetPvPModeDove",
			bindKeyDown = function()
				return
			end
		},
		["Set to Red Fist"] = {
			jsonName = "SetPvPModeRedFist",
			bindKeyDown = function()
				return
			end
		},
		["Set to White Hand"] = {
			jsonName = "SetPvPModeWhiteHand",
			bindKeyDown = function()
				return
			end
		},
		["Set to Yellow Hand"] = {
			jsonName = "SetPvPModeYellowHand",
			bindKeyDown = function()
				return
			end
		}
	},
	Sound = {
		["Mute/unmute"] = {
			jsonName = "ToggleSound",
			bindKeyDown = function()
				return
			end
		}
	},
	UI = {
		["Show/hide Creature Names and Bars"] = {
			jsonName = "ToggleCreatureHudsVisible",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				m_settings:toggleDisplays()
			end
		},
		["Show/hide FPS / Lag indicator"] = {
			jsonName = "ToggleFPSLagIndicator",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_stats:show()
			end
		},
		["Toggle Fullscreen"] = {
			jsonName = "ToggleFullscreen",
			bindKeyDown = function()
				local var_112_0 = not g_window.isFullscreen()

				g_window.setBorderless(false)
				g_window.setFullscreen(var_112_0)
			end
		}
	},
	Windows = {
		["Open secondary battle list"] = {
			jsonName = "OpenSecondaryBattleList",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_battle:addBattleWindow()
			end
		},
		["Show/hide VIP list"] = {
			jsonName = "ToggleVipWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_viplist.toggle()
			end
		},
		["Show/hide XP analyser"] = {
			jsonName = "ToggleXPAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("xpButton")
			end
		},
		["Show/hide analytics selector"] = {
			jsonName = "ToggleAnalyticsSelectorWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser:toggle()
			end
		},
		["Show/hide battle list"] = {
			jsonName = "ToggleBattlelist",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_battle.toggle()
			end
		},
		["Show/hide bestiary tracker"] = {
			jsonName = "ToggleBestiaryTrackerWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_cyclopedia.toggleTracker()
			end
		},
		["Show/hide boss cooldowns"] = {
			jsonName = "ToggleBossCooldownsWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("bossButton")
			end
		},
		["Show/hide bosstiary tracker"] = {
			jsonName = "ToggleBosstiaryTrackerWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_trackers.toggleBossTracker()
			end
		},
		["Show/hide drop tracker"] = {
			jsonName = "ToggleLootTrackerWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("dropButton")
			end
		},
		["Show/hide hunting analyser"] = {
			jsonName = "ToggleHuntingSessionAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("huntingButton")
			end
		},
		["Show/hide imbuement tracker"] = {
			jsonName = "ImbuementTrackerWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_trackers.toggleImbuementTracker()
			end
		},
		["Show/hide impact analyser"] = {
			jsonName = "ToggleImpactAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("impactButton")
			end
		},
		["Show/hide input analyser"] = {
			jsonName = "ToggleDamageInputAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("damageButton")
			end
		},
		["Show/hide loot analyser"] = {
			jsonName = "ToggleLootAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("lootButton")
			end
		},
		["Show/hide party hunt analyser"] = {
			jsonName = "PartyHuntAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("partyButton")
			end
		},
		["Show/hide party list"] = {
			jsonName = "TogglePartyBattlelist",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_party_list.toggle()
			end
		},
		["Show/hide prey window"] = {
			jsonName = "TogglePreyWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_prey:toggleTracker()
			end
		},
		["Show/hide quest tracker"] = {
			jsonName = "ToggleQuestTrackerWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_questlog:toggleTracker()
			end
		},
		["Show/hide skills window"] = {
			jsonName = "ToggleSkillsWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_skills.toggle()
			end
		},
		["Show/hide spell list"] = {
			jsonName = "ToggleSpellListWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_spells.toggle()
			end
		},
		["Show/hide supply analyser"] = {
			jsonName = "ToggleSupplyAnalyserWidget",
			bindKeyDown = function()
				if not canPerformAction() then
					return
				end

				modules.game_analyser.toggleAnalysers("supplyButton")
			end
		}
	},
	["Recorder Viewer"] = {
		["Increase speed"] = {
			jsonName = "IncreaseCamViewerSpeed",
			bindKeyDown = function()
				local var_134_0 = g_game.getCamViewerSpeed()

				g_game.setCamViewerSpeed(math.max(0.2, var_134_0 - 0.2))
			end
		},
		["Decrease speed"] = {
			jsonName = "DecreaseCamViewerSpeed",
			bindKeyDown = function()
				local var_135_0 = g_game.getCamViewerSpeed()

				g_game.setCamViewerSpeed(math.min(1.8, var_135_0 + 0.2))
			end
		},
		["Pause/Play"] = {
			jsonName = "PausePlayCamViewerSpeed",
			bindKeyDown = function()
				local var_136_0 = g_game.getCamViewerSpeed()

				g_game.setCamViewerSpeed(var_136_0 == 0 and 1 or 0)
			end
		},
		["Save Clip"] = {
			jsonName = "SaveClip",
			bindKeyDown = function()
				if not canPerformAction(true) then
					return
				end

				if modules.game_cliprecorder then
					modules.game_cliprecorder.saveClipAction()
				end
			end
		}
	}
}

function KeyBinds.getOptionType(arg_138_0, arg_138_1)
	for iter_138_0, iter_138_1 in pairs(KeyBinds.Hotkeys) do
		for iter_138_2, iter_138_3 in pairs(iter_138_1) do
			if iter_138_3.jsonName and iter_138_3.jsonName == arg_138_1 then
				return iter_138_0
			end
		end
	end

	return nil
end

function KeyBinds.getActionName(arg_139_0, arg_139_1)
	for iter_139_0, iter_139_1 in pairs(KeyBinds.Hotkeys) do
		for iter_139_2, iter_139_3 in pairs(iter_139_1) do
			if iter_139_3.jsonName and iter_139_3.jsonName == arg_139_1 then
				return iter_139_2
			end
		end
	end

	return nil
end

function KeyBinds.getBindFunction(arg_140_0, arg_140_1)
	for iter_140_0, iter_140_1 in pairs(KeyBinds.Hotkeys) do
		for iter_140_2, iter_140_3 in pairs(iter_140_1) do
			if iter_140_3.jsonName and iter_140_3.jsonName == arg_140_1 then
				return iter_140_3
			end
		end
	end

	return nil
end

function KeyBinds.reset(arg_141_0)
	for iter_141_0, iter_141_1 in pairs(KeyBinds.Hotkeys) do
		for iter_141_2, iter_141_3 in pairs(iter_141_1) do
			if iter_141_3.firstKey and iter_141_3.firstKey ~= "" then
				if table.find(var_0_1, iter_141_2) then
					updateTurnKey(iter_141_2, iter_141_3.firstKey, true)
				end

				g_keyboard.unbindKeyDown(iter_141_3.firstKey, nil)
				g_keyboard.unbindKeyUp(iter_141_3.firstKey, nil)
				g_keyboard.unbindKeyPress(iter_141_3.firstKey, nil)

				iter_141_3.firstKey = ""
			end

			if iter_141_3.secondKey and iter_141_3.secondKey ~= "" then
				if table.find(var_0_1, iter_141_2) then
					updateTurnKey(iter_141_2, iter_141_3.secondKey, true)
				end

				g_keyboard.unbindKeyDown(iter_141_3.secondKey, nil)
				g_keyboard.unbindKeyUp(iter_141_3.secondKey, nil)
				g_keyboard.unbindKeyPress(iter_141_3.secondKey, nil)

				iter_141_3.secondKey = ""
			end
		end
	end
end

function KeyBinds.setupAndReset(arg_142_0, arg_142_1, arg_142_2)
	var_0_0 = {}

	KeyBinds:reset()

	if not Options.hotkeySets or not Options.hotkeySets[arg_142_1] or not Options.hotkeySets[arg_142_1][arg_142_2] then
		return
	end

	for iter_142_0, iter_142_1 in pairs(Options.hotkeySets[arg_142_1][arg_142_2]) do
		local var_142_0 = iter_142_1.actionsetting and iter_142_1.actionsetting.action
		local var_142_1 = iter_142_1.keysequence
		local var_142_2 = iter_142_1.secondary

		if var_142_1 == "Return" then
			var_142_1 = "Enter"
		elseif var_142_1 == "Esc" then
			var_142_1 = "Escape"
		elseif var_142_1 == "Shift+Backtab" then
			var_142_1 = "Shift+Tab"
		end

		local var_142_3 = var_142_0 and KeyBinds:getOptionType(var_142_0)
		local var_142_4 = var_142_0 and KeyBinds:getActionName(var_142_0)

		if table.find(var_0_1, var_142_4) then
			updateTurnKey(var_142_4, var_142_1, false)
		end

		if var_142_3 and var_142_4 then
			if var_142_2 ~= nil and var_142_2 == true then
				KeyBinds.Hotkeys[var_142_3][var_142_4].secondKey = var_142_1
				var_0_0[var_142_1] = {
					option = var_142_3,
					action = var_142_4
				}
			else
				KeyBinds.Hotkeys[var_142_3][var_142_4].firstKey = var_142_1
				var_0_0[var_142_1] = {
					option = var_142_3,
					action = var_142_4
				}
			end

			local var_142_5 = KeyBinds:getBindFunction(var_142_0)
			local var_142_6 = true

			if var_142_5.dontBindChatoff and arg_142_2 == "chatOff" then
				var_142_6 = false
			end

			-- Desamarra o MESMO par (tecla, funcao) antes de amarrar (2026-08-27):
			-- acao com duas teclas no keyset (ex. Toggle Fullscreen = Ctrl+F e
			-- Alt+Enter, nenhuma marcada secondary) so rastreia UMA em
			-- Hotkeys[..].firstKey — o reset() nunca desamarrava a outra e cada
			-- setupAndReset (troca de chat, applies do Options) empilhava mais um
			-- handler orfao. Com 6 copias do toggle, Ctrl+F alternava 6x e a
			-- janela voltava onde estava ("nao preenche a tela"). O unbind de
			-- funcao nao-conectada e' no-op seguro desde o fix do disconnect.
			if var_142_5.bindKeyDown and var_142_6 then
				g_keyboard.unbindKeyDown(var_142_1, var_142_5.bindKeyDown)
				g_keyboard.bindKeyDown(var_142_1, var_142_5.bindKeyDown)
			end

			if var_142_5.bindKeyUp and var_142_6 then
				g_keyboard.unbindKeyUp(var_142_1, var_142_5.bindKeyUp)
				g_keyboard.bindKeyUp(var_142_1, var_142_5.bindKeyUp)
			end

			if var_142_5.bindKeyPress and var_142_6 then
				g_keyboard.unbindKeyPress(var_142_1, var_142_5.bindKeyPress)
				g_keyboard.bindKeyPress(var_142_1, var_142_5.bindKeyPress)
			end
		end
	end
end

function KeyBinds.setup(arg_143_0)
	for iter_143_0, iter_143_1 in pairs(Options.currentHotkeySet.chatOn) do
		local var_143_0 = iter_143_1.actionsetting.action
		local var_143_1 = iter_143_1.keysequence

		if var_143_1 == "Return" then
			var_143_1 = "Enter"
		elseif var_143_1 == "Esc" then
			var_143_1 = "Escape"
		end

		local var_143_2 = KeyBinds:getOptionType(var_143_0)
		local var_143_3 = KeyBinds:getActionName(var_143_0)

		if var_143_2 and var_143_3 then
			KeyBinds.Hotkeys[var_143_2][var_143_3].firstKey = var_143_1
			var_0_0[var_143_1] = {
				secondKey = "",
				option = var_143_2,
				action = var_143_3,
				firstKey = var_143_1
			}

			local var_143_4 = KeyBinds:getBindFunction(var_143_0)
			local var_143_5 = true

			if var_143_4.dontBindChatoff and chatType == "chatOff" then
				var_143_5 = false
			end

			-- mesmo anti-empilhamento do setupAndReset (ver comentario la')
			if var_143_4.bindKeyDown and var_143_5 then
				g_keyboard.unbindKeyDown(var_143_1, var_143_4.bindKeyDown)
				g_keyboard.bindKeyDown(var_143_1, var_143_4.bindKeyDown)
			end

			if var_143_4.bindKeyUp and var_143_5 then
				g_keyboard.unbindKeyUp(var_143_1, var_143_4.bindKeyUp)
				g_keyboard.bindKeyUp(var_143_1, var_143_4.bindKeyUp)
			end

			if var_143_4.bindKeyPress and var_143_5 then
				g_keyboard.unbindKeyPress(var_143_1, var_143_4.bindKeyPress)
				g_keyboard.bindKeyPress(var_143_1, var_143_4.bindKeyPress)
			end
		end
	end
end

function KeyBinds.offline(arg_144_0)
	return
end

function KeyBind.getKeyBind(arg_145_0, arg_145_1, arg_145_2)
	local var_145_0 = KeyBinds.Hotkeys[arg_145_1][arg_145_2]

	if not var_145_0 then
		return false
	end

	var_145_0.option = arg_145_1
	var_145_0.action = arg_145_2

	return setmetatable(var_145_0, {
		__index = arg_145_0
	})
end

function KeyBind.getKeyBindByHotkey(arg_146_0, arg_146_1)
	if not var_0_0[arg_146_1] then
		return false
	end

	return KeyBind:getKeyBind(var_0_0[arg_146_1].option, var_0_0[arg_146_1].action)
end

function KeyBind.getKeyBindBySecondHotkey(arg_147_0, arg_147_1)
	for iter_147_0, iter_147_1 in pairs(KeyBinds.Hotkeys) do
		for iter_147_2, iter_147_3 in pairs(iter_147_1) do
			if iter_147_3.secondKey and iter_147_3.secondKey == arg_147_1 then
				return KeyBind:getKeyBind(iter_147_0, iter_147_2)
			end
		end
	end

	return false
end

function KeyBind.getbindKeyDown(arg_148_0)
	return arg_148_0.bindKeyDown
end

function KeyBind.getFirstKey(arg_149_0)
	return arg_149_0.firstKey
end

function KeyBind.getSecondKey(arg_150_0)
	return arg_150_0.secondKey
end

function KeyBind.setFirstKey(arg_151_0, arg_151_1)
	if (arg_151_0.action == "Go North-East" or arg_151_0.action == "Go North-West" or arg_151_0.action == "Go South-East" or arg_151_0.action == "Go South-West") and arg_151_0.firstKey then
		g_ui.removeDiagonalKey(getKeyCode(arg_151_0.firstKey))
	end

	if arg_151_0.called then
		if arg_151_0.parent then
			if arg_151_0.bindKeyDown and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
				g_keyboard.unbindKeyDown(arg_151_0.firstKey, arg_151_0.bindKeyDown, arg_151_0.parent)
			end

			if arg_151_0.bindKeyUp and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
				g_keyboard.unbindKeyUp(arg_151_0.firstKey, arg_151_0.bindKeyUp, arg_151_0.parent, true)
			end

			if arg_151_0.bindKeyPress and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
				g_keyboard.unbindKeyPress(arg_151_0.firstKey, arg_151_0.bindKeyPress, arg_151_0.parent)
			end
		elseif arg_151_0.bindKeyDown and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
			g_keyboard.unbindKeyDown(arg_151_0.firstKey, arg_151_0.bindKeyDown)
		end
	end

	arg_151_0.firstKey = arg_151_1

	if (arg_151_0.action == "Go North-East" or arg_151_0.action == "Go North-West" or arg_151_0.action == "Go South-East" or arg_151_0.action == "Go South-West") and arg_151_0.firstKey then
		g_ui.addDiagonalKey(getKeyCode(arg_151_0.firstKey))
	end

	if arg_151_1 ~= "" then
		var_0_0[arg_151_1] = {
			option = arg_151_0.option,
			action = arg_151_0.action
		}
	else
		var_0_0[arg_151_1] = nil
	end

	KeyBinds.Hotkeys[arg_151_0.option][arg_151_0.action].firstKey = arg_151_1

	local var_151_0 = m_settings.getGeneralHotkeyWidget(arg_151_0.option .. "." .. arg_151_0.action)

	if var_151_0 and var_151_0.firstKey then
		var_151_0.firstKey:setText(arg_151_1)
	end

	if not arg_151_0.called then
		return
	end

	if not arg_151_0.parent then
		if arg_151_0.bindKeyDown and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
			g_keyboard.bindKeyDown(arg_151_0.firstKey, arg_151_0.bindKeyDown)
		end

		if arg_151_0.bindKeyUp and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
			g_keyboard.bindKeyUp(arg_151_0.firstKey, arg_151_0.bindKeyUp)
		end

		if arg_151_0.bindKeyPress and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
			g_keyboard.bindKeyPress(arg_151_0.firstKey, arg_151_0.bindKeyPress)
		end

		return
	end

	if arg_151_0.bindKeyDown and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
		g_keyboard.bindKeyDown(arg_151_0.firstKey, arg_151_0.bindKeyDown, arg_151_0.parent, arg_151_0.repeatable)
	end

	if arg_151_0.bindKeyUp and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
		g_keyboard.bindKeyUp(arg_151_0.firstKey, arg_151_0.bindKeyUp, arg_151_0.parent, arg_151_0.repeatable)
	end

	if arg_151_0.bindKeyPress and arg_151_0.firstKey and arg_151_0.firstKey ~= "" then
		g_keyboard.bindKeyPress(arg_151_0.firstKey, arg_151_0.bindKeyPress, arg_151_0.parent, arg_151_0.repeatable)
	end
end

function KeyBind.setSecondKey(arg_152_0, arg_152_1)
	if (arg_152_0.action == "Go North-East" or arg_152_0.action == "Go North-West" or arg_152_0.action == "Go South-East" or arg_152_0.action == "Go South-West") and arg_152_0.secondKey then
		g_ui.removeDiagonalKey(getKeyCode(arg_152_0.secondKey))
	end

	if arg_152_0.called then
		if arg_152_0.parent then
			if arg_152_0.bindKeyDown and arg_152_0.secondKey ~= "" then
				g_keyboard.unbindKeyDown(arg_152_0.secondKey, arg_152_0.bindKeyDown, arg_152_0.parent)
			end

			if arg_152_0.bindKeyUp and arg_152_0.secondKey ~= "" then
				g_keyboard.unbindKeyUp(arg_152_0.secondKey, arg_152_0.bindKeyUp, arg_152_0.parent, true)
			end

			if arg_152_0.bindKeyPress and arg_152_0.secondKey ~= "" then
				g_keyboard.unbindKeyPress(arg_152_0.secondKey, arg_152_0.bindKeyPress, arg_152_0.parent)
			end
		else
			g_keyboard.unbindKeyDown(arg_152_0.secondKey, arg_152_0.bindKeyDown)
		end
	end

	arg_152_0.secondKey = arg_152_1

	if (arg_152_0.action == "Go North-East" or arg_152_0.action == "Go North-West" or arg_152_0.action == "Go South-East" or arg_152_0.action == "Go South-West") and arg_152_0.secondKey then
		g_ui.addDiagonalKey(getKeyCode(arg_152_0.secondKey))
	end

	if arg_152_1 ~= "" then
		var_0_0[arg_152_1] = {
			option = arg_152_0.option,
			action = arg_152_0.action
		}
	else
		var_0_0[arg_152_1] = nil
	end

	KeyBinds.Hotkeys[arg_152_0.option][arg_152_0.action].secondKey = arg_152_1

	if not arg_152_0.called then
		return
	end

	if not arg_152_0.parent then
		if arg_152_0.bindKeyDown and arg_152_0.secondKey ~= "" then
			g_keyboard.bindKeyDown(arg_152_0.secondKey, arg_152_0.bindKeyDown)
		end

		if arg_152_0.bindKeyUp and arg_152_0.secondKey ~= "" then
			g_keyboard.bindKeyUp(arg_152_0.secondKey, arg_152_0.bindKeyUp)
		end

		if arg_152_0.bindKeyPress and arg_152_0.secondKey ~= "" then
			g_keyboard.bindKeyPress(arg_152_0.secondKey, arg_152_0.bindKeyPress)
		end

		return
	end

	if arg_152_0.bindKeyDown and arg_152_0.secondKey ~= "" then
		g_keyboard.bindKeyDown(arg_152_0.secondKey, arg_152_0.bindKeyDown, arg_152_0.parent, arg_152_0.repeatable)
	end

	if arg_152_0.bindKeyUp and arg_152_0.secondKey ~= "" then
		g_keyboard.bindKeyUp(arg_152_0.secondKey, arg_152_0.bindKeyUp, arg_152_0.parent, arg_152_0.repeatable)
	end

	if arg_152_0.bindKeyPress and arg_152_0.secondKey ~= "" then
		g_keyboard.bindKeyPress(arg_152_0.secondKey, arg_152_0.bindKeyPress, arg_152_0.parent, arg_152_0.repeatable)
	end
end

function KeyBind.active(arg_153_0, arg_153_1, arg_153_2)
	if arg_153_0.firstKey == "" then
		return
	end

	if arg_153_1 then
		arg_153_0.parent = arg_153_1
	end

	if arg_153_2 then
		arg_153_0.repeatable = arg_153_2
	end

	if arg_153_0.action == "Go North-East" or arg_153_0.action == "Go North-West" or arg_153_0.action == "Go South-East" or arg_153_0.action == "Go South-West" then
		if arg_153_0.firstKey then
			g_ui.addDiagonalKey(getKeyCode(arg_153_0.firstKey))
		end

		if arg_153_0.secondKey then
			g_ui.addDiagonalKey(getKeyCode(arg_153_0.secondKey))
		end
	end

	arg_153_0.called = true

	if not arg_153_0.parent then
		if arg_153_0.bindKeyDown then
			g_keyboard.bindKeyDown(arg_153_0.firstKey, arg_153_0.bindKeyDown)

			if arg_153_0.secondKey then
				g_keyboard.bindKeyDown(arg_153_0.secondKey, arg_153_0.bindKeyDown)
			end
		end

		if arg_153_0.bindKeyUp then
			g_keyboard.bindKeyUp(arg_153_0.firstKey, arg_153_0.bindKeyUp)

			if arg_153_0.secondKey then
				g_keyboard.bindKeyUp(arg_153_0.secondKey, arg_153_0.bindKeyUp)
			end
		end

		if arg_153_0.bindKeyPress then
			g_keyboard.bindKeyPress(arg_153_0.firstKey, arg_153_0.bindKeyPress)

			if arg_153_0.secondKey then
				g_keyboard.bindKeyPress(arg_153_0.secondKey, arg_153_0.bindKeyPress)
			end
		end

		return
	end

	if arg_153_0.bindKeyDown then
		g_keyboard.bindKeyDown(arg_153_0.firstKey, arg_153_0.bindKeyDown, arg_153_0.parent, arg_153_0.repeatable)

		if arg_153_0.secondKey then
			g_keyboard.bindKeyDown(arg_153_0.secondKey, arg_153_0.bindKeyDown, arg_153_0.parent, arg_153_0.repeatable)
		end
	end

	if arg_153_0.bindKeyUp then
		g_keyboard.bindKeyUp(arg_153_0.firstKey, arg_153_0.bindKeyUp, arg_153_0.parent, arg_153_0.repeatable)

		if arg_153_0.secondKey then
			g_keyboard.bindKeyUp(arg_153_0.secondKey, arg_153_0.bindKeyUp, arg_153_0.parent, arg_153_0.repeatable)
		end
	end

	if arg_153_0.bindKeyPress then
		g_keyboard.bindKeyPress(arg_153_0.firstKey, arg_153_0.bindKeyPress, arg_153_0.parent, arg_153_0.repeatable)

		if arg_153_0.secondKey then
			g_keyboard.bindKeyPress(arg_153_0.secondKey, arg_153_0.bindKeyPress, arg_153_0.parent, arg_153_0.repeatable)
		end
	end
end

function KeyBind.deactive(arg_154_0)
	if arg_154_0.firstKey == "" then
		return
	end

	if arg_154_0.action == "Go North-East" or arg_154_0.action == "Go North-West" or arg_154_0.action == "Go South-East" or arg_154_0.action == "Go South-West" then
		if arg_154_0.firstKey then
			g_ui.removeDiagonalKey(getKeyCode(arg_154_0.firstKey))
		end

		if arg_154_0.secondKey then
			g_ui.removeDiagonalKey(getKeyCode(arg_154_0.secondKey))
		end
	end

	arg_154_0.called = false

	if arg_154_0.parent then
		g_keyboard.unbindKeyDown(arg_154_0.firstKey, arg_154_0.bindKeyDown, arg_154_0.parent, arg_154_0.repeatable)

		if arg_154_0.secondKey then
			g_keyboard.unbindKeyDown(arg_154_0.secondKey, arg_154_0.bindKeyDown, arg_154_0.parent, arg_154_0.repeatable)
		end

		if arg_154_0.bindKeyUp then
			g_keyboard.unbindKeyUp(arg_154_0.firstKey, arg_154_0.bindKeyUp, arg_154_0.parent, arg_154_0.repeatable)

			if arg_154_0.secondKey then
				g_keyboard.unbindKeyUp(arg_154_0.secondKey, arg_154_0.bindKeyUp, arg_154_0.parent, arg_154_0.repeatable)
			end
		end

		if arg_154_0.bindKeyPress then
			g_keyboard.unbindKeyPress(arg_154_0.firstKey, arg_154_0.bindKeyPress, arg_154_0.parent, arg_154_0.repeatable)

			if arg_154_0.secondKey then
				g_keyboard.unbindKeyPress(arg_154_0.secondKey, arg_154_0.bindKeyPress, arg_154_0.parent, arg_154_0.repeatable)
			end
		end

		return
	end

	g_keyboard.unbindKeyDown(arg_154_0.firstKey, arg_154_0.bindKeyDown)

	if arg_154_0.secondKey then
		g_keyboard.unbindKeyDown(arg_154_0.secondKey, arg_154_0.bindKeyDown)
	end
end

function KeyBinds.hotkeyIsUsed(arg_155_0, arg_155_1)
	return var_0_0[arg_155_1] ~= nil
end

function KeyBinds.isUsedHotkey(arg_156_0, arg_156_1)
	if KeyBinds:hotkeyIsUsed(arg_156_1) then
		return true
	end

	if modules.game_actionbar.isHotkeyUsed(arg_156_1) then
		return true
	end

	if m_settings.hotkeyIsUsed(arg_156_1) then
		return true
	end

	return false
end

function KeyBinds.getHotkeyByName(arg_157_0, arg_157_1)
	for iter_157_0, iter_157_1 in pairs(KeyBinds.Hotkeys) do
		for iter_157_2, iter_157_3 in pairs(iter_157_1) do
			if iter_157_3.jsonName and iter_157_3.jsonName == arg_157_1 then
				return iter_157_3.firstKey
			end
		end
	end
end

function KeyBinds.removeHotkey(arg_158_0, arg_158_1)
	if KeyBinds:hotkeyIsUsed(text) then
		local var_158_0 = KeyBind:getKeyBindByHotkey(arg_158_1)

		if var_158_0 then
			var_158_0:setFirstKey("")
			var_158_0:setSecondKey("")
		end
	end
end
