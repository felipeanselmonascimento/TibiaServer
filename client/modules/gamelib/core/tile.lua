function Tile.hasItem(arg_1_0, arg_1_1)
	for iter_1_0, iter_1_1 in pairs(arg_1_0:getItems()) do
		if iter_1_1:getId() == arg_1_1 then
			return true
		end
	end

	return false
end
