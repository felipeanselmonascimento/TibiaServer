TABLE_SORTING_ASC = 0
TABLE_SORTING_DESC = 1
UITable = extends(UIWidget, "UITable")

function UITable.create()
	local var_1_0 = UITable.internalCreate()

	var_1_0.headerRow = nil
	var_1_0.headerColumns = {}
	var_1_0.dataSpace = nil
	var_1_0.rows = {}
	var_1_0.rowBaseStyle = nil
	var_1_0.columns = {}
	var_1_0.columnWidth = {}
	var_1_0.columBaseStyle = nil
	var_1_0.headerRowBaseStyle = nil
	var_1_0.headerColumnBaseStyle = nil
	var_1_0.selectedRow = nil
	var_1_0.defaultColumnWidth = 80
	var_1_0.sortColumn = -1
	var_1_0.sortType = TABLE_SORTING_ASC
	var_1_0.autoSort = false

	var_1_0:insertLuaCall("onSetup")
	var_1_0:insertLuaCall("onFocusChange")
	var_1_0:insertLuaCall("onDestroy")

	return var_1_0
end

function UITable.onDestroy(arg_2_0)
	for iter_2_0, iter_2_1 in pairs(arg_2_0.rows) do
		iter_2_1.onClick = nil
	end

	arg_2_0.rows = {}
	arg_2_0.columns = {}
	arg_2_0.headerRow = nil
	arg_2_0.headerColumns = {}
	arg_2_0.columnWidth = {}
	arg_2_0.selectedRow = nil

	if arg_2_0.dataSpace then
		arg_2_0.dataSpace:destroyChildren()

		arg_2_0.dataSpace = nil
	end
end

function UITable.onSetup(arg_3_0)
	local var_3_0 = arg_3_0:getChildById("header")

	if var_3_0 then
		arg_3_0:setHeader(var_3_0)
	end
end

function UITable.onStyleApply(arg_4_0, arg_4_1, arg_4_2)
	for iter_4_0, iter_4_1 in pairs(arg_4_2) do
		if iter_4_1 ~= false then
			if iter_4_0 == "table-data" then
				addEvent(function()
					arg_4_0:setTableData(arg_4_0:getParent():getChildById(iter_4_1))
				end)
			elseif iter_4_0 == "column-style" then
				addEvent(function()
					arg_4_0:setColumnStyle(iter_4_1)
				end)
			elseif iter_4_0 == "row-style" then
				addEvent(function()
					arg_4_0:setRowStyle(iter_4_1)
				end)
			elseif iter_4_0 == "header-column-style" then
				addEvent(function()
					arg_4_0:setHeaderColumnStyle(iter_4_1)
				end)
			elseif iter_4_0 == "header-row-style" then
				addEvent(function()
					arg_4_0:setHeaderRowStyle(iter_4_1)
				end)
			end
		end
	end
end

function UITable.setColumnWidth(arg_10_0, arg_10_1)
	if arg_10_0:hasHeader() then
		return
	end

	arg_10_0.columnWidth = arg_10_1
end

function UITable.setDefaultColumnWidth(arg_11_0, arg_11_1)
	arg_11_0.defaultColumnWidth = arg_11_1
end

function UITable.hasHeader(arg_12_0)
	return arg_12_0.headerRow ~= nil
end

function UITable.clearData(arg_13_0)
	if not arg_13_0.dataSpace then
		return
	end

	arg_13_0.dataSpace:destroyChildren()

	arg_13_0.selectedRow = nil
	arg_13_0.columns = {}
	arg_13_0.rows = {}
end

function UITable.setHeader(arg_14_0, arg_14_1)
	arg_14_0:removeHeader()

	if arg_14_0.dataSpace then
		local var_14_0 = arg_14_0.dataSpace:getHeight() - headerRow:getHeight() - arg_14_0.dataSpace:getMarginTop()

		arg_14_0.dataSpace:applyStyle({
			height = var_14_0
		})
	end

	arg_14_0.headerColumns = {}
	arg_14_0.columnWidth = {}

	for iter_14_0, iter_14_1 in pairs(arg_14_1:getChildren()) do
		iter_14_1.colId = iter_14_0
		iter_14_1.table = arg_14_0

		table.insert(arg_14_0.columnWidth, iter_14_1:getWidth())
		table.insert(arg_14_0.headerColumns, iter_14_1)
	end

	arg_14_0.headerRow = arg_14_1
end

function UITable.addHeader(arg_15_0, arg_15_1)
	if not arg_15_1 or type(arg_15_1) ~= "table" then
		g_logger.error("UITable:addHeaderRow - table columns must be provided in a table")

		return
	end

	arg_15_0:removeHeader()

	local var_15_0 = {}

	for iter_15_0, iter_15_1 in pairs(arg_15_1) do
		local var_15_1 = g_ui.createWidget(arg_15_0.headerColumnBaseStyle)

		var_15_1.colId = iter_15_0
		var_15_1.table = arg_15_0

		for iter_15_2, iter_15_3 in pairs(iter_15_1) do
			if iter_15_2 == "width" then
				var_15_1:setWidth(iter_15_3)
			elseif iter_15_2 == "height" then
				var_15_1:setHeight(iter_15_3)
			elseif iter_15_2 == "text" then
				var_15_1:setText(iter_15_3)
			elseif iter_15_2 == "onClick" then
				var_15_1.onClick = iter_15_3
			end
		end

		table.insert(var_15_0, var_15_1)
	end

	local var_15_2 = g_ui.createWidget(arg_15_0.headerRowBaseStyle, arg_15_0)
	local var_15_3 = arg_15_0.dataSpace:getHeight() - var_15_2:getHeight() - arg_15_0.dataSpace:getMarginTop()

	arg_15_0.dataSpace:applyStyle({
		height = var_15_3
	})
	var_15_2:setId("header")

	arg_15_0.headerColumns = {}
	arg_15_0.columnWidth = {}

	for iter_15_4, iter_15_5 in pairs(var_15_0) do
		var_15_2:addChild(iter_15_5)
		table.insert(arg_15_0.columnWidth, iter_15_5:getWidth())
		table.insert(arg_15_0.headerColumns, iter_15_5)
	end

	arg_15_0.headerRow = var_15_2

	return var_15_2
end

function UITable.removeHeader(arg_16_0)
	if arg_16_0:hasHeader() then
		if arg_16_0.dataSpace then
			local var_16_0 = arg_16_0.dataSpace:getHeight() + arg_16_0.headerRow:getHeight() + arg_16_0.dataSpace:getMarginTop()

			arg_16_0.dataSpace:applyStyle({
				height = var_16_0
			})
		end

		arg_16_0.headerColumns = {}
		arg_16_0.columnWidth = {}

		arg_16_0.headerRow:destroy()

		arg_16_0.headerRow = nil
	end
end

function UITable.addRow(arg_17_0, arg_17_1, arg_17_2)
	if not arg_17_0.dataSpace then
		g_logger.error("UITable:addRow - table data space has not been set, cannot add rows.")

		return
	end

	if not arg_17_1 or type(arg_17_1) ~= "table" then
		g_logger.error("UITable:addRow - table columns must be provided in a table.")

		return
	end

	local var_17_0 = g_ui.createWidget(arg_17_0.rowBaseStyle)

	var_17_0.table = arg_17_0

	if arg_17_2 then
		var_17_0:setHeight(arg_17_2)
	end

	local var_17_1 = #arg_17_0.rows + 1

	var_17_0.rowId = var_17_1

	var_17_0:setId("row" .. var_17_1)
	var_17_0:updateBackgroundColor()

	arg_17_0.columns[var_17_1] = {}

	for iter_17_0, iter_17_1 in pairs(arg_17_1) do
		local var_17_2 = g_ui.createWidget(arg_17_0.columBaseStyle, var_17_0)

		if iter_17_1.width then
			var_17_2:setWidth(iter_17_1.width)
		else
			var_17_2:setWidth(arg_17_0.columnWidth[iter_17_0] or arg_17_0.defaultColumnWidth)
		end

		if iter_17_1.height then
			var_17_2:setHeight(iter_17_1.height)
		end

		if iter_17_1.text then
			var_17_2:setText(iter_17_1.text)
		end

		if iter_17_1.sortvalue then
			var_17_2.sortvalue = iter_17_1.sortvalue
		else
			var_17_2.sortvalue = iter_17_1.text or 0
		end

		table.insert(arg_17_0.columns[var_17_1], var_17_2)
	end

	arg_17_0.dataSpace:addChild(var_17_0)
	table.insert(arg_17_0.rows, var_17_0)

	if arg_17_0.autoSort then
		arg_17_0:sort()
	end

	return var_17_0
end

function UITable.updateRows(arg_18_0)
	for iter_18_0 = 1, #arg_18_0.rows do
		local var_18_0 = arg_18_0.rows[iter_18_0]

		var_18_0.rowId = iter_18_0

		var_18_0:setId("row" .. iter_18_0)
		var_18_0:updateBackgroundColor()
	end
end

function UITable.removeRow(arg_19_0, arg_19_1)
	if arg_19_0.selectedRow == arg_19_1 then
		arg_19_0:selectRow(nil)
	end

	arg_19_1.onClick = nil
	arg_19_1.table = nil

	table.remove(arg_19_0.columns, arg_19_1.rowId)
	table.remove(arg_19_0.rows, arg_19_1.rowId)
	arg_19_0.dataSpace:removeChild(arg_19_1)
	arg_19_0:updateRows()
end

function UITable.toggleSorting(arg_20_0, arg_20_1)
	arg_20_0.autoSort = arg_20_1
end

function UITable.setSorting(arg_21_0, arg_21_1, arg_21_2)
	arg_21_0.headerColumns[arg_21_1]:focus()

	if arg_21_2 then
		arg_21_0.sortType = arg_21_2
	elseif arg_21_0.sortColumn == arg_21_1 then
		if arg_21_0.sortType == TABLE_SORTING_ASC then
			arg_21_0.sortType = TABLE_SORTING_DESC
		else
			arg_21_0.sortType = TABLE_SORTING_ASC
		end
	else
		arg_21_0.sortType = TABLE_SORTING_ASC
	end

	arg_21_0.sortColumn = arg_21_1
end

function UITable.sort(arg_22_0)
	if arg_22_0.sortColumn <= 0 then
		return
	end

	if arg_22_0.sortType == TABLE_SORTING_ASC then
		table.sort(arg_22_0.rows, function(arg_23_0, arg_23_1)
			return arg_23_0:getChildByIndex(arg_22_0.sortColumn).sortvalue < arg_23_1:getChildByIndex(arg_22_0.sortColumn).sortvalue
		end)
	else
		table.sort(arg_22_0.rows, function(arg_24_0, arg_24_1)
			return arg_24_0:getChildByIndex(arg_22_0.sortColumn).sortvalue > arg_24_1:getChildByIndex(arg_22_0.sortColumn).sortvalue
		end)
	end

	if arg_22_0.dataSpace then
		for iter_22_0, iter_22_1 in pairs(arg_22_0.dataSpace:getChildren()) do
			arg_22_0.dataSpace:removeChild(iter_22_1)
		end
	end

	arg_22_0:updateRows()

	arg_22_0.columns = {}

	for iter_22_2, iter_22_3 in pairs(arg_22_0.rows) do
		if arg_22_0.dataSpace then
			arg_22_0.dataSpace:addChild(iter_22_3)
		end

		arg_22_0.columns[iter_22_3.rowId] = {}

		for iter_22_4, iter_22_5 in pairs(iter_22_3:getChildren()) do
			table.insert(arg_22_0.columns[iter_22_3.rowId], iter_22_5)
		end
	end
end

function UITable.selectRow(arg_25_0, arg_25_1)
	if arg_25_1 == arg_25_0.selectedRow then
		return
	end

	local var_25_0 = arg_25_0.selectedRow

	arg_25_0.selectedRow = arg_25_1

	if var_25_0 then
		var_25_0:setChecked(false)
	end

	if arg_25_1 then
		arg_25_1:setChecked(true)
	end

	signalcall(arg_25_0.onSelectionChange, arg_25_0, arg_25_1, var_25_0)
end

function UITable.setTableData(arg_26_0, arg_26_1)
	local var_26_0 = 0

	if arg_26_0.headerRow then
		var_26_0 = arg_26_0.headerRow:getHeight()
	end

	arg_26_0.dataSpace = arg_26_1

	arg_26_0.dataSpace:applyStyle({
		height = arg_26_0:getHeight() - var_26_0 - arg_26_0:getMarginTop()
	})
end

function UITable.setRowStyle(arg_27_0, arg_27_1, arg_27_2)
	arg_27_0.rowBaseStyle = arg_27_1

	if not arg_27_2 then
		for iter_27_0, iter_27_1 in pairs(arg_27_0.rows) do
			iter_27_1:setStyle(arg_27_1)
		end
	end
end

function UITable.setColumnStyle(arg_28_0, arg_28_1, arg_28_2)
	arg_28_0.columBaseStyle = arg_28_1

	if not arg_28_2 then
		for iter_28_0, iter_28_1 in pairs(arg_28_0.columns) do
			for iter_28_2, iter_28_3 in pairs(iter_28_1) do
				iter_28_3:setStyle(arg_28_1)
			end
		end
	end
end

function UITable.setHeaderRowStyle(arg_29_0, arg_29_1)
	arg_29_0.headerRowBaseStyle = arg_29_1

	if arg_29_0.headerRow then
		arg_29_0.headerRow:setStyle(arg_29_1)
	end
end

function UITable.setHeaderColumnStyle(arg_30_0, arg_30_1)
	arg_30_0.headerColumnBaseStyle = arg_30_1

	for iter_30_0, iter_30_1 in pairs(arg_30_0.headerColumns) do
		iter_30_1:setStyle(arg_30_1)
	end
end

UITableRow = extends(UIWidget, "UITableRow")

function UITableRow.onFocusChange(arg_31_0, arg_31_1)
	if arg_31_1 and arg_31_0.table then
		arg_31_0.table:selectRow(arg_31_0)
	end
end

function UITableRow.onStyleApply(arg_32_0, arg_32_1, arg_32_2)
	for iter_32_0, iter_32_1 in pairs(arg_32_2) do
		if iter_32_0 == "even-background-color" then
			arg_32_0.evenBackgroundColor = iter_32_1
		elseif iter_32_0 == "odd-background-color" then
			arg_32_0.oddBackgroundColor = iter_32_1
		end
	end
end

function UITableRow.updateBackgroundColor(arg_33_0)
	arg_33_0.backgroundColor = nil

	local var_33_0 = arg_33_0.rowId % 2 == 0

	if var_33_0 and arg_33_0.evenBackgroundColor then
		arg_33_0.backgroundColor = arg_33_0.evenBackgroundColor
	elseif not var_33_0 and arg_33_0.oddBackgroundColor then
		arg_33_0.backgroundColor = arg_33_0.oddBackgroundColor
	end

	if arg_33_0.backgroundColor then
		arg_33_0:mergeStyle({
			["background-color"] = arg_33_0.backgroundColor
		})
	end
end

UITableHeaderColumn = extends(UIButton, "UITableHeaderColumn")

function UITableHeaderColumn.onClick(arg_34_0)
	if arg_34_0.table then
		arg_34_0.table:setSorting(arg_34_0.colId)
		arg_34_0.table:sort()
	end
end
