if not unpack then
	unpack = table.unpack
end

if not loadstring then
	loadstring = load
end

if not gcinfo then
	function gcinfo()
		return collectgarbage("count")
	end
end

if package and not package.loaders then
	package.loaders = package.searchers
end

if not math.atan2 then
	function math.atan2(arg_2_0, arg_2_1)
		return math.atan(arg_2_0, arg_2_1)
	end
end

if not math.pow then
	function math.pow(arg_3_0, arg_3_1)
		return arg_3_0^arg_3_1
	end
end

if not math.log10 then
	function math.log10(arg_4_0)
		return math.log(arg_4_0, 10)
	end
end

if not math.ldexp then
	function math.ldexp(arg_5_0, arg_5_1)
		return arg_5_0 * 2^arg_5_1
	end
end

if not math.mod then
	math.mod = math.fmod
end

if not table.getn then
	function table.getn(arg_6_0)
		return #arg_6_0
	end
end

if not table.maxn then
	function table.maxn(arg_7_0)
		local var_7_0 = 0

		for iter_7_0 in pairs(arg_7_0) do
			if type(iter_7_0) == "number" and var_7_0 < iter_7_0 then
				var_7_0 = iter_7_0
			end
		end

		return var_7_0
	end
end

if not setfenv and debug and debug.getupvalue then
	local function var_0_0(arg_8_0)
		local var_8_0 = 0
		local var_8_1

		repeat
			var_8_0 = var_8_0 + 1
			var_8_1 = debug.getupvalue(arg_8_0, var_8_0)
		until var_8_1 == "_ENV" or var_8_1 == nil

		return var_8_0, var_8_1
	end

	local function var_0_1(arg_9_0, arg_9_1)
		if type(arg_9_0) == "number" then
			if arg_9_0 == 0 then
				return nil
			end

			return debug.getinfo(arg_9_0 + arg_9_1, "f").func
		end

		return arg_9_0 or debug.getinfo(2 + arg_9_1, "f").func
	end

	function getfenv(arg_10_0)
		local var_10_0 = var_0_1(arg_10_0, 1)

		if not var_10_0 then
			return _G
		end

		local var_10_1, var_10_2 = var_0_0(var_10_0)

		if var_10_2 ~= "_ENV" then
			return _G
		end

		local var_10_3, var_10_4 = debug.getupvalue(var_10_0, var_10_1)

		return var_10_4
	end

	function setfenv(arg_11_0, arg_11_1)
		local var_11_0 = var_0_1(arg_11_0, 1)

		if not var_11_0 then
			return
		end

		local var_11_1, var_11_2 = var_0_0(var_11_0)

		if var_11_2 == "_ENV" then
			debug.upvaluejoin(var_11_0, var_11_1, function()
				return arg_11_1
			end, 1)
		end

		return var_11_0
	end
end

if ("%d"):format(1) and math.type and math.type(1.5) == "float" then
	local var_0_2 = string.format
	local var_0_3 = {
		o = true,
		i = true,
		x = true,
		u = true,
		d = true,
		X = true,
		c = true
	}

	function string.format(arg_13_0, ...)
		if type(arg_13_0) ~= "string" or select("#", ...) == 0 then
			return var_0_2(arg_13_0, ...)
		end

		local var_13_0 = table.pack(...)
		local var_13_1 = 0

		for iter_13_0 in arg_13_0:gmatch("%%[-+ #0]*%d*%.?%d*(%a?)") do
			if iter_13_0 ~= "" then
				var_13_1 = var_13_1 + 1

				local var_13_2 = var_13_0[var_13_1]

				if var_0_3[iter_13_0] and type(var_13_2) == "number" and var_13_2 % 1 ~= 0 then
					var_13_0[var_13_1] = var_13_2 < 0 and math.ceil(var_13_2) or math.floor(var_13_2)
				end
			end
		end

		return var_0_2(arg_13_0, table.unpack(var_13_0, 1, var_13_0.n))
	end
end

if math.type then
	function numtostr(arg_14_0)
		if type(arg_14_0) ~= "number" then
			return tostring(arg_14_0)
		end

		if math.type(arg_14_0) == "float" and arg_14_0 % 1 == 0 then
			return string.format("%d", arg_14_0)
		end

		return tostring(arg_14_0)
	end
else
	function numtostr(arg_15_0)
		return arg_15_0
	end
end
