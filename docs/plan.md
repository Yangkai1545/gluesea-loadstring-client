# แผนงาน gluesea-client (plan-keeper)

- **Job:** สร้าง client ใหม่สำหรับเกม PlaceId `120105249098353` ("Glue sea 4.9")
- **สถานะ:** รอผู้ใช้สั่ง "ลุย" (ยังไม่เริ่มเขียนโค้ด)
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

## 3. เฟสงาน

| # | เฟส | สิ่งที่ส่งมอบ | เกณฑ์ผ่าน |
|---|---|---|---|
| P0 | โครง + UI shell | bootstrap / ui_lib / config+save / keybind / guard getgenv() / Unload() / `Networks` loader (pcall) | เปิดในเกมได้ ไม่ error, เปิด-ปิด UI ได้, persist config |
| P1 | Visuals | Player ESP (Level attr, Bounty, HP, ระยะ m, ผลไม้ถือ, highlight, tracer), Monster ESP (`[ Lv N ]`, HP, AISleep), Fruit ESP (`Map.SpawnedFruits` + notify spawn), NPC/Boat/Quest marker | toggle ได้ทุกตัว, ไม่แลคที่ 198 มอน + 13 ผู้เล่น |
| P2 | World | Teleport ไป `Config.MapPoints` + `SpawnPoint`/island, Waypoints (save/load), Fullbright, Noclip | ไปจุดได้จริง, waypoint ยังอยู่หลัง respawn |
| P3 | Combat | Auto-attack (Sword/Melee/Fruit) เลือกเป้า closest/lowest HP, ยิงตามคูลดาวน์จาก `Config.*`, aim ผ่าน MouseHit, กันตอนอยู่บนเรือ/SpeedCap=0 | ตีมอนติด, ไม่โดน rate limit (100/s), หยุดเมื่อปิด |
| P4 | Utility | Server hop (`Remotes/ServerListRemotes/GetServers`+`JoinServer`), VFX off (Eclipse/WindShake), FPS cap, no-shake | hop ได้, เฟรมเพิ่มขึ้นวัดได้ |
| P5 | Intel | Dump feed card (decayfeed v1), channel/remote browser (จาก NetworksTemplate), stats อ่าน Replica | แสดงข้อมูลจริง, กด rescan แล้วเห็น record ใหม่ |
| P6 | เกลา | parse test (luau CLI), mock harness (แบบ `decayclient/tests`), README, self-audit skill UI | ทุกチェックเขียว + รายงานสิ่งที่ยังไม่ทดสอบ |

## 4. ความเสี่ยง

1. server validate ตำแหน่ง/คูลดาวน์ → auto-attack อาจไม่ติดทุกสกิล (ทดสอบในเกมเป็นตัวตัดสิน)
2. เกมอัปเดต → channel/attribute เปลี่ยน ต้องดัมป์ใหม่ (ดัมป์เก่าเกิน 7 วัน = เก่า)
3. ชื่อ/PlaceId ยังไม่ยืนยัน 100% (`gameName = "Ugc"` ใน meta)
4. ห้ามใช้ VFX hook ถ้าเสี่ยงทำให้เกมพัง (PerformanceMode ของเกมมีอยู่แล้ว — ใช้ควบคู่)
