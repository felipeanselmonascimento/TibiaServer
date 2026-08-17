BosstiarySlot = {}
BosstiarySlot.__index = BosstiarySlot
slotPanel = nil
bossPointsText = nil

local var_0_0 = 0
local var_0_1 = 0
local var_0_2 = 0
local var_0_3 = 0
local var_0_4 = {}
local var_0_5 = {}
local var_0_6 = {}

function BosstiarySlot.onSideButtonRedirect()
	Cyclopedia.open()
	onOptionChange(cyclopediaOptionsPanel:recursiveGetChildById("8"))
end

function BosstiarySlot.requestData()
	var_0_4[1] = ""
	var_0_4[2] = ""

	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.openBosstiarySlots()
end

function BosstiarySlot.onBosstiarySlotsData(arg_3_0, arg_3_1, arg_3_2, arg_3_3, arg_3_4, arg_3_5)
	var_0_0 = arg_3_0
	var_0_1 = arg_3_1
	var_0_2 = arg_3_2
	var_0_3 = arg_3_3
	var_0_5 = arg_3_4
	var_0_6 = arg_3_5
	slotPanel = VisibleCyclopediaPanel

	BosstiarySlot.configureWindow()
end

function BosstiarySlot.configureWindow()
	if not slotPanel or not slotPanel.informationProgress then
		return
	end

	slotPanel.informationProgress.bossPointsProgress.bossPointsText:setText(tr("%s/%s", var_0_0, var_0_1))
	slotPanel.informationProgress.bossPointsProgress:setPercent(var_0_0 * 100 / var_0_1)
	slotPanel.informationProgress.inforText:setText("Equipment Loot Bonus: " .. var_0_2 .. "% Next: " .. var_0_3 .. "%")

	if var_0_2 > 100 and var_0_3 > 100 then
		slotPanel.informationProgress.bossPointsBg:setWidth(262)
		slotPanel.informationProgress.bossPointsProgress:setWidth(260)
	else
		slotPanel.informationProgress.bossPointsBg:setWidth(278)
		slotPanel.informationProgress.bossPointsProgress:setWidth(276)
	end

	BosstiarySlot.showFirstSlot(var_0_5[1], var_0_4[1])
	BosstiarySlot.showSecondSlot(var_0_5[2], var_0_4[2])
	BosstiarySlot.showBoostedSlot(var_0_5[3])
end

function BosstiarySlot.showFirstSlot(arg_5_0, arg_5_1)
	slotPanel.slot1.selectedBossPanel:setVisible(false)
	slotPanel.slot1.selectBoss:setVisible(false)
	slotPanel.slot1.slot1Text:setVisible(false)

	local var_5_0 = arg_5_0.state
	local var_5_1 = g_things.getMonsterList()
	local var_5_2 = slotPanel.slot1.selectedBossPanel.panel1.bossSlotMonsterPanel

	if var_5_0 == 1 then
		if arg_5_0.raceID == 0 then
			slotPanel.slot1:setText("Slot 1: Select Boss")
			slotPanel.slot1.selectedBossPanel:setVisible(true)

			slotPanel.slot1.selectedBossPanel:recursiveGetChildById("selectBossButton").onClick = function()
				BosstiarySlot.onSelectBoss(var_5_2)
			end

			var_5_2:destroyChildren()

			for iter_5_0, iter_5_1 in pairs(var_0_6) do
				local var_5_3 = var_5_1[iter_5_0]

				if not var_5_3 then
					-- block empty
				else
					local var_5_4 = string.capitalize(var_5_3[1])

					if arg_5_1 and #arg_5_1 > 0 and not matchText(arg_5_1, var_5_4) then
						-- block empty
					else
						local var_5_5 = iter_5_1 + 1
						local var_5_6 = g_ui.createWidget("BossBox", var_5_2)

						var_5_6:setText(short_text(var_5_4, 8))
						var_5_6.bossOutfit:setOutfit({
							type = var_5_3[2],
							auxType = var_5_3[3],
							head = var_5_3[4],
							body = var_5_3[5],
							legs = var_5_3[6],
							feet = var_5_3[7],
							addons = var_5_3[8]
						})
						var_5_6.bossOutfit:setRaceID(iter_5_0)
						var_5_6.bossOutfit:setActionId(1)
						var_5_6.bossIcon:setImageSource("/game_cyclopedia/images/icons/icon-bosstiary-" .. var_5_5)
						var_5_6.bossIcon:setTooltip(tr(toolMessages[var_5_5], BosstiaryReward[var_5_5].prowess, BosstiaryReward[var_5_5].expertise, BosstiaryReward[var_5_5].mastery))
						slotPanel.slot1.selectedBossPanel.searchText:setActionId(1)
					end
				end
			end
		else
			slotPanel.slot1.selectBoss:setVisible(true)

			local var_5_7 = var_5_1[arg_5_0.raceID]
			local var_5_8 = string.capitalize(var_5_7[1])
			local var_5_9 = baseKillData[arg_5_0.category + 1]

			slotPanel.slot1:setText(tr("Slot 1: %s", short_text(var_5_8, 20)))
			slotPanel.slot1.selectBoss.outfit:setOutfit({
				type = var_5_7[2],
				auxType = var_5_7[3],
				head = var_5_7[4],
				body = var_5_7[5],
				legs = var_5_7[6],
				feet = var_5_7[7],
				addons = var_5_7[8]
			})
			slotPanel.slot1.selectBoss.progressSecond.second.counter:setText(arg_5_0.kills)
			slotPanel.slot1.selectBoss.progressFirst.first:setTooltip(tr("%s / %s", arg_5_0.kills, var_5_9.firstUnlock))
			slotPanel.slot1.selectBoss.progressSecond.second:setTooltip(tr("%s / %s", arg_5_0.kills, var_5_9.secondUnlock))
			slotPanel.slot1.selectBoss.progressThird.third:setTooltip(tr("%s / %s", arg_5_0.kills, var_5_9.thirdUnlock))
			slotPanel.slot1.selectBoss.progressFirst.first:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
			slotPanel.slot1.selectBoss.progressSecond.second:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
			slotPanel.slot1.selectBoss.progressThird.third:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
			slotPanel.slot1.selectBoss.progressFirst.first:setPercent(0)
			slotPanel.slot1.selectBoss.progressSecond.second:setPercent(0)
			slotPanel.slot1.selectBoss.progressThird.third:setPercent(0)
			slotPanel.slot1.selectBoss.starFisrt:setImageSource("/game_cyclopedia/images/icons/star/inative1")
			slotPanel.slot1.selectBoss.starSecond:setImageSource("/game_cyclopedia/images/icons/star/inative2")
			slotPanel.slot1.selectBoss.starThird:setImageSource("/game_cyclopedia/images/icons/star/inative3")

			local var_5_10 = arg_5_0.kills * 100 / var_5_9.firstUnlock

			slotPanel.slot1.selectBoss.progressFirst.first:setPercent(var_5_10)

			if var_5_10 >= 100 then
				slotPanel.slot1.selectBoss.starFisrt:setImageSource("/game_cyclopedia/images/icons/star/enable1")

				local var_5_11 = arg_5_0.kills * 100 / var_5_9.secondUnlock

				slotPanel.slot1.selectBoss.progressSecond.second:setPercent(var_5_11)

				if var_5_11 >= 100 then
					slotPanel.slot1.selectBoss.starSecond:setImageSource("/game_cyclopedia/images/icons/star/enable2")

					local var_5_12 = arg_5_0.kills * 100 / var_5_9.thirdUnlock

					slotPanel.slot1.selectBoss.progressThird.third:setPercent(var_5_12)

					if var_5_12 >= 100 then
						slotPanel.slot1.selectBoss.progressFirst.first:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
						slotPanel.slot1.selectBoss.progressSecond.second:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
						slotPanel.slot1.selectBoss.progressThird.third:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
						slotPanel.slot1.selectBoss.starThird:setImageSource("/game_cyclopedia/images/icons/star/enable3")
					end
				end
			end

			local var_5_13 = arg_5_0.removeGold

			if arg_5_0.isBoosted == 1 then
				var_5_13 = 0
			end

			local var_5_14 = arg_5_0.category + 1

			slotPanel.slot1.selectBoss.selectedBonusText:setText("Equipment loot bonus: " .. tostring(arg_5_0.bonusLoot) .. "%")
			slotPanel.slot1.selectBoss.gold.text:setText(comma_value(var_5_13))
			slotPanel.slot1.selectBoss.iconBosstiary:setImageSource("/game_cyclopedia/images/icons/icon-bosstiary-" .. var_5_14)
			slotPanel.slot1.selectBoss.iconBosstiary:setTooltip(tr(toolMessages[var_5_14], BosstiaryReward[var_5_14].prowess, BosstiaryReward[var_5_14].expertise, BosstiaryReward[var_5_14].mastery))
			slotPanel.slot1.selectBoss.removeButton:setTooltip(tr("It will cost you %s gold to remove the currently selected boss from this slot.", comma_value(var_5_13)))
			slotPanel.slot1.selectBoss.removeButton:setActionId(1)

			local var_5_15 = g_game.getLocalPlayer()

			if var_5_13 > var_5_15:getResourceValue(ResourceBank) + var_5_15:getResourceValue(ResourceInventary) then
				slotPanel.slot1.selectBoss.removeButton:disable()
				slotPanel.slot1.selectBoss.gold.text:setColor("#d33c3c")
			else
				slotPanel.slot1.selectBoss.removeButton:enable()
				slotPanel.slot1.selectBoss.gold.text:setColor("#c0c0c0")
			end
		end
	else
		slotPanel.slot1.slot1Text:setVisible(true)
	end
end

function BosstiarySlot.showSecondSlot(arg_7_0, arg_7_1)
	slotPanel.slot2.selectedBossPanel:setVisible(false)
	slotPanel.slot2.selectBoss:setVisible(false)
	slotPanel.slot2.slot1Text:setVisible(false)

	local var_7_0 = arg_7_0.state
	local var_7_1 = g_things.getMonsterList()
	local var_7_2 = slotPanel.slot2.selectedBossPanel.panel1.bossSlotMonsterPanel

	if var_7_0 == 1 then
		if arg_7_0.raceID == 0 then
			slotPanel.slot2:setText("Slot 2: Select Boss")
			slotPanel.slot2.selectedBossPanel:setVisible(true)

			slotPanel.slot2.selectedBossPanel:recursiveGetChildById("selectBossButton").onClick = function()
				BosstiarySlot.onSelectBoss(var_7_2)
			end

			var_7_2:destroyChildren()

			for iter_7_0, iter_7_1 in pairs(var_0_6) do
				local var_7_3 = var_7_1[iter_7_0]

				if not var_7_3 then
					-- block empty
				else
					local var_7_4 = string.capitalize(var_7_3[1])

					if arg_7_1 and #arg_7_1 > 0 and not matchText(arg_7_1, var_7_4) then
						-- block empty
					else
						local var_7_5 = iter_7_1 + 1
						local var_7_6 = g_ui.createWidget("BossBox", var_7_2)

						var_7_6:setText(short_text(var_7_4, 8))
						var_7_6.bossOutfit:setOutfit({
							type = var_7_3[2],
							auxType = var_7_3[3],
							head = var_7_3[4],
							body = var_7_3[5],
							legs = var_7_3[6],
							feet = var_7_3[7],
							addons = var_7_3[8]
						})
						var_7_6.bossOutfit:setRaceID(iter_7_0)
						var_7_6.bossOutfit:setActionId(2)
						var_7_6.bossIcon:setImageSource("/game_cyclopedia/images/icons/icon-bosstiary-" .. var_7_5)
						var_7_6.bossIcon:setTooltip(tr(toolMessages[var_7_5], BosstiaryReward[var_7_5].prowess, BosstiaryReward[var_7_5].expertise, BosstiaryReward[var_7_5].mastery))
						slotPanel.slot2.selectedBossPanel.searchText:setActionId(2)
					end
				end
			end
		else
			slotPanel.slot2.selectBoss:setVisible(true)

			local var_7_7 = var_7_1[arg_7_0.raceID]
			local var_7_8 = string.capitalize(var_7_7[1])
			local var_7_9 = baseKillData[arg_7_0.category + 1]

			slotPanel.slot2:setText(tr("Slot 2: %s", short_text(var_7_8, 20)))
			slotPanel.slot2.selectBoss.outfit:setOutfit({
				type = var_7_7[2],
				auxType = var_7_7[3],
				head = var_7_7[4],
				body = var_7_7[5],
				legs = var_7_7[6],
				feet = var_7_7[7],
				addons = var_7_7[8]
			})
			slotPanel.slot2.selectBoss.progressSecond.second.counter:setText(arg_7_0.kills)
			slotPanel.slot2.selectBoss.progressFirst.first:setTooltip(tr("%s / %s", arg_7_0.kills, var_7_9.firstUnlock))
			slotPanel.slot2.selectBoss.progressSecond.second:setTooltip(tr("%s / %s", arg_7_0.kills, var_7_9.secondUnlock))
			slotPanel.slot2.selectBoss.progressThird.third:setTooltip(tr("%s / %s", arg_7_0.kills, var_7_9.thirdUnlock))
			slotPanel.slot2.selectBoss.progressFirst.first:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
			slotPanel.slot2.selectBoss.progressSecond.second:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
			slotPanel.slot2.selectBoss.progressThird.third:setImageSource("/game_cyclopedia/images/ui/mosnter-bar")
			slotPanel.slot2.selectBoss.progressFirst.first:setPercent(0)
			slotPanel.slot2.selectBoss.progressSecond.second:setPercent(0)
			slotPanel.slot2.selectBoss.progressThird.third:setPercent(0)
			slotPanel.slot2.selectBoss.starFisrt:setImageSource("/game_cyclopedia/images/icons/star/inative1")
			slotPanel.slot2.selectBoss.starSecond:setImageSource("/game_cyclopedia/images/icons/star/inative2")
			slotPanel.slot2.selectBoss.starThird:setImageSource("/game_cyclopedia/images/icons/star/inative3")

			local var_7_10 = arg_7_0.kills * 100 / var_7_9.firstUnlock

			slotPanel.slot2.selectBoss.progressFirst.first:setPercent(var_7_10)

			if var_7_10 >= 100 then
				slotPanel.slot2.selectBoss.starFisrt:setImageSource("/game_cyclopedia/images/icons/star/enable1")

				local var_7_11 = arg_7_0.kills * 100 / var_7_9.secondUnlock

				slotPanel.slot2.selectBoss.progressSecond.second:setPercent(var_7_11)

				if var_7_11 >= 100 then
					slotPanel.slot2.selectBoss.starSecond:setImageSource("/game_cyclopedia/images/icons/star/enable2")

					local var_7_12 = arg_7_0.kills * 100 / var_7_9.thirdUnlock

					slotPanel.slot2.selectBoss.progressThird.third:setPercent(var_7_12)

					if var_7_12 >= 100 then
						slotPanel.slot2.selectBoss.progressFirst.first:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
						slotPanel.slot2.selectBoss.progressSecond.second:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
						slotPanel.slot2.selectBoss.progressThird.third:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
						slotPanel.slot2.selectBoss.starThird:setImageSource("/game_cyclopedia/images/icons/star/enable3")
					end
				end
			end

			local var_7_13 = arg_7_0.removeGold

			if arg_7_0.isBoosted == 1 then
				var_7_13 = 0
			end

			local var_7_14 = arg_7_0.category + 1

			slotPanel.slot2.selectBoss.selectedBonusText:setText("Equipment loot bonus: " .. tostring(arg_7_0.bonusLoot) .. "%")
			slotPanel.slot2.selectBoss.gold.text:setText(comma_value(var_7_13))
			slotPanel.slot2.selectBoss.iconBosstiary:setImageSource("/game_cyclopedia/images/icons/icon-bosstiary-" .. var_7_14)
			slotPanel.slot2.selectBoss.iconBosstiary:setTooltip(tr(toolMessages[var_7_14], BosstiaryReward[var_7_14].prowess, BosstiaryReward[var_7_14].expertise, BosstiaryReward[var_7_14].mastery))
			slotPanel.slot2.selectBoss.removeButton:setTooltip(tr("It will cost you %s gold to remove the currently selected boss from this slot.", comma_value(var_7_13)))
			slotPanel.slot2.selectBoss.removeButton:setActionId(2)

			local var_7_15 = g_game.getLocalPlayer()

			if var_7_13 > var_7_15:getResourceValue(ResourceBank) + var_7_15:getResourceValue(ResourceInventary) then
				slotPanel.slot2.selectBoss.removeButton:disable()
				slotPanel.slot2.selectBoss.gold:setColor("#d33c3c")
			else
				slotPanel.slot2.selectBoss.removeButton:enable()
				slotPanel.slot2.selectBoss.gold:setColor("#c0c0c0")
			end
		end
	else
		slotPanel.slot2.slot1Text:setVisible(true)
	end
end

local function var_0_7(arg_9_0)
	local var_9_0 = 14
	local var_9_1 = "Boosted Boss: "

	if var_9_0 < string.len(arg_9_0) then
		var_9_1 = var_9_1 .. string.sub(arg_9_0, 1, var_9_0) .. "..."
	else
		var_9_1 = var_9_1 .. arg_9_0
	end

	slotPanel.slot3:setText(string.capitalize(var_9_1))
end

function BosstiarySlot.showBoostedSlot(arg_10_0)
	-- sem boosted boss no servidor (ou raca fora do staticdata) o slot 3 fica como
	-- esta' -- sem o guard a aba inteira morria no indice nil
	if not arg_10_0 or arg_10_0.raceID == 0 or not g_things.getMonsterList()[arg_10_0.raceID] then
		return
	end

	local var_10_0 = g_things.getMonsterList()[arg_10_0.raceID]
	local var_10_1 = baseKillData[arg_10_0.category + 1]

	var_0_7(var_10_0[1])
	slotPanel.slot3.planeBoss.outfit:setOutfit({
		type = var_10_0[2],
		auxType = var_10_0[3],
		head = var_10_0[4],
		body = var_10_0[5],
		legs = var_10_0[6],
		feet = var_10_0[7],
		addons = var_10_0[8]
	})
	slotPanel.slot3.planeBoss.outfit:setAnimate(true)
	slotPanel.slot3.first:setTooltip(arg_10_0.kills .. " / " .. var_10_1.firstUnlock)
	slotPanel.slot3.second:setTooltip(arg_10_0.kills .. " / " .. var_10_1.secondUnlock)
	slotPanel.slot3.third:setTooltip(arg_10_0.kills .. " / " .. var_10_1.thirdUnlock)

	local var_10_2 = arg_10_0.kills * 100 / var_10_1.firstUnlock

	slotPanel.slot3.first:setPercent(var_10_2)

	if var_10_2 >= 100 then
		slotPanel.slot3.starFisrt:setImageSource("/game_cyclopedia/images/icons/star/enable1")

		local var_10_3 = arg_10_0.kills * 100 / var_10_1.secondUnlock

		slotPanel.slot3.second:setPercent(var_10_3)

		if var_10_3 >= 100 then
			slotPanel.slot3.starSecond:setImageSource("/game_cyclopedia/images/icons/star/enable2")

			local var_10_4 = arg_10_0.kills * 100 / var_10_1.thirdUnlock

			slotPanel.slot3.third:setPercent(var_10_4)

			if var_10_4 >= 100 then
				slotPanel.slot3.first:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
				slotPanel.slot3.second:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
				slotPanel.slot3.third:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
				slotPanel.slot3.starThird:setImageSource("/game_cyclopedia/images/icons/star/enable3")
			end
		end
	end

	local var_10_5 = arg_10_0.category + 1

	slotPanel.slot3.second.counter:setText(arg_10_0.kills)
	slotPanel.slot3.iconBosstiary:setImageSource("/game_cyclopedia/images/icons/icon-bosstiary-" .. arg_10_0.category + 1)
	slotPanel.slotCenterText:setText("Equipment loot bonus: " .. arg_10_0.bonusLoot .. "%\n            Kill bonus: " .. arg_10_0.bonusKill .. "x")
	slotPanel.slot3.iconBosstiary:setTooltip(tr(toolMessages[var_10_5], BosstiaryReward[var_10_5].prowess, BosstiaryReward[var_10_5].expertise, BosstiaryReward[var_10_5].mastery))
end

function BosstiarySlot.clearSearch(arg_11_0, arg_11_1)
	local var_11_0 = arg_11_0:backwardsGetWidgetById("searchText")

	if #var_11_0:getText() == 0 then
		return
	end

	var_11_0:clearText()
	BosstiarySlot.onSearchChange(var_11_0)
end

function BosstiarySlot.onSearchChange(arg_12_0)
	var_0_4[arg_12_0:getActionId()] = arg_12_0:getText()

	if arg_12_0:getActionId() == 1 then
		BosstiarySlot.showFirstSlot(var_0_5[1], var_0_4[arg_12_0:getActionId()])
	else
		BosstiarySlot.showSecondSlot(var_0_5[2], var_0_4[arg_12_0:getActionId()])
	end
end

function BosstiarySlot.onSelectBoss(arg_13_0)
	if arg_13_0:getChildCount() == 0 then
		return
	end

	local var_13_0 = arg_13_0:getFocusedChild()

	if not var_13_0 then
		return
	end

	local var_13_1 = var_13_0:recursiveGetChildById("bossOutfit")

	var_13_0:backwardsGetWidgetById("searchText"):clearText()

	var_0_4[var_13_1:getActionId()] = ""

	g_game.sendBosstiarySlotAction(var_13_1:getActionId(), var_13_1:getRaceID())
end

function BosstiarySlot.onRemoveCreature(arg_14_0)
	g_game.sendBosstiarySlotAction(arg_14_0:getActionId(), 0)
end
