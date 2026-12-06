# gluesea-client — หมวด A (game client exploit)

Client สำหรับเกม PlaceId **120105249098353** ("Glue sea 4.9") รันในเกมผ่าน executor (Solara V3)
ด้วย `loadstring` — UI ใช้ Fusion 0.3 ตาม skill `roblox-fusion-linear-ui` (B1 sidebar + C1 cards + T1/S1/O1 + A4/F2)

## สถานะ

| เฟส | สถานะ |
|---|---|
| P0 โครง + UI shell | ✅ bootstrap / ui_lib / gamedata / main / config save |
| P1 Visuals | ✅ Player/Monster/Fruit/NPC/Boat ESP, radar, cooldowns, highlight · ⛔ ยังไม่ทำ: damage/DPS overlay, event timer, boss telegraph (ต้อง tap packet) |
| P2 World | ✅ Islands 19, MapPoints 105 (ค้นหา + หมวด), Fullbright, Noclip · ⛔ ยังไม่ทำ: waypoint arrow |
| P3 Combat | ✅ auto-cast Sword/Melee/Fruit ผ่าน `Networks:Send` + คูลดาวน์ `CD_*` |
| P4 Utility | ✅ Server list/hop, JobId join, Hide game UI, LowSpec, pity list · ⛔ ยังไม่ทำ: auto-spin/buy/claim, storage viewer |
| P5 Intel | ✅ Channel list (142), dump feed, replica viewer, FPS/ping · ⛔ ยังไม่ทำ: packet logger (upvalue tap) |
| P6 Tests | ✅ parse ทุกไฟล์ + gamedata 58 + main smoke 41 = 99 checks — ⏳ ยังไม่ทดสอบในเกม |

## ไฟล์

| ไฟล์ | หน้าที่ |
|---|---|
| `bootstrap.lua` | entry point: โหลด Fusion → datafeed → gamedata → ui_lib → main, single-instance guard |
| `gamedata.lua` | อ่าน config จริงจากเกม (`Config.Fruit/Sword/Melee/MapPoints/FruitSkillRange/WeaponTiers`), monster parser, cooldown, islands |
| `ui_lib.lua` | Fusion 0.3 UI library (shared จาก decayclient — design system เดียวกัน) |
| `main.lua` | ฟีเจอร์ทั้งหมด (Visuals/World/Combat/Utility/Intel) + `Unload()` |
| `datafeed.lua` | dump feed bus (decayfeed v1) |
| `fusion-0.3-bundle.lua` | Fusion 0.3 bundle |
| `tests/` | offline tests (luau CLI, ไม่ต้องเปิดเกม) |
| `docs/survey/` | survey 6 ไฟล์ (หลักฐานทุก path/channel) |
| `docs/capabilities.md` | สรุปทำอะไรได้/เสี่ยงแค่ไหน |

## Loadstring

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yangkai1545/gluesea-loadstring-client/main/bootstrap.lua"))()
```

- repo: **Yangkai1545/gluesea-loadstring-client** (public, branch `main`)
- ไฟล์ที่ bootstrap โหลดต่อ: `fusion-0.3-bundle.lua` → `datafeed.lua` → `gamedata.lua` → `ui_lib.lua` → `main.lua`
- เปิด/ปิด panel: **F2** · unload: `getgenv().GlueSeaClient.Unload()`

## ใช้งานแบบ dev

```lua
-- dev: อ่านไฟล์ local ตรง ๆ (ถ้า executor อ่าน path ได้)
getgenv().GLUESEA_DEV_DIR = "C:/decay/gluesea-client/"
loadstring(readfile("C:/decay/gluesea-client/bootstrap.lua"))()
```

- เปิด/ปิด panel: **F2**
- override base: `getgenv().GLUESEA_BASE = "https://raw.githubusercontent.com/<user>/<repo>/main/"`

## ฟีเจอร์ (ย่อ)

- **Visuals**: ESP ผู้เล่น (Level/Race/Bounty/Buso/HP/ผลไม้ถือ), มอนสเตอร์ (`[ Lv N ]` + HP + AISleep + ช่วงเลเวล), fruit spawn, NPC quest/world/map, เรือ (tag `BoatVehicle`), radar 300m, Highlight, ระยะเมตร = studs/3.5
- **World**: teleport 19 เกาะ + 105 map points (ค้นหา/หมวด), fullbright, noclip
- **Combat v2**: scheduler per-frame (no 0.2s tick), keys from SwordSkillInfo/MeleeSkillInfo/FruitSkillInfo (Keys), CD from CD_<entry>_<key> (absolute epoch + 0.15s tol), combo queue (length/delay), auto-face, M1 weave, gates SpeedCap/InFairZone/YukiFlying/boat, diagnostics gate/queue/last/err
- **Utility**: server list (`GetServers`) + join (`JoinServer`) + join by JobId, ซ่อน GUI เกม, LowSpec, pity/token list
- **Intel**: 142 channels + type, dump feed (rescan), replica viewer, FPS/ping

## ความเสี่ยง / ข้อจำกัด

- ฟีเจอร์ที่ส่ง packet (combat, server hop, spin/buy ถ้าเพิ่มภายหลัง) เป็น **client-side evidence** เท่านั้น — server validation ยังไม่ยืนยัน (ดู `docs/capabilities.md` 🟡)
- **ไม่ทำ**: BanUsers, AdminPanel, Cmdr execute, LockpickDone, SettingsUpdate probing, เขียน Replica
- `Networks.Connect` ของเกมเก็บ handler 1 ตัว/ชื่อ — client นี้ไม่ Connect ทับช่องเกม (อ่าน object/attribute ตรง ๆ แทน)

## Tests

```powershell
# parse ทุกไฟล์
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_parse_test.ps1

# gamedata: 58 checks (monster parser, cooldown, tool detection, config cache, map points, channels)
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_gamedata_test.ps1

# main smoke: 41 checks (สร้าง UI 5 แท็บ, ESP, radar, teleport, fullbright, noclip,
#   auto-cast + cooldown gate, server hop, channels/feed, config write, Unload)
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_main_test.ps1
```

ยังไม่ได้ทดสอบ: รันในเกมจริง (executor), server validation ของ auto-cast/server hop, UI บนจอจริง (offline test ไม่พิสูจน์ pixel)

## Studio test (MCP)

`powershell
# ต้องเปิด Studio + Assistant > Manage MCP Servers > Enable Studio as MCP server
python tools/build_studio_bundle.py        # dist/gluesea_studio_bundle.lua + .rbxmx
python tools/studio_run.py 8               # fixtures -> play -> bundle -> console + screenshot -> cleanup
`

ผลทดสอบ 2026-12-06 (place exp test 121134977378897): UI เรนเดอร์ครบ 5 แท็บ, auto-equip ทํางาน,
SwordCast Z + M1 Sword ถูกส่ง 5 ครั้ง, dummy โดนดาเมจ, screenshot ที่ dist/studio_gluesea_0.png

## ข้อมูลอ้างอิง

- `docs/data-report.md` — ข้อมูลเกมจากดัมป์ (explorer run 20261206_191506 + solara 20261206_191439)
- `docs/survey/` — survey 6 ไฟล์ (600+ citations)
- `docs/capabilities.md` — capability map + risk legend
- `docs/plan.md` — แผน P0–P6 + decision log
