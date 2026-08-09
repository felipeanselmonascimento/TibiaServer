UILabel = extends(UIWidget, "UILabel")

function UILabel.create()
	local var_1_0 = UILabel.internalCreate()

	var_1_0:setPhantom(true)
	var_1_0:setFocusable(false)
	var_1_0:setTextAlign(AlignLeft)

	return var_1_0
end

function UILabel.setFormatedText(arg_2_0, arg_2_1)
	for iter_2_0, iter_2_1 in pairs(arg_2_0:getChildren()) do
		if string.find(iter_2_1:getId(), "labelHtml_") then
			iter_2_1:destroy()
		end
	end

	local var_2_0 = arg_2_0:getWidth()
	local var_2_1 = 0
	local var_2_2 = 1
	local var_2_3 = string.parseHTML(arg_2_1)
	local var_2_4 = "Verdana Bold-11px"

	arg_2_0:setTextAutoResize(true)

	for iter_2_2 = 1, #var_2_3 do
		local var_2_5 = var_2_3[iter_2_2]
		local var_2_6 = g_ui.createWidget("UILabel", arg_2_0)

		var_2_6:setId("labelHtml_" .. iter_2_2)
		var_2_6:setFont(var_2_4)

		local var_2_7 = {}

		var_2_7["text-auto-resize"] = true

		if iter_2_2 == 1 then
			var_2_7["anchors.top"] = "parent.top"
			var_2_7["anchors.left"] = "parent.left"
		elseif var_2_0 <= var_2_1 or var_2_5[1] == "list" or var_2_5[1] == "break" then
			var_2_7["anchors.top"] = "prev.bottom"
			var_2_7["anchors.left"] = "parent.left"
			var_2_2 = var_2_2 + 1
			var_2_1 = 0
		else
			var_2_7["anchors.top"] = "labelHtml_" .. iter_2_2 - 1 .. ".top"
			var_2_7["anchors.left"] = "labelHtml_" .. iter_2_2 - 1 .. ".right"
		end

		if var_2_5[1] == "" then
			var_2_6:setText(var_2_5[2])
		elseif var_2_5[1] == "color" then
			local var_2_8 = {}

			setStringColor(var_2_8, var_2_5[2], var_2_5[3])
			var_2_6:setColoredText(var_2_8)
		elseif var_2_5[1] == "bold" then
			var_2_6:setFont("Verdana Bold-11px")
			var_2_6:setText(var_2_5[2])
		elseif var_2_5[1] == "list" then
			var_2_6:setFont("pVerdana Bold-11px")
			var_2_6:setText("* " .. var_2_5[2])
		end

		var_2_6:mergeStyle(var_2_7)

		var_2_1 = var_2_1 + var_2_6:getWidth()
	end
end
