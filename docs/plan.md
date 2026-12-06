# แผนงาน gluesea-client (plan-keeper)

- **Job:** สร้าง client ใหม่สำหรับเกม PlaceId `120105249098353` ("Glue sea 4.9")
- **สถานะ:** P0–P6 เขียนครบแล้ว (2026-12-06) — parse OK + gamedata 58 checks; รอทดสอบในเกมจริง
- **ข้อมูลอ้างอิง:** `docs/data-report.md` (จาก explorer run 20261206_191506 + remotespy scan + solara run 20261206_191439)

## 1. ขอบเขต (scope contract)

**ทำ (in)**
- client เดี่ยว รันผ่าน executor (Solara V3) ด้วย `loadstring` → GitHub Raw เหมือน `decayclient`
- UI ตาม skill `roblox-fusion-linear-ui` (B1 sidebar + C1 cards + T1/S1/O1 + A4 slide & glide + F2 + toasts)
- module ที่แยกไฟล์: `bootstrap.lua`, `ui_lib.lua`, `main.lua`, `datafeed.lua`, `gamedata.lua` (เฉพาะเกมนี้), `fusion-0.3-bundle.lua`

**ไม่ทำ (out)**
- ไม่แตะ/ไม่ import path ของเกม Decay (คนละเกม)
- ไม่ reverse binary protocol ของ RemoteAsync (ใช้ `Networks:Send` ของเกมเอง)
- ไม่ทำระบบที่ต้อง bypass anti-cheat ระดับ server (เช่น spawn item, เงิน, level)
- ไม่ push GitHub จนกว่าผู้ใช้จะสั่ง (hard stop)

**หยุดที่:** client ใช้งานได้ครบตาม phase 1–5 + ผ่าน parse/mock test + ผู้ใช้ทดสอบในเกมผ่าน

## 2. ตัวเลือกที่ตัดสินเอง (agent decision)

| เรื่อง | เลือก | ทางที่ไม่เอา + เหตุผล |
|---|---|---|
| โครง client | แยก repo ใหม่ `gluesea-client` | ไม่ fork `decayclient` เพราะ path/object คนละเกม จะปนกัน |
| UI base | copy `decayclient/ui_lib.lua` + `fusion-0.3-bundle.lua` มาเป็นฐาน แล้วปรับตามเกม | เขียนใหม่หมด = เสี่ยงหลุด design system ที่ผ่าน self-audit แล้ว |
| การโจมตี | `require(ReplicatedStorage.Networks):Send("SwordCast"/"MeleeCast"/"FruitCast", {Fruit, Skill, MouseHit})` | reverse buffer/XOR เอง = งานใหญ่ เสี่ยงพังเมื่อเกมอัปเดต |
| data layer | `gamedata.lua` อ่าน `ReplicatedStorage.Config.*` (Sword/Melee/Fruit/MapPoints) เป็นหลัก | hardcode = ผิดเมื่อเกมอัปเดต |
| ESP | อ่านจาก Workspace/Players ตรง ๆ (ตามตาราง §2 data-report) | Replica store ใช้เฉพาะตอนต้องอ่านเงิน/ผลไม้ = เฟสหลัง |

## 3. เฟสงาน (ปรับจากผล survey 2026-12-06 — ดู `docs/capabilities.md`)

| # | เฟส | สิ่งที่ส่งมอบ | หลักฐานว่าทำได้ | เกณฑ์ผ่าน |
|---|---|---|---|---|
| P0 | โครง + UI shell | bootstrap / ui_lib / config+save / keybind / guard / `Networks` loader (pcall) / `Unload()` | API ยืนยันแล้ว (`core-net.md`) | เปิดในเกมได้, persist config |
| P1 | Visuals 🟢 | Player ESP (Lv/Rebirth/Race/Bounty/HP/Buso + ผลไม้ใน Backpack), Monster ESP (HP/Lv/AISleep/boss), Fruit radar, NPC/quest marker, event timer, cooldown HUD (`CD_*`), damage/DPS (`MonsterFx`), boss telegraph | `player-state.md`, `world-surfaces.md`, `player-scripts.md` | toggle ครบ, 198 มอน + 13 ผู้เล่นไม่แลค |
| P2 | World | Teleport 105 MapPoints + 19 islands (+ อ่าน CFrame สดถ้าเกาะเลื่อน), waypoint arrow, safe-zone overlay, fullbright, noclip | `config-skills.md` §MapPoints, `core-net.md` ArrowModule | ไปจุดได้จริง, waypoint รอด respawn |
| P3 | Combat 🟡 | Auto-cast Sword/Melee/Fruit ผ่าน `Networks:Send` + คูลดาวน์จาก `CD_*`+`GetServerTimeNow`, target closest/lowest HP/FOV, กันตอนอยู่บนเรือ/`SpeedCap=0`, skill range visualizer | `SwordController.luau:104`, `FruitController.luau:108`, `SkillAimClient.luau:116` | ตีติดในเกมจริง (unverified server), ไม่ชน 100 batch/s |
| P4 | Utility + Economy 🟡 | Server browser/hop, storage/inventory viewer, pity tracker, auto-spin/auto-buy/auto-claim (มี switch + จำกัด rate), UI hide, performance mode | `gui-screens.md`, `0663_ServerListClient.luau:653` | แต่ละตัวเปิด/ปิดได้, ไม่ทำ 🔴 |
| P5 | Intel | Channel browser (142 ช่อง + type), packet logger (upvalue tap — ถ้าไม่ได้ให้ degrade เป็น log ขาออก), Replica viewer (`PlayerData`), dump feed card | `core-net.md` | แสดงข้อมูลจริง, ไม่ฆ่า handler เกม |
| P6 | เกลา | parse test (luau CLI), mock harness, README, self-audit skill UI | — | ทุกเช็กเขียว + รายงานสิ่งที่ยังไม่ทดสอบ |

**ไม่ทำ (ล็อกไว้):** `BanUsers`, `AdminPanel`, Cmdr execute, `LockpickDone`, `SettingsUpdate` probing, เขียน Replica, bypass spin gamepass

## 4. ความเสี่ยง

1. server validate ตำแหน่ง/คูลดาวน์ → auto-attack อาจไม่ติดทุกสกิล (ทดสอบในเกมเป็นตัวตัดสิน)
2. เกมอัปเดต → channel/attribute เปลี่ยน ต้องดัมป์ใหม่ (ดัมป์เก่าเกิน 7 วัน = เก่า)
3. ชื่อ/PlaceId ยังไม่ยืนยัน 100% (`gameName = "Ugc"` ใน meta)
4. ห้ามใช้ VFX hook ถ้าเสี่ยงทำให้เกมพัง (PerformanceMode ของเกมมีอยู่แล้ว — ใช้ควบคู่)

## 5. Decision log

| วันที่ | เรื่อง | ตัดสินใจ | เหตุผล |
|---|---|---|---|
| 2026-12-06 | สำรวจ capability ทั้งหมดก่อนเขียน client | ใช้ swarm 5 agents แบบ read-only แบ่งพื้นที่ disjoint เขียนรายงานคนละไฟล์ใน `docs/survey/` (board: `.swarm/gluesea-survey/tasks.json`) | ผู้ใช้สั่งให้ใช้ swarm + ไปดูทุกที่; แบ่งตามโฟลเดอร์/ชุดข้อมูล ไม่มีไฟล์ทับกัน, งานตรวจได้ด้วย script (sections + line counts) |
| 2026-12-06 | ไม่ทำ P0 ทันที | รอผล survey ครบแล้ว merge เป็น capability catalog → อัปเดตแผน P1–P5 ตามของจริง | กันสร้างฟีเจอร์ที่ server ไม่รับ (เช่น spin/buy ที่ต้องผ่าน prompt) |
| 2026-12-06 | หลัง survey | ทำ P1–P5 เฉพาะ 🟢/🟡; ล็อก 🔴 (BanUsers, AdminPanel, Cmdr, LockpickDone, SettingsUpdate probe) | หลักฐานชี้ว่าเป็น admin surface / client-guessed result — เสี่ยงแบนและไม่ใช่ฟีเจอร์ client |
| 2026-12-06 | Fiber/Handler hook | ใช้ `debug.getupvalue` tap ก่อน; ถ้า executor ไม่ให้ ให้ degrade เป็น packet logger ขาออก + ไม่ Connect ทับช่องเกม | `Connect` เก็บ handler 1 ตัว/ชื่อ → ทับ = ฆ่า UI เกม (`0434_RemoteAsync.luau:1222`) |

| 2026-12-06 | "ลุยยาว" | เขียน P0–P6 จบใน session เดียว: reuse ui_lib/usion/datafeed จาก decayclient, gamedata อ่าน Config จริงตอนรัน, combat ใช้ Networks:Send + CD_* | ทุก path มีหลักฐานใน survey; ไม่แตะ 🔴 list; เทสต์ offline ผ่าน |
| 2026-12-06 | ไม่ทำ packet tap (debug.getupvalue) ใน v1 | Intel ใช้ channel list + feed + replica แทน (read-only, ไม่เสี่ยงฆ่า handler เกม) | Networks.Connect เก็บ handler 1 ตัว/ชื่อ — tap ต้องทดสอบสดก่อน |
| 2026-12-06 | icon mapping | ใช้เฉพาะ icon ที่มีใน ui_lib (Eye/Map/Crosshair/Settings/Activity) | ICONS ไม่มี Globe/Swords/Wrench/Radar |
| 2026-12-06 | combat v2 | ใช้ผล research 4 ไฟล์ (cast paths / timing / protocol / prior art): เปลี่ยน scheduler เป็น event/frame-based, คีย์จาก SkillInfo, CD absolute epoch + tol 0.15, buffer + combo queue, auto-face, M1 weave | หลักฐาน: c01-c04 ใน docs/research/combat/; ตัวเก่าติ๊ก 0.2s + gate ปัดตกเงียบ (InFairZone/SpeedCap) |
