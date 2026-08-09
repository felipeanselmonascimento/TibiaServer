UIPopupMenu = extends(UIWidget, "UIPopupMenu")

local var_0_0

function UIPopupMenu.create()
	local var_1_0 = UIPopupMenu.internalCreate()
	local var_1_1 = UIVerticalLayout.create(var_1_0)

	var_1_1:setFitChildren(true)
	var_1_0:setLayout(var_1_1)

	var_1_0.isGameMenu = false

	var_1_0:insertLuaCall("onGeometryChange")
	var_1_0:insertLuaCall("onDestroy")

	if g_ui.getCustomInputWidget() then
		var_1_0.lastLockedWidget = g_ui.getCustomInputWidget()
	end

	g_client.setInputLockWidget(nil)
	g_client.setInputLockWidget(var_1_0)

	return var_1_0
end

function UIPopupMenu.display(arg_2_0, arg_2_1)
	if arg_2_0:getChildCount() == 0 then
		arg_2_0:destroy()

		return
	end

	if g_ui.isMouseGrabbed() then
		arg_2_0:destroy()

		return
	end

	if var_0_0 then
		var_0_0:destroy()
	end

	if arg_2_1 == nil then
		arg_2_1 = g_window.getMousePosition()
	end

	rootWidget:addChild(arg_2_0)
	arg_2_0:setPosition(arg_2_1)
	g_mouse.updateGrabber(arg_2_0, "")
	arg_2_0:grabMouse()
	arg_2_0:focus()
	arg_2_0:setHeight(arg_2_0:getHeight() + 10)

	var_0_0 = arg_2_0
end

function UIPopupMenu.onGeometryChange(arg_3_0, arg_3_1, arg_3_2)
	local var_3_0 = arg_3_0:getParent()

	if not var_3_0 then
		return
	end

	local var_3_1 = var_3_0:getY() + var_3_0:getHeight()
	local var_3_2 = var_3_0:getX() + var_3_0:getWidth()

	if var_3_1 < arg_3_2.y + arg_3_2.height then
		local var_3_3 = var_3_1 - arg_3_2.height

		if var_3_3 > 0 and var_3_1 > var_3_3 + arg_3_2.height then
			arg_3_0:setY(var_3_3)
		end
	end

	if var_3_2 < arg_3_2.x + arg_3_2.width then
		local var_3_4 = var_3_2 - arg_3_2.width

		if var_3_4 > 0 and var_3_2 > var_3_4 + arg_3_2.width then
			arg_3_0:setX(var_3_4)
		end
	end

	arg_3_0:bindRectToParent()
end

function UIPopupMenu.addOption(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	local var_4_0 = g_ui.createWidget(arg_4_0:getStyleName() .. "Button", arg_4_0)

	local function var_4_1(arg_5_0)
		arg_4_0:destroy()
		arg_4_2()
	end

	if g_app.isMobile() then
		function var_4_0.onTouchRelease(arg_6_0, arg_6_1, arg_6_2)
			if arg_6_0:containsPoint(arg_6_1) then
				var_4_1(arg_6_0)

				return true
			end

			return false
		end

		function var_4_0.onMouseRelease(arg_7_0, arg_7_1, arg_7_2)
			if arg_7_2 == MouseLeftButton and arg_7_0:containsPoint(arg_7_1) then
				var_4_1(arg_7_0)

				return true
			end

			return false
		end
	else
		var_4_0.onClick = var_4_1
	end

	if type(arg_4_1) == "table" then
		var_4_0:setColoredText(arg_4_1)
	else
		var_4_0:setRichText(arg_4_1)
	end

	local var_4_2 = var_4_0:getTextSize().width + var_4_0:getMarginLeft() + var_4_0:getMarginRight() + 50

	if arg_4_3 then
		local var_4_3 = g_ui.createWidget(arg_4_0:getStyleName() .. "ShortcutLabel", var_4_0)

		if type(arg_4_3) == "table" then
			var_4_3:setColoredText(arg_4_3)
		else
			var_4_3:setRichText(tr(arg_4_3))
		end

		var_4_2 = var_4_2 + var_4_3:getTextSize().width + var_4_3:getMarginLeft() + var_4_3:getMarginRight()
	end

	arg_4_0:setWidth(math.max(arg_4_0:getWidth(), var_4_2))
	arg_4_0:setHeight(arg_4_0:getHeight() + var_4_0:getHeight())
end

function UIPopupMenu.addCheckBoxOption(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4)
	local var_8_0 = g_ui.createWidget(arg_8_0:getStyleName() .. "CheckBox", arg_8_0)

	local function var_8_1(arg_9_0)
		arg_8_2()
		arg_8_0:destroy()
	end

	if g_app.isMobile() then
		function var_8_0.onTouchRelease(arg_10_0, arg_10_1, arg_10_2)
			if arg_10_0:containsPoint(arg_10_1) then
				var_8_1(arg_10_0)

				return true
			end

			return false
		end

		function var_8_0.onMouseRelease(arg_11_0, arg_11_1, arg_11_2)
			if arg_11_2 == MouseLeftButton and arg_11_0:containsPoint(arg_11_1) then
				var_8_1(arg_11_0)

				return true
			end

			return false
		end
	else
		var_8_0.onClick = var_8_1
	end

	var_8_0:setRichText(arg_8_1)
	var_8_0:setChecked(arg_8_4)

	local var_8_2 = var_8_0:getTextSize().width + var_8_0:getMarginLeft() + var_8_0:getMarginRight() + 50

	if arg_8_3 then
		local var_8_3 = g_ui.createWidget(arg_8_0:getStyleName() .. "ShortcutLabel", var_8_0)

		var_8_3:setRichText(arg_8_3)

		var_8_2 = var_8_2 + var_8_3:getTextSize().width + var_8_3:getMarginLeft() + var_8_3:getMarginRight()
	end

	arg_8_0:setWidth(math.max(arg_8_0:getWidth(), var_8_2))

	return var_8_0
end

function UIPopupMenu.addSeparator(arg_12_0)
	local var_12_0 = g_ui.createWidget("HorizontalSeparator", arg_12_0)

	var_12_0:setMarginLeft(1)
	var_12_0:setMarginRight(1)
	arg_12_0:setHeight(arg_12_0:getHeight() + (var_12_0:getHeight() + 4))
end

function UIPopupMenu.setGameMenu(arg_13_0, arg_13_1)
	arg_13_0.isGameMenu = arg_13_1

	arg_13_0:setHeight(22)
end

function UIPopupMenu.onDestroy(arg_14_0)
	if var_0_0 == arg_14_0 then
		var_0_0 = nil
	end

	g_mouse.updateGrabber(arg_14_0, "")
	arg_14_0:ungrabMouse()

	if arg_14_0.lastLockedWidget then
		g_client.setInputLockWidget(arg_14_0.lastLockedWidget)
	end

	scheduleEvent(function()
		rootWidget:getChildById("gameRootPanel"):focus()
	end, 50)
end

function UIPopupMenu.onMousePress(arg_16_0, arg_16_1, arg_16_2)
	if not arg_16_0:containsPoint(arg_16_1) then
		arg_16_0:destroy()
	end

	return true
end

function UIPopupMenu.onKeyPress(arg_17_0, arg_17_1, arg_17_2)
	if arg_17_1 == KeyEscape then
		arg_17_0:destroy()

		return true
	end

	return false
end

function UIPopupMenu.configureCreatureOption(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
	local var_18_0 = arg_18_1:getGroupType()

	if arg_18_2:isLocalPlayer() then
		arg_18_0:addOption(tr("Customise Character"), function()
			g_game.requestOutfit(0)
		end)

		if arg_18_1:isInFight() or arg_18_1:hasPzLock() then
			arg_18_0:addOption(tr("Remaining PZ lock time"), function()
				g_game.requestPZInfo()
			end)
		end

		if g_game.getFeature(GamePlayerMounts) then
			if not arg_18_1:isMounted() then
				arg_18_0:addOption(tr("Mount"), function()
					arg_18_1:mount()
				end)
			else
				arg_18_0:addOption(tr("Dismount"), function()
					arg_18_1:dismount()
				end)
			end
		end

		if g_game.getFeature(GamePrey) and modules.game_prey then
			arg_18_0:addOption(tr("Open Prey Dialog"), function()
				modules.game_prey.show()
			end)
		end

		if arg_18_2:isPartyMember() then
			if arg_18_2:isPartyLeader() then
				if arg_18_2:isPartySharedExperienceActive() then
					arg_18_0:addOption(tr("Disable Shared Experience"), function()
						g_game.partyShareExperience(false)
					end)
				else
					arg_18_0:addOption(tr("Enable Shared Experience"), function()
						g_game.partyShareExperience(true)
					end)
				end
			end

			arg_18_0:addOption(tr("Leave Party"), function()
				g_game.partyLeave()
			end)
		end

		arg_18_0:addOption(tr("Inspect %s Prestige", arg_18_2:getName()), function()
			g_game.sendRequestPrestigeInspect(arg_18_2:getName())
		end)
		arg_18_0:addOption(tr("Level to share experience"), function()
			local var_28_0 = arg_18_1:getLevel()
			local var_28_1 = math.floor(var_28_0 / 1.5)
			local var_28_2 = math.floor(var_28_0 * 1.5)
			local var_28_3 = string.format("The level [color='#62ACDE']%d[/color] character shares experience\nwith levels [color='#62ACDE']%d[/color] to [color='#62ACDE']%d[/color].", var_28_0, var_28_1, var_28_2)

			modules.game_textmessage.displayMessage(MessageModes.Game, var_28_3)
			m_console.onTextMessage(MessageModes.Game, var_28_3)
		end)
		arg_18_0:addSeparator()
		arg_18_0:addOption(tr("Copy Name"), function()
			g_window.setClipboardText(arg_18_2:getName())
		end)
	else
		local var_18_1 = arg_18_1:getPosition()
		local var_18_2
		local var_18_3 = not g_app.isMobile() and not arg_18_3 and "(Alt)" or nil
		local var_18_4 = arg_18_2:getPosition() or var_18_1

		if var_18_4.z == var_18_1.z then
			if not arg_18_2:isNpc() and (var_18_0 <= GroupTypes.GroupSeniorTutor or var_18_0 >= GroupTypes.GroupCommunity) then
				if g_game.getAttackingCreature() ~= arg_18_2 then
					arg_18_0:addOption(tr("Attack"), function()
						modules.game_helper.helperConfig.currentLockedTargetId = arg_18_2:getId()

						g_game.attack(arg_18_2)
					end, var_18_3)
				else
					arg_18_0:addOption(tr("Stop Attack"), function()
						modules.game_helper.helperConfig.currentLockedTargetId = 0

						g_game.cancelAttack()
					end, var_18_3)
				end
			end

			if var_18_0 >= GroupTypes.GroupCommunity and arg_18_2:isPlayer() then
				arg_18_0:addOption(tr("Spy") .. " " .. arg_18_2:getName(), function()
					g_game.talk("/spy " .. arg_18_2:getName())
				end)
			end

			if arg_18_2:isNpc() and var_18_4.z == var_18_1.z then
				arg_18_0:addOption(tr("Talk"), function()
					if math.abs(var_18_1.x - var_18_4.x) > 4 or math.abs(var_18_1.y - var_18_4.y) > 4 then
						return
					end

					g_game.sendNPCTalk(arg_18_2:getId())
				end, var_18_3)
			end

			if var_18_0 <= GroupTypes.GroupSeniorTutor then
				if g_game.getFollowingCreature() ~= arg_18_2 then
					arg_18_0:addOption(tr("Follow"), function()
						g_game.follow(arg_18_2)
					end)
				else
					arg_18_0:addOption(tr("Stop Follow"), function()
						g_game.cancelFollow()
					end)
				end
			end
		end

		if arg_18_3 then
			arg_18_0:addOption(tr("Look"), function()
				g_game.look(arg_18_2, true)
			end)
		end

		if arg_18_2:isNpc() and arg_18_2:getIcon() == NpcIconHireling and not arg_18_3 then
			arg_18_0:addSeparator()
			arg_18_0:addOption(tr("Customise Character"), function()
				g_game.requestOutfit(2, arg_18_2:getId())
			end)
			arg_18_0:addOption(tr("Change Name/Sex"), function()
				g_game.openStore()
				g_game.requestStoreOffers(3, "", 21)
			end, "[color=$var-text-cip-store-timed](Store)[/color]")
			arg_18_0:addSeparator()
			arg_18_0:addOption(tr("Report Name"), function()
				modules.game_report.doReportName(arg_18_2:getName())
			end)
		end

		if arg_18_2:isPlayer() then
			if var_18_0 >= GroupTypes.GroupGameMaster then
				if var_18_0 ~= GroupTypes.GroupGameMaster then
					arg_18_0:addSeparator()
				end

				arg_18_0:addOption(tr("Information"), function()
					g_game.talk("/information " .. arg_18_2:getName())
				end)
				arg_18_0:addOption(tr("Check Player"), function()
					g_game.talk("/checkplayer " .. arg_18_2:getName())
				end)
				arg_18_0:addSeparator()
				arg_18_0:addOption(tr("Warning"), function()
					g_game.talk("/warning " .. arg_18_2:getName())
				end)
				arg_18_0:addOption(tr("Banishment"), function()
					g_game.sendRequestBanWindow(arg_18_2:getName())
				end)
			end

			arg_18_0:addSeparator()

			local var_18_5 = arg_18_2:getName()

			arg_18_0:addOption(tr("Message to %s", var_18_5), function()
				g_game.openPrivateChannel(var_18_5)
			end)

			if modules.game_console.hasOwnPrivateTab() and not arg_18_3 then
				arg_18_0:addOption(tr("Invite to private chat"), function()
					g_game.inviteToOwnChannel(var_18_5)
				end)
				arg_18_0:addOption(tr("Exclude from private chat"), function()
					g_game.excludeFromOwnChannel(var_18_5)
				end)
			end

			if not arg_18_1:hasVip(var_18_5) then
				arg_18_0:addOption(tr("Add %s to VIP list", var_18_5), function()
					g_game.addVip(var_18_5)
				end)
			end

			if modules.game_console.Communication:isIgnored(var_18_5) then
				arg_18_0:addOption(tr("Unignore") .. " " .. var_18_5, function()
					modules.game_console.Communication:removeIgnoredPlayer(var_18_5)
				end)
			elseif arg_18_2:getGroupType() < GroupTypes.GroupGameMaster then
				arg_18_0:addOption(tr("Ignore") .. " " .. var_18_5, function()
					modules.game_console.Communication:addIgnoredPlayer(var_18_5)
				end)
			end

			local var_18_6 = arg_18_1:getShield()
			local var_18_7 = arg_18_2:getShield()
			local var_18_8 = var_18_0 <= GroupTypes.GroupSeniorTutor or var_18_0 >= GroupTypes.GroupCommunity

			if var_18_8 and (var_18_6 == ShieldNone or var_18_6 == ShieldWhiteBlue) then
				if var_18_7 == ShieldWhiteYellow then
					arg_18_0:addOption(tr("Join %s's Party", arg_18_2:getName()), function()
						g_game.partyJoin(arg_18_2:getId())
					end)
				else
					arg_18_0:addOption(tr("Invite %s to Party", arg_18_2:getName()), function()
						g_game.partyInvite(arg_18_2:getId())
					end)
				end
			elseif var_18_8 and var_18_6 == ShieldWhiteYellow then
				if var_18_7 == ShieldWhiteBlue then
					arg_18_0:addOption(tr("Revoke %s's Invitation", arg_18_2:getName()), function()
						g_game.partyRevokeInvitation(arg_18_2:getId())
					end)
				end
			elseif var_18_8 and (var_18_6 == ShieldYellow or var_18_6 == ShieldYellowSharedExp or var_18_6 == ShieldYellowNoSharedExpBlink or var_18_6 == ShieldYellowNoSharedExp) then
				if var_18_7 == ShieldWhiteBlue then
					arg_18_0:addOption(tr("Revoke %s's Invitation", arg_18_2:getName()), function()
						g_game.partyRevokeInvitation(arg_18_2:getId())
					end)
				elseif var_18_7 == ShieldBlue or var_18_7 == ShieldBlueSharedExp or var_18_7 == ShieldBlueNoSharedExpBlink or var_18_7 == ShieldBlueNoSharedExp then
					arg_18_0:addOption(tr("Pass Leadership to %s", arg_18_2:getName()), function()
						g_game.partyPassLeadership(arg_18_2:getId())
					end)
				else
					arg_18_0:addOption(tr("Invite to Party"), function()
						g_game.partyInvite(arg_18_2:getId())
					end)
				end
			end

			if var_18_0 < GroupTypes.GroupGameMaster then
				arg_18_0:addOption(tr("Inspect %s Prestige", arg_18_2:getName()), function()
					g_game.sendRequestPrestigeInspect(arg_18_2:getName())
				end)
				arg_18_0:addSeparator()
				arg_18_0:addOption(tr("Report Name"), function()
					modules.game_report.doReportName(arg_18_2:getName())
				end)
				arg_18_0:addOption(tr("Report Bot/Macro"), function()
					modules.game_report.doReportMacro(arg_18_2:getId(), arg_18_2:getName())
				end)
			end
		end

		arg_18_0:addSeparator()
		arg_18_0:addOption(tr("Copy Name"), function()
			g_window.setClipboardText(arg_18_2:getName())
		end)
	end
end

local function var_0_1()
	if var_0_0 then
		var_0_0:destroy()
	end
end

local function var_0_2()
	if var_0_0 and var_0_0.isGameMenu then
		var_0_0:destroy()
	end
end

connect(rootWidget, {
	onGeometryChange = var_0_1
})
connect(g_game, {
	onGameEnd = var_0_2
})
