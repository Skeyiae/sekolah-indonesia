-- ConfigPanel_Switch.luau
-- Switch Configuration Panel Handler

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

-- Global CLI history storage (persists across panel opens/closes)
local CLIHistoryStorage = {}

local ConfigPanel_Switch = {}

-- Create a new instance for each switch device
function ConfigPanel_Switch.new()
	local self = setmetatable({}, { __index = ConfigPanel_Switch })
	
	self.panel = nil
	self.deviceID = nil
	self.deviceConfig = nil
	self.currentInterface = "Fast0" -- Fast0 to Fast14
	self.currentTab = "config" -- "config" or "cli"
	self.switchPowerOn = true -- Switch default ON
	self.vlans = {} -- {[vlanID] = vlanName}
	self.portConfigs = {} -- {[interface] = {mode="access", status="up", vlanID=1}}
	self.macAddressTable = {} -- {[interface] = macAddress}
	self.cliOutputLabel = nil
	self.dropdownVisible = false
	
	return self
end

-- UI References
ConfigPanel_Switch.ui = {
	-- SideFrame (Port buttons)
	sideFrame = nil,
	portButtons = {}, -- Fast0 to Fast14
	
	-- Navbar
	navbar = nil,
	configTab = nil,
	cliTab = nil,
	
	-- ConfigFrame
	configFrame = nil,
	configCLI = nil,
	
	-- ConfigInsideFrame
	configInside = nil,
	accessBtn = nil,
	trunkBtn = nil,
	upBtn = nil,
	shutdownBtn = nil,
	saveApplyBtn = nil,
	vlanIDDisplay = nil, -- READ ONLY display
	dropdownBtn = nil, -- Button to open dropdown
	
	-- Dropdown (dynamically created)
	dropdownFrame = nil,
	
	-- AddVlan
	addVlan = nil,
	addVlanIDInput = nil,
	addVlanNameInput = nil,
	addVlanBtn = nil,
	
	-- StatusLink (ScrollingFrame)
	statusLink = nil,
	-- Template row (will be cloned)
	macTemplate = nil,
	portTemplate = nil,
	typeTemplate = nil,
	vlanTemplate = nil,
	
	-- Status Frame
	statusFrame = nil,
	deviceNameInput = nil,
	statusConnectLabel = nil,
	
	-- Close button
	closeBtn = nil,
}

-- Initialize Switch Config Panel
function ConfigPanel_Switch:Init(panel, deviceID, deviceConfig)
	self.panel = panel
	self.deviceID = deviceID
	self.deviceConfig = deviceConfig or {}
	
	print("[ConfigPanel_Switch] Initializing for device:", deviceID)
	
	-- Initialize default VLAN 1
	self.vlans = {[1] = "default"}
	
	-- Initialize port configs (15 ports: Fast0-Fast14)
	for i = 0, 14 do
		local portName = "Fast" .. i
		self.portConfigs[portName] = {
			mode = "access", -- access or trunk
			status = "up", -- up or shutdown
			vlanID = 1, -- Default VLAN 1
			allowedVlans = {1}, -- For trunk mode
		}
	end
	
	-- Load saved config if exists
	if deviceConfig.PortConfigs then
		self.portConfigs = deviceConfig.PortConfigs
	end
	if deviceConfig.VLANs then
		self.vlans = deviceConfig.VLANs
	end
	
	-- Find UI elements
	self:FindUIElements()
	
	-- Setup callbacks
	self:SetupCallbacks()
	
	-- Populate data
	self:PopulateData()
	
	-- Set default interface
	self:SwitchInterface("Fast0")
	
	-- Set default tab
	self:SwitchTab("config")
	
	print("[ConfigPanel_Switch] Initialized successfully")
end

-- Find all UI elements
function ConfigPanel_Switch:FindUIElements()
	local panel = self.panel
	
	-- SideFrame with port buttons (Fast0-Fast14)
	self.ui.sideFrame = panel:FindFirstChild("SideFrame")
	if self.ui.sideFrame then
		for i = 0, 14 do
			local portFrameName = "Fast" .. i
			local portFrame = self.ui.sideFrame:FindFirstChild(portFrameName)
			if portFrame then
				local portBtn = portFrame:FindFirstChildOfClass("TextButton")
				if portBtn then
					self.ui.portButtons[portFrameName] = portBtn
					print("[ConfigPanel_Switch] Found port button:", portFrameName)
				end
			end
		end
	end
	
	-- Navbar
	self.ui.navbar = panel:FindFirstChild("Navbar")
	if self.ui.navbar then
		self.ui.configTab = self.ui.navbar:FindFirstChild("ConfigTab")
		self.ui.cliTab = self.ui.navbar:FindFirstChild("CLITab")
	end
	
	-- ConfigFrame and ConfigCLI
	self.ui.configFrame = panel:FindFirstChild("ConfigFrame")
	self.ui.configCLI = panel:FindFirstChild("ConfigCLI")
	
	-- ConfigCLI setup (for CLI output)
	if self.ui.configCLI then
		local cliOutput = self.ui.configCLI:FindFirstChild("OutputFrame")
		local cliInput = self.ui.configCLI:FindFirstChild("InputBox")
		
		if cliOutput and cliOutput:IsA("ScrollingFrame") then
			local existingLabel = cliOutput:FindFirstChild("OutputText")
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
				textLabel.Parent = cliOutput
			end
			self.cliOutputLabel = cliOutput:FindFirstChild("OutputText")
		end
		
		if cliInput then
			cliInput.ClearTextOnFocus = false
		end
	end
	
	-- ConfigInsideFrame
	if self.ui.configFrame then
		self.ui.configInside = self.ui.configFrame:FindFirstChild("ConfigInsideFrame")
		
		if self.ui.configInside then
			self.ui.accessBtn = self.ui.configInside:FindFirstChild("Access")
			self.ui.trunkBtn = self.ui.configInside:FindFirstChild("Trunk")
			self.ui.upBtn = self.ui.configInside:FindFirstChild("Up")
			self.ui.shutdownBtn = self.ui.configInside:FindFirstChild("Shutdown")
			self.ui.saveApplyBtn = self.ui.configInside:FindFirstChild("SaveApply")
			self.ui.vlanIDDisplay = self.ui.configInside:FindFirstChild("VlanID")
			
			-- Dropdown button inside VlanID
			if self.ui.vlanIDDisplay then
				self.ui.dropdownBtn = self.ui.vlanIDDisplay:FindFirstChild("Dropdown")
				-- Make VlanID read-only
				self.ui.vlanIDDisplay.TextEditable = false
			end
		end
		
		-- AddVlan section
		self.ui.addVlan = self.ui.configFrame:FindFirstChild("AddVlan")
		if self.ui.addVlan then
			self.ui.addVlanIDInput = self.ui.addVlan:FindFirstChild("VlanID")
			self.ui.addVlanNameInput = self.ui.addVlan:FindFirstChild("VlanName")
			self.ui.addVlanBtn = self.ui.addVlan:FindFirstChild("AddVlan")
			
			-- Disable ClearTextOnFocus
			if self.ui.addVlanIDInput then
				self.ui.addVlanIDInput.ClearTextOnFocus = false
			end
			if self.ui.addVlanNameInput then
				self.ui.addVlanNameInput.ClearTextOnFocus = false
			end
		end
		
		-- StatusLink (ScrollingFrame with port status table)
		self.ui.statusLink = self.ui.configFrame:FindFirstChild("StatusLink")
		if self.ui.statusLink then
			-- Template elements (row 1)
			self.ui.macTemplate = self.ui.statusLink:FindFirstChild("MacAddress1")
			self.ui.portTemplate = self.ui.statusLink:FindFirstChild("Port1")
			self.ui.typeTemplate = self.ui.statusLink:FindFirstChild("Type1")
			self.ui.vlanTemplate = self.ui.statusLink:FindFirstChild("Vlan1")
		end
	end
	
	-- Status Frame
	local statusFrame = panel:FindFirstChild("Status")
	if statusFrame then
		self.ui.deviceNameInput = statusFrame:FindFirstChild("DeviceName")
		self.ui.statusConnectLabel = statusFrame:FindFirstChild("StatusConnect")
		
		if self.ui.deviceNameInput then
			self.ui.deviceNameInput.ClearTextOnFocus = false
		end
	end
	
	-- Close button
	self.ui.closeBtn = panel:FindFirstChild("CloseButton")
	
	print("[ConfigPanel_Switch] UI elements found")
end

-- Setup callbacks
function ConfigPanel_Switch:SetupCallbacks()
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
	
	-- Port buttons (Fast0-Fast14)
	for portName, portBtn in pairs(self.ui.portButtons) do
		portBtn.MouseButton1Click:Connect(function()
			self:SwitchInterface(portName)
		end)
	end
	
	-- Mode buttons (Access/Trunk)
	if self.ui.accessBtn then
		self.ui.accessBtn.MouseButton1Click:Connect(function()
			self:SetMode("access")
		end)
	end
	
	if self.ui.trunkBtn then
		self.ui.trunkBtn.MouseButton1Click:Connect(function()
			self:SetMode("trunk")
		end)
	end
	
	-- Status buttons (Up/Shutdown)
	if self.ui.upBtn then
		self.ui.upBtn.MouseButton1Click:Connect(function()
			self:SetStatus("up")
		end)
	end
	
	if self.ui.shutdownBtn then
		self.ui.shutdownBtn.MouseButton1Click:Connect(function()
			self:SetStatus("shutdown")
		end)
	end
	
	-- Dropdown button (VLAN selector)
	if self.ui.dropdownBtn then
		self.ui.dropdownBtn.MouseButton1Click:Connect(function()
			self:ToggleVLANDropdown()
		end)
	end
	
	-- Save & Apply
	if self.ui.saveApplyBtn then
		self.ui.saveApplyBtn.MouseButton1Click:Connect(function()
			self:SavePortConfig()
		end)
	end
	
	-- Add VLAN button
	if self.ui.addVlanBtn then
		self.ui.addVlanBtn.MouseButton1Click:Connect(function()
			self:AddVLAN()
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
	if self.ui.configCLI then
		local cliInput = self.ui.configCLI:FindFirstChild("InputBox")
		if cliInput then
			cliInput.FocusLost:Connect(function(enterPressed)
				if enterPressed then
					self:ExecuteCLICommand()
				end
			end)
		end
	end
	
	print("[ConfigPanel_Switch] Callbacks setup complete")
end

-- Populate initial data
function ConfigPanel_Switch:PopulateData()
	local config = self.deviceConfig
	
	-- Set hostname
	local hostname = config.Hostname or "Switch"
	if self.ui.deviceNameInput then
		self.ui.deviceNameInput.Text = hostname
	end
	
	-- Set status (always connected for switch)
	if self.ui.statusConnectLabel then
		self.ui.statusConnectLabel.Text = "Status: Connected"
		self.ui.statusConnectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
	
	-- Update port status table
	self:UpdatePortStatusTable()
	
	-- CLI Welcome Message or Restore History
	if self.cliOutputLabel then
		if CLIHistoryStorage[self.deviceID] then
			-- Restore CLI history
			self.cliOutputLabel.Text = CLIHistoryStorage[self.deviceID]
			print("[ConfigPanel_Switch] CLI history restored")
			
			-- Auto-resize and scroll
			self:AutoResizeCLI()
		else
			-- Fresh welcome message
			local welcomeText = string.format([[
Cisco IOS Software
(c) SekolahIndonesia. All rights reserved.

%s>]], hostname)
			
			self.cliOutputLabel.Text = welcomeText
			print("[ConfigPanel_Switch] CLI initialized with welcome message")
		end
	end
	
	print("[ConfigPanel_Switch] Data populated")
end

-- Switch tab (Config or CLI)
function ConfigPanel_Switch:SwitchTab(tab: string)
	self.currentTab = tab
	
	if tab == "config" then
		if self.ui.configFrame then
			self.ui.configFrame.Visible = true
		end
		if self.ui.configCLI then
			self.ui.configCLI.Visible = false
		end
		
		self:HighlightTab(self.ui.configTab, true)
		self:HighlightTab(self.ui.cliTab, false)
		
	else -- cli
		if self.ui.configFrame then
			self.ui.configFrame.Visible = false
		end
		if self.ui.configCLI then
			self.ui.configCLI.Visible = true
		end
		
		self:HighlightTab(self.ui.configTab, false)
		self:HighlightTab(self.ui.cliTab, true)
	end
	
	print("[ConfigPanel_Switch] Switched to tab:", tab)
end

-- Highlight tab
function ConfigPanel_Switch:HighlightTab(tab, active: boolean)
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

-- Switch interface (Fast0-Fast14)
function ConfigPanel_Switch:SwitchInterface(interface: string)
	-- Save current interface config to memory
	if self.currentInterface then
		self:SaveCurrentInterfaceToMemory()
	end
	
	self.currentInterface = interface
	
	-- Highlight selected port button
	for portName, portBtn in pairs(self.ui.portButtons) do
		local isActive = (portName == interface)
		self:HighlightPortButton(portBtn, isActive)
	end
	
	-- Load config for this interface
	self:LoadInterfaceConfig()
	
	print("[ConfigPanel_Switch] Switched to interface:", interface)
end

-- Highlight port button
function ConfigPanel_Switch:HighlightPortButton(button, active: boolean)
	if not button then return end
	
	-- Get parent Frame
	local frame = button.Parent
	if not frame then return end
	
	local targetColor = active and Color3.fromRGB(0, 122, 204) or Color3.fromRGB(50, 50, 50)
	local targetTransparency = active and 0.3 or 0.7
	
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

-- Save current interface config to memory
function ConfigPanel_Switch:SaveCurrentInterfaceToMemory()
	local interface = self.currentInterface
	if not self.portConfigs[interface] then
		self.portConfigs[interface] = {}
	end
	
	-- Save from UI (not needed here as we update on button click)
	-- But keep for consistency
end

-- Load interface config
function ConfigPanel_Switch:LoadInterfaceConfig()
	local interface = self.currentInterface
	local config = self.portConfigs[interface] or {
		mode = "access",
		status = "up",
		vlanID = 1,
	}
	
	-- Update mode buttons
	self:HighlightModeButton(self.ui.accessBtn, config.mode == "access")
	self:HighlightModeButton(self.ui.trunkBtn, config.mode == "trunk")
	
	-- Update status buttons
	self:HighlightStatusButton(self.ui.upBtn, config.status == "up")
	self:HighlightStatusButton(self.ui.shutdownBtn, config.status == "shutdown")
	
	-- Update VLAN display
	if self.ui.vlanIDDisplay then
		local vlanName = self.vlans[config.vlanID] or "Unknown"
		self.ui.vlanIDDisplay.Text = string.format("VLAN %d (%s)", config.vlanID, vlanName)
	end
	
	print("[ConfigPanel_Switch] Loaded config for", interface)
end

-- Set mode (access or trunk)
function ConfigPanel_Switch:SetMode(mode: string)
	local interface = self.currentInterface
	if not self.portConfigs[interface] then
		self.portConfigs[interface] = {}
	end
	
	self.portConfigs[interface].mode = mode
	
	-- Update UI
	self:HighlightModeButton(self.ui.accessBtn, mode == "access")
	self:HighlightModeButton(self.ui.trunkBtn, mode == "trunk")
	
	print("[ConfigPanel_Switch] Mode set to:", mode, "for", interface)
end

-- Highlight mode button
function ConfigPanel_Switch:HighlightModeButton(button, active: boolean)
	if not button then return end
	
	local uiStroke = button:FindFirstChildOfClass("UIStroke")
	if not uiStroke then return end
	
	local strokeColor = active and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(100, 100, 100)
	local strokeThickness = active and 2 or 1
	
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

-- Set status (up or shutdown)
function ConfigPanel_Switch:SetStatus(status: string)
	local interface = self.currentInterface
	if not self.portConfigs[interface] then
		self.portConfigs[interface] = {}
	end
	
	self.portConfigs[interface].status = status
	
	-- Update UI
	self:HighlightStatusButton(self.ui.upBtn, status == "up")
	self:HighlightStatusButton(self.ui.shutdownBtn, status == "shutdown")
	
	print("[ConfigPanel_Switch] Status set to:", status, "for", interface)
end

-- Highlight status button
function ConfigPanel_Switch:HighlightStatusButton(button, active: boolean)
	if not button then return end
	
	local uiStroke = button:FindFirstChildOfClass("UIStroke")
	if not uiStroke then return end
	
	local strokeColor = active and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(100, 100, 100)
	local strokeThickness = active and 2 or 1
	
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

-- Toggle VLAN dropdown
function ConfigPanel_Switch:ToggleVLANDropdown()
	if self.dropdownVisible then
		self:HideVLANDropdown()
	else
		self:ShowVLANDropdown()
	end
end

-- Show VLAN dropdown
function ConfigPanel_Switch:ShowVLANDropdown()
	-- Create dropdown frame if not exists
	if not self.ui.dropdownFrame then
		local dropdown = Instance.new("Frame")
		dropdown.Name = "VLANDropdownFrame"
		dropdown.Size = UDim2.new(0, 200, 0, 150) -- Max 5 items * 30px
		dropdown.Position = UDim2.new(0, self.ui.vlanIDDisplay.AbsolutePosition.X, 0, self.ui.vlanIDDisplay.AbsolutePosition.Y + self.ui.vlanIDDisplay.AbsoluteSize.Y + 5)
		dropdown.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
		dropdown.BorderSizePixel = 1
		dropdown.BorderColor3 = Color3.fromRGB(100, 100, 100)
		dropdown.ZIndex = 10
		dropdown.Parent = self.panel
		
		-- ScrollingFrame for VLAN list
		local scrollFrame = Instance.new("ScrollingFrame")
		scrollFrame.Name = "VLANList"
		scrollFrame.Size = UDim2.new(1, 0, 1, 0)
		scrollFrame.BackgroundTransparency = 1
		scrollFrame.ScrollBarThickness = 6
		scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0) -- Will be calculated
		scrollFrame.Parent = dropdown
		
		self.ui.dropdownFrame = dropdown
	end
	
	-- Clear existing items
	local scrollFrame = self.ui.dropdownFrame:FindFirstChild("VLANList")
	if scrollFrame then
		scrollFrame:ClearAllChildren()
		
		-- Add VLAN buttons
		local yOffset = 0
		for vlanID, vlanName in pairs(self.vlans) do
			local vlanBtn = Instance.new("TextButton")
			vlanBtn.Name = "VLAN_" .. vlanID
			vlanBtn.Size = UDim2.new(1, -10, 0, 28)
			vlanBtn.Position = UDim2.new(0, 5, 0, yOffset)
			vlanBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
			vlanBtn.BorderSizePixel = 0
			vlanBtn.Font = Enum.Font.SourceSans
			vlanBtn.TextSize = 14
			vlanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			vlanBtn.Text = string.format("VLAN %d - %s", vlanID, vlanName)
			vlanBtn.TextXAlignment = Enum.TextXAlignment.Left
			vlanBtn.Parent = scrollFrame
			
			-- Click callback
			vlanBtn.MouseButton1Click:Connect(function()
				self:SelectVLAN(vlanID)
			end)
			
			yOffset = yOffset + 30
		end
		
		-- Update canvas size
		scrollFrame.CanvasSize = UDim2.new(0, 0, 0, yOffset)
	end
	
	self.ui.dropdownFrame.Visible = true
	self.dropdownVisible = true
	
	print("[ConfigPanel_Switch] VLAN dropdown shown")
end

-- Hide VLAN dropdown
function ConfigPanel_Switch:HideVLANDropdown()
	if self.ui.dropdownFrame then
		self.ui.dropdownFrame.Visible = false
	end
	self.dropdownVisible = false
	
	print("[ConfigPanel_Switch] VLAN dropdown hidden")
end

-- Select VLAN from dropdown
function ConfigPanel_Switch:SelectVLAN(vlanID: number)
	local interface = self.currentInterface
	if not self.portConfigs[interface] then
		self.portConfigs[interface] = {}
	end
	
	self.portConfigs[interface].vlanID = vlanID
	
	-- Update display
	if self.ui.vlanIDDisplay then
		local vlanName = self.vlans[vlanID] or "Unknown"
		self.ui.vlanIDDisplay.Text = string.format("VLAN %d (%s)", vlanID, vlanName)
	end
	
	-- Hide dropdown
	self:HideVLANDropdown()
	
	print("[ConfigPanel_Switch] VLAN selected:", vlanID, "for", interface)
end

-- Add new VLAN
function ConfigPanel_Switch:AddVLAN()
	if not self.ui.addVlanIDInput or not self.ui.addVlanNameInput then
		return
	end
	
	local vlanIDText = self.ui.addVlanIDInput.Text
	local vlanName = self.ui.addVlanNameInput.Text
	
	-- Validate VLAN ID
	local vlanID = tonumber(vlanIDText)
	if not vlanID or vlanID < 1 or vlanID > 4094 then
		warn("[ConfigPanel_Switch] Invalid VLAN ID:", vlanIDText)
		return
	end
	
	if vlanName == "" then
		warn("[ConfigPanel_Switch] VLAN name cannot be empty")
		return
	end
	
	-- Check if VLAN already exists
	if self.vlans[vlanID] then
		warn("[ConfigPanel_Switch] VLAN", vlanID, "already exists")
		return
	end
	
	-- Add VLAN
	self.vlans[vlanID] = vlanName
	
	-- Clear inputs
	self.ui.addVlanIDInput.Text = ""
	self.ui.addVlanNameInput.Text = ""
	
	print("[ConfigPanel_Switch] VLAN added:", vlanID, vlanName)
	
	-- Update status table
	self:UpdatePortStatusTable()
end

-- Save port config to server
function ConfigPanel_Switch:SavePortConfig()
	local interface = self.currentInterface
	local config = self.portConfigs[interface]
	
	if not config then
		warn("[ConfigPanel_Switch] No config to save for", interface)
		return
	end
	
	-- Update local config
	self.deviceConfig.PortConfigs = self.portConfigs
	self.deviceConfig.VLANs = self.vlans
	
	-- Send to server
	Remotes.UpdateDeviceConfig:FireServer(self.deviceID, {
		PortConfigs = self.portConfigs,
		VLANs = self.vlans,
	})
	
	-- Update status table
	self:UpdatePortStatusTable()
	
	print("[ConfigPanel_Switch] Port config saved:", interface, config.mode, config.status, "VLAN", config.vlanID)
end

-- Update port status table (StatusLink)
function ConfigPanel_Switch:UpdatePortStatusTable()
	if not self.ui.statusLink then return end
	
	-- Clear existing rows (except template)
	for _, child in ipairs(self.ui.statusLink:GetChildren()) do
		if child.Name:match("MacAddress%d+") and child.Name ~= "MacAddress1" then
			child:Destroy()
		end
		if child.Name:match("Port%d+") and child.Name ~= "Port1" then
			child:Destroy()
		end
		if child.Name:match("Type%d+") and child.Name ~= "Type1" then
			child:Destroy()
		end
		if child.Name:match("Vlan%d+") and child.Name ~= "Vlan1" then
			child:Destroy()
		end
	end
	
	-- Get template position (from MacAddress1/Port1/Type1/Vlan1)
	-- Template uses PURE Scale-based positioning
	-- Example: Vlan1 = {0.019, 0}, {0.032, 0}
	--          Vlan2 = {0.019, 0}, {0.055, 0}
	--          Delta = 0.023 scale (2.3% of parent height per row)
	local templateYScale = 0
	local templateYOffset = 0
	if self.ui.macTemplate then
		templateYScale = self.ui.macTemplate.Position.Y.Scale
		templateYOffset = self.ui.macTemplate.Position.Y.Offset
	end
	
	-- Row spacing in Scale (vertical spacing between rows)
	-- Increased from 0.023 to 0.045 for better readability (4.5% of parent height per row)
	-- This gives more breathing room between Vlan1, Vlan2, Vlan3, etc.
	local rowScaleSpacing = 0.045
	
	-- Get all ports (Fast0-Fast14)
	local rowIndex = 1
	
	for i = 0, 14 do
		local portName = "Fast" .. i
		local portConfig = self.portConfigs[portName]
		
		if portConfig then
			-- Get MAC address if learned
			local macAddr = self.macAddressTable[portName] or "N/A"
			
			-- Get VLAN name
			local vlanName = self.vlans[portConfig.vlanID] or "Unknown"
			
			-- Calculate Y position for this row
			-- Use Scale-based positioning (increment Scale, keep Offset at 0)
			local yPositionScale = templateYScale + ((rowIndex - 1) * rowScaleSpacing)
			local yPositionOffset = templateYOffset -- Keep template offset (usually 0)
			
			-- Create or update row
			if rowIndex == 1 then
				-- Use template row (row 1)
				if self.ui.macTemplate then
					self.ui.macTemplate.Text = macAddr
					self.ui.macTemplate.Visible = true
				end
				if self.ui.portTemplate then
					self.ui.portTemplate.Text = portName
					self.ui.portTemplate.Visible = true
				end
				if self.ui.typeTemplate then
					self.ui.typeTemplate.Text = portConfig.mode
					self.ui.typeTemplate.Visible = true
				end
				if self.ui.vlanTemplate then
					self.ui.vlanTemplate.Text = string.format("%d (%s)", portConfig.vlanID, vlanName)
					self.ui.vlanTemplate.Visible = true
				end
			else
				-- Clone template for additional rows (row 2+)
				-- MacAddress column
				if self.ui.macTemplate then
					local macLabel = self.ui.macTemplate:Clone()
					macLabel.Name = "MacAddress" .. rowIndex
					macLabel.Text = macAddr
					-- Keep X and Scale from template, increment Y Offset only
					macLabel.Position = UDim2.new(
						self.ui.macTemplate.Position.X.Scale,
						self.ui.macTemplate.Position.X.Offset,
						yPositionScale,
						yPositionOffset
					)
					macLabel.Visible = true
					macLabel.Parent = self.ui.statusLink
				end
				
				-- Port column
				if self.ui.portTemplate then
					local portLabel = self.ui.portTemplate:Clone()
					portLabel.Name = "Port" .. rowIndex
					portLabel.Text = portName
					portLabel.Position = UDim2.new(
						self.ui.portTemplate.Position.X.Scale,
						self.ui.portTemplate.Position.X.Offset,
						yPositionScale,
						yPositionOffset
					)
					portLabel.Visible = true
					portLabel.Parent = self.ui.statusLink
				end
				
				-- Type column
				if self.ui.typeTemplate then
					local typeLabel = self.ui.typeTemplate:Clone()
					typeLabel.Name = "Type" .. rowIndex
					typeLabel.Text = portConfig.mode
					typeLabel.Position = UDim2.new(
						self.ui.typeTemplate.Position.X.Scale,
						self.ui.typeTemplate.Position.X.Offset,
						yPositionScale,
						yPositionOffset
					)
					typeLabel.Visible = true
					typeLabel.Parent = self.ui.statusLink
				end
				
				-- VLAN column
				if self.ui.vlanTemplate then
					local vlanLabel = self.ui.vlanTemplate:Clone()
					vlanLabel.Name = "Vlan" .. rowIndex
					vlanLabel.Text = string.format("%d (%s)", portConfig.vlanID, vlanName)
					vlanLabel.Position = UDim2.new(
						self.ui.vlanTemplate.Position.X.Scale,
						self.ui.vlanTemplate.Position.X.Offset,
						yPositionScale,
						yPositionOffset
					)
					vlanLabel.Visible = true
					vlanLabel.Parent = self.ui.statusLink
				end
			end
			
			rowIndex = rowIndex + 1
		end
	end
	
	-- Update canvas size (use Scale for height calculation)
	-- Final Y Scale = template + (rows * spacing)
	local finalYScale = templateYScale + (rowIndex * rowScaleSpacing)
	-- Convert to approximate pixel height (assume parent ~600px)
	local finalYOffset = finalYScale * 600 + 10
	self.ui.statusLink.CanvasSize = UDim2.new(0, 0, 0, finalYOffset)
	
	print("[ConfigPanel_Switch] Port status table updated -", rowIndex, "rows")
end

-- Execute CLI command
function ConfigPanel_Switch:ExecuteCLICommand()
	if not self.cliOutputLabel then return end
	
	local cliInput = self.ui.configCLI:FindFirstChild("InputBox")
	if not cliInput then return end
	
	local command = cliInput.Text:match("^%s*(.-)%s*$") -- trim
	if command == "" then return end
	
	-- Get prompt
	local hostname = self.deviceConfig.Hostname or "Switch"
	local prompt = hostname .. ">"
	
	-- Append command to output
	local currentOutput = self.cliOutputLabel.Text
	local newOutput = currentOutput .. "\n" .. prompt .. " " .. command
	
	-- Process command
	local result = self:ProcessSwitchCommand(command)
	newOutput = newOutput .. "\n" .. result
	
	-- Add new prompt
	newOutput = newOutput .. "\n\n" .. prompt .. " "
	
	-- Update output
	self.cliOutputLabel.Text = newOutput
	
	-- Auto-resize and scroll
	self:AutoResizeCLI()
	
	-- Clear input
	cliInput.Text = ""
	
	print("[ConfigPanel_Switch] CLI command executed:", command)
end

-- Process switch CLI commands
function ConfigPanel_Switch:ProcessSwitchCommand(command: string): string
	command = command:lower():match("^%s*(.-)%s*$")
	
	-- Show VLAN
	if command == "show vlan" or command == "show vlan brief" then
		local output = "VLAN Name                             Status    Ports\n"
		output = output .. "---- -------------------------------- --------- -------------------------------\n"
		
		for vlanID, vlanName in pairs(self.vlans) do
			local ports = {}
			for portName, config in pairs(self.portConfigs) do
				if config.vlanID == vlanID and config.mode == "access" then
					table.insert(ports, portName)
				end
			end
			
			local portsStr = table.concat(ports, ", ")
			output = output .. string.format("%-4d %-32s active    %s\n", vlanID, vlanName, portsStr)
		end
		
		return output
	
	-- Show interfaces status
	elseif command == "show interfaces status" or command == "show int status" then
		local output = "Port      Name               Status       Vlan       Type\n"
		output = output .. "--------- ------------------ ------------ ---------- ----------\n"
		
		for i = 0, 14 do
			local portName = "Fast" .. i
			local config = self.portConfigs[portName]
			if config then
				local status = config.status == "up" and "connected" or "disabled"
				output = output .. string.format("%-9s %-18s %-12s %-10d %s\n", 
					portName, "", status, config.vlanID, config.mode)
			end
		end
		
		return output
	
	-- Show MAC address table
	elseif command == "show mac-address-table" or command == "show mac address-table" then
		local output = "          Mac Address Table\n"
		output = output .. "-------------------------------------------\n\n"
		output = output .. "Vlan    Mac Address       Type        Ports\n"
		output = output .. "----    -----------       --------    -----\n"
		
		for portName, macAddr in pairs(self.macAddressTable) do
			local config = self.portConfigs[portName]
			if config then
				output = output .. string.format("%-7d %-17s DYNAMIC     %s\n", 
					config.vlanID, macAddr, portName)
			end
		end
		
		return output
	
	-- Show running config
	elseif command == "show running-config" or command == "show run" then
		local output = "Building configuration...\n\nCurrent configuration:\n!\n"
		output = output .. "hostname " .. (self.deviceConfig.Hostname or "Switch") .. "\n!\n"
		
		-- VLANs
		for vlanID, vlanName in pairs(self.vlans) do
			if vlanID ~= 1 then -- Skip default VLAN
				output = output .. string.format("vlan %d\n name %s\n!\n", vlanID, vlanName)
			end
		end
		
		-- Interfaces
		for i = 0, 14 do
			local portName = "Fast" .. i
			local config = self.portConfigs[portName]
			if config then
				output = output .. string.format("interface FastEthernet0/%d\n", i)
				output = output .. " switchport mode " .. config.mode .. "\n"
				if config.mode == "access" then
					output = output .. " switchport access vlan " .. config.vlanID .. "\n"
				end
				if config.status == "shutdown" then
					output = output .. " shutdown\n"
				end
				output = output .. "!\n"
			end
		end
		
		output = output .. "end"
		return output
	
	-- Help
	elseif command == "?" or command == "help" then
		return [[
Available commands:
  show vlan               - Display VLAN information
  show interfaces status  - Display interface status
  show mac-address-table  - Display MAC address table
  show running-config     - Display running configuration
  ?                       - Show this help
  
Note: This is a simplified Cisco IOS CLI.
Use Config tab for full configuration.]]
	
	else
		return "% Invalid input detected at '^' marker.\nType '?' for help."
	end
end

-- Auto-resize CLI output
function ConfigPanel_Switch:AutoResizeCLI()
	if not self.cliOutputLabel or not self.ui.configCLI then return end
	
	local cliOutput = self.ui.configCLI:FindFirstChild("OutputFrame")
	if not cliOutput then return end
	
	local textSize = game:GetService("TextService"):GetTextSize(
		self.cliOutputLabel.Text,
		self.cliOutputLabel.TextSize,
		self.cliOutputLabel.Font,
		Vector2.new(self.cliOutputLabel.AbsoluteSize.X, math.huge)
	)
	
	self.cliOutputLabel.Size = UDim2.new(1, -10, 0, textSize.Y + 20)
	cliOutput.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
	cliOutput.CanvasPosition = Vector2.new(0, textSize.Y)
end

-- Sync device name
function ConfigPanel_Switch:SyncDeviceName()
	if self.ui.deviceNameInput then
		local newName = self.ui.deviceNameInput.Text
		self.deviceConfig.Hostname = newName
		print("[ConfigPanel_Switch] Hostname changed to:", newName)
	end
end

-- Show panel
function ConfigPanel_Switch:Show()
	if self.panel then
		self.panel.Visible = true
	end
end

-- Close panel
function ConfigPanel_Switch:Close()
	-- Save CLI history
	if self.cliOutputLabel and self.deviceID then
		CLIHistoryStorage[self.deviceID] = self.cliOutputLabel.Text
		print("[ConfigPanel_Switch] CLI history saved")
	end
	
	-- Hide dropdown if visible
	self:HideVLANDropdown()
	
	if self.panel then
		self.panel.Visible = false
	end
	print("[ConfigPanel_Switch] Panel closed")
end

-- Destroy
function ConfigPanel_Switch:Destroy()
	self:Close()
	
	if self.ui.dropdownFrame then
		self.ui.dropdownFrame:Destroy()
	end
	
	self.panel = nil
	self.deviceID = nil
	self.deviceConfig = nil
end

return ConfigPanel_Switch
