--!nonstrict
--[[
	gluesea client -- data layer

	Reads the game's own modules at runtime (ReplicatedStorage.Config.*, Networks)
	instead of hardcoding values, so a game update does not silently desync us.
	Every read is pcall-guarded: a missing module degrades a feature, never errors.

	Public API
		GameData.config(name)                 -> table | nil   ("Fruit","Sword","Melee","MapPoints","FruitSkillRange","WeaponTiers",...)
		GameData.networks()                   -> module | nil
		GameData.channels()                   -> { {name=,types=,unreliable=} }
		GameData.islands                      -> { {Name=,Level=,Pos=Vector3} }
		GameData.SKILL_KEYS                    -> { "Z","X","C","V","E","F" }
		GameData.parseMonster(name)            -> baseName, level
		GameData.meters(studs)                 -> number (studs / 3.5 = in-game metres)
		GameData.toolInfo(tool)                -> kind ("Fruit"|"Sword"|"Melee"), displayName
		GameData.skillsFor(kind, name)         -> { [key] = {Name,Cooldown,RequiredStat} }
		GameData.skillEntry(kind, tool)        -> Instance | nil
		GameData.skillsForTool(kind, tool)     -> { [key] = {Name,Cooldown,Damage} }
		GameData.cooldownRemaining(item, key)  -> seconds left (0 = ready)
		GameData.skillRange(kind, name, key)   -> {Shape,Range,Radius} | nil
		GameData.weaponMult(kind, name)        -> number
		GameData.mapPoints()                   -> { {Category,Name,Detail,Pos} }
		GameData.categories()                  -> { {key,Name,Order,Glyph,Color,Default} }
		GameData.playerStats(player)           -> table of replicated attrs + bounty
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameData = {}

local cache = {}

local function tryRequire(instance)
	if typeof(instance) ~= "Instance" or not instance:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, instance)
	if not ok then
		warn("[gluesea] require failed: " .. instance:GetFullName() .. " -> " .. tostring(result))
		return nil
	end
	return result
end

function GameData.config(name)
	if cache[name] ~= nil then
		return cache[name] or nil
	end
	local folder = ReplicatedStorage:FindFirstChild("Config")
	local module = folder and folder:FindFirstChild(name)
	local value = module and tryRequire(module) or nil
	cache[name] = value or false
	return value or nil
end

function GameData.networks()
	if cache.__networks ~= nil then
		return cache.__networks or nil
	end
	local value = tryRequire(ReplicatedStorage:FindFirstChild("Networks"))
	cache.__networks = value or false
	return value or nil
end

local TypeNames = { "UInt8", "UInt16", "Float32", "Boolean", "String", "ObjectValue", "Table" }

function GameData.channels()
	if cache.__channels then
		return cache.__channels
	end
	local template = tryRequire(ReplicatedStorage:FindFirstChild("NetworksTemplate"))
	local rows = {}
	if type(template) == "table" then
		for name, spec in pairs(template) do
			local types = {}
			for i, t in ipairs((spec and spec.types) or {}) do
				types[i] = TypeNames[t] or tostring(t)
			end
			rows[#rows + 1] = {
				name = tostring(name),
				types = table.concat(types, ","),
				unreliable = spec and spec.unreliable == true,
			}
		end
		table.sort(rows, function(a, b)
			return a.name < b.name
		end)
	end
	cache.__channels = rows
	return rows
end

-- island anchors from the game's own 3D map (Players/3DMap local table)
GameData.islands = {
	{ Name = "Starter Island", Level = "Lv 1 - 8", Pos = Vector3.new(5, 10, 200) },
	{ Name = "Monkey Island", Level = "Lv 9 - 25", Pos = Vector3.new(-40, 10, -691) },
	{ Name = "Sand Island", Level = "Lv 26 - 90", Pos = Vector3.new(701, 10, -234) },
	{ Name = "Stone Island", Level = "Lv 91 - 180", Pos = Vector3.new(728, 10, 653) },
	{ Name = "Slime Island", Level = "Lv 181 - 300", Pos = Vector3.new(-12, 10, 1101) },
	{ Name = "Snow Island", Level = "Lv 301 - 450", Pos = Vector3.new(-755, 10, 602) },
	{ Name = "Halloween Island", Level = "Lv 451 - 620", Pos = Vector3.new(-843, 10, -265) },
	{ Name = "Marine Island", Level = "Lv 621 - 880", Pos = Vector3.new(-1700, 30, -880) },
	{ Name = "Lava Island", Level = "Lv 881 - 1040", Pos = Vector3.new(-1474, 25, 221) },
	{ Name = "Skypiea Island", Level = "Lv 1041 - 1200", Pos = Vector3.new(1887, 90, 389) },
	{ Name = "Prison Island", Level = "Lv 1201 - 1500", Pos = Vector3.new(1478, 20, -747) },
	{ Name = "Port Island", Level = "Lv 1501 - 1900", Pos = Vector3.new(1320, 33, 1060) },
	{ Name = "Zombies Town", Level = "Lv 1901 - 2950", Pos = Vector3.new(512, 16, 1509) },
	{ Name = "Colosseum", Level = "Lv 2951 - 3550", Pos = Vector3.new(-950, 14, 1900) },
	{ Name = "Tree Island", Level = "Lv 3551 - 4150", Pos = Vector3.new(-1470, 10, 1080) },
	{ Name = "Boss Island", Level = "World Boss (10 min)", Pos = Vector3.new(-250, 10, 2550) },
	{ Name = "Colosseum PvP", Level = "PvP Arena", Pos = Vector3.new(-960, 30, 2280) },
	{ Name = "Raid Island", Level = "Boss Island", Pos = Vector3.new(567, 10, -1405) },
	{ Name = "Full Haki Island", Level = "Boss Island", Pos = Vector3.new(-484, 360, -1480) },
}

GameData.SKILL_KEYS = { "Z", "X", "C", "V", "E", "F" }

function GameData.parseMonster(name)
	local base, level = tostring(name), nil
	local b, lv = string.match(base, "^(.-)%s*%[%s*Lv%s*(%d+)%s*%]$")
	if b then
		base = b
		level = tonumber(lv)
	end
	return base, level
end

function GameData.meters(studs)
	return studs / 3.5
end

local function classOf(tableValue, name)
	if type(tableValue) ~= "table" then
		return nil
	end
	return tableValue[name]
end

local function trim(text)
	return (string.gsub(text, "^%s*(.-)%s*$", "%1"))
end

local function normalizeKey(text)
	return (string.gsub(string.lower(tostring(text or "")), "[^%w]", ""))
end

local function stripSuffixes(text)
	local out = trim(text)
	out = string.gsub(out, "%s*%[.-%]%s*$", "")
	out = string.gsub(out, "%s*%(.-%)%s*$", "")
	local lower = string.lower(out)
	local suffixes = { " fighting style", " fruit", " sword", " melee", " style" }
	for _, suffix in ipairs(suffixes) do
		local len = #suffix
		if #lower > len and string.sub(lower, -len) == suffix then
			out = trim(string.sub(out, 1, #out - len))
			lower = string.lower(out)
		end
	end
	return out
end

function GameData.toolInfo(tool)
	if typeof(tool) ~= "Instance" then
		return nil, nil
	end
	if tool:GetAttribute("RawFruit") == true then
		return nil, nil
	end
	local name = tool.Name
	-- follow the game's own priority: Fruit -> Sword -> Melee
	if tool:GetAttribute("IsFruit") == true then
		local fruitAttr = tool:GetAttribute("FruitName")
		if type(fruitAttr) == "string" and fruitAttr ~= "" then
			return "Fruit", fruitAttr
		end
		return "Fruit", name
	end
	if tool:GetAttribute("IsSword") == true then
		return "Sword", name
	end
	if tool:GetAttribute("isCombat") == true then
		return "Melee", name
	end
	if classOf(GameData.config("Fruit"), name) then
		return "Fruit", name
	end
	if classOf(GameData.config("Sword"), name) then
		return "Sword", name
	end
	if classOf(GameData.config("Melee"), name) then
		return "Melee", name
	end
	local fruitName = tool:GetAttribute("FruitName")
	if type(fruitName) == "string" and classOf(GameData.config("Fruit"), fruitName) then
		return "Fruit", fruitName
	end
	return nil, nil
end

function GameData.skillsFor(kind, name)
	local source = nil
	if kind == "Fruit" then
		source = GameData.config("Fruit")
	elseif kind == "Sword" then
		source = GameData.config("Sword")
	elseif kind == "Melee" then
		source = GameData.config("Melee")
	end
	local entry = classOf(source, name)
	if not entry and type(name) == "string" then
		entry = classOf(source, stripSuffixes(name))
	end
	if not entry then
		return {}
	end
	return entry.Skills or {}
end

local function cooldownValue(item, key)
	local LP = Players.LocalPlayer
	if not LP then
		return nil
	end
	local attrName = "CD_" .. tostring(item) .. "_" .. tostring(key)
	local v = LP:GetAttribute(attrName)
	if type(v) == "number" then
		return v
	end
	local character = LP.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		v = tool:GetAttribute(attrName)
		if type(v) == "number" then
			return v
		end
	end
	if character then
		v = character:GetAttribute(attrName)
		if type(v) == "number" then
			return v
		end
	end
	return nil
end

local SKILL_ATTR_NAMES = {
	Fruit = { "FruitName", "fruitName", "Fruit", "SkillInfo", "SkillName", "WeaponName" },
	Sword = { "Swordname", "SwordName", "swordName", "Sword", "SkillInfo", "SkillName", "WeaponName" },
	Melee = { "MeleeName", "meleeName", "Melee", "CombatName", "StyleName", "FightingStyle", "SkillInfo", "SkillName", "WeaponName" },
}

local function collectSkillCandidates(kind, tool)
	local candidates = {}
	local seen = {}
	local function push(value)
		if type(value) ~= "string" then
			return
		end
		local cleaned = trim(value)
		if cleaned == "" or seen[cleaned] then
			return
		end
		seen[cleaned] = true
		candidates[#candidates + 1] = cleaned
	end
	local function pushVariants(raw)
		if type(raw) ~= "string" then
			return
		end
		local trimmed = trim(raw)
		if trimmed == "" then
			return
		end
		push(trimmed)
		local stripped = stripSuffixes(trimmed)
		push(stripped)
		local noSpace = string.gsub(stripped, "%s+", "")
		push(noSpace)
		local noPrefix = string.gsub(stripped, "^GS_", "")
		push(noPrefix)
	end

	local attrNames = SKILL_ATTR_NAMES[kind] or {}
	for _, attrName in ipairs(attrNames) do
		local ok, value = pcall(function()
			return tool:GetAttribute(attrName)
		end)
		if ok and type(value) == "string" and value ~= "" then
			pushVariants(value)
		end
	end
	pushVariants(tool.Name)
	return candidates
end

-- the game's own per-tool skill metadata: ReplicatedStorage.<Kind>SkillInfo/<tool>
-- (resolveSword/resolveMelee/resolveFruit in the game's SkillPanel)
function GameData.skillEntry(kind, tool)
	if typeof(tool) ~= "Instance" then
		return nil
	end
	local folderName = kind == "Fruit" and "FruitSkillInfo"
		or (kind == "Sword" and "SwordSkillInfo" or "MeleeSkillInfo")
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	if not folder then
		return nil
	end

	local candidates = collectSkillCandidates(kind, tool)

	-- pass 1: exact name or exact Alias_<candidate> lookup
	for _, candidate in ipairs(candidates) do
		local entry = folder:FindFirstChild(candidate)
		if entry then
			return entry
		end
		local alias = folder:GetAttribute("Alias_" .. candidate)
		if type(alias) == "string" and alias ~= "" then
			entry = folder:FindFirstChild(alias)
			if entry then
				return entry
			end
			local chained = folder:GetAttribute("Alias_" .. alias)
			if type(chained) == "string" and chained ~= "" then
				entry = folder:FindFirstChild(chained)
				if entry then
					return entry
				end
			end
		end
	end

	-- pass 2: case-insensitive / punctuation-insensitive fallback across aliases and children
	local normCandidates = {}
	for _, candidate in ipairs(candidates) do
		local norm = normalizeKey(candidate)
		if norm ~= "" then
			normCandidates[norm] = true
		end
	end

	local okAttrs, attrs = pcall(function()
		return folder:GetAttributes()
	end)
	if okAttrs and type(attrs) == "table" then
		for attrName, targetName in pairs(attrs) do
			if type(attrName) == "string" and string.sub(attrName, 1, 6) == "Alias_" and type(targetName) == "string" then
				local aliasKey = normalizeKey(string.sub(attrName, 7))
				if normCandidates[aliasKey] then
					local entry = folder:FindFirstChild(targetName)
					if entry then
						return entry
					end
					normCandidates[normalizeKey(targetName)] = true
				end
			end
		end
	end

	for _, child in ipairs(folder:GetChildren()) do
		local childNorm = normalizeKey(child.Name)
		if normCandidates[childNorm] or normCandidates[normalizeKey(stripSuffixes(child.Name))] then
			return child
		end
	end

	return nil
end

function GameData.skillsForTool(kind, tool)
	local entry = GameData.skillEntry(kind, tool)
	local out = {}
	if not entry then
		return out
	end
	local keys = entry:GetAttribute("Keys")
	if type(keys) ~= "string" then
		return out
	end
	for _, key in ipairs(GameData.SKILL_KEYS) do
		if string.find(keys, key, 1, true) then
			out[key] = {
				Name = entry:GetAttribute("Name_" .. key) or key,
				Cooldown = entry:GetAttribute("CD_" .. key),
				Damage = entry:GetAttribute("Dmg_" .. key),
			}
		end
	end
	return out
end

function GameData.cooldownRemaining(item, key)
	local v = cooldownValue(item, key)
	if not v then
		return 0
	end
	-- replicated as an absolute server timestamp (compared to GetServerTimeNow,
	-- same as the game's SkillPanel does)
	return math.max(0, v - Workspace:GetServerTimeNow())
end

function GameData.skillRange(kind, name, key)
	local ranges = GameData.config("FruitSkillRange")
	if kind ~= "Fruit" or not ranges then
		return nil
	end
	local fruit = classOf(ranges, name)
	if not fruit and type(name) == "string" then
		fruit = classOf(ranges, stripSuffixes(name))
	end
	local entry = fruit and fruit[key]
	if type(entry) ~= "table" then
		return nil
	end
	return entry
end

function GameData.weaponMult(kind, name)
	local tiers = GameData.config("WeaponTiers")
	if not tiers then
		return 1
	end
	if kind == "Fruit" and type(tiers.FruitMult) == "function" then
		local ok, value = pcall(tiers.FruitMult, name)
		return ok and value or 1
	end
	if (kind == "Melee" or kind == "Sword") and type(tiers.StyleMult) == "function" then
		local ok, value = pcall(tiers.StyleMult, name)
		return ok and value or 1
	end
	return 1
end

function GameData.mapPoints()
	local cfg = GameData.config("MapPoints")
	if not cfg or type(cfg.Points) ~= "table" then
		return {}
	end
	return cfg.Points
end

function GameData.categories()
	local cfg = GameData.config("MapPoints")
	local rows = {}
	if cfg and type(cfg.Categories) == "table" then
		for key, value in pairs(cfg.Categories) do
			rows[#rows + 1] = {
				key = key,
				Name = value.Name or key,
				Order = value.Order or 99,
				Glyph = value.Glyph,
				Color = value.Color,
				Default = value.Default,
			}
		end
	end
	table.sort(rows, function(a, b)
		return a.Order < b.Order
	end)
	return rows
end

local PLAYER_ATTRS = {
	"Level", "Rebirth", "Race", "Bounty", "THB", "BusoLevel",
	"Pity", "PityMax", "PityTier", "InCombat", "InSafeZone", "InFairZone", "PvP",
}

function GameData.playerStats(player)
	local stats = {}
	if typeof(player) ~= "Instance" then
		return stats
	end
	for _, attr in ipairs(PLAYER_ATTRS) do
		local ok, value = pcall(function()
			return player:GetAttribute(attr)
		end)
		if ok and value ~= nil then
			stats[attr] = value
		end
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local bounty = leaderstats and leaderstats:FindFirstChild("Bounty")
	if bounty and bounty:IsA("IntValue") then
		stats.Bounty = bounty.Value
	end
	return stats
end

-- best-effort replica snapshot (client-readable store; read-only)
function GameData.replicaData()
	local replica = tryRequire(ReplicatedStorage:FindFirstChild("ReplicaClient"))
	local out = {}
	if type(replica) ~= "table" then
		return out, "ReplicaClient not readable"
	end
	local getReplicas = replica.GetReplicas
	if type(getReplicas) ~= "function" then
		return out, "ReplicaClient has no GetReplicas"
	end
	local ok, list = pcall(getReplicas, replica)
	if ok and type(list) == "table" then
		for _, rep in pairs(list) do
			if type(rep) == "table" and rep.Id then
				out[tostring(rep.Id)] = rep.Data or {}
			end
		end
	end
	return out, nil
end

return GameData