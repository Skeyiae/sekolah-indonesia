-- DeviceManager.luau
-- Manage device creation, deletion, and server-side state

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)

local DeviceManager = {}
DeviceManager.devices = {} -- {deviceID: deviceInstance}
DeviceManager.playerDevices = {} -- {playerID: {deviceID1, deviceID2, ...}}

-- Cache for device model templates
local modelTemplates = {}

-- Helper: Find device models folder in ReplicatedStorage
local function GetModelsFolder()
	-- Try multiple possible locations
	local possiblePaths = {
		ReplicatedStorage:FindFirstChild("DeviceModels"),
		ReplicatedStorage:FindFirstChild("Models"),
		ReplicatedStorage:FindFirstChild("Devices"),
		ReplicatedStorage.Shared:FindFirstChild("DeviceModels"),
		ReplicatedStorage.Shared:FindFirstChild("Models"),
	}
	
	for _, path in ipairs(possiblePaths) do
		if path then
			print("[DeviceManager] Found device models folder at:", path:GetFullName())
			return path
		end
	end
	
	warn("[DeviceManager] No device models folder found! Using fallback Part models.")
	return nil
end

-- Helper: Load model templates from ReplicatedStorage
local function LoadModelTemplates()
	local modelsFolder = GetModelsFolder()
	if not modelsFolder then
		return
	end
	
	-- Map device types to model names
	local deviceTypeToModelName = {
		PC = "PC",
		Switch = "Switch",
		Router = "Router",
		Firewall = "Firewall",
		AccessPoint = "AP",
		Server = "Server",
	}
	
	for deviceType, modelName in pairs(deviceTypeToModelName) do
		-- Try exact name match
		local template = modelsFolder:FindFirstChild(modelName)
		if template then
			modelTemplates[deviceType] = template
			print("[DeviceManager] Loaded model template for", deviceType, ":", modelName)
		else
			warn("[DeviceManager] Model not found for", deviceType, "- expected:", modelName)
		end
	end
end

-- Helper: Get model size for a device type
local function GetModelSize(deviceType: string): Vector3
	local props = DeviceTypes:GetProperties(deviceType)
	return props.Size
end

-- Helper: Get model color for a device type
local function GetModelColor(deviceType: string): Color3
	local props = DeviceTypes:GetProperties(deviceType)
	return props.Color
end

-- Helper: Create a fallback Part model for a device (if no model template found)
local function CreateFallbackModel(deviceType: string, position: Vector3): Part
	local size = GetModelSize(deviceType)
	local color = GetModelColor(deviceType)

	-- Create main body
	local model = Instance.new("Part")
	model.Name = DeviceTypes:GetProperties(deviceType).Name
	model.Shape = Enum.PartType.Block
	model.Size = size
	model.Color = color
	model.CanCollide = true
	model.Anchored = true
	model.Position = position
	model.Material = Enum.Material.Plastic
	model.TopSurface = Enum.SurfaceType.Smooth
	model.BottomSurface = Enum.SurfaceType.Smooth
	
	-- Add a clickable label
	local label = Instance.new("SurfaceGui")
	label.Face = Enum.NormalId.Top
	label.Parent = model

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 0.3
	textLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	textLabel.Text = DeviceTypes:GetProperties(deviceType).Name
	textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	textLabel.TextSize = 14
	textLabel.Font = Enum.Font.GothamBold
	textLabel.Parent = label

	return model
end

-- Helper: Find PrimaryPart or main part in model
local function FindMainPart(model: Model): BasePart?
	if model.PrimaryPart then
		return model.PrimaryPart
	end
	
	-- Try to find part named "Main" or "Base" or "Primary"
	local mainPart = model:FindFirstChild("Main") or model:FindFirstChild("Base") or model:FindFirstChild("Primary")
	if mainPart and mainPart:IsA("BasePart") then
		return mainPart
	end
	
	-- Find first BasePart
	for _, child in ipairs(model:GetDescendants()) do
		if child:IsA("BasePart") then
			return child
		end
	end
	
	return nil
end

-- Helper: Create a device model (clone from template or create fallback)
local function CreateDeviceModel(deviceType: string, position: Vector3): Model | Part
	-- Try to use model template
	local template = modelTemplates[deviceType]
	
	if template then
		local model = template:Clone()
		model.Name = DeviceTypes:GetProperties(deviceType).Name
		
		-- Set position properly
		if model:IsA("Model") then
			-- For Model objects
			local mainPart = FindMainPart(model)
			if mainPart then
				-- Set PrimaryPart if not already set
				if not model.PrimaryPart then
					model.PrimaryPart = mainPart
					print("[DeviceManager] Auto-set PrimaryPart to:", mainPart.Name)
				else
					print("[DeviceManager] Using existing PrimaryPart:", model.PrimaryPart.Name)
				end
				
				-- Parent to workspace first at high Y to measure
				model.Parent = workspace
				model:MoveTo(Vector3.new(position.X, 100, position.Z))
				
				-- Wait a frame for physics to settle
				task.wait()
				
				-- Get bounding box
				local cf, size = model:GetBoundingBox()
				
				print("[DeviceManager] Bounding box size:", size)
				
				-- Calculate bottom Y of bounding box
				local currentBottomY = cf.Position.Y - (size.Y / 2)
				local targetBottomY = position.Y
				local moveOffset = targetBottomY - currentBottomY
				
				print("[DeviceManager] Current bottom:", currentBottomY, "Target:", targetBottomY, "Offset:", moveOffset)
				
				-- Move model by offset
				local currentPivot = model:GetPivot()
				model:PivotTo(currentPivot + Vector3.new(0, moveOffset, 0))
				
				print("[DeviceManager] ✓ Placed", deviceType)
			else
				warn("[DeviceManager] Model has no parts:", deviceType)
				model.Parent = workspace
				model:MoveTo(position + Vector3.new(0, 5, 0))
			end
		else
			-- For single Part/MeshPart objects
			print("[DeviceManager] Single Part model:", deviceType)
			-- For parts, position is at center, so offset by half height
			model.Position = position + Vector3.new(0, model.Size.Y / 2, 0)
			model.Parent = workspace
		end
		
		return model
	else
		-- Fallback to simple Part model
		warn("[DeviceManager] Using fallback Part model for", deviceType)
		return CreateFallbackModel(deviceType, position)
	end
end

-- Initialize model templates on server start
LoadModelTemplates()

-- Place a device in the world
function DeviceManager:PlaceDevice(deviceType: string, position: Vector3, player: Player): (boolean, string, table?)
	-- Validate device type
	if not DeviceTypes:IsValidType(deviceType) then
		return false, "Invalid device type: " .. deviceType
	end

	-- Create device instance
	local deviceInstance = DeviceTypes:CreateInstance(deviceType, position, player)

	-- Create 3D model (already parented to workspace inside CreateDeviceModel)
	local model = CreateDeviceModel(deviceType, position)
	
	-- IMPORTANT: Set device ID as attribute so client can find this model
	if model:IsA("Model") then
		-- For Model objects, set attributes on PrimaryPart or all parts
		local mainPart = model.PrimaryPart or FindMainPart(model)
		if mainPart then
			mainPart:SetAttribute("DeviceID", deviceInstance.ID)
			mainPart:SetAttribute("DeviceType", deviceType)
		end
		-- Also set on the model itself for easier finding
		model:SetAttribute("DeviceID", deviceInstance.ID)
		model:SetAttribute("DeviceType", deviceType)
	else
		-- For single Part objects
		model:SetAttribute("DeviceID", deviceInstance.ID)
		model:SetAttribute("DeviceType", deviceType)
	end
	
	-- Model already parented in CreateDeviceModel, don't parent again

	deviceInstance.Model = model

	-- Store device
	self.devices[deviceInstance.ID] = deviceInstance

	-- Track player devices
	if not self.playerDevices[player.UserId] then
		self.playerDevices[player.UserId] = {}
	end
	table.insert(self.playerDevices[player.UserId], deviceInstance.ID)

	print(
		"[DeviceManager] Placed",
		deviceType,
		"for",
		player.Name,
		"at",
		position,
		"(ID:",
		deviceInstance.ID,
		")"
	)

	return true, "Device placed successfully", deviceInstance
end

-- Remove a device from the world
function DeviceManager:RemoveDevice(deviceID: string, player: Player?): (boolean, string)
	local device = self.devices[deviceID]

	if not device then
		return false, "Device not found: " .. deviceID
	end

	-- Check ownership (if player provided)
	if player and device.Owner ~= player then
		return false, "You don't own this device"
	end

	-- Remove model from world
	if device.Model then
		device.Model:Destroy()
	end

	-- Remove from tracking
	if self.playerDevices[device.Owner.UserId] then
		local index = table.find(self.playerDevices[device.Owner.UserId], deviceID)
		if index then
			table.remove(self.playerDevices[device.Owner.UserId], index)
		end
	end

	-- Remove device
	self.devices[deviceID] = nil

	print("[DeviceManager] Removed device", deviceID, "for", device.Owner.Name)

	return true, "Device removed successfully"
end

-- Update device configuration
function DeviceManager:UpdateConfig(deviceID: string, config: table, player: Player?): (boolean, string)
	local device = self.devices[deviceID]

	if not device then
		return false, "Device not found: " .. deviceID
	end

	-- Check ownership
	if player and device.Owner ~= player then
		return false, "You don't own this device"
	end

	-- Validate config
	local valid, errMsg = DeviceTypes:ValidateConfig(device.Type, config)
	if not valid then
		return false, errMsg or "Invalid configuration"
	end

	-- Update config
	device.Config = config

	print("[DeviceManager] Updated config for device", deviceID, "IP:", config.IP)

	return true, "Configuration updated successfully"
end

-- Get all devices for a player
function DeviceManager:GetPlayerDevices(player: Player): {table}
	local playerDeviceIDs = self.playerDevices[player.UserId] or {}
	local devices = {}

	for _, deviceID in ipairs(playerDeviceIDs) do
		if self.devices[deviceID] then
			table.insert(devices, self.devices[deviceID])
		end
	end

	return devices
end

-- Get a specific device
function DeviceManager:GetDevice(deviceID: string): table?
	return self.devices[deviceID]
end

-- Get all devices (for broadcasting)
function DeviceManager:GetAllDevices(): table
	return self.devices
end

-- Get device count
function DeviceManager:GetDeviceCount(): number
	return #(table.keys(self.devices))
end

-- Clear all devices (for testing)
function DeviceManager:ClearAllDevices()
	for deviceID, device in pairs(self.devices) do
		if device.Model then
			device.Model:Destroy()
		end
	end
	self.devices = {}
	self.playerDevices = {}
	print("[DeviceManager] All devices cleared")
end

-- Handle player leaving (cleanup devices)
function DeviceManager:OnPlayerRemoving(player: Player)
	local playerDeviceIDs = self.playerDevices[player.UserId] or {}

	for _, deviceID in ipairs(playerDeviceIDs) do
		self:RemoveDevice(deviceID)
	end

	self.playerDevices[player.UserId] = nil

	print("[DeviceManager] Cleaned up devices for", player.Name)
end

return DeviceManager
