local var_0_0 = {
	npcTradeOptions = {},
	xpAnalyserWidgetOptions = {},
	unjustifiedPointsOptions = {},
	partyHuntAnalyserOptions = {},
	preyWidgetOptions = {},
	questTrackerWidgetOptions = {},
	bestiaryTrackerWidgetOptions = {},
	battlepassTrackerWidgetOptions = {},
	vipWidgetOptions = {},
	battleListsOptions = {},
	supplyAnalyserWidgetOptions = {},
	bossTrackerWidgetOptions = {},
	sidebarPanelsOptions = {},
	bosstiaryTrackerWidgetOptions = {},
	containersOptions = {},
	damageInputAnalyserWidgetOptions = {},
	deoptSearchWidgetOptions = {},
	spellListWidgetOptions = {},
	huntingSessionAnalyserWidgetOptions = {},
	imbuementTrackerWidgetOptions = {},
	analyticsSelectorOptions = {},
	sidebarWidgetsMangerOptions = {},
	sidebarPanelsMangerOptions = {},
	skillsWidgetOptions = {},
	impactAnalyserWidgetOptions = {},
	lootAnalyserWidgetOptions = {},
	lootTrackerWidgetOptions = {},
	minimapOptions = {},
	horizontalLeftOptions = {},
	horizontalRightOptions = {},
	partyListsOptions = {},
	channelsOpen = {
		{
			channel = 0,
			name = LOCAL_CHAT_NAME
		},
		{
			channel = 0,
			name = SERVER_LOG_NAME
		},
		{
			name = SPELL_CHANNEL_NAME,
			channel = SPELL_CHANNEL_ID
		},
		{
			name = RAID_CHANNEL_NAME,
			channel = RAID_CHANNEL_ID
		}
	}
}

function init(...)
	connect(g_game, {
		onGameStart = onGameStart,
		onEnterGame = onEnterGame
	})
end

function terminate(...)
	disconnect(g_game, {
		onGameStart = onGameStart,
		onEnterGame = onEnterGame
	})
end

function onGameStart()
	loadConfigJson()
	m_interface.onPlayerLoad(var_0_0.sidebarWidgetsMangerOptions)
	scheduleEvent(function()
		modules.game_console.onPlayerLoad()
	end, 1500)
end

function onEnterGame()
	return
end

function resetConfigs()
	var_0_0.npcTradeOptions = {}
	var_0_0.xpAnalyserWidgetOptions = {}
	var_0_0.unjustifiedPointsOptions = {}
	var_0_0.partyHuntAnalyserOptions = {}
	var_0_0.preyWidgetOptions = {}
	var_0_0.questTrackerWidgetOptions = {}
	var_0_0.bestiaryTrackerWidgetOptions = {}
	var_0_0.battlepassTrackerWidgetOptions = {}
	var_0_0.vipWidgetOptions = {}
	var_0_0.battleListsOptions = {}
	var_0_0.partyListsOptions = {}
	var_0_0.supplyAnalyserWidgetOptions = {}
	var_0_0.bossTrackerWidgetOptions = {}
	var_0_0.sidebarPanelsOptions = {}
	var_0_0.bosstiaryTrackerWidgetOptions = {}
	var_0_0.containersOptions = {}
	var_0_0.damageInputAnalyserWidgetOptions = {}
	var_0_0.deoptSearchWidgetOptions = {}
	var_0_0.spellListWidgetOptions = {}
	var_0_0.huntingSessionAnalyserWidgetOptions = {}
	var_0_0.imbuementTrackerWidgetOptions = {}
	var_0_0.analyticsSelectorOptions = {}
	var_0_0.sidebarWidgetsMangerOptions = {}
	var_0_0.sidebarPanelsMangerOptions = {}
	var_0_0.skillsWidgetOptions = {}
	var_0_0.impactAnalyserWidgetOptions = {}
	var_0_0.lootAnalyserWidgetOptions = {}
	var_0_0.lootTrackerWidgetOptions = {}
	var_0_0.minimapOptions = {}
	var_0_0.horizontalLeftOptions = {}
	var_0_0.horizontalRightOptions = {}
	var_0_0.channelsOpen = {
		{
			channel = 0,
			name = LOCAL_CHAT_NAME
		},
		{
			channel = 0,
			name = SERVER_LOG_NAME
		},
		{
			name = SPELL_CHANNEL_NAME,
			channel = SPELL_CHANNEL_ID
		},
		{
			name = RAID_CHANNEL_NAME,
			channel = RAID_CHANNEL_ID
		}
	}
end

local function var_0_1(arg_7_0, arg_7_1)
	for iter_7_0, iter_7_1 in ipairs(arg_7_0) do
		if iter_7_1.type == arg_7_1 then
			return true
		end
	end

	return false
end

local function var_0_2()
	local var_8_0 = {
		{
			type = "miniMap",
			height = 200
		},
		{
			type = "healthInfo",
			height = 32
		},
		{
			type = "inventoryWindow",
			height = 167
		},
		{
			type = "mainButtons",
			height = 136
		}
	}

	if table.empty(var_0_0.sidebarWidgetsMangerOptions) then
		var_0_0.sidebarWidgetsMangerOptions = {
			openWidgetsOrderPerSidebar = {
				var_8_0
			}
		}

		return true
	end

	local function var_8_1(arg_9_0, arg_9_1)
		for iter_9_0, iter_9_1 in pairs(arg_9_1) do
			if iter_9_1.type == arg_9_0 then
				return true
			end
		end

		return false
	end

	if not var_0_0.sidebarWidgetsMangerOptions.openWidgetsOrderPerSidebar then
		var_0_0.sidebarWidgetsMangerOptions.openWidgetsOrderPerSidebar = {}
	end

	if #var_0_0.sidebarWidgetsMangerOptions.openWidgetsOrderPerSidebar == 0 then
		table.insert(var_0_0.sidebarWidgetsMangerOptions.openWidgetsOrderPerSidebar, {})
	end

	local var_8_2 = var_0_0.sidebarWidgetsMangerOptions.openWidgetsOrderPerSidebar[1]

	for iter_8_0, iter_8_1 in pairs(var_8_0) do
		local var_8_3 = false

		for iter_8_2, iter_8_3 in pairs(var_0_0.sidebarWidgetsMangerOptions.openWidgetsOrderPerSidebar) do
			if var_8_1(iter_8_1.type, iter_8_3) then
				var_8_3 = true

				break
			end
		end

		if not var_8_3 and (iter_8_1.type == "inventoryWindow" or iter_8_1.type == "mainButtons") then
			local var_8_4 = {}

			for iter_8_4, iter_8_5 in pairs(iter_8_1) do
				var_8_4[iter_8_4] = iter_8_5
			end

			table.insert(var_8_2, var_8_4)
		end
	end
end

function loadConfigJson()
	local var_10_0 = var_0_0

	if not LoadedPlayer:isLoaded() then
		return
	end

	local var_10_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/sidebars.json"

	if g_resources.fileExists(var_10_1) then
		local var_10_2, var_10_3 = pcall(function()
			return json.decode(g_resources.readFileContents(var_10_1))
		end)

		if not var_10_2 then
			return false
		end

		var_0_0 = var_10_3
	end

	var_0_2()
	m_interface.onLoadHorizontalPanels(var_0_0.horizontalLeftOptions, var_0_0.horizontalRightOptions)
	modules.game_viplist.onPlayerLoad(var_0_0.vipWidgetOptions)
	modules.game_battle.onPlayerLoad(var_0_0.battleListsOptions)
	modules.game_party_list.onPlayerLoad(var_0_0.partyListsOptions)
	modules.game_trackers.onPlayerLoad(var_0_0.bestiaryTrackerWidgetOptions, var_0_0.bossTrackerWidgetOptions, var_0_0.battlepassTrackerWidgetOptions)
end

function saveConfigJson(arg_12_0)
	if not LoadedPlayer:isLoaded() then
		return
	end

	if not arg_12_0 then
		modules.game_battle.onPlayerUnload()

		if modules.game_analyser then
			modules.game_analyser.onPlayerUnload()
		end

		modules.game_minimap.onPlayerUnload()
		modules.game_trackers.onPlayerUnload()
		modules.game_console.onPlayerUnload()
		modules.game_skills.onPlayerUnload()
	end

	local var_12_0 = var_0_0
	local var_12_1 = "/characterdata/" .. LoadedPlayer:getId() .. "/sidebars.json"
	local var_12_2, var_12_3 = pcall(function()
		return json.encode(var_12_0, 2)
	end)

	if not var_12_2 then
		return g_logger.error("Error while saving profile characterdata sidebars. Data won't be saved. Details: " .. var_12_3)
	end

	if var_12_3:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_12_1, var_12_3)
end

function registerBattleWindow(arg_14_0, arg_14_1)
	var_0_0.battleListsOptions[arg_14_0] = arg_14_1
end

function registerPartyWindow(arg_15_0)
	var_0_0.partyListsOptions = arg_15_0
end

function registerHorizontalPanels(arg_16_0, arg_16_1)
	var_0_0.horizontalLeftOptions.contentHeight = arg_16_0
	var_0_0.horizontalRightOptions.contentHeight = arg_16_1
end

function registerSideBarWidgetsManager(arg_17_0)
	var_0_0.sidebarWidgetsMangerOptions = arg_17_0
end

function registerVipListConfig(arg_18_0)
	var_0_0.vipWidgetOptions = arg_18_0
end

function registerMinimapConfig(arg_19_0)
	var_0_0.minimapOptions = arg_19_0
end

function registerSkillWidgetsConfig(arg_20_0)
	var_0_0.skillsWidgetOptions = arg_20_0
end

function registerSpellListConfig(arg_21_0)
	var_0_0.spellListWidgetOptions = arg_21_0
end

function registerImbuementTrackerConfig(arg_22_0)
	var_0_0.imbuementTrackerWidgetOptions = arg_22_0
end

function getMinimapConfig()
	return var_0_0.minimapOptions
end

function getSkillsWidgetConfig()
	return var_0_0.skillsWidgetOptions
end

function getSpellListConfig()
	return var_0_0.spellListWidgetOptions
end

function getImbuementTrackerConfig()
	return var_0_0.imbuementTrackerWidgetOptions
end

function setBestiaryTrackerOptions(arg_27_0)
	var_0_0.bestiaryTrackerWidgetOptions = arg_27_0
end

function setBosstiaryTrackerOptions(arg_28_0)
	var_0_0.bossTrackerWidgetOptions = arg_28_0
end

function setBattlePassTrackerOptions(arg_29_0)
	var_0_0.battlepassTrackerWidgetOptions = arg_29_0
end

function setChannelOptions(arg_30_0)
	var_0_0.channelsOpen = arg_30_0
end

function getChannelOptions()
	return var_0_0.channelsOpen
end
