# -*- coding: utf-8 -*-
"""Tiny Roblox Studio MCP client (stdio JSON-RPC).

Usage:
    python tools/studio_mcp.py state
    python tools/studio_mcp.py console
    python tools/studio_mcp.py tools
    python tools/studio_mcp.py schema execute_luau
    python tools/studio_mcp.py call execute_luau payload.json
"""
import json
import os
import subprocess
import sys

BAT = os.path.join(os.environ["LOCALAPPDATA"], "Roblox", "mcp.bat")


class Studio:
    def __init__(self):
        self.proc = subprocess.Popen(
            ["cmd.exe", "/c", BAT],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        self.next_id = 1
        self.request("initialize", {
            "protocolVersion": "2024-11-05",
            "capabilities": {},
            "clientInfo": {"name": "gluesea", "version": "0.1"},
        }, notify=False)
        self.notify("notifications/initialized", {})

    def _send(self, payload):
        self.proc.stdin.write((json.dumps(payload) + "\n").encode("utf-8"))
        self.proc.stdin.flush()

    def notify(self, method, params):
        self._send({"jsonrpc": "2.0", "method": method, "params": params})

    def request(self, method, params, notify=True):
        rid = self.next_id
        self.next_id += 1
        self._send({"jsonrpc": "2.0", "id": rid, "method": method, "params": params})
        if not notify:
            return None
        for _ in range(600):
            line = self.proc.stdout.readline()
            if not line:
                return None
            try:
                msg = json.loads(line.decode("utf-8", "replace"))
            except Exception:
                continue
            if msg.get("id") == rid:
                if "error" in msg:
                    return {"error": msg["error"]}
                return msg.get("result")
        return None

    def call(self, name, arguments):
        return self.request("tools/call", {"name": name, "arguments": arguments})

    def close(self):
        try:
            self.proc.kill()
        except Exception:
            pass


def content_text(result):
    if not result:
        return ""
    parts = []
    for item in result.get("content", []) or []:
        if item.get("type") == "text":
            parts.append(item.get("text", ""))
        elif item.get("type") == "image":
            parts.append("[image %s bytes]" % len(item.get("data", "")))
    return "\n".join(parts)


def main(argv):
    studio = Studio()
    try:
        if len(argv) < 2:
            print(__doc__)
            return 2
        cmd = argv[1]
        if cmd == "wait":
            import time
            deadline = time.time() + float(argv[2] if len(argv) > 2 else 30)
            while time.time() < deadline:
                result = studio.call("list_roblox_studios", {})
                text = content_text(result).strip()
                print("poll:", text.replace(chr(10), " ")[:200])
                try:
                    data = json.loads(text)
                    if data.get("studios"):
                        print("CONNECTED")
                        break
                except Exception:
                    pass
                time.sleep(2)
        elif cmd == "state":
            print(content_text(studio.call("get_studio_state", {})))
        elif cmd == "console":
            print(content_text(studio.call("get_console_output", {})))
        elif cmd == "tools":
            result = studio.request("tools/list", {})
            for tool in (result or {}).get("tools", []):
                print(tool.get("name"))
        elif cmd == "schema":
            name = argv[2]
            result = studio.request("tools/list", {})
            for tool in (result or {}).get("tools", []):
                if tool.get("name") == name:
                    print(json.dumps(tool.get("inputSchema"), indent=2, ensure_ascii=False))
                    break
        elif cmd == "call":
            name = argv[2]
            if len(argv) > 3 and argv[3] != "{}":
                with open(argv[3], encoding="utf-8-sig") as fh:
                    arguments = json.load(fh)
            else:
                arguments = {}
            result = studio.call(name, arguments)
            if result and result.get("isError"):
                print("ERROR")
            print(content_text(result))
        else:
            print("unknown command")
            return 2
        return 0
    finally:
        studio.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
