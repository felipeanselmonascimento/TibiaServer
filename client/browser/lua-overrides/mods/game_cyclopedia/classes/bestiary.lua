Bestiary = {
	__index = Bestiary
}
slot0 = {}
slot1 = {}
slot2 = 1
slot3 = 1
slot4 = 0
slot5 = {}
slot6 = 0
slot7 = 0
slot8 = 0
slot9 = 0

function Bestiary.reset()
	uv0 = 1
	uv1 = 1
	uv2 = {}
	uv3 = {}
	uv4 = 0
	uv5 = 0
	uv6 = 0
	uv7 = 0
end

function Bestiary.getTrackedList()
	return uv0
end

function Bestiary.monsterInTracker(slot0)
	if not slot0 or slot0 == 0 then
		return false
	end

	for slot4, slot5 in pairs(uv0) do
		if slot5[1] == slot0 then
			return true
		end
	end

	return false
end

function Bestiary.bestiaryTracker(slot0, slot1)
	if slot0 ~= 0 then
		return
	end

	uv0 = slot1
end

function Bestiary.monsterSelectCharm(slot0, slot1, slot2)
	if not slot1 or not slot1.id then
		return true
	end

	if slot0:lower() == "select" then
		g_game.charmSelect(slot1.id, slot2)
	elseif slot0:lower() == "remove" then
		g_game.charmRemove(slot1.id)
	end
end

function Bestiary.onOptionChangeBestiaryMonster(slot0, slot1, slot2)
	if not VisibleCyclopediaPanel then
		return true
	end

	slot3 = slot0:getCurrentOption()

	if VisibleCyclopediaPanel:recursiveGetChildById("selectButton") then
		slot4:setEnabled(true)

		function slot4.onClick()
			Bestiary.monsterSelectCharm(uv0:getText(), uv1.data, uv2)
			g_game.bestiaryMonsterData(uv2)
		end
	end
end

function Bestiary.updateBestiaryGroup(slot0)
	uv0 = slot0

	Bestiary.showBestiaryGroups(1)
end

function Bestiary.getGroups()
	return uv0
end

function Bestiary.showBestiaryGroups()
	if not VisibleCyclopediaPanel or not VisibleCyclopediaPanel.listOfMonsters then
		return true
	end

	slot0 = math.ceil(#uv0 / 15)

	if VisibleCyclopediaPanel.pageCount then
		VisibleCyclopediaPanel.pageCount:setText(tr("%s / %s", uv1, slot0))
	end

	VisibleCyclopediaPanel.listOfMonsters.itemsPanel:destroyChildren()

	function VisibleCyclopediaPanel.backListButton.onClick()
		Bestiary.changeOverviewPage(-1)
	end

	function VisibleCyclopediaPanel.nextListButton.onClick()
		Bestiary.changeOverviewPage(1)
	end

	VisibleCyclopediaPanel:recursiveGetChildById("backButton"):setEnabled(false)

	if math.min(uv1, slot0) == 1 then
		VisibleCyclopediaPanel.backListButton:setEnabled(false)
	else
		VisibleCyclopediaPanel.backListButton:setEnabled(true)
	end

	if math.min(uv1, slot0) == math.max(1, slot0) then
		VisibleCyclopediaPanel.nextListButton:setEnabled(false)
	else
		VisibleCyclopediaPanel.nextListButton:setEnabled(true)
	end

	slot2 = (uv1 - 1) * 15 + 1

	for slot6 = 1, #uv0 do
		if 0 == 15 then
			break
		end

		if slot6 >= slot2 then
			slot7 = g_ui.createWidget("CyclopediaWindow", VisibleCyclopediaPanel.listOfMonsters.itemsPanel)

			slot7:setId(uv0[slot6].name)
			slot7:setText(short_text(uv0[slot6].name, 14))
			slot7.monster:setIcon("/images/game/cyclopedia/bestiary/" .. uv0[slot6].name)

			function slot7.monster.onClick()
				uv0 = 1

				g_game.bestiaryOverview(0, uv1[uv2].name)
			end

			slot7.totalKill:setText(string.format("Total: %d", uv0[slot6].amount))
			slot7.knownMonster:setText(string.format("Known: %d", uv0[slot6].know))

			slot1 = slot1 + 1
		end
	end

	VisibleCyclopediaPanel:recursiveGetChildById("searchBestiary"):focus()
end

function Bestiary.updateBestiaryOverview(slot0, slot1, slot2)
	if slot0 == nil then
		onOptionChange(cyclopediaOptionsPanel:recursiveGetChildById("2"))

		return
	end

	uv0 = slot1
	uv1 = slot2

	Bestiary.bestiaryOverview()
end

function Bestiary.bestiaryOverview()
	RegisterBackButton(Bestiary.bestiaryOverview, Bestiary)

	if VisibleCyclopediaPanel and VisibleCyclopediaPanel:getId() ~= "bestiaryOverviewPanel" or not VisibleCyclopediaPanel then
		if VisibleCyclopediaPanel then
			VisibleCyclopediaPanel:destroy()
		end

		VisibleCyclopediaPanel = g_ui.createWidget("BestiaryOverviewPanel", cyclopediaWindow.optionsPanel)

		VisibleCyclopediaPanel:setId("bestiaryOverviewPanel")
	end

	if #uv0 == 0 then
		Bestiary.showBestiaryGroups()

		return
	end

	VisibleCyclopediaPanel.backButton:setEnabled(true)

	function VisibleCyclopediaPanel.backButton.onClick()
		Bestiary.showBestiaryGroups()
	end

	function VisibleCyclopediaPanel.backListButton.onClick()
		Bestiary.changeMonsterPage(-1)
	end

	function VisibleCyclopediaPanel.nextListButton.onClick()
		Bestiary.changeMonsterPage(1)
	end

	slot0 = math.ceil(#uv0 / 15)

	VisibleCyclopediaPanel.pageCount:setText(tr("%s / %s", uv1, slot0))
	VisibleCyclopediaPanel.listOfMonsters.itemsPanel:destroyChildren()

	if math.min(uv1, slot0) == 1 then
		VisibleCyclopediaPanel.backListButton:setEnabled(false)
	else
		VisibleCyclopediaPanel.backListButton:setEnabled(true)
	end

	if math.min(uv1, slot0) == math.max(1, slot0) then
		VisibleCyclopediaPanel.nextListButton:setEnabled(false)
	else
		VisibleCyclopediaPanel.nextListButton:setEnabled(true)
	end

	slot2 = (uv1 - 1) * 15 + 1

	for slot6 = 1, #uv0 do
		if 0 == 15 then
			break
		end

		if slot6 < slot2 then
			-- Nothing
		else
			slot7 = g_ui.createWidget("CyclopediaCreatureWindow", VisibleCyclopediaPanel.listOfMonsters.itemsPanel)
			slot9 = uv0[slot6][2]
			slot10 = uv0[slot6][3]

			if not g_things.getMonsterList()[uv0[slot6][1]] then
				g_logger.error("Bestiary Overview: failed to retrieve data from monster " .. slot8)
			else
				slot12 = string.capitalize(slot11[1])

				slot7:setTooltip(slot12)
				slot7:setText(short_text(slot12, 14))
				slot7:recursiveGetChildById("monster"):setOutfit({
					type = slot11[2],
					auxType = slot11[3],
					head = slot11[4],
					body = slot11[5],
					legs = slot11[6],
					feet = slot11[7],
					addons = slot11[8]
				})
				slot7:recursiveGetChildById("monster"):setTooltip(slot12)

				slot7:recursiveGetChildById("monster").onClick = function ()
					backMonster = uv0

					g_game.bestiaryMonsterData(uv1)
				end

				slot7:recursiveGetChildById("monsterButton").onClick = function ()
					backMonster = uv0

					g_game.bestiaryMonsterData(uv1)
				end

				slot7.totalKill:setText(slot9 - 1 .. " / 3")

				if slot10 > 0 then
					slot7.soulCoreIcon:setVisible(true)
					slot7.soulCoreIcon:setTooltip(tr("The Animus Mastery for this creature is unlocked.\nIt yields 2%%, plus an additional 0.1%% for every 10 Animus Masteries unlocked, up to a maximum of 4%%.\nYou currently benefit from %.1f%% due to having unlocked %d Animus Masteries.", slot10, uv2))
				end

				if slot9 - 1 >= 3 then
					slot7:recursiveGetChildById("checked"):setVisible(true)
					slot7:recursiveGetChildById("totalKill"):setVisible(false)
				else
					slot7:recursiveGetChildById("checked"):setVisible(false)
				end

				slot1 = slot1 + 1
			end
		end
	end
end

function Bestiary.updateBestiaryMonsterData(slot0, slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10)
	RegisterBackButton(Bestiary.updateBestiaryMonsterData, slot0, slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10)

	if not VisibleCyclopediaPanel or VisibleCyclopediaPanel:getId() == "charmDataPanel" then
		return
	end

	uv0 = slot0

	Cyclopedia.bestiaryMonsterData(slot0, slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10)
end

function Cyclopedia.bestiaryMonsterData(slot0, slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10)
	if VisibleCyclopediaPanel then
		VisibleCyclopediaPanel:destroy()

		VisibleCyclopediaPanel = g_ui.createWidget("BestiaryMonsterPanel", cyclopediaWindow.optionsPanel)

		VisibleCyclopediaPanel:setId("bestiaryMonsterPanel")
	end

	function VisibleCyclopediaPanel.backButton.onClick()
		Bestiary.bestiaryOverview()
	end

	slot11 = g_things.getMonsterList()[slot0]
	slot12 = VisibleCyclopediaPanel.listOfMonsters

	slot12:setText(slot11[1])
	slot12.monster:setOutfit({
		type = slot11[2],
		auxType = slot11[3],
		head = slot11[4],
		body = slot11[5],
		legs = slot11[6],
		feet = slot11[7],
		addons = slot11[8]
	})

	slot17 = true

	slot12.trackerKills:setChecked(false, slot17)

	slot16 = false

	slot12.trackerInformation:setVisible(slot16)

	for slot16, slot17 in pairs(uv0) do
		if slot17[1] == slot0 then
			slot12.trackerKills:setChecked(true, true)
		end
	end

	if not slot12.trackerKills:isChecked() then
		slot12.trackerKills:setEnabled(#uv0 < 50)
		slot12.trackerLabel:setEnabled(#uv0 < 50)
		slot12.trackerInformation:setVisible(#uv0 >= 50)
	end

	if slot9 > 0 then
		VisibleCyclopediaPanel:recursiveGetChildById("soulCoreIcon"):setVisible(true)
		VisibleCyclopediaPanel:recursiveGetChildById("soulCoreIcon"):setTooltip(tr("The Animus Mastery for this creature is unlocked.\nIt yields 2%%, plus an additional 0.1%% for every 10 Animus Masteries unlocked, up to a maximum of 4%%.\nYou currently benefit from %.1f%% due to having unlocked %d Animus Masteries.", slot9, uv1))
	end

	slot13 = slot6 <= slot3

	VisibleCyclopediaPanel:recursiveGetChildById("first"):setPercent(0)
	VisibleCyclopediaPanel:recursiveGetChildById("first"):setValue(slot3, 0, slot4)
	VisibleCyclopediaPanel:recursiveGetChildById("second"):setPercent(0)
	VisibleCyclopediaPanel:recursiveGetChildById("third"):setPercent(0)

	if slot5 <= slot3 then
		VisibleCyclopediaPanel:recursiveGetChildById("second"):setValue(slot3, 0, slot5)
		VisibleCyclopediaPanel:recursiveGetChildById("third"):setValue(slot3, slot5, slot6)
	elseif slot4 <= slot3 then
		VisibleCyclopediaPanel:recursiveGetChildById("second"):setValue(slot3, slot4, slot5)
	end

	if slot13 then
		VisibleCyclopediaPanel:recursiveGetChildById("first"):setImageSource("/images/game/cyclopedia/bestiary/progress-green")
		VisibleCyclopediaPanel:recursiveGetChildById("second"):setImageSource("/images/game/cyclopedia/bestiary/progress-green")
		VisibleCyclopediaPanel:recursiveGetChildById("third"):setImageSource("/images/game/cyclopedia/bestiary/progress-green")
	end

	VisibleCyclopediaPanel:recursiveGetChildById("first"):setTooltip(tr("%s / %s %s", comma_value(slot3), comma_value(slot4), slot13 and "(fully unlocked)" or ""))
	VisibleCyclopediaPanel:recursiveGetChildById("second"):setTooltip(tr("%s / %s %s", comma_value(slot3), comma_value(slot5), slot13 and "(fully unlocked)" or ""))
	VisibleCyclopediaPanel:recursiveGetChildById("third"):setTooltip(tr("%s / %s %s", comma_value(slot3), comma_value(slot6), slot13 and "(fully unlocked)" or ""))
	VisibleCyclopediaPanel:recursiveGetChildById("second"):setText(comma_value(slot3))

	for slot19 = 1, 5 do
		slot20 = g_ui.createWidget("UIWidget", VisibleCyclopediaPanel:recursiveGetChildById("difficulty"))

		slot20:setId(slot19)
		slot20:setHeight(10)
		slot20:setWidth(9)
		slot20:setImageSource("/images/game/cyclopedia/icons/icon-star-" .. (slot19 <= slot7 and "active" or "inactive"))
		slot20:setTooltip("Difficulty: " .. ({
			[0] = "Harmless",
			"Trivial",
			"Easy",
			"Medium",
			"Hard",
			"Challenging"
		})[slot7])
	end

	slot8 = slot8 + 1

	for slot21 = 1, 4 do
		slot22 = g_ui.createWidget("UIWidget", VisibleCyclopediaPanel:recursiveGetChildById("ocorrency"))

		slot22:setId(slot21)
		slot22:setHeight(10)
		slot22:setWidth(9)
		slot22:setImageSource("/images/game/cyclopedia/icons/monster-icon-diamond-" .. (slot21 <= slot8 and "active" or "inactive"))
		slot22:setTooltip("Ocorrency: " .. ({
			"Common",
			"Uncommon",
			"Rare",
			"Very Rare"
		})[slot8])
	end

	slot18 = VisibleCyclopediaPanel:recursiveGetChildById("lootPanel")
	slot19 = {}
	slot20 = {}
	slot21 = {}
	slot22 = {}
	slot23 = {}

	for slot27, slot28 in pairs(slot1.loot) do
		if slot28.difficulty == 0 then
			table.insert(slot19, slot28)
		elseif slot28.difficulty == 1 then
			table.insert(slot20, slot28)
		elseif slot28.difficulty == 2 then
			table.insert(slot21, slot28)
		elseif slot28.difficulty == 3 then
			table.insert(slot22, slot28)
		elseif slot28.difficulty == 4 then
			table.insert(slot23, slot28)
		end
	end

	if #slot19 > 0 then
		slot24 = g_ui.createWidget("LootPanelWidget", slot18)
		slot25 = 15

		if #slot19 > 15 then
			slot24:setHeight(74)

			slot25 = 30
		end

		slot29 = tr

		slot24.lootType:setText(slot29("Common:"))

		for slot29 = 1, slot25 do
			slot30 = g_ui.createWidget("BestiaryLootItem", slot24.lootItem)

			if slot19[slot29] then
				if slot31.item > 0 then
					slot30.image:setImageClip("0 34 34 34")
					slot30.item:setItemId(slot31.item)
					slot30.item:setVirtualCount(slot31.stackable and "1+" or "1")
					slot30.item:setTooltip(slot31.name)

					function slot30.item.onClick()
						modules.game_cyclopedia.cyclopediaWindow:hide()
						modules.game_cyclopedia.CyclopediaItems.onRedirect(uv0.item)
					end

					function slot30.item.onMouseRelease(slot0, slot1, slot2)
						if slot2 == MouseRightButton then
							g_ui.createWidget("PopupMenu"):setGameMenu(true)
							slot3:addOption(tr(modules.game_quickloot.inWhiteList(uv0.item) and "Remove from Loot List" or "Add to Loot List"), function ()
								Bestiary.itemToList(uv0.item)
							end)
							slot3:display(slot1)
						end
					end
				else
					slot30.image:setImageSource("/images/ui/unkown-button")
				end
			end
		end
	end

	if #slot20 > 0 then
		slot24 = g_ui.createWidget("LootPanelWidget", slot18)
		slot25 = 15

		if #slot20 > 15 then
			slot24:setHeight(74)

			slot25 = 30
		end

		slot29 = tr

		slot24.lootType:setText(slot29("Uncommon:"))

		for slot29 = 1, slot25 do
			slot30 = g_ui.createWidget("BestiaryLootItem", slot24.lootItem)

			if slot20[slot29] then
				if slot31.item > 0 then
					slot30.image:setImageClip("0 34 34 34")
					slot30.item:setItemId(slot31.item)
					slot30.item:setVirtualCount(slot31.stackable and "1+" or "1")
					slot30.item:setTooltip(slot31.name)

					function slot30.item.onClick()
						modules.game_cyclopedia.cyclopediaWindow:hide()
						modules.game_cyclopedia.CyclopediaItems.onRedirect(uv0.item)
					end

					function slot30.item.onMouseRelease(slot0, slot1, slot2)
						if slot0:containsPoint(slot1) and slot2 == MouseRightButton then
							g_ui.createWidget("PopupMenu"):setGameMenu(true)
							slot3:addOption(tr(modules.game_quickloot.inWhiteList(uv0.item) and "Remove from Loot List" or "Add to Loot List"), function ()
								Bestiary.itemToList(uv0.item)
							end)
							slot3:display(slot1)
						end
					end
				else
					slot30.image:setImageSource("/images/ui/unkown-button")
				end
			end
		end
	end

	if #slot21 > 0 then
		slot24 = g_ui.createWidget("LootPanelWidget", slot18)
		slot25 = 15

		if #slot21 > 15 then
			slot24:setHeight(74)

			slot25 = 30
		end

		slot29 = tr

		slot24.lootType:setText(slot29("Semi-Rare:"))

		for slot29 = 1, slot25 do
			slot30 = g_ui.createWidget("BestiaryLootItem", slot24.lootItem)

			if slot21[slot29] then
				if slot31.item > 0 then
					slot30.image:setImageClip("0 34 34 34")
					slot30.item:setItemId(slot31.item)
					slot30.item:setVirtualCount(slot31.stackable and "1+" or "1")
					slot30.item:setTooltip(slot31.name)

					function slot30.item.onClick()
						modules.game_cyclopedia.cyclopediaWindow:hide()
						modules.game_cyclopedia.CyclopediaItems.onRedirect(uv0.item)
					end

					function slot30.item.onMouseRelease(slot0, slot1, slot2)
						if slot0:containsPoint(slot1) and slot2 == MouseRightButton then
							g_ui.createWidget("PopupMenu"):setGameMenu(true)
							slot3:addOption(tr(modules.game_quickloot.inWhiteList(uv0.item) and "Remove from Loot List" or "Add to Loot List"), function ()
								Bestiary.itemToList(uv0.item)
							end)
							slot3:display(slot1)
						end
					end
				else
					slot30.image:setImageSource("/images/ui/unkown-button")
				end
			end
		end
	end

	if #slot22 > 0 then
		slot24 = g_ui.createWidget("LootPanelWidget", slot18)
		slot25 = 15

		if #slot22 > 15 then
			slot24:setHeight(74)

			slot25 = 30
		end

		slot29 = tr

		slot24.lootType:setText(slot29("Rare:"))

		for slot29 = 1, slot25 do
			slot30 = g_ui.createWidget("BestiaryLootItem", slot24.lootItem)

			if slot22[slot29] then
				if slot31.item > 0 then
					slot30.image:setImageClip("0 34 34 34")
					slot30.item:setItemId(slot31.item)
					slot30.item:setVirtualCount(slot31.stackable and "1+" or "1")
					slot30.item:setTooltip(slot31.name)

					function slot30.item.onClick()
						modules.game_cyclopedia.cyclopediaWindow:hide()
						modules.game_cyclopedia.CyclopediaItems.onRedirect(uv0.item)
					end

					function slot30.item.onMouseRelease(slot0, slot1, slot2)
						if slot0:containsPoint(slot1) and slot2 == MouseRightButton then
							g_ui.createWidget("PopupMenu"):setGameMenu(true)
							slot3:addOption(tr(modules.game_quickloot.inWhiteList(uv0.item) and "Remove from Loot List" or "Add to Loot List"), function ()
								Bestiary.itemToList(uv0.item)
							end)
							slot3:display(slot1)
						end
					end
				else
					slot30.image:setImageSource("/images/ui/unkown-button")
				end
			end
		end
	end

	if #slot23 > 0 then
		slot24 = g_ui.createWidget("LootPanelWidget", slot18)
		slot25 = 15

		if #slot23 > 15 then
			slot24:setHeight(74)

			slot25 = 30
		end

		slot29 = tr

		slot24.lootType:setText(slot29("Very Rare:"))

		for slot29 = 1, slot25 do
			slot30 = g_ui.createWidget("BestiaryLootItem", slot24.lootItem)

			if slot23[slot29] then
				if slot31.item > 0 then
					slot30.image:setImageClip("0 34 34 34")
					slot30.item:setItemId(slot31.item)
					slot30.item:setVirtualCount(slot31.stackable and "1+" or "1")
					slot30.item:setTooltip(slot31.name)

					function slot30.item.onClick()
						modules.game_cyclopedia.cyclopediaWindow:hide()
						modules.game_cyclopedia.CyclopediaItems.onRedirect(uv0.item)
					end

					function slot30.item.onMouseRelease(slot0, slot1, slot2)
						if slot0:containsPoint(slot1) and slot2 == MouseRightButton then
							g_ui.createWidget("PopupMenu"):setGameMenu(true)
							slot3:addOption(tr(modules.game_quickloot.inWhiteList(uv0.item) and "Remove from Loot List" or "Add to Loot List"), function ()
								Bestiary.itemToList(uv0.item)
							end)
							slot3:display(slot1)
						end
					end
				else
					slot30.image:setImageSource("/images/ui/unkown-button")
				end
			end
		end
	end

	if slot2 > 1 then
		VisibleCyclopediaPanel:recursiveGetChildById("charmPoints"):setText(slot1.difficultyCharm)
		VisibleCyclopediaPanel:recursiveGetChildById("attackRange"):setImageSource(({
			[0] = "/images/game/cyclopedia/icons/monster-icon-melee",
			"/images/game/cyclopedia/icons/monster-icon-ranged",
			"/images/game/cyclopedia/icons/monster-icon-noattack"
		})[slot1.attackMode])
		VisibleCyclopediaPanel:recursiveGetChildById("attackRange"):setText("")
		VisibleCyclopediaPanel:recursiveGetChildById("attackRange"):setHeight(9)
		VisibleCyclopediaPanel:recursiveGetChildById("attackRange"):setWidth(9)
		VisibleCyclopediaPanel:recursiveGetChildById("castSpell"):setVisible(true)
		VisibleCyclopediaPanel:recursiveGetChildById("health"):setText(comma_value(slot1.health))
		VisibleCyclopediaPanel:recursiveGetChildById("experience"):setText(comma_value(slot1.experience))
		VisibleCyclopediaPanel:recursiveGetChildById("speed"):setText(comma_value(slot1.speed))
		VisibleCyclopediaPanel:recursiveGetChildById("armor"):setText(slot1.armor)
		VisibleCyclopediaPanel:recursiveGetChildById("mitigation"):setText(string.format("%.2f", slot1.mitigation) .. "%")
	end

	slot25 = {}

	for slot29, slot30 in ipairs({
		{
			id = 0,
			name = "physical"
		},
		{
			id = 2,
			name = "earth"
		},
		{
			id = 1,
			name = "fire"
		},
		{
			id = 6,
			name = "death"
		},
		{
			id = 3,
			name = "energy"
		},
		{
			id = 5,
			name = "holy"
		},
		{
			id = 4,
			name = "ice"
		},
		{
			id = 7,
			name = "healing"
		}
	}) do
		slot31 = g_ui.createWidget("ElementPanel", VisibleCyclopediaPanel:recursiveGetChildById("elements"))

		slot31.progress:setValue(0, 0, 150)
		slot31.progress:setBackgroundColor("white")
		slot31:setId(slot30.id)
		slot31:setActionId(slot29)
		slot31.icon:setImageSource("/images/game/cyclopedia/icons/monster-icon-" .. slot30.name .. "-resist")
		slot31.icon:setTooltip(string.capitalize(slot30.name))
	end

	for slot29, slot30 in ipairs(slot1.elements) do
		slot32 = VisibleCyclopediaPanel:recursiveGetChildById("elements"):getChildById(slot1.elements[slot29].element)
		slot32.index = slot29

		slot32.progress:setValue(0, 0, 150)
		slot32.progress:setBackgroundColor("white")

		slot25[#slot25 + 1] = slot32
	end

	if slot2 > 2 then
		for slot29 = 1, #slot25 do
			slot30 = slot25[slot29]
			slot31 = slot1.elements
			slot32 = slot30.index
			slot33 = slot31[slot32].element
			slot34 = slot31[slot32].percent

			slot30.progress:setValue(slot34, 0, 150)
			slot30.progress:setTooltip(tr("Sensitive to %s: %d%% (neutral)", slot24[slot30:getActionId()].name, slot34))

			if slot34 < 50 then
				slot30.progress:setBackgroundColor("red")
				slot30.progress:setTooltip(tr("Sensitive to %s: %d%% (strong)", slot24[slot30:getActionId()].name, slot34))
			elseif slot34 < 100 then
				slot30.progress:setBackgroundColor("#e4c00a")
				slot30.progress:setTooltip(tr("Sensitive to %s: %d%% (strong)", slot24[slot30:getActionId()].name, slot34))
			elseif slot34 > 100 then
				slot30.progress:setBackgroundColor("#18ce18")
				slot30.progress:setTooltip(tr("Sensitive to %s: %d%% (weak)", slot24[slot30:getActionId()].name, slot34))
			end
		end

		function removeSpacesAfterNewLine(slot0)
			return slot0:gsub("\n%s+", "\n"):gsub("\n%s", "\n")
		end

		if slot1.location ~= "" then
			VisibleCyclopediaPanel:recursiveGetChildById("locations"):setText(removeSpacesAfterNewLine(slot1.location))
		end
	end

	VisibleCyclopediaPanel:recursiveGetChildById("charmImage"):setImageSource("")
	VisibleCyclopediaPanel:recursiveGetChildById("coinCost"):setText("?")

	uv2 = slot0

	if not Charm:getMajorCharm(uv2).id or slot28.id == -1 then
		VisibleCyclopediaPanel:recursiveGetChildById("charm0"):recursiveGetChildById("charmImage"):setImageSource("")
	else
		slot27:recursiveGetChildById("charmImage"):setImageSource("/images/game/cyclopedia/monster-bonus-effects/monster-bonus-effects-" .. slot28.id)
	end

	if not Charm:getMinorCharm(uv2).id or slot30.id == -1 then
		VisibleCyclopediaPanel:recursiveGetChildById("charm1"):recursiveGetChildById("charmImage"):setImageSource("")
	else
		slot29:recursiveGetChildById("charmImage"):setImageSource("/images/game/cyclopedia/monster-bonus-effects/monster-bonus-effects-" .. slot30.id)
	end

	slot31 = VisibleCyclopediaPanel:recursiveGetChildById("selectAssignButton")

	slot31:setVisible(true)
	slot31:setEnabled(false)

	slot32 = VisibleCyclopediaPanel:recursiveGetChildById("selectClearButton")

	slot32:setVisible(false)
	slot32:setEnabled(false)

	uv3 = slot2

	if slot2 > 2 then
		Bestiary.onCharm()
	end
end

function Bestiary.changeOverviewPage(slot0)
	uv0 = slot0 > 0 and uv0 + 1 or uv0 - 1

	Bestiary.showBestiaryGroups()
end

function Bestiary.changeMonsterPage(slot0)
	uv0 = slot0 > 0 and uv0 + 1 or uv0 - 1

	Bestiary.bestiaryOverview()
end

function Bestiary.itemToList(slot0)
	if not modules.game_quickloot.inWhiteList(slot0) then
		modules.game_quickloot.addToQuickLoot(slot0)
	else
		modules.game_quickloot.removeItemInList(slot0)
	end
end

function Bestiary.onTrackMonster(slot0, slot1)
	g_game.sendMonsterTracker(slot1 or uv0, slot0)
end

function Bestiary.onSearchChange(slot0)
	if string.empty(slot0:getText()) then
		VisibleCyclopediaPanel:getChildById("searchButton"):setEnabled(false)
	else
		VisibleCyclopediaPanel:getChildById("searchButton"):setEnabled(true)
	end
end

function Bestiary.onSearch()
	if not VisibleCyclopediaPanel then
		return
	end

	if not VisibleCyclopediaPanel:getChildById("searchBestiary") then
		return
	end

	slot2 = {}

	for slot6, slot7 in pairs(g_things.getMonsterList()) do
		if string.find(slot7[1]:lower(), string.escape(slot0:getText():lower())) then
			slot2[#slot2 + 1] = slot6
		end
	end

	slot0:clearText()

	uv0 = 1

	g_game.bestiarySearch(slot2)
end

function Bestiary.setupBackTrackerButton()
	if VisibleCyclopediaPanel then
		VisibleCyclopediaPanel:recursiveGetChildById("backButton"):setEnabled(true)

		VisibleCyclopediaPanel:recursiveGetChildById("backButton").onClick = function ()
			modules.game_cyclopedia.onOptionChange(modules.game_cyclopedia.cyclopediaOptionsPanel:recursiveGetChildById("2"))
		end
	end
end

function Bestiary.onApplyCharm(slot0, slot1, slot2)
	if messageBoxCharm then
		return
	end

	function slot3()
		g_game.charmSelect(uv0.id, uv1)
		g_game.bestiaryMonsterData(uv1)
		messageBoxCharm:destroy()
		cyclopediaWindow:show(true)
		g_client.setInputLockWidget(nil)

		messageBoxCharm = nil
	end

	function slot4()
		cyclopediaWindow:show(true)
		messageBoxCharm:destroy()
		g_client.setInputLockWidget(nil)

		messageBoxCharm = nil
	end

	cyclopediaWindow:hide()
	g_client.setInputLockWidget(nil)

	messageBoxCharm = displayGeneralBox("Confirm Selected Charm", tr("Do you want to use the Charm %s for this creature?", slot1.name), {
		{
			text = tr("Yes"),
			callback = slot3
		},
		{
			text = tr("No"),
			callback = slot4
		}
	}, slot3, slot4)

	g_client.setInputLockWidget(messageBoxCharm)

	messageBoxCharm.onEscape = slot4
end

function Bestiary.onRemoveCharm(slot0, slot1, slot2)
	if messageBoxCharm then
		return
	end

	function slot3()
		g_game.charmRemove(uv0.id)
		g_game.bestiaryMonsterData(uv1)
		messageBoxCharm:destroy()
		cyclopediaWindow:show(true)
		g_client.setInputLockWidget(nil)

		messageBoxCharm = nil
	end

	function slot4()
		cyclopediaWindow:show(true)
		messageBoxCharm:destroy()
		g_client.setInputLockWidget(nil)

		messageBoxCharm = nil
	end

	cyclopediaWindow:hide()
	g_client.setInputLockWidget(nil)

	messageBoxCharm = displayGeneralBox("Confirm Charm Removal", tr("Do you want to remove the Charm %s from this creature? This will cost you %s gold pieces.", slot1.name, comma_value(slot1.removePrice)), {
		{
			text = tr("Yes"),
			callback = slot3
		},
		{
			text = tr("No"),
			callback = slot4
		}
	}, slot3, slot4)

	g_client.setInputLockWidget(messageBoxCharm)

	messageBoxCharm.onEscape = slot4
end

function Bestiary.onFocusChangeBestiaryMonster(slot0, slot1)
	if slot0:isFocused() then
		if slot0:getId() == "charm0" then
			uv0 = 0
		else
			uv0 = 1
		end

		Bestiary.onCharm()
	end
end

function Bestiary.onCharm()
	if uv0 <= 2 then
		return
	end

	slot0 = VisibleCyclopediaPanel:recursiveGetChildById("charmOptions")
	slot1 = {
		id = -1
	}

	if uv1 == 0 then
		charmList = Charm:getEmptyMajorSlots()
		slot1 = Charm:getMajorCharm(uv2)
	else
		charmList = Charm:getEmptyMinorSlots()
		slot1 = Charm:getMinorCharm(uv2)
	end

	VisibleCyclopediaPanel:recursiveGetChildById("coinCostPanel"):setVisible(false)

	if #charmList == 0 and slot1.id == -1 then
		slot0:clear()
		slot0:addOption("None Unlocked")
		slot0:setCurrentIndex(1)
		slot0:setEnabled(false)
	elseif slot1.id == -1 then
		if #charmList == 0 then
			slot0:clear()
			slot0:addOption("None Unlocked")
			slot0:setCurrentIndex(1)
			slot0:setEnabled(false)

			return
		elseif uv1 == 0 and uv0 < 4 then
			slot0:clear()
			slot0:addOption("?")
			slot0:setCurrentIndex(1)
			slot0:setEnabled(false)

			return
		end

		charmListUnlocked = {}

		slot0:clear()

		for slot6, slot7 in pairs(charmList) do
			if slot7.creatureId == 0 then
				table.insert(charmListUnlocked, slot7)
				slot0:addOption(slot7.name, slot7)
			end
		end

		if #charmListUnlocked == 0 then
			slot0:clear()
			slot0:addOption("None Unlocked")
			slot0:setEnabled(false)
		else
			slot0:setEnabled(true)

			slot3 = VisibleCyclopediaPanel:recursiveGetChildById("selectAssignButton")

			slot3:setVisible(true)
			slot3:setEnabled(true)

			slot4 = VisibleCyclopediaPanel:recursiveGetChildById("selectClearButton")

			slot4:setVisible(false)
			slot4:setEnabled(false)

			slot5 = slot0:getCurrentOption()
			slot6 = g_things.getMonsterList()[uv2]

			function slot3.onClick()
				Bestiary.onApplyCharm(uv1[1], uv0:getCurrentOption().data, uv2)
			end
		end
	elseif slot1.id > -1 then
		charmListUnlocked = {}
		slot6 = "?"

		slot0:removeOption(slot6)

		for slot6, slot7 in pairs(charmList) do
			if slot7.creatureId == uv2 then
				table.insert(charmListUnlocked, slot7)
				slot0:addOption(slot7.name, slot7)
			end
		end

		slot0:setCurrentIndex(1)
		slot0:setEnabled(false)

		if slot0:getCurrentOption() then
			slot4 = VisibleCyclopediaPanel:recursiveGetChildById("charm0")

			if uv1 == 1 then
				slot4 = VisibleCyclopediaPanel:recursiveGetChildById("charm1")
			end

			slot4:recursiveGetChildById("charmImage"):setImageSource("/images/game/cyclopedia/monster-bonus-effects/monster-bonus-effects-" .. slot1.id)
		end

		slot4 = VisibleCyclopediaPanel:recursiveGetChildById("selectAssignButton")

		slot4:setVisible(false)
		slot4:setEnabled(false)

		slot5 = VisibleCyclopediaPanel:recursiveGetChildById("selectClearButton")

		slot5:setVisible(true)
		slot5:setEnabled(true)

		slot6 = VisibleCyclopediaPanel:recursiveGetChildById("coinCostPanel")

		slot6:setVisible(true)

		slot7 = g_things.getMonsterList()[uv2]

		function slot5.onClick()
			Bestiary.onRemoveCharm(uv0[1], uv1, uv2)
		end

		slot6:getChildById("coinCost"):setText(comma_value(Charm:getCharmCost(slot1.id)))
	end
end
