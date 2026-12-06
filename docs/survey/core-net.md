# Core / Networking — capability survey

ขอบเขต: ชั้นสื่อสารหลักของเกม (Networks / RemoteAsync / Replica) + โมดูลที่ client เรียกใช้ได้จริงใน `ReplicatedStorage`
แหล่งข้อมูล: solara run `data/solara/run_20261206_191439` (decompile 391 ไฟล์ใน ReplicatedStorage) และ explorer run `data/explorer/run_20261206_191506` (`_REMOTES.tsv`, `attributes.tsv`)
รูปแบบ citation: path ย่อจาก `data/solara/run_20261206_191439/` เช่น `scripts/ReplicatedStorage/0297_Networks.luau:23` = บรรทัดที่ 23 ของไฟล์ดัมป์ (ไม่ใช่ `-- line:` ของต้นฉบับ)
PlaceId ที่ใช้: 120105249098353 — ดัมป์วันที่ 2026-12-06 (ยังไม่เกิน 7 วัน ณ วันสำรวจ)

## สรุป

- เกมมี **142 ช่องทาง** ทั้งหมดใน `NetworksTemplate` (String 28 / Table 113 / ObjectValue 1, unreliable 3: `Swim`, `Shake`, `MonsterFx`) วิ่งผ่าน RemoteEvent เดียว `RemoteAsync_Central` + `RemoteAsync_Unreliable` → client เรียกได้ทุกช่องด้วย `Networks.Send(name, payload)` แต่ server เท่านั้นที่ตัดสินว่าจะทำอะไรต่อ
- `Networks.Connect(name, fn)` เก็บ handler ได้ **1 ตัวต่อ 1 ชื่อช่อง** (`t5[p30] = p31`) → ถ้า client เราไป Connect ทับช่องที่เกมใช้อยู่ handler เดิมของเกมหายทันที (UI/ฟีเจอร์เกมพัง) ต้องเลี่ยงหรือ tap ผ่าน upvalue แทน
- Rate limit ฝั่ง server: RemoteAsync **100 batch/s/player** (นับ batch ไม่นับ message) และ Replica **120 signal/s/player**; `Send` ถูกรวมเป็น 1 packet ต่อ 1 frame → ยิงหลายช่องในเฟรมเดียวไม่กินโควตาเพิ่ม
- Serializer เป็น binary buffer: Table ลึกสุด 8 ชั้น, รองรับ Vector3/CFrame/Vector2/Color3/UDim2/UDim/BrickColor/NumberRange/Instance ref; ชนิดข้อมูลผิดจะถูกแปลงเงียบ ๆ (number→0, string→tostring, table→`{}`), ชื่อช่องผิด = drop เงียบ ไม่ error
- `ReplicaClient` มี API debug ในตัว (`Test()`, `FromId()`, `OnNew()`) → อ่าน store ทั้งหมดได้โดยไม่ต้อง reverse; token ที่โค้ด client เกมใช้จริงมีตัวเดียวคือ `"PlayerData"` (เห็น field `UserID`, `Exp`, `RequireExp`, `Lv`, `Cash`)
- ของที่หยิบมาใช้ได้ทันทีโดยไม่ต้อง reverse อะไรเพิ่ม: `BoatNav` (water/navigable/isOnBoat), `Combat.HitboxModule` (overlap hitbox ฝั่ง local), `UiHide` (ซ่อน GUI เกม), `Framework.Util` (ซ่อนตัวละคร/ลบ velocity), `Modules.ArrowModule` (ลูกศร waypoint), `Config.SkillAim` (SendRate/TurnSharpness)

## สิ่งที่อ่าน

| path | lines read | what it is |
|---|---|---|
| `scripts/ReplicatedStorage/0297_Networks.luau` | 1–577 (all) | façade ของ RemoteAsync: Send/SendTo/Broadcast/Connect/GetAdapter/IsOnBoat + ชั้นกรอง combat ฝั่ง server |
| `scripts/ReplicatedStorage/0298_NetworksTemplate.luau` | 1–436 (all) | ทะเบียน 142 ช่องทาง + type + unreliable |
| `scripts/ReplicatedStorage/0434_RemoteAsync.luau` | 1–1304 (all) | binary protocol: serialize/deserialize, hash, rate limit, queue, Connect |
| `scripts/ReplicatedStorage/0435_ReplicaClient.luau` | 1–888 (all) | ตัวรับ state replication ฝั่ง client + API surface ของ replica object |
| `scripts/ReplicatedStorage/0436_ReplicaServer.luau` | 1–888 (all) | ฝั่ง server ของ Replica (ใช้ดูว่าอะไรถูกส่ง/ตรวจตอน client ยิงกลับ) |
| `scripts/ReplicatedStorage/0437_Maid.luau` | 1–40 | cleanup helper ของ Replica (ใช้เป็น pattern การเก็บ connection) |
| `scripts/ReplicatedStorage/0438_RateLimit.luau` | 1–92 (all) | rate limiter แบบ token-window ที่ Replica ใช้ (120/s) |
| `scripts/ReplicatedStorage/0439_Remote.luau` | 1–195 (all) | ตัวสร้าง RemoteEvent ในโฟลเดอร์ `ReplicatedStorage.RemoteEvents` + proxy ฝั่ง client |
| `scripts/ReplicatedStorage/0440_Signal.luau` | 1–142 (all) | Signal ของ Replica (fire แบบ task.spawn ต่อ listener) |
| `scripts/ReplicatedStorage/0441_UiHide.luau` | 1–287 (all) | ซ่อน ScreenGui ทั้งเกมชั่วคราว + คุม CoreGui Backpack |
| `scripts/ReplicatedStorage/0001_BoatNav.luau` | 1–246 (all) | เรขาคณิตน้ำ/เรือ: water parts, water top, raycast navigable, isOnBoat |
| `scripts/ReplicatedStorage/0051_HitboxModule.luau` | 1–293 (all) | hitbox แบบ overlap (Box/Sphere) + damage/knockback ฝั่ง local |
| `scripts/ReplicatedStorage/0052_PvPRules.luau` | 1–249 (all) | กติกา PvP/safe zone/starter island + combat tag |
| `scripts/ReplicatedStorage/0053_SkillAimClient.luau` | 1–522 (all) | aim tracking + flight control ฝั่ง client (อ่าน CD attribute, ยิง AimUpdate) |
| `scripts/ReplicatedStorage/0433_Hitbox.luau` | 1–45 + รายชื่อฟังก์ชัน (438–1604) | preset hitbox ระดับสกิล (Around/Rapid/Projectile/Dash/Beam/Cone/…) |
| `scripts/ReplicatedStorage/0267_Util.luau` | 1–81 (all) | Framework.Util: ConvertNumber, particles, ClearVelocity, SetCharacterVisibility, DeepCopy |
| `scripts/ReplicatedStorage/0293_Lang.luau` | 1–224 | Localization.Lang: T/Get/Set + compile จาก `Localization/Data` |
| `scripts/ReplicatedStorage/0294_ArrowModule.luau` | 1–184 | ลูกศรชี้เป้าแบบ Beam (GenerateArrow/Remove_Arrow/auto-remove) |
| `scripts/ReplicatedStorage/0295_GridTransitions.luau` | 1–101 | animation grid (WaterfallIn/Out) ใช้กับ UI |
| `scripts/ReplicatedStorage/0296_KrathongBuilder.luau` | 1–30 + 376 | แคตตาล็อก/ประกอบ Krathong (event) — ไม่เกี่ยวกับ core |
| `scripts/Players/0490_Value.luau` (PlayerScripts.Init.Modules.Value) | 180–261 | ตัวอย่างการใช้ ReplicaClient.OnNew("PlayerData") + field ที่อ่าน |
| `scripts/Players/0525_SwordController.luau` | 60–115 | payload จริงของ `SwordCast` + เงื่อนไขก่อนยิง |
| `scripts/Players/0470_FruitController.luau` | 88–132 | payload จริงของ `FruitCast` + `FlightControl Release` |
| `scripts/TestService/0890_LuauLSP_Settings.luau` | manifest row | ไฟล์เดียวใน TestService — เป็น settings ของ Luau LSP ไม่ใช่ helper ของ client |
| `scripts/Workspace/*` (33 ไฟล์) | manifest rows | เป็น `Animate` / `LocalScript` ของตัวละคร (default Roblox) ไม่มี helper เกม |
| `data/explorer/run_20261206_191506/_REMOTES.tsv` | all rows | รายการ RemoteEvent/RemoteFunction ทั้งเกม (56 แถว) |
| `data/explorer/run_20261206_191506/attributes.tsv` | grep `CD_`/`PvP`/`InFairZone` | ยืนยัน attribute ที่มีจริงบน `Players.*` (218 แถว `CD_*`) |

## Capabilities

| สิ่งที่ทำได้ | API/path ที่ใช้ (exact string) | หลักฐาน file:line | read/write | ความเสี่ยง |
|---|---|---|---|---|
| อ่านทะเบียนช่องทางทั้งหมด (ชื่อ + type + unreliable + `channelId`) | `local T = require(game.ReplicatedStorage.Networks.NetworksTemplate)` — หลังมีใคร require `Networks` แล้ว `T.Name.channelId` จะมีค่า 1..142 | `scripts/ReplicatedStorage/0297_Networks.luau:9`, `scripts/ReplicatedStorage/0298_NetworksTemplate.luau:6` | read | ต่ำ |
| แปลงชื่อช่อง → ID (FNV-1a 32-bit แล้ว mask 16-bit) เพื่อ debug packet | `id = bit32.band(fnv1a(name), 65535)` (อัลกอริทึมเดียวกับ `hashString`) | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1039`, `:1052` | read | ต่ำ — เราคำนวณเอง 142 ช่องไม่ชนกัน (ตรวจแล้ว) |
| เปิด/ปิดทะเบียนช่องของตัวเอง (ฝั่งเราเท่านั้น) | `RemoteAsync.RegisterChannels({ MyChan = { types = { RemoteAsync.Type.Table } } })` | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1049`, `:1064` | write (local registry) | กลาง — server ไม่รู้จักช่องนี้ จึงไม่เกิดอะไรขึ้นปลายทาง |
| ส่งข้อความ client → server ทุกช่อง | `Networks.Send("SwordCast", { Fruit = tool.Name, Skill = "Z", MouseHit = pos })` | `scripts/ReplicatedStorage/0297_Networks.luau:23`, payload จริง `scripts/Players/0525_SwordController.luau:104` | write | กลาง — ชื่อช่องผิด/type ผิด = drop เงียบ (`0434:1161`, `0434:834`); server rate limit 100 batch/s (`0434:1091`) |
| ส่งหลาย message ในเฟรมเดียวแบบ batch | เรียก `Networks.Send` หลายครั้งในเฟรมเดียว → รวมเป็น 1 buffer ตอน `PreSimulation` | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1132`, `:1152` | write | ต่ำ |
| ดูว่า payload จะถูก encode อย่างไรก่อนส่ง (เลี่ยงข้อมูลเพี้ยน) | Table: string/number/boolean/Instance/Vector3/CFrame/Vector2/Color3/UDim2/UDim/BrickColor/NumberRange, ลึกสุด 8 | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:119`, `:614`, `:303` | read (behavior) | ต่ำ — ค่าที่ serialize ไม่ได้จะกลายเป็น `tostring` หรือ 0 |
| รับข้อความ server → client | `Networks.Connect("Notify", function(text) ... end)` | `scripts/ReplicatedStorage/0297_Networks.luau:371`, `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1222` | read | **สูง** — `t5[name] = fn` เขียนทับ handler เดิมของเกม (handler ใหม่แทนที่ ไม่ใช่ chain) |
| อ่าน store ของ Replica ทั้งหมด (ทุก token) | `local s = require(ReplicatedStorage.ReplicaClient).Test()` → `{ TokenReplicas, Replicas, BindReplicas, BindInstances }` | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:189` | read | ต่ำ (เป็น debug API ที่เกมให้มา) |
| ขอ snapshot replica + ติดตามตัวใหม่ | `ReplicaClient.RequestData()` แล้ว `ReplicaClient.OnNew("PlayerData", fn)` (ยิงซ้ำทุก 2 วิจน IsReady) | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:130`, `:145` | read | ต่ำ — `RequestData` มี guard กันยิงซ้ำ (`:132`) |
| อ่าน field แบบ realtime | `replica:OnSet({"Cash"}, fn)`, `replica:OnChange(fn)`, `replica:OnClientEvent(fn)`, `replica.Data` | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:199`, `:224`, `:589` | read | ต่ำ |
| หา replica จาก Id / ดู tag | `ReplicaClient.FromId(id)`, `replica.Tags`, `replica.Token`, `replica.Identify()` | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:184`, `:252`, `:94` | read | ต่ำ |
| รู้ว่ามี replica อะไรถูกส่งมาให้เรา (สร้างครั้งแรกได้ Data เต็ม) | `ReplicaCreate` handler สร้าง replica พร้อม `Data`, `Tags`, `Token` | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:735`, `:108` | read | ต่ำ |
| ยิง event ของ replica ขึ้น server | `replica:FireServer(...)` / `replica:UFireServer(...)` | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:242`, `:247` | write | กลาง — server เช็ค subscription + `RateLimit(120)` (`scripts/ReplicatedStorage/0436_ReplicaServer.luau:13`, `:862`) |
| เขียนค่า replica จาก client | ทำไม่ได้ — `replica:Set/SetValues/TableInsert/TableRemove/Write` error ถ้าไม่ใช่ WriteLib | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:268`, `:361` | write | — (ถูกบล็อก) |
| ค้นหาเป้าด้วย hitbox แบบ local (ESP/aim Assist) | `HitboxModule.Fire{ Caster = character, CFrame = ..., Shape = "Sphere", Radius = 12, AllowPlayers = false, AllowNPC = true }` | `scripts/ReplicatedStorage/0051_HitboxModule.luau:82`, `:94` | read (คืน list Model/Humanoid/RootPart) | ต่ำ — `TakeDamage` ฝั่ง client ไม่กระทบ server (`:219`) |
| เช็คกติกา PvP/โซนก่อนยิง | `PvPRules.CanFight(charA, charB)` / `IsInSafeZone(pos)` / `IsInStarterIsland(pos)` | `scripts/ReplicatedStorage/0052_PvPRules.luau:175`, `:120`, `:48` | read | **สูง** — `require(ServerScriptService.Init.Modules.Ally)` (`:6`) อาจโหลดฝั่ง client ไม่ได้ (ดู Unknowns) |
| ใช้ preset hitbox ระดับสกิล (Cone/Projectile/Dash/…) | `require(ReplicatedStorage.Preset.Hitbox).Cone(...)`, `.Projectile(...)`, `.GetTargetsInRadius(...)` | `scripts/ReplicatedStorage/0433_Hitbox.luau:998`, `:628`, `:1543` | compute local | สูง (dependency เดียวกับ PvPRules `0433:7`) |
| อ่าน cooldown ของสกิลตัวเอง | `LocalPlayer:GetAttribute("CD_" .. Fruit .. "_" .. Skill)` (number = server time ที่พร้อมใช้) | `scripts/ReplicatedStorage/0053_SkillAimClient.luau:116` + `data/explorer/run_20261206_191506/attributes.tsv` แถว `Players/3REFVV  Player  CD_BananaSword_X  number  1796558798.4666` | read | ต่ำ |
| ส่ง aim update / ปล่อย flight เอง | `Networks.Send("AimUpdate", { P = pos })`, `Networks.Send("FlightControl", { Action = "Release" })` | `scripts/ReplicatedStorage/0053_SkillAimClient.luau:89`, `:27` | write | กลาง — server อาจตรวจระยะ/ความถี่ (SendRate ฝั่ง client เท่านั้น `:83`) |
| ใช้ flight/aim logic ของเกมซ้ำ | `SkillAimClient.OnCast(Fruit, Skill, getAimFn)`, `SkillAimClient.SetHeld(key, bool)`, `SkillAimClient.IsHoldSkill(...)` | `scripts/ReplicatedStorage/0053_SkillAimClient.luau:108`, `:472`, `:487` | local | ต่ำ |
| รู้ว่าน้ำอยู่ระดับไหน / จุดนี้เดินได้ไหม / ยืนบนเรือหรือเปล่า | `BoatNav.GetWaterTop()`, `BoatNav.GetWaterTopAt(pos)`, `BoatNav.IsNavigable(pos, params)`, `BoatNav.IsOnBoat(player)` | `scripts/ReplicatedStorage/0001_BoatNav.luau:68`, `:85`, `:182`, `:216` | read | ต่ำ |
| สร้าง raycast params ที่กรองน้ำ/เรือ/ผู้เล่นออก | `BoatNav.MakeParams(BoatNav.BuildExcludeList())` | `scripts/ReplicatedStorage/0001_BoatNav.luau:145`, `:116` | read | ต่ำ |
| ซ่อน GUI เกมชั่วคราว (เหลือ GUI ที่ต้องการ) | `UiHide.Acquire(script, { "BalloonShootGui" })` … `UiHide.Release(script)` | `scripts/ReplicatedStorage/0441_UiHide.luau:183`, `:130`; ตัวอย่างใช้จริง `scripts/Players/0447_BalloonShootClient.luau:1062` | write (local UI) | ต่ำ — ปิด Backpack CoreGui ด้วย (`0441:258`) และคืนค่าเมื่อ Release |
| ซ่อน/โชว์ตัวละครฝั่ง local, ลบ velocity, ยิง particle | `Util.SetCharacterVisibility(char, false)`, `Util.ClearVelocity(model)`, `Util.EmitParticles(model, n)` | `scripts/ReplicatedStorage/0267_Util.luau:56`, `:48`, `:38` | write (local) | ต่ำ — ไม่ replicate ไป server |
| ลูกศรชี้ waypoint (beam จากตัวเราไปจุด) | `ArrowModule.GenerateArrow(LocalPlayer, position, "wp1")`, `ArrowModule.Remove_Arrow(obj)` | `scripts/ReplicatedStorage/0294_ArrowModule.luau:135`, `:186` (template `ReplicatedStorage.Assets.Arrow` `:153`) | write (local visual) | ต่ำ — ถ้า `Assets.Arrow` ไม่มี Beam/Attachment จะ warn และไม่สร้าง (`:160`) |
| อ่าน/เปลี่ยนภาษา UI ของเกม | `Lang.T("key")`, `Lang.Set("<lang>")` (หา module ใต้ `Localization/Data/<lang>`), `Lang.Get()`, `Lang.Changed` | `scripts/ReplicatedStorage/0293_Lang.luau:185`, `:215`, `:210`, `:15` | read/write | ต่ำ |
| ใช้ remote ที่ไม่ผ่าน Networks (server hop, Cmdr, BoatExit) | `Remotes/ServerListRemotes/GetServers:InvokeServer()`, `JoinServer:InvokeServer(placeId)`, `BoatExit:FireServer()`, `Load/Start:FireServer("Loaded")`, `CmdrClient/CmdrEvent` | `_REMOTES.tsv` lines 2–5, 22–24 + `data/remotespy/script-scan_2026-12-06.md:10-25` | write | กลาง — ต้องดูสคริปต์เจ้าของ remote (t03/t04) |
| ดู inbound traffic โดยไม่ทับ handler (ต้องทดสอบ) | `local _, t5 = debug.getupvalue(RemoteAsync.Connect, 1)` แล้ว wrap `t5[name]` | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1222` (คอมเมนต์ upvalue `t5`) | read | กลาง — ต้องพึ่ง `debug.getupvalue` ของ executor; ถ้าไม่work ห้ามใช้ `Connect` ทับ |
| สร้าง packet เองแล้วยิงตรง (ข้าม Networks) | `RemoteAsync_Central:FireServer(buffer, instanceArray)` — server ตรวจ `typeof(p33) ~= "buffer"` + rate limit | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1230`, `:1228` | write | สูง — ต้อง serialize เอง + ลำดับ `seq` ต้องมากกว่าครั้งก่อน (`:926`) ไม่งั้นถูกทิ้ง |

### Full channel list — `NetworksTemplate` ทั้ง 142 ช่อง

`Type` = `RemoteAsync.Type.*` (String / Table / ObjectValue), `U` = `unreliable = true`, `Hash` = FNV-1a 16-bit ที่คำนวณจากอัลกอริทึมใน `0434:1039` (ใช้เป็น channel ID จริงตอน `RegisterChannels`)

| # | channel | Type | U | Hash |
|---|---|---|---|---|
| 1 | Loaded | String | - | 42784 |
| 2 | PermFruitTab | Table | - | 38314 |
| 3 | Accessory | Table | - | 50553 |
| 4 | AccessoryTab | Table | - | 1952 |
| 5 | Combat | String | - | 20801 |
| 6 | Sword | String | - | 50230 |
| 7 | Notify | String | - | 2396 |
| 8 | Boat | Table | - | 56859 |
| 9 | BoatSpawn | Table | - | 19102 |
| 10 | Swim | Table | U | 24621 |
| 11 | Sfx | String | - | 62108 |
| 12 | Skill | String | - | 16854 |
| 13 | GetStats | String | - | 35194 |
| 14 | LoadStats | Table | - | 25192 |
| 15 | Reset | String | - | 42336 |
| 16 | Upgrade | Table | - | 15127 |
| 17 | UpgradeFailed | String | - | 8706 |
| 18 | FruitCast | Table | - | 64306 |
| 19 | SwordCast | Table | - | 35677 |
| 20 | MeleeCast | Table | - | 8020 |
| 21 | Ally | Table | - | 34471 |
| 22 | TradeEvent | Table | - | 211 |
| 23 | PlaySwordVFX | Table | - | 65468 |
| 24 | PlayMeleeVFX | Table | - | 38191 |
| 25 | PlayMonsterVFX | Table | - | 56609 |
| 26 | PlayFruitVFX | Table | - | 50449 |
| 27 | ManageFruit | String | - | 22364 |
| 28 | Yoru | String | - | 14164 |
| 29 | Shake | Table | U | 9365 |
| 30 | Haki | String | - | 15014 |
| 31 | PvPToggle | String | - | 38321 |
| 32 | SettingsUpdate | Table | - | 16009 |
| 33 | HakiEquip | String | - | 22526 |
| 34 | VfxRemove | Table | - | 53219 |
| 35 | VfxSpawn | Table | - | 6170 |
| 36 | VfxRelay | Table | - | 29996 |
| 37 | DropTool | Table | - | 37686 |
| 38 | CanShootStart | Table | - | 20108 |
| 39 | CanShootFire | Table | - | 55412 |
| 40 | CanShootState | Table | - | 18373 |
| 41 | CanShootEnd | Table | - | 32117 |
| 42 | CanShootQuit | Table | - | 38223 |
| 43 | CanShootBuyAmmo | Table | - | 2222 |
| 44 | DartStart | Table | - | 30196 |
| 45 | DartThrow | Table | - | 37200 |
| 46 | DartState | Table | - | 41357 |
| 47 | DartEnd | Table | - | 35661 |
| 48 | DartQuit | Table | - | 35927 |
| 49 | DartBuy | Table | - | 59224 |
| 50 | BalloonShootStart | Table | - | 14665 |
| 51 | BalloonShootFire | Table | - | 46855 |
| 52 | BalloonShootState | Table | - | 39692 |
| 53 | BalloonShootEnd | Table | - | 17560 |
| 54 | BalloonShootQuit | Table | - | 63268 |
| 55 | BalloonShootBuyAmmo | Table | - | 60571 |
| 56 | DunkShootStart | Table | - | 56580 |
| 57 | DunkShootFire | Table | - | 32300 |
| 58 | DunkShootState | Table | - | 54845 |
| 59 | DunkShootEnd | Table | - | 53149 |
| 60 | DunkShootQuit | Table | - | 5287 |
| 61 | DunkShootBuyAmmo | Table | - | 54054 |
| 62 | MonsterFx | Table | U | 13783 |
| 63 | VfxMove | Table | - | 42102 |
| 64 | Damage | Table | - | 54368 |
| 65 | Collect | Table | - | 50129 |
| 66 | SnowQuest_Visual | Table | - | 51829 |
| 67 | AimUpdate | Table | - | 1919 |
| 68 | FlightControl | Table | - | 31108 |
| 69 | SwimCore | String | - | 15734 |
| 70 | MovementAction | Table | - | 57410 |
| 71 | Pyramid | String | - | 34439 |
| 72 | PyramidStatus | Table | - | 26833 |
| 73 | StoneQuest | Table | - | 7476 |
| 74 | DarkGate | Table | - | 62866 |
| 75 | SnowIslandQuest | Table | - | 8039 |
| 76 | UseFruitTool | ObjectValue | - | 57040 |
| 77 | PickFruit | String | - | 4330 |
| 78 | OpenFruitShop | Table | - | 30297 |
| 79 | PromptGamepass | String | - | 23308 |
| 80 | LoadQuest | Table | - | 21185 |
| 81 | ReceiveQuests | Table | - | 29421 |
| 82 | ViewMap | String | - | 4206 |
| 83 | ClaimQuestReward | Table | - | 20744 |
| 84 | Global | Table | - | 32974 |
| 85 | Gamepass_PurchasedSuccess | Table | - | 21303 |
| 86 | Redeem | String | - | 16085 |
| 87 | SideQuests | Table | - | 16337 |
| 88 | StoneRaid | Table | - | 35190 |
| 89 | Crew | Table | - | 10392 |
| 90 | WorldBossFx | Table | - | 34540 |
| 91 | Profile | Table | - | 12942 |
| 92 | Tournament | Table | - | 40146 |
| 93 | Loader | String | - | 51650 |
| 94 | Tutorial | String | - | 26959 |
| 95 | StorageRequest | Table | - | 6795 |
| 96 | StorageSync | Table | - | 34981 |
| 97 | GojoVfx | Table | - | 53064 |
| 98 | SaveButtonPositions | Table | - | 5412 |
| 99 | RecordLastAction | String | - | 52430 |
| 100 | Cutscene | String | - | 13953 |
| 101 | PlayerView | String | - | 34321 |
| 102 | BanUsers | String | - | 19326 |
| 103 | defaultMobile | String | - | 31888 |
| 104 | IslandQuest | Table | - | 50510 |
| 105 | IslandQuestMenu | Table | - | 51425 |
| 106 | GiftShop | Table | - | 32227 |
| 107 | LoadAchievements | String | - | 22621 |
| 108 | AchievementData | Table | - | 14784 |
| 109 | AchievementReward | Table | - | 57519 |
| 110 | SandShopOpen | Table | - | 41683 |
| 111 | SandShopBuy | Table | - | 38605 |
| 112 | FruitSpin | Table | - | 53709 |
| 113 | SellFruitOpen | Table | - | 189 |
| 114 | SellFruitSell | Table | - | 37465 |
| 115 | TokenShopOpen | Table | - | 12014 |
| 116 | TokenShopBuy | Table | - | 34126 |
| 117 | PoliceRank | Table | - | 59649 |
| 118 | FloppaRescue | Table | - | 41374 |
| 119 | HakiCraft | Table | - | 18024 |
| 120 | RaceSpin | Table | - | 58912 |
| 121 | Titles | Table | - | 14894 |
| 122 | DailyLogin | Table | - | 11755 |
| 123 | PlayTime | Table | - | 47674 |
| 124 | SeaBeastEvent | Table | - | 10289 |
| 125 | SeaBeastMinigame | Table | - | 20126 |
| 126 | CodeList | Table | - | 28764 |
| 127 | SpinMenu | Table | - | 62862 |
| 128 | SwordHandle | Table | - | 38128 |
| 129 | AdminPanel | Table | - | 35010 |
| 130 | DevilSwordExchange | Table | - | 59179 |
| 131 | Krathong | Table | - | 57383 |
| 132 | EggScoop | Table | - | 16606 |
| 133 | FruitEatPrompt | Table | - | 46423 |
| 134 | DragonRace | Table | - | 25699 |
| 135 | SeaBoxing | Table | - | 62043 |
| 136 | BoostList | Table | - | 21588 |
| 137 | ConquerorBurst | Table | - | 10803 |
| 138 | ConquerorHaki | Table | - | 812 |
| 139 | HakiLook | Table | - | 55773 |
| 140 | Soru | Table | - | 42590 |
| 141 | SoruFx | Table | - | 27152 |
| 142 | FruitQol | Table | - | 18979 |

หมายเหตุ: `Networks` เขียน `channelId = 1..142` ลงตาราง (`0297:9`) แต่ `RemoteAsync.RegisterChannels` **ไม่ใช้ค่านั้น** — มันคำนวณ hash เองแล้วเก็บเป็น `ID` (`0434:1052-1069`) ดังนั้น `channelId` เป็นข้อมูลตกค้าง อย่าใช้ตัดสิน packet

## Feature candidates

| # | ฟีเจอร์ client | ต้องใช้ API อะไร | คาดว่าผ่าน server ไหม (มี/ไม่มีหลักฐาน) | หลักฐาน | ความมั่นใจ |
|---|---|---|---|---|---|
| 1 | Channel browser + manual sender (dev tool) | `require(Networks.NetworksTemplate)` + `Networks.Send(name, payload)` | ผ่านแน่ในระดับ "ส่งได้" (หลักฐาน: Send เป็น API ของเกมเอง) แต่ผลปลายทางไม่รู้ | `scripts/ReplicatedStorage/0297_Networks.luau:23`, `:371` | สูง |
| 2 | Cooldown tracker HUD (ทุกสกิล) | `LocalPlayer:GetAttribute("CD_"..Fruit.."_"..Skill)` + `workspace:GetServerTimeNow()` | ผ่าน — เป็นการอ่าน attribute ล้วน | `scripts/ReplicatedStorage/0053_SkillAimClient.luau:116`, `attributes.tsv` `Players/3REFVV CD_BananaSword_X` | สูง |
| 3 | PvP / safe-zone / starter-island overlay | อ่าน `Workspace.Map.SafeZones` (BasePart + attr `NoCombat`), `Player:GetAttribute("PvP"/"InCombat"/"InFairZone")` — **ไม่ต้องใช้ PvPRules** | ผ่าน — อ่าน object/attribute ตรง ๆ | `scripts/ReplicatedStorage/0052_PvPRules.luau:69`, `:120`, `:131`; `attributes.tsv` `Players/* PvP boolean` | สูง |
| 4 | Waypoint arrow (beam ชี้เป้า) | `ArrowModule.GenerateArrow(LocalPlayer, pos, id)` | ผ่าน — สร้าง part ฝั่ง client เท่านั้น | `scripts/ReplicatedStorage/0294_ArrowModule.luau:135` | สูง |
| 5 | HUD ซ่อน GUI เกม (เหลือ overlay เรา) | `UiHide.Acquire(script, {...})` / `Release` | ผ่าน — local UI | `scripts/ReplicatedStorage/0441_UiHide.luau:183` + การใช้จริง `scripts/Players/0447_BalloonShootClient.luau:1062` | สูง |
| 6 | Player stats จาก Replica (Lv/Cash/Exp) | `ReplicaClient.OnNew("PlayerData")` → `replica.Data.Lv/.Cash/.Exp/.RequireExp/.UserID` | อ่านของตัวเองผ่านแน่ (เกมทำอยู่); ของคนอื่นยังไม่รู้ว่า replicate ถึงเราไหม | `scripts/ReplicatedStorage/0435_ReplicaClient.luau:145`; `scripts/Players/0490_Value.luau:252`, `:183-221` | กลาง |
| 7 | Auto-attack Sword/Melee/Fruit ตามคูลดาวน์ | `Networks.Send("SwordCast"/"MeleeCast"/"FruitCast", {Fruit/Melee, Skill, MouseHit})` + `CD_` attribute | ส่งผ่านแน่ แต่ server อาจตรวจระยะ/ทิศ/คูลดาวน์เอง — ไม่มีหลักฐานฝั่ง server ในดัมป์ | `scripts/Players/0525_SwordController.luau:104`; `scripts/Players/0470_FruitController.luau:108`; `scripts/ReplicatedStorage/0053_SkillAimClient.luau:116` | กลาง |
| 8 | Aim assist / smooth turn แบบเกม | `SkillAimClient.OnCast(...)`, `SkillAimClient.SetHeld(...)` และอ่าน `Config.SkillAim` (`SendRate`, `TurnSharpness`) | ผ่านในระดับ local (ไม่ใช่ remote) — ผลจริงขึ้นกับสกิลที่ยิง | `scripts/ReplicatedStorage/0053_SkillAimClient.luau:108`, `:472` | กลาง |
| 9 | Local hitbox visualizer / target finder | `HitboxModule.Fire{...}` (คืน Model/Humanoid/RootPart) | ผ่านแบบ local — ไม่มีDamage ไป server | `scripts/ReplicatedStorage/0051_HitboxModule.luau:82` | กลาง |
| 10 | Water-aware teleport / noclip เช็คจุดลง | `BoatNav.GetWaterTopAt(pos)`, `BoatNav.IsNavigable(pos, params)` | local compute ล้วน | `scripts/ReplicatedStorage/0001_BoatNav.luau:85`, `:182` | กลาง |
| 11 | Server hop | `Remotes/ServerListRemotes/GetServers:InvokeServer()`, `JoinServer:InvokeServer(id)` | ผ่าน — เป็น remote ที่เกมใช้เอง (ฝั่ง server เท่านั้นที่ตอบ) | `_REMOTES.tsv` lines 22–24; `data/remotespy/script-scan_2026-12-06.md:24` | กลาง |
| 12 | Packet logger (inbound) | `debug.getupvalue(RemoteAsync.Connect, 1)` → wrap `t5[name]` | ไม่รู้ — ต้องทดสอบว่า executor ให้ `debug.getupvalue` และ t5 เป็น upvalue จริง | `scripts/ReplicatedStorage/0434_RemoteAsync.luau:1222` | ต่ำ |

## Unknowns

- **โหลด `Combat.PvPRules` / `Preset.Hitbox` / `Combat.HitboxModule` จาก client ได้ไหม** — ทั้งสามเรียก `require(ServerScriptService.Init.Modules.Ally)` (`0052:6`, `0433:7`, `0051:5`) ซึ่ง `ServerScriptService` ไม่ replicate ถึง client ในเกมจริง (Studio Play อาจต่าง) → ต้องทดสอบ `pcall(require, ...)` ในเกม; ถ้าพังให้ reimplement จาก `Map.SafeZones` + attribute เอง
- **server handler ของแต่ละช่องทำอะไร/ตรวจอะไร** — ดัมป์ชุดนี้ไม่มีสคริปต์ฝั่ง server (มีแค่ 5 service ฝั่ง client) จึงยืนยันได้แค่ว่า "client ส่งได้" ไม่ใช่ "server รับ" → ต้องยิงทดสอบทีละช่องในเกม (เริ่มจากช่องที่ไม่มีผลข้างเคียง เช่น `Notify`, `GetStats`)
- **`Networks.Connect` ทับ handler เกมแล้วเกิดอะไรขึ้น** — โค้ดยืนยันว่าทับ (`0434:1224`) แต่ยังไม่รู้ว่าช่องไหนเกมใช้ตอนไหน → ห้ามทดสอบกับช่อง gameplay; ทดสอบกับช่องที่ไม่มีคนใช้ก่อน
- **`debug.getupvalue(RemoteAsync.Connect, 1)` คืน `t5` จริงไหมบน Solara** — ต้องรันในเกม และถ้าได้ ต้องดูว่า handler เป็น closure ที่ยังอ้าง module state ถูกต้อง
- **`PlayerData` replica ของผู้เล่นคนอื่นถูกส่งมาถึงเราด้วยไหม** — ถ้า replicate แบบ ALL จะอ่าน Lv/Cash ของคนอื่นได้ (ตัวเลขอาจเป็นของจริงหรือ default) → ทดสอบด้วย `ReplicaClient.Test().TokenReplicas`
- **field ทั้งหมดของ `PlayerData`** — โค้ด client เกมใช้แค่ `UserID`, `Exp`, `RequireExp`, `Lv`, `Cash` (`0490:183-221`) แต่ replica อาจมี field อื่นที่ UI อื่นอ่าน → ต้อง dump `replica.Data` ในเกม
- **server ตรวจคูลดาวน์/ระยะของ `SwordCast`/`FruitCast` เองหรือไม่** — client เกมเช็คแค่ `CD_` attribute + `SpeedCap` + `OnBoat` (`0525:98`, `0470:94`) ไม่มีหลักฐานฝั่ง server → ยิงถี่/ไกลเกินแล้วดูผลในเกม
- **ช่อง `Swim`/`Shake`/`MonsterFx` (unreliable) จะถูก drop เมื่อ buffer > 500 B หรือ instance ref > 4** (`0434:1122`) — ต้องวัดว่า payload จริงของเกมใหญ่แค่ไหน และเกม fallback ไป Central ให้อัตโนมัติหรือไม่ (โค้ด fallback ให้เฉพาะฝั่ง server ตอนส่ง)
- **`RemoteAsync_Central` ยอมรับ packet ที่เราสร้างเองหรือไม่** — ฝั่ง server เช็คแค่ `typeof(buffer)` + `seq` มากกว่าครั้งก่อน (`0434:1230`, `:926`) แต่ยังไม่รู้ว่ามี anti-cheat/ban layer อื่นดักก่อนถึง handler → ห้ามใช้จนทดสอบ
- **`Networks.IsOnBoat` / `SpeedCap` / `InFairZone` เปลี่ยนพฤติกรรม server จริงหรือเป็นแค่ UI gate** — ทั้งหมดที่เห็นเป็นเงื่อนไขฝั่ง client ก่อนส่ง (`0297:326`, `:355`)
- **`ChannelId` ที่เขียนใน `0298` ตอน require `Networks`** — ถ้าเรา require `NetworksTemplate` ก่อน `Networks` จะยังไม่มี `channelId`; ต้องเรียงลำดับให้ถูก (ทดสอบในเกม)
- **ราคา/ผลข้างเคียงของการยิง `ReplicaSignal` ตรง ๆ** — server เช็ค subscription + 120/s (`0436:862`) แต่ไม่รู้ว่าแต่ละ replica มี `OnServerEvent` ผูกไว้กี่ตัว → ต้องไล่จากฝั่ง server ซึ่งไม่มีในดัมป์
