return function(placeName)
	local bytecodeFolder = ("%sBytecode"):format(placeName)
	local bytecodeCache = {}
	local tuples = {ussi = "UniversalSynSaveInstance", compBc = "CompileUrl", cache = "RemoteCacheSource"}
	local savedCount = 0
	
	local function listTupleError(source, tuple)
		local represented = ""
		
		for key, tupleValue in ipairs(tuple) do
			represented ..= ("/%s"):format(tuples[tupleValue] or "")
		end
		
		return ("[%s] %s"):format(("LuauLens%s"):format(represented), source)
	end

	local function decompile(scriptInstance)
		local success, bytecode = pcall(getscriptbytecode, scriptInstance)
		
		if not success or type(bytecode) ~= "string" or #bytecode < 4 then
			return ("-- Did not find valid output for script %s"):format(scriptInstance:GetFullName())
		end

		local id = bytecodeCache[bytecode]
		
		if not id then
			savedCount += 1
			id = savedCount
			bytecodeCache[bytecode] = id
			pcall(writefile, ("%s/%05d.bin"):format(bytecodeFolder, id), bytecode)
		end

		return ("-- LuauLensDecompileInputId: %05d"):format(id)
	end

	local function fetch(url)
		local success, src = pcall(function()
			return game:HttpGet(("%ssaveinstance.luau"):format(url), true)
		end)

		if not success or type(src) ~= "string" or src == "" then
			return
		end

		local callback, loadErr = loadstring(src, "saveinstance")
		
		if not callback then
			return warn(listTupleError(("Failed to compile from %s: %s"):format(url, tostring(loadErr)), {"ussi", "compBc"}))
		end

		return callback, src
	end

	local function checkAndReturn(...)
		for key, argument in ipairs({...}) do
			local values = {argument[1](unpack(argument[2]))}
			
			if values[1] then
				return unpack(values)
			end
		end
	end

	pcall(makefolder, bytecodeFolder)
	getgenv().decompile = decompile

	local cacheFile = ("%s/saveinstance.luau"):format("ussi_cache")
	local callback, src = checkAndReturn(
		{fetch, {"https://raw.githubusercontent.com/luau/UniversalSynSaveInstance/main/"}},
		{fetch, {"https://codeberg.org/phoriah/UniversalSynSaveInstance/raw/branch/main/"}}
	)

	if callback and src then
		pcall(makefolder, "ussi_cache")
		writefile(cacheFile, src)
	else
		local success, cachedSrc = pcall(readfile, cacheFile)
		
		if success and type(cachedSrc) == "string" and cachedSrc ~= "" then
			callback = loadstring(cachedSrc, "saveinstance")
		end
	end

	if type(callback) ~= "function" then
		error(listTupleError("Unable to load saveinstance from remote sources or cache.", {"ussi", "cache"}))
	end
	
	local LuauLensSaveInstance = callback()

	return function(params)
		params = typeof(params) == "table" and params or {}
		params.AvoidFileOverwrite = false
		params.Binary = false
		params.DecompileTimeout = -1
		params.FileName = placeName
		
		return LuauLensSaveInstance(params)
	end
end
-- wowzers 100 lines
