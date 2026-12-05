-- ConnectionManager.luau
-- Manage network connections between devices

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)

local ConnectionManager = {}
ConnectionManager.connections = {} -- {connectionID: connectionData}

-- Port count configuration per device type
local PORT_CONFIG = {
	PC = 1,
	Switch = 8,
	Router = 4,
	Firewall = 2,
	AccessPoint = 1,
	Server = 2,
}

-- Connection data structure:
-- {
--   ID = "connection-guid",
--   DeviceA = deviceID,
--   PortA = portNumber,
--   DeviceB = deviceID,
--   PortB = portNumber,
--   CableType = "Straight" or "Crossover",
--   Status = "active" or "inactive"
-- }

-- Helper: Get port count for a device type
local function GetPortCount(deviceType: string): number
	return PORT_CONFIG[deviceType] or 0
end

-- Helper: Check if a port is already in use
local function IsPortInUse(deviceID: string, portNumber: number, connections: table): boolean
	for _, connection in pairs(connections) do
		if (connection.DeviceA == deviceID and connection.PortA == portNumber)
			or (connection.DeviceB == deviceID and connection.PortB == portNumber) then
			return true
		end
	end
	return false
end

-- Helper: Check if devices are of the same type category
local function AreSameTypeCategory(deviceTypeA: string, deviceTypeB: string): boolean
	-- Define type categories for crossover cable validation
	local typeCategories = {
		EndDevice = { "PC", "Server" },
		NetworkDevice = { "Switch", "Router", "Firewall" },
		Wireless = { "AccessPoint" },
	}

	-- Find category for each device
	local categoryA, categoryB = nil, nil

	for categoryName, types in pairs(typeCategories) do
		if table.find(types, deviceTypeA) then
			categoryA = categoryName
		end
		if table.find(types, deviceTypeB) then
			categoryB = categoryName
		end
	end

	return categoryA == categoryB
end

-- Validate if a connection between two devices with a specific cable type is valid
function ConnectionManager:ValidateConnection(deviceA: table, deviceB: table, cableType: string): (boolean, string?)
	if not deviceA or not deviceB then
		return false, "Invalid devices provided"
	end

	if deviceA.ID == deviceB.ID then
		return false, "Cannot connect a device to itself"
	end

	-- Normalize cable type (accept both "Straight" and "StraightCable")
	local normalizedCableType = cableType
	if cableType == "StraightCable" then
		normalizedCableType = "Straight"
	elseif cableType == "CrossoverCable" then
		normalizedCableType = "Crossover"
	end

	-- Validate cable type
	if normalizedCableType ~= "Straight" and normalizedCableType ~= "Crossover" then
		return false, "Invalid cable type. Must be 'Straight' or 'Crossover' (received: " .. cableType .. ")"
	end

	local sameType = AreSameTypeCategory(deviceA.Type, deviceB.Type)

	-- Straight cable: Different device types (PC to Switch, etc)
	-- Crossover cable: Same device types (Router to Router, PC to PC)
	if normalizedCableType == "Straight" and sameType then
		return false, "Straight cable requires different device type categories (e.g., PC to Switch)"
	end

	if normalizedCableType == "Crossover" and not sameType then
		return false, "Crossover cable requires same device type categories (e.g., PC to PC, Router to Router)"
	end

	return true, nil
end

-- Create a new connection between two devices
function ConnectionManager:CreateConnection(
	deviceA: table,
	portA: number,
	deviceB: table,
	portB: number,
	cableType: string
): (boolean, string, table?)
	-- Validate devices
	if not deviceA or not deviceB then
		return false, "Invalid devices provided", nil
	end

	-- Normalize cable type (accept both "Straight" and "StraightCable")
	local normalizedCableType = cableType
	if cableType == "StraightCable" then
		normalizedCableType = "Straight"
	elseif cableType == "CrossoverCable" then
		normalizedCableType = "Crossover"
	end

	-- Validate cable type and device compatibility
	local valid, errMsg = self:ValidateConnection(deviceA, deviceB, cableType)
	if not valid then
		return false, errMsg or "Invalid connection", nil
	end

	-- Validate port numbers
	local portCountA = GetPortCount(deviceA.Type)
	local portCountB = GetPortCount(deviceB.Type)

	if portA < 1 or portA > portCountA then
		return false, string.format("Invalid port for %s. Valid range: 1-%d", deviceA.Type, portCountA), nil
	end

	if portB < 1 or portB > portCountB then
		return false, string.format("Invalid port for %s. Valid range: 1-%d", deviceB.Type, portCountB), nil
	end

	-- Check if ports are already in use
	if IsPortInUse(deviceA.ID, portA, self.connections) then
		return false, string.format("Port %d on device A is already in use", portA), nil
	end

	if IsPortInUse(deviceB.ID, portB, self.connections) then
		return false, string.format("Port %d on device B is already in use", portB), nil
	end

	-- Create connection
	local connectionID = HttpService:GenerateGUID(false)
	local connection = {
		ID = connectionID,
		DeviceA = deviceA.ID,
		PortA = portA,
		DeviceB = deviceB.ID,
		PortB = portB,
		CableType = normalizedCableType, -- Store normalized type
		Status = "active",
	}

	-- Store connection
	self.connections[connectionID] = connection

	print(
		"[ConnectionManager] Created connection",
		connectionID,
		"between",
		deviceA.ID,
		"(port",
		portA,
		") and",
		deviceB.ID,
		"(port",
		portB,
		") using",
		normalizedCableType,
		"cable"
	)

	return true, "Connection created successfully", connection
end

-- Remove a connection by ID
function ConnectionManager:RemoveConnection(connectionID: string): (boolean, string)
	local connection = self.connections[connectionID]

	if not connection then
		return false, "Connection not found: " .. connectionID
	end

	-- Remove connection
	self.connections[connectionID] = nil

	print("[ConnectionManager] Removed connection", connectionID)

	return true, "Connection removed successfully"
end

-- Get all connections for a specific device
function ConnectionManager:GetDeviceConnections(deviceID: string): {table}
	local deviceConnections = {}

	for _, connection in pairs(self.connections) do
		if connection.DeviceA == deviceID or connection.DeviceB == deviceID then
			table.insert(deviceConnections, connection)
		end
	end

	return deviceConnections
end

-- Get all connections
function ConnectionManager:GetAllConnections(): table
	return self.connections
end

-- Clean up connections when a device is removed
function ConnectionManager:OnDeviceRemoved(deviceID: string): number
	local removedCount = 0
	local connectionsToRemove = {}

	-- Find all connections involving this device
	for connectionID, connection in pairs(self.connections) do
		if connection.DeviceA == deviceID or connection.DeviceB == deviceID then
			table.insert(connectionsToRemove, connectionID)
		end
	end

	-- Remove the connections
	for _, connectionID in ipairs(connectionsToRemove) do
		self.connections[connectionID] = nil
		removedCount = removedCount + 1
	end

	if removedCount > 0 then
		print("[ConnectionManager] Removed", removedCount, "orphaned connections for device", deviceID)
	end

	return removedCount
end

-- Get connection count
function ConnectionManager:GetConnectionCount(): number
	local count = 0
	for _ in pairs(self.connections) do
		count = count + 1
	end
	return count
end

-- Clear all connections (for testing)
function ConnectionManager:ClearAllConnections()
	self.connections = {}
	print("[ConnectionManager] All connections cleared")
end

-- Get available ports for a device
function ConnectionManager:GetAvailablePorts(deviceID: string, deviceType: string): {number}
	local portCount = GetPortCount(deviceType)
	local availablePorts = {}

	for port = 1, portCount do
		if not IsPortInUse(deviceID, port, self.connections) then
			table.insert(availablePorts, port)
		end
	end

	return availablePorts
end

-- Check if a specific port is available
function ConnectionManager:IsPortAvailable(deviceID: string, portNumber: number): boolean
	return not IsPortInUse(deviceID, portNumber, self.connections)
end

-- Get connection by device and port
function ConnectionManager:GetConnectionByPort(deviceID: string, portNumber: number): table?
	for _, connection in pairs(self.connections) do
		if (connection.DeviceA == deviceID and connection.PortA == portNumber)
			or (connection.DeviceB == deviceID and connection.PortB == portNumber) then
			return connection
		end
	end
	return nil
end

-- Update connection status
function ConnectionManager:SetConnectionStatus(connectionID: string, status: string): (boolean, string)
	local connection = self.connections[connectionID]

	if not connection then
		return false, "Connection not found: " .. connectionID
	end

	if status ~= "active" and status ~= "inactive" then
		return false, "Invalid status. Must be 'active' or 'inactive'"
	end

	connection.Status = status

	print("[ConnectionManager] Updated connection", connectionID, "status to", status)

	return true, "Connection status updated successfully"
end

return ConnectionManager
