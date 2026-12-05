# Ping Test Feature Implementation

## Overview
Complete implementation of a Cisco Packet Tracer-style Ping Test system for the Network Simulator. This feature allows students to test network connectivity between devices and understand why connections succeed or fail.

## Files Created

### 1. NetworkSimulator.luau (`src/simulation-mikrotik/server/NetworkSimulator.luau`)
**Purpose:** Server-side network simulation engine

**Key Functions:**
- `CalculatePath(sourceDeviceID, destDeviceID, allDevices, allConnections)` - Uses BFS algorithm to find the shortest network path between two devices through physical connections
- `ValidateConnectivity(sourceDevice, destDevice, path, allDevices)` - Validates if a ping can succeed by checking:
  - IP addresses are configured
  - Devices are in the same subnet OR have a gateway configured
  - All devices in path are powered on
  - Router exists in path for cross-subnet communication
- `CalculateLatency(path, allDevices)` - Calculates realistic latency based on:
  - Base latency (1ms)
  - Hop count (5ms per hop)
  - Physical distance between devices (distance/10)
- `SimulatePing(sourceDeviceID, destDeviceID, allDevices, allConnections)` - Main ping function that orchestrates path finding, validation, and result generation

**Ping Result Object:**
```lua
{
  Success = true/false,
  SourceIP = "192.168.1.10",
  DestIP = "192.168.1.20",
  Path = {deviceID1, deviceID2, deviceID3},
  PathNames = {"PC-1", "Switch", "PC-2"},
  Latency = 15.3, -- milliseconds
  TTL = 64,
  PacketsLost = 0 or 4,
  ErrorMessage = nil or "Error description"
}
```

**Educational Error Messages:**
- "No route to host" - No physical path exists
- "No gateway configured on source device" - Cross-subnet ping without gateway
- "Source/Destination device has no IP address configured" - IP not set
- "No router in path for different subnets" - Need router for routing
- "Device not found" - Device ID invalid

### 2. PingUI.luau (`src/simulation-mikrotik/client/PingUI.luau`)
**Purpose:** Client-side ping test UI system

**Key Features:**
- **Ping Mode Button** - Blue button in top-right corner (🔍 Ping Test)
- **Two-Step Device Selection:**
  1. Click button to activate ping mode (crosshair cursor appears)
  2. Click source device → "Select destination device" hint
  3. Click destination device → Sends ping request
- **Result Modal Panel:**
  - Success: Green checkmark, latency, TTL, path visualization
  - Failed: Red X, error message, packet loss indication
  - Path display: "PC-1 → Switch → Router → PC-2"
  - Packets sent/received statistics
- **User Experience:**
  - Crosshair cursor during device selection
  - Context-aware hints
  - "Ping Again" and "Close" buttons
  - Dark theme matching existing UI

**Key Functions:**
- `ShowPingButton()` - Creates the ping test button
- `StartPingMode()` - Activates device selection mode
- `CancelPingMode()` - Exits ping mode
- `SelectDevice(deviceID)` - Handles device selection logic
- `ShowResult(pingResult)` - Displays result modal with formatted data
- `Init()` - Initializes the UI

### 3. NetworkRemotes.luau (Updated)
**New Remotes Added:**
- `RequestPing` - Client → Server (sourceDeviceID, destDeviceID)
- `PingResult` - Server → Client (pingResult object)

## Integration Points

### Server Init (`src/simulation-mikrotik/server/init.server.luau`)
- Added `NetworkSimulator` module import
- Added `RequestPing` event handler that:
  1. Validates source and destination devices exist
  2. Gets all devices and connections
  3. Calls `NetworkSimulator:SimulatePing()`
  4. Sends result back to client via `PingResult` event

### Client Init (`src/simulation-mikrotik/client/init.client.luau`)
- Added `PingUI` module import
- Initialized PingUI with `PingUI:Init()`
- Updated `DeviceRaycast.onDeviceClicked` to check if `PingUI.isActive` first
- Added `PingResult` event handler to display results via `PingUI:ShowResult()`

## How It Works

### Workflow:
1. **Student clicks "Ping Test" button** → Ping mode activates
2. **Student clicks first device** → Source selected, prompt for destination
3. **Student clicks second device** → Ping request sent to server
4. **Server processes ping:**
   - Finds path using BFS algorithm
   - Validates IP configuration and connectivity rules
   - Calculates latency and TTL
   - Returns success/failure result
5. **Client displays result modal** → Shows success/failure with details

### Network Validation Rules:
- **Same Subnet:** IP addresses must match in first 3 octets (for /24)
- **Different Subnet:** Source must have gateway configured AND router must exist in path
- **No Gateway:** Fails with "No gateway configured"
- **No Physical Path:** Fails with "No route to host"
- **Missing IP:** Fails with "No IP address configured"

### Latency Calculation:
```
Latency = 1ms (base) + (hop_count × 5ms) + (total_distance / 10)
```

### TTL Calculation:
```
TTL = max(1, 64 - hop_count)
```

## Educational Value

This feature teaches students:
1. **Network Layer Concepts:**
   - IP addressing and subnets
   - Default gateway configuration
   - Routing between subnets
   - TTL (Time To Live) values

2. **Troubleshooting Skills:**
   - Why pings fail (no gateway, wrong subnet, no route)
   - Path visualization to understand packet flow
   - Physical vs logical connectivity

3. **Network Design:**
   - Importance of proper IP configuration
   - Need for routers in multi-subnet networks
   - Impact of physical topology on latency

## UI/UX Features

- **Visual Feedback:**
  - Crosshair cursor during selection
  - Button color changes (Blue → Red when active)
  - Clear hint messages
  - Success/failure color coding (Green/Red)

- **Modal Design:**
  - 450×400px centered panel
  - Dark theme (RGB 30,30,30)
  - Rounded corners
  - Semi-transparent overlay
  - Clear typography (Gotham font)

- **Accessibility:**
  - Large click targets (buttons)
  - High contrast text
  - Clear visual hierarchy
  - Icon + text labels

## Testing Scenarios

### Success Cases:
1. **Same subnet ping:** PC (192.168.1.10) → PC (192.168.1.20)
2. **Cross-subnet with router:** PC1 (192.168.1.10) → Router → PC2 (192.168.2.10)
3. **Self-ping:** Device pinging itself (0.1ms latency)

### Failure Cases:
1. **No physical connection:** Devices not connected by cables
2. **No gateway configured:** Cross-subnet ping without gateway
3. **Missing IP:** Device has IP "0.0.0.0" or empty
4. **No router in path:** Different subnets without router between them

## Future Enhancements

Possible additions:
- Animated packet visualization along cables during ping
- Configurable packet count (currently fixed at 4)
- Packet loss simulation for unreliable connections
- Response time variation
- Traceroute functionality
- ICMP echo details

## Code Quality

- **Modular Design:** Separate server/client responsibilities
- **Error Handling:** Comprehensive validation and error messages
- **Educational Focus:** Clear error messages explain WHY failures occur
- **Scalable:** Easy to add more network simulation features
- **Maintainable:** Well-commented and structured code
