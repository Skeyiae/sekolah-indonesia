-- init.client.luau
-- Client entry point for Simulation Mikrotik

print("[Simulation Mikrotik] Client starting...")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for shared modules
repeat
	task.wait()
until ReplicatedStorage:FindFirstChild("Shared")

local HotbarUI = require(script.HotbarUI)
local PlacementSystem = require(script.PlacementSystem)
local DeviceRaycast = require(script.DeviceRaycast)
local ConfigPanel = require(script.ConfigPanel)
local CableRenderer = require(script.CableRenderer)
local ConnectionMode = require(script.ConnectionMode)
-- local DebugConfigUI = require(script.DebugConfigUI) -- DISABLED: Using new per-device UI system
local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)
local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)

print("[Simulation Mikrotik] Modules loaded")

-- Track current config panel
local currentConfigPanel = nil

-- Track device models for cable rendering {deviceID: Model}
local deviceModels = {}

-- Initialize systems
ConnectionMode:Init(DeviceRaycast)
CableRenderer:Init()
PlacementSystem:Init(ConnectionMode)
DeviceRaycast:Init()
ConfigPanel:Init() -- Initialize config panel!

-- Create hotbar with device selection callback
HotbarUI:Create(function(deviceType)
	if deviceType == nil then
		-- Cancel placement
		print("[Client] Cancelled device/cable selection")
		PlacementSystem:CancelPlacement()
		HotbarUI:ClearHighlight()
		return
	end
	
	-- Check if this is a cable type
	local isCable = DeviceTypes:IsCableType(deviceType)
	
	if isCable then
		print("[Client] Selected cable:", deviceType)
	else
		print("[Client] Selected device:", deviceType)
	end
	
	PlacementSystem:StartPlacement(deviceType)
	HotbarUI:HighlightButton(deviceType)
end)

-- Handle device placement success
Remotes.DevicePlaced.OnClientEvent:Connect(function(deviceInstance)
	print("[Client] Device placed:", deviceInstance.Type, "ID:", deviceInstance.ID)

	-- Find the model in workspace by DeviceID attribute
	-- Wait a bit for model to replicate
	task.wait(0.1)
	
	local foundModel = nil
	local foundPart = nil
	
	-- Search for Model or Part with DeviceID attribute
	for _, instance in ipairs(workspace:GetDescendants()) do
		-- Check if it's a Model with DeviceID
		if instance:IsA("Model") and instance:GetAttribute("DeviceID") == deviceInstance.ID then
			foundModel = instance
			-- Use PrimaryPart or find main part
			foundPart = instance.PrimaryPart
			if not foundPart then
				for _, child in ipairs(instance:GetDescendants()) do
					if child:IsA("BasePart") then
						foundPart = child
						break
					end
				end
			end
			break
		end
		-- Check if it's a BasePart with DeviceID
		if instance:IsA("BasePart") and instance:GetAttribute("DeviceID") == deviceInstance.ID then
			foundModel = instance
			foundPart = instance
			break
		end
	end
	
	if foundModel and foundPart then
		print("[Client] Found device model for ID:", deviceInstance.ID, "Type:", foundModel.ClassName)
		
		-- Register with raycast system using the main part
		DeviceRaycast:RegisterDevice(foundPart, deviceInstance.ID)
		
		-- Store device model for cable rendering
		deviceModels[deviceInstance.ID] = foundPart
	else
		warn("[Client] Could not find device model for ID:", deviceInstance.ID)
	end

	-- Clear hotbar highlight
	HotbarUI:ClearHighlight()
end)

-- Handle device removal
Remotes.DeviceRemoved.OnClientEvent:Connect(function(deviceID)
	print("[Client] Device removed:", deviceID)
	
	-- Remove from device models tracking
	deviceModels[deviceID] = nil
end)

-- Handle device config updates
Remotes.DeviceConfigUpdated.OnClientEvent:Connect(function(deviceID, config)
	print("[Client] Device config updated:", deviceID, "IP:", config.IP)
end)

-- Handle device interaction
DeviceRaycast.onDeviceClicked = function(deviceID)
	print("[Client] Clicked device:", deviceID)
	
	-- Check if ConnectionMode is active
	if ConnectionMode.isActive then
		-- Get device data for connection mode
		local deviceModel = deviceModels[deviceID]
		if deviceModel then
			-- Need to get device type - request from server
			Remotes.RequestDeviceData:FireServer(deviceID)
		end
		return
	end
	
	-- TODO: Show context menu (Phase 2)
end

-- Handle device configure (E key)
DeviceRaycast.onConfigureDevice = function(deviceID)
	print("[Client] Configure device requested:", deviceID)
	
	-- Close existing panel if any
	if currentConfigPanel then
		currentConfigPanel:Destroy()
		currentConfigPanel = nil
	end
	
	-- Request device data from server
	Remotes.RequestDeviceData:FireServer(deviceID)
end

-- Handle device data response for configuration
Remotes.DeviceData.OnClientEvent:Connect(function(deviceData)
	if not deviceData then
		warn("[Client] No device data received")
		return
	end
	
	-- Check if ConnectionMode is active - if so, use it for device selection
	if ConnectionMode.isActive then
		print("[Client] Device data for connection mode:", deviceData.ID, "Type:", deviceData.Type)
		local deviceModel = deviceModels[deviceData.ID]
		if deviceModel then
			ConnectionMode:SelectDevice(deviceData.ID, deviceData.Type, deviceModel)
		end
		return
	end
	
	print("[Client] Opening config panel for device:", deviceData.ID, "Type:", deviceData.Type)
	
	-- Close existing panel if any
	if currentConfigPanel then
		currentConfigPanel:Destroy()
		currentConfigPanel = nil
	end
	
	-- Create config panel
	currentConfigPanel = ConfigPanel:Create(
		deviceData.ID,
		deviceData.Type,
		deviceData.Config,
		function(newConfig)
			-- Save callback: send to server
			print("[Client] Saving config for device:", deviceData.ID)
			Remotes.UpdateDeviceConfig:FireServer(deviceData.ID, newConfig)
			
			-- Cleanup panel
			if currentConfigPanel then
				currentConfigPanel:Destroy()
				currentConfigPanel = nil
			end
		end,
		function()
			-- Cancel callback
			print("[Client] Config cancelled")
			
			-- Cleanup panel
			if currentConfigPanel then
				currentConfigPanel:Destroy()
				currentConfigPanel = nil
			end
		end
	)
	
	-- IMPORTANT: Show the panel!
	if currentConfigPanel then
		currentConfigPanel:Show()
	end
end)

-- Handle device removal (X key)
DeviceRaycast.onRemoveDevice = function(deviceID)
	print("[Client] Remove device requested:", deviceID)
	-- Send removal request to server
	Remotes.RemoveDevice:FireServer(deviceID)
end

-- Request network state on join
task.wait(1)
Remotes.RequestNetworkState:FireServer()
Remotes.RequestConnectionState:FireServer()

-- Handle network state sync
Remotes.NetworkState.OnClientEvent:Connect(function(deviceList)
	print("[Client] Received network state with", #deviceList, "devices")

	-- Wait a bit for models to replicate
	task.wait(0.2)

	for _, deviceData in ipairs(deviceList) do
		print(
			"  - ",
			deviceData.Type,
			"at",
			deviceData.Position,
			"IP:",
			deviceData.Config.IP,
			"ID:",
			deviceData.ID
		)
		
		-- Find the model in workspace by DeviceID attribute
		local foundModel = nil
		local foundPart = nil
		
		-- Search for Model or Part with DeviceID attribute
		for _, instance in ipairs(workspace:GetDescendants()) do
			-- Check if it's a Model with DeviceID
			if instance:IsA("Model") and instance:GetAttribute("DeviceID") == deviceData.ID then
				foundModel = instance
				-- Use PrimaryPart or find main part
				foundPart = instance.PrimaryPart
				if not foundPart then
					for _, child in ipairs(instance:GetDescendants()) do
						if child:IsA("BasePart") then
							foundPart = child
							break
						end
					end
				end
				break
			end
			-- Check if it's a BasePart with DeviceID
			if instance:IsA("BasePart") and instance:GetAttribute("DeviceID") == deviceData.ID then
				foundModel = instance
				foundPart = instance
				break
			end
		end
		
		if foundModel and foundPart then
			print("[Client] Found existing device model for ID:", deviceData.ID)
			
			-- Register with raycast system using the main part
			DeviceRaycast:RegisterDevice(foundPart, deviceData.ID)
			
			-- Store device model for cable rendering
			deviceModels[deviceData.ID] = foundPart
		else
			warn("[Client] Could not find existing device model for ID:", deviceData.ID)
		end
	end
end)

-- Handle connection created event
Remotes.ConnectionCreated.OnClientEvent:Connect(function(connectionData)
	print(
		"[Client] Connection created:",
		connectionData.ID,
		"between",
		connectionData.DeviceA,
		"and",
		connectionData.DeviceB
	)
	
	-- Get device models
	local deviceA_Model = deviceModels[connectionData.DeviceA]
	local deviceB_Model = deviceModels[connectionData.DeviceB]
	
	if deviceA_Model and deviceB_Model then
		-- Render cable visual
		CableRenderer:CreateCable(connectionData, deviceA_Model, deviceB_Model)
	else
		warn("[Client] Could not render cable - device models not found")
	end
end)

-- Handle connection removed event
Remotes.ConnectionRemoved.OnClientEvent:Connect(function(connectionID)
	print("[Client] Connection removed:", connectionID)
	
	-- Remove cable visual
	CableRenderer:RemoveCable(connectionID)
end)

-- Handle connection state sync (all existing connections)
Remotes.ConnectionState.OnClientEvent:Connect(function(connectionList)
	print("[Client] Received connection state with", #connectionList, "connections")
	
	-- Convert list to dictionary for easier lookup
	local connectionsDict = {}
	for _, conn in ipairs(connectionList) do
		connectionsDict[conn.ID] = conn
	end
	
	-- Update ConfigPanel_PC connection status if active
	local success, ConfigPanel_PC = pcall(function()
		return require(script.ConfigPanel_PC)
	end)
	
	if success and ConfigPanel_PC and ConfigPanel_PC.deviceID then
		ConfigPanel_PC:OnConnectionStateUpdate(connectionsDict)
	end
	
	for _, connectionData in ipairs(connectionList) do
		print(
			"  - Connection:",
			connectionData.ID,
			"between",
			connectionData.DeviceA,
			"and",
			connectionData.DeviceB,
			"Cable:",
			connectionData.CableType
		)
		
		-- Get device models
		local deviceA_Model = deviceModels[connectionData.DeviceA]
		local deviceB_Model = deviceModels[connectionData.DeviceB]
		
		if deviceA_Model and deviceB_Model then
			-- Render cable visual
			CableRenderer:CreateCable(connectionData, deviceA_Model, deviceB_Model)
		else
			warn("[Client] Could not render cable - device models not found for connection:", connectionData.ID)
		end
	end
end)

-- Handle ping result
Remotes.PingResult.OnClientEvent:Connect(function(pingResult)
	print("[Client] Ping result received - Success:", pingResult.Success)
	
	-- Try to get ConfigPanel_PC module
	local success, ConfigPanel_PC = pcall(function()
		return require(script.ConfigPanel_PC)
	end)
	
	if success and ConfigPanel_PC then
		-- Call OnPingResult if waiting for ping
		if ConfigPanel_PC.waitingForPing then
			ConfigPanel_PC:OnPingResult(pingResult)
		end
	end
end)

print("[Simulation Mikrotik] Client ready!")
