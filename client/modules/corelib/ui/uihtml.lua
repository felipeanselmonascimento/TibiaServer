UIHtml = extends(UIWidget, "UIHtml")

function UIHtml.create()
	local var_1_0 = UIHtml.internalCreate()

	var_1_0:setPhantom(true)
	var_1_0:setFocusable(false)
	var_1_0:setTextAlign(AlignLeft)

	return var_1_0
end
