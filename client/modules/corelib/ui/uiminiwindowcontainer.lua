UIMiniWindowContainer = extends(UIWidget, "UIMiniWindowContainer")

function UIMiniWindowContainer.create()
	local var_1_0 = UIMiniWindowContainer.internalCreate()

	var_1_0.scheduledWidgets = {}

	var_1_0:setFocusable(false)
	var_1_0:setPhantom(true)
	var_1_0:insertLuaCall("onGeometryChange")

	return var_1_0
end

function UIMiniWindowContainer.getEmptySpaceHeight(arg_2_0)
	local var_2_0 = 0
	local var_2_1 = arg_2_0:getChildren()

	for iter_2_0 = 1, #var_2_1 do
		if var_2_1[iter_2_0]:isVisible() then
			var_2_0 = var_2_0 + var_2_1[iter_2_0]:getHeight()
		end
	end

	return arg_2_0:getHeight() - (arg_2_0:getPaddingTop() + arg_2_0:getPaddingBottom()) - var_2_0
end

function UIMiniWindowContainer.fitAll(arg_3_0, arg_3_1)
	if not arg_3_0:isVisible() then
		return
	end

	if not arg_3_1 then
		local var_3_0 = arg_3_0:getChildren()

		if #var_3_0 > 0 then
			arg_3_1 = var_3_0[#var_3_0]
		else
			return
		end
	end

	local var_3_1 = 0
	local var_3_2 = arg_3_0:getChildren()

	for iter_3_0 = 1, #var_3_2 do
		if var_3_2[iter_3_0]:isVisible() then
			var_3_1 = var_3_1 + var_3_2[iter_3_0]:getHeight()
		end
	end

	local var_3_3 = arg_3_0:getHeight() - (arg_3_0:getPaddingTop() + arg_3_0:getPaddingBottom())

	if var_3_1 <= var_3_3 then
		return
	end

	local var_3_4 = {}
	local var_3_5 = var_3_3 - (var_3_1 - arg_3_1:getHeight())

	if arg_3_1:isResizeable() and var_3_5 >= arg_3_1:getMinimumHeight() and arg_3_1:getMinimumHeight() > 0 then
		var_3_1 = var_3_1 - arg_3_1:getHeight() + var_3_5

		arg_3_1:setHeight(var_3_5)
	end

	for iter_3_1 = #var_3_2, 1, -1 do
		if var_3_1 <= var_3_3 then
			break
		end

		local var_3_6 = var_3_2[iter_3_1]

		if var_3_6 ~= arg_3_1 and not var_3_6.save and var_3_6:getMinimumHeight() > 0 then
			var_3_1 = var_3_1 - var_3_6:getHeight()

			table.insert(var_3_4, var_3_6)
		end
	end

	for iter_3_2 = #var_3_2, 1, -1 do
		if var_3_1 <= var_3_3 then
			break
		end

		local var_3_7 = var_3_2[iter_3_2]

		if var_3_7 ~= arg_3_1 and var_3_7:isVisible() and not var_3_7.forceOpen and var_3_7:getMinimumHeight() > 0 then
			var_3_1 = var_3_1 - var_3_7:getHeight()

			table.insert(var_3_4, var_3_7)
		end
	end

	for iter_3_3 = #var_3_2, 1, -1 do
		if var_3_1 <= var_3_3 then
			break
		end

		local var_3_8 = var_3_2[iter_3_3]

		if var_3_8 ~= arg_3_1 and var_3_8:isVisible() and var_3_8:getMinimumHeight() > 0 then
			var_3_1 = var_3_1 - (var_3_8:getHeight() - 50)

			table.insert(var_3_4, var_3_8)
		end
	end

	for iter_3_4 = 1, #var_3_4 do
		if var_3_4[iter_3_4].forceOpen then
			var_3_4[iter_3_4]:minimize(true)
		end
	end
end

function UIMiniWindowContainer.onDrop(arg_4_0, arg_4_1, arg_4_2)
	if arg_4_1.UIMiniWindowContainer then
		local var_4_0 = arg_4_1:getParent()

		if var_4_0 == arg_4_0 then
			return true
		end

		if var_4_0 then
			var_4_0:removeChild(arg_4_1)
		end

		if arg_4_1.movedWidget then
			local var_4_1 = arg_4_0:getChildIndex(arg_4_1.movedWidget)

			arg_4_0:insertChild(math.max(1, var_4_1 + arg_4_1.movedIndex), arg_4_1)
		else
			arg_4_0:addChild(arg_4_1)
		end

		if arg_4_0.horizontalPanel and arg_4_1.contentsPanel then
			arg_4_1.contentsPanel:setPaddingLeft(4)
		end

		arg_4_0:fitAll(arg_4_1)

		return true
	end
end

function UIMiniWindowContainer.moveTo(arg_5_0, arg_5_1)
	if not arg_5_1 or arg_5_1 == arg_5_0 then
		return
	end

	local var_5_0 = arg_5_0:getChildByIndex(1)

	while var_5_0 do
		arg_5_1:addChild(var_5_0)

		var_5_0 = arg_5_0:getChildByIndex(1)
	end

	arg_5_1:fitAll()
end

function UIMiniWindowContainer.swapInsert(arg_6_0, arg_6_1, arg_6_2)
	local var_6_0 = arg_6_1:getParent()
	local var_6_1 = arg_6_0:getChildIndex(arg_6_1)

	if var_6_0 == arg_6_0 and var_6_1 ~= arg_6_2 then
		local var_6_2 = arg_6_0:getChildByIndex(arg_6_2)

		if var_6_2 then
			arg_6_0:removeChild(var_6_2)
			arg_6_0:insertChild(var_6_1, var_6_2)
		end

		arg_6_0:removeChild(arg_6_1)
		arg_6_0:insertChild(arg_6_2, arg_6_1)
	end
end

function UIMiniWindowContainer.scheduleInsert(arg_7_0, arg_7_1, arg_7_2)
	if arg_7_2 - 1 > arg_7_0:getChildCount() then
		if arg_7_0.scheduledWidgets[arg_7_2] then
			pdebug("replacing scheduled widget id " .. arg_7_1:getId())
		end

		arg_7_0.scheduledWidgets[arg_7_2] = arg_7_1
	else
		local var_7_0 = arg_7_1:getParent()

		if var_7_0 ~= arg_7_0 then
			if var_7_0 then
				var_7_0:removeChild(arg_7_1)
			end

			arg_7_0:insertChild(arg_7_2, arg_7_1)

			repeat
				local var_7_1 = false

				for iter_7_0, iter_7_1 in pairs(arg_7_0.scheduledWidgets) do
					if iter_7_0 - 1 <= arg_7_0:getChildCount() then
						local var_7_2 = iter_7_1:getParent()

						if var_7_2 ~= arg_7_0 then
							if var_7_2 then
								var_7_2:removeChild(iter_7_1)
							end

							arg_7_0:insertChild(iter_7_0, iter_7_1)
						else
							arg_7_0:moveChildToIndex(iter_7_1, iter_7_0)
						end

						arg_7_0.scheduledWidgets[iter_7_0] = nil
						var_7_1 = true

						break
					end
				end
			until not var_7_1
		end
	end
end

function UIMiniWindowContainer.order(arg_8_0)
	local var_8_0 = arg_8_0:getChildren()

	for iter_8_0 = 1, #var_8_0 do
		if not var_8_0[iter_8_0].miniLoaded then
			return
		end
	end

	table.sort(var_8_0, function(arg_9_0, arg_9_1)
		local var_9_0 = arg_9_0.miniIndex or arg_9_0.autoOpen or 999
		local var_9_1 = arg_9_1.miniIndex or arg_9_1.autoOpen or 999

		if type(var_9_1) == "boolean" then
			var_9_1 = 999
		end

		if type(var_9_0) == "boolean" then
			var_9_0 = 999
		end

		return var_9_0 < var_9_1
	end)
	arg_8_0:reorderChildren(var_8_0)

	local var_8_1 = 0

	for iter_8_1 = 1, #var_8_0 do
		if var_8_0[iter_8_1].save then
			var_8_0[iter_8_1].miniIndex = iter_8_1 - var_8_1
		else
			var_8_1 = var_8_1 + 1
		end
	end
end

function UIMiniWindowContainer.onGeometryChange(arg_10_0)
	arg_10_0:fitAll()
end
