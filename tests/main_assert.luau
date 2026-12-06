-- gluesea main smoke asserts (offline). Runs after mock + gamedata + main.

local client = __client
local Options = client.Options

local passed, failed = 0, 0
local function check(name, condition, extra)
	if condition then
		passed += 1
		print("PASS  " .. name)
	else
		failed += 1
		print(string.format("FAIL  %s%s", name, extra and ("  -> " .. tostring(extra)) or ""))
	end
end
local function eq(name, actual, expected)
	check(name, actual == expected, string.format("expected %s, got %s", tostring(expected), tostring(actual)))
end

local function fireHeartbeat(times)
	for _ = 1, times do
		RunService.Heartbeat:Fire(0.12)
	end
end

local function findToggle(name)
	for _, control in ipairs(Registry.toggles) do
		if control.Name == name then
			return control
		end
	end
	return nil
end

local function findButton(name)
	for _, control in ipairs(Registry.buttons) do
		if control.Name == name then
			return control
		end
	end
	return nil
end

local function findList(title)
	for _, control in ipairs(Registry.lists) do
		if control.Title == title then
			return control
		end
	end
	return nil
end

local function billboardCount()
	local count = 0
	for _, child in ipairs(CoreGui:GetChildren()) do
		if child.Name == "GlueSeaESP" then
			for _, gui in ipairs(child:GetChildren()) do
				if gui.ClassName == "BillboardGui" and gui.Adornee ~= nil then
					count += 1
				end
			end
		end
	end
	return count
end

-- 1. shell ---------------------------------------------------------------------
eq("tabs", #Registry.tabs, 5)
check("toggles created", #Registry.toggles >= 10, #Registry.toggles)
check("sliders created", #Registry.sliders >= 4, #Registry.sliders)
check("lists created", #Registry.lists >= 5, #Registry.lists)
eq("radars created", #Registry.radars, 1)
check("buttons created", #Registry.buttons >= 6, #Registry.buttons)
check("accordions created", #Registry.accordions >= 4, #Registry.accordions)

-- 2. ESP -----------------------------------------------------------------------
fireHeartbeat(4)
check("esp gui created", (function()
	for _, child in ipairs(CoreGui:GetChildren()) do
		if child.Name == "GlueSeaESP" then
			return true
		end
	end
	return false
end)())
check("esp billboards (enemy+monster+fruit+npc)", billboardCount() >= 4, billboardCount())

-- 3. radar ---------------------------------------------------------------------
check("radar markers", #Registry.radars[1].Markers >= 2, #Registry.radars[1].Markers)
eq("radar range label", Registry.radars[1].Range, "300m")

-- 4. cooldown list ----------------------------------------------------------------
local cooldownList = findList("Cooldowns")
check("cooldown list rows", cooldownList ~= nil and #cooldownList.Rows >= 2, cooldownList and #cooldownList.Rows)

-- 5. master toggle off clears esp --------------------------------------------------
local master = findToggle("Master ESP")
master:Set(false)
fireHeartbeat(2)
eq("master off clears billboards", billboardCount(), 0)
master:Set(true)
fireHeartbeat(2)
check("master on rebuilds billboards", billboardCount() >= 4, billboardCount())

-- 6. teleport (island) -------------------------------------------------------------
local islands = findList("Islands")
check("island list", islands ~= nil and #islands.Rows == 19, islands and #islands.Rows)
islands:ClickRow(1)
local islandPos = HumanoidRootPart.CFrame.Position
eq("island teleport x", islandPos.X, 5)
eq("island teleport y", islandPos.Y, 13)
eq("island teleport z", islandPos.Z, 200)

-- 7. teleport (map point) -----------------------------------------------------------
local points = findList("Map points")
check("map point list", points ~= nil and #points.Rows == 2, points and #points.Rows)
points:ClickRow(1)
local pointPos = HumanoidRootPart.CFrame.Position
eq("point teleport x", pointPos.X, 27)
eq("point teleport z", pointPos.Z, 161)

-- 8. fullbright ---------------------------------------------------------------------
local fullbright = findToggle("Fullbright")
fullbright:Set(true)
eq("fullbright on", Lighting.Brightness, 2)
fullbright:Set(false)
eq("fullbright off restores", Lighting.Brightness, 1)

-- 9. noclip -------------------------------------------------------------------------
local noclip = findToggle("Noclip")
noclip:Set(true)
fireHeartbeat(1)
eq("noclip active", HumanoidRootPart.CanCollide, false)
noclip:Set(false)
fireHeartbeat(1)
eq("noclip off restores", HumanoidRootPart.CanCollide, true)

-- 10. combat -------------------------------------------------------------------------
local attack = findToggle("Auto attack")
Player._attrs["CD_Yoru_Z"] = nil
Player._attrs["CD_Yoru_X"] = nil
table.clear(SendLog)
attack:Set(true)
fireHeartbeat(3)
local sent = SendLog[1]
check("sword cast sent", sent ~= nil and sent.channel == "SwordCast", sent and sent.channel)
check("sword cast payload fruit", sent ~= nil and sent.payload.Fruit == "Yoru", sent and sent.payload.Fruit)
check("sword cast payload skill", sent ~= nil and (sent.payload.Skill == "Z" or sent.payload.Skill == "X"), sent and sent.payload.Skill)
check("sword cast payload aim", sent ~= nil and sent.payload.MouseHit ~= nil)

-- 11. cooldown gate -------------------------------------------------------------------
local before = #SendLog
Player._attrs["CD_Yoru_Z"] = 1010
Player._attrs["CD_Yoru_X"] = 1010
fireHeartbeat(3)
eq("cooldown blocks casts", #SendLog, before)
Player._attrs["CD_Yoru_Z"] = nil
Player._attrs["CD_Yoru_X"] = nil
attack:Set(false)

-- 12. utility -------------------------------------------------------------------------
local refresh = findButton("Refresh servers")
refresh:Click()
local servers = findList("Servers")
check("server rows", servers ~= nil and #servers.Rows == 2, servers and #servers.Rows)
check("GetServers invoked", Invoked.GetServers == true)

local join = findButton("Join best server (1st)")
join:Click()
check("JoinServer invoked", Invoked.JoinServer ~= nil, Invoked.JoinServer)

-- 13. intel -----------------------------------------------------------------------------
local channels = findList("Channels (142)")
check("channel rows", channels ~= nil and #channels.Rows == 3, channels and #channels.Rows)
local feed = findList("Dump feed")
check("feed rows", feed ~= nil and #feed.Rows >= 1, feed and #feed.Rows)
eq("feed row text", feed.Rows[1].Left, "solara-dumper done")

-- 14. settings persistence ----------------------------------------------------------------
local masterToggle = findToggle("Player ESP")
masterToggle:Set(false)
check("config written", Wrote["gluesea/config.json"] ~= nil)
masterToggle:Set(true)

-- 15. unload ---------------------------------------------------------------------------------
local espGui
for _, child in ipairs(CoreGui:GetChildren()) do
	if child.Name == "GlueSeaESP" then
		espGui = child
	end
end
client.Unload()
check("window destroyed", client.Window.Destroyed == true)
check("esp gui destroyed", espGui == nil or espGui._destroyed == true)
fireHeartbeat(1)
eq("no esp after unload", billboardCount(), 0)
check("genv cleared", Genv.GlueSeaClient == nil)

print(string.format("__TEST_SUMMARY__ checks=%d failures=%d", passed + failed, failed))
if failed > 0 then
	error(string.format("main tests failed: %d", failed), 0)
end
