-- init.server.luau
-- Server entry point for Simulation Mikrotik

print("[Simulation Mikrotik] Server starting...")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for shared modules
repeat
	task.wait()
until ReplicatedStorage:FindFirstChild("Shared")

local DeviceManager = require(script.DeviceManager)
local ConnectionManager = require(script.ConnectionManager)
local NetworkSimulator = require(script.NetworkSimulator)
local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

print("[Simulation Mikrotik] Modules loaded")

-- Setup remote event handlers
Remotes.PlaceDevice.OnServerEvent:Connect(function(player, deviceType, position)
	print("[Server] Device placement request from", player.Name, "-", deviceType)

	local success, message, deviceInstance = DeviceManager:PlaceDevice(deviceType, position, player)

	if success then
		-- Broadcast to all clients that device was placed
		Remotes.DevicePlaced:FireAllClients(deviceInstance)
		print("[Server]", message)
	else
		-- Send error to requesting player
		print("[Server] Placement failed:", message)
	end
end)

Remotes.RemoveDevice.OnServerEvent:Connect(function(player, deviceID)
	print("[Server] Device removal request from", player.Name, "- ID:", deviceID)

	local success, message = DeviceManager:RemoveDevice(deviceID, player)

	if success then
		-- Clean up orphaned connections
		ConnectionManager:OnDeviceRemoved(deviceID)
		
		-- Broadcast to all clients that device was removed
		Remotes.DeviceRemoved:FireAllClients(deviceID)
		print("[Server]", message)
	else
		-- Send error
		print("[Server] Removal failed:", message)
	end
end)

Remotes.UpdateDeviceConfig.OnServerEvent:Connect(function(player, deviceID, config)
	print("[Server] Config update request from", player.Name, "- ID:", deviceID)

	local success, message = DeviceManager:UpdateConfig(deviceID, config, player)

	if success then
		-- Broadcast to all clients
		Remotes.DeviceConfigUpdated:FireAllClients(deviceID, config)
		print("[Server]", message)
	else
		print("[Server] Config update failed:", message)
	end
end)

Remotes.RequestNetworkState.OnServerEvent:Connect(function(player)
	print("[Server] Network state request from", player.Name)

	local allDevices = DeviceManager:GetAllDevices()

	-- Convert to serializable format
	local deviceList = {}
	for deviceID, device in pairs(allDevices) do
		table.insert(deviceList, {
			ID = device.ID,
			Type = device.Type,
			Position = device.Position,
			Config = device.Config,
		})
	end

	-- Send to requesting player only
	Remotes.NetworkState:FireClient(player, deviceList)
end)

-- Handle device data request (for configuration panel)
Remotes.RequestDeviceData.OnServerEvent:Connect(function(player, deviceID)
	print("[Server] Device data request from", player.Name, "for device:", deviceID)
	
	local device = DeviceManager:GetDevice(deviceID)
	
	if device then
		-- Send device data to requesting player
		local deviceData = {
			ID = device.ID,
			Type = device.Type,
			Position = device.Position,
			Config = device.Config,
			Owner = device.Owner.Name,
		}
		Remotes.DeviceData:FireClient(player, deviceData)
	else
		warn("[Server] Device not found:", deviceID)
		Remotes.DeviceData:FireClient(player, nil)
	end
end)

-- Handle connection creation
Remotes.CreateConnection.OnServerEvent:Connect(function(player, deviceA_ID, portA, deviceB_ID, portB, cableType)
	print("[Server] Connection request from", player.Name)
	
	local deviceA = DeviceManager:GetDevice(deviceA_ID)
	local deviceB = DeviceManager:GetDevice(deviceB_ID)
	
	if not deviceA or not deviceB then
		warn("[Server] Invalid devices for connection")
		return
	end
	
	local success, message, connection = ConnectionManager:CreateConnection(
		deviceA, portA, deviceB, portB, cableType
	)
	
	if success then
		-- Broadcast to all clients
		Remotes.ConnectionCreated:FireAllClients(connection)
		print("[Server]", message)
	else
		warn("[Server] Connection failed:", message)
	end
end)

-- Handle connection removal
Remotes.RemoveConnection.OnServerEvent:Connect(function(player, connectionID)
	print("[Server] Connection removal request from", player.Name)
	
	local success, message = ConnectionManager:RemoveConnection(connectionID)
	
	if success then
		-- Broadcast to all clients
		Remotes.ConnectionRemoved:FireAllClients(connectionID)
		print("[Server]", message)
	else
		warn("[Server] Connection removal failed:", message)
	end
end)

-- Handle connection state request
Remotes.RequestConnectionState.OnServerEvent:Connect(function(player)
	print("[Server] Connection state request from", player.Name)
	
	local allConnections = ConnectionManager:GetAllConnections()
	
	-- Convert to list format
	local connectionList = {}
	for _, connection in pairs(allConnections) do
		table.insert(connectionList, connection)
	end
	
	Remotes.ConnectionState:FireClient(player, connectionList)
end)

-- Handle player leaving
Players.PlayerRemoving:Connect(function(player)
	print("[Server] Player leaving:", player.Name)
	DeviceManager:OnPlayerRemoving(player)
end)

-- Handle ping request
Remotes.RequestPing.OnServerEvent:Connect(function(player, sourceDeviceID, destDeviceID)
	print("[Server] Ping request from", player.Name, "- Source:", sourceDeviceID, "Dest:", destDeviceID)
	
	local sourceDevice = DeviceManager:GetDevice(sourceDeviceID)
	
	if not sourceDevice then
		-- Send error result
		local errorResult = {
			Success = false,
			SourceIP = "0.0.0.0",
			DestIP = destDeviceID or "0.0.0.0",
			Path = {},
			PathNames = {},
			Latency = 0,
			TTL = 0,
			PacketsLost = 4,
			ErrorMessage = "Source device not found"
		}
		Remotes.PingResult:FireClient(player, errorResult)
		warn("[Server] Ping failed: Source device not found")
		return
	end
	
	-- Check if destDeviceID is an IP address (string with dots)
	local destDevice = nil
	if type(destDeviceID) == "string" and destDeviceID:match("^%d+%.%d+%.%d+%.%d+") then
		-- It's an IP address - find device by IP
		print("[Server] Searching for device with IP:", destDeviceID)
		local allDevices = DeviceManager:GetAllDevices()
		for id, device in pairs(allDevices) do
			if device.Config and device.Config.IP == destDeviceID then
				destDevice = device
				destDeviceID = id -- Update to actual device ID for NetworkSimulator
				print("[Server] Found device with IP", destDeviceID, "- ID:", id)
				break
			end
		end
	else
		-- It's a device ID
		destDevice = DeviceManager:GetDevice(destDeviceID)
	end
	
	if not destDevice then
		-- Send error result
		local errorResult = {
			Success = false,
			SourceIP = sourceDevice.Config.IP or "0.0.0.0",
			DestIP = type(destDeviceID) == "string" and destDeviceID:match("^%d+%.%d+%.%d+%.%d+") and destDeviceID or "0.0.0.0",
			Path = {},
			PathNames = {},
			Latency = 0,
			TTL = 0,
			PacketsLost = 4,
			ErrorMessage = "Destination host unreachable - Device with IP " .. tostring(destDeviceID) .. " not found"
		}
		Remotes.PingResult:FireClient(player, errorResult)
		warn("[Server] Ping failed: Destination device not found (IP:", destDeviceID, ")")
		return
	end
	
	-- Get all devices and connections
	local allDevices = DeviceManager:GetAllDevices()
	local allConnections = ConnectionManager:GetAllConnections()
	
	-- Simulate ping
	local result = NetworkSimulator:SimulatePing(
		sourceDeviceID,
		destDeviceID,
		allDevices,
		allConnections
	)
	
	-- Send result to client
	Remotes.PingResult:FireClient(player, result)
	
	if result.Success then
		print("[Server] Ping successful! Latency:", result.Latency, "ms")
	else
		print("[Server] Ping failed:", result.ErrorMessage)
	end
end)

-- Welcome message
Players.PlayerAdded:Connect(function(player)
	task.wait(1)
	print("[Server] Welcome", player.Name, "to Simulation Mikrotik!")
end)

print("[Simulation Mikrotik] Server ready!")
