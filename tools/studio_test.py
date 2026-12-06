# -*- coding: utf-8 -*-
"""Orchestrate a Studio test through the official Studio MCP bridge.

    python tools/studio_test.py inspect
    python tools/studio_test.py echo
    python tools/studio_test.py playtest [seconds]
    python tools/studio_test.py stop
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


def save_images(result, prefix):
    saved = []
    for index, item in enumerate((result or {}).get("content", []) or []):
        if item.get("type") == "image" and item.get("data"):
            path = os.path.join(DIST, "%s_%d.png" % (prefix, index))
            with open(path, "wb") as fh:
                fh.write(base64.b64decode(item["data"]))
            saved.append(path)
    return saved


def call(studio, sid, name, args):
    args = dict(args)
    args.setdefault("studio_id", sid)
    result = studio.call(name, args)
    text = content_text(result)
    return result, text


def main(argv):
    mode = argv[1] if len(argv) > 1 else "inspect"
    os.makedirs(DIST, exist_ok=True)
    studio = Studio()
    try:
        info = wait_studio(studio)
        if not info:
            print("NO STUDIO CONNECTED")
            return 1
        sid = info.get("id", "")
        print("STUDIO:", json.dumps(info, ensure_ascii=False)[:300])

        if mode == "inspect":
            code = (
                "local lines = {}\n"
                "table.insert(lines, 'place=' .. tostring(game.PlaceId) .. ' name=' .. tostring(game.Name))\n"
                "local rs = game:GetService('ReplicatedStorage')\n"
                "local names = {}\n"
                "for _, c in ipairs(rs:GetChildren()) do names[#names+1] = c.Name .. ':' .. c.ClassName end\n"
                "table.sort(names)\n"
                "table.insert(lines, 'RS=' .. table.concat(names, ', '))\n"
                "local map = workspace:FindFirstChild('Map')\n"
                "table.insert(lines, 'Map=' .. tostring(map ~= nil))\n"
                "if map then\n"
                "  for _, f in ipairs(map:GetChildren()) do table.insert(lines, '  Map/' .. f.Name .. ' (' .. f.ClassName .. ') n=' .. #f:GetChildren()) end\n"
                "end\n"
                "table.insert(lines, 'WorkspaceN=' .. #workspace:GetChildren())\n"
                "return table.concat(lines, '\\n')"
            )
            _, text = call(studio, sid, "execute_luau", {"code": code, "datamodel_type": "Edit"})
            print(text)
            return 0

        if mode == "echo":
            _, text = call(studio, sid, "execute_luau", {
                "code": "return 'echo ' .. tostring(game.PlaceId) .. ' mode=' .. tostring(game:GetService('RunService'):IsClient())",
                "datamodel_type": "Edit",
            })
            print(text)
            return 0

        if mode == "stop":
            _, text = call(studio, sid, "start_stop_play", {"is_start": False})
            print("STOP:", text)
            return 0

        if mode == "playtest":
            seconds = float(argv[2]) if len(argv) > 2 else 8.0
            _, text = call(studio, sid, "start_stop_play", {"is_start": True})
            print("PLAY:", text)
            # wait for Client datamodel
            client_ready = False
            deadline = time.time() + 45
            while time.time() < deadline:
                state_text = content_text(studio.call("get_studio_state", {"studio_id": sid}))
                if "Client" in state_text:
                    client_ready = True
                    break
                time.sleep(1.5)
            print("CLIENT DATAMODEL:", client_ready)
            if not client_ready:
                _, text = call(studio, sid, "start_stop_play", {"is_start": False})
                print("STOP:", text)
                return 1
            bundle_path = os.path.join(DIST, "gluesea_studio_bundle.lua")
            with open(bundle_path, encoding="utf-8") as fh:
                code = fh.read()
            print("bundle bytes:", len(code))
            result, text = call(studio, sid, "execute_luau", {
                "code": code,
                "datamodel_type": "Client",
            })
            print("EXEC:", text[:1500])
            time.sleep(seconds)
            _, console = call(studio, sid, "get_console_output", {})
            print("CONSOLE:\n" + console[-6000:])
            result, _ = call(studio, sid, "screen_capture", {"capture_id": "GlueseaTest"})
            print("CAPTURES:", save_images(result, "studio_gluesea"))
            _, text = call(studio, sid, "start_stop_play", {"is_start": False})
            print("STOP:", text)
            return 0

        print("unknown mode")
        return 2
    finally:
        studio.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
