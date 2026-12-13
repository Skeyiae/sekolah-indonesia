-- ConfigPanel_PC.luau
-- PC Configuration Panel Handler (New UI Structure)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

-- Global CLI history storage (persists across panel opens/closes)
-- Format: { [deviceID] = cliHistoryText }
local CLIHistoryStorage = {}

local ConfigPanel_PC = {}
ConfigPanel_PC.panel = nil
ConfigPanel_PC.deviceID = nil
ConfigPanel_PC.deviceConfig = nil
ConfigPanel_PC.currentTab = "config" -- "config" or "cli"
ConfigPanel_PC.waitingForPing = false -- Track if waiting for ping result
ConfigPanel_PC.pingFromCLI = false -- Track if ping was from CLI

-- UI References
ConfigPanel_PC.ui = {
	-- Main frames
	configFrame = nil,
	cliFrame = nil,
	
	-- Navbar
	configTab = nil,
	cliTab = nil,
	
	-- Config Inside
	configInside = nil,
	statusLink = nil,
	quickTest = nil,
	
	-- Inputs (Config)
	dnsInput = nil, -- DNS Server input (was hostInput)
	ipInput = nil,
	subnetInput = nil,
	gatewayInput = nil,
	
	-- Buttons (Config)
	staticBtn = nil,
	dhcpBtn = nil,
	saveApplyBtn = nil,
	
	-- Status Link (Display only)
	portLabel = nil,
	linkStatusLabel = nil,
	macAddressLabel = nil,
	
	-- Quick Test
	pingInput = nil,
	pingOutput = nil,
	sendPingBtn = nil,
	
	-- Status
	deviceNameInput = nil, -- TextBox for editing
	statusConnectLabel = nil,
	
	-- Device Name Display
	deviceNameLabel = nil, -- TextLabel display
	
	-- CLI
	cliOutput = nil,
	cliInput = nil,
	
	-- Close
	closeBtn = nil,
}

-- Initialize PC Config Panel
function ConfigPanel_PC:Init(panel, deviceID, deviceConfig)
	self.panel = panel
	self.deviceID = deviceID
	self.deviceConfig = deviceConfig or {}
	
	print("[ConfigPanel_PC] Initializing for device:", deviceID)
	
	-- Find all UI elements
	self:FindUIElements()
	
	-- Setup callbacks
	self:SetupCallbacks()
	
	-- Populate initial data
	self:PopulateData()
	
	-- Show config tab by default
	self:SwitchTab("config")
	
	print("[ConfigPanel_PC] Initialized successfully")
end

-- Find all UI elements
function ConfigPanel_PC:FindUIElements()
	local panel = self.panel
	
	-- Main frames
	self.ui.configFrame = panel:FindFirstChild("ConfigFrame")
	self.ui.cliFrame = panel:FindFirstChild("ConfigCLI")
	
	-- Navbar
	local navbar = panel:FindFirstChild("Navbar")
	if navbar then
		self.ui.configTab = navbar:FindFirstChild("ConfigTab")
		self.ui.cliTab = navbar:FindFirstChild("CLITab")
	end
	
	-- ConfigInsideFrame
	if self.ui.configFrame then
		self.ui.configInside = self.ui.configFrame:FindFirstChild("ConfigInsideFrame")
		
		if self.ui.configInside then
			self.ui.staticBtn = self.ui.configInside:FindFirstChild("Static")
			self.ui.dhcpBtn = self.ui.configInside:FindFirstChild("DHCP")
			self.ui.saveApplyBtn = self.ui.configInside:FindFirstChild("SaveApply")
			self.ui.dnsInput = self.ui.configInside:FindFirstChild("HostInput") -- DNS Server input
			self.ui.ipInput = self.ui.configInside:FindFirstChild("IPInput")
			self.ui.subnetInput = self.ui.configInside:FindFirstChild("SubnetInput")
			self.ui.gatewayInput = self.ui.configInside:FindFirstChild("GatewayInput")
			
			-- Disable ClearTextOnFocus immediately when found
			if self.ui.dnsInput then self.ui.dnsInput.ClearTextOnFocus = false end
			if self.ui.ipInput then self.ui.ipInput.ClearTextOnFocus = false end
			if self.ui.subnetInput then self.ui.subnetInput.ClearTextOnFocus = false end
			if self.ui.gatewayInput then self.ui.gatewayInput.ClearTextOnFocus = false end
		end
		
		-- StatusLink
		self.ui.statusLink = self.ui.configFrame:FindFirstChild("StatusLink")
		if self.ui.statusLink then
			self.ui.portLabel = self.ui.statusLink:FindFirstChild("Port")
			self.ui.linkStatusLabel = self.ui.statusLink:FindFirstChild("LinkStatus")
			self.ui.macAddressLabel = self.ui.statusLink:FindFirstChild("MacAddress")
		end
		
		-- QuickTest
		self.ui.quickTest = self.ui.configFrame:FindFirstChild("QuickTest")
		if self.ui.quickTest then
			self.ui.pingInput = self.ui.quickTest:FindFirstChild("PingInput")
			self.ui.pingOutput = self.ui.quickTest:FindFirstChild("OutputPing")
			self.ui.sendPingBtn = self.ui.quickTest:FindFirstChild("SendPing")
			
			-- Disable ClearTextOnFocus
			if self.ui.pingInput then self.ui.pingInput.ClearTextOnFocus = false end
			
			-- Setup OutputPing if it's a ScrollingFrame
			if self.ui.pingOutput and self.ui.pingOutput:IsA("ScrollingFrame") then
				-- Check if TextLabel already exists
				local existingLabel = self.ui.pingOutput:FindFirstChild("OutputText")
				if not existingLabel then
					-- Create TextLabel for ping output
					local textLabel = Instance.new("TextLabel")
					textLabel.Name = "OutputText"
					textLabel.Size = UDim2.new(1, -10, 0, 1000)
					textLabel.BackgroundTransparency = 1
					textLabel.Font = Enum.Font.RobotoMono
					textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
					textLabel.TextSize = 14
					textLabel.TextXAlignment = Enum.TextXAlignment.Left
					textLabel.TextYAlignment = Enum.TextYAlignment.Top
					textLabel.TextWrapped = true
					textLabel.Text = ""
					textLabel.Parent = self.ui.pingOutput
				end
				-- Store reference
				self.pingOutputLabel = self.ui.pingOutput:FindFirstChild("OutputText")
			end
		end
	end
	
	-- Status frame
	local statusFrame = panel:FindFirstChild("Status")
	if statusFrame then
		self.ui.deviceNameInput = statusFrame:FindFirstChild("DeviceName")
		self.ui.statusConnectLabel = statusFrame:FindFirstChild("StatusConnect")
		
		-- Disable ClearTextOnFocus
		if self.ui.deviceNameInput then self.ui.deviceNameInput.ClearTextOnFocus = false end
	end
	
	-- DeviceName display
	local deviceNameFrame = panel:FindFirstChild("DeviceName")
	if deviceNameFrame then
		self.ui.deviceNameLabel = deviceNameFrame:FindFirstChild("DeviceName")
	end
	
	-- CLI
	if self.ui.cliFrame then
		self.ui.cliOutput = self.ui.cliFrame:FindFirstChild("OutputFrame")
		self.ui.cliInput = self.ui.cliFrame:FindFirstChild("InputBox")
		
		-- Disable ClearTextOnFocus for CLI input
		if self.ui.cliInput then self.ui.cliInput.ClearTextOnFocus = false end
	end
	
	-- Close button
	self.ui.closeBtn = panel:FindFirstChild("CloseButton")
	
	print("[ConfigPanel_PC] UI elements found")
	print("[ConfigPanel_PC] ClearTextOnFocus disabled for all TextBox inputs")
end

-- Setup all callbacks
function ConfigPanel_PC:SetupCallbacks()
	-- Tab switching
	if self.ui.configTab then
		self.ui.configTab.MouseButton1Click:Connect(function()
			self:SwitchTab("config")
		end)
	end
	
	if self.ui.cliTab then
		self.ui.cliTab.MouseButton1Click:Connect(function()
			self:SwitchTab("cli")
		end)
	end
	
	-- Static/DHCP mode
	if self.ui.staticBtn then
		self.ui.staticBtn.MouseButton1Click:Connect(function()
			self:SetIPMode("static")
		end)
	end
	
	if self.ui.dhcpBtn then
		self.ui.dhcpBtn.MouseButton1Click:Connect(function()
			self:SetIPMode("dhcp")
		end)
	end
	
	-- Save & Apply
	if self.ui.saveApplyBtn then
		self.ui.saveApplyBtn.MouseButton1Click:Connect(function()
			self:SaveConfig()
		end)
	end
	
	-- Quick Ping
	if self.ui.sendPingBtn then
		self.ui.sendPingBtn.MouseButton1Click:Connect(function()
			self:SendPing()
		end)
	end
	
	-- Device name sync
	if self.ui.deviceNameInput then
		self.ui.deviceNameInput:GetPropertyChangedSignal("Text"):Connect(function()
			self:SyncDeviceName()
		end)
	end
	
	-- Close button
	if self.ui.closeBtn then
		self.ui.closeBtn.MouseButton1Click:Connect(function()
			self:Close()
		end)
	end
	
	-- CLI Input (Enter key)
	if self.ui.cliInput then
		self.ui.cliInput.FocusLost:Connect(function(enterPressed)
			if enterPressed then
				self:ExecuteCLICommand()
			end
		end)
	end
	
	-- IP validation: Only allow numbers and dots
	local ipInputs = {
		self.ui.ipInput,
		self.ui.subnetInput,
		self.ui.gatewayInput,
		self.ui.dnsInput,
		self.ui.pingInput,
	}
	
	for _, input in ipairs(ipInputs) do
		if input then
			input:GetPropertyChangedSignal("Text"):Connect(function()
				self:ValidateIPInput(input)
			end)
		end
	end
	
	print("[ConfigPanel_PC] Callbacks setup complete")
end

-- Validate IP input (only numbers and dots allowed)
function ConfigPanel_PC:ValidateIPInput(textBox)
	if not textBox then return end
	
	local text = textBox.Text
	local cursorPosition = textBox.CursorPosition
	
	-- Remove any character that is not a number, dot, or slash
	-- Allow: 0-9, . (dot), / (slash for CIDR notation)
	local filtered = text:gsub("[^0-9%./]", "")
	
	-- If text changed (had invalid characters), update it
	if filtered ~= text then
		textBox.Text = filtered
		-- Try to maintain cursor position
		textBox.CursorPosition = math.max(1, cursorPosition - 1)
	end
end

-- Populate initial data
function ConfigPanel_PC:PopulateData()
	local config = self.deviceConfig
	
	-- Disable ClearTextOnFocus for all TextBox inputs (don't clear text when clicked)
	local inputs = {
		self.ui.dnsInput,
		self.ui.ipInput,
		self.ui.subnetInput,
		self.ui.gatewayInput,
		self.ui.deviceNameInput,
		self.ui.pingInput,
		self.ui.cliInput,
	}
	
	for _, input in ipairs(inputs) do
		if input and input:IsA("TextBox") then
			input.ClearTextOnFocus = false
		end
	end
	
	-- Populate inputs
	if self.ui.dnsInput then
		self.ui.dnsInput.Text = config.DNSServer or "8.8.8.8"
	end
	
	if self.ui.ipInput then
		self.ui.ipInput.Text = config.IP or "192.168.1.100"
	end
	
	if self.ui.subnetInput then
		self.ui.subnetInput.Text = config.SubnetMask or "255.255.255.0"
	end
	
	if self.ui.gatewayInput then
		self.ui.gatewayInput.Text = config.Gateway or "192.168.1.1"
	end
	
	-- Device name (from Status frame, not DNS)
	local hostname = config.Hostname or "PC-01"
	if self.ui.deviceNameInput then
		self.ui.deviceNameInput.Text = hostname
	end
	if self.ui.deviceNameLabel then
		self.ui.deviceNameLabel.Text = hostname
	end
	
	-- Status Link (fake data for now)
	if self.ui.portLabel then
		self.ui.portLabel.Text = "FastEthernet0"
	end
	if self.ui.linkStatusLabel then
		self.ui.linkStatusLabel.Text = "100 Mbps"
	end
	if self.ui.macAddressLabel then
		-- Generate fake MAC address based on device ID
		local mac = self:GenerateMACAddress()
		self.ui.macAddressLabel.Text = mac
	end
	
	-- Update connection status
	self:UpdateConnectionStatus()
	
	-- CLI Welcome Message or Restore History
	if self.ui.cliOutput then
		local hostname = config.Hostname or "PC-01"
		
		-- Check if device has CLI history
		local cliText = nil
		if CLIHistoryStorage[self.deviceID] then
			-- Restore previous CLI history
			cliText = CLIHistoryStorage[self.deviceID]
			print("[ConfigPanel_PC] CLI history restored for device:", self.deviceID)
		else
			-- Fresh welcome message
			cliText = string.format([[
Microsoft Windows [Version 10.0.19044]
(c) SekolahIndonesia. All rights reserved.

%s Command Prompt
Type 'help' for available commands.

C:\Users\%s>]], hostname, hostname)
			print("[ConfigPanel_PC] CLI initialized with welcome message")
		end
		
		-- Check if OutputFrame is ScrollingFrame or TextBox
		if self.ui.cliOutput:IsA("ScrollingFrame") then
			-- ScrollingFrame: Create or update TextLabel inside
			local textLabel = self.ui.cliOutput:FindFirstChild("OutputText")
			if not textLabel then
				textLabel = Instance.new("TextLabel")
				textLabel.Name = "OutputText"
				textLabel.Size = UDim2.new(1, -10, 0, 1000) -- Auto-height
				textLabel.BackgroundTransparency = 1
				textLabel.Font = Enum.Font.RobotoMono
				textLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
				textLabel.TextSize = 14
				textLabel.TextXAlignment = Enum.TextXAlignment.Left
				textLabel.TextYAlignment = Enum.TextYAlignment.Top
				textLabel.TextWrapped = true
				textLabel.Parent = self.ui.cliOutput
			end
			textLabel.Text = cliText
			
			-- Store reference
			self.cliOutputLabel = textLabel
			
			-- Auto-resize and scroll to bottom
			local textSize = game:GetService("TextService"):GetTextSize(
				cliText,
				textLabel.TextSize,
				textLabel.Font,
				Vector2.new(textLabel.AbsoluteSize.X, math.huge)
			)
			textLabel.Size = UDim2.new(1, -10, 0, textSize.Y + 20)
			self.ui.cliOutput.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
			self.ui.cliOutput.CanvasPosition = Vector2.new(0, textSize.Y)
			
		elseif self.ui.cliOutput:IsA("TextBox") then
			-- TextBox: Set text directly
			self.ui.cliOutput.Text = cliText
			self.ui.cliOutput.TextYAlignment = Enum.TextYAlignment.Top
		end
	end
	
	-- Set default IP mode to Static
	self:SetIPMode("static")
end

-- Update connection status (check if connected to other devices)
function ConfigPanel_PC:UpdateConnectionStatus()
	-- Request connection state from server
	Remotes.RequestConnectionState:FireServer()
	
	-- Wait for response (will be handled by event listener)
	-- For now, set default
	if self.ui.statusConnectLabel then
		self.ui.statusConnectLabel.Text = "Status: Checking..."
		self.ui.statusConnectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

-- Handle connection state update from server
function ConfigPanel_PC:OnConnectionStateUpdate(allConnections)
	if not self.ui.statusConnectLabel then
		return
	end
	
	-- Find connection involving this device
	local connection = nil
	for _, conn in pairs(allConnections) do
		if conn.DeviceA == self.deviceID or conn.DeviceB == self.deviceID then
			connection = conn
			break
		end
	end
	
	if connection then
		-- Get port number for this device
		local port = ""
		if connection.DeviceA == self.deviceID then
			port = "Fa0/" .. tostring(connection.PortA)
		else
			port = "Fa0/" .. tostring(connection.PortB)
		end
		
		self.ui.statusConnectLabel.Text = "Status: Connected (" .. port .. ")"
	else
		self.ui.statusConnectLabel.Text = "Status: Not Connected"
	end
	
	-- Always white text
	self.ui.statusConnectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
end

-- Switch tab (Config or CLI)
function ConfigPanel_PC:SwitchTab(tabName: string)
	self.currentTab = tabName
	
	if tabName == "config" then
		-- Show config, hide CLI
		if self.ui.configFrame then
			self.ui.configFrame.Visible = true
		end
		if self.ui.cliFrame then
			self.ui.cliFrame.Visible = false
		end
		
		-- Tab highlight animation
		if self.ui.configTab then
			self:HighlightTab(self.ui.configTab, true)
		end
		if self.ui.cliTab then
			self:HighlightTab(self.ui.cliTab, false)
		end
		
	elseif tabName == "cli" then
		-- Show CLI, hide config
		if self.ui.configFrame then
			self.ui.configFrame.Visible = false
		end
		if self.ui.cliFrame then
			self.ui.cliFrame.Visible = true
		end
		
		-- Tab highlight animation
		if self.ui.configTab then
			self:HighlightTab(self.ui.configTab, false)
		end
		if self.ui.cliTab then
			self:HighlightTab(self.ui.cliTab, true)
		end
	end
	
	print("[ConfigPanel_PC] Switched to tab:", tabName)
end

-- Highlight tab with animation
function ConfigPanel_PC:HighlightTab(tab, active: boolean)
	local targetColor = active and Color3.fromRGB(100, 150, 255) or Color3.fromRGB(50, 50, 50)
	local targetTransparency = active and 0.3 or 0.7
	
	local tween = TweenService:Create(
		tab,
		TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			BackgroundColor3 = targetColor,
			BackgroundTransparency = targetTransparency
		}
	)
	tween:Play()
end

-- Set IP mode (static or DHCP)
function ConfigPanel_PC:SetIPMode(mode: string)
	if mode == "static" then
		-- Enable inputs
		if self.ui.ipInput then self.ui.ipInput.TextEditable = true end
		if self.ui.subnetInput then self.ui.subnetInput.TextEditable = true end
		if self.ui.gatewayInput then self.ui.gatewayInput.TextEditable = true end
		
		-- Highlight Static button
		self:HighlightIPModeButton(self.ui.staticBtn, true)
		self:HighlightIPModeButton(self.ui.dhcpBtn, false)
		
		print("[ConfigPanel_PC] IP mode: Static")
		
	elseif mode == "dhcp" then
		-- Disable inputs (auto-configure)
		if self.ui.ipInput then self.ui.ipInput.TextEditable = false end
		if self.ui.subnetInput then self.ui.subnetInput.TextEditable = false end
		if self.ui.gatewayInput then self.ui.gatewayInput.TextEditable = false end
		
		-- Highlight DHCP button
		self:HighlightIPModeButton(self.ui.staticBtn, false)
		self:HighlightIPModeButton(self.ui.dhcpBtn, true)
		
		-- Request DHCP from server
		-- TODO: Implement DHCP client
		print("[ConfigPanel_PC] IP mode: DHCP (not implemented yet)")
	end
end

-- Highlight IP mode button (Static or DHCP) with UIStroke
function ConfigPanel_PC:HighlightIPModeButton(button, active: boolean)
	if not button then return end
	
	-- Find UIStroke inside the button
	local uiStroke = button:FindFirstChildOfClass("UIStroke")
	
	if not uiStroke then
		warn("[ConfigPanel_PC] UIStroke not found in button:", button.Name)
		return
	end
	
	-- Active: Blue stroke, white text
	-- Inactive: Gray stroke, gray text
	local strokeColor = active and Color3.fromRGB(0, 122, 204) or Color3.fromRGB(100, 100, 100)
	local strokeThickness = active and 3 or 1
	local textColor = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180)
	
	-- Tween UIStroke and text color
	local strokeTween = TweenService:Create(
		uiStroke,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Color = strokeColor,
			Thickness = strokeThickness
		}
	)
	
	local textTween = TweenService:Create(
		button,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			TextColor3 = textColor
		}
	)
	
	strokeTween:Play()
	textTween:Play()
	
	-- Remove any gradient (we don't need it)
	local gradient = button:FindFirstChild("ButtonGradient")
	if gradient then
		gradient:Destroy()
	end
end

-- Save configuration
function ConfigPanel_PC:SaveConfig()
	local newConfig = {
		Hostname = self.ui.deviceNameInput and self.ui.deviceNameInput.Text or "PC-01",
		IP = self.ui.ipInput and self.ui.ipInput.Text or "0.0.0.0",
		SubnetMask = self.ui.subnetInput and self.ui.subnetInput.Text or "255.255.255.0",
		Gateway = self.ui.gatewayInput and self.ui.gatewayInput.Text or "0.0.0.0",
		DNSServer = self.ui.dnsInput and self.ui.dnsInput.Text or "8.8.8.8",
	}
	
	-- Validate
	-- TODO: Add IP validation
	
	-- Send to server
	Remotes.UpdateDeviceConfig:FireServer(self.deviceID, newConfig)
	
	print("[ConfigPanel_PC] Config saved:", newConfig.Hostname, newConfig.IP, "DNS:", newConfig.DNSServer)
end

-- Send ping
function ConfigPanel_PC:SendPing()
	if not self.ui.pingInput or not self.ui.pingOutput then
		return
	end
	
	local targetIP = self.ui.pingInput.Text
	
	if targetIP == "" then
		-- Set message based on output type
		if self.ui.pingOutput:IsA("ScrollingFrame") and self.pingOutputLabel then
			self.pingOutputLabel.Text = "Please enter target IP address"
		elseif self.ui.pingOutput:IsA("TextBox") then
			self.ui.pingOutput.Text = "Please enter target IP address"
		end
		return
	end
	
	-- Send ping request to server
	local waitingMsg = "Pinging " .. targetIP .. "...\nPlease wait..."
	if self.ui.pingOutput:IsA("ScrollingFrame") and self.pingOutputLabel then
		self.pingOutputLabel.Text = waitingMsg
	elseif self.ui.pingOutput:IsA("TextBox") then
		self.ui.pingOutput.Text = waitingMsg
	end
	
	-- Mark that we're waiting for ping result (from Quick Test, not CLI)
	self.waitingForPing = true
	self.pingFromCLI = false
	
	-- Request ping test from server
	Remotes.RequestPing:FireServer(self.deviceID, targetIP)
	
	print("[ConfigPanel_PC] Ping requested to:", targetIP)
end

-- Sync device name between input and display
function ConfigPanel_PC:SyncDeviceName()
	if self.ui.deviceNameInput and self.ui.deviceNameLabel then
		local newName = self.ui.deviceNameInput.Text
		self.ui.deviceNameLabel.Text = newName
		
		-- Update device config hostname
		self.deviceConfig.Hostname = newName
	end
end

-- Execute CLI command
function ConfigPanel_PC:ExecuteCLICommand()
	if not self.ui.cliInput or not self.ui.cliOutput then
		return
	end
	
	local command = self.ui.cliInput.Text
	
	if command == "" then
		return
	end
	
	local hostname = self.deviceConfig.Hostname or "PC-01"
	local prompt = "C:\\Users\\" .. hostname .. ">"
	
	-- Get current output text
	local currentOutput = ""
	if self.ui.cliOutput:IsA("ScrollingFrame") then
		-- Get text from TextLabel child
		if self.cliOutputLabel then
			currentOutput = self.cliOutputLabel.Text
		end
	elseif self.ui.cliOutput:IsA("TextBox") then
		currentOutput = self.ui.cliOutput.Text
	end
	
	-- Append command to output
	local newOutput = currentOutput .. "\n" .. prompt .. " " .. command
	
	-- Execute command (simple commands for PC)
	local result = self:ProcessCLICommand(command)
	newOutput = newOutput .. "\n" .. result
	
	-- Add new prompt at the end
	newOutput = newOutput .. "\n\n" .. prompt .. " "
	
	-- Set output text based on type
	if self.ui.cliOutput:IsA("ScrollingFrame") then
		if self.cliOutputLabel then
			self.cliOutputLabel.Text = newOutput
			-- Auto-resize TextLabel height
			local textSize = game:GetService("TextService"):GetTextSize(
				newOutput,
				self.cliOutputLabel.TextSize,
				self.cliOutputLabel.Font,
				Vector2.new(self.cliOutputLabel.AbsoluteSize.X, math.huge)
			)
			self.cliOutputLabel.Size = UDim2.new(1, -10, 0, textSize.Y + 20)
			-- Scroll to bottom
			self.ui.cliOutput.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
			self.ui.cliOutput.CanvasPosition = Vector2.new(0, textSize.Y)
		end
	elseif self.ui.cliOutput:IsA("TextBox") then
		self.ui.cliOutput.Text = newOutput
	end
	
	self.ui.cliInput.Text = ""
	
	print("[ConfigPanel_PC] CLI command executed:", command)
end

-- Process CLI command (simple commands for PC)
function ConfigPanel_PC:ProcessCLICommand(command: string): string
	command = command:lower():match("^%s*(.-)%s*$") -- trim
	
	if command == "ipconfig" or command == "ifconfig" then
		return string.format([[
Ethernet adapter Local Area Connection:
   IPv4 Address. . . . . . . . . : %s
   Subnet Mask . . . . . . . . . : %s
   Default Gateway . . . . . . . : %s
]], self.deviceConfig.IP or "0.0.0.0",
   self.deviceConfig.SubnetMask or "255.255.255.0",
   self.deviceConfig.Gateway or "0.0.0.0")
   
	elseif command:match("^ping%s+(.+)") then
		local target = command:match("^ping%s+(.+)")
		-- Mark that ping is from CLI
		self.waitingForPing = true
		self.pingFromCLI = true
		-- Request ping from server
		Remotes.RequestPing:FireServer(self.deviceID, target)
		return "Pinging " .. target .. " with 32 bytes of data:\nPlease wait..."
		
	elseif command == "help" or command == "?" then
		return [[
Available commands:
  ipconfig    - Display IP configuration
  ping [ip]   - Ping target IP address
  help        - Show this help
]]
	else
		return "Unknown command: " .. command .. "\nType 'help' for available commands."
	end
end

-- Generate MAC Address
function ConfigPanel_PC:GenerateMACAddress(): string
	-- Generate fake MAC based on device ID
	local seed = 0
	for i = 1, #self.deviceID do
		seed = seed + string.byte(self.deviceID, i)
	end
	
	math.randomseed(seed)
	
	local mac = string.format(
		"%02X:%02X:%02X:%02X:%02X:%02X",
		math.random(0, 255),
		math.random(0, 255),
		math.random(0, 255),
		math.random(0, 255),
		math.random(0, 255),
		math.random(0, 255)
	)
	
	return mac
end

-- Handle ping result from server
function ConfigPanel_PC:OnPingResult(pingResult)
	if not self.waitingForPing then
		return -- Not waiting for ping result
	end
	
	local output = ""
	
	if pingResult.Success then
		output = string.format([[Reply from %s: bytes=32 time=%.1fms TTL=%d
Reply from %s: bytes=32 time=%.1fms TTL=%d
Reply from %s: bytes=32 time=%.1fms TTL=%d
Reply from %s: bytes=32 time=%.1fms TTL=%d

Ping statistics for %s:
    Packets: Sent = 4, Received = 4, Lost = 0 (0%% loss)
Approximate round trip times in milli-seconds:
    Minimum = %.1fms, Maximum = %.1fms, Average = %.1fms]],
			pingResult.DestIP, pingResult.Latency, pingResult.TTL,
			pingResult.DestIP, pingResult.Latency + 1, pingResult.TTL,
			pingResult.DestIP, pingResult.Latency - 0.5, pingResult.TTL,
			pingResult.DestIP, pingResult.Latency + 0.5, pingResult.TTL,
			pingResult.DestIP,
			pingResult.Latency - 0.5, pingResult.Latency + 1, pingResult.Latency
		)
	else
		output = string.format([[Request timed out.
Request timed out.
Request timed out.
Request timed out.

Ping statistics for %s:
    Packets: Sent = 4, Received = 0, Lost = 4 (100%% loss)

Error: %s]],
			pingResult.DestIP,
			pingResult.ErrorMessage or "Unknown error"
		)
	end
	
	-- Update appropriate output
	if self.pingFromCLI then
		-- Update CLI output
		if self.ui.cliOutput then
			local hostname = self.deviceConfig.Hostname or "PC-01"
			local prompt = "\n\nC:\\Users\\" .. hostname .. "> "
			
			if self.ui.cliOutput:IsA("ScrollingFrame") then
				if self.cliOutputLabel then
					-- Append to CLI
					local currentText = self.cliOutputLabel.Text
					self.cliOutputLabel.Text = currentText .. "\n" .. output .. prompt
					-- Auto-resize and scroll
					local textSize = game:GetService("TextService"):GetTextSize(
						self.cliOutputLabel.Text,
						self.cliOutputLabel.TextSize,
						self.cliOutputLabel.Font,
						Vector2.new(self.cliOutputLabel.AbsoluteSize.X, math.huge)
					)
					self.cliOutputLabel.Size = UDim2.new(1, -10, 0, textSize.Y + 20)
					self.ui.cliOutput.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
					self.ui.cliOutput.CanvasPosition = Vector2.new(0, textSize.Y)
				end
			elseif self.ui.cliOutput:IsA("TextBox") then
				local currentText = self.ui.cliOutput.Text
				self.ui.cliOutput.Text = currentText .. "\n" .. output .. prompt
			end
		end
	else
		-- Update Quick Test output
		if self.ui.pingOutput then
			local fullOutput = "Pinging " .. pingResult.DestIP .. " with 32 bytes of data:\n\n" .. output
			
			if self.ui.pingOutput:IsA("ScrollingFrame") and self.pingOutputLabel then
				-- Update TextLabel
				self.pingOutputLabel.Text = fullOutput
				
				-- Auto-resize TextLabel height
				local textSize = game:GetService("TextService"):GetTextSize(
					fullOutput,
					self.pingOutputLabel.TextSize,
					self.pingOutputLabel.Font,
					Vector2.new(self.pingOutputLabel.AbsoluteSize.X, math.huge)
				)
				self.pingOutputLabel.Size = UDim2.new(1, -10, 0, textSize.Y + 20)
				
				-- Update canvas size and scroll to top
				self.ui.pingOutput.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
				self.ui.pingOutput.CanvasPosition = Vector2.new(0, 0)
				
			elseif self.ui.pingOutput:IsA("TextBox") then
				-- Update TextBox directly
				self.ui.pingOutput.Text = fullOutput
			end
		end
	end
	
	-- Reset flags
	self.waitingForPing = false
	self.pingFromCLI = false
	
	print("[ConfigPanel_PC] Ping result displayed")
end

-- Show panel
function ConfigPanel_PC:Show()
	if self.panel then
		self.panel.Visible = true
	end
end

-- Close panel
function ConfigPanel_PC:Close()
	-- Save CLI history before closing
	if self.deviceID then
		-- Check if ScrollingFrame (use TextLabel) or TextBox
		if self.cliOutputLabel then
			-- ScrollingFrame with TextLabel
			CLIHistoryStorage[self.deviceID] = self.cliOutputLabel.Text
			print("[ConfigPanel_PC] CLI history saved (ScrollingFrame) for device:", self.deviceID)
		elseif self.ui.cliOutput and self.ui.cliOutput:IsA("TextBox") then
			-- TextBox directly
			CLIHistoryStorage[self.deviceID] = self.ui.cliOutput.Text
			print("[ConfigPanel_PC] CLI history saved (TextBox) for device:", self.deviceID)
		end
	end
	
	if self.panel then
		self.panel.Visible = false
	end
	print("[ConfigPanel_PC] Panel closed")
end

-- Destroy
function ConfigPanel_PC:Destroy()
	self:Close()
	self.panel = nil
	self.deviceID = nil
	self.deviceConfig = nil
end

return ConfigPanel_PC
