-- gluesea main smoke mock (offline, luau CLI). Globals only.
-- Provides just enough Roblox surface for main.lua + gamedata.lua to run.

local wrote = {}
local sendLog = {}
local invoked = {}
local notifyLog = {}

function warn(message) end

task = {
	defer = function(fn, ...)
		fn(...)
	end,
	spawn = function(fn, ...)
		fn(...)
	end,
	delay = function(_, fn, ...)
		fn(...)
	end,
	wait = function()
		return 0
	end,
}

local realRequire = require
function require(module)
	if type(module) == "table" and module.__instance then
		return module.__value
	end
	return realRequire(module)
end

function typeof(value)
	if type(value) == "table" and value.__instance then
		return "Instance"
	end
	return type(value)
end

-- Vector3 ---------------------------------------------------------------------
local Vector3 = {}
Vector3.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
	end
	return nil
end
function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector3)
end
Vector3.__add = function(a, b)
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
Vector3.__sub = function(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
Vector3.__mul = function(a, b)
	if type(b) == "number" then
		return Vector3.new(a.X * b, a.Y * b, a.Z * b)
	end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

local Vector2 = {}
Vector2.__index = Vector2
function Vector2.new(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, Vector2)
end
function Vector2.fromScale(x, y)
	return Vector2.new(x, y)
end

local UDim = { new = function(scale, offset) return { Scale = scale, Offset = offset } end }
local UDim2 = {
	fromOffset = function(x, y) return { X = x, Y = y } end,
	fromScale = function(x, y) return { X = x, Y = y } end,
	new = function(xs, xo, ys, yo) return { xs = xs, xo = xo, ys = ys, yo = yo } end,
}
local CFrame = {
	new = function(position)
		return { Position = position, __cframe = true }
	end,
}
local Color3 = {
	fromHex = function(hex) return { Hex = hex } end,
	fromRGB = function(r, g, b) return { R = r, G = g, B = b } end,
}
local UserInputServiceStub = { IsKeyDown = function() return false end }
local Enum = {
	Font = { GothamBold = "GothamBold", Gotham = "Gotham" },
	HighlightDepthMode = { AlwaysOnTop = "AlwaysOnTop" },
	ZIndexBehavior = { Sibling = "Sibling" },
	TextXAlignment = { Right = "Right", Left = "Left" },
	AutomaticSize = { Y = "Y" },
	SortOrder = { LayoutOrder = "LayoutOrder" },
	EasingStyle = { Quad = "Quad" },
	EasingDirection = { Out = "Out" },
	UserInputType = { MouseButton1 = "MouseButton1" },
}

-- signals ---------------------------------------------------------------------
local function newSignal()
	local handlers = {}
	local signal = {}
	function signal:Connect(fn)
		table.insert(handlers, fn)
		local connection = {}
		function connection:Disconnect()
			for index, handler in ipairs(handlers) do
				if handler == fn then
					table.remove(handlers, index)
					break
				end
			end
		end
		return connection
	end
	function signal:Fire(...)
		for _, handler in ipairs({ table.unpack(handlers) }) do
			handler(...)
		end
	end
	function signal:Wait()
		return nil
	end
	return signal
end

-- instances -------------------------------------------------------------------
local instanceCount = 0
local function newInstance(class)
	instanceCount += 1
	local self = {
		__instance = true,
		ClassName = class,
		Name = class,
		_children = {},
		_attrs = {},
		_destroyed = false,
		Enabled = true,
		ChildAdded = newSignal(),
	}
	function self:IsA(query)
		if query == class then
			return true
		end
		if (class == "Part" or class == "MeshPart" or class == "UnionOperation") and query == "BasePart" then
			return true
		end
		if (class == "Model" or class == "Player" or class == "Tool" or class == "Folder") and query == "Instance" then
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
	function self:FindFirstChildOfClass(wanted)
		for _, child in ipairs(self._children) do
			if child.ClassName == wanted then
				return child
			end
		end
		return nil
	end
	function self:GetChildren()
		return self._children
	end
	function self:GetDescendants()
		local out = {}
		for _, child in ipairs(self._children) do
			table.insert(out, child)
			for _, grandchild in ipairs(child:GetDescendants()) do
				table.insert(out, grandchild)
			end
		end
		return out
	end
	function self:GetAttribute(name)
		return self._attrs[name]
	end
	function self:GetAttributeChangedSignal(name)
		self._attrSignals = self._attrSignals or {}
		local signal = self._attrSignals[name]
		if not signal then
			signal = newSignal()
			self._attrSignals[name] = signal
		end
		return signal
	end
	function self:SetAttribute(name, value)
		self._attrs[name] = value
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
	function self:GetPivot()
		return CFrame.new(self.Position or Vector3.new())
	end
	function self:WaitForChild(childName)
		return self:FindFirstChild(childName)
	end
	function self:Destroy()
		self._destroyed = true
		local parent = rawget(self, "_parent")
		if parent then
			for index, child in ipairs(parent._children) do
				if child == self then
					table.remove(parent._children, index)
					break
				end
			end
		end
		self.Parent = nil
	end
	function self:HasTag()
		return false
	end
	setmetatable(self, {
		__index = function(t, key)
			if key == "Parent" then
				return rawget(t, "_parent")
			end
			return nil
		end,
		__newindex = function(t, key, value)
			if key == "Parent" then
				local old = rawget(t, "_parent")
				if old then
					for index, child in ipairs(old._children) do
						if child == t then
							table.remove(old._children, index)
							break
						end
					end
				end
				rawset(t, "_parent", value)
				if value and rawget(value, "_children") then
					table.insert(value._children, t)
				end
				return
			end
			rawset(t, key, value)
		end,
	})
	return self
end

local Instance = {
	new = newInstance,
}
local function attach(parent, child)
	child.Parent = parent
	return child
end

-- UI library stub --------------------------------------------------------------
local registry = { toggles = {}, sliders = {}, lists = {}, buttons = {}, accordions = {}, radars = {}, labels = {}, searches = {}, tabs = {}, notifications = {} }

local function makeTab(name)
	local tab = { Name = name, Class = "Tab" }
	function tab:AddToggle(opts)
		local control = { Name = opts.Name, Value = opts.Default == true, Callback = opts.Callback, Class = "Toggle" }
		function control:Get() return self.Value end
		function control:Set(value)
			self.Value = value
			if self.Callback then
				self.Callback(value)
			end
		end
		table.insert(registry.toggles, control)
		return control
	end
	function tab:AddSlider(opts)
		local control = { Name = opts.Name, Value = opts.Default or 0, Callback = opts.Callback, Class = "Slider", Min = opts.Min, Max = opts.Max }
		function control:Get() return self.Value end
		function control:Set(value)
			self.Value = value
			if self.Callback then
				self.Callback(value)
			end
		end
		table.insert(registry.sliders, control)
		return control
	end
	function tab:AddAccordion(opts)
		local control = { Name = opts.Name, Value = opts.Default or (opts.Options or {})[1], Callback = opts.Callback, Options = opts.Options, Class = "Accordion" }
		function control:Get() return self.Value end
		function control:Set(value)
			self.Value = value
			if self.Callback then
				self.Callback(value)
			end
		end
		table.insert(registry.accordions, control)
		return control
	end
	function tab:AddButton(opts)
		local control = { Name = opts.Name, Callback = opts.Callback, Class = "Button" }
		function control:Click()
			if self.Callback then
				self.Callback()
			end
		end
		table.insert(registry.buttons, control)
		return control
	end
	function tab:AddLabel(opts)
		local control = { Name = opts.Name, Text = opts.Text, Class = "Label" }
		function control:Set(text) self.Text = text end
		table.insert(registry.labels, control)
		return control
	end
	function tab:AddList(opts)
		local control = { Title = opts.Title, Rows = {}, OnClick = opts.OnClick, Class = "List", MaxRows = opts.MaxRows }
		function control:SetRows(rows)
			self.Rows = rows or {}
		end
		function control:ClickRow(index)
			if self.OnClick then
				self.OnClick(self.Rows[index], index)
			end
		end
		table.insert(registry.lists, control)
		return control
	end
	function tab:AddRadar(opts)
		local control = { Title = opts.Title, Markers = {}, Class = "Radar" }
		function control:SetMarkers(markers) self.Markers = markers or {} end
		function control:SetRange(text) self.Range = text end
		function control:SetBackground() end
		table.insert(registry.radars, control)
		return control
	end
	function tab:AddSearchBar(opts)
		local control = { Title = opts.Title, Callback = opts.Callback, Class = "Search" }
		function control:Type(text)
			if self.Callback then
				self.Callback(text)
			end
		end
		table.insert(registry.searches, control)
		return control
	end
	table.insert(registry.tabs, tab)
	return tab
end

local Library = {}
function Library:CreateWindow(opts)
	local window = { Title = opts.Title, Class = "Window" }
	function window:AddTab(opts2)
		return makeTab(opts2.Name)
	end
	function window:Notify(opts2)
		table.insert(registry.notifications, opts2)
	end
	function window:Toggle() end
	function window:Destroy()
		self.Destroyed = true
	end
	return window
end

-- game services -----------------------------------------------------------------
local Config = newInstance("Folder")
Config.Name = "Config"
local function addModule(name, value)
	local module = newInstance("ModuleScript")
	module.Name = name
	module.__value = value
	attach(Config, module)
	return module
end

addModule("Fruit", {
	Goro = { DisplayName = "Goro Fruit", Skills = {
		Z = { Name = "Thunder Storm", Cooldown = 4 },
		X = { Name = "Flash Impact", Cooldown = 8 },
	} },
})
addModule("Sword", {
	Yoru = { DisplayName = "Yoru", Skills = {
		Z = { Name = "Continue Slash", Cooldown = 1.5 },
		X = { Name = "WAVE", Cooldown = 2.5 },
	} },
})
addModule("Melee", {
	BlackLeg = { DisplayName = "BlackLeg", Skills = {
		Z = { Name = "Slam", Cooldown = 2 },
	} },
})
addModule("MapPoints", {
	Categories = {
		Swords = { Order = 1, Name = "Swords", Glyph = "S" },
		Bosses = { Order = 8, Name = "Bosses", Glyph = "B" },
	},
	Points = {
		{ Category = "Swords", Name = "Sword Shop", Detail = "1K$", Pos = Vector3.new(27, 8, 161) },
		{ Category = "Bosses", Name = "Boss Island", Detail = "10 min", Pos = Vector3.new(-250, 10, 2550) },
	},
})
addModule("FruitSkillRange", {
	Goro = { Z = { Shape = "Front", Range = 26, Radius = 18 } },
})
addModule("WeaponTiers", {
	Fruit = { Goro = 1.6 },
	Style = { BlackLeg = 1.4 },
	FruitMult = function(name) return name == "Goro" and 1.6 or 1 end,
	StyleMult = function(name) return name == "BlackLeg" and 1.4 or 1 end,
})
local template = newInstance("ModuleScript")
template.Name = "NetworksTemplate"
template.__value = {
	Loaded = { types = { 5 } },
	Swim = { unreliable = true, types = { 7 } },
	SwordCast = { types = { 7 } },
}
local Networks = newInstance("ModuleScript")
Networks.Name = "Networks"
Networks.__value = {
	Send = function(channel, payload)
		table.insert(sendLog, { channel = channel, payload = payload })
	end,
	IsOnBoat = function() return false end,
}

local ReplicatedStorage = newInstance("ReplicatedStorage")
ReplicatedStorage.Name = "ReplicatedStorage"
attach(ReplicatedStorage, Config)
attach(ReplicatedStorage, template)
attach(ReplicatedStorage, Networks)

-- remotes -----------------------------------------------------------------------
local remotes = newInstance("Folder")
remotes.Name = "Remotes"
local serverFolder = newInstance("Folder")
serverFolder.Name = "ServerListRemotes"
local getServers = newInstance("RemoteFunction")
getServers.Name = "GetServers"
getServers.InvokeServer = function()
	invoked.GetServers = true
	return { Servers = {
		jobA = { JobId = "jobA", Players = 10, MaxPlayers = 20, Region = "sg" },
		jobB = { JobId = "jobB", Players = 4, MaxPlayers = 20, Region = "us" },
	} }
end
local joinServer = newInstance("RemoteFunction")
joinServer.Name = "JoinServer"
joinServer.InvokeServer = function(_, jobId)
	invoked.JoinServer = jobId
	return true, "ok"
end
attach(serverFolder, getServers)
attach(serverFolder, joinServer)
attach(remotes, serverFolder)
attach(ReplicatedStorage, remotes)

local InvokeServer = function(self, ...)
	return self.InvokeServer(self, ...)
end

-- characters and world ------------------------------------------------------------
local HumanoidRootPart = newInstance("Part")
HumanoidRootPart.Name = "HumanoidRootPart"
HumanoidRootPart.Position = Vector3.new(0, 5, 0)
HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position)
HumanoidRootPart.CanCollide = true

local Humanoid = newInstance("Humanoid")
Humanoid.Name = "Humanoid"
Humanoid.Health = 100
Humanoid.MaxHealth = 100

local Character = newInstance("Model")
Character.Name = "Tester"
attach(Character, HumanoidRootPart)
attach(Character, Humanoid)

local swordTool = newInstance("Tool")
swordTool.Name = "Yoru"
swordTool._attrs.IsSword = true
attach(Character, swordTool)
swordTool.Parent = Character

local Player = newInstance("Player")
Player.Name = "Tester"
Player.DisplayName = "Tester"
Player.Character = Character
Player._attrs.Level = 100
Player._attrs.Race = "Human"
local bounty = newInstance("IntValue")
bounty.Name = "Bounty"
bounty.Value = 5000
bounty.IsA = function(self, query) return query == "IntValue" end
local leaderstats = newInstance("Folder")
leaderstats.Name = "leaderstats"
attach(leaderstats, bounty)
attach(Player, leaderstats)

-- enemy player ---------------------------------------------------------------
local enemyRoot = newInstance("Part")
enemyRoot.Name = "HumanoidRootPart"
enemyRoot.Position = Vector3.new(0, 5, 30)
local enemyHumanoid = newInstance("Humanoid")
enemyHumanoid.Health = 100
enemyHumanoid.MaxHealth = 100
local enemyCharacter = newInstance("Model")
enemyCharacter.Name = "Enemy"
attach(enemyCharacter, enemyRoot)
attach(enemyCharacter, enemyHumanoid)
local Enemy = newInstance("Player")
Enemy.Name = "Enemy"
Enemy.DisplayName = "Enemy"
Enemy.Character = enemyCharacter
Enemy._attrs.Level = 250
Enemy._attrs.Race = "Fishman"
local enemyBounty = newInstance("IntValue")
enemyBounty.Name = "Bounty"
enemyBounty.Value = 900
local enemyLeaderstats = newInstance("Folder")
enemyLeaderstats.Name = "leaderstats"
attach(enemyLeaderstats, enemyBounty)
attach(Enemy, enemyLeaderstats)

local PlayerGui = newInstance("PlayerGui")
PlayerGui.Name = "PlayerGui"
attach(Player, PlayerGui)

local Players = newInstance("Players")
Players.Name = "Players"
Players.LocalPlayer = Player
Players.PlayerAdded = newSignal()
Players.PlayerRemoving = newSignal()
Players.GetPlayers = function() return { Player, Enemy } end
Player.CharacterAdded = newSignal()

local Map = newInstance("Folder")
Map.Name = "Map"
local Monsters = newInstance("Folder")
Monsters.Name = "Monsters"
local monster = newInstance("Model")
monster.Name = "Bandit [ Lv 1 ]"
local monsterRoot = newInstance("Part")
monsterRoot.Name = "HumanoidRootPart"
monsterRoot.Position = Vector3.new(10, 5, 0)
local monsterHumanoid = newInstance("Humanoid")
monsterHumanoid.Health = 50
monsterHumanoid.MaxHealth = 50
attach(monster, monsterRoot)
attach(monster, monsterHumanoid)
attach(Monsters, monster)
attach(Map, Monsters)

local SpawnedFruits = newInstance("Folder")
SpawnedFruits.Name = "SpawnedFruits"
local fruitPart = newInstance("Part")
fruitPart.Name = "Goro Fruit"
fruitPart.Position = Vector3.new(0, 5, 20)
attach(SpawnedFruits, fruitPart)
attach(Map, SpawnedFruits)

local QuestNpc = newInstance("Folder")
QuestNpc.Name = "QuestNpc"
local npc = newInstance("Model")
npc.Name = "Guide"
local npcRoot = newInstance("Part")
npcRoot.Name = "HumanoidRootPart"
npcRoot.Position = Vector3.new(-20, 5, 0)
attach(npc, npcRoot)
attach(QuestNpc, npc)
attach(Map, QuestNpc)

local WorldNpc = newInstance("Folder")
WorldNpc.Name = "WorldNpc"
attach(Map, WorldNpc)
local MapNpc = newInstance("Folder")
MapNpc.Name = "MapNpc"
attach(Map, MapNpc)

local Workspace = newInstance("Workspace")
Workspace.Name = "Workspace"
attach(Workspace, Map)
Workspace.GetServerTimeNow = function() return 1000 end

local Lighting = newInstance("Lighting")
Lighting.Name = "Lighting"
Lighting.Brightness = 1
Lighting.ClockTime = 14
Lighting.Ambient = Color3.fromRGB(0, 0, 0)
Lighting.OutdoorAmbient = Color3.fromRGB(0, 0, 0)
Lighting.FogEnd = 1000
Lighting.GlobalShadows = true

local RunService = newInstance("RunService")
RunService.Name = "RunService"
RunService.Heartbeat = newSignal()

local Stats = newInstance("Stats")
local CollectionService = newInstance("CollectionService")
CollectionService.GetTagged = function() return {} end
local TeleportService = newInstance("TeleportService")
TeleportService.Teleport = function() end

local HttpService = {
	JSONEncode = function(_, value) return "{}" end,
	JSONDecode = function(_, text) return {} end,
}

local CoreGui = newInstance("CoreGui")
CoreGui.Name = "CoreGui"

local game = {
	PlaceId = 120105249098353,
	GetService = function(_, serviceName)
		if serviceName == "Players" then return Players end
		if serviceName == "ReplicatedStorage" then return ReplicatedStorage end
		if serviceName == "Workspace" then return Workspace end
		if serviceName == "Lighting" then return Lighting end
		if serviceName == "RunService" then return RunService end
		if serviceName == "Stats" then return Stats end
		if serviceName == "CollectionService" then return CollectionService end
		if serviceName == "TeleportService" then return TeleportService end
		if serviceName == "HttpService" then return HttpService end
		if serviceName == "CoreGui" then return CoreGui end
		if serviceName == "UserInputService" then return UserInputServiceStub end
		return newInstance(serviceName)
	end,
}

-- executor surface ---------------------------------------------------------------
local genvTable = {}
function getgenv() return genvTable end
function gethui() return CoreGui end

function writefile(path, contents) wrote[path] = contents end
function readfile(path) return wrote[path] or "" end
function isfile(path) return wrote[path] ~= nil end
function isfolder() return true end
function makefolder() end
function loadstring() return function() end end

local Context = {
	game = game,
	Instance = Instance,
	Vector3 = Vector3,
	Vector2 = Vector2,
	UDim = UDim,
	UDim2 = UDim2,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	UserInputService = UserInputServiceStub,
	Players = Players,
	Player = Player,
	Character = Character,
	Workspace = Workspace,
	ReplicatedStorage = ReplicatedStorage,
	Lighting = Lighting,
	RunService = RunService,
	CoreGui = CoreGui,
	Map = Map,
	Monsters = Monsters,
	Monster = monster,
	SpawnedFruits = SpawnedFruits,
	FruitPart = fruitPart,
	QuestNpc = QuestNpc,
	Npc = npc,
	RemoteGetServers = getServers,
	RemoteJoinServer = joinServer,
	SendLog = sendLog,
	Invoked = invoked,
	Wrote = wrote,
	Library = Library,
	Registry = registry,
	Genv = genvTable,
	Notifies = notifyLog,
	HumanoidRootPart = HumanoidRootPart,
	Enemy = Enemy,
	EnemyRoot = enemyRoot,
}

-- aliases for the assert chunk
local Registry = Context.Registry
local SendLog = Context.SendLog
local Invoked = Context.Invoked
local Wrote = Context.Wrote
local Genv = Context.Genv
