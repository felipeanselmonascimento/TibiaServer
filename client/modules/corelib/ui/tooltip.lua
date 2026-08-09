g_tooltip = {}

local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7 = {}
local var_0_8
local var_0_9
local var_0_10
local var_0_11 = math.min
local var_0_12 = math.max
local var_0_13 = math.abs

function checkTooltip()
	if var_0_5 and var_0_0 and not var_0_0:getColoredText() then
		var_0_0:setRichText(var_0_5:getTooltip())
	end
end

local function var_0_14()
	if not var_0_1 or not var_0_1:isVisible() then
		return
	end

	local var_2_0 = {}

	if var_0_1.outfitPanel and var_0_1.outfitPanel:isVisible() then
		var_2_0[1] = var_0_1.outfitPanel.outfitMale
		var_2_0[2] = var_0_1.outfitPanel.outfitFemale
	elseif var_0_1.mountPanel and var_0_1.mountPanel:isVisible() then
		var_2_0[1] = var_0_1.mountPanel.outfit
	end

	for iter_2_0, iter_2_1 in ipairs(var_2_0) do
		if iter_2_1 then
			local var_2_1 = iter_2_1:getDirection() + 1

			if var_2_1 > Directions.West then
				var_2_1 = Directions.North
			end

			iter_2_1:setDirection(var_2_1)
		end
	end
end

local function var_0_15()
	if var_0_6 then
		removeEvent(var_0_6)

		var_0_6 = nil
	end

	var_0_6 = cycleEvent(var_0_14, 2000)
end

local function var_0_16()
	if var_0_6 then
		removeEvent(var_0_6)

		var_0_6 = nil
	end
end

local var_0_17

local function var_0_18()
	if var_0_17 then
		return
	end

	var_0_17 = {}

	if not SpellInfo or not SpellIcons then
		return
	end

	for iter_5_0, iter_5_1 in pairs(SpellInfo) do
		for iter_5_2, iter_5_3 in pairs(iter_5_1) do
			if iter_5_3.id and iter_5_3.icon and SpellIcons[iter_5_3.icon] then
				local var_5_0 = SpellIcons[iter_5_3.icon][2]

				if var_5_0 and var_5_0 ~= iter_5_3.id then
					var_0_17[iter_5_3.id] = var_5_0
				end
			end
		end
	end
end

local function var_0_19()
	if var_0_9 then
		return true
	end

	local var_6_0 = "/mods/game_cyclopedia/classes/magical_archive/spells-preview.json"

	if not g_resources.fileExists(var_6_0) then
		return false
	end

	local var_6_1, var_6_2 = pcall(function()
		return json.decode(g_resources.readFileContents(var_6_0))
	end)

	if var_6_1 and var_6_2 then
		var_0_9 = var_6_2

		if MagicalArchive then
			MagicalArchive.previewData = var_6_2
		end

		var_0_18()

		return true
	end

	return false
end

local function var_0_20(arg_8_0)
	if not var_0_19() then
		return nil
	end

	local var_8_0 = var_0_9[tostring(arg_8_0)]

	if var_8_0 then
		return var_8_0
	end

	local var_8_1 = var_0_17 and var_0_17[arg_8_0]

	if var_8_1 then
		return var_0_9[tostring(var_8_1)]
	end

	return nil
end

local function var_0_21()
	for iter_9_0 = 1, #var_0_7 do
		removeEvent(var_0_7[iter_9_0])

		var_0_7[iter_9_0] = nil
	end

	var_0_7 = {}

	removeEvent(var_0_8)

	var_0_8 = nil
end

local function var_0_22(arg_10_0)
	var_0_21()

	if not var_0_2 then
		return
	end

	local var_10_0 = var_0_2.previewWidget

	if not var_10_0 then
		return
	end

	var_10_0:clearAll()

	local var_10_1 = arg_10_0.timestamps or {}
	local var_10_2 = arg_10_0.initActions or {}

	if #var_10_1 == 0 and #var_10_2 == 0 then
		return
	end

	local var_10_3 = 0
	local var_10_4 = 0
	local var_10_5 = 0
	local var_10_6 = 0
	local var_10_7 = 0
	local var_10_8 = 0
	local var_10_9 = 0
	local var_10_10 = 0
	local var_10_11 = false

	for iter_10_0, iter_10_1 in ipairs(var_10_1) do
		local var_10_12 = iter_10_1.timestamp or 0

		if var_10_10 < var_10_12 then
			var_10_10 = var_10_12
		end

		for iter_10_2, iter_10_3 in ipairs(iter_10_1.actions) do
			local var_10_13 = iter_10_3.x or 0
			local var_10_14 = iter_10_3.y or 0

			var_10_3 = var_0_11(var_10_3, var_10_13)
			var_10_4 = var_0_11(var_10_4, var_10_14)
			var_10_5 = var_0_12(var_10_5, var_10_13)
			var_10_6 = var_0_12(var_10_6, var_10_14)
			var_10_7 = var_10_7 + var_10_13
			var_10_8 = var_10_8 + var_10_14
			var_10_9 = var_10_9 + 1

			if not var_10_11 and iter_10_3.action == "objecttype" then
				var_10_11 = true
			end
		end
	end

	for iter_10_4, iter_10_5 in ipairs(var_10_2) do
		local var_10_15 = iter_10_5.x or 0
		local var_10_16 = iter_10_5.y or 0

		var_10_3 = var_0_11(var_10_3, var_10_15)
		var_10_4 = var_0_11(var_10_4, var_10_16)
		var_10_5 = var_0_12(var_10_5, var_10_15)
		var_10_6 = var_0_12(var_10_6, var_10_16)
		var_10_7 = var_10_7 + var_10_15
		var_10_8 = var_10_8 + var_10_16
		var_10_9 = var_10_9 + 1
	end

	var_10_0:setGridBounds(var_10_3 - 1, var_10_4 - 1, var_10_5 + 1, var_10_6 + 1)

	local var_10_17 = g_game.getLocalPlayer()

	if var_10_17 then
		var_10_0:setPlayerOutfit(var_10_17:getOutfit())
	end

	if var_10_9 > 0 then
		local var_10_18 = var_10_7 / var_10_9
		local var_10_19 = var_10_8 / var_10_9

		if var_0_13(var_10_18) >= var_0_13(var_10_19) then
			var_10_0:setPlayerDirection(var_10_18 > 0 and 1 or var_10_18 < 0 and 3 or 2)
		else
			var_10_0:setPlayerDirection(var_10_19 > 0 and 2 or 0)
		end
	end

	for iter_10_6, iter_10_7 in ipairs(var_10_2) do
		if iter_10_7.action == "target" then
			var_10_0:setTargetPosition(iter_10_7.x, iter_10_7.y)
		end
	end

	for iter_10_8, iter_10_9 in ipairs(var_10_1) do
		local var_10_20 = iter_10_9.timestamp or 0
		local var_10_21 = iter_10_9.actions

		var_0_7[#var_0_7 + 1] = scheduleEvent(function()
			if not var_0_2 or not var_0_2:isVisible() then
				return
			end

			local var_11_0 = var_0_2.previewWidget

			if not var_11_0 then
				return
			end

			for iter_11_0, iter_11_1 in ipairs(var_10_21) do
				local var_11_1 = iter_11_1.action

				if var_11_1 == "fieldEffect" then
					var_11_0:addEffect(iter_11_1.x, iter_11_1.y, iter_11_1.effectID)
				elseif var_11_1 == "missile" then
					var_11_0:addMissile(iter_11_1.missileID, 0, 0, iter_11_1.x, iter_11_1.y)
				elseif var_11_1 == "objecttype" then
					var_11_0:addObject(iter_11_1.x, iter_11_1.y, iter_11_1.objecttypeID)
				elseif var_11_1 == "clearField" then
					var_11_0:removeObject(iter_11_1.x, iter_11_1.y, iter_11_1.objecttypeID)
				end
			end
		end, var_10_20)
	end

	local var_10_22 = var_10_11 and 3000 or 1000

	var_0_8 = scheduleEvent(function()
		var_0_22(arg_10_0)
	end, var_10_10 + var_10_22 + 2000)
end

local function var_0_23(arg_13_0)
	if var_0_3 and var_0_3:isVisible() then
		local var_13_0 = g_window.getMousePosition()
		local var_13_1 = g_window.getSize()
		local var_13_2 = var_0_3:getWidth()
		local var_13_3 = var_0_3:getHeight()
		local var_13_4 = var_13_0.x - math.floor(var_13_2 / 2)
		local var_13_5 = var_0_3:getY()

		if var_13_4 < 4 then
			var_13_4 = 4
		end

		if var_13_4 + var_13_2 > var_13_1.width - 4 then
			var_13_4 = var_13_1.width - var_13_2 - 4
		end

		var_0_3:setPosition({
			x = var_13_4,
			y = var_13_5
		})

		return
	end

	local var_13_6 = var_0_0

	if var_0_2 and var_0_2:isVisible() then
		var_13_6 = var_0_2
	elseif var_0_1 and var_0_1:isVisible() then
		var_13_6 = var_0_1
	end

	if not arg_13_0 and (not var_13_6:isVisible() or var_13_6:getOpacity() < 0.1) then
		return
	end

	local var_13_7 = g_window.getMousePosition()
	local var_13_8 = g_window.getSize()
	local var_13_9 = var_13_6:getSize()

	var_13_7.x = var_13_7.x + 1
	var_13_7.y = var_13_7.y + 1

	if var_13_8.width - (var_13_7.x + var_13_9.width) < 10 then
		var_13_7.x = var_13_7.x - var_13_9.width - 3
	else
		var_13_7.x = var_13_7.x + 10
	end

	if var_13_8.height - (var_13_7.y + var_13_9.height) < 10 then
		var_13_7.y = var_13_7.y - var_13_9.height - 3
	else
		var_13_7.y = var_13_7.y + 10
	end

	var_0_0:setPosition(var_13_7)
	var_0_1:setPosition(var_13_7)

	if var_0_2 then
		var_0_2:setPosition(var_13_7)
	end
end

function displayScheduledTooltip(arg_14_0)
	if not var_0_5 or var_0_5 ~= arg_14_0 then
		return
	end

	if var_0_0 and var_0_0:isVisible() then
		return
	end

	if var_0_1 and var_0_1:isVisible() then
		return
	end

	if var_0_2 and var_0_2:isVisible() then
		return
	end

	if var_0_3 and var_0_3:isVisible() then
		return
	end

	g_tooltip.display(arg_14_0)
end

local function var_0_24(arg_15_0)
	return arg_15_0.tooltip or arg_15_0.itemId or arg_15_0.outfitMaleId or arg_15_0.mountId or arg_15_0.auraId or arg_15_0.spellPreviewData or arg_15_0.spellPreviewSpellId or arg_15_0.imageTooltipPath
end

local function var_0_25(arg_16_0, arg_16_1)
	if arg_16_1 then
		if var_0_24(arg_16_0) and not g_mouse.isPressed() then
			if arg_16_0.tooltipDelayed then
				removeEvent(var_0_10)

				var_0_10 = scheduleEvent(function()
					var_0_10 = nil

					displayScheduledTooltip(arg_16_0)
				end, 700)
			else
				g_tooltip.display(arg_16_0)
			end

			var_0_5 = arg_16_0
		end
	elseif arg_16_0 == var_0_5 then
		removeEvent(var_0_10)

		var_0_10 = nil

		g_tooltip.hide()

		var_0_5 = nil
	end

	if not var_0_24(arg_16_0) then
		removeEvent(var_0_10)

		var_0_10 = nil

		g_tooltip.hide()

		var_0_5 = nil
	end
end

local function var_0_26(arg_18_0, arg_18_1, arg_18_2)
	if arg_18_2.tooltip then
		arg_18_0.tooltip = arg_18_2.tooltip
	end

	if arg_18_2["tooltip-font"] then
		arg_18_0.tooltipFont = tovar(arg_18_2["tooltip-font"])
	end

	if arg_18_2["tooltip-delayed"] then
		arg_18_0.tooltipDelayed = arg_18_2["tooltip-delayed"]
	end

	if arg_18_2["tooltip-side"] then
		arg_18_0.tooltipSide = arg_18_2["tooltip-side"]
	end

	if arg_18_2["tooltip-pos"] then
		arg_18_0.tooltipPos = arg_18_2["tooltip-pos"]
	end
end

function g_tooltip.onWidgetStyleApply(arg_19_0, arg_19_1, arg_19_2)
	var_0_26(arg_19_0, arg_19_1, arg_19_2)
end

function g_tooltip.onWidgetHoverChange(arg_20_0, arg_20_1)
	var_0_25(arg_20_0, arg_20_1)
end

local function var_0_27(arg_21_0)
	var_0_1.nameLabel:setText(arg_21_0.tooltip or "")
	var_0_1:show()
	var_0_1:raise()
	var_0_1:enable()

	local var_21_0 = var_0_1.nameLabel:getWidth() + 64

	var_0_1:setWidth(var_0_12(var_21_0, 157))

	local var_21_1 = var_0_1.nameLabel:getHeight()
	local var_21_2 = var_21_1 > 14 and var_21_1 - 14 or 0

	var_0_1:setHeight(119 + var_21_2)
	g_effects.fadeIn(var_0_1, 200)
	var_0_23(true)
	connect(rootWidget, {
		onMouseMove = var_0_23
	})
end

local function var_0_28(arg_22_0)
	if not var_0_3 then
		return false
	end

	if not arg_22_0.tooltipSide then
		return false
	end

	local var_22_0 = arg_22_0.tooltip

	if not var_22_0 or type(var_22_0) == "string" and var_22_0:len() == 0 then
		return false
	end

	var_0_3:setImageSource("/images/ui/entergame/ntextedit")
	var_0_3:setImageBorder(6)

	local var_22_1 = var_0_3:getChildById("barTooltipLabel")

	var_22_1:setTextWrap(false)
	var_22_1:setWidth(2000)
	var_0_3:setWidth(2000)
	var_22_1:setText(var_22_0)

	local var_22_2 = var_22_1:getTextSize()
	local var_22_3 = 24
	local var_22_4 = 20
	local var_22_5 = 420
	local var_22_6 = g_window.getSize()
	local var_22_7 = math.floor(var_22_6.width * 0.45)

	if var_22_7 < var_22_5 then
		var_22_5 = var_22_7
	end

	local var_22_8 = var_22_2.width + var_22_3

	if var_22_5 < var_22_8 then
		var_22_8 = var_22_5
	end

	var_22_1:setTextWrap(true)
	var_0_3:setWidth(var_22_8)
	var_22_1:setWidth(var_22_8 - var_22_3)

	local var_22_9 = var_22_1:getTextSize().height + var_22_4

	var_0_3:setHeight(var_22_9)

	local var_22_10 = g_window.getMousePosition()
	local var_22_11 = arg_22_0:getY()
	local var_22_12 = var_0_3:getWidth()
	local var_22_13 = var_0_3:getHeight()
	local var_22_14 = var_22_10.x - math.floor(var_22_12 / 2)
	local var_22_15 = var_22_11 - var_22_13 - 13

	if arg_22_0.tooltipPos then
		local var_22_16, var_22_17 = arg_22_0.tooltipPos:match("([%-]?%d+)%s+([%-]?%d+)")

		if var_22_16 and var_22_17 then
			var_22_14 = var_22_14 + tonumber(var_22_16)
			var_22_15 = var_22_15 + tonumber(var_22_17)
		end
	end

	if var_22_14 < 4 then
		var_22_14 = 4
	end

	if var_22_14 + var_22_12 > var_22_6.width - 4 then
		var_22_14 = var_22_6.width - var_22_12 - 4
	end

	if var_22_15 < 4 then
		var_22_15 = var_22_11 + arg_22_0:getHeight() + 8
	end

	var_0_3:setPosition({
		x = var_22_14,
		y = var_22_15
	})
	var_0_3:show()
	var_0_3:raise()
	var_0_3:enable()
	g_effects.fadeIn(var_0_3, 150)
	connect(rootWidget, {
		onMouseMove = var_0_23
	})

	return true
end

function g_tooltip.init()
	connect(UIWidget, {
		onStyleApply = var_0_26,
		onHoverChange = var_0_25
	})
	addEvent(function()
		var_0_0 = g_ui.createWidget("UILabel", rootWidget)

		var_0_0:setId("toolTip")
		var_0_0:setBackgroundColor("#c0c0c0")
		var_0_0:setTextAlign(AlignNone)
		var_0_0:setTextOffset(topoint(3 .. " " .. 2))
		var_0_0:hide()

		var_0_1 = g_ui.createWidget("TooltipItem2", rootWidget)

		var_0_1:hide()

		var_0_2 = g_ui.createWidget("TooltipSpellPreview", rootWidget)

		var_0_2:hide()

		var_0_3 = g_ui.createWidget("UIWidget", rootWidget)

		var_0_3:setId("barTooltip")
		var_0_3:setPhantom(true)
		var_0_3:setImageSource("/images/ui/entergame/ntextedit")
		var_0_3:setImageBorder(6)
		var_0_3:hide()

		local var_24_0 = g_ui.createWidget("UILabel", var_0_3)

		var_24_0:setId("barTooltipLabel")
		var_24_0:setFont("rajdhani-semibold-18")
		var_24_0:setColor("#b0b0b0")
		var_24_0:setTextAlign(AlignCenter)
		var_24_0:setTextAutoResize(true)
		var_24_0:setTextWrap(true)
		var_24_0:setPhantom(true)
		var_24_0:setShadow(true)
		var_24_0:setShadowColor("#000000")
		var_24_0:setShadowOffset(topoint("1 1"))
		var_24_0:setShadowOpacity(0.5)
		var_24_0:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_24_0:addAnchor(AnchorRight, "parent", AnchorRight)
		var_24_0:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_24_0:setMarginLeft(12)
		var_24_0:setMarginRight(12)
	end)
	cycleEvent(function()
		checkTooltip()
	end, 100)
end

function g_tooltip.terminate()
	disconnect(UIWidget, {
		onStyleApply = var_0_26,
		onHoverChange = var_0_25
	})
	var_0_21()
	removeEvent(var_0_10)

	var_0_10 = nil
	var_0_9 = nil
	var_0_17 = nil
	var_0_5 = nil

	var_0_0:destroy()

	var_0_0 = nil

	if var_0_3 then
		var_0_3:destroy()

		var_0_3 = nil
	end

	if var_0_4 then
		var_0_4:destroy()

		var_0_4 = nil
	end

	if var_0_2 then
		var_0_2:destroy()

		var_0_2 = nil
	end

	g_tooltip = nil
end

function g_tooltip.display(arg_27_0)
	if arg_27_0.tooltipSide and var_0_28(arg_27_0) then
		return true
	end

	if arg_27_0.imageTooltipPath then
		if not var_0_4 then
			var_0_4 = g_ui.createWidget("UIWidget", rootWidget)

			var_0_4:setId("imageTooltip")
			var_0_4:setPhantom(true)
			var_0_4:setImageSource("/images/ui/3pixel-frame-borderimage")
			var_0_4:setImageBorder(3)
			var_0_4:hide()

			local var_27_0 = g_ui.createWidget("UIWidget", var_0_4)

			var_27_0:setId("previewImage")
			var_27_0:addAnchor(AnchorTop, "parent", AnchorTop)
			var_27_0:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
			var_27_0:setMarginTop(10)
			var_27_0:setImageAutoResize(true)
			var_27_0:setPhantom(true)

			local var_27_1 = g_ui.createWidget("HorizontalSeparator", var_0_4)

			var_27_1:setId("separator")
			var_27_1:addAnchor(AnchorTop, "previewImage", AnchorBottom)
			var_27_1:addAnchor(AnchorLeft, "parent", AnchorLeft)
			var_27_1:addAnchor(AnchorRight, "parent", AnchorRight)
			var_27_1:setMarginTop(10)
			var_27_1:setMarginLeft(10)
			var_27_1:setMarginRight(10)

			local var_27_2 = g_ui.createWidget("UILabel", var_0_4)

			var_27_2:setId("nameLabel")
			var_27_2:addAnchor(AnchorTop, "separator", AnchorBottom)
			var_27_2:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
			var_27_2:setMarginTop(6)
			var_27_2:setMarginBottom(8)
			var_27_2:setFont("verdana-11px-antialised")
			var_27_2:setColor("#c0c0c0")
			var_27_2:setTextAutoResize(true)
			var_27_2:setTextAlign(AlignCenter)
			var_27_2:setPhantom(true)
		end

		local var_27_3 = var_0_4:getChildById("previewImage")
		local var_27_4 = var_0_4:getChildById("nameLabel")

		var_27_3:setImageSource(arg_27_0.imageTooltipPath)

		local var_27_5 = var_27_3:getImageSize()

		if var_27_5.width == 0 or var_27_5.height == 0 then
			var_27_5 = {
				height = 200,
				width = 200
			}
		end

		var_27_3:setSize(var_27_5)

		local var_27_6 = arg_27_0.imageTooltipTitle or arg_27_0.tooltip or ""

		var_27_4:setText(var_27_6)

		local var_27_7 = math.max(var_27_5.width, var_27_4:getWidth()) + 20
		local var_27_8 = 10 + var_27_5.height + 10 + 2 + 6 + var_27_4:getHeight() + 8

		var_0_4:setSize({
			width = var_27_7,
			height = var_27_8
		})
		var_0_4:show()
		var_0_4:raise()
		var_0_4:enable()
		g_effects.fadeIn(var_0_4, 200)

		local var_27_9 = g_window.getMousePosition()
		local var_27_10 = g_window.getSize()
		local var_27_11 = math.min(var_27_9.x + 15, var_27_10.width - var_27_7 - 5)
		local var_27_12 = math.min(var_27_9.y + 15, var_27_10.height - var_27_8 - 5)

		var_0_4:setPosition({
			x = var_27_11,
			y = var_27_12
		})
		connect(rootWidget, {
			onMouseMove = function()
				if var_0_4 and var_0_4:isVisible() then
					local var_28_0 = g_window.getMousePosition()
					local var_28_1 = g_window.getSize()
					local var_28_2 = math.min(var_28_0.x + 15, var_28_1.width - var_27_7 - 5)
					local var_28_3 = math.min(var_28_0.y + 15, var_28_1.height - var_27_8 - 5)

					var_0_4:setPosition({
						x = var_28_2,
						y = var_28_3
					})
				end
			end
		})

		return true
	end

	local var_27_13 = {}
	local var_27_14 = g_game.getLocalPlayer()

	if var_27_14 and (arg_27_0.outfitMaleId ~= 0 or type(arg_27_0.itemId) == "number" and arg_27_0.itemId ~= 0 or arg_27_0.mountId ~= 0 or arg_27_0.auraId ~= 0) then
		var_27_13 = table.copy(var_27_14:getOutfit())

		if var_27_13.auxType ~= 0 then
			var_27_13.auxType = 0
			var_27_13.type = 128
		end
	end

	if arg_27_0.func then
		arg_27_0:func()
	end

	local var_27_15

	if not modules.client_settings or modules.client_settings.getOption("showSpellPreviewTooltips") ~= false then
		if arg_27_0.spellPreviewData and type(arg_27_0.spellPreviewData) == "table" then
			var_27_15 = arg_27_0.spellPreviewData
		elseif arg_27_0.spellPreviewSpellId then
			var_27_15 = var_0_20(arg_27_0.spellPreviewSpellId)
		end
	end

	if var_27_15 then
		if var_0_2 and (var_27_15.timestamps and #var_27_15.timestamps > 0 or var_27_15.initActions and #var_27_15.initActions > 0) then
			var_0_2.nameLabel:setText(arg_27_0.tooltip or "")
			var_0_2:show()
			var_0_2:raise()
			var_0_2:enable()

			local var_27_16 = var_0_2.nameLabel:getWidth() + 40

			var_0_2:setWidth(var_0_12(var_27_16, 220))
			g_effects.fadeIn(var_0_2, 200)
			var_0_23(true)
			var_0_22(var_27_15)
			connect(rootWidget, {
				onMouseMove = var_0_23
			})

			return true
		end

		if arg_27_0.tooltip then
			local var_27_17 = arg_27_0.tooltip

			if type(var_27_17) == "string" and var_27_17:len() > 0 then
				g_tooltip.displayText(var_27_17)

				return true
			end
		end

		return
	elseif arg_27_0.outfitMaleId and type(arg_27_0.outfitMaleId) == "number" then
		var_0_1.item:setVisible(false)
		var_0_1.mountPanel:setVisible(false)
		var_0_1.outfitPanel:setVisible(true)
		var_0_1.outfitPanel.outfitMale:setAnimate(true)
		var_0_1.outfitPanel.outfitFemale:setAnimate(true)

		var_27_13.type = arg_27_0.outfitMaleId
		var_27_13.addons = 3

		var_0_1.outfitPanel.outfitMale:setOutfit(var_27_13)

		var_27_13.type = arg_27_0.outfitFemaleId

		var_0_1.outfitPanel.outfitFemale:setOutfit(var_27_13)
		var_0_27(arg_27_0)
		var_0_15()

		return true
	elseif arg_27_0.mountId and type(arg_27_0.mountId) == "number" then
		var_0_1.item:setVisible(false)
		var_0_1.mountPanel:setVisible(true)
		var_0_1.outfitPanel:setVisible(false)

		var_27_13.mount = arg_27_0.mountId
		var_27_13.addons = 3

		var_0_1.mountPanel.outfit:setOutfit(var_27_13)
		var_0_1.mountPanel.outfit:setAnimate(true)
		var_0_1.mountPanel.outfit:setStaticWalking(true)
		var_0_27(arg_27_0)
		var_0_15()

		return true
	elseif arg_27_0.auraId and type(arg_27_0.auraId) == "number" then
		var_0_1.item:setVisible(false)
		var_0_1.mountPanel:setVisible(true)
		var_0_1.outfitPanel:setVisible(false)

		var_27_13.aura = arg_27_0.auraId
		var_27_13.auraCategory = arg_27_0.auraCategory
		var_27_13.addons = 3

		var_0_1.mountPanel.outfit:setOutfit(var_27_13)
		var_0_1.mountPanel.outfit:setAnimate(true)
		var_0_1.mountPanel.outfit:setStaticWalking(true)
		var_0_27(arg_27_0)
		var_0_15()

		return true
	elseif arg_27_0.itemId and type(arg_27_0.itemId) == "number" then
		var_0_1.item:setVisible(true)
		var_0_1.outfitPanel:setVisible(false)
		var_0_1.mountPanel:setVisible(false)
		var_0_1.item:setItemId(arg_27_0.itemId)
		var_0_27(arg_27_0)

		return true
	end

	local var_27_18 = arg_27_0.tooltip

	if type(var_27_18) == "string" and var_27_18:len() == 0 or type(var_27_18) == "table" and #var_27_18 == 0 then
		return
	end

	if not var_0_0 then
		return
	end

	var_0_0:setColor("#3f3f3f")

	if type(var_27_18) == "string" then
		var_0_0:setRichText(var_27_18)
	elseif type(var_27_18) == "table" then
		var_0_0:setColoredText(var_27_18)
	end

	if arg_27_0.tooltipDark then
		var_0_0:setFont("rajdhani-semibold-16")
		var_0_0:resizeToText()
		var_0_0:setColor("#e7e7e7")
		var_0_0:resize(var_0_0:getWidth() + 16, var_0_0:getHeight() + 12)
		var_0_0:setTextOffset(topoint("6 6"))
		var_0_0:setBackgroundColor("#070707bd")
		var_0_0:setBorderWidth(1)
		var_0_0:setBorderColor("#295167")
	else
		var_0_0:setFont(arg_27_0.tooltipFont and arg_27_0.tooltipFont or "Verdana Bold-11px")
		var_0_0:resizeToText()
		var_0_0:setColor("#3f3f3f")
		var_0_0:resize(var_0_0:getWidth() + 8, var_0_0:getHeight() + 4)
		var_0_0:setTextOffset(topoint("3 2"))
		var_0_0:setBackgroundColor("#c0c0c0")
		var_0_0:setBorderWidth(1)
		var_0_0:setBorderColor("#000000")
	end

	var_0_0:show()
	var_0_0:raise()
	var_0_0:enable()
	g_effects.fadeIn(var_0_0, 100)
	var_0_23(true)
	connect(rootWidget, {
		onMouseMove = var_0_23
	})
end

function g_tooltip.displayText(arg_29_0)
	if type(arg_29_0) == "string" and arg_29_0:len() == 0 or type(arg_29_0) == "table" and #arg_29_0 == 0 then
		return
	end

	if not var_0_0 then
		return
	end

	var_0_0:setColor("#3f3f3f")

	if type(arg_29_0) == "string" then
		var_0_0:setRichText(arg_29_0)
	elseif type(arg_29_0) == "table" then
		var_0_0:setColoredText(arg_29_0)
	end

	var_0_0:setFont("Verdana Bold-11px")
	var_0_0:resizeToText()
	var_0_0:resize(var_0_0:getWidth() + 8, var_0_0:getHeight() + 4)
	var_0_0:setBackgroundColor("#c0c0c0")
	var_0_0:setBorderWidth(1)
	var_0_0:setBorderColor("#000000")
	var_0_0:show()
	var_0_0:raise()
	var_0_0:enable()
	g_effects.fadeIn(var_0_0, 100)
	var_0_23(true)
	connect(rootWidget, {
		onMouseMove = var_0_23
	})
end

function g_tooltip.hide()
	g_effects.fadeOut(var_0_0, 100)
	var_0_0:hide()
	var_0_1:hide()

	if var_0_3 then
		g_effects.fadeOut(var_0_3, 100)
		var_0_3:hide()
	end

	if var_0_4 then
		g_effects.fadeOut(var_0_4, 100)
		var_0_4:hide()
	end

	if var_0_2 then
		var_0_21()
		var_0_2:hide()

		local var_30_0 = var_0_2.previewWidget

		if var_30_0 then
			var_30_0:clearAll()
		end
	end

	var_0_16()
	disconnect(rootWidget, {
		onMouseMove = var_0_23
	})
end

function UIWidget.setTooltip(arg_31_0, arg_31_1, arg_31_2, arg_31_3)
	if arg_31_2 ~= nil then
		arg_31_0.tooltipDelayed = arg_31_2
	end

	arg_31_0.tooltip = arg_31_1
	arg_31_0.func = arg_31_3
end

function UIWidget.setItemTooltip(arg_32_0, arg_32_1, arg_32_2)
	arg_32_0.tooltipDelayed = true
	arg_32_0.itemId = arg_32_1
	arg_32_0.outfitMaleId = nil
	arg_32_0.outfitFemaleId = nil
	arg_32_0.mountId = nil
	arg_32_0.auraId = nil
	arg_32_0.tooltip = arg_32_2
end

function UIWidget.setOutfitTooltip(arg_33_0, arg_33_1, arg_33_2, arg_33_3)
	arg_33_0.tooltipDelayed = true
	arg_33_0.outfitMaleId = arg_33_1
	arg_33_0.outfitFemaleId = arg_33_2
	arg_33_0.itemId = nil
	arg_33_0.mountId = nil
	arg_33_0.auraId = nil
	arg_33_0.tooltip = arg_33_3
end

function UIWidget.setMountTooltip(arg_34_0, arg_34_1, arg_34_2)
	arg_34_0.tooltipDelayed = true
	arg_34_0.mountId = arg_34_1
	arg_34_0.outfitMaleId = nil
	arg_34_0.outfitFemaleId = nil
	arg_34_0.itemId = nil
	arg_34_0.auraId = nil
	arg_34_0.tooltip = arg_34_2
end

function UIWidget.setAuraTooltip(arg_35_0, arg_35_1, arg_35_2, arg_35_3)
	arg_35_0.tooltipDelayed = true
	arg_35_0.auraId = arg_35_1
	arg_35_0.outfitMaleId = nil
	arg_35_0.outfitFemaleId = nil
	arg_35_0.itemId = nil
	arg_35_0.mountId = nil
	arg_35_0.auraCategory = arg_35_2
	arg_35_0.tooltip = arg_35_3
end

function UIWidget.setSpellPreviewTooltip(arg_36_0, arg_36_1, arg_36_2)
	arg_36_0.tooltipDelayed = true
	arg_36_0.spellPreviewData = arg_36_1
	arg_36_0.spellPreviewSpellId = nil
	arg_36_0.itemId = nil
	arg_36_0.outfitMaleId = nil
	arg_36_0.outfitFemaleId = nil
	arg_36_0.mountId = nil
	arg_36_0.auraId = nil
	arg_36_0.tooltip = arg_36_2
end

function UIWidget.setTooltipFont(arg_37_0, arg_37_1)
	arg_37_0.tooltipFont = arg_37_1
end

function UIWidget.setSpellPreviewTooltipById(arg_38_0, arg_38_1, arg_38_2)
	arg_38_0.tooltipDelayed = true
	arg_38_0.spellPreviewSpellId = arg_38_1
	arg_38_0.spellPreviewData = nil
	arg_38_0.itemId = nil
	arg_38_0.outfitMaleId = nil
	arg_38_0.outfitFemaleId = nil
	arg_38_0.mountId = nil
	arg_38_0.auraId = nil
	arg_38_0.tooltip = arg_38_2
end

function UIWidget.removeTooltip(arg_39_0)
	arg_39_0.tooltip = nil
	arg_39_0.spellPreviewData = nil
	arg_39_0.spellPreviewSpellId = nil
end

function UIWidget.getTooltip(arg_40_0)
	return arg_40_0.tooltip
end

function UIWidget.setupImageTooltip(arg_41_0, arg_41_1, arg_41_2)
	arg_41_0.tooltipDelayed = true
	arg_41_0.imageTooltipPath = arg_41_1
	arg_41_0.imageTooltipTitle = arg_41_2
end

g_tooltip.init()
connect(g_app, {
	onTerminate = g_tooltip.terminate
})
