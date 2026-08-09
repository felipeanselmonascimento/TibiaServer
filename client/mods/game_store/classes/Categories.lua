if not Categories then
	Categories = {}
	Categories.__index = Categories
	Categories.categoryTable = {}
	Categories.buttonSize = 20
	Categories.selectButton = nil
	Categories.selectTreeItem = nil
	Categories.name = ""
end

function Categories.configure(arg_1_0, arg_1_1)
	local var_1_0 = StoreWindow.categories
	local var_1_1 = var_1_0:getLayout()

	if var_1_1 then
		var_1_1:disableUpdates()
	end

	for iter_1_0, iter_1_1 in pairs(var_1_0:getChildren()) do
		iter_1_1:destroy()
	end

	Categories.categoryTable = {
		[0] = {
			name = "Home",
			icon = "/images/store/icon-store-home"
		}
	}

	local var_1_2 = {
		"Home"
	}

	Store.isStreamer = false

	for iter_1_2, iter_1_3 in pairs(arg_1_1) do
		if iter_1_3.name:lower():find("streamer") then
			Store.isStreamer = true

			break
		end
	end

	for iter_1_4, iter_1_5 in pairs(arg_1_1) do
		if #iter_1_5.parent == 0 then
			for iter_1_6 = 1, #Categories.categoryTable do
				if Categories.categoryTable[iter_1_6].name == iter_1_5.name then
					Categories.categoryTable[iter_1_6].icon = iter_1_5.icon

					break
				end
			end

			if not table.contains(var_1_2, iter_1_5.name) then
				var_1_2[#var_1_2 + 1] = iter_1_5.name
				Categories.categoryTable[#Categories.categoryTable + 1] = {
					name = iter_1_5.name,
					icon = iter_1_5.icon
				}
			end
		else
			local var_1_3 = false

			for iter_1_7 = 1, #Categories.categoryTable do
				if Categories.categoryTable[iter_1_7].name == iter_1_5.parent then
					if not Categories.categoryTable[iter_1_7].childs then
						Categories.categoryTable[iter_1_7].childs = {}
					end

					if not table.contains(var_1_2, iter_1_5.name) then
						var_1_2[#var_1_2 + 1] = iter_1_5.name
						Categories.categoryTable[iter_1_7].childs[#Categories.categoryTable[iter_1_7].childs + 1] = {
							name = iter_1_5.name,
							icon = iter_1_5.icon
						}
					end

					local var_1_4 = true
				end
			end
		end
	end

	Categories.categoryTable[#Categories.categoryTable + 1] = {
		name = "Search",
		disabled = true,
		icon = "/images/store/icon-store-search-result"
	}

	for iter_1_8, iter_1_9 in pairs(Categories.categoryTable) do
		local var_1_5 = g_ui.createWidget("TreeItem", var_1_0)

		var_1_5:setId(iter_1_8)
		var_1_5.mainButton.text:setText(iter_1_9.name)

		if iter_1_9.childs and #iter_1_9.childs > 0 then
			var_1_5.mainButton.scroll:setVisible(true)
		else
			var_1_5.mainButton.scroll:setHeight(0)
		end

		local var_1_6 = var_1_5:getChildById("highlightMenuBorder")

		if var_1_6 then
			var_1_6:setVisible(iter_1_8 == 1)
			var_1_6:setImageShader("text_staff")
		end

		if iter_1_8 == 1 then
			var_1_5.mainButton.text:setImageShader("text_gold2")
		end

		if iter_1_9.disabled then
			var_1_5:setVisible(false)
		end

		if g_resources.fileExists(iter_1_9.icon) or table.contains({
			"Home",
			"Search"
		}, iter_1_9.name) then
			var_1_5.mainButton.icon:setImageSource(iter_1_9.icon)
		else
			local var_1_7 = var_1_5.mainButton.icon

			var_1_7.currentImageRequest = Store.currentRequest
			Store.imageRequests[Store.currentRequest] = var_1_7
			Store.currentRequest = Store.currentRequest + 1

			var_1_7:insertLuaCall("onDestroy")

			function var_1_7.onDestroy()
				Store.imageRequests[var_1_7.currentImageRequest] = nil
			end

			Store:downloadImage(var_1_7.currentImageRequest, "13/" .. iter_1_9.icon)
		end

		function var_1_5.mainButton.onClick()
			Categories:onSelectCategory(var_1_5.mainButton)
		end
	end

	if var_1_1 then
		var_1_1:enableUpdates()
		var_1_1:update()
	end
end

function Categories.onSelectCategory(arg_4_0, arg_4_1, arg_4_2)
	if not arg_4_1 or not arg_4_1:getParent() then
		return
	end

	local var_4_0 = tonumber(arg_4_1:getParent():getId())
	local var_4_1 = Categories.categoryTable[var_4_0]

	if not var_4_1 then
		return
	end

	if Categories.selectTreeItem == arg_4_1 then
		return true
	end

	local var_4_2 = StoreWindow.categories

	for iter_4_0, iter_4_1 in pairs(var_4_2:getChildren()) do
		local var_4_3 = tonumber(iter_4_1:getId())
		local var_4_4 = iter_4_1:getChildById("highlightMenuBorder")

		if var_4_4 then
			var_4_4:setVisible(var_4_3 == 1)
			var_4_4:setImageShader("text_staff")
		end

		if var_4_3 == 1 then
			iter_4_1.mainButton.text:setImageShader("text_gold2")
		end
	end

	if Categories.selectTreeItem and Categories.selectTreeItem:getParent() then
		Categories.selectTreeItem:getParent():setHeight(Categories.buttonSize)
		Categories.selectTreeItem:getParent():getChildById("panel"):setVisible(false)
		Categories.selectTreeItem:getParent():getChildById("panel"):setHeight(0)

		for iter_4_2, iter_4_3 in pairs(Categories.selectTreeItem:getParent():getChildById("panel"):getChildren()) do
			iter_4_3:destroy()
		end

		Categories.selectTreeItem = nil
	end

	local var_4_5 = false
	local var_4_6
	local var_4_7 = true
	local var_4_8 = arg_4_1:getParent()

	if var_4_1.childs and var_4_8 then
		var_4_8:setHeight(Categories.buttonSize + #var_4_1.childs * Categories.buttonSize)

		if #var_4_1.childs < 3 then
			var_4_8:getChildById("panel"):setHeight(#var_4_1.childs * Categories.buttonSize + 2)
		else
			var_4_8:getChildById("panel"):setHeight(#var_4_1.childs * Categories.buttonSize + 1)
		end

		var_4_8:getChildById("panel"):setVisible(true)
		var_4_8:getChildById("arrow"):setVisible(true)

		for iter_4_4, iter_4_5 in ipairs(var_4_1.childs) do
			local var_4_9 = g_ui.createWidget("TreeButton", arg_4_1:getParent():getChildById("panel"))
			local var_4_10 = "TreeButton" .. tostring(iter_4_4)

			var_4_9:setId(var_4_10)

			local var_4_11 = var_4_9.icon

			var_4_11.currentImageRequest = Store.currentRequest
			Store.imageRequests[Store.currentRequest] = var_4_11
			Store.currentRequest = Store.currentRequest + 1

			var_4_11:insertLuaCall("onDestroy")

			function var_4_11.onDestroy()
				Store.imageRequests[var_4_11.currentImageRequest] = nil
			end

			Store:downloadImage(var_4_11.currentImageRequest, "13/" .. iter_4_5.icon)

			local var_4_12 = (iter_4_4 - 1) * 20 + Categories.buttonSize / 3

			if not arg_4_2 and not var_4_5 then
				var_4_5 = true

				var_4_8.arrow:setMarginTop(var_4_12)
			end

			function var_4_9.onClick()
				if var_4_6 == var_4_9 then
					return true
				end

				if var_4_6 then
					var_4_6:setOn(false)
					var_4_6.text:setColor("$var-text-cip-color")
				end

				var_4_6 = var_4_9

				var_4_6:setOn(true)
				var_4_6.text:setColor("$var-text-cip-color-highlight")
				var_4_8.arrow:setMarginTop(var_4_12)
				g_game.requestStoreOffers(OPEN_CATEGORY, iter_4_5.name, 0)
			end

			var_4_9:getChildById("text"):setText(short_text(iter_4_5.name, 16))

			if var_4_7 then
				var_4_7 = false
				var_4_6 = var_4_9

				var_4_6:setOn(true)
				var_4_6.text:setColor("$var-text-cip-color-highlight")
			end
		end
	elseif arg_4_1 then
		arg_4_1.scroll:setHeight(0)
	end

	if not arg_4_2 then
		g_game.doThing(false)

		if var_4_1.name == "Home" then
			g_game.requestStoreOffers(OPEN_HOME, "", 0)
		elseif var_4_1.childs and #var_4_1.childs > 0 then
			g_game.requestStoreOffers(OPEN_CATEGORY, var_4_1.childs[1].name, 0)
		else
			g_game.requestStoreOffers(OPEN_CATEGORY, var_4_1.name, 0)
		end

		g_game.doThing(true)
	end

	Categories.selectTreeItem = arg_4_1
	Categories.name = arg_4_2
end

function Categories.setupSearch(arg_7_0, arg_7_1)
	Categories.categoryTable[#Categories.categoryTable].disabled = arg_7_1

	local var_7_0 = StoreWindow.categories
	local var_7_1 = var_7_0:getLayout()

	if var_7_1 then
		var_7_1:disableUpdates()
	end

	for iter_7_0, iter_7_1 in pairs(var_7_0:getChildren()) do
		iter_7_1:destroy()
	end

	for iter_7_2, iter_7_3 in pairs(Categories.categoryTable) do
		local var_7_2 = g_ui.createWidget("TreeItem", var_7_0)

		var_7_2:setId(iter_7_2)
		var_7_2.mainButton.text:setText(iter_7_3.name)

		if iter_7_3.childs and #iter_7_3.childs > 0 then
			var_7_2.mainButton.scroll:setVisible(true)
		else
			var_7_2.mainButton.scroll:setHeight(0)
		end

		local var_7_3 = var_7_2:getChildById("highlightMenuBorder")

		if var_7_3 then
			var_7_3:setVisible(iter_7_2 == 1)
			var_7_3:setImageShader("text_staff")
		end

		if iter_7_2 == 1 then
			var_7_2.mainButton.text:setImageShader("text_gold2")
		end

		if iter_7_3.disabled then
			var_7_2:setVisible(false)
		end

		if g_resources.fileExists(iter_7_3.icon) or table.contains({
			"Home",
			"Search"
		}, iter_7_3.name) then
			var_7_2.mainButton.icon:setImageSource(iter_7_3.icon)
		else
			local var_7_4 = var_7_2.mainButton.icon

			var_7_4.currentImageRequest = Store.currentRequest
			Store.imageRequests[Store.currentRequest] = var_7_4
			Store.currentRequest = Store.currentRequest + 1

			var_7_4:insertLuaCall("onDestroy")

			function var_7_4.onDestroy()
				Store.imageRequests[var_7_4.currentImageRequest] = nil
			end

			Store:downloadImage(var_7_4.currentImageRequest, "13/" .. iter_7_3.icon)
		end

		function var_7_2.mainButton.onClick()
			Categories:onSelectCategory(var_7_2.mainButton)
		end
	end

	if var_7_1 then
		var_7_1:enableUpdates()
		var_7_1:update()
	end
end
