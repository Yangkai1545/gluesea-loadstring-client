--!nonstrict
--[[
	gluesea client -- bootstrap (single-line loadstring entry point)

	Usage (executor):
		loadstring(game:HttpGet("https://raw.githubusercontent.com/<USER>/<REPO>/main/bootstrap.lua"))()

	Dev (local files, executor can read them):
		getgenv().GLUESEA_DEV_DIR = "C:/decay/gluesea-client/"
		loadstring(readfile("C:/decay/gluesea-client/bootstrap.lua"))()

	Overrides:
		getgenv().GLUESEA_BASE     = "https://raw.githubusercontent.com/<USER>/<REPO>/main/"
		getgenv().GLUESEA_DEV_DIR  = "C:/path/to/gluesea-client/"
]]

local CONFIG = {
	BASE_URL = "https://raw.githubusercontent.com/Yangkai1545/gluesea-loadstring-client/main/",
	FUSION = "fusion-0.3-bundle.lua",
	DATA_FEED = "datafeed.lua",
	GAME_DATA = "gamedata.lua",
	UI_LIB = "ui_lib.lua",
	MAIN = "main.lua",
	NO_CACHE = true,
}

local genv = getgenv
if genv and type(genv().GLUESEA_BASE) == "string" then
	CONFIG.BASE_URL = genv().GLUESEA_BASE
end
local base = CONFIG.BASE_URL
if base:sub(-1) ~= "/" then
	base = base .. "/"
end
local devDir = genv and genv().GLUESEA_DEV_DIR or nil
if type(devDir) == "string" and devDir ~= "" and devDir:sub(-1) ~= "/" then
	devDir = devDir .. "/"
end

-- single-instance guard -------------------------------------------------------
print("[gluesea] bootstrap start (" .. tostring(game.PlaceId) .. ")")

local previous = genv and genv().GlueSeaClient
if previous and type(previous.Unload) == "function" then
	pcall(previous.Unload)
end

local function fetch(file)
	if devDir and type(readfile) == "function" then
		local ok, body = pcall(readfile, devDir .. file)
		if ok and type(body) == "string" and #body > 0 then
			return body
		end
	end
	local url = base .. file
	if CONFIG.NO_CACHE then
		url = url .. "?cb=" .. tostring(os.time())
	end
	local body = game:HttpGet(url)
	if type(body) ~= "string" or #body == 0 then
		error("[gluesea] empty response for " .. file .. " (" .. url .. ")", 2)
	end
	return body
end

local function loadModule(file, inject)
	local source = fetch(file)
	local chunk, compileErr = loadstring(source, "=gluesea:" .. file)
	if not chunk then
		error("[gluesea] compile failed for " .. file .. ": " .. tostring(compileErr), 2)
	end
	local ok, result = pcall(chunk, inject)
	if not ok then
		error("[gluesea] runtime error in " .. file .. ": " .. tostring(result), 2)
	end
	return result
end

local Fusion = loadModule(CONFIG.FUSION)
if type(Fusion) ~= "table" or type(Fusion.version) ~= "table" then
	error("[gluesea] fusion bundle did not return a Fusion table", 2)
end
if genv then
	genv().GlueSeaFusion = Fusion
	genv().Fusion = Fusion
end

local Feed = loadModule(CONFIG.DATA_FEED)
if genv then
	genv().GlueSeaFeed = Feed
		or genv().DecayFeed
end

local GameData = loadModule(CONFIG.GAME_DATA)
if genv then
	genv().GlueSeaData = GameData
end

local Library = loadModule(CONFIG.UI_LIB)
if genv then
	genv().GlueSeaUiLib = Library
end

local client = loadModule(CONFIG.MAIN)
if genv then
	genv().GlueSeaBase = base
end

print("[gluesea] loaded" .. (devDir and " (dev dir)" or " (github)"))
return client
