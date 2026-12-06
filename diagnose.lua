--!nonstrict
--[[
	gluesea client -- diagnostic (paste in executor, copy the console output)

	loadstring(game:HttpGet("https://raw.githubusercontent.com/Yangkai1545/gluesea-loadstring-client/main/diagnose.lua"))()
]]

local REPO = "https://raw.githubusercontent.com/Yangkai1545/gluesea-loadstring-client/main/"

local function line(text)
	print("[diag] " .. tostring(text))
end

line("executor: " .. tostring((type(identifyexecutor) == "function" and (pcall(identifyexecutor) and identifyexecutor())) or "unknown"))
line("place: " .. tostring(game.PlaceId) .. "  job: " .. tostring(game.JobId))
line("apis: loadstring=" .. type(loadstring) .. " HttpGet=" .. type(game.HttpGet)
	.. " writefile=" .. type(writefile) .. " getgenv=" .. type(getgenv) .. " gethui=" .. type(gethui))

local files = { "bootstrap.lua", "gamedata.lua", "ui_lib.lua", "main.lua", "datafeed.lua", "fusion-0.3-bundle.lua" }
for _, file in ipairs(files) do
	local ok, body = pcall(function()
		return game:HttpGet(REPO .. file .. "?cb=" .. tostring(os.time()))
	end)
	if ok and type(body) == "string" then
		line(string.format("http %-22s OK  %d bytes", file, #body))
	else
		line(string.format("http %-22s FAIL  %s", file, tostring(body)))
	end
end

line("loading bootstrap ...")
local ok, result = pcall(function()
	local body = game:HttpGet(REPO .. "bootstrap.lua?cb=" .. tostring(os.time()))
	local chunk, compileErr = loadstring(body, "=gluesea-bootstrap")
	if not chunk then
		error("compile: " .. tostring(compileErr))
	end
	return chunk()
end)
line("load: " .. (ok and "OK" or ("FAIL: " .. tostring(result))))

local client = getgenv and getgenv().GlueSeaClient
line("client: " .. type(client) .. (client and ("  v" .. tostring(client.Version)) or ""))
if client and client.Window then
	line("window: destroyed=" .. tostring(client.Window.Destroyed) .. "  open=" .. tostring(client.Window.IsOpen and client.Window:IsOpen()))
end

local function scan(root, label)
	if not root then
		line(label .. ": <none>")
		return
	end
	local hits = {}
	for _, gui in ipairs(root:GetDescendants()) do
		if gui:IsA("ScreenGui") and (string.find(string.lower(gui.Name), "gluesea", 1, true) or gui.Name == "decayclient") then
			table.insert(hits, string.format("%s(enabled=%s order=%s)", gui:GetFullName(), tostring(gui.Enabled), tostring(gui.DisplayOrder)))
		end
	end
	line(label .. " gluesea gui: " .. (next(hits) and table.concat(hits, ", ") or "<not found>"))
end

pcall(function()
	scan(game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), "PlayerGui")
end)
pcall(function()
	if type(gethui) == "function" then
		scan(gethui(), "gethui")
	end
end)

line("done - send the whole console output")
