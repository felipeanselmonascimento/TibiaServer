local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4 = 0

function init()
	var_0_0 = g_ui.displayUI("boss_health")

	var_0_0:hide()
	connect(g_game, {
		onMonsterHealth = onMonsterHealth,
		onMonsterHealthHide = onMonsterHealthHide,
		onGameStart = hide,
		onGameEnd = hide
	})
	connect(Creature, {
		onIconEffectChange = onIconEffectChange
	})
end

function terminate()
	if var_0_1 then
		removeEvent(var_0_1)

		var_0_1 = nil
	end

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	if var_0_2 then
		var_0_2:cancel()

		var_0_2 = nil
	end

	disconnect(g_game, {
		onMonsterHealth = onMonsterHealth,
		onMonsterHealthHide = onMonsterHealthHide,
		onGameStart = hide,
		onGameEnd = hide
	})
	disconnect(Creature, {
		onIconEffectChange = onIconEffectChange
	})
end

function toggle()
	if var_0_0:isVisible() then
		var_0_0:hide()
	else
		var_0_0:show()
	end
end

function show()
	var_0_0:show()
end

function hide()
	var_0_0:hide()

	var_0_3 = nil

	if var_0_1 then
		removeEvent(var_0_1)

		var_0_1 = nil
	end

	if var_0_2 then
		removeEvent(var_0_2)

		var_0_2 = nil
	end

	var_0_4 = 0
end

function decrementBossHealth()
	if var_0_4 > 0 then
		var_0_4 = var_0_4 - 1

		local var_6_0 = var_0_4
		local var_6_1 = getActiveBar()
		local var_6_2 = var_6_1 and var_6_1:recursiveGetChildById("timeLabel")

		if var_6_2 then
			if var_6_0 > 0 then
				var_6_2:setText(os.date("%M:%S", var_6_0))
			else
				var_6_2:setText("")
			end
		end
	end
end

local var_0_5 = {
	"bloodHealthBar",
	"orshabaalHealthBar",
	"ghazbaranHealthBar",
	"zuralurkHealthBar",
	"necroluneHealthBar",
	"nocturniaHealthBar",
	"sereneNocturniaHealthBar"
}
local var_0_6 = {
	["serene nocturnia"] = "sereneNocturniaHealthBar",
	["merciless nocturnia"] = "nocturniaHealthBar",
	necrolune = "necroluneHealthBar",
	zuralurk = "zuralurkHealthBar",
	ghazbaran = "ghazbaranHealthBar",
	orshabaal = "orshabaalHealthBar"
}
local var_0_7 = "bloodHealthBar"

function switchHealthBar(arg_7_0)
	local var_7_0 = string.lower(arg_7_0)

	var_0_7 = var_0_6[var_7_0] or "bloodHealthBar"

	for iter_7_0, iter_7_1 in ipairs(var_0_5) do
		local var_7_1 = var_0_0:getChildById(iter_7_1)

		if var_7_1 then
			var_7_1:setVisible(iter_7_1 == var_0_7)
		end
	end
end

function getActiveBar()
	return var_0_0:getChildById(var_0_7)
end

function onMonsterHealth(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	local var_9_0 = g_things.getMonsterList()[arg_9_0]

	if var_0_1 then
		removeEvent(var_0_1)

		var_0_1 = nil
		var_0_4 = 0
	end

	if not var_9_0 then
		return
	end

	show()

	local var_9_1 = string.capitalize(var_9_0[1])

	var_0_3 = var_9_1

	switchHealthBar(var_9_1)

	local var_9_2 = getActiveBar()

	var_9_2:recursiveGetChildById("nameLabel"):setText(var_9_1)

	local var_9_3 = var_9_2:recursiveGetChildById("outfit")

	if var_9_3 then
		var_9_3:setOutfit({
			type = var_9_0[2],
			auxType = var_9_0[3],
			head = var_9_0[4],
			body = var_9_0[5],
			legs = var_9_0[6],
			feet = var_9_0[7],
			addons = var_9_0[8]
		})
	end

	local var_9_4 = arg_9_1 / arg_9_2 * 100

	var_9_2:recursiveGetChildById("monsterLife"):setPercent(var_9_4)
	var_9_2:recursiveGetChildById("healthLabel"):setText(string.format("%.2f%%", var_9_4))

	var_0_4 = arg_9_3
	var_0_1 = cycleEvent(decrementBossHealth, 1000)

	local var_9_5 = var_0_4
	local var_9_6 = var_9_2:recursiveGetChildById("timeLabel")

	if var_9_6 then
		if var_9_5 > 0 then
			var_9_6:setText(os.date("%M:%S", var_9_5))
		else
			var_9_6:setText("")
		end
	end
end

function onMonsterHealthHide(arg_10_0)
	if var_0_1 then
		removeEvent(var_0_1)

		var_0_1 = nil
		var_0_4 = 0
	end

	if arg_10_0 then
		hide()

		return
	end

	var_0_1 = scheduleEvent(hide, 100)
end

function onIconEffectChange(arg_11_0, arg_11_1)
	if not arg_11_0 or not arg_11_0:isMonster() then
		return
	end

	if not var_0_3 or string.lower(arg_11_0:getName()) ~= string.lower(var_0_3) then
		return
	end

	local var_11_0 = getActiveBar()

	if not var_11_0 or not var_11_0:isVisible() then
		return
	end

	local var_11_1 = var_11_0:recursiveGetChildById("damageElements")

	if not var_11_1 then
		return
	end

	var_11_1:destroyChildren()

	if not arg_11_1 or #arg_11_1 == 0 then
		return
	end

	local var_11_2 = {
		[57] = "01",
		[54] = "02",
		[58] = "00",
		[59] = "09",
		[55] = "10",
		[56] = "11"
	}

	for iter_11_0, iter_11_1 in ipairs(arg_11_1) do
		if var_11_2[iter_11_1.id] then
			g_ui.createWidget("BossDamageElementIcon", var_11_1):setImageSource("/images/arcs/conditions/player-state-flags-" .. var_11_2[iter_11_1.id])
		end
	end
end
