-- NetworkRemotes.luau
-- Setup all RemoteEvents for Simulation Mikrotik communication

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create Remotes folder if it doesn't exist
local RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not RemotesFolder then
	RemotesFolder = Instance.new("Folder")
	RemotesFolder.Name = "Remotes"
	RemotesFolder.Parent = ReplicatedStorage
end

-- Create MikrotikLab folder for our remotes
local MikrotikFolder = RemotesFolder:FindFirstChild("MikrotikLab")
if not MikrotikFolder then
	MikrotikFolder = Instance.new("Folder")
	MikrotikFolder.Name = "MikrotikLab"
	MikrotikFolder.Parent = RemotesFolder
end

-- Helper function to create or get RemoteEvent
local function getOrCreateRemote(name: string): RemoteEvent
	local remote = MikrotikFolder:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = MikrotikFolder
	end
	return remote
end

-- Remote Events for Device Management
local Remotes = {
	-- Device Placement
	PlaceDevice = getOrCreateRemote("PlaceDevice"),
	-- Fired: Client -> Server(deviceType, position)
	-- Listened: Server receives device placement request

	DevicePlaced = getOrCreateRemote("DevicePlaced"),
	-- Fired: Server -> All Clients(deviceInstance)
	-- Listened: Clients receive notification of new device

	-- Device Removal
	RemoveDevice = getOrCreateRemote("RemoveDevice"),
	-- Fired: Client -> Server(deviceID)
	-- Listened: Server receives device removal request

	DeviceRemoved = getOrCreateRemote("DeviceRemoved"),
	-- Fired: Server -> All Clients(deviceID)
	-- Listened: Clients receive notification of device removal

	-- Device Configuration
	UpdateDeviceConfig = getOrCreateRemote("UpdateDeviceConfig"),
	-- Fired: Client -> Server(deviceID, config)
	-- Listened: Server receives configuration update

	DeviceConfigUpdated = getOrCreateRemote("DeviceConfigUpdated"),
	-- Fired: Server -> All Clients(deviceID, config)
	-- Listened: Clients receive config update notification

	-- Network State Sync
	RequestNetworkState = getOrCreateRemote("RequestNetworkState"),
	-- Fired: Client -> Server()
	-- Listened: Server receives request for full network state

	NetworkState = getOrCreateRemote("NetworkState"),
	-- Fired: Server -> Client({devices})
	-- Listened: Client receives full network state

	-- Device Interaction
	RequestDeviceData = getOrCreateRemote("RequestDeviceData"),
	-- Fired: Client -> Server(deviceID)
	-- Listened: Server sends device data for configuration

	DeviceData = getOrCreateRemote("DeviceData"),
	-- Fired: Server -> Client(deviceData)
	-- Listened: Client receives device data to open config panel

	GetDeviceInfo = getOrCreateRemote("GetDeviceInfo"),
	-- Fired: Client -> Server(deviceID)
	-- Listened: Server receives info request

	DeviceInfo = getOrCreateRemote("DeviceInfo"),
	-- Fired: Server -> Client(deviceInfo)
	-- Listened: Client receives device info

	-- Connection Management
	CreateConnection = getOrCreateRemote("CreateConnection"),
	-- Fired: Client -> Server(deviceA_ID, portA, deviceB_ID, portB, cableType)
	-- Listened: Server creates connection between devices

	ConnectionCreated = getOrCreateRemote("ConnectionCreated"),
	-- Fired: Server -> All Clients(connectionData)
	-- Listened: Clients receive notification of new connection

	RemoveConnection = getOrCreateRemote("RemoveConnection"),
	-- Fired: Client -> Server(connectionID)
	-- Listened: Server removes connection

	ConnectionRemoved = getOrCreateRemote("ConnectionRemoved"),
	-- Fired: Server -> All Clients(connectionID)
	-- Listened: Clients receive notification of connection removal

	RequestConnectionState = getOrCreateRemote("RequestConnectionState"),
	-- Fired: Client -> Server()
	-- Listened: Server sends all connections

	ConnectionState = getOrCreateRemote("ConnectionState"),
	-- Fired: Server -> Client({connections})
	-- Listened: Client receives all connections

	-- Ping Test
	RequestPing = getOrCreateRemote("RequestPing"),
	-- Fired: Client -> Server(sourceDeviceID, destDeviceID)
	-- Listened: Server receives ping request

	PingResult = getOrCreateRemote("PingResult"),
	-- Fired: Server -> Client(pingResult)
	-- Listened: Client receives ping result
}

return Remotes
