# Ping Test - Quick Reference Card

## File Structure
```
src/simulation-mikrotik/
├── server/
│   ├── NetworkSimulator.luau     ✨ NEW - Ping simulation engine
│   ├── init.server.luau          📝 UPDATED - Added ping handler
│   ├── DeviceManager.luau
│   └── ConnectionManager.luau
├── client/
│   ├── PingUI.luau               ✨ NEW - Ping UI system
│   ├── init.client.luau          📝 UPDATED - Added PingUI integration
│   ├── HotbarUI.luau
│   ├── PlacementSystem.luau
│   ├── DeviceRaycast.luau
│   ├── ConnectionMode.luau
│   ├── ConfigPanel.luau
│   └── CableRenderer.luau
└── shared/
    ├── NetworkRemotes.luau       📝 UPDATED - Added RequestPing & PingResult
    └── DeviceTypes.luau
```

## API Reference

### NetworkSimulator (Server)

#### `SimulatePing(sourceDeviceID, destDeviceID, allDevices, allConnections)`
Main ping function.
**Returns:** Ping result object

#### `CalculatePath(sourceDeviceID, destDeviceID, allDevices, allConnections)`
Finds network path using BFS.
**Returns:** path (array), success (boolean), error (string)

#### `ValidateConnectivity(sourceDevice, destDevice, path, allDevices)`
Validates if ping can succeed.
**Returns:** valid (boolean), issues (array)

#### `CalculateLatency(path, allDevices)`
Calculates realistic latency.
**Returns:** latency (number in ms)

### PingUI (Client)

#### `Init()`
Initializes ping UI system.

#### `StartPingMode()`
Activates device selection mode.

#### `CancelPingMode()`
Exits ping mode.

#### `SelectDevice(deviceID)`
Handles device selection (called by DeviceRaycast).

#### `ShowResult(pingResult)`
Displays result modal with ping data.

## Remote Events

### RequestPing
**Direction:** Client → Server
**Parameters:** sourceDeviceID (string), destDeviceID (string)
**Purpose:** Request ping simulation

### PingResult
**Direction:** Server → Client
**Parameters:** pingResult (table)
**Purpose:** Send ping result to client

## Data Structures

### Ping Result Object
```lua
{
  Success = boolean,           -- true if ping succeeded
  SourceIP = string,          -- Source device IP
  DestIP = string,            -- Destination device IP
  Path = {string},            -- Array of device IDs in path
  PathNames = {string},       -- Array of device names/hostnames
  Latency = number,           -- Latency in milliseconds
  TTL = number,               -- Time To Live (64 - hops)
  PacketsLost = number,       -- 0 for success, 4 for failure
  ErrorMessage = string?      -- nil if success, error description if failed
}
```

## Connectivity Rules

| Scenario | Source Gateway | Router in Path | Result |
|----------|---------------|----------------|--------|
| Same subnet | Not needed | Not needed | ✓ Success |
| Different subnet | Required | Required | ✓ Success |
| Different subnet | Missing | Any | ✗ "No gateway configured" |
| Different subnet | Present | Missing | ✗ "No router in path" |
| No physical path | Any | Any | ✗ "No route to host" |
| Missing IP | Any | Any | ✗ "No IP configured" |

## Error Messages

| Error | Cause | Fix |
|-------|-------|-----|
| "No route to host" | No physical connection | Add cables |
| "No gateway configured on source device" | Cross-subnet without gateway | Set gateway |
| "Source device has no IP address configured" | IP not set | Configure IP |
| "Destination device has no IP address configured" | IP not set | Configure IP |
| "No router in path for different subnets" | Need routing | Add router |
| "Device not found" | Invalid device ID | Check device exists |

## Formulas

### Latency Calculation
```
Latency = 1 + (hopCount × 5) + (totalDistance / 10)
```
- Base: 1ms
- Per hop: 5ms
- Distance: Studs / 10

### TTL Calculation
```
TTL = max(1, 64 - hopCount)
```
- Starts at 64
- Decreases per hop
- Minimum 1

## UI Components

### Ping Button
- **Location:** Top-right corner
- **Size:** 120×40px
- **Color:** Blue (RGB 0,122,204)
- **Active Color:** Red (RGB 204,0,0)
- **Icon:** 🔍
- **Text:** "Ping Test" / "Cancel Ping"

### Result Panel
- **Size:** 450×400px
- **Position:** Centered
- **Background:** Dark gray (RGB 30,30,30)
- **Success Color:** Green (RGB 0,255,0)
- **Failure Color:** Red (RGB 255,0,0)

### Hint Label
- **Size:** 300×40px
- **Position:** Top center (below button)
- **Messages:**
  - "Select source device"
  - "Select destination device"
  - "Sending ping..."

## Testing Checklist

### Basic Tests
- [ ] Same subnet ping (should succeed)
- [ ] Self-ping (should succeed, 0.1ms)
- [ ] No connection (should fail, "No route to host")
- [ ] No IP on source (should fail, "No IP configured")
- [ ] No IP on destination (should fail, "No IP configured")

### Gateway Tests
- [ ] Cross-subnet with gateway (should succeed)
- [ ] Cross-subnet without gateway (should fail, "No gateway configured")
- [ ] Gateway set but no router (should fail, "No router in path")

### UI Tests
- [ ] Button toggles active/inactive
- [ ] Cursor changes to crosshair
- [ ] Hints display correctly
- [ ] Result panel shows success data
- [ ] Result panel shows error data
- [ ] "Ping Again" button works
- [ ] "Close" button works

### Integration Tests
- [ ] Works with existing device placement
- [ ] Works with existing connection system
- [ ] Works with existing config panel
- [ ] Doesn't interfere with ConnectionMode
- [ ] Multiple pings work correctly

## Common Issues & Solutions

### Issue: "Module not found"
**Solution:** Check file paths and module names match exactly

### Issue: Ping button not appearing
**Solution:** Verify PingUI:Init() is called in client init

### Issue: Device click not working in ping mode
**Solution:** Check DeviceRaycast integration and PingUI.isActive check

### Issue: Result panel not showing
**Solution:** Verify PingResult remote event handler exists

### Issue: Path calculation fails
**Solution:** Check all connections are properly stored in ConnectionManager

### Issue: Latency is 0 or negative
**Solution:** Verify device Position values are set correctly

## Performance Notes

- BFS path finding: O(V + E) where V = devices, E = connections
- Efficient for typical topologies (< 100 devices)
- No continuous updates needed (on-demand only)
- Result panel creates GUI on-demand, destroys when closed

## Code Style

- **Naming:** PascalCase for functions, camelCase for variables
- **Comments:** Descriptive function headers
- **Error Handling:** Always validate inputs
- **Logging:** Use print() for important events
- **Types:** Use Luau type annotations where helpful

## Extension Points

Want to add features? Here's where:

1. **Packet Animation:**
   - Modify: `PingUI:ShowResult()`
   - Add: Animation code in CableRenderer

2. **Configurable Packet Count:**
   - Modify: `NetworkSimulator:SimulatePing()`
   - Add: Parameter for packet count

3. **Packet Loss Simulation:**
   - Modify: Connection validation logic
   - Add: Reliability property to connections

4. **Traceroute Mode:**
   - Add: `NetworkSimulator:Traceroute()`
   - New UI: Traceroute result display

5. **Historical Statistics:**
   - Add: Ping history storage
   - New UI: Statistics panel

## Support & Debugging

### Enable Debug Logging
Look for these console messages:
- `[PingUI] Ping mode activated`
- `[Server] Ping request from [Player]`
- `[Server] Ping successful! Latency: X ms`
- `[Client] Ping result received`

### Common Debug Points
1. Check if remote events exist: `Remotes.RequestPing`
2. Verify device IDs are valid
3. Check connection data structure
4. Verify IP address format (x.x.x.x)
5. Ensure devices have Config.IP property

## Version History

### v1.0 (Current)
- ✅ Basic ping functionality
- ✅ Path finding (BFS)
- ✅ Connectivity validation
- ✅ Latency calculation
- ✅ TTL calculation
- ✅ UI with result display
- ✅ Educational error messages
- ✅ Path visualization

### Future Versions
- 🔜 Packet animation
- 🔜 Traceroute mode
- 🔜 Ping history
- 🔜 Packet loss simulation
- 🔜 Response time variation
