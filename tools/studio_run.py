# -*- coding: utf-8 -*-
"""End-to-end Studio playtest of the gluesea bundle against mocked game pieces.

    python tools/studio_run.py [seconds]

Creates fixtures in the OPEN place (TestSword tool, mock Networks, SkillInfo,
dummy monster), starts play, runs dist/gluesea_studio_bundle.lua in the Client
datamodel, arms auto-attack, captures console + screenshot, then stops play and
removes every fixture it created.
"""
import base64
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio_mcp import Studio, content_text  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIST = os.path.join(ROOT, "dist")
TAG = "GS_"

FIXTURE_CODE = r'''
local rs = game:GetService("ReplicatedStorage")
local sp = game:GetService("StarterPack")
local ws = game:GetService("Workspace")

local function clean()
	for _, parent in ipairs({ rs, sp, ws }) do
		for _, child in ipairs(parent:GetChildren()) do
			if string.sub(child.Name, 1, 3) == "GS_" or child:GetAttribute("GS_Fixture") == true then
				child:Destroy()
			end
		end
	end
end
clean()

-- mock Networks ---------------------------------------------------------------
local networks = Instance.new("ModuleScript")
networks.Name = "Networks"
networks:SetAttribute("GS_Fixture", true)
networks.Source = [==[
local state = { sends = {} }
_G.GS_SENDS = state.sends
local Networks = {}
function Networks.Send(channel, payload)
	table.insert(state.sends, { channel = channel, payload = payload })
	print("[mock] send " .. tostring(channel) .. " " .. tostring(type(payload) == "table" and (payload.Skill or payload) or payload))
	local map = workspace:FindFirstChild("Map")
	local monsters = map and map:FindFirstChild("Monsters")
	local dummy = monsters and monsters:FindFirstChild("GS_Dummy [ Lv 1 ]")
	local hum = dummy and dummy:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and string.find(tostring(channel), "Cast") then
		hum.Health = math.max(0, hum.Health - 25)
	end
end
function Networks.IsOnBoat() return false end
return Networks
]==]
networks.Parent = rs

-- skill info -----------------------------------------------------------------
local info = Instance.new("Folder")
info.Name = "SwordSkillInfo"
info:SetAttribute("GS_Fixture", true)
info.Parent = rs
local entry = Instance.new("Configuration")
entry.Name = "TestSword"
entry.Parent = info
entry:SetAttribute("Keys", "ZX")
entry:SetAttribute("Name_Z", "Test Slash")
entry:SetAttribute("Name_X", "Test Wave")
entry:SetAttribute("CD_Z", 1)
entry:SetAttribute("CD_X", 2)
entry:SetAttribute("Dmg_Z", 50)
entry:SetAttribute("Dmg_X", 80)

-- tool -----------------------------------------------------------------------
local tool = Instance.new("Tool")
tool.Name = "GS_TestSword"
tool:SetAttribute("IsSword", true)
local handle = Instance.new("Part")
handle.Name = "Handle"
handle.Size = Vector3.new(1, 1, 4)
handle.Parent = tool
tool.Parent = sp

-- dummy monster --------------------------------------------------------------
local map = Instance.new("Folder")
map.Name = "Map"
map:SetAttribute("GS_Fixture", true)
map.Parent = ws
local monsters = Instance.new("Folder")
monsters.Name = "Monsters"
monsters.Parent = map
local dummy = Instance.new("Model")
dummy.Name = "GS_Dummy [ Lv 1 ]"
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Size = Vector3.new(2, 2, 1)
root.Anchored = true
root.CFrame = CFrame.new(0, 3, 15)
root.Parent = dummy
local hum = Instance.new("Humanoid")
hum.Health = 10000
hum.MaxHealth = 10000
hum.Parent = dummy
dummy.PrimaryPart = root
dummy.Parent = monsters

return "fixtures ready: " .. tostring(#ws:GetChildren()) .. " workspace children"
'''

CLEAN_CODE = r'''
local rs = game:GetService("ReplicatedStorage")
local sp = game:GetService("StarterPack")
local ws = game:GetService("Workspace")
local removed = 0
for _, parent in ipairs({ rs, sp, ws }) do
	for _, child in ipairs(parent:GetChildren()) do
		if string.sub(child.Name, 1, 3) == "GS_" or child:GetAttribute("GS_Fixture") == true then
			child:Destroy()
			removed += 1
		end
	end
end
_G.GS_SENDS = nil
_G.GS_CLIENT = nil
return "cleaned " .. removed .. " fixtures"
'''

ARM_CODE = r'''
local client = _G.GlueSeaClient
if not client then
	return "client missing"
end
local options = client.Options
options.autoAttack = true
options.attackRange = 80
options.comboLength = 2
options.comboDelayMs = 90
options.useM1 = true
options.autoEquip = true
local map = workspace:FindFirstChild("Map")
local dummy = map and map:FindFirstChild("Monsters") and map.Monsters:FindFirstChild("GS_Dummy [ Lv 1 ]")
local hum = dummy and dummy:FindFirstChildOfClass("Humanoid")
local character = game:GetService("Players").LocalPlayer.Character
local backpack = game:GetService("Players").LocalPlayer:FindFirstChild("Backpack")
local function names(container)
  local out = {}
  if container then for _, c in ipairs(container:GetChildren()) do if c:IsA("Tool") then out[#out+1] = c.Name .. (c:GetAttribute("IsSword") and "(sword)" or "") end end end
  return #out > 0 and table.concat(out, ",") or "-"
end
return string.format("armed auto=%s char=%s bag=%s hand=%s", tostring(options.autoAttack), tostring(character ~= nil), names(backpack), names(character))
'''

STATUS_CODE = r'''
local sends = _G.GS_SENDS or {}
local map = workspace:FindFirstChild("Map")
local dummy = map and map:FindFirstChild("Monsters") and map.Monsters:FindFirstChild("GS_Dummy [ Lv 1 ]")
local hum = dummy and dummy:FindFirstChildOfClass("Humanoid")
local client = _G.GlueSeaClient
local options = client and client.Options or {}
local names = {}
for i = 1, math.min(#sends, 8) do
	names[#names + 1] = tostring(sends[i].channel)
end
local d = client and client.State and client.State.combat or {}
return string.format("sends=%d [%s] hp=%s auto=%s | tool=%s kind=%s gate=%s target=%s ready=%s last=%s err=%s hit=%s", #sends, table.concat(names, ","), tostring(hum and hum.Health), tostring(options.autoAttack), tostring(d.tool), tostring(d.kind), tostring(d.gate), tostring(d.target), tostring(d.ready), tostring(d.last), tostring(d.err), tostring(d.hit))
'''


def wait_studio(studio, seconds=40):
    deadline = time.time() + seconds
    while time.time() < deadline:
        text = content_text(studio.call("list_roblox_studios", {})).strip()
        try:
            data = json.loads(text)
        except Exception:
            data = {}
        studios = data.get("studios") or []
        if studios:
            return studios[0]
        time.sleep(1.5)
    return None


def call(studio, sid, name, args):
    arguments = dict(args)
    arguments.setdefault("studio_id", sid)
    result = studio.call(name, arguments)
    return result, content_text(result)


def save_images(result, prefix):
    saved = []
    for index, item in enumerate((result or {}).get("content", []) or []):
        if item.get("type") == "image" and item.get("data"):
            path = os.path.join(DIST, "%s_%d.png" % (prefix, index))
            with open(path, "wb") as fh:
                fh.write(base64.b64decode(item["data"]))
            saved.append(path)
    return saved


def main(argv):
    seconds = float(argv[1]) if len(argv) > 1 else 7.0
    os.makedirs(DIST, exist_ok=True)
    studio = Studio()
    try:
        info = wait_studio(studio)
        if not info:
            print("NO STUDIO CONNECTED")
            return 1
        sid = info.get("id", "")
        print("STUDIO:", info.get("name"), "place", info.get("placeId"))

        _, text = call(studio, sid, "execute_luau", {"code": FIXTURE_CODE, "datamodel_type": "Edit"})
        print("FIXTURES:", text[:800])
        if "error" in text.lower() and "ready" not in text:
            call(studio, sid, "execute_luau", {"code": CLEAN_CODE, "datamodel_type": "Edit"})
            return 1

        _, text = call(studio, sid, "start_stop_play", {"is_start": True})
        print("PLAY:", text)

        ready = False
        deadline = time.time() + 60
        while time.time() < deadline:
            state_text = content_text(studio.call("get_studio_state", {"studio_id": sid}))
            if "Client" in state_text:
                ready = True
                break
            time.sleep(1.5)
        print("CLIENT READY:", ready)
        if not ready:
            call(studio, sid, "start_stop_play", {"is_start": False})
            call(studio, sid, "execute_luau", {"code": CLEAN_CODE, "datamodel_type": "Edit"})
            return 1

        with open(os.path.join(DIST, "gluesea_studio_bundle.lua"), encoding="utf-8") as fh:
            code = fh.read()
        print("bundle bytes:", len(code))
        result, text = call(studio, sid, "execute_luau", {"code": code, "datamodel_type": "Client"})
        print("EXEC:", text[:1200])
        time.sleep(2.5)

        _, text = call(studio, sid, "execute_luau", {"code": ARM_CODE, "datamodel_type": "Client"})
        print("ARM:", text[:400])

        # move dummy near the player (server side, after spawn)
        server_code = """local player = game:GetService('Players'):GetPlayers()[1]
local map = workspace:FindFirstChild('Map')
local dummy = map and map:FindFirstChild('Monsters') and map.Monsters:FindFirstChild('GS_Dummy [ Lv 1 ]')
if player and dummy and player.Character then
  local hrp = player.Character:FindFirstChild('HumanoidRootPart')
  local root = dummy.PrimaryPart
  if hrp and root then root.CFrame = hrp.CFrame * CFrame.new(0, 0, -14) end
  return 'dummy moved'
end
return 'no player'
"""
        _, text = call(studio, sid, "execute_luau", {"code": server_code, "datamodel_type": "Server"})
        print("PLACE DUMMY:", text[:300])

        time.sleep(seconds)

        _, status = call(studio, sid, "execute_luau", {"code": STATUS_CODE, "datamodel_type": "Client"})
        print("STATUS:", status[:600])

        _, console = call(studio, sid, "get_console_output", {})
        print("CONSOLE (tail):\n" + console[-5000:])

        result, _ = call(studio, sid, "screen_capture", {"capture_id": "GlueseaTest"})
        print("CAPTURES:", save_images(result, "studio_gluesea"))

        _, text = call(studio, sid, "start_stop_play", {"is_start": False})
        print("STOP:", text)
        time.sleep(1)
        _, text = call(studio, sid, "execute_luau", {"code": CLEAN_CODE, "datamodel_type": "Edit"})
        print("CLEANUP:", text[:300])
        return 0
    finally:
        studio.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
