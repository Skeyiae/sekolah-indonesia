-- ConfigPanel_Router.luau
-- Router Configuration Panel Handler

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

local ConfigPanel_Router = {}
ConfigPanel_Router.panel = nil
ConfigPanel_Router.deviceID = nil
ConfigPanel_Router.deviceConfig = nil
ConfigPanel_Router.currentInterface = "Giga0" -- "Giga0" or "Giga1"
ConfigPanel_Router.currentPage = "page1" -- "page1" or "page2"
ConfigPanel_Router.routerPowerOn = false
ConfigPanel_Router.staticRoutes = {} -- {route1, route2}

-- UI References
ConfigPanel_Router.ui = {
	-- Side Frame
	sideFrame = nil,
	giga0Btn = nil,
	giga1Btn = nil,
	
	-- Config Frames (Pages)
	configFrame = nil, -- Page 1
	configFrame1 = nil, -- Page 2
	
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
	
	-- Set default power to OFF
	print("[ConfigPanel_Router] Setting default power to OFF")
	self:SetPower(false)
	
	print("[ConfigPanel_Router] Initialized successfully")
end

-- Find all UI elements
function ConfigPanel_Router:FindUIElements()
	local panel = self.panel
	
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
	
	-- Close button
	self.ui.closeBtn = panel:FindFirstChild("CloseButton")
	
	print("[ConfigPanel_Router] UI elements found")
end

-- Setup all callbacks
function ConfigPanel_Router:SetupCallbacks()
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
	
	-- Close panel
	if self.ui.closeBtn then
		self.ui.closeBtn.MouseButton1Click:Connect(function()
			self:Close()
		end)
	end
	
	print("[ConfigPanel_Router] Callbacks setup complete")
end

-- Populate initial data
function ConfigPanel_Router:PopulateData()
	local config = self.deviceConfig
	
	-- Generate MAC Address for router
	if self.ui.macAddressLabel then
		local mac = self:GenerateMACAddress()
		self.ui.macAddressLabel.Text = "MAC: " .. mac
	end
	
	-- Initialize static routes display (hide initially)
	self:UpdateStaticRoutesDisplay()
	
	-- Load interface configs
	self:LoadInterfaceConfig()
	
	-- Update route information
	self:UpdateRouteInformation()
	
	print("[ConfigPanel_Router] Data populated")
end

-- Switch interface (Giga0 or Giga1)
function ConfigPanel_Router:SwitchInterface(interface: string)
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
	
	if page == "page1" then
		-- Show ConfigFrame, hide ConfigFrame1
		if self.ui.configFrame then
			self.ui.configFrame.Visible = true
		end
		if self.ui.configFrame1 then
			self.ui.configFrame1.Visible = false
		end
		
		-- Highlight Page1 buttons
		self:HighlightPageButton(self.ui.page1BtnInFrame, true)
		self:HighlightPageButton(self.ui.page2BtnInFrame, false)
		self:HighlightPageButton(self.ui.page1BtnInFrame1, true)
		self:HighlightPageButton(self.ui.page2BtnInFrame1, false)
		
	else -- page2
		-- Show ConfigFrame1, hide ConfigFrame
		if self.ui.configFrame then
			self.ui.configFrame.Visible = false
		end
		if self.ui.configFrame1 then
			self.ui.configFrame1.Visible = true
		end
		
		-- Highlight Page2 buttons
		self:HighlightPageButton(self.ui.page1BtnInFrame, false)
		self:HighlightPageButton(self.ui.page2BtnInFrame, true)
		self:HighlightPageButton(self.ui.page1BtnInFrame1, false)
		self:HighlightPageButton(self.ui.page2BtnInFrame1, true)
	end
	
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
	local config = self.deviceConfig[interfaceKey] or {}
	
	if self.ui.ipInput then
		self.ui.ipInput.Text = config.IP or "192.168.1.1"
	end
	
	if self.ui.subnetInput then
		self.ui.subnetInput.Text = config.SubnetMask or "255.255.255.0"
	end
	
	if self.ui.bandwidthInput then
		self.ui.bandwidthInput.Text = config.Bandwidth or "1000"
	end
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
	
	-- Send to server
	Remotes.UpdateDeviceConfig:FireServer(self.deviceID, newConfig)
	
	-- Update route information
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

-- Show panel
function ConfigPanel_Router:Show()
	if self.panel then
		self.panel.Visible = true
	end
end

-- Close panel
function ConfigPanel_Router:Close()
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
