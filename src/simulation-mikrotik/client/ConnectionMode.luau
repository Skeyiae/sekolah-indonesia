-- ConnectionMode.luau
-- Handle cable connection workflow (click cable → click device 1 → click device 2)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)
local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

local ConnectionMode = {}
ConnectionMode.isActive = false
ConnectionMode.currentCableType = nil
ConnectionMode.state = "idle" -- "idle", "selecting_first", "selecting_second"
ConnectionMode.firstDeviceID = nil
ConnectionMode.firstPortNumber = nil
ConnectionMode.hintLabel = nil
ConnectionMode.portSelectionUI = nil
ConnectionMode.highlightPart = nil -- Visual highlight for device hover
ConnectionMode.deviceRaycast = nil -- Reference to DeviceRaycast module

-- Port count configuration per device type
local PORT_CONFIG = {
	PC = 1,
	Switch = 8,
	Router = 4,
	Firewall = 2,
	AccessPoint = 1,
	Server = 2,
}

-- Helper: Get port count for a device type
local function GetPortCount(deviceType: string): number
	return PORT_CONFIG[deviceType] or 0
end

-- Helper: Create hint label UI
local function CreateHintLabel(): TextLabel
	local screenGui = Players.LocalPlayer.PlayerGui:FindFirstChild("ConnectionHintGui")
	if not screenGui then
		screenGui = Instance.new("ScreenGui")
		screenGui.Name = "ConnectionHintGui"
		screenGui.ResetOnSpawn = false
		screenGui.Parent = Players.LocalPlayer.PlayerGui
	end
	
	local label = Instance.new("TextLabel")
	label.Name = "HintLabel"
	label.Size = UDim2.new(0, 400, 0, 50)
	label.Position = UDim2.new(0.5, -200, 0.1, 0)
	label.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	label.BackgroundTransparency = 0.3
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextSize = 20
	label.Font = Enum.Font.GothamBold
	label.Text = "Select first device"
	label.Parent = screenGui
	
	return label
end

-- Helper: Create device hover highlight
local function CreateHighlight(): Part
	local highlight = Instance.new("Part")
	highlight.Name = "DeviceHighlight"
	highlight.Anchored = true
	highlight.CanCollide = false
	highlight.Transparency = 0.7
	highlight.Color = Color3.fromRGB(0, 255, 0)
	highlight.Material = Enum.Material.Neon
	highlight.Parent = workspace
	
	return highlight
end

-- Helper: Update highlight position to match device
local function UpdateHighlight(deviceModel: BasePart)
	if not ConnectionMode.highlightPart then
		ConnectionMode.highlightPart = CreateHighlight()
	end
	
	ConnectionMode.highlightPart.Size = deviceModel.Size + Vector3.new(0.5, 0.5, 0.5)
	ConnectionMode.highlightPart.CFrame = deviceModel.CFrame
	ConnectionMode.highlightPart.Visible = true
end

-- Helper: Hide highlight
local function HideHighlight()
	if ConnectionMode.highlightPart then
		ConnectionMode.highlightPart.Visible = false
	end
end

-- Helper: Update hint text
local function UpdateHint(text: string)
	if ConnectionMode.hintLabel then
		ConnectionMode.hintLabel.Text = text
	end
end

-- Helper: Create port selection UI
local function CreatePortSelectionUI(deviceID: string, deviceType: string, deviceModel: BasePart): ScreenGui?
	local portCount = GetPortCount(deviceType)
	
	if portCount <= 0 then
		warn("[ConnectionMode] Device type has no ports:", deviceType)
		return nil
	end
	
	-- Create ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PortSelectionGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = Players.LocalPlayer.PlayerGui
	
	-- Create background frame
	local frame = Instance.new("Frame")
	frame.Name = "PortSelectionFrame"
	frame.Size = UDim2.new(0, 300, 0, 60 + (portCount * 40))
	frame.Position = UDim2.new(0.5, -150, 0.5, -100)
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	frame.BorderSizePixel = 0
	frame.Parent = screenGui
	
	-- Title
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0, 40)
	title.Position = UDim2.new(0, 0, 0, 0)
	title.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	title.BorderSizePixel = 0
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 18
	title.Font = Enum.Font.GothamBold
	title.Text = "Select Port - " .. deviceType
	title.Parent = frame
	
	-- Port buttons
	for port = 1, portCount do
		local button = Instance.new("TextButton")
		button.Name = "PortButton_" .. port
		button.Size = UDim2.new(0.9, 0, 0, 35)
		button.Position = UDim2.new(0.05, 0, 0, 45 + ((port - 1) * 40))
		button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
		button.TextSize = 16
		button.Font = Enum.Font.Gotham
		button.Text = "Port " .. port
		button.Parent = frame
		
		-- TODO: Check if port is in use and gray it out
		-- This would require querying the server for port availability
		
		-- PC/Desktop click handler
		button.MouseButton1Click:Connect(function()
			ConnectionMode:OnPortSelected(deviceID, port, deviceType, deviceModel)
		end)
		
		-- Mobile/Touch support
		button.Activated:Connect(function()
			ConnectionMode:OnPortSelected(deviceID, port, deviceType, deviceModel)
		end)
	end
	
	-- Cancel button
	local cancelButton = Instance.new("TextButton")
	cancelButton.Name = "CancelButton"
	cancelButton.Size = UDim2.new(0.9, 0, 0, 35)
	cancelButton.Position = UDim2.new(0.05, 0, 0, 45 + (portCount * 40))
	cancelButton.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
	cancelButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	cancelButton.TextSize = 16
	cancelButton.Font = Enum.Font.GothamBold
	cancelButton.Text = "Cancel"
	cancelButton.Parent = frame
	
	-- PC/Desktop click handler
	cancelButton.MouseButton1Click:Connect(function()
		ConnectionMode:CancelConnectionMode()
	end)
	
	-- Mobile/Touch support
	cancelButton.Activated:Connect(function()
		ConnectionMode:CancelConnectionMode()
	end)
	
	return screenGui
end

-- Show port selection UI for a device
function ConnectionMode:ShowPortSelection(deviceID: string, deviceType: string, deviceModel: BasePart)
	-- Remove existing port selection UI
	if self.portSelectionUI then
		self.portSelectionUI:Destroy()
		self.portSelectionUI = nil
	end
	
	-- Create new port selection UI
	self.portSelectionUI = CreatePortSelectionUI(deviceID, deviceType, deviceModel)
	
	print("[ConnectionMode] Showing port selection for device:", deviceID, "Type:", deviceType)
end

-- Handle port selection
function ConnectionMode:OnPortSelected(deviceID: string, portNumber: number, deviceType: string, deviceModel: BasePart)
	print("[ConnectionMode] Port selected:", portNumber, "for device:", deviceID)
	
	-- Close port selection UI
	if self.portSelectionUI then
		self.portSelectionUI:Destroy()
		self.portSelectionUI = nil
	end
	
	if self.state == "selecting_first" then
		-- Store first device and port
		self.firstDeviceID = deviceID
		self.firstPortNumber = portNumber
		
		-- Move to selecting second device
		self.state = "selecting_second"
		UpdateHint("Select second device")
		
		print("[ConnectionMode] First device selected:", deviceID, "Port:", portNumber)
	elseif self.state == "selecting_second" then
		-- Complete connection
		local secondDeviceID = deviceID
		local secondPortNumber = portNumber
		
		print("[ConnectionMode] Second device selected:", secondDeviceID, "Port:", secondPortNumber)
		print(
			"[ConnectionMode] Creating connection:",
			self.firstDeviceID,
			"port",
			self.firstPortNumber,
			"<->",
			secondDeviceID,
			"port",
			secondPortNumber,
			"Cable:",
			self.currentCableType
		)
		
		-- Send CreateConnection to server
		Remotes.CreateConnection:FireServer(
			self.firstDeviceID,
			self.firstPortNumber,
			secondDeviceID,
			secondPortNumber,
			self.currentCableType
		)
		
		-- Reset to selecting first device (keep cable mode active - persistent!)
		self.state = "selecting_first"
		self.firstDeviceID = nil
		self.firstPortNumber = nil
		UpdateHint("Connection created! Select first device for next cable")
		
		print("[ConnectionMode] Connection created - staying in cable mode for next connection")
	end
end

-- Handle device selection (called when device is clicked)
function ConnectionMode:SelectDevice(deviceID: string, deviceType: string, deviceModel: BasePart)
	if not self.isActive then
		return
	end
	
	print("[ConnectionMode] Device clicked:", deviceID, "Type:", deviceType, "State:", self.state)
	
	-- Show port selection UI
	if self.state == "selecting_first" or self.state == "selecting_second" then
		self:ShowPortSelection(deviceID, deviceType, deviceModel)
	end
end

-- Start connection mode with a specific cable type
function ConnectionMode:StartConnectionMode(cableType: string)
	if self.isActive then
		self:CancelConnectionMode()
	end
	
	self.isActive = true
	self.currentCableType = cableType
	self.state = "selecting_first"
	self.firstDeviceID = nil
	self.firstPortNumber = nil
	
	-- Create hint label
	self.hintLabel = CreateHintLabel()
	UpdateHint("Select first device")
	
	print("[ConnectionMode] Started connection mode with cable type:", cableType)
end

-- Cancel connection mode
function ConnectionMode:CancelConnectionMode()
	if not self.isActive then
		return
	end
	
	self.isActive = false
	self.currentCableType = nil
	self.state = "idle"
	self.firstDeviceID = nil
	self.firstPortNumber = nil
	
	-- Clean up hint label
	if self.hintLabel then
		self.hintLabel.Parent:Destroy()
		self.hintLabel = nil
	end
	
	-- Clean up port selection UI
	if self.portSelectionUI then
		self.portSelectionUI:Destroy()
		self.portSelectionUI = nil
	end
	
	-- Clean up highlight
	HideHighlight()
	
	print("[ConnectionMode] Connection mode cancelled")
end

-- Handle mouse hover over devices
function ConnectionMode:OnDeviceHover(deviceModel: BasePart?)
	if not self.isActive then
		return
	end
	
	if deviceModel then
		UpdateHighlight(deviceModel)
	else
		HideHighlight()
	end
end

-- Setup input handlers
function ConnectionMode:SetupInputHandlers()
	-- ESC to cancel connection mode
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		
		if input.KeyCode == Enum.KeyCode.Escape then
			if self.isActive then
				print("[ConnectionMode] ESC pressed, cancelling connection mode")
				self:CancelConnectionMode()
			end
		end
	end)
	
	print("[ConnectionMode] Input handlers setup complete")
end

-- Initialize
function ConnectionMode:Init(deviceRaycastModule)
	self.deviceRaycast = deviceRaycastModule
	self:SetupInputHandlers()
	print("[ConnectionMode] Initialized")
end

return ConnectionMode
