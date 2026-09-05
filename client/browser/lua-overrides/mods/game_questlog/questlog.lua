slot0 = {}
slot1 = {}
slot2 = {}
slot3, slot4 = nil
slot5 = 0
slot6, slot7, slot8, slot9 = nil

function init()
	uv0 = g_ui.displayUI("questlog")
	uv1 = g_ui.createWidget("QuestTracker", m_interface.getRightPanel())

	uv1:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})
	uv0:hide()
	uv1:setup()
	uv1:hide()
	connect(g_game, {
		onQuestLog = onGameQuestLog,
		onQuestLine = onGameQuestLine,
		onQuestTracker = onQuestTracker,
		onUpdateQuestTracker = onUpdateQuestTracker,
		onGameEnd = offline,
		onGameStart = online
	})

	uv2 = uv0:recursiveGetChildById("showCompleted")
	uv3 = uv0:recursiveGetChildById("showHidden")
	uv4 = uv0:recursiveGetChildById("filterQuests")
	uv5 = uv0:recursiveGetChildById("showInTracker")
end

function terminate()
	if uv0 then
		uv0:destroy()

		uv0 = nil
	end
end

function toggle()
	if uv0:isVisible() then
		hide()
	else
		show()
	end
end

function toggleTracker()
	if uv0:isVisible() then
		uv0:close()
		modules.game_sidebuttons.setButtonVisible("questTrackerWidget", false)
	else
		uv0:open()

		if m_interface.addToPanels(uv0) then
			uv0:getParent():moveChildToIndex(uv0, #uv0:getParent():getChildren())
			modules.game_sidebuttons.setButtonVisible("questTrackerWidget", true)
		end
	end
end

function show()
	uv0:setCurrentIndex(1, true)
	uv1:show()
	uv1:focus()
	updateQuestList()
	g_client.setInputLockWidget(uv1)
end

function hide()
	if uv0 then
		uv0:hide()
	end

	g_client.setInputLockWidget(nil)
end

function move(slot0, slot1, slot2, slot3)
	uv0:setParent(slot0)
	uv0:open()

	if slot3 then
		uv0:setHeight(slot1)
		uv0:minimize()
	else
		uv0:maximize()
		uv0:setHeight(slot1)
	end

	return uv0
end

function online()
	loadConfigJson()

	if not uv0.hiddenQuestLines then
		uv0.hiddenQuestLines = {}
	end

	if not uv0.options then
		uv0.options = {
			autoUntrackCompletedQuests = true,
			autoTrackNewQuests = true,
			showHiddenInQuestLog = false,
			showCompletedInQuestLog = true
		}
	end

	if not uv0.pinnedQuestLines then
		uv0.pinnedQuestLines = {}
	end

	if not uv0.trackedQuests then
		uv0.trackedQuests = {}
	end

	g_game.doThing(false)
	g_game.requestQuestLog()
	g_game.questTrackerFlags(getTrackedMissions(), getAutomaticTrackQuests(), getAutomaticUntrackQuests())
	g_game.doThing(true)
end

function offline()
	saveConfigJson()
	hide()
	g_ui.setInputLockWidget(nil)
end

function onGameQuestLog(slot0)
	uv0 = {}

	for slot4, slot5 in pairs(slot0) do
		slot6, slot7, slot8 = unpack(slot5)

		table.insert(uv0, {
			id = slot6,
			name = slot7,
			completed = slot8
		})
	end

	updateQuestList()
end

function onGameQuestLine(slot0, slot1)
	if not uv0:recursiveGetChildById("missionTitle") then
		return false
	end

	slot2:destroyChildren()

	function slot6(slot0, slot1)
		return slot0[1] < slot1[1]
	end

	table.sort(slot1, slot6)

	for slot6, slot7 in pairs(slot1) do
		slot8, slot11.missionDescription, slot11.missionId = unpack(slot7)
		slot11 = g_ui.createWidget("QuestLabel", slot2)

		slot11:setActionId(slot6)
		slot11:setBackgroundColor(slot6 % 2 == 0 and "#414141" or "#484848")
		slot11:recursiveGetChildById("noteText"):setText(string.gsub(slot8, "%(completed%)", ""))
		slot11:recursiveGetChildById("completeIcon"):setVisible(string.find(slot8, "(completed)"))
	end

	function slot2.onChildFocusChange(slot0, slot1, slot2)
		onMissionListFocus(slot1, slot2)
	end

	uv0:recursiveGetChildById("missionDesc"):setText("")
	slot2:focusChild(slot2:getFirstChild())
end

function updateQuestList(slot0)
	if not uv0 then
		return true
	end

	if not uv0:recursiveGetChildById("questContent") then
		return false
	end

	slot1:destroyChildren()

	slot2 = uv1.currentIndex

	table.sort(uv2, function (slot0, slot1)
		if isQuestPinned(slot0.id) ~= isQuestPinned(slot1.id) then
			return isQuestPinned(slot0.id)
		end

		if uv0 == 1 then
			return slot0.name < slot1.name
		elseif uv0 == 2 then
			return slot1.name < slot0.name
		elseif uv0 == 3 then
			return slot0.completed and not slot1.completed
		elseif uv0 == 4 then
			return not slot0.completed and slot1.completed
		end

		return slot0.name < slot1.name
	end)

	slot3 = 0

	for slot8, slot9 in pairs(uv2) do
		slot10 = isQuestPinned(slot9.id)

		if isQuestHidden(slot9.id) then
			slot4 = 0 + 1
		elseif slot9.completed then
			slot3 = slot3 + 1
		elseif slot0 and not matchText(slot0, slot9.name) then
			-- Nothing
		else
			slot12 = g_ui.createWidget("QuestLabel", slot1)

			slot12:setActionId(slot8)
			slot12:setBackgroundColor(slot8 % 2 == 0 and "#414141" or "#484848")
			slot12:recursiveGetChildById("noteText"):setText(slot9.name)

			slot12.questId = slot9.id
			slot12.questName = slot9.name
			slot13 = slot12:recursiveGetChildById("pinIcon")
			slot14 = slot12:recursiveGetChildById("hideIcon")

			function slot13.onClick()
				onPinQuestLine(uv0, uv1)
			end

			function slot14.onClick()
				onHideQuestLine(uv0, uv1)
			end

			slot13:setChecked(slot10, true)
			slot14:setChecked(slot11, true)

			if slot9.completed then
				slot12:recursiveGetChildById("completeIcon"):setVisible(true)
			end
		end
	end

	if slot1:getChildCount() == 0 then
		uv0:recursiveGetChildById("missionDesc"):setText("")
		uv0:recursiveGetChildById("missionTitle"):destroyChildren()
		uv3:setChecked(false, true)
		uv0:recursiveGetChildById("questTitle"):setText("No quest line selected")
	end

	uv0:recursiveGetChildById("completQuestsValue"):setText(slot3)
	uv0:recursiveGetChildById("hiddenQuestsValue"):setText(slot4)

	function slot1.onChildFocusChange(slot0, slot1, slot2)
		onQuestListFocus(slot1, slot2)
	end

	slot1:focusChild(slot1:getFirstChild())
	uv4:setChecked(canShowCompletedQuest(), true)
	uv5:setChecked(canShowHiddenQuest(), true)
end

function onQuestTracker(slot0, slot1, slot2)
	if not uv0:recursiveGetChildById("list") then
		return true
	end

	slot3:destroyChildren()

	uv1 = slot1
	uv2 = slot0

	function slot7(slot0, slot1)
		if isMissionPinned(slot0[1]) ~= isMissionPinned(slot1[1]) then
			return slot2
		end

		return slot0[2] < slot1[2]
	end

	table.sort(uv1, slot7)

	for slot7, slot8 in ipairs(uv1) do
		slot9 = g_ui.createWidget("QuestTrackerLabel", slot3)
		slot10, slot11, slot12, slot13 = unpack(slot8)
		slot22 = slot9:recursiveGetChildById("pinIcon")

		slot9:recursiveGetChildById("questName"):setText(short_text(slot11, 18))
		slot9:recursiveGetChildById("missionName"):setText(short_text(slot12:gsub("%(completed%)", ""), 18))
		slot9:recursiveGetChildById("description"):setText(slot13)

		if slot12:find("%(completed%)") then
			slot19:setTextOffset("13 -2")
			slot9:recursiveGetChildById("completeIcon"):setVisible(true)
		end

		slot23 = string.format("%s / %s", slot11, slot15)

		slot9:setTooltip(slot23)
		slot22:setTooltip(slot23)
		slot22:setChecked(isMissionPinned(slot10))
		slot22:setVisible(isMissionPinned(slot10))

		slot9.missionId = slot10
		slot9.missionCompleted = slot14

		if not slot2 then
			slot24 = "$var-text-cip-color-highlight"

			slot19:setColor(slot24)
			slot20:setColor(slot24)
			scheduleEvent(function ()
				onTimedColorChange(uv0)
			end, 4000)
		end

		slot9.onHoverChange = onHoveredWidget

		function slot22.onClick()
			onPinTrackerMission(uv0)
		end

		function slot9.onDoubleClick()
			toggle()
		end
	end
end

function onUpdateQuestTracker(slot0, slot1, slot2)
	slot3 = uv0:recursiveGetChildById("list")
	slot8 = slot3

	for slot7, slot8 in pairs(slot3.getChildren(slot8)) do
		if slot8.missionId == slot0 then
			slot8:recursiveGetChildById("missionName"):setText(short_text(slot1:gsub("%(completed%)", ""), 18))
			slot8:recursiveGetChildById("description"):setText(slot2)

			if slot1:find("%(completed%)") then
				slot9:setTextOffset("13 -2")
				slot8:recursiveGetChildById("completeIcon"):setVisible(true)
			end

			slot15 = "$var-text-cip-color-highlight"

			slot9:setColor(slot15)
			slot10:setColor(slot15)
			scheduleEvent(function ()
				onTimedColorChange(uv0)
			end, 4000)

			break
		end
	end

	for slot7, slot8 in ipairs(uv1) do
		if slot8[1] == slot0 then
			slot8[3] = slot1
			slot8[4] = slot2

			break
		end
	end
end

function onHoveredWidget(slot0, slot1)
	if slot0:recursiveGetChildByPos(g_window.getMousePosition(), false) ~= slot0:recursiveGetChildById("pinIcon") then
		slot2:setVisible(slot1)
	end

	if not slot1 and slot2:isChecked() then
		slot2:setVisible(true)
	end

	g_tooltip.onWidgetHoverChange(slot0, slot1)
end

function onTimedColorChange(slot0)
	if not slot0 or not g_game.isOnline() then
		return
	end

	slot2 = slot0:recursiveGetChildById("description")

	if not slot0:recursiveGetChildById("missionName") or not slot2 then
		return
	end

	slot1:setColor("$var-text-cip-color")
	slot2:setColor("$var-text-cip-color")
end

function onPinTrackerMission(slot0)
	slot1 = slot0:recursiveGetChildById("pinIcon")

	slot1:setChecked(not slot1:isChecked())
	setPinnedTrackedMission(slot1:isChecked(), slot0.missionId)
	onQuestTracker(uv0, uv1, true)
end

function onQuestListFocus(slot0, slot1)
	if slot1 then
		slot1:setBackgroundColor(slot1:getActionId() % 2 == 0 and "#414141" or "#484848")
		slot1:recursiveGetChildById("pinIcon"):setVisible(false)
		slot1:recursiveGetChildById("hideIcon"):setVisible(false)
		slot1:recursiveGetChildById("noteText"):setColor("#c0c0c0")
	end

	if slot0 then
		slot0:recursiveGetChildById("pinIcon"):setVisible(true)
		slot0:recursiveGetChildById("hideIcon"):setVisible(true)
		slot0:recursiveGetChildById("noteText"):setColor("#f4f4f4")
		g_game.doThing(false)
		g_game.requestQuestLine(slot0.questId)
		g_game.doThing(true)
		uv0:recursiveGetChildById("questTitle"):setText(slot0.questName)
		uv1:setEnabled(uv2 > 0)
		uv1:setTooltip(uv2 == 0 and "You reached the maximum number of tracked quests." or "")
	end
end

function onMissionListFocus(slot0, slot1)
	if slot1 then
		slot1:setBackgroundColor(slot1:getActionId() % 2 == 0 and "#414141" or "#484848")
		slot1:recursiveGetChildById("noteText"):setColor("#c0c0c0")
	end

	if slot0 then
		slot0:recursiveGetChildById("noteText"):setColor("#f4f4f4")
		uv0:recursiveGetChildById("missionDesc"):setText(slot0.missionDescription)
	end

	uv1:setChecked(isMissionTracked(slot0.missionId), true)
end

function onVisibleCheck(slot0, slot1)
	if slot0 == "showCompleted" then
		setCanShowCompletedQuest(slot1)
	elseif slot0 == "showHidden" then
		setCanShowHiddenQuest(slot1)
	end

	updateQuestList()
end

function onPinQuestLine(slot0, slot1)
	slot0:setChecked(not slot0:isChecked(), true)
	setPinnedQuestLine(slot0:isChecked(), slot1.questId)
	updateQuestList()
end

function onHideQuestLine(slot0, slot1)
	slot0:setChecked(not slot0:isChecked(), true)
	setHiddenQuestLine(slot0:isChecked(), slot1.questId)
	updateQuestList()
end

function onSearchQuest(slot0)
	if string.empty(slot0) then
		updateQuestList()
	else
		updateQuestList(slot0)
	end
end

function clearSearchText()
	if not string.empty(uv0:recursiveGetChildById("searchfilter"):getText()) then
		updateQuestList()
	end

	uv0:recursiveGetChildById("searchfilter"):clearText(true)
end

function onTrackQuest()
	if not uv0:recursiveGetChildById("missionTitle") then
		return false
	end

	if not slot0:getFocusedChild() then
		return false
	end

	setTrackedMission(slot1.missionId)
	g_game.questTrackerFlags(getTrackedMissions(), getAutomaticTrackQuests(), getAutomaticUntrackQuests())
end

function onQuestTrackerExtra(slot0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	slot1 = g_ui.createWidget("PopupMenu")

	slot1:setGameMenu(true)
	slot1:addOption(tr("Remove all quests"), function ()
		removeAllQuests()
	end)
	slot1:addOption(tr("Remove completed quests"), function ()
		removeCompletedQuests()
	end)
	slot1:addSeparator()
	slot1:addCheckBoxOption(tr("Automatically track new quests"), function ()
		automaticTrackQuests()
	end, "", getAutomaticTrackQuests())
	slot1:addCheckBoxOption(tr("Automatically untrack completed quests"), function ()
		automaticUntrackQuests()
	end, "", getAutomaticUntrackQuests())
	slot1:display(slot0)

	return true
end

function removeAllQuests()
	uv0.trackedQuests = {}

	g_game.questTrackerFlags({}, getAutomaticTrackQuests(), getAutomaticUntrackQuests())
end

function removeCompletedQuests()
	slot0 = uv0:recursiveGetChildById("list")
	slot5 = slot0

	for slot4, slot5 in pairs(slot0.getChildren(slot5)) do
		if slot5.missionCompleted then
			setTrackedMission(slot5.missionId)
		end
	end

	g_game.questTrackerFlags(getTrackedMissions(), getAutomaticTrackQuests(), getAutomaticUntrackQuests())
end

function automaticTrackQuests()
	uv0.options.autoTrackNewQuests = not uv0.options.autoTrackNewQuests
end

function automaticUntrackQuests()
	uv0.options.autoUntrackCompletedQuests = not uv0.options.autoUntrackCompletedQuests
end

function getAutomaticTrackQuests()
	return uv0.options.autoTrackNewQuests
end

function getAutomaticUntrackQuests()
	return uv0.options.autoUntrackCompletedQuests
end

function canShowCompletedQuest()
	return uv0.options.showCompletedInQuestLog
end

function canShowHiddenQuest()
	return uv0.options.showHiddenInQuestLog
end

function setCanShowCompletedQuest(slot0)
	uv0.options.showCompletedInQuestLog = slot0
end

function setCanShowHiddenQuest(slot0)
	uv0.options.showHiddenInQuestLog = slot0
end

function isQuestHidden(slot0)
	return table.contains(uv0.hiddenQuestLines, slot0)
end

function isQuestPinned(slot0)
	return table.contains(uv0.pinnedQuestLines, slot0)
end

function getTrackedMissions()
	slot0 = {}

	for slot4, slot5 in pairs(uv0.trackedQuests) do
		if type(slot5) == "number" then
			uv0.trackedQuests = {}

			return slot0
		end

		table.insert(slot0, slot5.id)
	end

	return slot0
end

function setTrackedMission(slot0)
	for slot4, slot5 in ipairs(uv0.trackedQuests) do
		if slot5.id == slot0 then
			table.remove(uv0.trackedQuests, slot4)

			return
		end
	end

	table.insert(uv0.trackedQuests, {
		isPinned = false,
		id = slot0
	})
end

function isMissionTracked(slot0)
	for slot4, slot5 in ipairs(uv0.trackedQuests) do
		if slot5.id == slot0 then
			return true
		end
	end

	return false
end

function isMissionPinned(slot0)
	if table.empty(uv0.trackedQuests) then
		return false
	end

	for slot4, slot5 in ipairs(uv0.trackedQuests) do
		if slot5.id == slot0 and slot5.isPinned then
			return true
		end
	end

	return false
end

function setPinnedQuestLine(slot0, slot1)
	if slot0 then
		table.insert(uv0.pinnedQuestLines, slot1)

		return true
	end

	for slot5, slot6 in pairs(uv0.pinnedQuestLines) do
		if slot6 == slot1 then
			table.remove(uv0.pinnedQuestLines, slot5)
		end
	end
end

function setHiddenQuestLine(slot0, slot1)
	if slot0 then
		table.insert(uv0.hiddenQuestLines, slot1)

		return true
	end

	for slot5, slot6 in pairs(uv0.hiddenQuestLines) do
		if slot6 == slot1 then
			table.remove(uv0.hiddenQuestLines, slot5)
		end
	end
end

function setPinnedTrackedMission(slot0, slot1)
	for slot5, slot6 in pairs(uv0.trackedQuests) do
		if slot6.id == slot1 then
			slot6.isPinned = slot0
		end
	end
end

function loadConfigJson()
	if not LoadedPlayer:isLoaded() then
		return
	end

	if g_resources.fileExists("/characterdata/" .. LoadedPlayer:getId() .. "/questtracking.json") then
		slot1, slot2 = pcall(function ()
			return json.decode(g_resources.readFileContents(uv0))
		end)

		if not slot1 then
			return false
		end

		uv0 = slot2
	end
end

function saveConfigJson()
	if not LoadedPlayer:isLoaded() then
		return
	end

	slot0 = "/characterdata/" .. LoadedPlayer:getId() .. "/questtracking.json"
	slot1, slot2 = pcall(function ()
		return json.encode(uv0, 2)
	end)

	if not slot1 then
		return g_logger.error("Error while saving profile characterdata questtracking. Data won't be saved. Details: " .. slot2)
	end

	if slot2:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(slot0, slot2)
end
