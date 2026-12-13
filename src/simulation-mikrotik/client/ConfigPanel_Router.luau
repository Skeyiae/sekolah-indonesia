-- ConfigPanel_Router.luau
-- Router Configuration Panel Handler

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

-- Global CLI history storage (persists across panel opens/closes)
-- Format: { [deviceID] = cliHistoryText }
local CLIHistoryStorage = {}

local ConfigPanel_Router = {}

-- Create a new instance for each router device
function ConfigPanel_Router.new()
	local self = setmetatable({}, { __index = ConfigPanel_Router })
	
	self.panel = nil
	self.deviceID = nil
	self.deviceConfig = nil
	self.currentInterface = "Giga0" -- "Giga0" or "Giga1"
	self.currentPage = "page1" -- "page1" or "page2"
	self.currentTab = "config" -- "config" or "cli"
	self.routerPowerOn = false
	self.staticRoutes = {} -- {route1, route2}
	self.cliOutputLabel = nil -- Reference to CLI TextLabel in ScrollingFrame
	
	return self
end

-- UI References
ConfigPanel_Router.ui = {
	-- Navbar
	navbar = nil,
	configTab = nil,
	cliTab = nil,
	
	-- Side Frame
	sideFrame = nil,
	giga0Btn = nil,
	giga1Btn = nil,
	
	-- Config Frames (Pages)
	configFrame = nil, -- Page 1
	configFrame1 = nil, -- Page 2
	
	-- CLI Frame
	configCLI = nil,
	cliOutput = nil,
	cliInput = nil,
	
	-- Page Navigation (in both frames)
	page1BtnInFrame = nil,
	page2BtnInFrame = nil,
	page1BtnInFrame1 = nil,
	page2BtnInFrame1 = nil,
	
	-- ConfigFrame Page 1 elements
	configInside = nil,
	onBtn = nil,
	offBtn = nil,
	bandwidthInput = nil,
	ipInput = nil,
	subnetInput = nil,
	saveApplyBtn = nil,
	macAddressLabel = nil,
	
	-- StatusLink (Route Information)
	statusLink = nil,
	-- Giga0 info
	connectGiga0 = nil,
	networkGiga0 = nil,
	subnetGiga0 = nil,
	portGiga0 = nil,
	-- Giga1 info
	connectGiga1 = nil,
	networkGiga1 = nil,
	subnetGiga1 = nil,
	portGiga1 = nil,
	-- Static route info
	staticLabel = nil,
	networkStatic = nil,
	subnetStatic = nil,
	staticNextHopVia = nil,
	
	-- ConfigFrame1 Page 2 elements
	configInside1 = nil,
	nextHopGatewayIP = nil,
	ipInput1 = nil,
	subnetInput1 = nil,
	saveApplyBtn1 = nil,
	
	-- RiwayatStatic
	riwayatStatic = nil,
	networkStatic1 = nil,
	subnetMaskStatic1 = nil,
	nextHop1 = nil,
	closeButton1 = nil,
	networkStatic2 = nil,
	subnetMaskStatic2 = nil,
	nextHop2 = nil,
	closeButton2 = nil,
	
	-- Status (like PC)
	statusFrame = nil,
	deviceNameInput = nil, -- TextBox for editing hostname
	statusConnectLabel = nil, -- Running or Not Running
	
	-- Close
	closeBtn = nil,
}

-- Initialize Router Config Panel
function ConfigPanel_Router:Init(panel, deviceID, deviceConfig)
	self.panel = panel
	self.deviceID = deviceID
	self.deviceConfig = deviceConfig or {}
	
	print("[ConfigPanel_Router] Initializing for device:", deviceID)
	
	-- Find all UI elements
	self:FindUIElements()
	
	-- Setup callbacks
	self:SetupCallbacks()
	
	-- Populate initial data
	self:PopulateData()
	
	-- Set default interface to Giga0
	print("[ConfigPanel_Router] Setting default interface to Giga0")
	self:SwitchInterface("Giga0")
	
	-- Set default page to Page 1
	print("[ConfigPanel_Router] Setting default page to Page1")
	self:SwitchPage("page1")
	
	-- Set default tab to Config
	print("[ConfigPanel_Router] Setting default tab to Config")
	self:SwitchTab("config")
	
	-- Set default power to OFF
	print("[ConfigPanel_Router] Setting default power to OFF")
	self:SetPower(false)
	
	print("[ConfigPanel_Router] Initialized successfully")
end

-- Find all UI elements
function ConfigPanel_Router:FindUIElements()
	local panel = self.panel
	
	-- Navbar
	self.ui.navbar = panel:FindFirstChild("Navbar")
	if self.ui.navbar then
		self.ui.configTab = self.ui.navbar:FindFirstChild("ConfigTab")
		self.ui.cliTab = self.ui.navbar:FindFirstChild("CLITab")
	end
	
	-- Side Frame
	self.ui.sideFrame = panel:FindFirstChild("SideFrame")
	if self.ui.sideFrame then
		local giga0Frame = self.ui.sideFrame:FindFirstChild("GigabitEthernet0")
		local giga1Frame = self.ui.sideFrame:FindFirstChild("GigabitEthernet1")
		
		print("[ConfigPanel_Router] Giga0 Frame found:", giga0Frame ~= nil)
		print("[ConfigPanel_Router] Giga1 Frame found:", giga1Frame ~= nil)
		
		if giga0Frame then
			self.ui.giga0Btn = giga0Frame:FindFirstChildOfClass("TextButton")
			print("[ConfigPanel_Router] Giga0 Button found:", self.ui.giga0Btn ~= nil)
			if self.ui.giga0Btn then
				print("[ConfigPanel_Router] Giga0 Button name:", self.ui.giga0Btn.Name)
			end
		end
		if giga1Frame then
			self.ui.giga1Btn = giga1Frame:FindFirstChildOfClass("TextButton")
			print("[ConfigPanel_Router] Giga1 Button found:", self.ui.giga1Btn ~= nil)
			if self.ui.giga1Btn then
				print("[ConfigPanel_Router] Giga1 Button name:", self.ui.giga1Btn.Name)
			end
		end
	else
		warn("[ConfigPanel_Router] SideFrame not found!")
	end
	
	-- CLI Frame
	self.ui.configCLI = panel:FindFirstChild("ConfigCLI")
	if self.ui.configCLI then
		self.ui.cliOutput = self.ui.configCLI:FindFirstChild("OutputFrame")
		self.ui.cliInput = self.ui.configCLI:FindFirstChild("InputBox")
		
		-- Setup CLI output (ScrollingFrame with TextLabel)
		if self.ui.cliOutput and self.ui.cliOutput:IsA("ScrollingFrame") then
			local existingLabel = self.ui.cliOutput:FindFirstChild("OutputText")
			if not existingLabel then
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
				textLabel.Parent = self.ui.cliOutput
			end
			self.cliOutputLabel = self.ui.cliOutput:FindFirstChild("OutputText")
		end
		
		-- Disable ClearTextOnFocus for CLI input
		if self.ui.cliInput then
			self.ui.cliInput.ClearTextOnFocus = false
		end
	end
	
	-- ConfigFrame (Page 1)
	self.ui.configFrame = panel:FindFirstChild("ConfigFrame")
	if self.ui.configFrame then
		-- Page navigation in ConfigFrame
		self.ui.page1BtnInFrame = self.ui.configFrame:FindFirstChild("Page1")
		self.ui.page2BtnInFrame = self.ui.configFrame:FindFirstChild("Page2")
		
		-- ConfigInsideFrame
		self.ui.configInside = self.ui.configFrame:FindFirstChild("ConfigInsideFrame")
		if self.ui.configInside then
			self.ui.onBtn = self.ui.configInside:FindFirstChild("On")
			self.ui.offBtn = self.ui.configInside:FindFirstChild("Off")
			self.ui.bandwidthInput = self.ui.configInside:FindFirstChild("BandwidthInput")
			self.ui.ipInput = self.ui.configInside:FindFirstChild("IPInput")
			self.ui.subnetInput = self.ui.configInside:FindFirstChild("SubnetInput")
			self.ui.saveApplyBtn = self.ui.configInside:FindFirstChild("SaveApply")
			self.ui.macAddressLabel = self.ui.configInside:FindFirstChild("MacAddress")
		end
		
		-- StatusLink (Route Information)
		self.ui.statusLink = self.ui.configFrame:FindFirstChild("StatusLink")
		if self.ui.statusLink then
			-- Giga0
			self.ui.connectGiga0 = self.ui.statusLink:FindFirstChild("ConnectGiga0")
			self.ui.networkGiga0 = self.ui.statusLink:FindFirstChild("NetworkGiga0")
			self.ui.subnetGiga0 = self.ui.statusLink:FindFirstChild("SubnetGiga0")
			self.ui.portGiga0 = self.ui.statusLink:FindFirstChild("PortGiga0")
			-- Giga1
			self.ui.connectGiga1 = self.ui.statusLink:FindFirstChild("ConnectGiga1")
			self.ui.networkGiga1 = self.ui.statusLink:FindFirstChild("NetworkGiga1")
			self.ui.subnetGiga1 = self.ui.statusLink:FindFirstChild("SubnetGiga1")
			self.ui.portGiga1 = self.ui.statusLink:FindFirstChild("PortGiga1")
			-- Static
			self.ui.staticLabel = self.ui.statusLink:FindFirstChild("Static")
			self.ui.networkStatic = self.ui.statusLink:FindFirstChild("NetworkStatic")
			self.ui.subnetStatic = self.ui.statusLink:FindFirstChild("SubnetStatic")
			self.ui.staticNextHopVia = self.ui.statusLink:FindFirstChild("StaticNextHopVia")
		end
	end
	
	-- ConfigFrame1 (Page 2)
	self.ui.configFrame1 = panel:FindFirstChild("ConfigFrame1")
	if self.ui.configFrame1 then
		-- Page navigation in ConfigFrame1
		self.ui.page1BtnInFrame1 = self.ui.configFrame1:FindFirstChild("Page1")
		self.ui.page2BtnInFrame1 = self.ui.configFrame1:FindFirstChild("Page2")
		
		-- ConfigInsideFrame
		self.ui.configInside1 = self.ui.configFrame1:FindFirstChild("ConfigInsideFrame")
		if self.ui.configInside1 then
			self.ui.nextHopGatewayIP = self.ui.configInside1:FindFirstChild("NextHopGatewayIP")
			self.ui.ipInput1 = self.ui.configInside1:FindFirstChild("IPInput")
			self.ui.subnetInput1 = self.ui.configInside1:FindFirstChild("SubnetInput")
			self.ui.saveApplyBtn1 = self.ui.configInside1:FindFirstChild("SaveApply")
		end
		
		-- RiwayatStatic
		self.ui.riwayatStatic = self.ui.configFrame1:FindFirstChild("RiwayatStatic")
		if self.ui.riwayatStatic then
			self.ui.networkStatic1 = self.ui.riwayatStatic:FindFirstChild("NetworkStatic1")
			self.ui.subnetMaskStatic1 = self.ui.riwayatStatic:FindFirstChild("SubnetMaskStatic1")
			self.ui.nextHop1 = self.ui.riwayatStatic:FindFirstChild("NextHop1")
			self.ui.closeButton1 = self.ui.riwayatStatic:FindFirstChild("CloseButton1")
			
			self.ui.networkStatic2 = self.ui.riwayatStatic:FindFirstChild("NetworkStatic2")
			self.ui.subnetMaskStatic2 = self.ui.riwayatStatic:FindFirstChild("SubnetMaskStatic2")
			self.ui.nextHop2 = self.ui.riwayatStatic:FindFirstChild("NextHop2")
			self.ui.closeButton2 = self.ui.riwayatStatic:FindFirstChild("CloseButton2")
		end
	end
	
	-- Status frame (like PC)
	local statusFrame = panel:FindFirstChild("Status")
	if statusFrame then
		self.ui.deviceNameInput = statusFrame:FindFirstChild("DeviceName")
		self.ui.statusConnectLabel = statusFrame:FindFirstChild("StatusConnect")
		
		-- Disable ClearTextOnFocus
		if self.ui.deviceNameInput then
			self.ui.deviceNameInput.ClearTextOnFocus = false
		end
	end
	
	-- Close button
	self.ui.closeBtn = panel:FindFirstChild("CloseButton")
	
	print("[ConfigPanel_Router] UI elements found")
end

-- Setup all callbacks
function ConfigPanel_Router:SetupCallbacks()
	-- Tab switching (Navbar)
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
	
	-- Side Frame interface switching
	if self.ui.giga0Btn then
		print("[ConfigPanel_Router] Setting up Giga0 button callback")
		self.ui.giga0Btn.MouseButton1Click:Connect(function()
			print("[ConfigPanel_Router] Giga0 button clicked!")
			self:SwitchInterface("Giga0")
		end)
	else
		warn("[ConfigPanel_Router] Giga0 button not found - cannot setup callback")
	end
	
	if self.ui.giga1Btn then
		print("[ConfigPanel_Router] Setting up Giga1 button callback")
		self.ui.giga1Btn.MouseButton1Click:Connect(function()
			print("[ConfigPanel_Router] Giga1 button clicked!")
			self:SwitchInterface("Giga1")
		end)
	else
		warn("[ConfigPanel_Router] Giga1 button not found - cannot setup callback")
	end
	
	-- Page navigation (in ConfigFrame)
	if self.ui.page1BtnInFrame then
		self.ui.page1BtnInFrame.MouseButton1Click:Connect(function()
			self:SwitchPage("page1")
		end)
	end
	
	if self.ui.page2BtnInFrame then
		self.ui.page2BtnInFrame.MouseButton1Click:Connect(function()
			self:SwitchPage("page2")
		end)
	end
	
	-- Page navigation (in ConfigFrame1)
	if self.ui.page1BtnInFrame1 then
		self.ui.page1BtnInFrame1.MouseButton1Click:Connect(function()
			self:SwitchPage("page1")
		end)
	end
	
	if self.ui.page2BtnInFrame1 then
		self.ui.page2BtnInFrame1.MouseButton1Click:Connect(function()
			self:SwitchPage("page2")
		end)
	end
	
	-- Power ON/OFF
	if self.ui.onBtn then
		self.ui.onBtn.MouseButton1Click:Connect(function()
			self:SetPower(true)
		end)
	end
	
	if self.ui.offBtn then
		self.ui.offBtn.MouseButton1Click:Connect(function()
			self:SetPower(false)
		end)
	end
	
	-- Save & Apply (Page 1)
	if self.ui.saveApplyBtn then
		self.ui.saveApplyBtn.MouseButton1Click:Connect(function()
			self:SaveInterfaceConfig()
		end)
	end
	
	-- Save & Apply (Page 2)
	if self.ui.saveApplyBtn1 then
		self.ui.saveApplyBtn1.MouseButton1Click:Connect(function()
			self:SaveStaticRoute()
		end)
	end
	
	-- Close buttons for static routes
	if self.ui.closeButton1 then
		self.ui.closeButton1.MouseButton1Click:Connect(function()
			self:RemoveStaticRoute(1)
		end)
	end
	
	if self.ui.closeButton2 then
		self.ui.closeButton2.MouseButton1Click:Connect(function()
			self:RemoveStaticRoute(2)
		end)
	end
	
	-- Device name sync (Status frame)
	if self.ui.deviceNameInput then
		self.ui.deviceNameInput:GetPropertyChangedSignal("Text"):Connect(function()
			self:SyncDeviceName()
		end)
	end
	
	-- Close panel
	if self.ui.closeBtn then
		self.ui.closeBtn.MouseButton1Click:Connect(function()
			self:Close()
		end)
	end
	
	-- CLI Input (Enter key for Cisco IOS commands)
	if self.ui.cliInput then
		self.ui.cliInput.FocusLost:Connect(function(enterPressed)
			if enterPressed then
				self:ExecuteCLICommand()
			end
		end)
	end
	
	print("[ConfigPanel_Router] Callbacks setup complete")
end

-- Populate initial data
function ConfigPanel_Router:PopulateData()
	local config = self.deviceConfig
	
	-- Disable ClearTextOnFocus for all TextBox inputs
	local inputs = {
		self.ui.bandwidthInput,
		self.ui.ipInput,
		self.ui.subnetInput,
		self.ui.deviceNameInput,
		self.ui.nextHopGatewayIP,
		self.ui.ipInput1,
		self.ui.subnetInput1,
	}
	
	for _, input in ipairs(inputs) do
		if input and input:IsA("TextBox") then
			input.ClearTextOnFocus = false
		end
	end
	
	-- Generate MAC Address for router
	if self.ui.macAddressLabel then
		local mac = self:GenerateMACAddress()
		self.ui.macAddressLabel.Text = "MAC: " .. mac
	end
	
	-- Set hostname in Status frame
	local hostname = config.Hostname or "Router"
	if self.ui.deviceNameInput then
		self.ui.deviceNameInput.Text = hostname
	end
	
	-- Set status (initially Not Running until power ON)
	self:UpdateRouterStatus()
	
	-- Initialize static routes display (hide initially)
	self:UpdateStaticRoutesDisplay()
	
	-- Load interface configs
	self:LoadInterfaceConfig()
	
	-- Update route information
	self:UpdateRouteInformation()
	
	-- CLI Welcome Message or Restore History (Cisco IOS style)
	if self.cliOutputLabel then
		-- Check if device has CLI history
		if CLIHistoryStorage[self.deviceID] then
			-- Restore previous CLI history
			self.cliOutputLabel.Text = CLIHistoryStorage[self.deviceID]
			print("[ConfigPanel_Router] CLI history restored for device:", self.deviceID)
		else
			-- Fresh welcome message
			local welcomeText = string.format([[
Cisco IOS Software
(c) SekolahIndonesia. All rights reserved.

%s>]], hostname)
			
			self.cliOutputLabel.Text = welcomeText
			print("[ConfigPanel_Router] CLI initialized with welcome message")
		end
		
		-- Auto-resize and scroll to bottom
		if self.ui.cliOutput then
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
	end
	
	print("[ConfigPanel_Router] Data populated")
end

-- Switch tab (Config or CLI)
function ConfigPanel_Router:SwitchTab(tab: string)
	self.currentTab = tab
	
	if tab == "config" then
		-- Show config frames, hide CLI
		if self.ui.configFrame then
			-- Only show if on page 1
			self.ui.configFrame.Visible = (self.currentPage == "page1")
		end
		if self.ui.configFrame1 then
			-- Only show if on page 2
			self.ui.configFrame1.Visible = (self.currentPage == "page2")
		end
		if self.ui.configCLI then
			self.ui.configCLI.Visible = false
		end
		
		-- Highlight Config tab
		self:HighlightTab(self.ui.configTab, true)
		self:HighlightTab(self.ui.cliTab, false)
		
	else -- cli
		-- Hide config frames, show CLI
		if self.ui.configFrame then
			self.ui.configFrame.Visible = false
		end
		if self.ui.configFrame1 then
			self.ui.configFrame1.Visible = false
		end
		if self.ui.configCLI then
			self.ui.configCLI.Visible = true
		end
		
		-- Highlight CLI tab
		self:HighlightTab(self.ui.configTab, false)
		self:HighlightTab(self.ui.cliTab, true)
	end
	
	print("[ConfigPanel_Router] Switched to tab:", tab)
end

-- Highlight tab (like PC panel)
function ConfigPanel_Router:HighlightTab(tab, active: boolean)
	if not tab then return end
	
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

-- Switch interface (Giga0 or Giga1)
function ConfigPanel_Router:SwitchInterface(interface: string)
	-- Save current interface config before switching
	if self.currentInterface then
		self:SaveCurrentInterfaceToMemory()
	end
	
	-- Switch to new interface
	self.currentInterface = interface
	
	-- Highlight selected interface button
	if interface == "Giga0" then
		self:HighlightInterfaceButton(self.ui.giga0Btn, true)
		self:HighlightInterfaceButton(self.ui.giga1Btn, false)
	else
		self:HighlightInterfaceButton(self.ui.giga0Btn, false)
		self:HighlightInterfaceButton(self.ui.giga1Btn, true)
	end
	
	-- Load config for this interface
	self:LoadInterfaceConfig()
	
	print("[ConfigPanel_Router] Switched to interface:", interface)
end

-- Save current interface config to memory (not to server yet)
function ConfigPanel_Router:SaveCurrentInterfaceToMemory()
	local interfaceKey = self.currentInterface
	
	-- Initialize interface config if not exists
	if not self.deviceConfig[interfaceKey] then
		self.deviceConfig[interfaceKey] = {}
	end
	
	-- Save current values from input fields
	self.deviceConfig[interfaceKey].IP = self.ui.ipInput and self.ui.ipInput.Text or "192.168.1.1"
	self.deviceConfig[interfaceKey].SubnetMask = self.ui.subnetInput and self.ui.subnetInput.Text or "255.255.255.0"
	self.deviceConfig[interfaceKey].Bandwidth = self.ui.bandwidthInput and self.ui.bandwidthInput.Text or "1000"
	
	print("[ConfigPanel_Router] Saved to memory:", interfaceKey, self.deviceConfig[interfaceKey].IP)
end

-- Highlight interface button (blue background)
function ConfigPanel_Router:HighlightInterfaceButton(button, active: boolean)
	if not button then return end
	
	-- Get the parent Frame (GigabitEthernet0 or GigabitEthernet1)
	local frame = button.Parent
	if not frame then return end
	
	local targetColor = active and Color3.fromRGB(0, 122, 204) or Color3.fromRGB(50, 50, 50)
	local targetTransparency = active and 0.3 or 0.7
	
	-- Tween the Frame, not the button
	local tween = TweenService:Create(
		frame,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			BackgroundColor3 = targetColor,
			BackgroundTransparency = targetTransparency
		}
	)
	tween:Play()
end

-- Switch page (Page 1 or Page 2)
function ConfigPanel_Router:SwitchPage(page: string)
	self.currentPage = page
	
	-- Only show/hide if on config tab
	if self.currentTab == "config" then
		if page == "page1" then
			-- Show ConfigFrame, hide ConfigFrame1
			if self.ui.configFrame then
				self.ui.configFrame.Visible = true
			end
			if self.ui.configFrame1 then
				self.ui.configFrame1.Visible = false
			end
		else -- page2
			-- Show ConfigFrame1, hide ConfigFrame
			if self.ui.configFrame then
				self.ui.configFrame.Visible = false
			end
			if self.ui.configFrame1 then
				self.ui.configFrame1.Visible = true
			end
		end
	end
	
	-- Highlight Page buttons (regardless of tab)
	self:HighlightPageButton(self.ui.page1BtnInFrame, page == "page1")
	self:HighlightPageButton(self.ui.page2BtnInFrame, page == "page2")
	self:HighlightPageButton(self.ui.page1BtnInFrame1, page == "page1")
	self:HighlightPageButton(self.ui.page2BtnInFrame1, page == "page2")
	
	print("[ConfigPanel_Router] Switched to page:", page)
end

-- Highlight page button (UIStroke green)
function ConfigPanel_Router:HighlightPageButton(button, active: boolean)
	if not button then return end
	
	local uiStroke = button:FindFirstChildOfClass("UIStroke")
	if not uiStroke then return end
	
	local strokeColor = active and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(100, 100, 100)
	local strokeThickness = active and 3 or 1
	
	local tween = TweenService:Create(
		uiStroke,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Color = strokeColor,
			Thickness = strokeThickness
		}
	)
	tween:Play()
end

-- Set router power (ON/OFF)
function ConfigPanel_Router:SetPower(powerOn: boolean)
	self.routerPowerOn = powerOn
	
	-- Highlight ON/OFF button
	if powerOn then
		self:HighlightPowerButton(self.ui.onBtn, true)
		self:HighlightPowerButton(self.ui.offBtn, false)
	else
		self:HighlightPowerButton(self.ui.onBtn, false)
		self:HighlightPowerButton(self.ui.offBtn, true)
	end
	
	-- Enable/disable inputs based on power
	local enabled = powerOn
	if self.ui.bandwidthInput then self.ui.bandwidthInput.TextEditable = enabled end
	if self.ui.ipInput then self.ui.ipInput.TextEditable = enabled end
	if self.ui.subnetInput then self.ui.subnetInput.TextEditable = enabled end
	
	-- Update status
	self:UpdateRouterStatus()
	
	print("[ConfigPanel_Router] Power:", powerOn and "ON" or "OFF")
end

-- Highlight power button (UIStroke green)
function ConfigPanel_Router:HighlightPowerButton(button, active: boolean)
	if not button then return end
	
	local uiStroke = button:FindFirstChildOfClass("UIStroke")
	if not uiStroke then return end
	
	local strokeColor = active and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(100, 100, 100)
	local strokeThickness = active and 2 or 1 -- Smaller thickness (was 3)
	
	local tween = TweenService:Create(
		uiStroke,
		TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Color = strokeColor,
			Thickness = strokeThickness
		}
	)
	tween:Play()
end

-- Load interface config from deviceConfig
function ConfigPanel_Router:LoadInterfaceConfig()
	local interfaceKey = self.currentInterface
	
	-- Initialize if not exists with default values
	if not self.deviceConfig[interfaceKey] then
		self.deviceConfig[interfaceKey] = {
			IP = interfaceKey == "Giga0" and "192.168.1.1" or "192.168.2.1",
			SubnetMask = "255.255.255.0",
			Bandwidth = "1000"
		}
	end
	
	local config = self.deviceConfig[interfaceKey]
	
	if self.ui.ipInput then
		self.ui.ipInput.Text = config.IP or "192.168.1.1"
	end
	
	if self.ui.subnetInput then
		self.ui.subnetInput.Text = config.SubnetMask or "255.255.255.0"
	end
	
	if self.ui.bandwidthInput then
		self.ui.bandwidthInput.Text = config.Bandwidth or "1000"
	end
	
	print("[ConfigPanel_Router] Loaded config for", interfaceKey, "IP:", config.IP)
end

-- Save interface config to server
function ConfigPanel_Router:SaveInterfaceConfig()
	if not self.routerPowerOn then
		warn("[ConfigPanel_Router] Router is OFF - cannot save config")
		return
	end
	
	local interfaceKey = self.currentInterface
	local newConfig = {
		[interfaceKey] = {
			IP = self.ui.ipInput and self.ui.ipInput.Text or "0.0.0.0",
			SubnetMask = self.ui.subnetInput and self.ui.subnetInput.Text or "255.255.255.0",
			Bandwidth = self.ui.bandwidthInput and self.ui.bandwidthInput.Text or "1000",
		}
	}
	
	-- Update local deviceConfig first (so UpdateRouteInformation reads new values)
	if not self.deviceConfig[interfaceKey] then
		self.deviceConfig[interfaceKey] = {}
	end
	self.deviceConfig[interfaceKey].IP = newConfig[interfaceKey].IP
	self.deviceConfig[interfaceKey].SubnetMask = newConfig[interfaceKey].SubnetMask
	self.deviceConfig[interfaceKey].Bandwidth = newConfig[interfaceKey].Bandwidth
	
	-- Send to server
	Remotes.UpdateDeviceConfig:FireServer(self.deviceID, newConfig)
	
	-- Update route information (now reads from updated deviceConfig)
	self:UpdateRouteInformation()
	
	print("[ConfigPanel_Router] Interface config saved:", interfaceKey, newConfig[interfaceKey].IP)
end

-- Save static route (Page 2)
function ConfigPanel_Router:SaveStaticRoute()
	local network = self.ui.ipInput1 and self.ui.ipInput1.Text or ""
	local subnet = self.ui.subnetInput1 and self.ui.subnetInput1.Text or ""
	local nextHop = self.ui.nextHopGatewayIP and self.ui.nextHopGatewayIP.Text or ""
	
	if network == "" or subnet == "" or nextHop == "" then
		warn("[ConfigPanel_Router] Empty static route fields")
		return
	end
	
	-- Add to static routes (max 2)
	if #self.staticRoutes < 2 then
		table.insert(self.staticRoutes, {
			Network = network,
			SubnetMask = subnet,
			NextHop = nextHop
		})
		
		-- Update display
		self:UpdateStaticRoutesDisplay()
		
		-- Clear inputs
		if self.ui.ipInput1 then self.ui.ipInput1.Text = "" end
		if self.ui.subnetInput1 then self.ui.subnetInput1.Text = "" end
		if self.ui.nextHopGatewayIP then self.ui.nextHopGatewayIP.Text = "" end
		
		print("[ConfigPanel_Router] Static route added:", network, "via", nextHop)
	else
		warn("[ConfigPanel_Router] Maximum 2 static routes reached")
	end
end

-- Remove static route
function ConfigPanel_Router:RemoveStaticRoute(index: number)
	if self.staticRoutes[index] then
		table.remove(self.staticRoutes, index)
		self:UpdateStaticRoutesDisplay()
		print("[ConfigPanel_Router] Static route", index, "removed")
	end
end

-- Update static routes display
function ConfigPanel_Router:UpdateStaticRoutesDisplay()
	-- Route 1
	if self.staticRoutes[1] then
		if self.ui.networkStatic1 then
			self.ui.networkStatic1.Visible = true
			self.ui.networkStatic1.Text = self.staticRoutes[1].Network
		end
		if self.ui.subnetMaskStatic1 then
			self.ui.subnetMaskStatic1.Visible = true
			self.ui.subnetMaskStatic1.Text = self.staticRoutes[1].SubnetMask
		end
		if self.ui.nextHop1 then
			self.ui.nextHop1.Visible = true
			self.ui.nextHop1.Text = self.staticRoutes[1].NextHop
		end
		if self.ui.closeButton1 then
			self.ui.closeButton1.Visible = true
		end
	else
		if self.ui.networkStatic1 then self.ui.networkStatic1.Visible = false end
		if self.ui.subnetMaskStatic1 then self.ui.subnetMaskStatic1.Visible = false end
		if self.ui.nextHop1 then self.ui.nextHop1.Visible = false end
		if self.ui.closeButton1 then self.ui.closeButton1.Visible = false end
	end
	
	-- Route 2
	if self.staticRoutes[2] then
		if self.ui.networkStatic2 then
			self.ui.networkStatic2.Visible = true
			self.ui.networkStatic2.Text = self.staticRoutes[2].Network
		end
		if self.ui.subnetMaskStatic2 then
			self.ui.subnetMaskStatic2.Visible = true
			self.ui.subnetMaskStatic2.Text = self.staticRoutes[2].SubnetMask
		end
		if self.ui.nextHop2 then
			self.ui.nextHop2.Visible = true
			self.ui.nextHop2.Text = self.staticRoutes[2].NextHop
		end
		if self.ui.closeButton2 then
			self.ui.closeButton2.Visible = true
		end
	else
		if self.ui.networkStatic2 then self.ui.networkStatic2.Visible = false end
		if self.ui.subnetMaskStatic2 then self.ui.subnetMaskStatic2.Visible = false end
		if self.ui.nextHop2 then self.ui.nextHop2.Visible = false end
		if self.ui.closeButton2 then self.ui.closeButton2.Visible = false end
	end
end

-- Update route information (StatusLink)
function ConfigPanel_Router:UpdateRouteInformation()
	-- Giga0 info
	local giga0Config = self.deviceConfig.Giga0 or {}
	if self.ui.connectGiga0 then self.ui.connectGiga0.Text = "Connected" end
	if self.ui.networkGiga0 then self.ui.networkGiga0.Text = giga0Config.IP or "0.0.0.0" end
	if self.ui.subnetGiga0 then self.ui.subnetGiga0.Text = giga0Config.SubnetMask or "0.0.0.0" end
	if self.ui.portGiga0 then self.ui.portGiga0.Text = "Gi0/0" end
	
	-- Giga1 info
	local giga1Config = self.deviceConfig.Giga1 or {}
	if self.ui.connectGiga1 then self.ui.connectGiga1.Text = "Connected" end
	if self.ui.networkGiga1 then self.ui.networkGiga1.Text = giga1Config.IP or "0.0.0.0" end
	if self.ui.subnetGiga1 then self.ui.subnetGiga1.Text = giga1Config.SubnetMask or "0.0.0.0" end
	if self.ui.portGiga1 then self.ui.portGiga1.Text = "Gi0/1" end
	
	-- Static route info (first static route if exists)
	if self.staticRoutes[1] then
		if self.ui.staticLabel then self.ui.staticLabel.Text = "S" end
		if self.ui.networkStatic then self.ui.networkStatic.Text = self.staticRoutes[1].Network end
		if self.ui.subnetStatic then self.ui.subnetStatic.Text = self.staticRoutes[1].SubnetMask end
		if self.ui.staticNextHopVia then self.ui.staticNextHopVia.Text = "via " .. self.staticRoutes[1].NextHop end
	else
		if self.ui.staticLabel then self.ui.staticLabel.Text = "-" end
		if self.ui.networkStatic then self.ui.networkStatic.Text = "N/A" end
		if self.ui.subnetStatic then self.ui.subnetStatic.Text = "N/A" end
		if self.ui.staticNextHopVia then self.ui.staticNextHopVia.Text = "N/A" end
	end
end

-- Execute CLI command (Cisco IOS style)
function ConfigPanel_Router:ExecuteCLICommand()
	if not self.ui.cliInput or not self.cliOutputLabel then
		return
	end
	
	local command = self.ui.cliInput.Text:match("^%s*(.-)%s*$") -- trim
	
	if command == "" then
		return
	end
	
	-- Get current prompt based on mode (will be more complex with enable/config modes later)
	local hostname = self.deviceConfig.Hostname or "Router"
	local prompt = hostname .. ">"
	
	-- Append command to output
	local currentOutput = self.cliOutputLabel.Text
	local newOutput = currentOutput .. "\n" .. prompt .. " " .. command
	
	-- Process command (basic Cisco IOS commands)
	local result = self:ProcessCiscoCommand(command)
	newOutput = newOutput .. "\n" .. result
	
	-- Add new prompt at the end
	newOutput = newOutput .. "\n\n" .. prompt .. " "
	
	-- Update CLI output
	self.cliOutputLabel.Text = newOutput
	
	-- Auto-resize and scroll
	local textSize = game:GetService("TextService"):GetTextSize(
		newOutput,
		self.cliOutputLabel.TextSize,
		self.cliOutputLabel.Font,
		Vector2.new(self.cliOutputLabel.AbsoluteSize.X, math.huge)
	)
	self.cliOutputLabel.Size = UDim2.new(1, -10, 0, textSize.Y + 20)
	self.ui.cliOutput.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
	self.ui.cliOutput.CanvasPosition = Vector2.new(0, textSize.Y)
	
	-- Clear input
	self.ui.cliInput.Text = ""
	
	print("[ConfigPanel_Router] CLI command executed:", command)
end

-- Process Cisco IOS commands
function ConfigPanel_Router:ProcessCiscoCommand(command: string): string
	command = command:lower():match("^%s*(.-)%s*$") -- trim and lowercase
	
	-- Show running-config
	if command == "show running-config" or command == "show run" then
		local giga0 = self.deviceConfig.Giga0 or {}
		local giga1 = self.deviceConfig.Giga1 or {}
		
		return string.format([[
Building configuration...

Current configuration:
!
hostname %s
!
interface GigabitEthernet0/0
 ip address %s %s
 no shutdown
!
interface GigabitEthernet0/1
 ip address %s %s
 no shutdown
!
end]], 
			self.deviceConfig.Hostname or "Router",
			giga0.IP or "0.0.0.0", giga0.SubnetMask or "255.255.255.0",
			giga1.IP or "0.0.0.0", giga1.SubnetMask or "255.255.255.0"
		)
	
	-- Show IP interface brief
	elseif command == "show ip interface brief" or command == "show ip int brief" then
		local giga0 = self.deviceConfig.Giga0 or {}
		local giga1 = self.deviceConfig.Giga1 or {}
		
		return string.format([[
Interface              IP-Address      OK? Method Status                Protocol
GigabitEthernet0/0     %-15s YES manual up                    up
GigabitEthernet0/1     %-15s YES manual up                    up]], 
			giga0.IP or "unassigned",
			giga1.IP or "unassigned"
		)
	
	-- Show interfaces
	elseif command == "show interfaces" or command == "show int" then
		return [[
GigabitEthernet0/0 is up, line protocol is up
  Hardware is Gigabit Ethernet, address is 0000.0c07.ac00
  MTU 1500 bytes, BW 1000000 Kbit

GigabitEthernet0/1 is up, line protocol is up
  Hardware is Gigabit Ethernet, address is 0000.0c07.ac01
  MTU 1500 bytes, BW 1000000 Kbit]]
	
	-- Show IP route
	elseif command == "show ip route" then
		local giga0 = self.deviceConfig.Giga0 or {}
		local giga1 = self.deviceConfig.Giga1 or {}
		local routes = "Codes: C - connected, S - static\n\n"
		
		if giga0.IP and giga0.IP ~= "0.0.0.0" then
			routes = routes .. string.format("C    %s is directly connected, GigabitEthernet0/0\n", giga0.IP)
		end
		if giga1.IP and giga1.IP ~= "0.0.0.0" then
			routes = routes .. string.format("C    %s is directly connected, GigabitEthernet0/1\n", giga1.IP)
		end
		
		-- Show static routes
		for _, route in ipairs(self.staticRoutes) do
			routes = routes .. string.format("S    %s/%s via %s\n", 
				route.Network, route.SubnetMask, route.NextHop)
		end
		
		return routes
	
	-- Help
	elseif command == "?" or command == "help" then
		return [[
Available commands:
  show running-config  - Display running configuration
  show ip interface brief - Display interface status
  show interfaces      - Display interface details
  show ip route        - Display routing table
  ?                    - Show this help
  
Note: This is a simplified Cisco IOS CLI.
Use Config tab for full configuration.]]
	
	else
		return "% Invalid input detected at '^' marker.\nType '?' for help."
	end
end

-- Generate MAC Address
function ConfigPanel_Router:GenerateMACAddress(): string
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

-- Update router status (Running or Not Running)
function ConfigPanel_Router:UpdateRouterStatus()
	if not self.ui.statusConnectLabel then
		return
	end
	
	if self.routerPowerOn then
		self.ui.statusConnectLabel.Text = "Status: Running"
	else
		self.ui.statusConnectLabel.Text = "Status: Not Running"
	end
	
	-- Always white text
	self.ui.statusConnectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
end

-- Sync device name from Status input
function ConfigPanel_Router:SyncDeviceName()
	if self.ui.deviceNameInput then
		local newName = self.ui.deviceNameInput.Text
		self.deviceConfig.Hostname = newName
		
		-- Update CLI prompt if needed
		-- (Will take effect on next command)
		
		print("[ConfigPanel_Router] Hostname changed to:", newName)
	end
end

-- Show panel
function ConfigPanel_Router:Show()
	if self.panel then
		self.panel.Visible = true
	end
end

-- Close panel
function ConfigPanel_Router:Close()
	-- Save CLI history before closing
	if self.cliOutputLabel and self.deviceID then
		CLIHistoryStorage[self.deviceID] = self.cliOutputLabel.Text
		print("[ConfigPanel_Router] CLI history saved for device:", self.deviceID)
	end
	
	if self.panel then
		self.panel.Visible = false
	end
	print("[ConfigPanel_Router] Panel closed")
end

-- Destroy
function ConfigPanel_Router:Destroy()
	self:Close()
	self.panel = nil
	self.deviceID = nil
	self.deviceConfig = nil
end

return ConfigPanel_Router
