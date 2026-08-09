UIImageView = extends(UIWidget, "UIImageView")

function UIImageView.create()
	local var_1_0 = UIImageView.internalCreate()

	var_1_0.zoom = 1
	var_1_0.minZoom = math.pow(10, -2)
	var_1_0.maxZoom = math.pow(10, 2)

	var_1_0:setClipping(true)

	return var_1_0
end

function UIImageView.getDefaultZoom(arg_2_0)
	local var_2_0 = arg_2_0:getWidth()
	local var_2_1 = arg_2_0:getHeight()
	local var_2_2 = arg_2_0:getImageTextureWidth()
	local var_2_3 = arg_2_0:getImageTextureHeight()
	local var_2_4 = var_2_0 / var_2_2
	local var_2_5 = var_2_1 / var_2_3

	return math.min(var_2_4, var_2_5)
end

function UIImageView.getImagePosition(arg_3_0, arg_3_1, arg_3_2)
	arg_3_1 = arg_3_1 or arg_3_0:getWidth() / 2
	arg_3_2 = arg_3_2 or arg_3_0:getHeight() / 2

	local var_3_0 = arg_3_0:getImageOffsetX()
	local var_3_1 = arg_3_0:getImageOffsetY()
	local var_3_2 = (arg_3_1 - var_3_0) / arg_3_0.zoom
	local var_3_3 = (arg_3_2 - var_3_1) / arg_3_0.zoom

	return var_3_2, var_3_3
end

function UIImageView.setImage(arg_4_0, arg_4_1)
	arg_4_0:setImageSource(arg_4_1)

	local var_4_0 = arg_4_0:getDefaultZoom()

	arg_4_0:setZoom(var_4_0)
	arg_4_0:center()
end

function UIImageView.setZoom(arg_5_0, arg_5_1, arg_5_2, arg_5_3)
	arg_5_1 = math.max(math.min(arg_5_1, arg_5_0.maxZoom), arg_5_0.minZoom)

	local var_5_0, var_5_1 = arg_5_0:getImagePosition(arg_5_2, arg_5_3)
	local var_5_2 = arg_5_0:getImageTextureWidth()
	local var_5_3 = arg_5_0:getImageTextureHeight()
	local var_5_4 = var_5_2 * arg_5_1
	local var_5_5 = var_5_3 * arg_5_1

	arg_5_0:setImageWidth(var_5_4)
	arg_5_0:setImageHeight(var_5_5)

	arg_5_0.zoom = arg_5_1

	arg_5_0:move(var_5_0, var_5_1, arg_5_2, arg_5_3)
end

function UIImageView.zoomIn(arg_6_0, arg_6_1, arg_6_2)
	local var_6_0 = arg_6_0.zoom * 1.1

	arg_6_0:setZoom(var_6_0, arg_6_1, arg_6_2)
end

function UIImageView.zoomOut(arg_7_0, arg_7_1, arg_7_2)
	local var_7_0 = arg_7_0.zoom / 1.1

	arg_7_0:setZoom(var_7_0, arg_7_1, arg_7_2)
end

function UIImageView.center(arg_8_0)
	arg_8_0:move(arg_8_0:getImageTextureWidth() / 2, arg_8_0:getImageTextureHeight() / 2)
end

function UIImageView.move(arg_9_0, arg_9_1, arg_9_2, arg_9_3, arg_9_4)
	arg_9_1 = math.max(math.min(arg_9_1, arg_9_0:getImageTextureWidth()), 0)
	arg_9_2 = math.max(math.min(arg_9_2, arg_9_0:getImageTextureHeight()), 0)

	local var_9_0 = arg_9_3 or arg_9_0:getWidth() / 2
	local var_9_1 = arg_9_4 or arg_9_0:getHeight() / 2
	local var_9_2 = var_9_0 - arg_9_1 * arg_9_0.zoom
	local var_9_3 = var_9_1 - arg_9_2 * arg_9_0.zoom

	arg_9_0:setImageOffset({
		x = var_9_2,
		y = var_9_3
	})
end

function UIImageView.onDragEnter(arg_10_0, arg_10_1)
	return true
end

function UIImageView.onDragMove(arg_11_0, arg_11_1, arg_11_2)
	local var_11_0, var_11_1 = arg_11_0:getImagePosition()

	arg_11_0:move(var_11_0 - arg_11_2.x / arg_11_0.zoom, var_11_1 - arg_11_2.y / arg_11_0.zoom)

	return true
end

function UIImageView.onDragLeave(arg_12_0, arg_12_1, arg_12_2)
	return true
end

function UIImageView.onMouseWheel(arg_13_0, arg_13_1, arg_13_2)
	local var_13_0 = arg_13_1.x - arg_13_0:getX()
	local var_13_1 = arg_13_1.y - arg_13_0:getY()

	if arg_13_2 == MouseWheelUp then
		arg_13_0:zoomIn(var_13_0, var_13_1)
	elseif arg_13_2 == MouseWheelDown then
		arg_13_0:zoomOut(var_13_0, var_13_1)
	end
end
