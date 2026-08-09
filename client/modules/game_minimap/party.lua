function Party.Update(arg_1_0)
	if not g_game.getLocalPlayer() then
		return
	end

	minimapWidget:showParty()
end

function Party.Leave(arg_2_0)
	for iter_2_0 = 1, #Party.Members do
		minimapWidget:removeOldParty(arg_2_0)
	end

	for iter_2_1 = 1, #Party.Members do
		if Party.Members[iter_2_1].Name == arg_2_0 then
			table.remove(Party.Members, iter_2_1)
		end
	end
end

function Party.Reset()
	minimapWidget:resetParty()
end

function Party.UpdateFloor(arg_4_0)
	minimapWidget:FloorUpdate(arg_4_0)
end

function Party.ChangeView()
	if Party.ShowNames == false then
		Party.ShowNames = true

		minimapWidget:ViewUpdate("Show")
	else
		Party.ShowNames = false

		minimapWidget:ViewUpdate("Hide")
	end
end
