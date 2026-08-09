unjustifiedPointsWindow = nil
unjustifiedPointsButton = nil
contentsPanel = nil
openPvpSituationsLabel = nil
currentSkullWidget = nil
skullTimeLabel = nil
dayProgressBar = nil
weekProgressBar = nil
monthProgressBar = nil
daySkullWidget = nil
weekSkullWidget = nil
monthSkullWidget = nil

function init()
	connect(g_game, {
		onGameStart = online,
		onUnjustifiedPointsChange = onUnjustifiedPointsChange,
		onOpenPvpSituationsChange = onOpenPvpSituationsChange
	})
	connect(LocalPlayer, {
		onSkullChange = onSkullChange
	})

	unjustifiedPointsButton = modules.client_topmenu.addRightGameToggleButton("unjustifiedPointsButton", tr("Unjustified Points"), "/images/icons/icon-unjustified-points-widget", toggle)
	unjustifiedPointsWindow = g_ui.loadUI("unjustifiedpoints", m_interface.getRightPanel())

	unjustifiedPointsWindow:disableResize()
	unjustifiedPointsWindow:setup()
	unjustifiedPointsWindow:hide()
	unjustifiedPointsWindow:setOn(false)

	contentsPanel = unjustifiedPointsWindow:getChildById("contentsPanel")
	openPvpSituationsLabel = contentsPanel:getChildById("openPvpSituationsLabel")
	currentSkullWidget = contentsPanel:getChildById("currentSkullWidget")
	skullTimeLabel = contentsPanel:getChildById("skullTimeLabel")
	dayProgressBar = contentsPanel:getChildById("dayProgressBar")
	weekProgressBar = contentsPanel:getChildById("weekProgressBar")
	monthProgressBar = contentsPanel:getChildById("monthProgressBar")
	daySkullWidget = contentsPanel:getChildById("daySkullWidget")
	weekSkullWidget = contentsPanel:getChildById("weekSkullWidget")
	monthSkullWidget = contentsPanel:getChildById("monthSkullWidget")

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onUnjustifiedPointsChange = onUnjustifiedPointsChange,
		onOpenPvpSituationsChange = onOpenPvpSituationsChange
	})
	disconnect(LocalPlayer, {
		onSkullChange = onSkullChange
	})
	unjustifiedPointsWindow:destroy()
	unjustifiedPointsButton:destroy()
end

function onMiniWindowClose()
	unjustifiedPointsButton:setOn(false)
	modules.game_sidebuttons.setButtonVisible("unjustifiedPoinsWidget", false)
end

function toggle()
	if unjustifiedPointsButton:isOn() then
		unjustifiedPointsWindow:close()
		unjustifiedPointsButton:setOn(false)
	else
		unjustifiedPointsWindow:open()

		if m_interface.addToPanels(unjustifiedPointsWindow) then
			unjustifiedPointsButton:setOn(true)
			unjustifiedPointsWindow:getParent():moveChildToIndex(unjustifiedPointsWindow, #unjustifiedPointsWindow:getParent():getChildren())
		end
	end
end

function online()
	refresh()
end

function refresh()
	local var_6_0 = g_game.getLocalPlayer()
	local var_6_1 = g_game.getUnjustifiedPoints()

	onUnjustifiedPointsChange(var_6_1)
	onSkullChange(var_6_0, var_6_0:getSkull())
	onOpenPvpSituationsChange(g_game.getOpenPvpSituations())
end

function onSkullChange(arg_7_0, arg_7_1)
	if not arg_7_0:isLocalPlayer() then
		return
	end

	if arg_7_1 == SkullRed or arg_7_1 == SkullBlack then
		currentSkullWidget:setIcon(getSkullImagePath(arg_7_1))
		currentSkullWidget:setTooltip("Remaining skull time")
	else
		currentSkullWidget:setIcon("")
		currentSkullWidget:setTooltip("You currently have no red or black skull.")
	end

	daySkullWidget:setIcon(getSkullImagePath(getNextSkullId(arg_7_1)))
	weekSkullWidget:setIcon(getSkullImagePath(getNextSkullId(arg_7_1)))
	monthSkullWidget:setIcon(getSkullImagePath(getNextSkullId(arg_7_1)))
end

function onOpenPvpSituationsChange(arg_8_0)
	openPvpSituationsLabel:setText(arg_8_0)
end

local function var_0_0(arg_9_0)
	local var_9_0 = ""

	if arg_9_0 < 2 then
		local var_9_1 = "/game_cyclopedia/images/ui/mosnter-bar"
	elseif arg_9_0 < 3 then
		local var_9_2 = "/game_cyclopedia/images/ui/mosnter-bar"
	end

	return "alpha"
end

function onUnjustifiedPointsChange(arg_10_0)
	if arg_10_0.skullTime == 0 then
		skullTimeLabel:setTooltip("You currently have no red or black skull.")
	else
		skullTimeLabel:setTooltip("Remaining skull time")
	end

	dayProgressBar:setValue(arg_10_0.killsDay, 0, 100)
	dayProgressBar:setBackgroundColor(var_0_0(arg_10_0.killsDayRemaining))
	dayProgressBar:setTooltip(string.format("UPs gained in 24 h.\n%i kill%s left.", arg_10_0.killsDayRemaining, arg_10_0.killsDayRemaining == 1 and "" or "s"))
	weekProgressBar:setValue(arg_10_0.killsWeek, 0, 100)
	weekProgressBar:setBackgroundColor(var_0_0(arg_10_0.killsWeekRemaining))
	weekProgressBar:setTooltip(string.format("UPs gained in 7 days.\n%i kill%s left.", arg_10_0.killsWeekRemaining, arg_10_0.killsWeekRemaining == 1 and "" or "s"))
	monthProgressBar:setValue(arg_10_0.killsMonth, 0, 100)
	monthProgressBar:setBackgroundColor(var_0_0(arg_10_0.killsMonthRemaining))
	monthProgressBar:setTooltip(string.format("UPs gained in 30 days.\n%i kill%s left.", arg_10_0.killsMonthRemaining, arg_10_0.killsMonthRemaining == 1 and "" or "s"))
end

function move(arg_11_0, arg_11_1, arg_11_2, arg_11_3)
	unjustifiedPointsWindow:setParent(arg_11_0)
	unjustifiedPointsWindow:open()

	if arg_11_3 then
		unjustifiedPointsWindow:setHeight(74)
		unjustifiedPointsWindow:minimize()
	else
		unjustifiedPointsWindow:maximize()
		unjustifiedPointsWindow:setHeight(74)
	end

	return unjustifiedPointsWindow
end
