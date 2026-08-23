local var_0_0 = {
	Fishing = 7,
	Sword = 6,
	Shielding = 5,
	Fist = 4,
	Distance = 3,
	Club = 1,
	Axe = 2,
	Magic = 0,
	Experience = 8
}
local var_0_1 = {
	Fishing = "showFishing",
	Sword = "showSwordFighting",
	Shielding = "showShielding",
	Fist = "showFistFighting",
	Distance = "showDistanceFighting",
	Club = "showClubFighting",
	Axe = "showAxeFighting",
	Magic = "showMagicLevel",
	Experience = "showExperience"
}
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9 = "default"
local var_0_10 = "top"
local var_0_11 = {}
local var_0_12 = {}
local var_0_13 = "/images/game/topbar/progress/"
local var_0_14 = {
	compact = {
		width = 803,
		height = 12
	},
	default = {
		width = 400,
		height = 12
	},
	parallel = {
		width = 400,
		height = 12
	},
	large = {
		width = 700,
		height = 12
	}
}
local var_0_15 = {
	compact = {
		width = 12,
		height = 803
	},
	default = {
		width = 12,
		height = 400
	},
	parallel = {
		width = 12,
		height = 400
	},
	large = {
		width = 25,
		height = 700
	}
}
local var_0_16 = {
	compact = {
		width = 803,
		height = 12
	},
	default = {
		width = 400,
		height = 12
	},
	parallel = {
		width = 400,
		height = 12
	},
	large = {
		width = 827,
		height = 12
	}
}
local var_0_17 = {
	compact = {
		width = 12,
		height = 803
	},
	default = {
		width = 12,
		height = 400
	},
	parallel = {
		width = 12,
		height = 400
	},
	large = {
		width = 25,
		height = 827
	}
}
local var_0_18 = {
	compact = {
		width = 803,
		height = 5
	},
	sidecompact = {
		width = 803,
		height = 5
	},
	default = {
		width = 400,
		height = 5
	},
	parallel = {
		width = 400,
		height = 5
	},
	large = {
		width = 827,
		height = 5
	}
}
local var_0_19 = {
	compact = {
		width = 5,
		height = 803
	},
	sidecompact = {
		width = 5,
		height = 803
	},
	default = {
		width = 5,
		height = 400
	},
	parallel = {
		width = 5,
		height = 400
	},
	large = {
		width = 11,
		height = 827
	}
}
local var_0_20 = {
	leftcompact = "layouts/left-compact",
	leftparallel = "layouts/left-parallel",
	parallel = "layouts/parallel",
	leftdefault = "layouts/left-default",
	large = "layouts/large",
	compact = "layouts/compact",
	rightcompact = "layouts/left-compact",
	rightlarge = "layouts/left-large",
	rightparallel = "layouts/left-parallel",
	rightdefault = "layouts/left-default",
	default = "layouts/default",
	leftlarge = "layouts/left-large"
}
local var_0_21 = {
	"Fist",
	"Club",
	"Sword",
	"Axe",
	"Distance",
	"Shielding",
	"Fishing"
}
local var_0_22 = {
	"Experience",
	"Magic",
	"Axe",
	"Club",
	"Distance",
	"Fist",
	"Shielding",
	"Sword",
	"Fishing"
}
local var_0_23 = {
	"Experience",
	"Magic",
	"Axe",
	"Club",
	"Distance",
	"Fist",
	"Shielding",
	"Sword",
	"Fishing"
}

function init()
	connect(LocalPlayer, {
		onHealthChange = onHealthChange,
		onManaChange = onManaChange,
		onManaShieldChange = onManaShieldChange,
		onLevelChange = onLevelChange,
		onMagicLevelChange = onMagicLevelChange,
		onBaseMagicLevelChange = onBaseMagicLevelChange,
		onSkillChange = onSkillChange,
		onVocationChange = onVocationChange,
		onBaseSkillChange = onBaseSkillChange,
		onHarmonyChange = onHarmonyChange,
		-- o engine dispara onSereneChange (localplayer.cpp); onSerenityChange e'
		-- o nome do client do RubinOT e nunca chegava aqui
		onSereneChange = onSerenityChange
	})
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})

	if g_game.isOnline() then
		refresh()
	end
end

function terminate()
	disconnect(LocalPlayer, {
		onHealthChange = onHealthChange,
		onManaChange = onManaChange,
		onManaShieldChange = onManaShieldChange,
		onLevelChange = onLevelChange,
		onMagicLevelChange = onMagicLevelChange,
		onBaseMagicLevelChange = onBaseMagicLevelChange,
		onVocationChange = onVocationChange,
		onSkillChange = onSkillChange,
		onBaseSkillChange = onBaseSkillChange,
		onHarmonyChange = onHarmonyChange,
		-- o engine dispara onSereneChange (localplayer.cpp); onSerenityChange e'
		-- o nome do client do RubinOT e nunca chegava aqui
		onSereneChange = onSerenityChange
	})
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
end

function setupTopBar()
	local var_3_0 = (var_0_10 == "left" or var_0_10 == "right") and var_0_10 .. var_0_9 or var_0_9
	local var_3_1 = var_0_20[var_3_0]
	local var_3_2 = m_interface.getTopBar()
	local var_3_3 = m_interface.getLeftBar()
	local var_3_4 = m_interface.getRightBar()

	if var_0_6 and var_0_6:getParent() then
		var_0_6:destroy()
	end

	if var_0_10 == "left" then
		var_0_6 = g_ui.loadUI(var_3_1, var_3_3)
	elseif var_0_10 == "right" then
		var_0_6 = g_ui.loadUI(var_3_1, var_3_4)
	else
		var_0_6 = g_ui.loadUI(var_3_1, var_3_2)
	end

	var_0_6:setId(var_3_1)
	var_0_6:show()
	m_interface.updateTopBar(var_0_10)

	var_0_2 = var_0_6.topbarBackground.healthContainer.healthBar
	var_0_3 = var_0_6.topbarBackground.manaContainer.manaBar
	var_0_4 = var_0_6.topbarBackground.manaContainer.manaBarSecond
	var_0_5 = var_0_6.topbarBackground.manaContainer.manaShield
	manaShieldText = var_0_6.topbarBackground.manaContainer.statusManaShield
	manaText = var_0_6.topbarBackground.manaContainer.statusMana

	if var_0_9 == "compact" then
		var_0_7 = var_0_6.topbarBackground.stats.box
	elseif var_0_9 == "default" then
		var_0_7 = var_0_6.bottomBar.stats.box
	elseif var_0_9 == "parallel" then
		var_0_7 = var_0_6.bottomBar.stats.box
	elseif var_0_9 == "large" then
		var_0_7 = var_0_6.topbarBackground.stats.box
	end

	m_settings.ConditionsHUD:startTopPanel(var_0_7)

	function var_0_6.onMouseRelease(arg_4_0, arg_4_1, arg_4_2)
		menu(arg_4_2)
	end
end

function online()
	if not LoadedPlayer:isLoaded() then
		return
	end

	var_0_11 = loadJsonStruct("/characterdata/" .. LoadedPlayer:getId() .. "/statusBarData.json")

	if table.empty(var_0_11) then
		var_0_11 = {
			style = "default",
			position = "top",
			showFishing = false,
			showSwordFighting = false,
			showShielding = false,
			showFistFighting = false,
			showDistanceFighting = false,
			showClubFighting = false,
			showAxeFighting = false,
			showMagicLevel = false,
			showExperience = true
		}
	end

	var_0_9 = var_0_11.style
	var_0_10 = var_0_11.position
	var_0_12 = {}

	refresh()
end

function refresh(arg_6_0, arg_6_1)
	local var_6_0 = g_game.getLocalPlayer()

	if not var_6_0 then
		return
	end

	if not arg_6_1 then
		setupTopBar()
	end

	setupSkills()
	show()
	refreshVisibleBars()

	var_0_8 = canUseManaShield()

	onLevelChange(var_6_0, var_6_0:getLevel(), var_6_0:getLevelPercent())
	onHealthChange(var_6_0, var_6_0:getHealth(), var_6_0:getMaxHealth())
	onManaChange(var_6_0, var_6_0:getMana(), var_6_0:getMaxMana())
	onMagicLevelChange(var_6_0, var_6_0:getMagicLevel(), var_6_0:getMagicLevelPercent())
	onManaShieldChange(var_6_0, var_6_0:getMagicShield(), var_6_0:getMaxMagicShield())
	onHarmonyChange(var_6_0, var_6_0:getHarmony())
	onSerenityChange(var_6_0, var_6_0:isSerene())

	for iter_6_0 = Skill.Fist, Skill.ManaLeechAmount do
		onSkillChange(var_6_0, iter_6_0, var_6_0:getSkillLevel(iter_6_0), var_6_0:getSkillLevelPercent(iter_6_0))
		onBaseSkillChange(var_6_0, iter_6_0, var_6_0:getSkillBaseLevel(iter_6_0))
	end

	var_0_6.skills:insertLuaCall("onGeometryChange")

	var_0_6.skills.onGeometryChange = setSkillsLayout

	toggle(m_settings.getOption("customisableBars"))
end

function refreshVisibleBars()
	for iter_7_0, iter_7_1 in ipairs(var_0_22) do
		local var_7_0 = var_0_6[iter_7_1] or var_0_6.skills[iter_7_1]

		if var_7_0 then
			var_7_0:setVisible(var_0_11[var_0_1[iter_7_1]])
		end
	end
end

function setSkillsLayout()
	local var_8_0 = 0
	local var_8_1 = var_0_6.skills
	local var_8_2 = var_8_1:getWidth()

	for iter_8_0, iter_8_1 in ipairs(var_8_1:getChildren()) do
		var_8_0 = iter_8_1:isVisible() and var_8_0 + 1 or var_8_0
	end

	var_8_2 = var_8_0 > 1 and var_8_2 / 2 or var_8_2

	if var_8_1:getLayout().setCellSize then
		var_8_1:getLayout():setCellSize({
			height = 19,
			width = var_8_2
		})
	end
end

function offline()
	local var_9_0 = g_game.getLocalPlayer()

	var_0_8 = false

	if not LoadedPlayer:isLoaded() then
		return
	end

	saveJsonStruct("/characterdata/" .. LoadedPlayer:getId() .. "/statusBarData.json", var_0_11)
end

function toggleIcon(arg_10_0)
	local var_10_0 = var_0_7

	if not var_10_0 then
		return
	end

	local var_10_1 = var_10_0:getChildById(Icons[arg_10_0].id)

	if var_10_1 then
		var_10_1:destroy()

		if arg_10_0 == PlayerStates.NewMagicShield then
			local var_10_2 = g_game.getLocalPlayer()

			if not var_10_2 then
				return
			end

			onManaShieldChange(var_10_2, var_10_2:getMagicShield(), var_10_2:getMaxMagicShield())
		end
	else
		loadIcon(arg_10_0):setParent(var_10_0)

		if arg_10_0 == PlayerStates.NewMagicShield then
			local var_10_3 = g_game.getLocalPlayer()

			if not var_10_3 then
				return
			end

			onManaShieldChange(var_10_3, var_10_3:getMagicShield(), var_10_3:getMaxMagicShield())
		end
	end

	moveHungryToLast()
end

function loadIcon(arg_11_0, arg_11_1)
	local var_11_0 = g_ui.createWidget("ConditionWidget", content)

	var_11_0:setId(Icons[arg_11_0].id)
	var_11_0:setActionId(arg_11_0)
	var_11_0:setImageSource(Icons[arg_11_0].path)
	var_11_0:setTooltip(arg_11_1 and arg_11_1 or Icons[arg_11_0].tooltip)
	moveHungryToLast()

	return var_11_0
end

function onHealthChange(arg_12_0, arg_12_1, arg_12_2)
	if not var_0_2 then
		return
	end

	local var_12_0 = arg_12_1 / arg_12_2 * 100
	local var_12_1 = var_0_10 == "left" or var_0_10 == "right"
	local var_12_2 = var_12_1 and "-vertical" or ""
	local var_12_3 = var_12_1 and var_0_9 == "large" and "wide-" or ""
	local var_12_4
	local var_12_5 = var_12_0 > 99 and "progressbar-large-100" or var_12_0 > 70 and "progressbar-large-95" or var_12_0 > 30 and "progressbar-large-60" or var_12_0 > 10 and "progressbar-large-30" or var_12_0 > 5 and "progressbar-large-10" or "progressbar-large-4"
	local var_12_6 = var_0_13 .. var_12_3 .. var_12_5 .. var_12_2
	local var_12_7 = (var_12_1 and var_0_15 or var_0_14)[var_0_9]

	if not var_12_7 then
		return
	end

	var_0_2:setImageSource(var_12_6)
	var_0_2:setImageClip({
		y = 0,
		x = 0,
		width = var_12_7.width,
		height = var_12_7.height
	})
	var_0_2:setImageRect({
		y = 0,
		x = 0,
		width = math.floor(var_12_7.width * (var_12_0 / 100)),
		height = var_12_7.height
	})
	var_0_2:setValue(arg_12_1, 0, arg_12_2)

	if var_0_2.statusHealth then
		var_0_2.statusHealth:setText(string.format("%d / %d", arg_12_1, arg_12_2))
	else
		var_0_2:setText(string.format("%d / %d", arg_12_1, arg_12_2))
	end
end

function onManaShieldChange(arg_13_0, arg_13_1, arg_13_2)
	if not var_0_3 or not var_0_5 or not var_0_4 or not manaShieldText then
		return
	end

	local var_13_0 = var_0_10 == "left" or var_0_10 == "right"
	local var_13_1 = var_13_0 and "-vertical" or ""

	if not arg_13_0:useMagicShield() or arg_13_1 <= 0 then
		var_0_3:setVisible(true)
		var_0_4:setVisible(false)
		var_0_5:setVisible(false)
		manaShieldText:setVisible(false)

		if manaText and var_0_9 == "large" then
			manaText:setMarginBottom(0)
			var_0_6.topbarBackground.manaContainer:setImageSource("/images/game/topbar/large/large-container" .. var_13_1)
		end

		onManaChange(arg_13_0, arg_13_0:getMana(), arg_13_0:getMaxMana())

		return
	end

	arg_13_2 = math.max(arg_13_1, arg_13_2 > 0 and arg_13_2 or 100)

	var_0_4:setVisible(true)
	var_0_5:setVisible(true)
	var_0_3:setVisible(false)
	manaShieldText:setVisible(true)
	onManaChange(arg_13_0, arg_13_0:getMana(), arg_13_0:getMaxMana())

	local var_13_2 = arg_13_1 / arg_13_2 * 100

	if var_13_2 < 0 then
		return
	end

	local var_13_3 = "/images/game/topbar/progress/shieldmana-progressbar-large-100" .. var_13_1
	local var_13_4 = (var_13_0 and var_0_19 or var_0_18)[var_0_9]

	if not var_13_4 then
		return
	end

	if var_0_9 == "large" then
		var_0_6.topbarBackground.manaContainer:setImageSource("/images/game/topbar/large/large-container-mana" .. var_13_1)
		manaText:setMarginBottom(7)
	end

	var_0_5:setImageSource(var_13_3)
	var_0_5:setImageClip({
		y = 0,
		x = 0,
		width = var_13_4.width,
		height = var_13_4.height
	})
	var_0_5:setImageRect({
		y = 0,
		x = 0,
		width = math.floor(var_13_4.width * (var_13_2 / 100)),
		height = var_13_4.height
	})

	local var_13_5 = var_0_9 == "large" and "%d / %d@" or "(%d / %d@)"

	manaShieldText:setText(var_13_5:format(arg_13_1, arg_13_2))
	manaShieldText:setFont("Icon-VBold-11px")
	manaShieldText:setColor("#ffffff")
	var_0_5:setValue(arg_13_1, 0, arg_13_2)
end

function onManaChange(arg_14_0, arg_14_1, arg_14_2)
	if not var_0_3 or not var_0_4 then
		return
	end

	arg_14_2 = math.max(arg_14_1, arg_14_2)

	local var_14_0 = arg_14_1 / arg_14_2 * 100
	local var_14_1 = arg_14_0:useMagicShield() and arg_14_0:getMagicShield() > 0
	local var_14_2 = var_0_10 == "left" or var_0_10 == "right"
	local var_14_3 = var_14_2 and "-vertical" or ""
	local var_14_4
	local var_14_5 = var_14_1 and "manashield" or var_14_2 and var_0_9 == "large" and "wide-mana" or "mana"
	local var_14_6 = (var_14_2 and var_0_17 or var_0_16)[var_0_9]

	if not var_14_6 then
		return
	end

	local var_14_7 = var_14_6.width
	local var_14_8 = var_14_6.height

	if var_14_1 then
		if var_14_2 then
			var_14_7 = 6
		else
			var_14_8 = 6
		end
	end

	local var_14_9 = "/images/game/topbar/progress/" .. var_14_5 .. "-progressbar-large-100" .. var_14_3
	local var_14_10 = var_14_1 and var_0_4 or var_0_3

	var_0_3:setVisible(not var_14_1)
	var_14_10:setImageSource(var_14_9)
	var_14_10:setImageClip({
		y = 0,
		x = 0,
		width = var_14_7,
		height = var_14_8
	})
	var_14_10:setImageRect({
		y = 0,
		x = 0,
		width = math.floor(var_14_7 * (var_14_0 / 100)),
		height = var_14_8
	})
	manaText:setText(string.format("%d / %d", arg_14_1, arg_14_2))
	var_14_10:setValue(arg_14_1, 0, arg_14_2)
	manaText:setMarginBottom(var_0_9 == "large" and (var_14_1 and 7 or 0) or 0)
end

function onLevelChange(arg_15_0, arg_15_1, arg_15_2)
	if not var_0_6 then
		return
	end

	local var_15_0 = var_0_6.Experience.progress
	local var_15_1 = var_0_6.Experience.level
	local var_15_2 = tr("%s XP for next level", comma_value(modules.game_skills.expToAdvance(arg_15_0:getLevel(), arg_15_0:getExperience())))

	if arg_15_0.expSpeed ~= nil then
		local var_15_3 = math.floor(arg_15_0.expSpeed * 3600)

		if var_15_3 > 0 then
			local var_15_4 = (modules.game_skills.expForLevel(arg_15_0:getLevel() + 1) - arg_15_0:getExperience()) / var_15_3
			local var_15_5 = math.floor((var_15_4 - math.floor(var_15_4)) * 60)
			local var_15_6 = math.floor(var_15_4)

			var_15_2 = var_15_2 .. "\n" .. tr("currently %s XP per hour, next level in %d hours and %d minutes", comma_value(var_15_3), var_15_6, var_15_5)
		end
	end

	var_15_0:setTooltip(var_15_2)
	var_15_0:setPercent(arg_15_2)

	if var_15_1 then
		var_15_1:setText(arg_15_1)
		var_15_1:setFont("Verdana Bold-11px")
		var_15_1:setColor("#c0c0c0")
		var_15_1:setTextAutoResize(true)
	end
end

function show()
	if not g_game.isOnline() then
		return
	end

	var_0_6:setVisible(true)
end

function toggle(arg_17_0)
	if not g_game.isOnline() then
		return
	end

	var_0_6:setVisible(arg_17_0)

	local var_17_0 = m_interface.getLeftActionPanel()
	local var_17_1 = m_interface.getRightActionPanel()

	if arg_17_0 then
		var_17_0:setPaddingTop(1)
		var_17_1:setPaddingTop(1)
	else
		var_17_0:setPaddingTop(54)
		var_17_1:setPaddingTop(54)
	end
end

function setupSkillPanel(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	local var_18_0 = g_ui.createWidget("SkillPanel", arg_18_1)

	var_18_0:setId(arg_18_0)

	if var_18_0.level then
		var_18_0.level:setTooltip(arg_18_0)
	end

	var_18_0.icon:setTooltip(arg_18_0)
	var_18_0.icon:setImageClip({
		width = 9,
		y = 0,
		height = 9,
		x = var_0_0[arg_18_0] * 9
	})

	if not arg_18_2 then
		var_18_0.progress:setBackgroundColor("#00c000")
		var_18_0.shop:setVisible(false)
		var_18_0.shop:disable()
		var_18_0.shop:setWidth(0)
		var_18_0.progress:setMarginRight(1)

		if var_0_10 == "left" or var_0_10 == "right" then
			var_18_0.progress:addAnchor(AnchorTop, "parent", AnchorTop)
		end
	end

	if not var_0_11[var_0_1[arg_18_0]] then
		var_18_0:setVisible(false)
	end

	if arg_18_0 == "Experience" and (var_0_10 == "left" or var_0_10 == "right") and var_0_9 == "large" then
		var_18_0:setMarginLeft(17)
	end

	var_18_0:insertLuaCall("onGeometryChange")

	function var_18_0.onGeometryChange()
		local var_19_0 = var_18_0.left
		local var_19_1 = var_18_0.right

		if var_0_10 == "left" or var_0_10 == "right" then
			local var_19_2 = var_18_0.progress:getHeight() / 4

			var_19_0:setMarginTop(var_19_2)
			var_19_1:setMarginBottom(var_19_2)
		else
			local var_19_3 = var_18_0.progress:getWidth() / 4

			var_19_0:setMarginRight(var_19_3)
			var_19_1:setMarginRight(var_19_3)
		end
	end
end

function menu(arg_20_0)
	if arg_20_0 ~= 2 then
		return
	end

	local var_20_0 = g_ui.createWidget("PopupMenu")

	var_20_0:setId("topBarMenu")
	var_20_0:setGameMenu(true)

	local var_20_1 = {
		top = {
			"left",
			"right",
			"bottom"
		},
		left = {
			"top",
			"right",
			"bottom"
		},
		right = {
			"top",
			"left",
			"bottom"
		},
		bottom = {
			"top",
			"left",
			"right"
		}
	}

	if not var_0_10 then
		var_0_10 = "top"
	end

	local var_20_2 = var_20_1[var_0_10]

	if not var_20_2 then
		var_20_2 = var_20_1.top
		var_0_10 = "top"
	end

	local var_20_3 = {}

	for iter_20_0, iter_20_1 in ipairs(var_20_2) do
		table.insert(var_20_3, {
			label = iter_20_1:gsub("^%l", string.upper),
			value = iter_20_1
		})
	end

	for iter_20_2, iter_20_3 in ipairs(var_20_3) do
		local var_20_4 = "Switch to " .. iter_20_3.label

		var_20_0:addOption(var_20_4, function()
			var_0_10 = iter_20_3.value
			var_0_11.position = var_0_10

			setupTopBar()
			refresh(nil, true)
		end)
	end

	var_20_0:addSeparator()

	local var_20_5 = {
		compact = {
			"default",
			"large",
			"parallel"
		},
		default = {
			"compact",
			"large",
			"parallel"
		},
		large = {
			"default",
			"compact",
			"parallel"
		},
		parallel = {
			"default",
			"compact",
			"large"
		}
	}
	local var_20_6 = {}

	for iter_20_4, iter_20_5 in ipairs(var_20_5[var_0_9]) do
		table.insert(var_20_6, {
			label = iter_20_5:gsub("^%l", string.upper),
			value = iter_20_5
		})
	end

	for iter_20_6, iter_20_7 in ipairs(var_20_6) do
		local var_20_7 = "Switch to " .. iter_20_7.label

		var_20_0:addOption(var_20_7, function()
			var_0_9 = iter_20_7.value
			var_0_11.style = var_0_9

			setupTopBar()
			refresh(nil, true)
			switchCurrentLayout()
		end)
	end

	var_20_0:addSeparator()

	local var_20_8 = var_0_6.Experience:isVisible() and "Hide" or "Show"

	var_20_0:addOption(var_20_8 .. " Experience Level", function()
		toggleSkillPanel("Experience")
	end)

	for iter_20_8, iter_20_9 in ipairs(var_0_6.skills:getChildren()) do
		local var_20_9 = iter_20_9:getId()

		if var_20_9 ~= "stats" then
			local var_20_10 = iter_20_9:isVisible() and "Hide" or "Show"

			var_20_0:addOption(var_20_10 .. " " .. var_20_9 .. " Level", function()
				toggleSkillPanel(var_20_9)
			end)
		end
	end

	var_20_0:display(mousePos)

	return true
end

function setupSkills()
	for iter_25_0, iter_25_1 in ipairs(var_0_23) do
		if not var_0_6[iter_25_1] and not var_0_6.skills[iter_25_1] then
			setupSkillPanel(iter_25_1, iter_25_0 == 1 and var_0_6 or var_0_6.skills, iter_25_0 == 1, iter_25_0 == 1)
		end
	end

	local var_25_0 = var_0_6.Experience

	var_0_6:moveChildToIndex(var_25_0, 2)
end

function toggleSkillPanel(arg_26_0)
	if not var_0_6 then
		return
	end

	local var_26_0 = var_0_6.skills[arg_26_0] or var_0_6.Experience

	if not var_26_0 then
		return
	end

	var_0_11[var_0_1[arg_26_0]] = not var_26_0:isVisible()

	var_26_0:setVisible(not var_26_0:isVisible())
	setSkillsLayout()
end

function setSkillValue(arg_27_0, arg_27_1)
	if not var_0_6 then
		return
	end

	local var_27_0 = var_0_6.skills[arg_27_0]

	if not var_27_0 then
		return
	end

	local var_27_1 = var_27_0.level

	if var_27_1 then
		var_27_1:setText(arg_27_1)
		var_27_1:setFont("Verdana Bold-11px")
		var_27_1:setColor("#c0c0c0")
		var_27_1:setTextAutoResize(true)
	end
end

function setSkillPercent(arg_28_0, arg_28_1, arg_28_2)
	if not var_0_6 or not var_0_6.skills[arg_28_0] then
		return
	end

	local var_28_0 = var_0_6.skills[arg_28_0]:recursiveGetChildById("progress")

	if not var_28_0 then
		return
	end

	var_28_0:setPercent(arg_28_1)

	if arg_28_2 then
		var_28_0:setTooltip(arg_28_2)
	end
end

function setSkillBase(arg_29_0, arg_29_1, arg_29_2, arg_29_3)
	if not var_0_6 then
		return
	end

	if not var_0_6.skills[arg_29_0] then
		return
	end

	local var_29_0 = var_0_6.skills[arg_29_0].progress
	local var_29_1 = tr("You have %s percent to go", convertSkillPercent(10000 - var_29_0:getPercent() * 100, false))
	local var_29_2 = var_0_6.skills[arg_29_0].level

	if arg_29_2 <= 0 or arg_29_1 < 0 then
		return
	end

	local var_29_3 = arg_29_2 + arg_29_3
	local var_29_4 = arg_29_1 + arg_29_3

	if arg_29_2 < arg_29_1 or arg_29_2 < var_29_3 then
		local var_29_5 = tr("%s = %s", var_29_4, arg_29_2)

		if arg_29_2 < arg_29_1 then
			var_29_5 = tr("%s +%s", var_29_5, arg_29_1 - arg_29_2)

			if var_29_2 then
				var_29_2:setColor("#44ad25")
			end
		end

		if arg_29_3 > 0 then
			var_29_5 = tr("%s (+%s Loyalty)", var_29_5, arg_29_3)
		end

		local var_29_6 = var_29_5 .. "\n" .. var_29_1

		var_29_0:setTooltip(var_29_6)
	elseif arg_29_1 < arg_29_2 then
		if var_29_2 then
			var_29_2:setColor("#c00000")
		end

		var_29_0:setTooltip(arg_29_2 .. " " .. arg_29_1 - arg_29_2 .. "\n" .. var_29_1)
	else
		if var_29_2 then
			var_29_2:setColor("#bbbbbb")
		end

		var_29_0:setTooltip(var_29_1)
	end
end

function onMagicLevelChange(arg_30_0, arg_30_1, arg_30_2)
	setSkillValue("Magic", arg_30_1 + arg_30_0:getMagicLoyalty())
	setSkillPercent("Magic", arg_30_2 / 100, tr("You have %s percent to go", convertSkillPercent(10000 - arg_30_2)))
	onBaseMagicLevelChange(arg_30_0, arg_30_0:getBaseMagicLevel())
end

function onBaseMagicLevelChange(arg_31_0, arg_31_1)
	setSkillBase("Magic", arg_31_0:getMagicLevel(), arg_31_1, arg_31_0:getMagicLoyalty())
end

function onSkillChange(arg_32_0, arg_32_1, arg_32_2, arg_32_3)
	arg_32_1 = arg_32_1 + 1

	local var_32_0 = var_0_21[arg_32_1]

	if not var_32_0 then
		return
	end

	setSkillValue(var_32_0, arg_32_2 + arg_32_0:getSkillLoyalty(arg_32_1 - 1))
	setSkillPercent(var_32_0, arg_32_3 / 100, tr("You have %s percent to go", convertSkillPercent(10000 - arg_32_3)))
	setSkillBase(var_32_0, arg_32_2, arg_32_0:getSkillBaseLevel(arg_32_1 - 1), arg_32_0:getSkillLoyalty(arg_32_1 - 1))
end

function onBaseSkillChange(arg_33_0, arg_33_1, arg_33_2)
	arg_33_1 = arg_33_1 + 1

	local var_33_0 = var_0_21[arg_33_1]

	if not var_33_0 then
		return
	end

	setSkillBase(var_33_0, arg_33_0:getSkillLevel(arg_33_1 - 1), arg_33_2, arg_33_0:getSkillLoyalty(arg_33_1 - 1))
end

function canUseManaShield()
	local var_34_0 = g_game.getLocalPlayer()

	if var_34_0 and var_34_0:useMagicShield() then
		return true
	end

	return var_0_8
end

function onVocationChange(arg_35_0, arg_35_1, arg_35_2)
	var_0_8 = table.contains({
		3,
		4,
		7,
		8
	}, arg_35_1)

	refresh()
end

function updateLevelTooltip(arg_36_0)
	if not var_0_6 then
		return
	end

	var_0_6.Experience.progress:setTooltip(arg_36_0)
end

function isBottomBarActive()
	return var_0_10 == "bottom"
end

function getCurrentHeight()
	return var_0_6:getHeight()
end

function onHarmonyChange(arg_39_0, arg_39_1)
	local var_39_0 = var_0_6:recursiveGetChildById("harmony")
	local var_39_1 = var_0_6:recursiveGetChildById("manaContainer")
	local var_39_2 = var_0_6:recursiveGetChildById("stats")
	local var_39_3 = arg_39_0:isMonk()

	if not var_39_0 then
		return
	end

	var_39_0:setVisible(var_39_3)

	if var_39_3 then
		if var_0_10 == "left" or var_0_10 == "right" then
			var_39_0:setSize("13 96")
			var_39_2:setMarginBottom((var_0_9 == "compact" or var_0_9 == "large") and -49 or -55)
		else
			var_39_0:setSize("96 13")
			var_39_2:setMarginLeft((var_0_9 == "compact" or var_0_9 == "large") and -5 or -5)

			if var_0_9 == "compact" or var_0_9 == "large" then
				var_39_1:setMarginLeft(6)
			end
		end
	else
		var_39_0:setSize("0 0")

		if var_0_10 == "left" or var_0_10 == "right" then
			var_39_2:setMarginBottom(0)
		else
			var_39_2:setMarginLeft((var_0_9 == "compact" or var_0_9 == "large") and -1 or 45)
			var_39_1:setMarginLeft((var_0_9 == "compact" or var_0_9 == "large") and -1 or 3)
		end
	end

	for iter_39_0 = 1, 5 do
		local var_39_4 = var_39_0:recursiveGetChildById("harmony" .. iter_39_0 - 1)

		if var_39_4 then
			var_39_4:setImageSource(iter_39_0 <= arg_39_1 and "/images/game/topbar/icon-combopoint-filled" or "/images/game/topbar/icon-combopoint-empty")
			var_39_4:setTooltip(tr("%d/5 Harmony\n\nHarmony is generated by specific abilities of your character.", math.min(5, arg_39_1)))
		end
	end
end

function onSerenityChange(arg_40_0, arg_40_1)
	local var_40_0 = var_0_6:recursiveGetChildById("serenity")

	if var_40_0 then
		var_40_0:setImageSource(arg_40_1 and "/images/game/topbar/icon-serene-on" or "/images/game/topbar/icon-serene-off")
		var_40_0:setTooltip(arg_40_1 and tr("Your are serene.\n\nYou are serene if no more than 5 monsters or characters are directly beside you.\nYou are serene if no party members are in sight.") or tr("Your are not serene.\n\nYou are serene if no more than 5 monsters or characters are directly beside you.\nYou are serene if no party members are in sight."))
	end
end

function onUpdateProficiencyWidget(arg_41_0)
	if not var_0_6 then
		return
	end

	local var_41_0 = var_0_6:recursiveGetChildById("stats")
	local var_41_1 = var_0_6:recursiveGetChildById("proficiencyPanel")
	local var_41_2 = var_0_6:recursiveGetChildById("proficiencyButton")

	if not var_41_1 or not var_41_2 then
		return
	end

	if var_0_9 == "parallel" or var_0_9 == "default" then
		if arg_41_0 then
			var_41_0:setMarginRight(45)
			var_41_1:setSize(tosize("0 13"))
			var_41_2:setMarginRight(-4)
		else
			var_41_0:setMarginRight(-14)
			var_41_1:setSize(tosize("103 13"))
			var_41_1:setMarginRight(8)
			var_41_2:setMarginRight(3)
		end
	end
end

function switchCurrentLayout()
	if table.empty(var_0_12) then
		return
	end

	onUpdateProficiencyData(var_0_12.itemCache, var_0_12.hasUnnusedPerk, var_0_12.thingType)
end

function onUpdateProficiencyData(arg_43_0, arg_43_1, arg_43_2)
	if not var_0_6 then
		return
	end

	local var_43_0 = var_0_6:recursiveGetChildById("highlightProficiencyButton")
	local var_43_1 = var_0_6:recursiveGetChildById("starProgress")
	local var_43_2 = var_0_6:recursiveGetChildById("proficiencyLabel")
	local var_43_3 = var_0_6:recursiveGetChildById("proficiencyIcon")
	local var_43_4 = modules.game_proficiency.ProficiencyData:getPerkLaneCount(arg_43_2:getProficiencyId()) + 2
	local var_43_5 = modules.game_proficiency.ProficiencyData:getCurrentLevelByExp(arg_43_2, arg_43_0.exp, true)
	local var_43_6 = modules.game_proficiency.ProficiencyData:getLevelPercent(arg_43_0.exp, math.min(var_43_4, var_43_5 + 1), arg_43_2)
	local var_43_7 = modules.game_proficiency.ProficiencyData:getMaxExperienceByLevel(math.min(var_43_4, var_43_5 + 1), arg_43_2)

	if var_43_1 then
		var_43_1:setPercent(var_43_6)
		var_43_1:setTooltip(string.format("Proficiency Progress: %s / %s", comma_value(arg_43_0.exp), comma_value(var_43_7)))
	end

	if var_43_2 then
		var_43_2:setText(var_43_6 .. "%")
	end

	if var_43_0 then
		var_43_0:setVisible(arg_43_1)
	end

	if var_43_3 then
		var_43_3:setOn(arg_43_1)
	end

	modules.game_sidebuttons.onProficiencyHighlight(arg_43_1)

	var_0_12 = {
		itemCache = arg_43_0,
		hasUnnusedPerk = arg_43_1,
		thingType = arg_43_2
	}
end
