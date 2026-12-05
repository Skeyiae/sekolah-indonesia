-- DeviceRaycast.luau
-- Handle clicking on placed devices for interaction

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local DeviceRaycast = {}
DeviceRaycast.onDeviceClicked = nil -- Callback when device clicked
DeviceRaycast.deviceModels = {} -- Track which parts are devices {part: deviceID}
DeviceRaycast.proximityPrompts = {} -- Track proximity prompts for each device {part: prompt}
DeviceRaycast.nearbyDevice = nil -- Currently nearby device ID
DeviceRaycast.onConfigureDevice = nil -- Callback when E is pressed near device
DeviceRaycast.onRemoveDevice = nil -- Callback when X is pressed near device

-- Register a device model
function DeviceRaycast:RegisterDevice(part: Part, deviceID: string)
	if not part or not part:IsA("BasePart") then
		warn("[DeviceRaycast] Invalid part provided for device:", deviceID)
		return
	end
	
	self.deviceModels[part] = deviceID
	
	-- Create proximity prompt (using Default style so it shows UI)
	local proximityPrompt = Instance.new("ProximityPrompt")
	proximityPrompt.ActionText = "Configure"
	proximityPrompt.ObjectText = "Device"
	proximityPrompt.KeyboardKeyCode = Enum.KeyCode.E
	proximityPrompt.MaxActivationDistance = 10
	proximityPrompt.RequiresLineOfSight = false
	proximityPrompt.Style = Enum.ProximityPromptStyle.Default -- Changed to Default so UI shows
	proximityPrompt.Enabled = true
	proximityPrompt.Parent = part
	
	-- Store prompt reference
	self.proximityPrompts[part] = proximityPrompt
	
	-- Handle prompt triggered
	proximityPrompt.Triggered:Connect(function(player)
		print("[DeviceRaycast] ProximityPrompt triggered for device:", deviceID)
		if self.onConfigureDevice then
			self.onConfigureDevice(deviceID)
		end
	end)
	
	print("[DeviceRaycast] Registered device with ProximityPrompt:", deviceID, "Part:", part.Name)
end

-- Unregister a device model
function DeviceRaycast:UnregisterDevice(part: Part)
	-- Remove proximity prompt
	if self.proximityPrompts[part] then
		self.proximityPrompts[part]:Destroy()
		self.proximityPrompts[part] = nil
	end
	
	self.deviceModels[part] = nil
end

-- Check proximity to devices
function DeviceRaycast:CheckProximity()
	local player = Players.LocalPlayer
	local character = player.Character
	if not character then return end
	
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end
	
	local playerPosition = humanoidRootPart.Position
	local closestDevice = nil
	local closestDistance = 10 -- Max distance for proximity
	
	-- Find closest device within range
	for part, deviceID in pairs(self.deviceModels) do
		if part and part.Parent then
			local distance = (part.Position - playerPosition).Magnitude
			if distance < closestDistance then
				closestDevice = deviceID
				closestDistance = distance
			end
		end
	end
	
	-- Update nearby device
	if closestDevice ~= self.nearbyDevice then
		self.nearbyDevice = closestDevice
		if closestDevice then
			print("[DeviceRaycast] Near device:", closestDevice)
		end
	end
end

-- Setup input handlers
function DeviceRaycast:SetupInputHandlers()
	local mouse = Players.LocalPlayer:GetMouse()

	-- Mouse click handler
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			-- Try to click a device
			local target = mouse.Target

			if target and self.deviceModels[target] then
				local deviceID = self.deviceModels[target]
				if self.onDeviceClicked then
					self.onDeviceClicked(deviceID)
				end
			end
		end
		
		-- E key to configure nearby device
		if input.KeyCode == Enum.KeyCode.E then
			if self.nearbyDevice and self.onConfigureDevice then
				print("[DeviceRaycast] E pressed - Configure device:", self.nearbyDevice)
				self.onConfigureDevice(self.nearbyDevice)
			end
		end
		
		-- X key to remove nearby device
		if input.KeyCode == Enum.KeyCode.X then
			if self.nearbyDevice and self.onRemoveDevice then
				print("[DeviceRaycast] X pressed - Remove device:", self.nearbyDevice)
				self.onRemoveDevice(self.nearbyDevice)
			end
		end
	end)
	
	-- Start proximity check loop
	game:GetService("RunService").Heartbeat:Connect(function()
		self:CheckProximity()
	end)
end

-- Initialize
function DeviceRaycast:Init()
	self:SetupInputHandlers()
	print("[DeviceRaycast] Initialized")
end

return DeviceRaycast
