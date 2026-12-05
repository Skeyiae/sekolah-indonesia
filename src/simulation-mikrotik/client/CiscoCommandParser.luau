-- CiscoCommandParser.luau
-- Parse Cisco IOS-style commands for Router and Switch

local CiscoCommandParser = {}

-- Command result structure
local function CreateResult(success: boolean, output: string?, error: string?, newMode: string?, newHostname: string?, updatedConfig: table?)
	return {
		success = success,
		output = output,
		error = error,
		newMode = newMode,
		newHostname = newHostname,
		updatedConfig = updatedConfig,
	}
end

-- Parse command based on current mode
function CiscoCommandParser:ParseCommand(command: string, currentMode: string, deviceConfig: table)
	-- Trim whitespace
	command = command:match("^%s*(.-)%s*$")
	
	-- Empty command
	if command == "" then
		return CreateResult(true, "")
	end
	
	-- Help command
	if command == "help" or command == "?" then
		return self:ShowHelp(currentMode)
	end
	
	-- Route to appropriate mode handler
	if currentMode == "user" then
		return self:ParseUserMode(command, deviceConfig)
	elseif currentMode == "privileged" then
		return self:ParsePrivilegedMode(command, deviceConfig)
	elseif currentMode == "config" then
		return self:ParseConfigMode(command, deviceConfig)
	elseif currentMode == "config-if" then
		return self:ParseConfigIfMode(command, deviceConfig)
	end
	
	return CreateResult(false, nil, "Unknown mode: " .. currentMode)
end

-- Show help based on mode
function CiscoCommandParser:ShowHelp(currentMode: string)
	local helpText = ""
	
	if currentMode == "user" then
		helpText = [[
User Mode Commands:
  enable              Enter privileged mode
  help, ?             Show this help
  exit                Close terminal
]]
	elseif currentMode == "privileged" then
		helpText = [[
Privileged Mode Commands:
  configure terminal  Enter configuration mode
  show running-config Show current configuration
  show ip interface   Show IP interface status
  disable             Return to user mode
  exit                Close terminal
  help, ?             Show this help
]]
	elseif currentMode == "config" then
		helpText = [[
Configuration Mode Commands:
  hostname NAME       Set device hostname
  interface TYPE      Enter interface configuration
    Example: interface FastEthernet0/0
  ip dhcp pool NAME   Configure DHCP pool (Router only)
  exit                Exit to privileged mode
  end                 Exit to privileged mode
  help, ?             Show this help
]]
	elseif currentMode == "config-if" then
		helpText = [[
Interface Configuration Mode Commands:
  ip address IP MASK  Set IP address and subnet mask
  no shutdown         Enable interface
  shutdown            Disable interface
  exit                Exit to config mode
  end                 Exit to privileged mode
  help, ?             Show this help
]]
	end
	
	return CreateResult(true, helpText)
end

-- Parse User Mode commands (>)
function CiscoCommandParser:ParseUserMode(command: string, deviceConfig: table)
	if command == "enable" then
		return CreateResult(true, "", nil, "privileged")
	elseif command == "exit" then
		return CreateResult(true, "Closing terminal...")
	else
		return CreateResult(false, nil, "% Invalid command. Type 'help' for available commands.")
	end
end

-- Parse Privileged Mode commands (#)
function CiscoCommandParser:ParsePrivilegedMode(command: string, deviceConfig: table)
	if command == "configure terminal" or command == "conf t" then
		return CreateResult(true, "Enter configuration commands, one per line. End with exit.", nil, "config")
		
	elseif command == "show running-config" or command == "sh run" then
		local output = self:ShowRunningConfig(deviceConfig)
		return CreateResult(true, output)
		
	elseif command == "show ip interface brief" or command == "sh ip int br" then
		local output = self:ShowIPInterfaceBrief(deviceConfig)
		return CreateResult(true, output)
		
	elseif command == "disable" then
		return CreateResult(true, "", nil, "user")
		
	elseif command == "exit" then
		return CreateResult(true, "Closing terminal...")
		
	else
		return CreateResult(false, nil, "% Invalid command. Type 'help' for available commands.")
	end
end

-- Parse Config Mode commands ((config)#)
function CiscoCommandParser:ParseConfigMode(command: string, deviceConfig: table)
	-- hostname command
	local hostname = command:match("^hostname%s+(.+)$")
	if hostname then
		deviceConfig.Hostname = hostname
		return CreateResult(true, "", nil, nil, hostname, deviceConfig)
	end
	
	-- interface command
	local interface = command:match("^interface%s+(.+)$") or command:match("^int%s+(.+)$")
	if interface then
		-- Store current interface for config-if mode
		deviceConfig._CurrentInterface = interface
		return CreateResult(true, "", nil, "config-if", nil, deviceConfig)
	end
	
	-- ip dhcp pool (Router only)
	local poolName = command:match("^ip%s+dhcp%s+pool%s+(.+)$")
	if poolName then
		-- TODO: Implement DHCP pool configuration
		return CreateResult(true, "DHCP pool configuration not yet implemented")
	end
	
	-- vlan command (Switch only)
	local vlanId = command:match("^vlan%s+(%d+)$")
	if vlanId then
		-- TODO: Implement VLAN configuration
		return CreateResult(true, "VLAN configuration not yet implemented")
	end
	
	if command == "exit" or command == "end" then
		return CreateResult(true, "", nil, "privileged")
	else
		return CreateResult(false, nil, "% Invalid command. Type 'help' for available commands.")
	end
end

-- Parse Config-If Mode commands ((config-if)#)
function CiscoCommandParser:ParseConfigIfMode(command: string, deviceConfig: table)
	-- ip address command
	local ip, mask = command:match("^ip%s+address%s+([%d%.]+)%s+([%d%.]+)$")
	if ip and mask then
		deviceConfig.IP = ip
		deviceConfig.SubnetMask = mask
		return CreateResult(true, "", nil, nil, nil, deviceConfig)
	end
	
	-- no shutdown command
	if command == "no shutdown" or command == "no shut" then
		deviceConfig.InterfaceEnabled = true
		return CreateResult(true, "Interface enabled")
	end
	
	-- shutdown command
	if command == "shutdown" then
		deviceConfig.InterfaceEnabled = false
		return CreateResult(true, "Interface disabled")
	end
	
	if command == "exit" then
		return CreateResult(true, "", nil, "config")
	elseif command == "end" then
		return CreateResult(true, "", nil, "privileged")
	else
		return CreateResult(false, nil, "% Invalid command. Type 'help' for available commands.")
	end
end

-- Show running configuration
function CiscoCommandParser:ShowRunningConfig(deviceConfig: table): string
	local config = string.format([[
Building configuration...

Current configuration:
!
version 15.1
!
hostname %s
!
interface FastEthernet0/0
 ip address %s %s
 no shutdown
!
interface FastEthernet0/1
 no ip address
 shutdown
!
ip default-gateway %s
!
line con 0
line vty 0 4
 login
!
end
]], 
		deviceConfig.Hostname or "Router",
		deviceConfig.IP or "0.0.0.0",
		deviceConfig.SubnetMask or "255.255.255.0",
		deviceConfig.Gateway or "0.0.0.0"
	)
	
	return config
end

-- Show IP interface brief
function CiscoCommandParser:ShowIPInterfaceBrief(deviceConfig: table): string
	local status = deviceConfig.InterfaceEnabled ~= false and "up" or "administratively down"
	local protocol = deviceConfig.InterfaceEnabled ~= false and "up" or "down"
	
	local output = string.format([[
Interface              IP-Address      OK? Method Status                Protocol
FastEthernet0/0        %s    YES manual %s                    %s
FastEthernet0/1        unassigned      YES NVRAM  administratively down down
]], 
		(deviceConfig.IP or "unassigned") .. string.rep(" ", 15 - #(deviceConfig.IP or "unassigned")),
		status .. string.rep(" ", 20 - #status),
		protocol
	)
	
	return output
end

return CiscoCommandParser
