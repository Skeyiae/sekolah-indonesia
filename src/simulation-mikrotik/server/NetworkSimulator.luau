-- NetworkSimulator.luau
-- Network simulation engine for ping tests and path finding

local NetworkSimulator = {}

-- Helper: Parse IP address into octets
local function ParseIP(ip: string): {number}?
	local parts = string.split(ip, ".")
	if #parts ~= 4 then
		return nil
	end
	
	local octets = {}
	for _, part in ipairs(parts) do
		local num = tonumber(part)
		if not num or num < 0 or num > 255 then
			return nil
		end
		table.insert(octets, num)
	end
	
	return octets
end

-- Helper: Parse subnet mask into octets
local function ParseSubnet(subnet: string): {number}?
	return ParseIP(subnet) -- Same format as IP
end

-- Helper: Check if two IPs are in the same subnet
local function IsSameSubnet(ip1: string, subnet1: string, ip2: string, subnet2: string): boolean
	-- Simple subnet check: if subnets match and first 3 octets match
	if subnet1 ~= subnet2 then
		return false
	end
	
	local parts1 = ParseIP(ip1)
	local parts2 = ParseIP(ip2)
	local subnetParts = ParseIP(subnet1)
	
	if not parts1 or not parts2 or not subnetParts then
		return false
	end
	
	-- Check which octets matter based on subnet mask
	-- For simplicity: 255.255.255.0 means first 3 octets must match
	if subnet1 == "255.255.255.0" then
		return parts1[1] == parts2[1] and parts1[2] == parts2[2] and parts1[3] == parts2[3]
	elseif subnet1 == "255.255.0.0" then
		return parts1[1] == parts2[1] and parts1[2] == parts2[2]
	elseif subnet1 == "255.0.0.0" then
		return parts1[1] == parts2[1]
	end
	
	-- Default: exact match
	return ip1 == ip2
end

-- Helper: Find path between two devices using BFS
function NetworkSimulator:CalculatePath(
	sourceDeviceID: string,
	destDeviceID: string,
	allDevices: table,
	allConnections: table
): ({string}?, boolean, string?)
	-- BFS to find shortest path
	local queue = {{device = sourceDeviceID, path = {sourceDeviceID}}}
	local visited = {[sourceDeviceID] = true}
	
	while #queue > 0 do
		local current = table.remove(queue, 1)
		
		-- Check if we reached destination
		if current.device == destDeviceID then
			return current.path, true, nil
		end
		
		-- Find all connected devices
		for _, connection in pairs(allConnections) do
			-- Skip inactive connections
			if connection.Status ~= "active" then
				continue
			end
			
			local neighbor = nil
			if connection.DeviceA == current.device then
				neighbor = connection.DeviceB
			elseif connection.DeviceB == current.device then
				neighbor = connection.DeviceA
			end
			
			-- Add unvisited neighbors to queue
			if neighbor and not visited[neighbor] then
				visited[neighbor] = true
				local newPath = {table.unpack(current.path)}
				table.insert(newPath, neighbor)
				table.insert(queue, {device = neighbor, path = newPath})
			end
		end
	end
	
	-- No path found
	return nil, false, "No route to host"
end

-- Helper: Validate connectivity between devices
function NetworkSimulator:ValidateConnectivity(
	sourceDevice: table,
	destDevice: table,
	path: {string},
	allDevices: table
): (boolean, {string})
	local issues = {}
	
	-- Check if source device has IP configured
	if not sourceDevice.Config.IP or sourceDevice.Config.IP == "" or sourceDevice.Config.IP == "0.0.0.0" then
		table.insert(issues, "Source device has no IP address configured")
		return false, issues
	end
	
	-- Check if destination device has IP configured
	if not destDevice.Config.IP or destDevice.Config.IP == "" or destDevice.Config.IP == "0.0.0.0" then
		table.insert(issues, "Destination device has no IP address configured")
		return false, issues
	end
	
	-- Check if all devices in path are powered on (we assume all are active for now)
	for _, deviceID in ipairs(path) do
		local device = allDevices[deviceID]
		if not device then
			table.insert(issues, "Device in path not found: " .. deviceID)
			return false, issues
		end
		
		-- Future: check device status
		-- if device.Status ~= "active" then
		--     table.insert(issues, "Device offline: " .. device.Config.Hostname or device.Type)
		--     return false, issues
		-- end
	end
	
	-- Check subnet compatibility
	local sourceIP = sourceDevice.Config.IP
	local sourceSubnet = sourceDevice.Config.Subnet or "255.255.255.0"
	local destIP = destDevice.Config.IP
	local destSubnet = destDevice.Config.Subnet or "255.255.255.0"
	
	local sameSubnet = IsSameSubnet(sourceIP, sourceSubnet, destIP, destSubnet)
	
	if not sameSubnet then
		-- Different subnet - need gateway configured
		local sourceGateway = sourceDevice.Config.Gateway
		
		if not sourceGateway or sourceGateway == "" or sourceGateway == "0.0.0.0" then
			table.insert(issues, "No gateway configured on source device")
			return false, issues
		end
		
		-- Check if there's a router in the path
		local hasRouter = false
		for _, deviceID in ipairs(path) do
			local device = allDevices[deviceID]
			if device and device.Type == "Router" then
				hasRouter = true
				break
			end
		end
		
		if not hasRouter then
			table.insert(issues, "No router in path for different subnets")
			return false, issues
		end
	end
	
	return true, issues
end

-- Helper: Calculate latency based on distance and hop count
function NetworkSimulator:CalculateLatency(path: {string}, allDevices: table): number
	local baseLatency = 1 -- 1ms base
	local hopCount = #path - 1
	
	-- Calculate total distance between devices
	local totalDistance = 0
	for i = 1, #path - 1 do
		local deviceA = allDevices[path[i]]
		local deviceB = allDevices[path[i + 1]]
		
		if deviceA and deviceB then
			local distance = (deviceA.Position - deviceB.Position).Magnitude
			totalDistance = totalDistance + distance
		end
	end
	
	-- Latency = base + (hops * 5ms) + (distance / 10)
	local latency = baseLatency + (hopCount * 5) + (totalDistance / 10)
	
	-- Round to 1 decimal place
	return math.floor(latency * 10 + 0.5) / 10
end

-- Main function: Simulate ping between two devices
function NetworkSimulator:SimulatePing(
	sourceDeviceID: string,
	destDeviceID: string,
	allDevices: table,
	allConnections: table
): table
	-- Get device instances
	local sourceDevice = allDevices[sourceDeviceID]
	local destDevice = allDevices[destDeviceID]
	
	-- Validate devices exist
	if not sourceDevice then
		return {
			Success = false,
			SourceIP = nil,
			DestIP = nil,
			Path = {},
			PathNames = {},
			Latency = 0,
			TTL = 0,
			PacketsLost = 0,
			ErrorMessage = "Source device not found"
		}
	end
	
	if not destDevice then
		return {
			Success = false,
			SourceIP = sourceDevice.Config.IP or "0.0.0.0",
			DestIP = nil,
			Path = {},
			PathNames = {},
			Latency = 0,
			TTL = 0,
			PacketsLost = 0,
			ErrorMessage = "Destination device not found"
		}
	end
	
	-- Check if pinging self
	if sourceDeviceID == destDeviceID then
		return {
			Success = true,
			SourceIP = sourceDevice.Config.IP or "0.0.0.0",
			DestIP = destDevice.Config.IP or "0.0.0.0",
			Path = {sourceDeviceID},
			PathNames = {sourceDevice.Config.Hostname or sourceDevice.Type},
			Latency = 0.1,
			TTL = 64,
			PacketsLost = 0,
			ErrorMessage = nil
		}
	end
	
	-- Calculate path
	local path, pathFound, pathError = self:CalculatePath(sourceDeviceID, destDeviceID, allDevices, allConnections)
	
	if not pathFound then
		return {
			Success = false,
			SourceIP = sourceDevice.Config.IP or "0.0.0.0",
			DestIP = destDevice.Config.IP or "0.0.0.0",
			Path = {},
			PathNames = {},
			Latency = 0,
			TTL = 0,
			PacketsLost = 4,
			ErrorMessage = pathError or "No route to host"
		}
	end
	
	-- Validate connectivity
	local valid, issues = self:ValidateConnectivity(sourceDevice, destDevice, path, allDevices)
	
	if not valid then
		return {
			Success = false,
			SourceIP = sourceDevice.Config.IP or "0.0.0.0",
			DestIP = destDevice.Config.IP or "0.0.0.0",
			Path = path,
			PathNames = self:GetPathNames(path, allDevices),
			Latency = 0,
			TTL = 0,
			PacketsLost = 4,
			ErrorMessage = issues[1] or "Connectivity validation failed"
		}
	end
	
	-- Calculate latency
	local latency = self:CalculateLatency(path, allDevices)
	
	-- Calculate TTL (64 - hop count)
	local hopCount = #path - 1
	local ttl = math.max(1, 64 - hopCount)
	
	-- Success!
	return {
		Success = true,
		SourceIP = sourceDevice.Config.IP or "0.0.0.0",
		DestIP = destDevice.Config.IP or "0.0.0.0",
		Path = path,
		PathNames = self:GetPathNames(path, allDevices),
		Latency = latency,
		TTL = ttl,
		PacketsLost = 0,
		ErrorMessage = nil
	}
end

-- Helper: Get device names for path visualization
function NetworkSimulator:GetPathNames(path: {string}, allDevices: table): {string}
	local names = {}
	
	for _, deviceID in ipairs(path) do
		local device = allDevices[deviceID]
		if device then
			local name = device.Config.Hostname or device.Type
			table.insert(names, name)
		else
			table.insert(names, "Unknown")
		end
	end
	
	return names
end

return NetworkSimulator
