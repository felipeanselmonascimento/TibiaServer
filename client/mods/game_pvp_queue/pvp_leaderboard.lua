PvpLeaderboard = {
	vocation = 4294967295,
	ranking = 0,
	totalPages = 1,
	currentPage = 1,
	rankings = {},
	availableWorlds = {},
	vocations = {}
}

local function var_0_0(arg_1_0)
	return math.floor(arg_1_0 / 60 / 60)
end

local function var_0_1(arg_2_0)
	return math.floor(arg_2_0 / 60)
end

local function var_0_2(arg_3_0)
	return arg_3_0 % 60
end

local function var_0_3(arg_4_0)
	local var_4_0 = var_0_0(arg_4_0)
	local var_4_1 = var_0_1(arg_4_0)
	local var_4_2 = var_0_2(arg_4_0)

	if var_4_1 > 59 then
		var_4_1 = var_4_1 - var_4_0 * 60
	end

	local var_4_3 = ""

	if var_4_0 > 0 then
		var_4_3 = var_4_3 .. " hours "
	end

	if var_4_1 > 0 then
		var_4_3 = var_4_3 .. var_4_1 .. " minutes"
	elseif var_4_2 > 0 then
		var_4_3 = var_4_2 .. " seconds"
	end

	return var_4_3
end

function PvpLeaderboard.init(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4, arg_5_5, arg_5_6, arg_5_7, arg_5_8, arg_5_9)
	arg_5_0.currentWorld = arg_5_1
	arg_5_0.lastUpdateTime = arg_5_2
	arg_5_0.availableWorlds = arg_5_3
	arg_5_0.currentPage = arg_5_4
	arg_5_0.totalPages = arg_5_5
	arg_5_0.rankings = arg_5_6
	arg_5_0.ranking = arg_5_7
	arg_5_0.vocation = arg_5_9
	arg_5_0.vocations = arg_5_8

	local var_5_0 = PrestigeBattle.highScoresPanel:recursiveGetChildById("vocationBox")

	var_5_0:clearOptions()

	for iter_5_0, iter_5_1 in pairs(arg_5_0.vocations) do
		var_5_0:addOption(iter_5_1, {
			vocationId = iter_5_0
		})

		if iter_5_0 == arg_5_0.vocation then
			var_5_0:setCurrentOption(iter_5_1, false)
		end
	end

	local var_5_1 = 1
	local var_5_2 = PrestigeBattle.highScoresPanel:recursiveGetChildById("worldBox")

	var_5_2:clearOptions()

	local var_5_3 = {}

	for iter_5_2, iter_5_3 in pairs(arg_5_0.availableWorlds) do
		table.insert(var_5_3, {
			id = iter_5_2,
			world = iter_5_3
		})
	end

	table.sort(var_5_3, function(arg_6_0, arg_6_1)
		return arg_6_0.world:lower() < arg_6_1.world:lower()
	end)

	for iter_5_4, iter_5_5 in ipairs(var_5_3) do
		var_5_2:addOption(iter_5_5.world, {
			worldId = iter_5_5.id
		})

		if iter_5_5.world:lower() == arg_5_0.currentWorld:lower() then
			var_5_1 = iter_5_5.id

			var_5_2:setCurrentOption(arg_5_0.currentWorld, false)
		end
	end

	local var_5_4 = PrestigeBattle.highScoresPanel:recursiveGetChildById("rankBox")

	var_5_4:clearOptions()
	var_5_4:addOption("All", {
		rank = 0
	})

	for iter_5_6, iter_5_7 in ipairs(PrestigeRankData) do
		var_5_4:addOption(iter_5_7.name, {
			rank = iter_5_6
		})

		if iter_5_6 == arg_5_0.ranking then
			var_5_4:setCurrentOption(iter_5_7.name, false)
		end
	end

	PrestigeBattle.highScoresPanel:recursiveGetChildById("showOwnRank").onClick = function()
		local var_7_0 = var_5_4:getCurrentOption().data.rank
		local var_7_1 = var_5_0:getCurrentOption().data.vocationId

		g_game.sendPrestigeArenaLeaderboard(var_5_1, 1, true, var_7_0, var_7_1)
	end

	local var_5_5 = PrestigeBattle.highScoresPanel:recursiveGetChildById("rankList")

	var_5_5:destroyChildren()

	local var_5_6 = PrestigeBattle.highScoresPanel:recursiveGetChildById("submitButton")

	function var_5_6.onClick()
		local var_8_0 = var_5_4:getCurrentOption().data.rank
		local var_8_1 = var_5_0:getCurrentOption().data.vocationId

		if #arg_5_0.rankings == 0 then
			g_ui.createWidget("UpdatingRankWidget", var_5_5)
		end

		var_5_6:setEnabled(false)
		g_game.sendPrestigeArenaLeaderboard(var_5_2:getCurrentOption().data.worldId, 1, false, var_8_0, var_8_1)
	end

	var_5_6:setEnabled(true)
	PrestigeBattle.highScoresPanel:recursiveGetChildById("page"):setText(("%d/%d"):format(arg_5_0.currentPage, arg_5_0.totalPages))

	PrestigeBattle.highScoresPanel:recursiveGetChildById("first").onClick = function()
		local var_9_0 = var_5_4:getCurrentOption().data.rank
		local var_9_1 = var_5_0:getCurrentOption().data.vocationId

		g_game.sendPrestigeArenaLeaderboard(var_5_1, 1, false, var_9_0, var_9_1)
	end
	PrestigeBattle.highScoresPanel:recursiveGetChildById("prevButton").onClick = function()
		local var_10_0 = var_5_4:getCurrentOption().data.rank
		local var_10_1 = var_5_0:getCurrentOption().data.vocationId

		g_game.sendPrestigeArenaLeaderboard(var_5_1, math.max(1, arg_5_0.currentPage - 1), false, var_10_0, var_10_1)
	end
	PrestigeBattle.highScoresPanel:recursiveGetChildById("nextButton").onClick = function()
		local var_11_0 = var_5_4:getCurrentOption().data.rank
		local var_11_1 = var_5_0:getCurrentOption().data.vocationId

		g_game.sendPrestigeArenaLeaderboard(var_5_1, math.min(arg_5_0.totalPages, arg_5_0.currentPage + 1), false, var_11_0, var_11_1)
	end
	PrestigeBattle.highScoresPanel:recursiveGetChildById("last").onClick = function()
		local var_12_0 = var_5_4:getCurrentOption().data.rank
		local var_12_1 = var_5_0:getCurrentOption().data.vocationId

		g_game.sendPrestigeArenaLeaderboard(var_5_1, arg_5_0.totalPages, false, var_12_0, var_12_1)
	end

	if #arg_5_0.rankings == 0 then
		g_ui.createWidget("UpdatingRankWidget", var_5_5)
	end

	for iter_5_8, iter_5_9 in pairs(arg_5_0.rankings) do
		local var_5_7 = g_ui.createWidget("PlayerRankWidget", var_5_5)

		var_5_7:setId("rankWidget" .. iter_5_8)

		local var_5_8 = iter_5_9[2] - iter_5_9[1]

		if iter_5_9[2] ~= 1001 and var_5_8 ~= 0 then
			var_5_7.rankPoints:setRichText("[color=" .. (var_5_8 > 0 and "$var-text-cip-color-green" or "$var-text-cip-store-red") .. "](" .. (var_5_8 > 0 and "+ " or "- ") .. math.abs(var_5_8) .. ")[/color]")

			local var_5_9 = "/images/game/ranked-queue/"

			if var_5_8 > 0 then
				var_5_7.infoIcon:setImageSource(var_5_9 .. "icon-arrow-up")
			else
				var_5_7.infoIcon:setImageSource(var_5_9 .. "icon-arrow-down")
			end
		else
			var_5_7.rankPoints:setRichText("")
			var_5_7.infoIcon:setImageSource("/images/game/ranked-queue/icon-none")
		end

		var_5_7.rankPosition:setText(iter_5_9[1])
		var_5_7.name:setText(iter_5_9[4])

		if iter_5_9[3] then
			var_5_7.name:setColor("$var-text-cip-color-green")
			var_5_7.vocation:setColor("$var-text-cip-color-green")
			var_5_7.rankPosition:setColor("$var-text-cip-color-green")
			var_5_7.score:setColor("$var-text-cip-color-green")
			var_5_7.division:setColor("$var-text-cip-color-green")
		end

		var_5_7.vocation:setText(iter_5_9[5])
		var_5_7.world:setText(iter_5_9[8])
		var_5_7.world:setTooltip(iter_5_9[8])
		var_5_7.score:setText(iter_5_9[6])
		var_5_7.division:setText(iter_5_9[7])
		var_5_7:setBackgroundColor(iter_5_8 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd")
	end

	PrestigeBattle.highScoresPanel:recursiveGetChildById("lastUpdate"):setText("Last Update: " .. var_0_3(os.time() - arg_5_0.lastUpdateTime) .. " ago")
end
