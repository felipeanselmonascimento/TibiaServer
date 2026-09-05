Bosstiary = {}
Bosstiary.__index = Bosstiary
baseKillData = {}
baseRewardData = {}
CATEGORY_BANE = 1
CATEGORY_ARCHFOE = 2
CATEGORY_NEMESIS = 3

local var_0_0 = {}
local var_0_1 = 1
local var_0_2 = {}
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10 = {
	{
		name = "Bane",
		icon = "/game_cyclopedia/images/icons/icon-bosstiary-1"
	},
	{
		name = "Archfoe",
		icon = "/game_cyclopedia/images/icons/icon-bosstiary-2"
	},
	{
		name = "Nemesis",
		icon = "/game_cyclopedia/images/icons/icon-bosstiary-3"
	},
	{
		name = ""
	},
	{
		name = ""
	},
	{
		name = "No Kills"
	},
	{
		name = "Few Kills"
	},
	{
		name = "Prowess"
	},
	{
		name = "Expertise"
	},
	{
		name = "Mastery"
	}
}

BosstiaryReward = {
	[CATEGORY_BANE] = {
		mastery = 30,
		expertise = 15,
		prowess = 5
	},
	[CATEGORY_ARCHFOE] = {
		mastery = 60,
		expertise = 30,
		prowess = 10
	},
	[CATEGORY_NEMESIS] = {
		mastery = 60,
		expertise = 30,
		prowess = 10
	}
}
toolMessages = {
	"Bane\n\nFor unlocking a level, you will receive the following boss points:\nProwess: %s\nExpertise: %s\nMastery: %s",
	"Archfoe\n\nFor unlocking a level, you will receive the following boss points:\nProwess: %s\nExpertise: %s\nMastery: %s",
	"Nemesis\n\nFor unlocking a level, you will receive the following boss points:\nProwess: %s\nExpertise: %s\nMastery: %s"
}

function Bosstiary.reset()
	var_0_2 = {}
	var_0_0 = {}
	var_0_1 = 1
	var_0_9 = nil
end

function Bosstiary.onSideButtonRedirect(arg_2_0)
	if arg_2_0 ~= nil then
		var_0_3 = arg_2_0
	end

	Cyclopedia.open()
	onOptionChange(cyclopediaOptionsPanel:recursiveGetChildById("7"))
end

function Bosstiary.configureBossList(arg_3_0, arg_3_1)
	var_0_0 = {}

	local var_3_0 = g_things.getMonsterList()

	for iter_3_0, iter_3_1 in pairs(arg_3_0) do
		iter_3_1[5] = var_3_0[iter_3_1[1]]
	end

	table.sort(arg_3_0, function(arg_4_0, arg_4_1)
		local var_4_0 = arg_4_0[3]
		local var_4_1 = arg_4_1[3]

		if var_4_0 == 0 and var_4_1 > 0 then
			return false
		elseif var_4_0 > 0 and var_4_1 == 0 then
			return true
		elseif var_4_0 == 0 and var_4_1 == 0 then
			return false
		end

		return arg_4_0[5][1] < arg_4_1[5][1]
	end)

	local var_3_1 = 1
	local var_3_2 = 0

	for iter_3_2, iter_3_3 in pairs(arg_3_0) do
		local skip_3_0 = false
		local var_3_3 = iter_3_3[1]
		local var_3_4 = iter_3_3[2]
		local var_3_5 = iter_3_3[3]
		local var_3_6 = iter_3_3[4]
		local var_3_7 = iter_3_3[5]

		if not var_3_7 then
			-- block empty
		elseif arg_3_1 and #arg_3_1 > 0 and (not matchText(arg_3_1, var_3_7[1]) or var_3_5 == 0) then
			-- block empty
		else
			for iter_3_4, iter_3_5 in pairs(var_0_2) do
				if not iter_3_5 then
					if iter_3_4 == var_3_4 + 1 or iter_3_4 == 6 and var_3_5 == 0 then
						skip_3_0 = true break
					end

					local var_3_8 = baseKillData[var_3_4 + 1]

					if iter_3_4 == 7 and var_3_5 > 0 and var_3_5 < var_3_8.firstUnlock then
						skip_3_0 = true break
					end

					if iter_3_4 == 8 and var_3_5 > 0 and var_3_5 >= var_3_8.firstUnlock and var_3_5 < var_3_8.secondUnlock then
						skip_3_0 = true break
					end

					if iter_3_4 == 9 and var_3_5 > 0 and var_3_5 >= var_3_8.secondUnlock and var_3_5 < var_3_8.thirdUnlock or iter_3_4 == 10 and var_3_5 >= var_3_8.thirdUnlock then
						skip_3_0 = true break
					end
				end
			end

			if not skip_3_0 then
				if var_3_2 >= 8 then
					var_3_1 = var_3_1 + 1
					var_3_2 = 0
				end

				if var_0_0[var_3_1] == nil then
					var_0_0[var_3_1] = {}
				end

				var_3_2 = var_3_2 + 1

				table.insert(var_0_0[var_3_1], {
					bossID = var_3_3,
					category = var_3_4,
					kills = var_3_5,
					isTracked = var_3_6,
					outfit = var_3_7
				})
			end
		end

	end
end

function Bosstiary.requestData()
	g_game.openBosstiaryWindow()
end

function Bosstiary.onBosstiaryBaseData(arg_6_0, arg_6_1)
	for iter_6_0 = 1, #arg_6_0 do
		baseKillData[iter_6_0] = {
			firstUnlock = arg_6_0[iter_6_0][1],
			secondUnlock = arg_6_0[iter_6_0][2],
			thirdUnlock = arg_6_0[iter_6_0][3]
		}
	end

	for iter_6_1 = 1, #arg_6_1 do
		baseRewardData[iter_6_1] = {
			firstUnlock = arg_6_1[iter_6_1][1],
			secondUnlock = arg_6_1[iter_6_1][2],
			thirdUnlock = arg_6_1[iter_6_1][3]
		}
	end
end

function Bosstiary.onBosstiaryWindowData(arg_7_0)
	var_0_4 = g_ui.getRootWidget():recursiveGetChildById("bosstiaryMonsterPanel")
	var_0_5 = g_ui.getRootWidget():recursiveGetChildById("pageCount")
	var_0_6 = g_ui.getRootWidget():recursiveGetChildById("backListButton")
	var_0_7 = g_ui.getRootWidget():recursiveGetChildById("nextListButton")
	var_0_8 = g_ui.getRootWidget():recursiveGetChildById("searchBosstiary")

	if var_0_9 then
		var_0_9 = arg_7_0

		return
	end

	var_0_9 = arg_7_0
	var_0_2 = {}

	Bosstiary.initSortFields()

	if var_0_3 ~= nil then
		Bosstiary.onSearch(var_0_3)

		var_0_3 = nil
	else
		Bosstiary.configureBossList(var_0_9)
		Bosstiary.showCreatures()
	end

	cyclopediaWindow.optionsPanel:focus()

	if VisibleCyclopediaPanel then
		VisibleCyclopediaPanel:focus()
	end

	if var_0_8 then
		var_0_8:focus()
	end
end

function Bosstiary.showBosstiaryPage(arg_8_0)
	var_0_1 = arg_8_0 > 0 and var_0_1 + 1 or var_0_1 - 1

	Bosstiary.configureBossList(var_0_9)
	Bosstiary.showCreatures()
end

function Bosstiary.initSortFields()
	local var_9_0 = g_ui.getRootWidget():recursiveGetChildById("infoCheckBox")

	if not var_9_0 then
		return
	end

	var_9_0:destroyChildren()

	for iter_9_0, iter_9_1 in ipairs(var_0_10) do
		local var_9_1 = g_ui.createWidget("MarkCheckPanel", var_9_0)

		var_9_1:setId(iter_9_0)
		var_9_1.checkMarks:setText(iter_9_1.name)
		var_9_1.checkMarks:setTextOffset("15 -2")
		var_9_1.checkMarks:setChangeCursorImage(false)
		var_9_1.checkMarks:setChecked(true)

		var_9_1.checkMarks.onCheckChange = Bosstiary.onBosstiryFilterCheck

		var_9_1.checkMarks:setActionId(iter_9_0)

		if #iter_9_1.name == 0 then
			var_9_1.checkMarks:enable(false)
			var_9_1.checkMarks:setImageSource("")
		end

		if iter_9_1.icon then
			var_9_1.checkMarks:setIcon(iter_9_1.icon)
			var_9_1.checkMarks:setTextOffset("29 -2")
			var_9_1.checkMarks:setIconOffset(iter_9_0 == 1 and "-10 0" or "-22 0")
		end
	end
end

function Bosstiary.showCreatures()
	if not var_0_4 then
		return true
	end

	var_0_4:destroyChildren()
	var_0_5:setText(var_0_1 .. " / " .. #var_0_0)

	if not var_0_0 or #var_0_0 == 1 or #var_0_0 == 0 then
		var_0_7:setEnabled(false)
		var_0_6:setEnabled(false)
		var_0_5:setText("1 / 1")

		if not var_0_0 or #var_0_0 == 0 then
			return
		end
	end

	var_0_6:setEnabled(false)
	var_0_7:setEnabled(false)

	if var_0_1 == 1 and #var_0_0 > 1 then
		var_0_6:setEnabled(false)
		var_0_7:setEnabled(true)
	elseif var_0_1 > 1 and var_0_1 < #var_0_0 then
		var_0_6:setEnabled(true)
		var_0_7:setEnabled(true)
	elseif var_0_1 == #var_0_0 then
		if #var_0_0 > 1 then
			var_0_6:setEnabled(true)
		end

		var_0_7:setEnabled(false)
	end

	for iter_10_0, iter_10_1 in pairs(var_0_0[var_0_1]) do
		local var_10_0 = g_ui.createWidget("CyclopediaBosstiaryWindow", var_0_4)
		local var_10_1 = iter_10_1.kills > 0

		if iter_10_1.outfit then
			local var_10_2 = var_10_1 and string.capitalize(iter_10_1.outfit[1]) or "?"

			var_10_0:setText(short_text(var_10_2, 17))

			if #var_10_2 > 17 then
				var_10_0.monster.outfit:setTooltip(var_10_2)
			end

			if var_10_1 then
				var_10_0.trackBosstiary:enable()
			else
				var_10_0.trackBosstiary:disable()
			end

			local var_10_3 = iter_10_1.outfit[2] > 0
			local var_10_4 = iter_10_1.outfit[3] > 0
			local var_10_5 = var_10_1 and (var_10_3 or var_10_4) and "" or "outfit_black"

			var_10_0.monster.outfit:setOutfit({
				type = iter_10_1.outfit[2],
				auxType = iter_10_1.outfit[3],
				head = iter_10_1.outfit[4],
				body = iter_10_1.outfit[5],
				legs = iter_10_1.outfit[6],
				feet = iter_10_1.outfit[7],
				addons = iter_10_1.outfit[8]
			})
			-- o campo shader da tabela nao chega ao draw (cast le "shaders" e a
			-- ponte de aura sobrescreve); o setShader do WIDGET e o caminho real
			var_10_0.monster.outfit:setShader(var_10_5)
			var_10_0.monster.outfit:setRaceID(iter_10_1.bossID)
			var_10_0:setId(iter_10_1.bossID)
		end

		local var_10_6 = baseKillData[iter_10_1.category + 1]

		var_10_0.progressFirst.first:setPercent(0)
		var_10_0.progressSecond.second:setPercent(0)
		var_10_0.progressThird.third:setPercent(0)
		var_10_0.progressFirst.first:setTooltip(iter_10_1.kills .. " / " .. var_10_6.firstUnlock)
		var_10_0.progressSecond.second:setTooltip(iter_10_1.kills .. " / " .. var_10_6.secondUnlock)
		var_10_0.progressThird.third:setTooltip(iter_10_1.kills .. " / " .. var_10_6.thirdUnlock)

		if iter_10_1.isTracked == 1 then
			var_10_0.trackBosstiary:setChecked(true)
		end

		var_10_0.trackBosstiary.onCheckChange = Bosstiary.checkBosstiaryTrack

		local var_10_7 = iter_10_1.kills
		local var_10_8 = math.min(var_10_7 * 100 / var_10_6.firstUnlock, 100)

		var_10_0.progressFirst.first:setPercent(var_10_8)

		if var_10_7 >= var_10_6.firstUnlock then
			var_10_0.starFisrt:setImageSource("/game_cyclopedia/images/icons/star/enable1")

			local var_10_9 = math.min((var_10_7 - var_10_6.firstUnlock) * 100 / (var_10_6.secondUnlock - var_10_6.firstUnlock), 100)

			var_10_0.progressSecond.second:setPercent(var_10_9)
		end

		if var_10_7 >= var_10_6.secondUnlock then
			var_10_0.starSecond:setImageSource("/game_cyclopedia/images/icons/star/enable2")

			local var_10_10 = math.min((var_10_7 - var_10_6.secondUnlock) * 100 / (var_10_6.thirdUnlock - var_10_6.secondUnlock), 100)

			var_10_0.progressThird.third:setPercent(var_10_10)
		end

		if var_10_7 >= var_10_6.thirdUnlock then
			var_10_0.progressFirst.first:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
			var_10_0.progressSecond.second:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
			var_10_0.progressThird.third:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
			var_10_0.starThird:setImageSource("/game_cyclopedia/images/icons/star/enable3")
		end

		local var_10_11 = iter_10_1.category + 1

		var_10_0.monster.outfit:setAnimate(true)
		var_10_0.monster.outfit:setStaticWalking(1000)
		var_10_0.progressSecond.second.killCounterLabel:setText(iter_10_1.kills)
		var_10_0.iconBosstiary:setImageSource("/game_cyclopedia/images/icons/icon-bosstiary-" .. iter_10_1.category + 1)
		var_10_0.iconBosstiary:setTooltip(tr(toolMessages[var_10_11], BosstiaryReward[var_10_11].prowess, BosstiaryReward[var_10_11].expertise, BosstiaryReward[var_10_11].mastery))
	end
end

function Bosstiary.clearSearch(arg_11_0)
	if arg_11_0 and #var_0_8:getText() == 0 then
		return
	end

	var_0_8:setText("")

	var_0_1 = 1
	var_0_0 = {}

	Bosstiary.configureBossList(var_0_9)
	Bosstiary.showCreatures()
end

function Bosstiary.onSearchChange(arg_12_0)
	if #arg_12_0:getText() == 0 then
		Bosstiary.clearSearch(false)

		return
	end

	var_0_1 = 1
	var_0_0 = {}

	Bosstiary.configureBossList(var_0_9, arg_12_0:getText())
	Bosstiary.showCreatures()
end

function Bosstiary.onSearch(arg_13_0)
	var_0_8 = g_ui.getRootWidget():recursiveGetChildById("searchBosstiary")

	if #arg_13_0 == 0 then
		Bosstiary.clearSearch(false)

		return
	end

	if var_0_8 then
		var_0_8:setText(arg_13_0)
	end

	var_0_1 = 1
	var_0_0 = {}

	Bosstiary.configureBossList(var_0_9, arg_13_0)
	Bosstiary.showCreatures()
end

function Bosstiary.onBosstiryFilterCheck(arg_14_0, arg_14_1)
	var_0_2[arg_14_0:getActionId()] = arg_14_1
	var_0_1 = 1
	var_0_0 = {}

	Bosstiary.configureBossList(var_0_9)
	Bosstiary.showCreatures()
end

function Bosstiary.checkBosstiaryTrack(arg_15_0, arg_15_1, arg_15_2)
	if arg_15_2 == nil then
		g_game.sendMonsterTracker(arg_15_0:getParent().monster.outfit:getRaceID(), arg_15_0:isChecked())
	else
		g_game.sendMonsterTracker(arg_15_2, arg_15_1)
	end
end
