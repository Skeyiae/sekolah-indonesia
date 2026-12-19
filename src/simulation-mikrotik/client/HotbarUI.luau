-- HotbarUI.luau
-- Hotbar UI with custom UI support from StarterGui

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)

local HotbarUI = {}
HotbarUI.screenGui = nil
HotbarUI.hotbarFrame = nil
HotbarUI.buttons = {}
HotbarUI.selectedSlot = nil
HotbarUI.onDeviceSelected = nil

-- Device/Cable order for slots 1-8
local SLOT_TYPES = {
	DeviceTypes.Type.PC,              -- Slot 1
	DeviceTypes.Type.Switch,          -- Slot 2
	DeviceTypes.Type.Router,          -- Slot 3
	DeviceTypes.Type.Firewall,        -- Slot 4
	DeviceTypes.Type.AP,              -- Slot 5
	DeviceTypes.Type.Server,          -- Slot 6
	DeviceTypes.CableType.Straight,   -- Slot 7
	DeviceTypes.CableType.Crossover,  -- Slot 8
}

-- Button names to search for
local BUTTON_NAMES = {
	"Slot1Button",
	"Slot2Button",
	"Slot3Button",
	"Slot4Button",
	"Slot5Button",
	"Slot6Button",
	"Slot7Button",
	"Slot8Button",
}

-- Key bindings (1-8)
local KEY_BINDINGS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
}

-- Try to find custom UI from StarterGui
local function FindCustomUI()
	-- Look for ScreenGui with HotbarFrame
	for _, gui in ipairs(StarterGui:GetChildren()) do
		if gui:IsA("ScreenGui") then
			local hotbarFrame = gui:FindFirstChild("HotbarFrame")
			if hotbarFrame then
				print("[HotbarUI] Found custom UI in StarterGui:", gui.Name)
				return gui, hotbarFrame
			end
		end
	end
	return nil, nil
end

-- Setup button interactions
local function SetupButton(button, slotNumber, deviceType)
	-- Mouse hover effect
	button.MouseEnter:Connect(function()
		-- Lighten background on hover
		if button:IsA("TextButton") or button:IsA("ImageButton") then
			local currentColor = button.BackgroundColor3
			button.BackgroundColor3 = Color3.new(
				math.min(currentColor.R + 0.1, 1),
				math.min(currentColor.G + 0.1, 1),
				math.min(currentColor.B + 0.1, 1)
			)
		end
	end)
	
	button.MouseLeave:Connect(function()
		-- Restore original color (only if not selected)
		if HotbarUI.selectedSlot ~= slotNumber then
			if button:IsA("TextButton") or button:IsA("ImageButton") then
				local currentColor = button.BackgroundColor3
				button.BackgroundColor3 = Color3.new(
					math.max(currentColor.R - 0.1, 0),
					math.max(currentColor.G - 0.1, 0),
					math.max(currentColor.B - 0.1, 0)
				)
			end
		end
	end)
	
	-- Click handler (support both PC and Mobile)
	button.MouseButton1Click:Connect(function()
		HotbarUI:SelectSlot(slotNumber)
	end)
	
	-- Mobile/Touch support
	button.Activated:Connect(function()
		HotbarUI:SelectSlot(slotNumber)
	end)
end

-- Add selection highlight effect to button
local function AddSelectionHighlight(button)
	-- Try to find or create UIStroke for highlight
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if not stroke then
		stroke = Instance.new("UIStroke")
		stroke.Name = "SelectionStroke"
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
	end
	
	-- Set highlight color
	stroke.Color = Color3.fromRGB(100, 255, 100) -- Green
	stroke.Thickness = 3
	stroke.Enabled = true
end

-- Remove selection highlight
local function RemoveSelectionHighlight(button)
	local stroke = button:FindFirstChild("SelectionStroke")
	if stroke then
		stroke.Enabled = false
	end
end

-- Create hotbar UI (use custom UI if available)
function HotbarUI:Create(onDeviceSelectedCallback)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	self.onDeviceSelected = onDeviceSelectedCallback

	-- Try to find custom UI from StarterGui
	local customGui, customHotbarFrame = FindCustomUI()
	
	if customGui and customHotbarFrame then
		print("[HotbarUI] Using custom UI from StarterGui")
		
		-- Clone custom UI to PlayerGui
		local clonedGui = customGui:Clone()
		clonedGui.Name = "HotbarUI"
		clonedGui.ResetOnSpawn = false
		clonedGui.Parent = playerGui
		
		self.screenGui = clonedGui
		self.hotbarFrame = clonedGui:FindFirstChild("HotbarFrame")
		
		-- Find and setup all buttons
		for i, buttonName in ipairs(BUTTON_NAMES) do
			local button = self.hotbarFrame:FindFirstChild(buttonName)
			if button then
				print("[HotbarUI] Found button:", buttonName)
				
				-- Store button reference
				self.buttons[i] = {
					button = button,
					deviceType = SLOT_TYPES[i],
					slotNumber = i,
					originalColor = button.BackgroundColor3,
				}
				
				-- Setup interactions
				SetupButton(button, i, SLOT_TYPES[i])
			else
				warn("[HotbarUI] Button not found:", buttonName)
			end
		end
		
		print("[HotbarUI] Custom UI loaded with", #self.buttons, "buttons")
	else
		warn("[HotbarUI] No custom UI found in StarterGui!")
		warn("[HotbarUI] Make sure you have: StarterGui > ScreenGui > HotbarFrame > Slot1Button-Slot8Button")
		-- You can add fallback UI creation here if needed
	end

	-- Setup keyboard shortcuts
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		-- Check if key is 1-8
		for i, keyCode in ipairs(KEY_BINDINGS) do
			if input.KeyCode == keyCode then
				self:SelectSlot(i)
				break
			end
		end
	end)

	print("[HotbarUI] Initialized")
end

-- Select a slot by number
function HotbarUI:SelectSlot(slotNumber: number)
	if slotNumber < 1 or slotNumber > #self.buttons then
		warn("[HotbarUI] Invalid slot number:", slotNumber)
		return
	end

	local slotData = self.buttons[slotNumber]
	if not slotData then
		warn("[HotbarUI] Slot data not found for:", slotNumber)
		return
	end
	
	-- If already selected, deselect and cancel placement
	if self.selectedSlot == slotNumber then
		self:DeselectAll()
		-- Trigger callback with nil to cancel
		if self.onDeviceSelected then
			self.onDeviceSelected(nil)
		end
		print("[HotbarUI] Deselected slot", slotNumber)
		return
	end

	-- Deselect previous slot
	self:DeselectAll()

	-- Select new slot
	self.selectedSlot = slotNumber
	AddSelectionHighlight(slotData.button)

	-- Trigger callback with device type
	if self.onDeviceSelected then
		self.onDeviceSelected(slotData.deviceType)
	end

	print("[HotbarUI] Selected slot", slotNumber, "-", slotData.deviceType)
end

-- Deselect all slots
function HotbarUI:DeselectAll()
	for _, slotData in ipairs(self.buttons) do
		RemoveSelectionHighlight(slotData.button)
	end
	self.selectedSlot = nil
end

-- Show/hide hotbar
function HotbarUI:SetVisible(visible: boolean)
	if self.screenGui then
		self.screenGui.Enabled = visible
	end
end

-- Highlight button (for placement mode feedback)
function HotbarUI:HighlightButton(deviceType: string)
	for _, slotData in ipairs(self.buttons) do
		if slotData.deviceType == deviceType then
			AddSelectionHighlight(slotData.button)
		end
	end
end

-- Clear highlight
function HotbarUI:ClearHighlight()
	self:DeselectAll()
end

return HotbarUI
