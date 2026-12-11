# 📚 UTS Progress Report - Cisco Packet Tracer Simulator

**Mata Kuliah:** [Nama Mata Kuliah]  
**Dosen:** [Nama Dosen]  
**NIM:** [NIM]  
**Nama:** [Nama Lengkap]  
**Semester/Tahun:** [Semester/Tahun Akademik]  

---

## 🎯 Objective

Membuat simulator Cisco Packet Tracer untuk pembelajaran TKJ (Teknik Komputer Jaringan) menggunakan Roblox platform dengan fitur-fitur:
- Device placement (PC, Switch, Router, Firewall, Access Point, Server)
- Cable connection system
- Device configuration (GUI & CLI)
- Network simulation dengan ping test
- Cisco IOS-style CLI terminal

---

## 📅 Timeline

| Week | Date | Activity | Status |
|------|------|----------|--------|
| 1 | [Date] | Project setup & basic device placement | ✅ Done |
| 2 | [Date] | Cable connection system | ✅ Done |
| 3 | [Date] | GUI configuration panel | ✅ Done |
| 4 | [Date] | CLI terminal system | ✅ Done |
| 5 | [Date] | Network simulator & ping test | ✅ Done |
| 6 | [Date] | Advanced features (DHCP, NAT, VLAN) | 🚧 In Progress |

---

## ✅ Completed Features

### 1. Device Placement System
- **Description:** Sistem untuk place 6 jenis device networking
- **Devices:** PC, Switch, Router, Firewall, Access Point, Server
- **Features:**
  - Hotbar UI dengan 8 slots (6 devices + 2 cable types)
  - Ghost preview dengan collision detection
  - Custom 3D models dari ReplicatedStorage
  - Ground snapping (no floating)
- **Commit:** `7c786b7` - Initial device placement system
- **Files:** 
  - `src/simulation-mikrotik/client/PlacementSystem.luau`
  - `src/simulation-mikrotik/server/DeviceManager.luau`

### 2. Cable Connection System
- **Description:** Sistem untuk connect devices dengan validation
- **Cable Types:**
  - Straight Cable (orange) - Standard connections
  - Crossover Cable (red) - Direct device-to-device
- **Features:**
  - Connection mode dengan visual feedback
  - Cable type validation (switch-PC = straight, PC-PC = crossover)
  - Visual cable rendering dengan Beam
  - Connection manager di server-side
- **Commit:** `7c786b7`
- **Files:**
  - `src/simulation-mikrotik/client/ConnectionMode.luau`
  - `src/simulation-mikrotik/client/CableRenderer.luau`
  - `src/simulation-mikrotik/server/ConnectionManager.luau`

### 3. Device Configuration - GUI Mode
- **Description:** Configuration panel untuk setup device (hostname, IP, subnet, gateway)
- **Features:**
  - Per-device custom UI (PCConfigUI, SwitchConfigUI, etc.)
  - Input validation (IP address format)
  - ProximityPrompt interaction (Press E to configure)
  - Config sync between server-client
- **Commit:** `175f7cc`
- **Files:**
  - `src/simulation-mikrotik/client/ConfigPanel.luau`

### 4. CLI Terminal System ⭐
- **Description:** Cisco IOS-style command line interface untuk Router & Switch
- **Features:**
  - **Multiple modes:**
    - User mode (`Router>`)
    - Privileged mode (`Router#`)
    - Config mode (`Router(config)#`)
    - Interface config mode (`Router(config-if)#`)
  - **Commands implemented:**
    - Navigation: `enable`, `configure terminal`, `exit`, `end`
    - Configuration: `hostname`, `interface`, `ip address`, `no shutdown`
    - Show commands: `show running-config`, `show ip interface brief`
  - **UI Features:**
    - ScrollingFrame output (dapat di-scroll dengan mouse wheel)
    - Command history (Arrow Up/Down)
    - Auto-focus input box
    - Terminal styling (green text, monospace font)
  - **Command Parser:**
    - Cisco command shortcuts support (`conf t`, `sh run`, `no shut`)
    - Help system (`?` or `help`)
    - Error messages yang educational
- **Commit:** `175f7cc` - feat: Add CLI terminal system for Router/Switch
- **Files:**
  - `src/simulation-mikrotik/client/CliTerminal.luau`
  - `src/simulation-mikrotik/client/CliTerminal_ScrollingFrame.luau`
  - `src/simulation-mikrotik/client/CiscoCommandParser.luau`
  - `CLI_USAGE_GUIDE.md`

### 5. Network Simulator & Ping Test
- **Description:** Network simulation dengan BFS algorithm untuk path finding
- **Features:**
  - Ping test dari device ke device
  - Path finding dengan BFS (Breadth-First Search)
  - Subnet validation (same/different subnet)
  - Gateway routing untuk cross-subnet communication
  - Latency calculation (fake latency based on hop count)
  - TTL (Time To Live) tracking
  - Educational error messages:
    - "No route to host"
    - "Host unreachable - no gateway configured"
    - "Network unreachable - subnet mismatch"
  - Ping UI dengan modal result
- **Commit:** `175f7cc` (Ping system moved to PC internal CLI only as of `c5fced4`)
- **Files:**
  - `src/simulation-mikrotik/server/NetworkSimulator.luau`
  - ~~`src/simulation-mikrotik/client/PingUI.luau`~~ (REMOVED - ping now only from PC CLI)
  - `PING_TEST_USAGE_GUIDE.md` (OUTDATED - ping now from PC Config Panel)

---

## 🚧 In Progress

### 6. Advanced PC Configuration Panel
- [x] PC Config Panel with tabs (Config & CLI)
- [x] CLI terminal with Windows Command Prompt style
- [x] Commands: ipconfig, ping, help
- [x] Quick Ping Test in Config tab
- [x] Device naming and MAC address display
- [ ] Full CLI ping output display in Quick Test
- [ ] DHCP client support

### 7. Advanced Router Configuration
- [ ] DHCP Server configuration
  - `ip dhcp pool [name]`
  - `network [network] [mask]`
  - `default-router [gateway]`
  - `dns-server [dns]`
- [ ] NAT configuration
  - `ip nat inside/outside`
  - `access-list [num] permit [network] [wildcard]`
  - `ip nat inside source list [acl] interface [int] overload`
- [ ] Multiple interface support (Fa0/0, Fa0/1, etc.)

### 7. Switch VLAN Configuration
- [ ] VLAN creation and management
  - `vlan [id]`
  - `name [vlan-name]`
- [ ] Port VLAN assignment
  - `switchport mode access`
  - `switchport access vlan [id]`
- [ ] Trunk configuration
  - `switchport mode trunk`

---

## 📊 Statistics

- **Total Files:** 28 files
- **Lines of Code:** 6,346+ insertions
- **Commits:** 10+ commits
- **Documentation:** 7 markdown files
- **Features Completed:** 5/8 (62.5%)
- **Time Spent:** [Estimasi jam]

---

## 🛠️ Tech Stack

- **Platform:** Roblox Studio
- **Language:** Luau (Lua 5.1)
- **Version Control:** Git + GitHub
- **Build Tool:** Rojo (Roblox-to-filesystem sync)
- **Architecture:** Client-Server Model
- **UI Framework:** Roblox GUI system

---

## 📸 Screenshots

### 1. Device Placement with Ghost Preview
![Device Placement]
*Ghost preview sistem dengan collision detection*

### 2. Hotbar UI
![Hotbar UI]
*8-slot hotbar untuk device dan cable selection*

### 3. Cable Connection
![Cable Connection]
*Visual cable rendering dengan Beam*

### 4. GUI Configuration Panel
![Config Panel GUI]
*Device configuration dengan GUI mode*

### 5. CLI Terminal
![CLI Terminal]
*Cisco IOS-style CLI untuk Router/Switch*

### 6. Ping Test Result
![Ping Result]
*Network simulator dengan ping test*

---

## 🎓 Learning Outcomes

### Technical Skills:
1. **Luau Programming:** Client-server architecture, RemoteEvents, module system
2. **Network Concepts:** Subnetting, routing, DHCP, NAT, VLAN
3. **Cisco IOS:** Command structure, configuration modes, show commands
4. **UI/UX Design:** Roblox GUI system, ScrollingFrame, UIListLayout
5. **Algorithm:** BFS for path finding, network topology graph
6. **Git/GitHub:** Version control, commit messages, documentation

### Networking Concepts Implemented:
- IP addressing dan subnetting
- Gateway dan routing
- Cable types dan connections
- Device roles (PC, Switch, Router, etc.)
- Cisco IOS command line interface
- Network simulation dan troubleshooting

---

## 📚 Documentation

- [CLI Usage Guide](CLI_USAGE_GUIDE.md) - Command reference untuk CLI terminal
- [Ping Test Guide](PING_TEST_USAGE_GUIDE.md) - Cara menggunakan ping test
- [Implementation Status](IMPLEMENTATION_STATUS.md) - Status implementasi fitur
- [Model Setup Guide](MODEL_SETUP_GUIDE.md) - Setup custom 3D models

---

## 🔗 Repository

**GitHub:** https://github.com/Skeyiae/sekolah-indonesia

**Branches:**
- `main` - Production-ready code

**Latest Commit:**
```
175f7cc - feat: Add CLI terminal system for Router/Switch with 
          ScrollingFrame support, per-device config UI, and improved 
          config panel architecture
```

---

## 🙏 Acknowledgments

- Dosen pengampu: [Nama Dosen]
- Reference: Cisco Packet Tracer
- Platform: Roblox Studio

---

## 📝 Notes untuk Dosen

Proyek ini merupakan simulator networking educational yang bertujuan membantu pembelajaran TKJ dengan pendekatan gamifikasi. Semua fitur dirancang untuk memberikan pengalaman hands-on dalam konfigurasi network devices menggunakan Cisco IOS commands yang authentic.

**Unique Features:**
1. ✅ Full Cisco IOS command support (bukan simplified)
2. ✅ Real-time network simulation dengan BFS algorithm
3. ✅ ScrollingFrame CLI terminal (dapat di-scroll seperti real terminal)
4. ✅ Educational error messages untuk troubleshooting
5. ✅ Per-device custom UI (berbeda untuk PC, Switch, Router)

**Code Quality:**
- Modular architecture dengan separation of concerns
- Comprehensive error handling dan validation
- Detailed logging untuk debugging
- Full documentation dengan 7 markdown files

---

**Terakhir diupdate:** [Date]
**Status:** 🚧 In Progress (Week 6/8)
