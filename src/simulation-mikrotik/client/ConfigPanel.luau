-- ConfigPanel.luau
-- Device configuration panel with custom UI support from StarterGui
-- Supports both GUI mode (ConfigInsideFrame) and CLI mode (CLIInsideFrame)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)
local CliTerminal = require(script.Parent.CliTerminal)
local CiscoCommandParser = require(script.Parent.CiscoCommandParser)
local ConfigPanel_PC = require(script.Parent.ConfigPanel_PC)
local ConfigPanel_Router = require(script.Parent.ConfigPanel_Router)
local ConfigPanel_Switch = require(script.Parent.ConfigPanel_Switch)

local ConfigPanel = {}
ConfigPanel.gui = nil
ConfigPanel.panel = nil
ConfigPanel.currentDeviceID = nil
ConfigPanel.currentDeviceType = nil
ConfigPanel.currentConfig = nil
ConfigPanel.saveCallback = nil
ConfigPanel.cancelCallback = nil
ConfigPanel.currentMode = "gui" -- "gui" or "cli"

-- Panel frames
ConfigPanel.frames = {
	config = nil,      -- ConfigFrame (button container)
	cli = nil,         -- CLIFrame (button container)
	configInside = nil, -- ConfigInsideFrame (GUI panel)
	cliInside = nil,   -- CLIInsideFrame (CLI panel)
}

-- Input references (GUI mode)
ConfigPanel.inputs = {
	hostname = nil,
	ip = nil,
	subnet = nil,
	gateway = nil,
}

-- Buttons
ConfigPanel.buttons = {
	save = nil,
	cancel = nil,
	close = nil,
	configMode = nil,  -- Button to switch to GUI mode
	cliMode = nil,     -- Button to switch to CLI mode
}

-- CLI Terminal
ConfigPanel.cliTerminal = nil
ConfigPanel.cliParser = nil

-- Try to find custom UI from StarterGui based on device type
local function FindCustomUI(deviceType)
	local panelName = nil
	
	-- Map device type to panel name
	if deviceType == DeviceTypes.Type.PC then
		panelName = "PCConfigUI"
	elseif deviceType == DeviceTypes.Type.Switch then
		panelName = "SwitchConfigUI"
	elseif deviceType == DeviceTypes.Type.Router then
		panelName = "RouterConfigUI"
	elseif deviceType == DeviceTypes.Type.Firewall then
		panelName = "FirewallConfigUI"
	elseif deviceType == DeviceTypes.Type.AP then
		panelName = "APConfigUI"
	elseif deviceType == DeviceTypes.Type.Server then
		panelName = "ServerConfigUI"
	else
		panelName = "GenericConfigUI"
	end
	
	print("[ConfigPanel] Looking for panel:", panelName)
	
	-- First: Try to find as separate ScreenGui (new structure)
	local separateUI = StarterGui:FindFirstChild(panelName)
	if separateUI and separateUI:IsA("ScreenGui") then
		local configPanel = separateUI:FindFirstChild("ConfigPanel")
		if configPanel then
			print("[ConfigPanel] ✅ Found separate ScreenGui:", panelName)
			return separateUI, configPanel
		end
	end
	
	-- Second: Try to find as Frame inside ConfigUI (your structure)
	local configUI = StarterGui:FindFirstChild("ConfigUI")
	if configUI and configUI:IsA("ScreenGui") then
		local panelFrame = configUI:FindFirstChild(panelName)
		if panelFrame and panelFrame:IsA("Frame") then
			print("[ConfigPanel] ✅ Found panel inside ConfigUI:", panelName)
			-- Return ConfigUI as the ScreenGui, and the panel Frame
			return configUI, panelFrame
		end
	end
	
	-- Fallback: Try generic panel
	if configUI then
		local genericPanel = configUI:FindFirstChild("ConfigPanel")
		if genericPanel then
			print("[ConfigPanel] ✅ Using generic ConfigPanel")
			return configUI, genericPanel
		end
	end
	
	-- List available panels
	warn("[ConfigPanel] ❌ No config panel found for:", deviceType)
	if configUI then
		warn("  Available panels in ConfigUI:")
		for _, child in ipairs(configUI:GetChildren()) do
			if child:IsA("Frame") then
				warn("    - " .. child.Name)
			end
		end
	else
		warn("  ConfigUI not found in StarterGui")
	end
	
	return nil, nil
end

-- Setup UI elements
local function SetupUI(panel)
	-- Find ConfigInsideFrame (GUI mode)
	local configInsideFrame = panel:FindFirstChild("ConfigInsideFrame")
	if not configInsideFrame then
		warn("[ConfigPanel] ConfigInsideFrame not found!")
		return false
	end
	ConfigPanel.frames.configInside = configInsideFrame
	
	-- Find ConfigCLI (CLI mode) - OPTIONAL for backward compatibility
	local configCLI = panel:FindFirstChild("ConfigCLI")
	if configCLI then
		ConfigPanel.frames.cliInside = configCLI
		print("[ConfigPanel] ConfigCLI found - CLI mode available")
	else
		warn("[ConfigPanel] ConfigCLI not found - CLI mode will be disabled")
		-- Don't return false, continue with GUI-only mode
	end
	
	-- Find ConfigFrame and CLIFrame (button containers)
	ConfigPanel.frames.config = panel:FindFirstChild("ConfigFrame")
	ConfigPanel.frames.cli = panel:FindFirstChild("CLIFrame")
	
	if not ConfigPanel.frames.config then
		warn("[ConfigPanel] ConfigFrame not found!")
	end
	if not ConfigPanel.frames.cli then
		warn("[ConfigPanel] CLIFrame not found!")
	end
	
	-- Find GUI mode input fields
	ConfigPanel.inputs.hostname = configInsideFrame:FindFirstChild("HostInput")
	ConfigPanel.inputs.ip = configInsideFrame:FindFirstChild("IPInput")
	ConfigPanel.inputs.subnet = configInsideFrame:FindFirstChild("SubnetInput")
	ConfigPanel.inputs.gateway = configInsideFrame:FindFirstChild("GatewayInput")
	
	-- Find GUI mode buttons
	ConfigPanel.buttons.save = configInsideFrame:FindFirstChild("SaveButton")
	ConfigPanel.buttons.cancel = configInsideFrame:FindFirstChild("CancelButton")
	ConfigPanel.buttons.close = panel:FindFirstChild("CloseButton")
	
	-- Find mode switch buttons
	if ConfigPanel.frames.config then
		ConfigPanel.buttons.configMode = ConfigPanel.frames.config:FindFirstChild("TextButton")
	end
	if ConfigPanel.frames.cli then
		ConfigPanel.buttons.cliMode = ConfigPanel.frames.cli:FindFirstChild("TextButton")
	end
	
	-- Validate GUI mode elements found
	local allFound = true
	
	if not ConfigPanel.inputs.hostname then
		warn("[ConfigPanel] HostInput not found!")
		allFound = false
	end
	if not ConfigPanel.inputs.ip then
		warn("[ConfigPanel] IPInput not found!")
		allFound = false
	end
	if not ConfigPanel.inputs.subnet then
		warn("[ConfigPanel] SubnetInput not found!")
		allFound = false
	end
	if not ConfigPanel.inputs.gateway then
		warn("[ConfigPanel] GatewayInput not found!")
		allFound = false
	end
	if not ConfigPanel.buttons.save then
		warn("[ConfigPanel] SaveButton not found!")
		allFound = false
	end
	if not ConfigPanel.buttons.cancel then
		warn("[ConfigPanel] CancelButton not found!")
		allFound = false
	end
	if not ConfigPanel.buttons.close then
		warn("[ConfigPanel] CloseButton not found!")
		allFound = false
	end
	
	if allFound then
		print("[ConfigPanel] All GUI elements found successfully!")
	end
	
	-- Check CLI elements
	if configCLI then
		local outputBox = configCLI:FindFirstChild("OutputBox")
		local inputBox = configCLI:FindFirstChild("InputBox")
		
		if outputBox and inputBox then
			print("[ConfigPanel] CLI elements found successfully!")
		else
			warn("[ConfigPanel] CLI elements incomplete! OutputBox:", outputBox ~= nil, "InputBox:", inputBox ~= nil)
		end
	end
	
	return allFound
end

-- Setup button callbacks
local function SetupCallbacks()
	-- Save button (GUI mode)
	if ConfigPanel.buttons.save then
		ConfigPanel.buttons.save.MouseButton1Click:Connect(function()
			print("[ConfigPanel] Save button clicked")
			ConfigPanel:OnSave()
		end)
	end
	
	-- Cancel button (GUI mode)
	if ConfigPanel.buttons.cancel then
		ConfigPanel.buttons.cancel.MouseButton1Click:Connect(function()
			print("[ConfigPanel] Cancel button clicked")
			ConfigPanel:OnCancel()
		end)
	end
	
	-- Close button
	if ConfigPanel.buttons.close then
		ConfigPanel.buttons.close.MouseButton1Click:Connect(function()
			print("[ConfigPanel] Close button clicked")
			ConfigPanel:OnCancel()
		end)
	end
	
	-- Config mode button (switch to GUI)
	if ConfigPanel.buttons.configMode then
		ConfigPanel.buttons.configMode.MouseButton1Click:Connect(function()
			print("[ConfigPanel] Switch to GUI mode")
			ConfigPanel:SwitchMode("gui")
		end)
	end
	
	-- CLI mode button (switch to CLI)
	if ConfigPanel.buttons.cliMode then
		ConfigPanel.buttons.cliMode.MouseButton1Click:Connect(function()
			print("[ConfigPanel] Switch to CLI mode")
			ConfigPanel:SwitchMode("cli")
		end)
	end
end

-- Validate IP address format
local function ValidateIP(ip: string): boolean
	if ip == "" or ip == "0.0.0.0" then
		return true -- Allow empty/default
	end
	
	-- Check format: xxx.xxx.xxx.xxx
	local parts = string.split(ip, ".")
	if #parts ~= 4 then
		return false
	end
	
	for _, part in ipairs(parts) do
		local num = tonumber(part)
		if not num or num < 0 or num > 255 then
			return false
		end
	end
	
	return true
end

-- Initialize config panel
function ConfigPanel:Init()
	print("[ConfigPanel] Init() starting...")
	
	-- NOTE: We don't load UI here anymore, we load it per-device in Create()
	print("[ConfigPanel] Init() complete - UI will be loaded per device type")
end

-- Create config panel (called from outside)
function ConfigPanel:Create(deviceID, deviceType, config, onSave, onCancel)
	print("[ConfigPanel] Create() called for:", deviceID, deviceType)
	
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	
	-- **NEW: Check if device type is PC - use new UI system**
	if deviceType == DeviceTypes.Type.PC or deviceType == "PC" then
		print("[ConfigPanel] Using new ConfigPanel_PC for PC")
		
		-- Find and clone UI
		local customUI, customPanel = FindCustomUI(deviceType)
		
		if not customUI or not customPanel then
			warn("[ConfigPanel] Cannot create panel - UI not found for PC")
			return nil
		end
		
		-- Clone to PlayerGui
		local success, err = pcall(function()
			local oldUI = playerGui:FindFirstChild("ActiveConfigUI")
			if oldUI then
				oldUI:Destroy()
			end
			
			local clonedUI = customUI:Clone()
			clonedUI.Name = "ActiveConfigUI"
			clonedUI.ResetOnSpawn = false
			clonedUI.Parent = playerGui
			
			-- Find panel in cloned UI
			local panelInClone = clonedUI:FindFirstChild(customPanel.Name)
			if panelInClone then
				-- Initialize PC-specific config panel
				local pcPanel = ConfigPanel_PC
				pcPanel:Init(panelInClone, deviceID, config)
				pcPanel:Show()
				
				-- Store reference for cleanup
				self.panel = panelInClone
				self.pcPanel = pcPanel
				self.currentDeviceType = deviceType
				
				print("[ConfigPanel] PC Panel created successfully")
			else
				warn("[ConfigPanel] Panel not found in cloned UI")
			end
		end)
		
		if not success then
			warn("[ConfigPanel] Error creating PC panel:", err)
			return nil
		end
		
		return self
	
	-- **NEW: Check if device type is Router - use new UI system**
	elseif deviceType == DeviceTypes.Type.Router or deviceType == "Router" then
		print("[ConfigPanel] Using new ConfigPanel_Router for Router")
		
		-- Find and clone UI
		local customUI, customPanel = FindCustomUI(deviceType)
		
		if not customUI or not customPanel then
			warn("[ConfigPanel] Cannot create panel - UI not found for Router")
			return nil
		end
		
		-- Clone to PlayerGui
		local success, err = pcall(function()
			local oldUI = playerGui:FindFirstChild("ActiveConfigUI")
			if oldUI then
				oldUI:Destroy()
			end
			
			local clonedUI = customUI:Clone()
			clonedUI.Name = "ActiveConfigUI"
			clonedUI.ResetOnSpawn = false
			clonedUI.Parent = playerGui
			
			-- Find panel in cloned UI
			local panelInClone = clonedUI:FindFirstChild(customPanel.Name)
			if panelInClone then
				-- Initialize Router-specific config panel (create NEW instance per router!)
				local routerPanel = ConfigPanel_Router.new()
				routerPanel:Init(panelInClone, deviceID, config)
				routerPanel:Show()
				
				-- Store reference for cleanup
				self.panel = panelInClone
				self.routerPanel = routerPanel
				self.currentDeviceType = deviceType
				
				print("[ConfigPanel] Router Panel created successfully")
			else
				warn("[ConfigPanel] Panel not found in cloned UI")
			end
		end)
		
		if not success then
			warn("[ConfigPanel] Error creating Router panel:", err)
			return nil
		end
		
		return self
	
	-- **NEW: Check if device type is Switch - use new UI system**
	elseif deviceType == DeviceTypes.Type.Switch or deviceType == "Switch" then
		print("[ConfigPanel] Using new ConfigPanel_Switch for Switch")
		
		-- Find and clone UI
		local customUI, customPanel = FindCustomUI(deviceType)
		
		if not customUI or not customPanel then
			warn("[ConfigPanel] Cannot create panel - UI not found for Switch")
			return nil
		end
		
		-- Clone to PlayerGui
		local success, err = pcall(function()
			local oldUI = playerGui:FindFirstChild("ActiveConfigUI")
			if oldUI then
				oldUI:Destroy()
			end
			
			local clonedUI = customUI:Clone()
			clonedUI.Name = "ActiveConfigUI"
			clonedUI.ResetOnSpawn = false
			clonedUI.Parent = playerGui
			
			-- Find panel in cloned UI
			local panelInClone = clonedUI:FindFirstChild(customPanel.Name)
			if panelInClone then
				-- Initialize Switch-specific config panel (create NEW instance per switch!)
				local switchPanel = ConfigPanel_Switch.new()
				switchPanel:Init(panelInClone, deviceID, config)
				switchPanel:Show()
				
				-- Store reference for cleanup
				self.panel = panelInClone
				self.switchPanel = switchPanel
				self.currentDeviceType = deviceType
				
				print("[ConfigPanel] Switch Panel created successfully")
			else
				warn("[ConfigPanel] Panel not found in cloned UI")
			end
		end)
		
		if not success then
			warn("[ConfigPanel] Error creating Switch panel:", err)
			return nil
		end
		
		return self
	end
	
	-- **OLD SYSTEM: For other devices (Switch, Router, etc.)**
	print("[ConfigPanel] Using legacy system for:", deviceType)
	
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	
	-- Reset state
	self.currentDeviceID = deviceID
	self.currentDeviceType = deviceType
	self.currentConfig = config
	self.saveCallback = onSave
	self.cancelCallback = onCancel
	self.currentMode = "gui"
	
	-- Reset frames
	self.frames = {
		config = nil,
		cli = nil,
		configInside = nil,
		cliInside = nil,
	}
	
	-- Reset inputs
	self.inputs = {
		hostname = nil,
		ip = nil,
		subnet = nil,
		gateway = nil,
	}
	
	-- Reset buttons
	self.buttons = {
		save = nil,
		cancel = nil,
		close = nil,
		configMode = nil,
		cliMode = nil,
	}
	
	-- Find and clone UI based on device type
	local customUI, customPanel = FindCustomUI(deviceType)
	
	if not customUI or not customPanel then
		warn("[ConfigPanel] Cannot create panel - UI not found for:", deviceType)
		return nil
	end
	
	-- Clone to PlayerGui
	local success, err = pcall(function()
		-- Remove old UI if exists
		local oldUI = playerGui:FindFirstChild("ActiveConfigUI")
		if oldUI then
			oldUI:Destroy()
		end
		
		local clonedUI = customUI:Clone()
		clonedUI.Name = "ActiveConfigUI"
		clonedUI.ResetOnSpawn = false
		clonedUI.Parent = playerGui
		
		self.gui = clonedUI
		
		-- Find the panel in the cloned UI
		-- customPanel might be the panel name (PCConfigUI, SwitchConfigUI, etc)
		if customPanel then
			-- Find it in the cloned UI
			local panelInClone = clonedUI:FindFirstChild(customPanel.Name)
			if panelInClone then
				self.panel = panelInClone
			else
				self.panel = customPanel -- Fallback to original reference
			end
		end
		
		print("[ConfigPanel] UI cloned successfully:", deviceType)
		print("[ConfigPanel] Panel found:", self.panel and self.panel.Name or "nil")
	end)
	
	if not success then
		warn("[ConfigPanel] Error cloning UI:", err)
		return nil
	end
	
	-- Hide panel by default
	if self.panel then
		self.panel.Visible = false
	end
	
	-- Setup UI elements
	if not SetupUI(self.panel) then
		warn("[ConfigPanel] Failed to setup UI elements")
		return nil
	end
	
	-- Setup callbacks
	SetupCallbacks()
	
	-- Determine if device supports CLI (Router or Switch)
	local supportsCliMode = (deviceType == DeviceTypes.Type.Router or deviceType == DeviceTypes.Type.Switch)
	
	-- If device supports CLI, show CLI button
	if supportsCliMode then
		if self.frames.cli then
			self.frames.cli.Visible = true
		end
		print("[ConfigPanel] CLI mode available for", deviceType)
	else
		if self.frames.cli then
			self.frames.cli.Visible = false
		end
		print("[ConfigPanel] CLI mode not available for", deviceType)
	end
	
	-- Populate GUI fields with current config
	if self.inputs.hostname then
		self.inputs.hostname.Text = config.Hostname or ""
		print("[ConfigPanel] Set hostname:", config.Hostname or "")
	end
	if self.inputs.ip then
		self.inputs.ip.Text = config.IP or "0.0.0.0"
		print("[ConfigPanel] Set IP:", config.IP or "0.0.0.0")
	end
	if self.inputs.subnet then
		self.inputs.subnet.Text = config.SubnetMask or "255.255.255.0"
	end
	if self.inputs.gateway then
		self.inputs.gateway.Text = config.Gateway or "0.0.0.0"
	end
	
	-- Initialize CLI if supported
	if supportsCliMode then
		self:InitializeCLI()
	end
	
	-- Start in GUI mode
	self:SwitchMode("gui")
	
	print("[ConfigPanel] Config panel created for device:", deviceID, deviceType)
	
	-- Return self for chaining
	return self
end

-- Show the panel
function ConfigPanel:Show()
	print("[ConfigPanel] Show() called")
	
	if not self.panel then
		warn("[ConfigPanel] Cannot show - self.panel is nil!")
		warn("[ConfigPanel] self.gui:", self.gui)
		return
	end
	
	print("[ConfigPanel] Setting panel.Visible = true")
	self.panel.Visible = true
	print("[ConfigPanel] Panel shown - Visible:", self.panel.Visible)
end

-- Hide the panel
function ConfigPanel:Hide()
	if self.panel then
		self.panel.Visible = false
		print("[ConfigPanel] Panel hidden")
	end
end

-- Destroy the panel
function ConfigPanel:Destroy()
	self:Hide()
	
	-- Cleanup CLI terminal
	if self.cliTerminal then
		self.cliTerminal:Destroy()
		self.cliTerminal = nil
	end
	
	self.currentDeviceID = nil
	self.currentDeviceType = nil
	self.currentConfig = nil
	self.saveCallback = nil
	self.cancelCallback = nil
	self.currentMode = "gui"
	print("[ConfigPanel] Panel destroyed")
end

-- Handle save
function ConfigPanel:OnSave()
	-- If in CLI mode, get config from CLI terminal
	if self.currentMode == "cli" and self.cliTerminal then
		local cliConfig = self.cliTerminal:GetDeviceConfig()
		-- Merge CLI config into current config
		for key, value in pairs(cliConfig) do
			if key ~= "_CurrentInterface" then -- Skip internal keys
				self.currentConfig[key] = value
			end
		end
		
		print("[ConfigPanel] Config saved from CLI:", self.currentConfig.Hostname, self.currentConfig.IP)
		
		-- Call save callback
		if self.saveCallback then
			self.saveCallback(self.currentConfig)
		end
		return
	end
	
	-- GUI mode - Get values from inputs
	local newConfig = {
		Hostname = self.inputs.hostname and self.inputs.hostname.Text or "",
		IP = self.inputs.ip and self.inputs.ip.Text or "0.0.0.0",
		SubnetMask = self.inputs.subnet and self.inputs.subnet.Text or "255.255.255.0",
		Gateway = self.inputs.gateway and self.inputs.gateway.Text or "0.0.0.0",
	}
	
	-- Validate IP addresses
	if not ValidateIP(newConfig.IP) then
		warn("[ConfigPanel] Invalid IP address:", newConfig.IP)
		-- TODO: Show error message in UI
		return
	end
	
	if not ValidateIP(newConfig.SubnetMask) then
		warn("[ConfigPanel] Invalid subnet mask:", newConfig.SubnetMask)
		return
	end
	
	if not ValidateIP(newConfig.Gateway) then
		warn("[ConfigPanel] Invalid gateway:", newConfig.Gateway)
		return
	end
	
	print("[ConfigPanel] Config saved from GUI:", newConfig.Hostname, newConfig.IP)
	
	-- Call save callback
	if self.saveCallback then
		self.saveCallback(newConfig)
	end
end

-- Handle cancel
function ConfigPanel:OnCancel()
	print("[ConfigPanel] Config cancelled")
	
	-- Call cancel callback
	if self.cancelCallback then
		self.cancelCallback()
	end
end

-- Initialize CLI Terminal
function ConfigPanel:InitializeCLI()
	if not self.frames.cliInside then
		warn("[ConfigPanel] Cannot initialize CLI - ConfigCLI not found")
		return
	end
	
	-- Try to find OutputFrame (ScrollingFrame) first
	local outputFrame = self.frames.cliInside:FindFirstChild("OutputFrame")
	local outputBox = self.frames.cliInside:FindFirstChild("OutputBox")
	local inputBox = self.frames.cliInside:FindFirstChild("InputBox")
	
	if not inputBox then
		warn("[ConfigPanel] Cannot initialize CLI - InputBox not found")
		return
	end
	
	-- Determine which CLI terminal to use
	local useScrollingFrame = (outputFrame ~= nil and outputFrame:IsA("ScrollingFrame"))
	
	if useScrollingFrame then
		print("[ConfigPanel] Using ScrollingFrame-based CLI")
		-- Use ScrollingFrame version
		local CliTerminalScrolling = require(script.Parent.CliTerminal_ScrollingFrame)
		
		-- Create CLI parser if not exists
		if not self.cliParser then
			self.cliParser = CiscoCommandParser
		end
		
		-- Initialize with device info
		local deviceName = self.currentConfig.Hostname or "Device"
		self.cliTerminal = CliTerminalScrolling
		self.cliTerminal:Init(
			outputFrame,
			inputBox,
			deviceName,
			self.currentDeviceType,
			table.clone(self.currentConfig),
			self.cliParser
		)
	elseif outputBox and outputBox:IsA("TextBox") then
		print("[ConfigPanel] Using TextBox-based CLI")
		-- Use TextBox version (original)
		-- Create CLI parser if not exists
		if not self.cliParser then
			self.cliParser = CiscoCommandParser
		end
		
		-- Initialize with device info
		local deviceName = self.currentConfig.Hostname or "Device"
		self.cliTerminal = CliTerminal
		self.cliTerminal:Init(
			outputBox,
			inputBox,
			deviceName,
			self.currentDeviceType,
			table.clone(self.currentConfig),
			self.cliParser
		)
	else
		warn("[ConfigPanel] Cannot initialize CLI - No valid output element found (need OutputFrame or OutputBox)")
		return
	end
	
	print("[ConfigPanel] CLI Terminal initialized for", self.currentConfig.Hostname or "Device")
end

-- Switch between GUI and CLI mode
function ConfigPanel:SwitchMode(mode: string)
	if mode ~= "gui" and mode ~= "cli" then
		warn("[ConfigPanel] Invalid mode:", mode)
		return
	end
	
	self.currentMode = mode
	
	if mode == "gui" then
		-- Show GUI panel, hide CLI panel
		if self.frames.configInside then
			self.frames.configInside.Visible = true
		end
		if self.frames.cliInside then
			self.frames.cliInside.Visible = false
		end
		
		-- Sync config from CLI to GUI if CLI was active
		if self.cliTerminal then
			local cliConfig = self.cliTerminal:GetDeviceConfig()
			if self.inputs.hostname and cliConfig.Hostname then
				self.inputs.hostname.Text = cliConfig.Hostname
			end
			if self.inputs.ip and cliConfig.IP then
				self.inputs.ip.Text = cliConfig.IP
			end
			if self.inputs.subnet and cliConfig.SubnetMask then
				self.inputs.subnet.Text = cliConfig.SubnetMask
			end
			if self.inputs.gateway and cliConfig.Gateway then
				self.inputs.gateway.Text = cliConfig.Gateway
			end
		end
		
		print("[ConfigPanel] Switched to GUI mode")
		
	elseif mode == "cli" then
		-- Show CLI panel, hide GUI panel
		if self.frames.configInside then
			self.frames.configInside.Visible = false
		end
		if self.frames.cliInside then
			self.frames.cliInside.Visible = true
		end
		
		-- Sync config from GUI to CLI
		if self.cliTerminal then
			local currentConfig = {
				Hostname = self.inputs.hostname and self.inputs.hostname.Text or self.currentConfig.Hostname,
				IP = self.inputs.ip and self.inputs.ip.Text or self.currentConfig.IP,
				SubnetMask = self.inputs.subnet and self.inputs.subnet.Text or self.currentConfig.SubnetMask,
				Gateway = self.inputs.gateway and self.inputs.gateway.Text or self.currentConfig.Gateway,
			}
			
			-- Reinitialize CLI with updated config
			self:InitializeCLI()
		end
		
		print("[ConfigPanel] Switched to CLI mode")
	end
end

return ConfigPanel
