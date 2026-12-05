-- PingUI.luau
-- Client-side ping test UI system

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.NetworkRemotes)

local PingUI = {}
PingUI.isActive = false
PingUI.selectedSource = nil
PingUI.selectedDest = nil
PingUI.pingButton = nil
PingUI.resultPanel = nil
PingUI.hintLabel = nil

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Create ping mode button
function PingUI:ShowPingButton()
	if self.pingButton then
		return -- Already exists
	end
	
	-- Create ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PingUI"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui
	
	-- Create ping button (top-right corner)
	local button = Instance.new("TextButton")
	button.Name = "PingButton"
	button.Size = UDim2.new(0, 120, 0, 40)
	button.Position = UDim2.new(1, -130, 0, 10)
	button.BackgroundColor3 = Color3.fromRGB(0, 122, 204) -- Blue
	button.Text = "🔍 Ping Test"
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 16
	button.Font = Enum.Font.GothamBold
	button.BorderSizePixel = 2
	button.BorderColor3 = Color3.fromRGB(255, 255, 255)
	button.Parent = screenGui
	
	-- Rounded corners
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	
	-- Click handler
	button.MouseButton1Click:Connect(function()
		if self.isActive then
			self:CancelPingMode()
		else
			self:StartPingMode()
		end
	end)
	
	-- Hover effect
	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
	end)
	
	button.MouseLeave:Connect(function()
		if self.isActive then
			button.BackgroundColor3 = Color3.fromRGB(204, 0, 0) -- Red when active
		else
			button.BackgroundColor3 = Color3.fromRGB(0, 122, 204) -- Blue when inactive
		end
	end)
	
	self.pingButton = button
	
	-- Create hint label (initially hidden)
	local hint = Instance.new("TextLabel")
	hint.Name = "HintLabel"
	hint.Size = UDim2.new(0, 300, 0, 40)
	hint.Position = UDim2.new(0.5, -150, 0, 60)
	hint.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	hint.BackgroundTransparency = 0.3
	hint.Text = ""
	hint.TextColor3 = Color3.fromRGB(255, 255, 255)
	hint.TextSize = 18
	hint.Font = Enum.Font.GothamBold
	hint.Visible = false
	hint.Parent = screenGui
	
	local hintCorner = Instance.new("UICorner")
	hintCorner.CornerRadius = UDim.new(0, 8)
	hintCorner.Parent = hint
	
	self.hintLabel = hint
end

-- Start ping mode
function PingUI:StartPingMode()
	self.isActive = true
	self.selectedSource = nil
	self.selectedDest = nil
	
	-- Update button appearance
	if self.pingButton then
		self.pingButton.Text = "✖ Cancel Ping"
		self.pingButton.BackgroundColor3 = Color3.fromRGB(204, 0, 0) -- Red
	end
	
	-- Show hint
	if self.hintLabel then
		self.hintLabel.Text = "Select source device"
		self.hintLabel.Visible = true
	end
	
	-- Change mouse icon to crosshair
	UserInputService.MouseIcon = "rbxasset://SystemCursors/Cross"
	
	print("[PingUI] Ping mode activated")
end

-- Cancel ping mode
function PingUI:CancelPingMode()
	self.isActive = false
	self.selectedSource = nil
	self.selectedDest = nil
	
	-- Update button appearance
	if self.pingButton then
		self.pingButton.Text = "🔍 Ping Test"
		self.pingButton.BackgroundColor3 = Color3.fromRGB(0, 122, 204) -- Blue
	end
	
	-- Hide hint
	if self.hintLabel then
		self.hintLabel.Visible = false
	end
	
	-- Reset mouse icon
	UserInputService.MouseIcon = ""
	
	print("[PingUI] Ping mode cancelled")
end

-- Select device (called by DeviceRaycast when device is clicked)
function PingUI:SelectDevice(deviceID: string)
	if not self.isActive then
		return
	end
	
	if not self.selectedSource then
		-- First device selected (source)
		self.selectedSource = deviceID
		
		-- Update hint
		if self.hintLabel then
			self.hintLabel.Text = "Select destination device"
		end
		
		print("[PingUI] Source device selected:", deviceID)
	else
		-- Second device selected (destination)
		self.selectedDest = deviceID
		
		-- Update hint
		if self.hintLabel then
			self.hintLabel.Text = "Sending ping..."
		end
		
		print("[PingUI] Destination device selected:", deviceID)
		
		-- Send ping request to server
		Remotes.RequestPing:FireServer(self.selectedSource, self.selectedDest)
		
		-- Reset for next ping
		task.wait(0.5)
		self.selectedSource = nil
		self.selectedDest = nil
		
		if self.hintLabel then
			self.hintLabel.Text = "Select source device"
		end
	end
end

-- Show ping result panel
function PingUI:ShowResult(pingResult: table)
	-- Hide hint
	if self.hintLabel then
		self.hintLabel.Visible = false
	end
	
	-- Close existing panel if any
	if self.resultPanel then
		self.resultPanel:Destroy()
	end
	
	-- Create result panel
	local screenGui = playerGui:FindFirstChild("PingUI")
	if not screenGui then
		screenGui = Instance.new("ScreenGui")
		screenGui.Name = "PingUI"
		screenGui.ResetOnSpawn = false
		screenGui.Parent = playerGui
	end
	
	-- Modal background (semi-transparent overlay)
	local overlay = Instance.new("Frame")
	overlay.Name = "ResultPanel"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.Position = UDim2.new(0, 0, 0, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.Parent = screenGui
	
	-- Result panel (centered)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.new(0, 450, 0, 400)
	panel.Position = UDim2.new(0.5, -225, 0.5, -200)
	panel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	panel.BorderSizePixel = 2
	panel.BorderColor3 = Color3.fromRGB(255, 255, 255)
	panel.Parent = overlay
	
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = panel
	
	-- Title
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -20, 0, 40)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = "🔍 Ping Test Result"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 22
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel
	
	-- Status icon and text
	local statusIcon = pingResult.Success and "✓" or "✗"
	local statusColor = pingResult.Success and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
	local statusText = pingResult.Success and "Success" or "Failed"
	
	local status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, -20, 0, 30)
	status.Position = UDim2.new(0, 10, 0, 60)
	status.BackgroundTransparency = 1
	status.Text = statusIcon .. " Status: " .. statusText
	status.TextColor3 = statusColor
	status.TextSize = 18
	status.Font = Enum.Font.GothamBold
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Parent = panel
	
	-- Details
	local yOffset = 100
	local function addDetail(label: string, value: string, color: Color3?)
		local detail = Instance.new("TextLabel")
		detail.Size = UDim2.new(1, -20, 0, 25)
		detail.Position = UDim2.new(0, 10, 0, yOffset)
		detail.BackgroundTransparency = 1
		detail.Text = label .. ": " .. value
		detail.TextColor3 = color or Color3.fromRGB(200, 200, 200)
		detail.TextSize = 16
		detail.Font = Enum.Font.Gotham
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.Parent = panel
		yOffset = yOffset + 25
	end
	
	addDetail("Source", pingResult.SourceIP or "Unknown")
	addDetail("Destination", pingResult.DestIP or "Unknown")
	
	if pingResult.Success then
		addDetail("Latency", string.format("%.1f ms", pingResult.Latency))
		addDetail("TTL", tostring(pingResult.TTL))
		addDetail("Packets", string.format("Sent = 4, Received = 4, Lost = 0 (0%% loss)"))
		
		-- Path visualization
		if pingResult.PathNames and #pingResult.PathNames > 0 then
			local pathText = table.concat(pingResult.PathNames, " → ")
			addDetail("Path", pathText)
		end
	else
		addDetail("Packets", string.format("Sent = 4, Received = 0, Lost = 4 (100%% loss)"))
		
		-- Error message
		if pingResult.ErrorMessage then
			addDetail("Error", pingResult.ErrorMessage, Color3.fromRGB(255, 100, 100))
		end
		
		-- Show partial path if available
		if pingResult.PathNames and #pingResult.PathNames > 0 then
			local pathText = table.concat(pingResult.PathNames, " → ")
			addDetail("Attempted Path", pathText)
		end
	end
	
	-- Close button
	local closeButton = Instance.new("TextButton")
	closeButton.Size = UDim2.new(0, 100, 0, 35)
	closeButton.Position = UDim2.new(0.5, -105, 1, -50)
	closeButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
	closeButton.Text = "Close"
	closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeButton.TextSize = 16
	closeButton.Font = Enum.Font.GothamBold
	closeButton.Parent = panel
	
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = closeButton
	
	closeButton.MouseButton1Click:Connect(function()
		overlay:Destroy()
		self.resultPanel = nil
		
		-- Show hint again if still in ping mode
		if self.isActive and self.hintLabel then
			self.hintLabel.Visible = true
		end
	end)
	
	-- Ping Again button
	local pingAgainButton = Instance.new("TextButton")
	pingAgainButton.Size = UDim2.new(0, 100, 0, 35)
	pingAgainButton.Position = UDim2.new(0.5, 5, 1, -50)
	pingAgainButton.BackgroundColor3 = Color3.fromRGB(0, 122, 204)
	pingAgainButton.Text = "Ping Again"
	pingAgainButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	pingAgainButton.TextSize = 16
	pingAgainButton.Font = Enum.Font.GothamBold
	pingAgainButton.Parent = panel
	
	local pingAgainCorner = Instance.new("UICorner")
	pingAgainCorner.CornerRadius = UDim.new(0, 8)
	pingAgainCorner.Parent = pingAgainButton
	
	pingAgainButton.MouseButton1Click:Connect(function()
		overlay:Destroy()
		self.resultPanel = nil
		
		-- Show hint again if still in ping mode
		if self.isActive and self.hintLabel then
			self.hintLabel.Visible = true
		end
	end)
	
	self.resultPanel = overlay
end

-- Initialize ping UI
function PingUI:Init()
	self:ShowPingButton()
	
	print("[PingUI] Initialized")
end

return PingUI
