-- CliTerminal_ScrollingFrame.luau
-- CLI Terminal with ScrollingFrame support (better scrolling)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local CliTerminal = {}
CliTerminal.outputFrame = nil -- ScrollingFrame
CliTerminal.inputBox = nil
CliTerminal.currentMode = "user"
CliTerminal.deviceName = "Device"
CliTerminal.deviceType = "Router"
CliTerminal.deviceConfig = {}
CliTerminal.commandHistory = {}
CliTerminal.historyIndex = 0
CliTerminal.commandParser = nil
CliTerminal.lineCount = 0

-- Mode prompts
local MODE_PROMPTS = {
	user = ">",
	privileged = "#",
	config = "(config)#",
	["config-if"] = "(config-if)#",
}

-- Initialize CLI Terminal
function CliTerminal:Init(outputFrame, inputBox, deviceName, deviceType, deviceConfig, commandParser)
	self.outputFrame = outputFrame
	self.inputBox = inputBox
	self.deviceName = deviceName or "Device"
	self.deviceType = deviceType or "Router"
	self.deviceConfig = deviceConfig or {}
	self.commandParser = commandParser
	self.currentMode = "user"
	self.commandHistory = {}
	self.historyIndex = 0
	self.lineCount = 0
	
	-- Configure OutputFrame (ScrollingFrame)
	self.outputFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	self.outputFrame.BorderSizePixel = 0
	self.outputFrame.ScrollBarThickness = 6
	self.outputFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	self.outputFrame.ScrollingDirection = Enum.ScrollingDirection.Y
	
	-- Make sure UIListLayout exists
	local listLayout = self.outputFrame:FindFirstChildOfClass("UIListLayout")
	if not listLayout then
		listLayout = Instance.new("UIListLayout")
		listLayout.SortOrder = Enum.SortOrder.LayoutOrder
		listLayout.Padding = UDim.new(0, 2)
		listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		listLayout.VerticalAlignment = Enum.VerticalAlignment.Top
		listLayout.Parent = self.outputFrame
	end
	
	-- Update canvas size when content changes
	listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		self.outputFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y)
		-- Auto-scroll to bottom
		self.outputFrame.CanvasPosition = Vector2.new(0, listLayout.AbsoluteContentSize.Y)
	end)
	
	-- Clear any existing output
	for _, child in ipairs(self.outputFrame:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	
	-- Configure InputBox
	self.inputBox.ClearTextOnFocus = false
	self.inputBox.Font = Enum.Font.RobotoMono
	self.inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	self.inputBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	self.inputBox.BorderColor3 = Color3.fromRGB(0, 255, 0)
	self.inputBox.BorderSizePixel = 1
	self.inputBox.TextSize = 14
	self.inputBox.PlaceholderText = ""
	self.inputBox.Text = ""
	self.inputBox.TextXAlignment = Enum.TextXAlignment.Left
	self.inputBox.TextWrapped = false
	self.inputBox.ZIndex = 10
	
	-- Add padding to InputBox
	local inputPadding = self.inputBox:FindFirstChildOfClass("UIPadding")
	if not inputPadding then
		inputPadding = Instance.new("UIPadding")
		inputPadding.Parent = self.inputBox
	end
	inputPadding.PaddingLeft = UDim.new(0, 10)
	inputPadding.PaddingRight = UDim.new(0, 10)
	
	-- Show welcome message
	self:PrintWelcome()
	
	-- Setup input handler
	self:SetupInputHandler()
	
	-- Auto-focus on InputBox
	task.wait(0.1)
	self.inputBox:CaptureFocus()
	
	print("[CliTerminal] Initialized (ScrollingFrame) for", self.deviceName, self.deviceType)
end

-- Print welcome message
function CliTerminal:PrintWelcome()
	self:AddLine("Cisco IOS Simulation")
	self:AddLine("Copyright (c) 2024 SekolahIndonesia")
	self:AddLine("")
	self:AddLine("Type 'help' for available commands")
	self:AddLine("Type '?' for command help")
	self:AddLine("")
	self:AddLine(self:GetPrompt())
end

-- Add a line of text
function CliTerminal:AddLine(text: string)
	local label = Instance.new("TextLabel")
	label.Name = "Line_" .. self.lineCount
	label.Size = UDim2.new(1, -20, 0, 16) -- Auto height per line
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.RobotoMono
	label.TextColor3 = Color3.fromRGB(0, 255, 0)
	label.TextSize = 14
	label.Text = text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.LayoutOrder = self.lineCount
	label.RichText = false
	
	-- Calculate actual height needed
	local textSize = TextService:GetTextSize(
		text,
		14,
		Enum.Font.RobotoMono,
		Vector2.new(self.outputFrame.AbsoluteSize.X - 20, math.huge)
	)
	label.Size = UDim2.new(1, -20, 0, math.max(16, textSize.Y))
	
	label.Parent = self.outputFrame
	self.lineCount = self.lineCount + 1
end

-- Get current prompt
function CliTerminal:GetPrompt(): string
	local prompt = MODE_PROMPTS[self.currentMode] or ">"
	return self.deviceName .. prompt .. " "
end

-- Setup input handler
function CliTerminal:SetupInputHandler()
	-- Handle Enter key
	self.inputBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			local command = self.inputBox.Text
			if command and command ~= "" then
				self:ExecuteCommand(command)
			else
				-- Just show prompt again
				self:AddLine(self:GetPrompt())
			end
			self.inputBox.Text = ""
			
			-- Re-focus input box
			task.wait(0.05)
			self.inputBox:CaptureFocus()
		end
	end)
	
	-- Handle arrow keys for command history
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if not self.inputBox:IsFocused() then return end
		
		-- Arrow Up - Previous command
		if input.KeyCode == Enum.KeyCode.Up then
			if self.historyIndex < #self.commandHistory then
				self.historyIndex = self.historyIndex + 1
				local cmd = self.commandHistory[#self.commandHistory - self.historyIndex + 1]
				self.inputBox.Text = cmd or ""
			end
		end
		
		-- Arrow Down - Next command
		if input.KeyCode == Enum.KeyCode.Down then
			if self.historyIndex > 0 then
				self.historyIndex = self.historyIndex - 1
				if self.historyIndex == 0 then
					self.inputBox.Text = ""
				else
					local cmd = self.commandHistory[#self.commandHistory - self.historyIndex + 1]
					self.inputBox.Text = cmd or ""
				end
			end
		end
	end)
end

-- Execute command
function CliTerminal:ExecuteCommand(command: string)
	-- Show command in output
	self:AddLine(self:GetPrompt() .. command)
	
	-- Add to history
	table.insert(self.commandHistory, command)
	self.historyIndex = 0
	
	-- Parse and execute command
	if self.commandParser then
		local result = self.commandParser:ParseCommand(command, self.currentMode, self.deviceConfig)
		
		if result.success then
			-- Change mode if needed
			if result.newMode then
				self.currentMode = result.newMode
			end
			
			-- Update device name if changed
			if result.newHostname then
				self.deviceName = result.newHostname
			end
			
			-- Update device config if changed
			if result.updatedConfig then
				self.deviceConfig = result.updatedConfig
			end
			
			-- Show output (multi-line support)
			if result.output and result.output ~= "" then
				for _, line in ipairs(string.split(result.output, "\n")) do
					self:AddLine(line)
				end
			end
		else
			-- Show error
			self:AddLine(result.error or "Invalid command")
		end
	else
		self:AddLine("Command parser not initialized")
	end
	
	-- Show next prompt
	self:AddLine(self:GetPrompt())
end

-- Get current device config (for saving)
function CliTerminal:GetDeviceConfig(): table
	return self.deviceConfig
end

-- Clear terminal
function CliTerminal:Clear()
	for _, child in ipairs(self.outputFrame:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	self.lineCount = 0
	self:AddLine(self:GetPrompt())
end

-- Cleanup
function CliTerminal:Destroy()
	self.outputFrame = nil
	self.inputBox = nil
	self.commandParser = nil
	self.commandHistory = {}
end

return CliTerminal
