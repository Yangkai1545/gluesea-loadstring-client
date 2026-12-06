-- gluesea gamedata asserts (offline). Runs after the module wrapper.

local GameData = __loadGameData()

local passed, failed = 0, 0
local function check(name, condition, extra)
	if condition then
		passed += 1
		print(string.format("PASS  %s", name))
	else
		failed += 1
		print(string.format("FAIL  %s%s", name, extra and ("  -> " .. tostring(extra)) or ""))
	end
end

local function eq(name, actual, expected)
	check(name, actual == expected, string.format("expected %s, got %s", tostring(expected), tostring(actual)))
end

-- monster parsing --------------------------------------------------------------
local base, level = GameData.parseMonster("Bandit [ Lv 1 ]")
eq("monster base", base, "Bandit")
eq("monster level", level, 1)

base, level = GameData.parseMonster("Ash Bandit [ Lv881 ]")
eq("monster no-space base", base, "Ash Bandit")
eq("monster no-space level", level, 881)

base, level = GameData.parseMonster("Absolute Justice [ Lv 860 ]")
eq("monster multiword base", base, "Absolute Justice")
eq("monster multiword level", level, 860)

base, level = GameData.parseMonster("Plain NPC")
eq("non-monster base", base, "Plain NPC")
eq("non-monster level", level, nil)

-- distance ---------------------------------------------------------------------
eq("meters", GameData.meters(35), 10)
eq("meters zero", GameData.meters(0), 0)

-- config cache -----------------------------------------------------------------
eq("fruit count", (function()
	local count = 0
	for _ in pairs(GameData.config("Fruit") or {}) do
		count += 1
	end
	return count
end)(), 2)

local before = __requireCount
GameData.config("Fruit")
GameData.config("Fruit")
eq("config cached", __requireCount, before)

eq("missing config nil", GameData.config("Nope"), nil)

-- tool detection ---------------------------------------------------------------
local sword = makeInstance("Tool", "Yoru", {}, {})
sword._attrs.IsSword = true
eq("tool sword kind", (GameData.toolInfo(sword)), "Sword")

local fruitTool = makeInstance("Tool", "Something", {}, {})
fruitTool._attrs.FruitName = "Goro"
eq("tool fruit attr", (GameData.toolInfo(fruitTool)), "Fruit")

local fruitByName = makeInstance("Tool", "Yami", {}, {})
eq("tool fruit by config", (GameData.toolInfo(fruitByName)), "Fruit")

local meleeTool = makeInstance("Tool", "BlackLeg", {}, {})
eq("tool melee by config", (GameData.toolInfo(meleeTool)), "Melee")

local junk = makeInstance("Tool", "RandomTool", {}, {})
eq("tool unknown", (GameData.toolInfo(junk)), nil)
eq("tool nil", (GameData.toolInfo(nil)), nil)

-- skills -----------------------------------------------------------------------
local skills = GameData.skillsFor("Fruit", "Goro")
eq("skill Z cooldown", skills.Z.Cooldown, 4)
eq("skill X cooldown", skills.X.Cooldown, 8)
eq("skills missing kind", next(GameData.skillsFor("Fruit", "Mera")), nil)

-- cooldown ---------------------------------------------------------------------
Player._attrs["CD_Goro_Z"] = 1010
eq("cooldown remaining", GameData.cooldownRemaining("Goro", "Z"), 10)

Player._attrs["CD_Goro_Z"] = 900
eq("cooldown expired", GameData.cooldownRemaining("Goro", "Z"), 0)

Player._attrs["CD_Goro_Z"] = 4.5
eq("cooldown past stamp", GameData.cooldownRemaining("Goro", "Z"), 0)

Player._attrs["CD_Goro_Z"] = nil
eq("cooldown absent", GameData.cooldownRemaining("Goro", "Z"), 0)

-- ranges -----------------------------------------------------------------------
local range = GameData.skillRange("Fruit", "Goro", "X")
eq("range shape", range and range.Shape, "Target")
eq("range range", range and range.Range, 65)
eq("range missing", GameData.skillRange("Fruit", "Goro", "C"), nil)
eq("range non-fruit", GameData.skillRange("Sword", "Yoru", "X"), nil)

-- weapon multipliers ------------------------------------------------------------
eq("weapon mult fruit", GameData.weaponMult("Fruit", "Goro"), 1.6)
eq("weapon mult melee", GameData.weaponMult("Melee", "BlackLeg"), 1.4)
eq("weapon mult fallback", GameData.weaponMult("Fruit", "Mera"), 1)

-- map points --------------------------------------------------------------------
local points = GameData.mapPoints()
eq("map point count", #points, 4)
eq("map point name", points[1].Name, "Sword Shop")
eq("map point pos", points[1].Pos.X, 27)

local categories = GameData.categories()
eq("categories sorted count", #categories, 3)
eq("categories first", categories[1].key, "Swords")
eq("categories second", categories[2].key, "Fruits")
eq("categories third", categories[3].key, "Bosses")
eq("categories name", categories[2].Name, "Devil Fruits")

-- islands -----------------------------------------------------------------------
eq("islands count", #GameData.islands, 19)
eq("island 1", GameData.islands[1].Name, "Starter Island")
eq("island 19", GameData.islands[19].Name, "Full Haki Island")
check("island pos is Vector3", GameData.islands[1].Pos.X == 5)

-- channels ----------------------------------------------------------------------
local channels = GameData.channels()
eq("channels count", #channels, 3)
eq("channels sorted", channels[1].name, "Loaded")
eq("channel type name", channels[1].types, "String")
eq("channel unreliable", channels[2].unreliable, true)
eq("channel table type", channels[3].types, "Table")

-- player stats -------------------------------------------------------------------
local stats = GameData.playerStats(Player)
eq("stats level", stats.Level, 4033)
eq("stats race", stats.Race, "Human")
eq("stats bounty", stats.Bounty, 12345)
eq("stats buso", stats.BusoLevel, 3)
eq("stats pvp", stats.PvP, true)
eq("stats missing key", stats.Rebirth, nil)

-- replica degrade -----------------------------------------------------------------
local replica, replicaErr = GameData.replicaData()
check("replica degrades", next(replica) == nil)
check("replica error text", type(replicaErr) == "string")

-- skill info folder (SwordSkillInfo / FruitSkillInfo resolve) ----------------------
local gomuTool = makeInstance("Tool", "Gomu", {}, {})
gomuTool._attrs.IsFruit = true
local gomuEntry = GameData.skillEntry("Fruit", gomuTool)
check("skillEntry resolved", gomuEntry ~= nil)
if gomuEntry then
	eq("skillEntry name", gomuEntry.Name, "Gomu")
	eq("skillEntry keys", gomuEntry:GetAttribute("Keys"), "ZXC")
end
local toolSkills = GameData.skillsForTool("Fruit", gomuTool)
eq("skillsForTool Z name", toolSkills.Z and toolSkills.Z.Name, "Gum Gum Pistol")
eq("skillsForTool X cd", toolSkills.X and toolSkills.X.Cooldown, 8)
eq("skillsForTool V absent", toolSkills.V, nil)
eq("toolInfo fruit attr", (GameData.toolInfo(gomuTool)), "Fruit")

-- summary ------------------------------------------------------------------------
print(string.format("__TEST_SUMMARY__ checks=%d failures=%d", passed + failed, failed))
if failed > 0 then
	error(string.format("gamedata tests failed: %d", failed), 0)
end
