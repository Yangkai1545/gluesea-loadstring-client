# gluesea-client — หมวด A (game client exploit)

client สำหรับเกม **"Glue sea 4.9"** (ชื่อ/เวอร์ชันเกมยืนยันจากดัมป์ `GAME.md` + PlaceId)
งานแบบเดียวกับ `decayclient/`: รัน **ในเกม** ผ่าน executor (Solara V3 + loadstring) — ไม่ใช่ tool บน PC

## สถานะ: ⏸ รอข้อมูลดัมป์ (ยังไม่มีข้อมูลเกม)

ยังไม่เขียนโค้ด เพราะตาม `AGENTS.md` §3.1.1 ห้ามเดา path / remote / ชื่อ object
ทุกอย่างใน client ต้องมาจากดัมป์จริงของเกมนี้ — checklist อยู่ใน [`docs/data-required.md`](docs/data-required.md)

## โครงสร้าง

```
gluesea-client/
  README.md               -- ไฟล์นี้
  docs/
    data-required.md      -- ต้องดัมป์อะไร ใช้เครื่องมือไหน ลงที่ไหน
  data/                   -- dataset ของเกมนี้ (gitignore; ยังว่าง)
```

## เป้าหมายเมื่อได้ข้อมูล

1. อ่าน `GAME.md` → ยืนยัน PlaceId = place ที่จะทำ
2. อ่าน `INDEX.md` / `tree/` / `ATTRIBUTES.md` / `VALUES.md` → รู้โครงสร้างจริง
3. อ่าน `REMOTES.md` + `scripts/` → รู้ remote และสคริปต์ client
4. วางแผน (plan-keeper) แล้วค่อยสร้าง `bootstrap.lua` / UI ตาม skill `roblox-fusion-linear-ui`

## ของที่ใช้ร่วมจาก workspace

| ของ | ใช้ทำอะไร |
|---|---|
| `explorer-dump/` | ดัมป์ explorer ทั้งเกม (structure + attribute + value + prop) |
| `solara-dumper/` | ดัมป์ scripts (decompile) + tree |
| `remotespy/` | live spy remote + สคริปต์ที่ยิง remote |
| `explorer-dump/tools/build_dataset.py` | run dir → `INDEX.md` / `ATTRIBUTES.md` / `VALUES.md` |
| `decayfeed` v1 | แจ้ง client ว่ามีดัมป์ใหม่ (`source=explorer-dump` / `solara-dumper` / `remotespy`) |
