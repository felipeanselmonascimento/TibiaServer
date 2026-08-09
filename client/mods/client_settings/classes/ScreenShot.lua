if not ScreenShot then
	ScreenShot = {}
	ScreenShot.__index = ScreenShot
end

ScreenShot.ScreenshotType = {
	VALUABLE_LOOT = -99,
	GIFT_OF_LIFE_TRIGGERED = 16,
	LOW_HEALTH = 15,
	HIGHEST_HEALING_DONE = 14,
	HIGHEST_DAMAGE_DEALT = 13,
	SKILL_UP = 12,
	TREASURE_FOUND = 11,
	PLAYER_ATTACKING = 10,
	PLAYER_KILL = 9,
	PLAYER_KILL_ASSIST = 8,
	LEVEL_UP = 7,
	DEATH_PVP = 6,
	DEATH_PVE = 5,
	BOSS_DEFEATED = 4,
	BESTIARY_ENTRY_UNLOCKED = 3,
	BESTIARY_ENTRY_COMPLETED = 2,
	ACHIEVEMENT = 1,
	NONE = 0
}
ScreenShot.AutoScreenshotEvents = {
	[ScreenShot.ScreenshotType.LEVEL_UP] = {
		settingKey = "screenshotLevelUp",
		label = "Level Up"
	},
	[ScreenShot.ScreenshotType.SKILL_UP] = {
		settingKey = "screenshotSkillUp",
		label = "Skill Up"
	},
	[ScreenShot.ScreenshotType.ACHIEVEMENT] = {
		settingKey = "screenshotAchievement",
		label = "Achievement"
	},
	[ScreenShot.ScreenshotType.BESTIARY_ENTRY_UNLOCKED] = {
		settingKey = "screenshotBestiaryUnlocked",
		label = "Bestiary Entry Unlocked"
	},
	[ScreenShot.ScreenshotType.BESTIARY_ENTRY_COMPLETED] = {
		settingKey = "screenshotBestiaryComplete",
		label = "Bestiary Entry Completed"
	},
	[ScreenShot.ScreenshotType.TREASURE_FOUND] = {
		settingKey = "screenshotTreasure",
		label = "Treasure Found"
	},
	[ScreenShot.ScreenshotType.VALUABLE_LOOT] = {
		settingKey = "screenshotValuableLoot",
		label = "Valuable Loot"
	},
	[ScreenShot.ScreenshotType.BOSS_DEFEATED] = {
		settingKey = "screenshotBossDefeated",
		label = "Boss Defeated"
	},
	[ScreenShot.ScreenshotType.DEATH_PVE] = {
		settingKey = "screenshotDeathPve",
		label = "Death PvE"
	},
	[ScreenShot.ScreenshotType.DEATH_PVP] = {
		settingKey = "screenshotDeathPvp",
		label = "Death PvP"
	},
	[ScreenShot.ScreenshotType.PLAYER_KILL] = {
		settingKey = "screenshotPlayerKill",
		label = "Player Kill"
	},
	[ScreenShot.ScreenshotType.PLAYER_KILL_ASSIST] = {
		settingKey = "screenshotPlayerKillAssist",
		label = "Player Kill Assist"
	},
	[ScreenShot.ScreenshotType.PLAYER_ATTACKING] = {
		settingKey = "screenshotPlayerAttacking",
		label = "Player Attacking"
	},
	[ScreenShot.ScreenshotType.HIGHEST_DAMAGE_DEALT] = {
		settingKey = "screenshotHighestDamage",
		label = "Highest Damage Dealt"
	},
	[ScreenShot.ScreenshotType.HIGHEST_HEALING_DONE] = {
		settingKey = "screenshotHighestHealing",
		label = "Highest Healing Done"
	},
	[ScreenShot.ScreenshotType.LOW_HEALTH] = {
		settingKey = "screenshotLowHealth",
		label = "Low Health"
	},
	[ScreenShot.ScreenshotType.GIFT_OF_LIFE_TRIGGERED] = {
		settingKey = "screenshotGiftOfLife",
		label = "Gift of Life Triggered"
	}
}

local var_0_0 = "screenshots"
local var_0_1

if not g_resources.directoryExists(var_0_0) then
	g_resources.makeDir(var_0_0)
end

local function var_0_2(arg_1_0)
	local var_1_0 = var_0_0 .. "/" .. arg_1_0 .. ".png"
	local var_1_1 = 0

	while g_resources.fileExists(var_1_0) do
		var_1_0 = var_0_0 .. "/" .. arg_1_0 .. "_" .. var_1_1 .. ".png"
		var_1_1 = var_1_1 + 1
	end

	return var_1_0
end

local function var_0_3(arg_2_0, arg_2_1)
	local var_2_0 = g_resources.getRealDir() .. "/" .. arg_2_0
	local var_2_1 = string.gsub(var_2_0, "\\", "/")
	local var_2_2 = string.format("Screenshot for event %s has been saved to location '%s'.", arg_2_1 or "Hotkey", var_2_1)

	if modules.game_console then
		modules.game_console.addText(var_2_2, MessageModes.ChannelManagement, "Server Log")
	end

	return var_2_2
end

function takeScreenshot(arg_3_0)
	if not g_game.isOnline() then
		return
	end

	local var_3_0 = g_game.getLocalPlayer()
	local var_3_1 = string.format("%s_%d_%s", var_3_0:getName() or "player", var_3_0:getLevel() or 1, os.date("%Y-%m-%d_%H-%M-%S"))

	if not arg_3_0 and getOption("gameWindowScreen") then
		arg_3_0 = true
	end

	if var_0_1 then
		removeEvent(var_0_1)
	end

	local var_3_2 = var_0_2(var_3_1)

	var_0_1 = scheduleEvent(function()
		(arg_3_0 and g_app.doMapScreenshot or g_app.doScreenshot)(var_3_2)
		var_0_3(var_3_2, "Hotkey")
	end, 50)
end

function ScreenShot.onScreenShot(arg_5_0, arg_5_1)
	if not getOption("autoScreenshot") or not g_game.isOnline() then
		return
	end

	local var_5_0 = g_game.getLocalPlayer()
	local var_5_1 = string.format("%s_%d_%s", var_5_0:getName() or "player", var_5_0:getLevel() or 1, os.date("%Y-%m-%d_%H-%M-%S"))
	local var_5_2 = ScreenShot.AutoScreenshotEvents[arg_5_1]

	if not var_5_2 or not getOption(var_5_2.settingKey) then
		return
	end

	if var_0_1 then
		removeEvent(var_0_1)
	end

	local var_5_3 = var_0_2(var_5_1)

	var_0_1 = scheduleEvent(function()
		if getOption("gameWindowScreen") then
			g_app.doMapScreenshot(var_5_3)
		else
			g_app.doScreenshot(var_5_3)
		end

		local var_6_0 = var_0_3(var_5_3, var_5_2.label)

		if modules.game_textmessage and modules.game_textmessage.messagesPanel then
			modules.game_textmessage.displayStatusMessage(var_6_0)
		end
	end, 50)
end

function openScreenshotFolder()
	g_platform.openDir(g_resources.getWriteDir() .. "\\" .. var_0_0)
end
