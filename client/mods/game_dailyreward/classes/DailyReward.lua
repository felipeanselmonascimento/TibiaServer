DailyReward = {}
DailyReward.__index = DailyReward
DailyReward.freeRewards = {}
DailyReward.premiumRewards = {}
DailyReward.descriptions = {}

local var_0_0 = "Rewards for Free Account: %s"
local var_0_1 = "Rewards for Premium Account: %s"
local var_0_2 = "\nPick %d item from the list. Among \nother items it contains: %s"
local var_0_3 = "<li>%dx Prey Wildcard</li>"
local var_0_4 = "<li>%d minutes 50%% XP Boost</li>"

local function var_0_5(arg_1_0)
	local var_1_0 = ""

	if arg_1_0.type == 1 then
		local var_1_1 = ""

		for iter_1_0, iter_1_1 in pairs(arg_1_0.items) do
			if var_1_1 == "" then
				var_1_1 = "\n" .. iter_1_1.name
			elseif iter_1_0 < 3 then
				var_1_1 = var_1_1 .. ", " .. (iter_1_0 % 2 == 0 and "\n" or "") .. iter_1_1.name
			else
				var_1_1 = var_1_1 .. "..."

				break
			end
		end

		return string.format(var_0_2, arg_1_0.amount, var_1_1)
	elseif arg_1_0.preyCount > 0 then
		return string.format(var_0_3, arg_1_0.preyCount)
	elseif arg_1_0.xpboost > 0 then
		return string.format(var_0_4, arg_1_0.xpboost)
	end

	return var_1_0
end

function DailyReward.onDailyReward(arg_2_0, arg_2_1, arg_2_2, arg_2_3)
	DailyReward.freeRewards = arg_2_1
	DailyReward.premiumRewards = arg_2_2
	DailyReward.descriptions = arg_2_3

	DailyReward:configureRewardDescriptions()
end

function DailyReward.configureRewardDescriptions(arg_3_0)
	for iter_3_0 = 0, 6 do
		local var_3_0 = dailyRewardWindow.miniWindowDailyReward.dailyReward:recursiveGetChildById("dailyButton_" .. iter_3_0)

		if var_3_0 then
			var_3_0.freeRewards = DailyReward.freeRewards[iter_3_0 + 1]
			var_3_0.premiumRewards = DailyReward.premiumRewards[iter_3_0 + 1]

			if var_3_0.freeRewards.type == 1 then
				var_3_0:setIcon("/images/dailyreward/icon-reward-pickitems")
			elseif var_3_0.freeRewards.preyCount > 0 then
				var_3_0:setIcon("/images/dailyreward/icon-reward-fixeditems")
			elseif var_3_0.freeRewards.xpboost > 0 then
				var_3_0:setIcon("/images/dailyreward/icon-reward-xpboost")
			end

			function var_3_0.onHoverChange(arg_4_0, arg_4_1)
				dailyRewardWindow.Description.tooltipTodo:setText("")
				dailyRewardWindow.Description.freeDesc.freeDescLabel:setText("")
				dailyRewardWindow.Description.freeDesc.freeDescLabel:setFormatedText("")
				dailyRewardWindow.Description.premDesc.premiumDescLabel:setText("")
				dailyRewardWindow.Description.premDesc.premiumDescLabel:setFormatedText("")

				if arg_4_1 then
					dailyRewardWindow.Description.freeDesc.freeDescLabel:setFormatedText(string.format(var_0_0, var_0_5(arg_4_0.freeRewards)))
					dailyRewardWindow.Description.premDesc.premiumDescLabel:setFormatedText(string.format(var_0_1, var_0_5(arg_4_0.premiumRewards)))
				end
			end
		end
	end

	for iter_3_1 = 0, 5 do
		local var_3_1 = dailyRewardWindow.miniWindowBonuses.preyBonus:recursiveGetChildById("bonusStreak_" .. iter_3_1)

		if var_3_1 then
			var_3_1.textTooltip = DailyReward.descriptions[iter_3_1 + 1]

			function var_3_1.onHoverChange(arg_5_0, arg_5_1)
				dailyRewardWindow.Description.tooltipTodo:setText("")
				dailyRewardWindow.Description.freeDesc.freeDescLabel:setText("")
				dailyRewardWindow.Description.premDesc.premiumDescLabel:setText("")
				dailyRewardWindow.Description.premDesc.premiumDescLabel:setFormatedText("")

				if arg_5_1 then
					dailyRewardWindow.Description.tooltipTodo:setText(arg_5_0.textTooltip)
				end
			end
		end
	end
end

function DailyReward.onOpenRewardWall(arg_6_0, arg_6_1, arg_6_2, arg_6_3, arg_6_4, arg_6_5, arg_6_6, arg_6_7)
	return
end
