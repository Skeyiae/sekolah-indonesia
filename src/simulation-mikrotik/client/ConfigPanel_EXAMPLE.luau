-- ConfigPanel_EXAMPLE.luau
-- Example usage of ConfigPanel for device configuration

local ConfigPanel = require(script.Parent.ConfigPanel)

-- Example 1: Create and show a PC configuration panel
local function ShowPCConfig()
	local currentConfig = {
		IP = "192.168.1.100",
		Subnet = "255.255.255.0",
		Gateway = "192.168.1.1",
		Hostname = "PC-1"
	}
	
	local panel = ConfigPanel:Create(
		"device-123", -- Device ID
		"PC", -- Device Type
		currentConfig, -- Current configuration
		function(newConfig) -- On Save
			print("Config saved:", newConfig)
			-- Send to server to update device config
		end,
		function() -- On Cancel
			print("Config cancelled")
		end
	)
	
	panel:Show()
end

-- Example 2: Create and show a Firewall configuration panel
local function ShowFirewallConfig()
	local currentConfig = {
		IP = "192.168.1.2",
		Subnet = "255.255.255.0",
		Gateway = "192.168.1.1",
		FilteringEnabled = true
	}
	
	local panel = ConfigPanel:Create(
		"device-456",
		"Firewall",
		currentConfig,
		function(newConfig)
			print("Firewall config saved:")
			print("  IP:", newConfig.IP)
			print("  Subnet:", newConfig.Subnet)
			print("  Gateway:", newConfig.Gateway)
			print("  Filtering:", newConfig.FilteringEnabled)
		end,
		function()
			print("Firewall config cancelled")
		end
	)
	
	panel:Show()
end

-- Example 3: Create and show an Access Point configuration panel
local function ShowAPConfig()
	local currentConfig = {
		IP = "192.168.1.50",
		Subnet = "255.255.255.0",
		Gateway = "192.168.1.1",
		SSID = "MyNetwork",
		Channel = 6
	}
	
	local panel = ConfigPanel:Create(
		"device-789",
		"AccessPoint",
		currentConfig,
		function(newConfig)
			print("AP config saved:")
			print("  SSID:", newConfig.SSID)
			print("  Channel:", newConfig.Channel)
		end,
		function()
			print("AP config cancelled")
		end
	)
	
	panel:Show()
end

-- Example 4: Hide and destroy panel
local function ManagePanelLifecycle()
	local panel = ConfigPanel:Create("device-001", "Router", {}, function() end, function() end)
	
	-- Show the panel
	panel:Show()
	
	-- Hide after 5 seconds
	task.delay(5, function()
		panel:Hide()
		print("Panel hidden")
	end)
	
	-- Destroy after 10 seconds
	task.delay(10, function()
		panel:Destroy()
		print("Panel destroyed")
	end)
end

-- Example 5: Integration with device click handler
local function OnDeviceClicked(deviceModel)
	-- Get device info from model attributes
	local deviceID = deviceModel:GetAttribute("DeviceID")
	local deviceType = deviceModel:GetAttribute("DeviceType")
	
	-- Get current config (would typically come from server)
	local currentConfig = {
		IP = deviceModel:GetAttribute("IP") or "192.168.1.1",
		Subnet = deviceModel:GetAttribute("Subnet") or "255.255.255.0",
		Gateway = deviceModel:GetAttribute("Gateway") or "192.168.1.1",
	}
	
	-- Create and show config panel
	local panel = ConfigPanel:Create(
		deviceID,
		deviceType,
		currentConfig,
		function(newConfig)
			-- Send updated config to server
			print("Sending config to server for device:", deviceID)
			-- RemoteEvent:FireServer("UpdateConfig", deviceID, newConfig)
			panel:Destroy()
		end,
		function()
			-- User cancelled
			panel:Destroy()
		end
	)
	
	panel:Show()
end

return {
	ShowPCConfig = ShowPCConfig,
	ShowFirewallConfig = ShowFirewallConfig,
	ShowAPConfig = ShowAPConfig,
	ManagePanelLifecycle = ManagePanelLifecycle,
	OnDeviceClicked = OnDeviceClicked,
}
