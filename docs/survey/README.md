# Survey index — gluesea-client (2026-12-06)

รายงาน 6 ไฟล์จาก swarm 5 agents (read-only) บนดัมป์ PlaceId `120105249098353`
board: `.swarm/gluesea-survey/tasks.json` · ตรวจด้วย `.swarm/gluesea-survey/verify.py` (ALL PASS)

| ไฟล์ | ครอบอะไร | บรรทัด | citations |
|---|---|---|---|
| [`core-net.md`](core-net.md) | Networks / RemoteAsync / ReplicaClient / Combat / BoatNav / UiHide — 142 channels, rate limit, payload | 265 | 84 |
| [`config-skills.md`](config-skills.md) | Config 22 modules, 18 fruits / 62 skills, 14 swords / 29 skills, 7 melee / 18 skills, 105 map points, WeaponTiers, gacha EV | 312 | 183 |
| [`player-scripts.md`](player-scripts.md) | PlayerScripts 98/98 ไฟล์ — การยิงสกิล, เรือ, ว่าย, fruit radar, quest, HUD, attributes ที่ใช้ | 233 | 188 |
| [`gui-screens.md`](gui-screens.md) | StarterGui 37/37 จอ — shop/spin/trade/storage/serverlist/settings flows | 144 | 107 |
| [`world-surfaces.md`](world-surfaces.md) | 198 monsters / 45 species, islands, spawns, fruits, NPC, boats, safe zones, tags, values | 277 | 126 |
| [`player-state.md`](player-state.md) | Player attrs (Level/Rebirth/Race/Bounty/THB…), character attrs, Backpack, Replica store, Cmdr, server hop | 260 | 108 |

**สรุปสำหรับอ่านเร็ว:** [`../capabilities.md`](../capabilities.md) — ฟีเจอร์ × ทำได้จริงไหม × ระดับความเสี่ยง (🟢/🟡/🔴)

> ข้อควรระวัง: ทั้งหมดเป็นหลักฐานฝั่ง client เท่านั้น — "ส่งได้" ไม่เท่ากับ "server รับ"
> ข้อที่เป็น 🟡 ต้องทดสอบในเกมจริงก่อนถือเป็นฟีเจอร์ที่ใช้ได้
