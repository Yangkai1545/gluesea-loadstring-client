-- gluesea gamedata mock (offline, luau CLI). Globals only, like decayclient mocks.

local __requireCount = 0
local __warns = {}

function warn(message)
	table.insert(__warns, tostring(message))
end

function typeof(value)
	if type(value) == "table" and value.__instance then
		return "Instance"
	end
	return type(value)
end

local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __instance = false }, Vector3)
end
Vector3.__add = function(a, b)
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
Vector3.__sub = function(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
Vector3.__tostring = function(a)
	return string.format("Vector3(%s, %s, %s)", a.X, a.Y, a.Z)
end

local function makeInstance(class, name, children, props)
	local self = {
		__instance = true,
		ClassName = class,
		Name = name or class,
		_children = {},
		_attrs = {},
		_props = props or {},
	}
	function self:IsA(query)
		if query == class then
			return true
		end
		if class == "ModuleScript" and query == "LuaSourceContainer" then
			return true
		end
		return false
	end
	function self:FindFirstChild(childName, recursive)
		for _, child in ipairs(self._children) do
			if child.Name == childName then
				return child
			end
		end
		if recursive then
			for _, child in ipairs(self._children) do
				local found = child:FindFirstChild(childName, true)
				if found then
					return found
				end
			end
		end
		return nil
	end
	function self:GetChildren()
		return self._children
	end
	function self:GetAttribute(attributeName)
		return self._attrs[attributeName]
	end
	function self:GetAttributes()
		local names = {}
		for key in pairs(self._attrs) do
			names[#names + 1] = key
		end
		return names
	end
	function self:GetFullName()
		return self.Name
	end
	for _, child in ipairs(children or {}) do
		table.insert(self._children, child)
		child.Parent = self
	end
	for key, value in pairs(props or {}) do
		self[key] = value
	end
	return self
end

-- require() stand-in for ModuleScript instances ---------------------------------
local realRequire = require
function require(module)
	if type(module) == "table" and module.__instance then
		__requireCount += 1
		local value = module.__value
		if value == nil then
			error("mock module has no __value: " .. tostring(module.Name))
		end
		return value
	end
	return realRequire(module)
end

-- game services -----------------------------------------------------------------
local Config = makeInstance("Folder", "Config")
local function addModule(name, value)
	local module = makeInstance("ModuleScript", name)
	module.__value = value
	table.insert(Config._children, module)
	module.Parent = Config
	return module
end

addModule("Fruit", {
	Goro = {
		DisplayName = "Goro Fruit",
		Skills = {
			Z = { Name = "Thunder Storm", RequiredStat = 1, Cooldown = 4 },
			X = { Name = "Flash Impact", RequiredStat = 35, Cooldown = 8 },
			C = { Name = "Lightning Ball", RequiredStat = 75, Cooldown = 16 },
		},
	},
	Yami = {
		DisplayName = "Yami Fruit",
		Skills = { Z = { Name = "Darkness Embrace", Cooldown = 6 } },
	},
})
addModule("Sword", {
	Yoru = {
		DisplayName = "Yoru",
		Skills = {
			Z = { Name = "Continue Slash", Cooldown = 1.5 },
			X = { Name = "WAVE", Cooldown = 2.5 },
		},
	},
})
addModule("Melee", {
	BlackLeg = {
		DisplayName = "BlackLeg",
		Skills = {
			Z = { Name = "Slam", Cooldown = 2 },
			X = { Name = "Kick", Cooldown = 7 },
		},
	},
})
addModule("MapPoints", {
	Categories = {
		Swords = { Order = 1, Name = "Swords", Glyph = "S", Default = true },
		Bosses = { Order = 8, Name = "Bosses", Glyph = "B", Default = false },
		Fruits = { Order = 3, Name = "Devil Fruits", Glyph = "D", Default = true },
	},
	Points = {
		{ Category = "Swords", Name = "Sword Shop", Detail = "1K$", Pos = Vector3.new(27, 8, 161) },
		{ Category = "Swords", Name = "Yoru", Detail = "12 Robux", Pos = Vector3.new(-87, 9, 207) },
		{ Category = "Bosses", Name = "Boss Island", Detail = "10 min", Pos = Vector3.new(-250, 10, 2550) },
		{ Category = "Fruits", Name = "Goro Altar", Detail = "?", Pos = Vector3.new(1, 2, 3) },
	},
})
addModule("FruitSkillRange", {
	Goro = {
		Z = { Shape = "Front", Range = 26, Radius = 18 },
		X = { Shape = "Target", Range = 65, Radius = 16 },
	},
})
addModule("WeaponTiers", {
	Fruit = { Goro = 1.6, Gura = 2 },
	Style = { BlackLeg = 1.4 },
	FruitMult = function(name)
		return (name == "Goro" and 1.6) or 1
	end,
	StyleMult = function(name)
		return (name == "BlackLeg" and 1.4) or 1
	end,
})
local NetworksTemplate = makeInstance("ModuleScript", "NetworksTemplate")
NetworksTemplate.__value = {
	Loaded = { types = { 5 } },
	Swim = { unreliable = true, types = { 7 } },
	SwordCast = { types = { 7 } },
}
local Networks = makeInstance("ModuleScript", "Networks")
Networks.__value = {
	Send = function() end,
	IsOnBoat = function() return false end,
}

local gomuInfo = makeInstance("Configuration", "Gomu")
gomuInfo._attrs = {
	Keys = "ZXC",
	Name_Z = "Gum Gum Pistol",
	CD_Z = 4,
	Dmg_Z = 40,
	Name_X = "Gum Gum Bazooka",
	CD_X = 8,
	Dmg_X = 55,
}
local FruitSkillInfo = makeInstance("Folder", "FruitSkillInfo", { gomuInfo })
local ReplicatedStorage = makeInstance("ReplicatedStorage", "ReplicatedStorage", { Config, NetworksTemplate, Networks, FruitSkillInfo })

local Player = makeInstance("Player", "Tester")
Player._attrs.Level = 4033
Player._attrs.Race = "Human"
Player._attrs.BusoLevel = 3
Player._attrs.PvP = true
local bounty = makeInstance("IntValue", "Bounty", {}, { Value = 12345 })
local leaderstats = makeInstance("Folder", "leaderstats", { bounty })
Player._children = {}
table.insert(Player._children, leaderstats)
leaderstats.Parent = Player

local Players = {
	LocalPlayer = Player,
	GetPlayers = function()
		return { Player }
	end,
}

local Workspace = makeInstance("Workspace", "Workspace")
Workspace.GetServerTimeNow = function()
	return 1000
end

local game = {
	PlaceId = 120105249098353,
	GetService = function(_, serviceName)
		if serviceName == "Players" then
			return Players
		elseif serviceName == "ReplicatedStorage" then
			return ReplicatedStorage
		elseif serviceName == "Workspace" then
			return Workspace
		end
		return makeInstance("Service", serviceName)
	end,
}

local Context = {
	__requireCount = __requireCount,
	__warns = __warns,
	Config = Config,
	FruitSkillInfo = FruitSkillInfo,
	Player = Player,
	PlayerRef = nil,
	ReplicatedStorage = ReplicatedStorage,
	Workspace = Workspace,
	bounty = bounty,
}
