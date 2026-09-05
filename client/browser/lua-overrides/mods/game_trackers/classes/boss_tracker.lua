BossTracker = {
	__index = BossTracker
}
BossTrackerList = {}
slot0 = {}
slot1 = {}
slot2 = {}
slot3, slot4 = nil
slot5 = {
	DESCENDING = 5,
	ASCENDING = 4,
	REMAINING_KILLS = 3,
	COMPLETATION = 2,
	NAME = 1
}

function BossTracker.initSortFields()
	uv0[uv1.NAME] = true
	uv0[uv1.COMPLETATION] = false
	uv0[uv1.REMAINING_KILLS] = false
	uv0[uv1.ASCENDING] = true
	uv0[uv1.DESCENDING] = false
	uv2 = uv1.NAME
	uv3 = uv1.ASCENDING
end

function BossTracker.resetWindow()
	if not bossTrackerWindow then
		return
	end

	bossTrackerWindow.contentsPanel:destroyChildren()
end

function BossTracker.showTrackerData()
	bossTrackerWindow.contentsPanel:destroyChildren()

	if not BossTrackerList or #BossTrackerList == 0 then
		return
	end

	table.sort(BossTrackerList, function (slot0, slot1)
		slot4 = slot0[5] - slot0[2]
		slot5 = slot1[5] - slot1[2]
		slot6 = slot0[2] / slot0[5] * 100
		slot7 = slot1[2] / slot1[5] * 100

		if uv1 == uv2.NAME then
			if uv3 == uv2.ASCENDING then
				return uv0[slot0[1]][1] < uv0[slot1[1]][1]
			else
				return slot3 < slot2
			end
		end

		if uv1 == uv2.COMPLETATION then
			if uv3 == uv2.ASCENDING then
				return slot6 < slot7
			else
				return slot7 < slot6
			end
		end

		if uv1 == uv2.REMAINING_KILLS then
			if uv3 == uv2.ASCENDING then
				return slot4 < slot5
			else
				return slot5 < slot4
			end
		end
	end)
	bossTrackerWindow.contentsPanel:getLayout():disableUpdates()

	for slot5, slot6 in ipairs(BossTrackerList) do
		if not g_things.getMonsterList()[slot6[1]] then
			g_logger.warning("[BossTracker]: failed to get outfit for Race " .. slot6[1])
		else
			slot8 = g_ui.createWidget("BossPanel", bossTrackerWindow.contentsPanel)

			slot8.creature:setOutfit({
				type = slot7[2],
				auxType = slot7[3],
				head = slot7[4],
				body = slot7[5],
				legs = slot7[6],
				feet = slot7[7],
				addons = slot7[8]
			})
			slot8:setId(slot7[1])

			slot9 = string.capitalize(slot7[1])

			slot8.bossName:setText(short_text(slot9, 16))
			slot8.redirect:setId(slot9)

			if #slot9 >= 16 then
				slot8.bossName:setTooltip(slot9)
			end

			slot10 = slot6[2]
			slot11 = slot6[3]
			slot12 = slot6[4]
			slot13 = slot6[5]
			slot14, slot15 = modules.game_analyser.BossCooldown:hasCooldown(slot6[1])

			if not string.empty(slot14) and slot15 ~= -1 then
				BossTracker.checkTrackerCooldown(slot14, slot15)
				slot8.bossName:setText(short_text(slot14, 14))

				if #slot14 >= 14 then
					slot8.bossName:setTooltip(slot14)
				end
			end

			slot8.trackerContainer.killsBar:setTooltip(tr("%s / %s", comma_value(slot10), comma_value(slot11)))
			slot8.trackerContainer1.killsBar1:setTooltip(tr("%s / %s", comma_value(slot10), comma_value(slot12)))
			slot8.trackerContainer2.killsBar2:setTooltip(tr("%s / %s", comma_value(slot10), comma_value(slot13)))
			slot8.trackerContainer.killsBar:setPercent(math.min(slot10 * 100 / slot11, 100))

			if slot11 < slot10 then
				slot8.trackerContainer1.killsBar1:setPercent(math.min((slot10 - slot11) * 100 / (slot12 - slot11), 100))
			end

			if slot12 < slot10 then
				slot8.trackerContainer2.killsBar2:setPercent(math.min((slot10 - slot12) * 100 / (slot13 - slot12), 100))
			end

			if slot13 <= slot10 then
				slot8.trackerContainer.killsBar:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
				slot8.trackerContainer1.killsBar1:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
				slot8.trackerContainer2.killsBar2:setImageSource("/game_cyclopedia/images/ui/monster-bar-green")
				slot8.trackerContainer.killsBar:setTooltip(slot8.trackerContainer.killsBar:getTooltip() .. " (fully unlocked)")
				slot8.trackerContainer1.killsBar1:setTooltip(slot8.trackerContainer1.killsBar1:getTooltip() .. " (fully unlocked)")
				slot8.trackerContainer2.killsBar2:setTooltip(slot8.trackerContainer2.killsBar2:getTooltip() .. " (fully unlocked)")
			end

			slot8.trackerContainer1.countLabel:setText(slot6[2])

			function slot8.onMouseRelease(slot0, slot1, slot2)
				if slot0:containsPoint(slot1) and slot2 == MouseRightButton then
					slot3 = g_ui.createWidget("PopupMenu")

					slot3:setGameMenu(true)
					slot3:addOption(tr(tr("Stop tracking \"%s\"", uv0)), function ()
						modules.game_cyclopedia.Bosstiary.checkBosstiaryTrack(nil, false, uv0[1])
					end)
					slot3:display(slot1)
				end
			end

			slot8.cooldown:insertLuaCall("onDestroy")

			function slot8.cooldown.onDestroy(slot0)
				if slot0.eventCooldown then
					removeEvent(slot0.eventCooldown)

					slot0.eventCooldown = nil
				end
			end
		end
	end

	slot1:enableUpdates()
end

function BossTracker.onRedirect(slot0)
	modules.game_cyclopedia.Bosstiary.onSideButtonRedirect(slot0:getId())
end

function BossTracker.showSortOptions()
	slot0 = g_ui.createWidget("PopupMenu")

	slot0:setGameMenu(true)
	slot0:addSeparator()
	slot0:display(g_window.getMousePosition())
	table.insert(uv2, {
		type = uv0.NAME,
		widget = slot0:addCheckBoxOption(tr("Sort by name"), function ()
			BossTracker.selectFirstSection(uv0.NAME)
		end, "", uv1[uv0.NAME])
	})
	table.insert(uv2, {
		type = uv0.COMPLETATION,
		widget = slot0:addCheckBoxOption(tr("Sort by completion percentage"), function ()
			BossTracker.selectFirstSection(uv0.COMPLETATION)
		end, "", uv1[uv0.COMPLETATION])
	})
	table.insert(uv2, {
		type = uv0.REMAINING_KILLS,
		widget = slot0:addCheckBoxOption(tr("Sort by remaining kills"), function ()
			BossTracker.selectFirstSection(uv0.REMAINING_KILLS)
		end, "", uv1[uv0.REMAINING_KILLS])
	})
	table.insert(uv3, {
		type = uv0.ASCENDING,
		widget = slot0:addCheckBoxOption(tr("Sort ascending"), function ()
			BossTracker.selectSecondSection(uv0.ASCENDING)
		end, "", uv1[uv0.ASCENDING])
	})
	table.insert(uv3, {
		type = uv0.DESCENDING,
		widget = slot0:addCheckBoxOption(tr("Sort descending"), function ()
			BossTracker.selectSecondSection(uv0.DESCENDING)
		end, "", uv1[uv0.DESCENDING])
	})
end

function BossTracker.selectFirstSection(slot0)
	if slot0 == uv0.NAME and uv1[uv0.NAME] == true then
		return
	end

	for slot4, slot5 in pairs(uv2) do
		if slot5.type == slot0 then
			uv1[slot5.type] = true
			uv3 = slot0
		else
			uv1[slot5.type] = false
		end
	end

	BossTracker.showTrackerData()
end

function BossTracker.selectSecondSection(slot0)
	if slot0 == uv0.ASCENDING and uv1[uv0.ASCENDING] == true then
		return
	end

	for slot4, slot5 in pairs(uv2) do
		if slot5.type == slot0 then
			uv1[slot5.type] = true
			uv3 = slot0
		else
			uv1[slot5.type] = false
		end
	end

	BossTracker.showTrackerData()
end

function BossTracker.onLogout()
	if uv0[uv1.NAME] then
		-- Nothing
	elseif uv0[uv1.COMPLETATION] then
		slot0.sortKey = "completion"
	elseif uv0[uv1.REMAINING_KILLS] then
		slot0.sortKey = "remaining"
	end

	if uv0[uv1.ASCENDING] then
		slot0.sortOrder = "ascending"
	else
		slot0.sortOrder = "descending"
	end

	modules.game_sidebars.setBosstiaryTrackerOptions({
		sortKey = "completion",
		sortOrder = "ascending",
		contentHeight = bossTrackerWindow:getHeight(),
		contentMaximized = not bossTrackerWindow.minimizeButton:isOn(),
		sortKey = "name"
	})
end

function BossTracker.onLogin(slot0)
	uv0[uv1.ASCENDING] = false
	uv0[uv1.DESCENDING] = false

	if not slot0.sortOrder then
		slot0.sortOrder = "ascending"
	end

	if not slot0.sortKey then
		slot0.sortKey = "name"
	end

	if slot0.sortOrder == "ascending" then
		uv0[uv1.ASCENDING] = true
		uv2 = uv1.ASCENDING

		BossTracker.selectSecondSection(uv1.ASCENDING)
	else
		uv0[uv1.DESCENDING] = true
		uv2 = uv1.DESCENDING

		BossTracker.selectSecondSection(uv1.DESCENDING)
	end

	uv0[uv1.NAME] = false
	uv0[uv1.COMPLETATION] = false
	uv0[uv1.REMAINING_KILLS] = false

	if slot0.sortKey == "name" then
		uv0[uv1.NAME] = true
		uv3 = uv1.NAME

		BossTracker.selectFirstSection(uv1.NAME)
	elseif slot0.sortKey == "completion" then
		uv0[uv1.COMPLETATION] = true
		uv3 = uv1.COMPLETATION

		BossTracker.selectFirstSection(uv1.COMPLETATION)
	else
		uv3 = uv1.REMAINING_KILLS
		uv0[uv1.REMAINING_KILLS] = true

		BossTracker.selectFirstSection(uv1.REMAINING_KILLS)
	end
end

function BossTracker.checkTrackerCooldown(slot0, slot1)
	if not bossTrackerWindow.contentsPanel:recursiveGetChildById(slot0) then
		return true
	end

	slot2.cooldown:setVisible(true)
	slot2.bossName:setText(short_text(slot0, 14))

	if #slot0 >= 14 then
		slot2.bossName:setTooltip(slot0)
	end

	if math.max(0, slot1 - os.time()) == 0 then
		slot2.cooldown:setImageSource("/images/icons/icon-cooldown-finished")
		slot2.cooldown:setTooltip("No cooldown")

		return true
	end

	if slot2.cooldown.eventCooldown then
		removeEvent(slot2.cooldown.eventCooldown)
	end

	slot2.cooldown:setImageSource("/images/icons/icon-cooldown-running")

	slot2.cooldown.eventCooldown = cycleEvent(function ()
		timerCooldown(uv0.cooldown, uv1)
	end, 1000)
end

function timerCooldown(slot0, slot1)
	slot2 = ""

	if math.max(0, slot1 - os.time()) == 0 then
		removeEvent(slot0.eventCooldown)

		slot0.eventCooldown = nil

		slot0:setImageSource("/images/icons/icon-cooldown-finished")
		slot0:setTooltip("No cooldown")

		return
	end

	slot4 = math.max(1, slot3)
	slot6 = math.floor(slot4 % 86400 / 3600)
	slot7 = math.floor(slot4 % 3600 / 60)
	slot8 = math.floor(slot4 % 60)

	slot0:setTooltip(math.floor(slot4 / 86400) > 0 and string.format("%dd %2dh %2dmin", slot5, slot6, slot7) or slot6 > 0 and string.format("%2dh %2dmin", slot6, slot7) or slot7 > 0 and string.format("%2dmin %2ds", slot7, slot8) or string.format("%2ds", slot8))
end
