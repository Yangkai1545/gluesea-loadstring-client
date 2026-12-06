--!nonstrict
--[[
	gluesea client -- main client script
	Game: PlaceId 120105249098353 ("Glue sea 4.9")
	Everything client-side: ESP, teleport, combat automation, utility, intel.
	No server code assumptions: every remote call is documented in docs/survey/.
]]

local CONFIG = {
	PANEL_NAME = "gluesea",
	PANEL_SUBTITLE = "one piece client",
	SAVE_FILE = "gluesea/config.json",
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
if LocalPlayer == nil then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

local genv = getgenv
local previous = genv and genv().GlueSeaClient
if previous and type(previous.Unload) == "function" then
	pcall(previous.Unload)
end

local Library = (genv and genv().GlueSeaUiLib) or nil
local GameData = (genv and genv().GlueSeaData) or nil
local Feed = (genv and genv().GlueSeaFeed) or nil
if type(Library) ~= "table" or type(GameData) ~= "table" then
	error("[gluesea] bootstrap did not provide ui_lib/gamedata", 0)
end

local Networks = GameData.networks()
local function send(channel, payload)
	if type(Networks) ~= "table" or type(Networks.Send) ~= "function" then
		return false, "Networks module unavailable"
	end
	local ok, err = pcall(Networks.Send, channel, payload)
	return ok, err
end

-- theme mirrors ui_lib --------------------------------------------------------
local COLORS = {
	player = Color3.fromHex("#EF4444"),
	monster = Color3.fromHex("#818CF8"),
	fruit = Color3.fromHex("#22C55E"),
	npc = Color3.fromHex("#FFCA2A"),
	boat = Color3.fromHex("#38BDF8"),
	text = Color3.fromHex("#F4F4F6"),
	muted = Color3.fromHex("#B4B8CC"),
}

local State = {
	esp = {},          -- [Instance] = { billboard = BillboardGui, highlight = Highlight, kind = string }
	miscHighlights = {},
	connections = {},
	uiHidden = {},
	lightingBackup = nil,
	noclip = false,
	lastAttack = 0,
	dirty = false,
	forceCast = false,
	combat = { tool = "-", kind = "-", info = "-", gate = "-", target = "-", ready = "-", last = "-", err = "-", net = "-", hit = "-" },
	cast = { queue = {}, localUntil = {}, target = nil, targetAt = 0, nextAt = 0, probe = nil },
	flyBody = nil,
}

local Options = {
	-- visuals
	espEnabled = true,
	playerEsp = true,
	monsterEsp = true,
	monsterMinLv = 0,
	monsterMaxLv = 4200,
	fruitEsp = true,
	npcEsp = true,
	boatEsp = false,
	highlight = true,
	tracer = false,
	espDistance = 900,
	-- world
	teleportOffset = true,
	fullbright = false,
	noclip = false,
	-- combat
	autoAttack = false,
	attackPlayers = false,
	attackMonsters = true,
	attackRange = 45,
	attackMode = "Auto",
	attackPriority = "Closest",
	attackKeys = "Auto",
	comboLength = 4,
	comboDelayMs = 90,
	useM1 = false,
	m1Interval = 0.35,
	autoEquip = true,
	fly = false,
	flySpeed = 60,
	autoTravel = false,
	travelRange = 300,
	-- utility
	hideGameUi = false,
	lowSpec = false,
}

-------------------------------------------------------------------------------
-- config persistence
-------------------------------------------------------------------------------
local function encode(value)
	local ok, out = pcall(HttpService.JSONEncode, HttpService, value)
	return ok and out or nil
end

local function decode(text)
	local ok, out = pcall(HttpService.JSONDecode, HttpService, text)
	return ok and out or nil
end

local function saveConfig()
	if type(writefile) ~= "function" then
		return
	end
	local data = encode(Options)
	if not data then
		return
	end
	pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("gluesea") then
			makefolder("gluesea")
		end
		writefile(CONFIG.SAVE_FILE, data)
	end)
end

local function loadConfig()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then
		return
	end
	pcall(function()
		if isfile(CONFIG.SAVE_FILE) then
			local parsed = decode(readfile(CONFIG.SAVE_FILE))
			if type(parsed) == "table" then
				for key, value in pairs(parsed) do
					if Options[key] ~= nil and type(value) == type(Options[key]) then
						Options[key] = value
					end
				end
			end
		end
	end)
end

loadConfig()

local function bind(instance, signal, handler)
	local connection = instance[signal]:Connect(handler)
	State.connections[#State.connections + 1] = connection
	return connection
end

-------------------------------------------------------------------------------
-- UI shell
-------------------------------------------------------------------------------
-- host ScreenGui: ui_lib only creates a ScreenGui object, it does not parent it
-- (createWindow's Parent must be supplied by the caller)
local function createHostGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = CONFIG.PANEL_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 250
	-- PlayerGui first: it always renders for the local player. gethui()/CoreGui
	-- containers differ per executor and can sit inside a hidden folder.
	local ok = pcall(function()
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end)
	if not ok or gui.Parent == nil then
		pcall(function()
			gui.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
		end)
	end
	return gui
end

local hostGui = createHostGui()
local Window = Library:CreateWindow({
	Title = CONFIG.PANEL_NAME,
	Subtitle = CONFIG.PANEL_SUBTITLE,
	Parent = hostGui,
})
print(string.format("[gluesea] ui ready (place %s, host %s) - F2 toggles", tostring(game.PlaceId), hostGui:GetFullName()))

local VisualsTab = Window:AddTab({ Name = "Visuals", Icon = "Eye" })
local WorldTab = Window:AddTab({ Name = "World", Icon = "Map" })
local CombatTab = Window:AddTab({ Name = "Combat", Icon = "Crosshair" })
local UtilityTab = Window:AddTab({ Name = "Utility", Icon = "Settings" })
local IntelTab = Window:AddTab({ Name = "Intel", Icon = "Activity" })

local function toggle(tab, name, key, callback)
	local control = tab:AddToggle({
		Name = name,
		Default = Options[key] == true,
		Callback = function(value)
			Options[key] = value
			saveConfig()
			if callback then
				callback(value)
			end
		end,
	})
	return control
end

local function slider(tab, name, key, min, max, step, suffix, callback)
	local control = tab:AddSlider({
		Name = name,
		Min = min,
		Max = max,
		Step = step,
		Default = Options[key] or min,
		Suffix = suffix,
		Callback = function(value)
			Options[key] = value
			saveConfig()
			if callback then
				callback(value)
			end
		end,
	})
	return control
end

-------------------------------------------------------------------------------
-- ESP core
-------------------------------------------------------------------------------
local espGui = Instance.new("ScreenGui")
espGui.Name = "GlueSeaESP"
espGui.ResetOnSpawn = false
espGui.IgnoreGuiInset = true
espGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
do
	local parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	local ok = pcall(function()
		espGui.Parent = parent
	end)
	if not ok then
		espGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

local function newBillboard(adornee, kind, title)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GlueSea_" .. kind
	billboard.Adornee = adornee
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Size = UDim2.fromOffset(190, 40)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	billboard.MaxDistance = Options.espDistance * 3.5
	billboard.Parent = espGui

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Title"
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 13
	nameLabel.TextColor3 = COLORS[kind] or COLORS.text
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Text = title or ""
	nameLabel.Parent = billboard

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Name = "Info"
	infoLabel.BackgroundTransparency = 1
	infoLabel.Position = UDim2.fromOffset(0, 16)
	infoLabel.Size = UDim2.new(1, 0, 0, 14)
	infoLabel.Font = Enum.Font.Gotham
	infoLabel.TextSize = 11
	infoLabel.TextColor3 = COLORS.muted
	infoLabel.TextStrokeTransparency = 0.4
	infoLabel.Text = ""
	infoLabel.Parent = billboard

	return billboard, nameLabel, infoLabel
end

local function addHighlight(target, kind)
	if not Options.highlight or not target or not target.Parent then
		return nil
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = "GlueSeaHL"
	highlight.Adornee = target
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillColor = COLORS[kind] or COLORS.text
	highlight.FillTransparency = 0.78
	highlight.OutlineColor = COLORS[kind] or COLORS.text
	highlight.OutlineTransparency = 0.25
	highlight.Parent = espGui
	return highlight
end

local function removeEsp(instance)
	local entry = State.esp[instance]
	if entry then
		pcall(function()
			if entry.billboard then
				entry.billboard:Destroy()
			end
			if entry.highlight then
				entry.highlight:Destroy()
			end
		end)
		State.esp[instance] = nil
	end
end

local function clearAllEsp()
	for instance in pairs(State.esp) do
		removeEsp(instance)
	end
end

local function applyEsp(instance, adornee, kind, title, info)
	if not instance or not adornee then
		return
	end
	local entry = State.esp[instance]
	if not entry then
		local billboard, titleLabel, infoLabel = newBillboard(adornee, kind, title)
		entry = {
			billboard = billboard,
			title = titleLabel,
			info = infoLabel,
			highlight = addHighlight(instance, kind),
			kind = kind,
		}
		State.esp[instance] = entry
	end
	entry.billboard.Adornee = adornee
	entry.billboard.MaxDistance = Options.espDistance * 3.5
	entry.title.Text = title or ""
	entry.info.Text = info or ""
end

local function positionOf(instance)
	if not instance then
		return nil
	end
	if instance:IsA("BasePart") then
		return instance.Position
	end
	local root = instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChild("Head")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	if instance:IsA("Model") then
		local ok, pivot = pcall(function()
			return instance:GetPivot().Position
		end)
		return ok and pivot or nil
	end
	return nil
end

local function myPosition()
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

local function healthText(humanoid)
	if not humanoid then
		return "HP ?"
	end
	return string.format("HP %d/%d", math.floor(humanoid.Health + 0.5), math.floor(humanoid.MaxHealth + 0.5))
end

local function heldFruit(character)
	if not character then
		return nil
	end
	local names = {}
	for _, tool in ipairs(character:GetChildren()) do
		if tool:IsA("Tool") then
			local fruit = tool:GetAttribute("FruitName")
			if type(fruit) == "string" and fruit ~= "" then
				names[#names + 1] = fruit
			end
		end
	end
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		-- keep list cheap: only character tools matter for ESP on others
	end
	return #names > 0 and table.concat(names, ", ") or nil
end

local function playerInfo(player, distance)
	local stats = GameData.playerStats(player)
	local bits = {}
	bits[#bits + 1] = string.format("%.0fm", distance)
	if stats.Level then
		bits[#bits + 1] = "Lv " .. tostring(stats.Level)
	end
	if stats.Race then
		bits[#bits + 1] = tostring(stats.Race)
	end
	if stats.Bounty then
		bits[#bits + 1] = "$" .. tostring(stats.Bounty)
	end
	if stats.BusoLevel and stats.BusoLevel > 0 then
		bits[#bits + 1] = "Buso " .. tostring(stats.BusoLevel)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		bits[#bits + 1] = healthText(humanoid)
	end
	local fruit = heldFruit(character)
	if fruit then
		bits[#bits + 1] = fruit
	end
	return table.concat(bits, "  ")
end

local function updatePlayers(myPos)
	if not (Options.espEnabled and Options.playerEsp) then
		return
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head"))
			if humanoid and humanoid.Health > 0 and root then
				local distance = GameData.meters((root.Position - myPos).Magnitude)
				if distance <= Options.espDistance then
					local name = player.DisplayName ~= "" and player.DisplayName or player.Name
					applyEsp(character, root, "player", string.upper(name), playerInfo(player, distance))
				else
					removeEsp(character)
				end
			elseif character then
				removeEsp(character)
			end
		end
	end
end

local function updateMonsters(myPos)
	local map = Workspace:FindFirstChild("Map")
	local monsters = map and map:FindFirstChild("Monsters")
	if not (Options.espEnabled and Options.monsterEsp) then
		return
	end
	if not monsters then
		return
	end
	for _, model in ipairs(monsters:GetChildren()) do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
		if humanoid and root and humanoid.Health > 0 then
			local base, level = GameData.parseMonster(model.Name)
			level = level or 0
			if level >= Options.monsterMinLv and level <= Options.monsterMaxLv then
				local distance = GameData.meters((root.Position - myPos).Magnitude)
				if distance <= Options.espDistance then
					local sleeping = model:GetAttribute("AISleep") == true and " zZ" or ""
					applyEsp(
						model,
						root,
						"monster",
						string.format("%s [Lv %d]", base, level),
						string.format("%s  %.0fm%s", healthText(humanoid), distance, sleeping)
					)
				else
					removeEsp(model)
				end
			else
				removeEsp(model)
			end
		else
			removeEsp(model)
		end
	end
end

local function updateFruits(myPos)
	local map = Workspace:FindFirstChild("Map")
	local fruits = map and map:FindFirstChild("SpawnedFruits")
	if not (Options.espEnabled and Options.fruitEsp) then
		return
	end
	if not fruits then
		return
	end
	for _, object in ipairs(fruits:GetChildren()) do
		local position = positionOf(object)
		if position then
			local distance = GameData.meters((position - myPos).Magnitude)
			if distance <= Options.espDistance then
				local display = (string.gsub(object.Name, " Fruit$", ""))
				applyEsp(object, object, "fruit", display .. " Fruit", string.format("%.0fm", distance))
			else
				removeEsp(object)
			end
		end
	end
end

local function updateNpcs(myPos)
	if not (Options.espEnabled and Options.npcEsp) then
		return
	end
	local map = Workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, folderName in ipairs({ "QuestNpc", "WorldNpc", "MapNpc" }) do
		local folder = map:FindFirstChild(folderName)
		if folder then
			for _, model in ipairs(folder:GetChildren()) do
				local position = positionOf(model)
				if position then
					local distance = GameData.meters((position - myPos).Magnitude)
					if distance <= Options.espDistance then
						applyEsp(model, model, "npc", model.Name, string.format("%.0fm  %s", distance, folderName))
					else
						removeEsp(model)
					end
				end
			end
		end
	end
end

local CollectionService = game:GetService("CollectionService")

local function updateBoats(myPos)
	if not (Options.espEnabled and Options.boatEsp) then
		return
	end
	local tagged = CollectionService:GetTagged("BoatVehicle")
	for _, object in ipairs(tagged) do
		if object:IsA("Model") then
			local position = positionOf(object)
			if position then
				local distance = GameData.meters((position - myPos).Magnitude)
				if distance <= Options.espDistance then
					applyEsp(object, object, "boat", object.Name, string.format("%.0fm", distance))
				else
					removeEsp(object)
				end
			end
		end
	end
end

local function updateEsp()
	local myPos = myPosition()
	if not myPos then
		clearAllEsp()
		return
	end
	if not Options.espEnabled then
		clearAllEsp()
		return
	end
	-- sweep stale entries (dead/respawned targets)
	for instance, entry in pairs(State.esp) do
		if instance.Parent == nil or (entry.billboard and entry.billboard.Adornee == nil) then
			removeEsp(instance)
		end
	end
	updatePlayers(myPos)
	updateMonsters(myPos)
	updateFruits(myPos)
	updateNpcs(myPos)
	if Options.boatEsp then
		updateBoats(myPos)
	end
end

-------------------------------------------------------------------------------
-- Visuals tab
-------------------------------------------------------------------------------
toggle(VisualsTab, "Master ESP", "espEnabled", function(value)
	if not value then
		clearAllEsp()
	end
end)
toggle(VisualsTab, "Player ESP", "playerEsp")
toggle(VisualsTab, "Monster ESP", "monsterEsp")
toggle(VisualsTab, "Fruit ESP", "fruitEsp")
toggle(VisualsTab, "NPC ESP", "npcEsp")
toggle(VisualsTab, "Boat ESP", "boatEsp")
toggle(VisualsTab, "Highlight", "highlight", function()
	clearAllEsp()
end)
slider(VisualsTab, "ESP distance", "espDistance", 100, 3000, 50, "m")
slider(VisualsTab, "Monster min level", "monsterMinLv", 0, 4200, 50, "")
slider(VisualsTab, "Monster max level", "monsterMaxLv", 0, 4200, 50, "")

local radar = VisualsTab:AddRadar({ Title = "Radar", Size = 200 })
local RADAR_RANGE = 300

local function updateRadar()
	local myPos = myPosition()
	if not myPos then
		return
	end
	local markers = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				local delta = root.Position - myPos
				local distance = GameData.meters(delta.Magnitude)
				if distance <= RADAR_RANGE then
					markers[#markers + 1] = {
						X = delta.X / (RADAR_RANGE * 3.5),
						Y = delta.Z / (RADAR_RANGE * 3.5),
						Color = COLORS.player,
						Size = 6,
					}
				end
			end
		end
	end
	local map = Workspace:FindFirstChild("Map")
	local monsters = map and map:FindFirstChild("Monsters")
	if monsters then
		for _, model in ipairs(monsters:GetChildren()) do
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				local delta = root.Position - myPos
				if GameData.meters(delta.Magnitude) <= RADAR_RANGE then
					markers[#markers + 1] = {
						X = delta.X / (RADAR_RANGE * 3.5),
						Y = delta.Z / (RADAR_RANGE * 3.5),
						Color = COLORS.monster,
						Size = 3,
					}
				end
			end
		end
	end
	radar:SetRange(RADAR_RANGE .. "m")
	radar:SetMarkers(markers)
end

-------------------------------------------------------------------------------
-- movement: fly / auto travel (client physics; server checks are unknown)
-------------------------------------------------------------------------------
local function characterRoot()
	local character = LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") or nil
end

local function stopFly()
	if State.flyBody then
		pcall(function()
			State.flyBody:Destroy()
		end)
		State.flyBody = nil
	end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		pcall(function()
			humanoid.PlatformStand = false
		end)
	end
end

local function updateFly()
	local root = characterRoot()
	if not root then
		stopFly()
		return
	end
	if not State.flyBody or State.flyBody.Parent == nil then
		local body = Instance.new("BodyVelocity")
		body.Name = "GlueSeaFly"
		body.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		body.P = 1250
		body.Velocity = Vector3.new(0, 0, 0)
		body.Parent = root
		State.flyBody = body
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			pcall(function()
				humanoid.PlatformStand = true
			end)
		end
	end
	local velocity = Vector3.new(0, 0, 0)
	local camera = Workspace.CurrentCamera
	local travel = State.travelTarget
	if travel and Options.autoTravel then
		local delta = travel - root.Position
		if delta.Magnitude > 4 then
			velocity = delta.Unit * Options.flySpeed
		else
			State.travelTarget = nil
		end
	elseif camera then
		local forward = camera.CFrame.LookVector
		local right = camera.CFrame.RightVector
		local move = Vector3.new(0, 0, 0)
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then
			move = move + forward
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then
			move = move - forward
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then
			move = move + right
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then
			move = move - right
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			move = move + Vector3.new(0, 1, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			move = move - Vector3.new(0, 1, 0)
		end
		if move.Magnitude > 0 then
			velocity = move.Unit * Options.flySpeed
		end
	end
	State.flyBody.Velocity = velocity
end

-------------------------------------------------------------------------------
-- World tab
-------------------------------------------------------------------------------
local teleportOffset = true

local function teleportTo(position)
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		Window:Notify({ Title = "Teleport", Text = "Character not loaded", Color = COLORS.player })
		return
	end
	local target = position
	if Options.teleportOffset then
		target = position + Vector3.new(0, 3, 0)
	end
	pcall(function()
		root.CFrame = CFrame.new(target)
	end)
end

local function islandsFromGame()
	local rows = {}
	for _, island in ipairs(GameData.islands) do
		rows[#rows + 1] = {
			Left = island.Name,
			Right = island.Level,
			LeftColor = COLORS.npc,
		}
	end
	return rows
end

local islandList = WorldTab:AddList({
	Title = "Islands",
	MaxRows = 19,
	OnClick = function(row, index)
		local island = GameData.islands[index]
		if island then
			teleportTo(island.Pos)
			Window:Notify({ Title = "Teleport", Text = island.Name, Color = COLORS.fruit })
		end
	end,
})
islandList:SetRows(islandsFromGame())

local categoryRows = {}
for _, category in ipairs(GameData.categories()) do
	categoryRows[#categoryRows + 1] = category.Name
end
if #categoryRows == 0 then
	categoryRows = { "Swords", "Fruits", "Quests", "Bosses" }
end

local allPoints = GameData.mapPoints()
local pointFilter = ""
local pointList
local function refreshPoints(categoryName)
	local rows = {}
	local indexMap = {}
	for _, point in ipairs(allPoints) do
		local matchesCategory = categoryName == "All" or point.Category == categoryName
		local matchesSearch = pointFilter == ""
			or string.find(string.lower(point.Name), string.lower(pointFilter), 1, true) ~= nil
		if matchesCategory and matchesSearch then
			rows[#rows + 1] = {
				Left = point.Name,
				Right = point.Detail or "",
				LeftColor = COLORS.text,
			}
			indexMap[#rows] = point
		end
	end
	if pointList then
		pointList:SetRows(rows)
	end
	pointList._indexMap = indexMap
end

pointList = WorldTab:AddList({
	Title = "Map points",
	MaxRows = 14,
	OnClick = function(_, index)
		local point = pointList._indexMap and pointList._indexMap[index]
		if point then
			teleportTo(point.Pos)
			Window:Notify({ Title = "Teleport", Text = point.Name, Color = COLORS.fruit })
		end
	end,
})

local categorySelect = WorldTab:AddAccordion({
	Name = "Point category",
	Options = { "All", table.unpack(categoryRows) },
	Default = "All",
	Callback = function(value)
		refreshPoints(value)
	end,
})

WorldTab:AddSearchBar({
	Title = "Find a point",
	Placeholder = "Sword, boss, quest...",
	Callback = function(text)
		pointFilter = text
		refreshPoints(categorySelect:Get() or "All")
	end,
})

refreshPoints("All")

toggle(WorldTab, "Fullbright", "fullbright", function(value)
	if value then
		if not State.lightingBackup then
			State.lightingBackup = {
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
				FogEnd = Lighting.FogEnd,
				GlobalShadows = Lighting.GlobalShadows,
			}
		end
		Lighting.Brightness = 2
		Lighting.ClockTime = 12
		Lighting.Ambient = Color3.fromRGB(160, 160, 160)
		Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 160)
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
	elseif State.lightingBackup then
		for key, value in pairs(State.lightingBackup) do
			pcall(function()
				Lighting[key] = value
			end)
		end
		State.lightingBackup = nil
	end
end)

State.flyToggle = toggle(WorldTab, "Fly", "fly", function(value)
	if value then
		Window:Notify({ Title = "Fly", Text = "client physics - server may reject", Color = COLORS.player })
	else
		State.travelTarget = nil
		stopFly()
	end
end)
slider(WorldTab, "Fly speed", "flySpeed", 10, 250, 5, "")
toggle(WorldTab, "Auto travel to target", "autoTravel")
slider(WorldTab, "Travel scan range", "travelRange", 50, 800, 25, "m")

-------------------------------------------------------------------------------
-- Combat tab
-------------------------------------------------------------------------------
local attackModeSelect, attackPrioritySelect, attackKeySelect

local function equippedTool()
	local character = LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Tool") or nil
end

local function candidateTargets(myPos)
	local targets = {}
	if Options.attackPlayers then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if humanoid and root and humanoid.Health > 0 then
					local distance = GameData.meters((root.Position - myPos).Magnitude)
					if distance <= Options.attackRange then
						targets[#targets + 1] = {
							root = root,
							humanoid = humanoid,
							distance = distance,
							kind = "player",
						}
					end
				end
			end
		end
	end
	if Options.attackMonsters then
		local map = Workspace:FindFirstChild("Map")
		local monsters = map and map:FindFirstChild("Monsters")
		if monsters then
			for _, model in ipairs(monsters:GetChildren()) do
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				local root = model:FindFirstChild("HumanoidRootPart")
				if humanoid and root and humanoid.Health > 0 then
					local distance = GameData.meters((root.Position - myPos).Magnitude)
					if distance <= Options.attackRange then
						targets[#targets + 1] = {
							root = root,
							humanoid = humanoid,
							distance = distance,
							kind = "monster",
						}
					end
				end
			end
		end
	end
	return targets
end

local function pickTarget(targets)
	if #targets == 0 then
		return nil
	end
	local chosen = targets[1]
	for _, target in ipairs(targets) do
		if Options.attackPriority == "Lowest HP" then
			if target.humanoid.Health < chosen.humanoid.Health then
				chosen = target
			end
		elseif target.distance < chosen.distance then
			chosen = target
		end
	end
	return chosen
end

local function aimAt(root)
	local position = root.Position
	local ok, velocity = pcall(function()
		return root.AssemblyLinearVelocity
	end)
	if ok and velocity then
		position = position + velocity * 0.12
	end
	return position
end

local CD_TOL = 0.15

local function classifyTool(tool)
	if tool:GetAttribute("IsFruit") == true and tool:GetAttribute("RawFruit") ~= true then
		return "Fruit"
	end
	if tool:GetAttribute("IsSword") == true then
		return "Sword"
	end
	if tool:GetAttribute("isCombat") == true then
		return "Melee"
	end
	return nil
end

local function resolveInfo(kind, tool)
	if GameData.skillEntry then
		local entry = GameData.skillEntry(kind, tool)
		if entry then
			return entry
		end
	end
	return nil
end

local function infoKeys(info)
	local keys = {}
	local attr = info and info:GetAttribute("Keys")
	if type(attr) == "string" then
		for _, key in ipairs(GameData.SKILL_KEYS) do
			if string.find(attr, key, 1, true) then
				keys[#keys + 1] = key
			end
		end
	end
	return keys
end

local function cdLeft(entryName, key)
	local value = LocalPlayer:GetAttribute("CD_" .. entryName .. "_" .. key)
	if type(value) ~= "number" then
		return 0
	end
	return value - Workspace:GetServerTimeNow()
end

local function skillMaxMeters(kind, toolName, key)
	if kind == "Fruit" then
		local range = GameData.skillRange("Fruit", toolName, key)
		if range then
			local studs = math.max((range.Range or 0) + (range.Radius or 0), range.Radius or 0)
			if studs > 0 then
				return studs / 3.5
			end
		end
	end
	return Options.attackRange
end

local function attackGate()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false, "dead"
	end
	local tool = character:FindFirstChildOfClass("Tool")
	local kind = tool and classifyTool(tool)
	if not tool or not kind then
		return false, "no skill tool"
	end
	if tool.Parent ~= character then
		return false, "tool not in character"
	end
	if character:GetAttribute("SpeedCap") == 0 then
		return false, "action lock (SpeedCap)"
	end
	if LocalPlayer:GetAttribute("Flight") == true or character:GetAttribute("YukiFlying") == true then
		return false, "flying"
	end
	if LocalPlayer:GetAttribute("InFairZone") == true or character:GetAttribute("InFairZone") == true then
		return false, "fair zone"
	end
	local okBoat, onBoat = pcall(function()
		return Networks and Networks.IsOnBoat and Networks.IsOnBoat(LocalPlayer)
	end)
	if okBoat and onBoat then
		return false, "on boat"
	end
	return true, tool, kind
end

local function equipMatchingTool()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if not humanoid or not backpack then
		return nil
	end
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			local kind = classifyTool(item)
			if kind and (Options.attackMode == "Auto" or Options.attackMode == kind) then
				pcall(function()
					humanoid:EquipTool(item)
				end)
				State.combat.last = "equipping " .. item.Name .. " (" .. kind .. ")"
				return item
			end
		end
	end
	return nil
end

local function castSkill(kind, tool, key, aim)
	local channel = kind == "Fruit" and "FruitCast" or (kind == "Sword" and "SwordCast" or "MeleeCast")
	local payload = { Skill = key, MouseHit = aim }
	payload[kind == "Melee" and "Melee" or "Fruit"] = tool.Name
	local ok, err = send(channel, payload)
	local d = State.combat
	d.last = string.format("%s %s %s", ok and "OK" or "FAIL", channel, key)
	if not ok then
		d.err = tostring(err)
	else
		d.err = "-"
		State.cast.localUntil[key] = os.clock() + 0.06
	end
	return ok
end

local function castM1(kind, tool, aim)
	if kind == "Sword" then
		return send("Sword", tool.Name)
	elseif kind == "Melee" then
		return send("Combat", tool.Name)
	end
	return send("FruitCast", { Skill = "M1", Fruit = tool.Name, MouseHit = aim })
end

local function buildQueue(tool, kind, info, target)
	local keys = infoKeys(info)
	if #keys == 0 then
		local fallback = GameData.skillsFor(kind, tool.Name)
		for _, key in ipairs(GameData.SKILL_KEYS) do
			if fallback[key] then
				keys[#keys + 1] = key
			end
		end
	end
	if #keys == 0 and (kind == "Sword" or kind == "Melee") then
		keys = { "Z" }
	end
	local entryName = info and info.Name or tool.Name
	local list = {}
	local now = os.clock()
	for _, key in ipairs(keys) do
		local allowed = Options.attackKeys == "Auto" or Options.attackKeys == key
		local localUntil = State.cast.localUntil[key] or 0
		if allowed and cdLeft(entryName, key) <= CD_TOL and now >= localUntil then
			local maxMeters = skillMaxMeters(kind, tool.Name, key)
			if target.distance <= maxMeters then
				local damage = 0
				if info then
					local raw = info:GetAttribute("Dmg_" .. key)
					damage = tonumber(raw) or 0
				end
				list[#list + 1] = { key = key, damage = damage }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.damage == b.damage then
			return a.key < b.key
		end
		return a.damage > b.damage
	end)
	local queue = {}
	for index = 1, math.min(#list, Options.comboLength) do
		queue[index] = list[index]
	end
	return queue
end

local function combatTick()
	local d = State.combat
	if not (Options.autoAttack or State.forceCast) then
		return
	end
	local now = os.clock()
	if Options.autoEquip then
		local character = LocalPlayer.Character
		local equipped = character and character:FindFirstChildOfClass("Tool")
		if not equipped or not classifyTool(equipped) then
			equipMatchingTool()
		end
	end
	local gateOk, tool, kind = attackGate()
	if not gateOk then
		d.gate = tostring(tool)
		d.ready = tostring(tool)
		if State.forceCast then
			d.err = tostring(tool)
			State.forceCast = false
		end
		State.cast.queue = {}
		return
	end
	local probe = State.cast.probe
	if probe and now - probe.at >= 0.8 then
		local current = probe.humanoid and probe.humanoid.Health or 0
		local delta = probe.health - current
		if delta > 0 then
			d.hit = string.format("%s -%.0f", probe.name, delta)
		elseif probe.humanoid == nil or probe.humanoid.Parent == nil then
			d.hit = probe.name .. " gone"
		else
			d.hit = "no damage (" .. probe.name .. ")"
		end
		State.cast.probe = nil
	end
	d.gate = "ok"
	d.tool = tool.Name
	d.kind = tostring(kind)
	local info = resolveInfo(kind, tool)
	d.info = info and info.Name or "-"
	local target = State.cast.target
	local targetAt = State.cast.targetAt or 0
	if target and (target.root.Parent == nil or target.humanoid.Health <= 0) then
		target = nil
	end
	if not target or now - targetAt > 0.35 then
		local myPos = myPosition()
		if not myPos then
			return
		end
		target = pickTarget(candidateTargets(myPos))
		State.cast.target, State.cast.targetAt = target, now
	end
	if not target then
		d.target = "none in " .. Options.attackRange .. "m"
		d.ready = "-"
		if State.forceCast then
			State.forceCast = false
		end
		return
	end
	d.target = string.format("%s %s %.0fm", target.kind, target.root.Parent and target.root.Parent.Name or "?", target.distance)
	if Options.autoTravel and target.distance > Options.attackRange then
		if target.distance <= Options.travelRange then
			State.travelTarget = target.root.Position
			if not Options.fly then
				Options.fly = true
				if State.flyToggle then
					pcall(function()
						State.flyToggle:Set(true)
					end)
				end
			end
			d.ready = "travelling"
			return
		end
		d.ready = "too far (" .. Options.travelRange .. "m)"
		return
	end
	State.travelTarget = nil
	local root = characterRoot()
	if root and now - (State.cast.faceAt or 0) > 0.1 then
		local aimHorizontal = Vector3.new(target.root.Position.X, root.Position.Y, target.root.Position.Z)
		if (aimHorizontal - root.Position).Magnitude > 0.1 then
			pcall(function()
				root.CFrame = CFrame.lookAt(root.Position, aimHorizontal)
			end)
		end
		State.cast.faceAt = now
	end
	local aim = aimAt(target.root)
	local queue = State.cast.queue
	if #queue == 0 then
		queue = buildQueue(tool, kind, info, target)
		State.cast.queue = queue
	end
	if #queue > 0 then
		if now >= (State.cast.nextAt or 0) then
			local entry = table.remove(queue, 1)
			State.cast.probe = { humanoid = target.humanoid, health = target.humanoid.Health, at = now, name = target.root.Parent and target.root.Parent.Name or "?" }
			castSkill(kind, tool, entry.key, aim)
			State.cast.nextAt = now + (Options.comboDelayMs or 90) / 1000
			d.ready = entry.key
		else
			d.ready = string.format("queued %d", #queue)
		end
	elseif Options.useM1 and now - (State.cast.m1At or 0) >= Options.m1Interval then
		castM1(kind, tool, aim)
		State.cast.m1At = now
		d.ready = "M1"
	else
		d.ready = "cooldown"
	end
	State.forceCast = false
end

attackModeSelect = CombatTab:AddAccordion({
	Name = "Weapon mode",
	Options = { "Auto", "Sword", "Melee", "Fruit" },
	Default = Options.attackMode,
	Callback = function(value)
		Options.attackMode = value
		saveConfig()
	end,
})
attackPrioritySelect = CombatTab:AddAccordion({
	Name = "Target priority",
	Options = { "Closest", "Lowest HP" },
	Default = Options.attackPriority,
	Callback = function(value)
		Options.attackPriority = value
		saveConfig()
	end,
})
attackKeySelect = CombatTab:AddAccordion({
	Name = "Skill key",
	Options = { "Auto", "Z", "X", "C", "V", "E", "F" },
	Default = Options.attackKeys,
	Callback = function(value)
		Options.attackKeys = value
		saveConfig()
	end,
})

toggle(CombatTab, "Auto attack", "autoAttack", function(value)
	if value then
		Window:Notify({ Title = "Combat", Text = "Auto attack on (client-side casting)", Color = COLORS.fruit })
	end
end)
toggle(CombatTab, "Attack players", "attackPlayers")
toggle(CombatTab, "Attack monsters", "attackMonsters")
slider(CombatTab, "Attack range", "attackRange", 10, 200, 5, "m")
slider(CombatTab, "Combo length", "comboLength", 1, 6, 1, "")
slider(CombatTab, "Combo delay", "comboDelayMs", 40, 250, 10, "ms")
toggle(CombatTab, "Weave M1", "useM1")

toggle(CombatTab, "Auto equip tool", "autoEquip")
CombatTab:AddButton({
	Name = "Test cast now",
	Callback = function()
		State.forceCast = true
		State.cast.queue = {}
		combatTick()
		combatTick()
		print(string.format("[gluesea] test cast: tool=%s kind=%s info=%s gate=%s target=%s ready=%s last=%s err=%s", State.combat.tool, State.combat.kind, State.combat.info, State.combat.gate, State.combat.target, State.combat.ready, State.combat.last, State.combat.err))
	end,
})

local combatToolLabel = CombatTab:AddLabel({ Name = "Combat tool", Text = "tool -  net -", Height = 18 })
local combatTargetLabel = CombatTab:AddLabel({ Name = "Combat target", Text = "target -  ready -", Height = 18 })
local combatLastLabel = CombatTab:AddLabel({ Name = "Combat last", Text = "last -  err -", Height = 18 })

local cooldownList = CombatTab:AddList({ Title = "Cooldowns", MaxRows = 8 })
local function updateCooldowns()
	local tool = equippedTool()
	if not tool then
		cooldownList:SetRows({ { Left = "No tool equipped", Right = "" } })
		return
	end
	local kind, name = GameData.toolInfo(tool)
	if not kind then
		cooldownList:SetRows({ { Left = tool.Name .. " (not a skill tool)", Right = "" } })
		return
	end
	local rows = {}
	for _, key in ipairs(GameData.SKILL_KEYS) do
		local skill = GameData.skillsFor(kind, name)[key]
		if skill then
			local remaining = GameData.cooldownRemaining(name, key)
			rows[#rows + 1] = {
				Left = string.format("%s  %s", key, skill.Name or ""),
				Right = remaining > 0 and string.format("%.1fs", remaining) or "ready",
				RightColor = remaining > 0 and COLORS.player or COLORS.fruit,
			}
		end
	end
	cooldownList:SetRows(rows)
end

-------------------------------------------------------------------------------
-- Utility tab
-------------------------------------------------------------------------------
local serverRows = {}
local serverJobs = {}
local joinServer

local serverList = UtilityTab:AddList({
	Title = "Servers",
	MaxRows = 10,
	OnClick = function(_, index)
		joinServer(serverJobs[index])
	end,
})

joinServer = function(jobId)
	if not jobId then
		return
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local folder = remotes and remotes:FindFirstChild("ServerListRemotes")
	local join = folder and folder:FindFirstChild("JoinServer")
	if not join then
		Window:Notify({ Title = "Server", Text = "JoinServer remote missing", Color = COLORS.player })
		return
	end
	local ok, err = pcall(function()
		return join:InvokeServer(jobId)
	end)
	Window:Notify({
		Title = "Server",
		Text = ok and "Join requested" or ("Join failed: " .. tostring(err)),
		Color = ok and COLORS.fruit or COLORS.player,
	})
end

local function refreshServers()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local folder = remotes and remotes:FindFirstChild("ServerListRemotes")
	local getServers = folder and folder:FindFirstChild("GetServers")
	if not getServers then
		serverList:SetRows({ { Left = "GetServers remote missing", Right = "" } })
		return
	end
	local ok, result = pcall(function()
		return getServers:InvokeServer()
	end)
	if not ok or type(result) ~= "table" then
		serverList:SetRows({ { Left = "Server list unavailable", Right = tostring(result) } })
		return
	end
	serverRows = {}
	serverJobs = {}
	local servers = result.Servers or result
	local index = 0
	for jobId, info in pairs(servers) do
		if type(jobId) == "string" and type(info) == "table" then
			index += 1
			if index <= 10 then
				serverRows[#serverRows + 1] = {
					Left = string.format("%s  %s/%s", tostring(info.Region or "?"), tostring(info.Players or "?"), tostring(info.MaxPlayers or "?")),
					Right = string.sub(jobId, 1, 8),
				}
				serverJobs[#serverJobs + 1] = jobId
			end
		end
	end
	if #serverRows == 0 then
		serverRows = { { Left = "No servers returned", Right = "" } }
	end
	serverList:SetRows(serverRows)
end

serverList:SetRows({ { Left = "Press Refresh", Right = "" } })

UtilityTab:AddButton({
	Name = "Refresh servers",
	Callback = refreshServers,
})

local typedJob = ""
UtilityTab:AddSearchBar({
	Title = "Join by JobId",
	Placeholder = "paste job id...",
	Callback = function(text)
		typedJob = text
	end,
})
UtilityTab:AddButton({
	Name = "Join typed JobId",
	Callback = function()
		joinServer(typedJob)
	end,
})
UtilityTab:AddButton({
	Name = "Join best server (1st)",
	Callback = function()
		joinServer(serverJobs[1])
	end,
})
UtilityTab:AddButton({
	Name = "Rejoin this server",
	Callback = function()
		pcall(function()
			game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
		end)
	end,
})

toggle(UtilityTab, "Hide game UI", "hideGameUi", function(value)
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui then
		return
	end
	if value then
		for _, child in ipairs(playerGui:GetChildren()) do
			if child:IsA("ScreenGui") and child ~= espGui and child.Enabled then
				State.uiHidden[child] = true
				child.Enabled = false
			end
		end
	else
		for gui in pairs(State.uiHidden) do
			pcall(function()
				gui.Enabled = true
			end)
		end
		table.clear(State.uiHidden)
	end
end)

toggle(UtilityTab, "LowSpec mode", "lowSpec", function(value)
	pcall(function()
		LocalPlayer:SetAttribute("LowSpec", value)
	end)
end)

toggle(UtilityTab, "Noclip", "noclip", function(value)
	State.noclip = value
	if not value then
		local character = LocalPlayer.Character
		if character then
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and not part:IsA("Terrain") then
					pcall(function()
						part.CanCollide = true
					end)
				end
			end
		end
	end
end)

local pityList = UtilityTab:AddList({ Title = "Pity / tokens", MaxRows = 10 })
local function updatePity()
	local rows = {}
	for _, attr in ipairs(LocalPlayer:GetAttributes()) do
		if type(attr) == "string" and (string.find(attr, "Pity", 1, true) or attr == "THB") then
			rows[#rows + 1] = { Left = attr, Right = tostring(LocalPlayer:GetAttribute(attr)) }
		end
	end
	table.sort(rows, function(a, b)
		return a.Left < b.Left
	end)
	pityList:SetRows(rows)
end

-------------------------------------------------------------------------------
-- Intel tab
-------------------------------------------------------------------------------
local channelList = IntelTab:AddList({ Title = "Channels (142)", MaxRows = 12 })
local function updateChannels()
	local rows = {}
	local channels = GameData.channels()
	if #channels == 0 then
		channelList:SetRows({ { Left = "NetworksTemplate not readable", Right = "" } })
		return
	end
	for _, channel in ipairs(channels) do
		rows[#rows + 1] = {
			Left = channel.name,
			Right = channel.types .. (channel.unreliable and " U" or ""),
		}
	end
	channelList:SetRows(rows)
end
updateChannels()

IntelTab:AddButton({
	Name = "Reload channels",
	Callback = updateChannels,
})

local feedList = IntelTab:AddList({ Title = "Dump feed", MaxRows = 8 })
local function updateFeed()
	if type(Feed) ~= "table" or type(Feed.rows) ~= "function" then
		feedList:SetRows({ { Left = "datafeed.lua not loaded", Right = "" } })
		return
	end
	local ok, rows = pcall(Feed.rows, 8)
	feedList:SetRows(ok and rows or { { Left = "Feed error", Right = "" } })
end
IntelTab:AddButton({ Name = "Rescan dump feed", Callback = function()
	pcall(function()
		Feed.rescan()
	end)
	updateFeed()
end })
pcall(function()
	if type(Feed) == "table" and type(Feed.onChanged) == "function" then
		State.connections[#State.connections + 1] = Feed.onChanged(function()
			updateFeed()
		end)
	end
end)
updateFeed()

local replicaList = IntelTab:AddList({ Title = "Replica (PlayerData)", MaxRows = 10 })
local function updateReplica()
	local data, err = GameData.replicaData()
	local rows = {}
	for key, value in pairs(data) do
		rows[#rows + 1] = { Left = tostring(key), Right = tostring(value) }
	end
	if #rows == 0 then
		rows[1] = { Left = err or "Replica store not exposed", Right = "" }
	end
	replicaList:SetRows(rows)
end
IntelTab:AddButton({ Name = "Refresh replica", Callback = updateReplica })

local statLabel = IntelTab:AddLabel({ Text = "booting...", Name = "Stats" })

local function updateCombatLabels()
	local d = State.combat
	pcall(function()
		combatToolLabel:Set(string.format("tool %s (%s) info %s  net %s", d.tool, d.kind, d.info, d.net))
		combatTargetLabel:Set(string.format("gate %s  target %s", d.gate, d.target))
		combatLastLabel:Set(string.format("ready %s  last %s  err %s  hit %s", d.ready, d.last, d.err, d.hit))
	end)
end

-------------------------------------------------------------------------------
-- loops
-------------------------------------------------------------------------------
local espAccumulator, radarAccumulator, cooldownAccumulator, attrsAccumulator, statsAccumulator = 0, 0, 0, 0, 0
local frames, fpsClock = 0, os.clock()

bind(RunService, "Heartbeat", function(delta)
	if Options.noclip then
		local character = LocalPlayer.Character
		if character then
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					part.CanCollide = false
				end
			end
		end
	end

	if Options.fly then
		pcall(updateFly)
	elseif State.flyBody then
		stopFly()
	end

	espAccumulator += delta
	if espAccumulator >= 0.08 then
		espAccumulator = 0
		pcall(updateEsp)
	end

	radarAccumulator += delta
	if radarAccumulator >= 0.25 then
		radarAccumulator = 0
		pcall(updateRadar)
	end

	pcall(combatTick)

	cooldownAccumulator += delta
	if cooldownAccumulator >= 0.2 then
		cooldownAccumulator = 0
		pcall(updateCooldowns)
		pcall(updateCombatLabels)
	end

	attrsAccumulator += delta
	if attrsAccumulator >= 1 then
		attrsAccumulator = 0
		pcall(updatePity)
	end

	statsAccumulator += delta
	frames += 1
	if statsAccumulator >= 1 then
		statsAccumulator = 0
		local now = os.clock()
		local fps = frames / math.max(now - fpsClock, 1e-3)
		frames, fpsClock = 0, now
		local ping = "?"
		pcall(function()
			local network = Stats:FindFirstChild("Network")
			local serverStats = network and network:FindFirstChild("ServerStatsItem")
			local item = serverStats and serverStats:FindFirstChild("Data Ping")
			if item then
				ping = string.format("%.0fms", item:GetValue())
			end
		end)
		pcall(function()
			statLabel:Set(string.format("FPS %.0f   ping %s   place %s", fps, ping, tostring(game.PlaceId)))
		end)
	end
end)

bind(Players, "PlayerAdded", function()
	updateEsp()
end)

bind(Players, "PlayerRemoving", function(player)
	if player.Character then
		removeEsp(player.Character)
	end
end)

pcall(function()
	LocalPlayer.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 5)
		updateEsp()
	end)
end)

Window:Notify({
	Title = "gluesea",
	Text = "Loaded. Press F2 to toggle the panel.",
	Color = Color3.fromHex("#22C55E"),
})

-------------------------------------------------------------------------------
-- unload / single instance
-------------------------------------------------------------------------------
local function unload()
	clearAllEsp()
	for _, connection in ipairs(State.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	State.connections = {}
	if Options.fullbright and State.lightingBackup then
		for key, value in pairs(State.lightingBackup) do
			pcall(function()
				Lighting[key] = value
			end)
		end
	end
	for gui in pairs(State.uiHidden) do
		pcall(function()
			gui.Enabled = true
		end)
	end
	if Options.lowSpec then
		pcall(function()
			LocalPlayer:SetAttribute("LowSpec", false)
		end)
	end
	stopFly()
	pcall(function()
		Window:Destroy()
	end)
	pcall(function()
		hostGui:Destroy()
	end)
	pcall(function()
		espGui:Destroy()
	end)
	if genv then
		genv().GlueSeaClient = nil
	end
end

local api = {
	Unload = unload,
	Options = Options,
	Window = Window,
	State = State,
	CombatTick = combatTick,
	Version = "0.3.0",
}

if genv then
	genv().GlueSeaClient = api
end

return api
