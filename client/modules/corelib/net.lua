function translateNetworkError(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0

	if arg_1_0 == 111 then
		var_1_0 = tr("Connection refused, the server might be offline or restarting.\nPlease try again later.")
	elseif arg_1_0 == 110 then
		var_1_0 = tr("Connection timed out. Either your network is failing or the server is offline.")
	elseif arg_1_0 == 1 then
		var_1_0 = tr("Connection failed, the server address does not exist.")
	elseif arg_1_1 then
		var_1_0 = tr("Connection failed.")
	else
		var_1_0 = tr("Your connection has been lost.\nEither your network or the server went down.")
	end

	return var_1_0 .. " " .. tr("(ERROR %d)", arg_1_0)
end
