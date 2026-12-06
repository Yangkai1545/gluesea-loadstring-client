# ข้อมูลดัมป์ที่ต้องได้ก่อนเริ่ม (เกม "Glue sea 4.9")

อิง `AGENTS.md` §3.1.1 — ไม่มีข้อมูล = ไม่เดา path / remote / ชื่อ object

## 1. ที่ลงของดัมป์

ใช้ dataset แยกของเกมนี้ที่ `C:\decay\gluesea-client\data\` (gitignore อยู่แล้ว)

```lua
-- explorer-dump: paste ใน executor
getgenv().ExplorerDumpConfig = {
  TARGET = "custom",
  TARGET_PATH = "C:/decay/gluesea-client/data/explorer",
  PROPS_MODE = "core",
}
```

ถ้า executor เขียน absolute path ไม่ได้ (sandbox) → ดัมป์ลง workspace แล้วคัดลอก:

```powershell
powershell -File C:\decay\explorer-dump\tools\import_dump.ps1 `
  -Workspace "<executor workspace>" -Dest custom -DestPath "C:\decay\gluesea-client\data\explorer" -Move
```

## 2. Checklist

| # | ต้องได้ | จากไหน | เหตุผล |
|---|---|---|---|
| 1 | `GAME.md` (PlaceId, ชื่อเกม/โหมด) | `build_dataset.py` จาก explorer run | ยืนยันว่า place ตรงกับเกม "Glue sea 4.9" |
| 2 | `structure.tsv` + `tree/` (ทุก service, depth ไม่จำกัด) | `explorer-dump` | path จริงของทุก object ที่ client จะเรียก |
| 3 | `attributes.tsv` / `values.tsv` / `props/` | `explorer-dump` | attribute + ค่า (owner, health, team, value …) |
| 4 | `_REMOTES.tsv` → `REMOTES.md` | `explorer-dump` + `build_dataset.py` | ชื่อ remote + ฝั่ง receiver |
| 5 | `scripts/` (decompile) + `manifest.tsv` | `solara-dumper` (`DUMP_TREE=false` ได้ เพราะ tree ซ้ำ) | โค้ดที่ยิง remote และชื่อ object ที่ client เรียก |
| 6 | ✅ **ได้แล้ว 2026-12-06** — scan 35 บรรทัด (9 FireServer / 4 InvokeServer / 23 OnClientEvent) | `remotespy` v1.4.2 → Scripts → Scan Scripts | remote ที่ใช้จริงตอนเล่น |
| 7 | **PlaceId + PlaceVersion** (`print(game.PlaceId, game.PlaceVersion)`) | จากเกม / `GAME.md` | ยืนยันว่า place ตรงกับ "Glue sea 4.9" — scan ยังไม่มี |

> สรุป scan: `data/remotespy/script-scan_2026-12-06.md` (Replica + RemoteAsync + Cmdr + Boat/Horse/Boss/ServerList)
> ยังขาด scripts จริงของ `RemoteAsync` / `ReplicaClient` / `BoatDriver` → reverse opcode ไม่ได้ถ้าไม่มี

## 3. ลำดับ

1. join เกม "Glue sea 4.9" ใน Roblox → attach executor
2. รัน `explorer-dump/explorer_dump.lua` (config ข้อ 1) → รอ `DONE`
3. รัน `solara-dumper/solara_dump.lua` (`DUMP_TREE=false`) → รอ `DONE`
4. เปิด `remotespy` → Scripts → Scan Scripts
5. ฝั่ง PC:
   ```powershell
   python C:\decay\explorer-dump\tools\build_dataset.py "C:\decay\gluesea-client\data\explorer\run_<stamp>"
   ```
6. เอา `INDEX.md` / `REMOTES.md` / `NAMES.md` / `GAME.md` มาให้ในแชท (หรือบอก path) → เริ่มวางแผนได้

## 4. กติกาเวลา

- ดัมป์เก่าเกิน 7 วัน = เก่า → ดัมป์ใหม่
- ถ้า PlaceId ในดัมป์ไม่ใช่ place ที่จะทำ → ข้อมูลใช้ไม่ได้
- ห้ามยก path/remote จาก `decayclient/` หรือ `Archive/dumps-old-2026-12-06/` มาใช้กับเกมนี้
