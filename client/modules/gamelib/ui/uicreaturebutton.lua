UICreatureButton = extends(UIWidget, "UICreatureButton")

local var_0_0 = {
	onIdle = {
		hovered = "#f7f7f7",
		notHovered = "#afafaf"
	},
	onTargeted = {
		hovered = "#f7a3a3",
		notHovered = "#df3f3f"
	},
	onFollowed = {
		hovered = "#b3f7b3",
		notHovered = "#3fdf3f"
	}
}
local var_0_1 = {}

table.insert(var_0_1, {
	percentAbove = 94,
	color = "#00C000"
})
table.insert(var_0_1, {
	percentAbove = 59,
	color = "#60c060"
})
table.insert(var_0_1, {
	percentAbove = 29,
	color = "#c0c000"
})
table.insert(var_0_1, {
	percentAbove = 9,
	color = "#c03030"
})
table.insert(var_0_1, {
	percentAbove = 3,
	color = "#c00000"
})
table.insert(var_0_1, {
	percentAbove = -1,
	color = "#600000"
})

function UICreatureButton.create()
	local var_1_0 = UICreatureButton.internalCreate()

	var_1_0:setFocusable(false)

	var_1_0.creature = nil
	var_1_0.isHovered = false

	return var_1_0
end

function UICreatureButton.setCreature(arg_2_0, arg_2_1)
	arg_2_0.creature = arg_2_1
end

function UICreatureButton.getCreature(arg_3_0)
	return arg_3_0.creature
end

function UICreatureButton.getCreatureId(arg_4_0)
	return arg_4_0.creature:getId()
end

function UICreatureButton.setup(arg_5_0, arg_5_1)
	arg_5_0.lifeBarWidget = arg_5_0:getChildById("lifeBar")
	arg_5_0.manaBarWidget = arg_5_0:getChildById("manaBar")
	arg_5_0.creatureWidget = arg_5_0:getChildById("creature")
	arg_5_0.labelWidget = arg_5_0:getChildById("label")
	arg_5_0.skullWidget = arg_5_0:getChildById("skull")
	arg_5_0.emblemWidget = arg_5_0:getChildById("emblem")
	arg_5_0.monster1Widget = arg_5_0:getChildById("monster1")
	arg_5_0.monster2Widget = arg_5_0:getChildById("monster2")
	arg_5_0.monster3Widget = arg_5_0:getChildById("monster3")
	arg_5_0.monster4Widget = arg_5_0:getChildById("monster4")
	arg_5_0.monster5Widget = arg_5_0:getChildById("monster5")
	arg_5_0.creatureIcons = {}
end

function UICreatureButton.update(arg_6_0)
	local var_6_0 = var_0_0.onIdle
	local var_6_1 = false

	if arg_6_0.creature == g_game.getAttackingCreature() then
		var_6_0 = var_0_0.onTargeted
	elseif arg_6_0.creature == g_game.getFollowingCreature() then
		var_6_0 = var_0_0.onFollowed
	end

	var_6_0 = arg_6_0.isHovered and var_6_0.hovered or var_6_0.notHovered

	if arg_6_0.color == var_6_0 then
		return
	end

	arg_6_0.color = var_6_0

	if var_6_0 ~= var_0_0.onIdle.notHovered then
		arg_6_0.creatureWidget:setBorderWidth(1)
		arg_6_0.creatureWidget:setBorderColor(var_6_0)
		arg_6_0.labelWidget:setColor(var_6_0)
	else
		arg_6_0.creatureWidget:setBorderWidth(0)
		arg_6_0.labelWidget:setColor(var_6_0)
	end
end

function UICreatureButton.creatureSetup(arg_7_0, arg_7_1)
	if arg_7_0.creature ~= arg_7_1 then
		arg_7_0.creature = arg_7_1

		arg_7_0.creatureWidget:setCreature(arg_7_1)

		local var_7_0 = arg_7_1:getName()

		if #var_7_0 > 14 then
			arg_7_0.labelWidget:setText(var_7_0:sub(1, 14) .. "...")
			arg_7_0.labelWidget:setTooltip(var_7_0)
		else
			arg_7_0.labelWidget:setText(var_7_0)
			arg_7_0.labelWidget:removeTooltip()
		end
	end

	arg_7_0:updateLifeBarPercent()
	arg_7_0:updateManaBarPercent()
	arg_7_0:updateSkull()
	arg_7_0:updateEmblem()
	arg_7_0:updateIcons()
	arg_7_0:update()
end

function UICreatureButton.updateSkull(arg_8_0)
	if not arg_8_0.creature then
		return
	end

	local var_8_0 = arg_8_0.creature:getSkull()

	if var_8_0 == arg_8_0.skullId then
		return
	end

	arg_8_0.skullId = var_8_0

	if var_8_0 ~= SkullNone then
		local var_8_1 = getSkullImagePath(var_8_0)

		arg_8_0.skullWidget:setImageSource(var_8_1)
		arg_8_0.skullWidget:setHeight(11)
		arg_8_0.skullWidget:setWidth(11)
	else
		arg_8_0.skullWidget:setWidth(0)
	end
end

function UICreatureButton.updateEmblem(arg_9_0)
	if not arg_9_0.creature then
		return
	end

	local var_9_0 = arg_9_0.creature:getEmblem()

	if arg_9_0.emblemId == var_9_0 then
		return
	end

	arg_9_0.emblemId = var_9_0

	if var_9_0 ~= EmblemNone then
		local var_9_1 = getEmblemImagePath(var_9_0)

		arg_9_0.emblemWidget:setImageSource(var_9_1)
	else
		arg_9_0.emblemWidget:setWidth(0)
		arg_9_0.emblemWidget:setMarginLeft(0)
	end
end

function UICreatureButton.updateLifeBarPercent(arg_10_0)
	if not arg_10_0.creature then
		return
	end

	local var_10_0 = arg_10_0.creature:getHealthPercent()

	arg_10_0.percent = var_10_0

	arg_10_0.lifeBarWidget:setPercent(var_10_0)

	local var_10_1

	for iter_10_0, iter_10_1 in pairs(var_0_1) do
		if var_10_0 > iter_10_1.percentAbove then
			var_10_1 = iter_10_1.color

			break
		end
	end

	arg_10_0.lifeBarWidget:setBackgroundColor(var_10_1)
end

function UICreatureButton.updateManaBarPercent(arg_11_0)
	if not arg_11_0.creature then
		return
	end

	local var_11_0 = arg_11_0.creature:getManaBarPercent()

	if arg_11_0.percent == var_11_0 then
		return
	end

	arg_11_0.percent = var_11_0

	arg_11_0.manaBarWidget:setPercent(var_11_0)
end

function UICreatureButton.updateIcons(arg_12_0)
	if not arg_12_0.creature then
		return
	end

	if arg_12_0.monster1Widget:getWidth() ~= 0 then
		arg_12_0.monster1Widget:setWidth(0)
		arg_12_0.monster1Widget:setMarginLeft(0)
	end

	if arg_12_0.monster2Widget:getWidth() ~= 0 then
		arg_12_0.monster2Widget:setWidth(0)
		arg_12_0.monster2Widget:setMarginLeft(0)
	end

	if arg_12_0.monster3Widget:getWidth() ~= 0 then
		arg_12_0.monster3Widget:setWidth(0)
		arg_12_0.monster3Widget:setMarginLeft(0)
	end

	if arg_12_0.monster4Widget:getWidth() ~= 0 then
		arg_12_0.monster4Widget:setWidth(0)
		arg_12_0.monster4Widget:setMarginLeft(0)
	end

	if table.compare(arg_12_0.creature:getIcons(), arg_12_0.creatureIcons) then
		return
	end

	arg_12_0.creatureIcons = arg_12_0.creature:getIcons()

	if #arg_12_0.creature:getIcons() == 0 then
		return
	end

	if not arg_12_0.creature:isMonster() then
		return
	end

	local var_12_0 = 0

	for iter_12_0, iter_12_1 in pairs(arg_12_0.creature:getIcons()) do
		local var_12_1 = "/images/game/icons/" .. (iter_12_1.modification and "modifications" or "quests") .. "/" .. iter_12_1.id

		var_12_0 = var_12_0 + 1

		if var_12_0 == 1 then
			arg_12_0.monster1Widget:setImageSource(var_12_1)
		elseif var_12_0 == 2 then
			arg_12_0.monster2Widget:setImageSource(var_12_1)
		elseif var_12_0 == 3 then
			arg_12_0.monster3Widget:setImageSource(var_12_1)
		elseif var_12_0 == 4 then
			arg_12_0.monster4Widget:setImageSource(var_12_1)
		end

		if var_12_0 > 4 then
			break
		end
	end
end
