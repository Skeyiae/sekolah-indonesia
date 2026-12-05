# CLI Terminal Usage Guide

## Overview
CLI Terminal telah diimplementasikan untuk **Router** dan **Switch** menggunakan Cisco IOS-style commands.

## UI Structure yang Dibutuhkan

```
StarterGui/ConfigUI/ConfigPanel/
├── CloseButton (TextButton)
├── ConfigFrame (Frame)
│   └── TextButton (Switch ke GUI mode)
├── CLIFrame (Frame)
│   └── TextButton (Switch ke CLI mode)
├── ConfigInsideFrame (Frame) -- Panel GUI
│   ├── HostInput (TextBox)
│   ├── IPInput (TextBox)
│   ├── SubnetInput (TextBox)
│   ├── GatewayInput (TextBox)
│   ├── SaveButton (TextButton)
│   └── CancelButton (TextButton)
└── ConfigCLI (Frame) -- Panel CLI
    ├── OutputBox (TextBox)
    │   ├── TextEditable = false
    │   ├── MultiLine = true
    │   ├── Font = RobotoMono
    │   ├── TextColor3 = RGB(0, 255, 0)
    │   └── BackgroundColor3 = RGB(12, 12, 12)
    └── InputBox (TextBox)
        ├── TextEditable = true
        ├── Font = RobotoMono
        └── ClearTextOnFocus = false
```

## Cara Kerja

### Mode Switching
- Klik button di **ConfigFrame** → Switch ke GUI mode (ConfigInsideFrame)
- Klik button di **CLIFrame** → Switch ke CLI mode (ConfigCLI)
- Config otomatis sync antara GUI dan CLI mode

### CLI Modes
CLI memiliki 4 mode (seperti Cisco):

1. **User Mode** (`Router>`)
   - Mode awal ketika buka CLI
   - Command terbatas
   
2. **Privileged Mode** (`Router#`)
   - Akses penuh untuk melihat config
   - Ketik `enable` dari user mode
   
3. **Config Mode** (`Router(config)#`)
   - Mode untuk konfigurasi device
   - Ketik `configure terminal` dari privileged mode
   
4. **Config-If Mode** (`Router(config-if)#`)
   - Mode untuk konfigurasi interface
   - Ketik `interface FastEthernet0/0` dari config mode

## Basic Commands

### User Mode (Router>)
```
enable              Enter privileged mode
help, ?             Show help
exit                Close terminal
```

### Privileged Mode (Router#)
```
configure terminal  Enter configuration mode (shortcut: conf t)
show running-config Show current configuration (shortcut: sh run)
show ip interface   Show IP interface status (shortcut: sh ip int br)
disable             Return to user mode
exit                Close terminal
```

### Config Mode (Router(config)#)
```
hostname NAME       Set device hostname
  Example: hostname MyRouter

interface TYPE      Enter interface configuration
  Example: interface FastEthernet0/0
  
exit                Exit to privileged mode
end                 Exit to privileged mode
```

### Config-If Mode (Router(config-if)#)
```
ip address IP MASK  Set IP address and subnet mask
  Example: ip address 192.168.1.1 255.255.255.0

no shutdown         Enable interface (shortcut: no shut)
shutdown            Disable interface
exit                Exit to config mode
end                 Exit to privileged mode
```

## Example Session

```
Router> enable
Router# configure terminal
Router(config)# hostname MyRouter
MyRouter(config)# interface FastEthernet0/0
MyRouter(config-if)# ip address 192.168.1.1 255.255.255.0
MyRouter(config-if)# no shutdown
MyRouter(config-if)# end
MyRouter# show ip interface brief
Interface              IP-Address      OK? Method Status                Protocol
FastEthernet0/0        192.168.1.1     YES manual up                    up
FastEthernet0/1        unassigned      YES NVRAM  administratively down down
MyRouter# show running-config
Building configuration...

Current configuration:
!
version 15.1
!
hostname MyRouter
!
interface FastEthernet0/0
 ip address 192.168.1.1 255.255.255.0
 no shutdown
!
interface FastEthernet0/1
 no ip address
 shutdown
!
ip default-gateway 0.0.0.0
!
line con 0
line vty 0 4
 login
!
end
MyRouter# exit
```

## Features

### ✅ Implemented
- Mode switching (user, privileged, config, config-if)
- Basic commands (enable, configure terminal, exit, end)
- Hostname configuration
- IP address configuration
- Interface enable/disable (no shutdown/shutdown)
- Show running-config
- Show ip interface brief
- Command history (Arrow Up/Down)
- Help system (? or help)
- Cisco-style command shortcuts (conf t, sh run, no shut)

### 🚧 Future Features (Not Yet Implemented)
- DHCP pool configuration
- NAT configuration
- VLAN configuration (Switch)
- Access list configuration
- Multiple interface support
- Save configuration to NVRAM
- Copy running-config to startup-config

## Device Support

| Device Type | GUI Mode | CLI Mode |
|-------------|----------|----------|
| PC          | ✅       | ❌       |
| Router      | ✅       | ✅       |
| Switch      | ✅       | ✅       |
| Firewall    | ✅       | ❌       |
| Access Point| ✅       | ❌       |
| Server      | ✅       | ❌       |

## Technical Notes

### Config Synchronization
- Config otomatis sync antara GUI dan CLI mode
- Ketika switch dari CLI ke GUI: config dari CLI akan tampil di GUI form
- Ketika switch dari GUI ke CLI: config dari GUI form akan apply ke CLI session
- Ketika save (baik dari GUI atau CLI): config tersimpan ke server

### Command History
- Gunakan **Arrow Up (↑)** untuk command sebelumnya
- Gunakan **Arrow Down (↓)** untuk command selanjutnya
- History tersimpan selama CLI session aktif

### Styling
- **Font**: RobotoMono (monospace)
- **Text Color**: RGB(0, 255, 0) - Green (terminal classic style)
- **Background**: RGB(12, 12, 12) - Almost black
- **Input Background**: RGB(20, 20, 20) - Slightly lighter

## Files

- `CliTerminal.luau` - CLI terminal handler (input/output, history, mode management)
- `CiscoCommandParser.luau` - Cisco command parser (command processing)
- `ConfigPanel.luau` - Updated to support both GUI and CLI modes

## Testing

1. Rojo harus running (`rojo serve`)
2. Join game di Roblox Studio
3. Place Router atau Switch
4. Press **E** untuk configure
5. Klik button CLI untuk switch ke CLI mode
6. Test commands di CLI terminal
7. Switch balik ke GUI mode untuk verify config sync
8. Click Save untuk simpan config ke server
