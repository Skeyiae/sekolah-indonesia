-- CliTerminal.luau
-- CLI Terminal handler for Router and Switch (Cisco-style)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local CliTerminal = {}
CliTerminal.outputFrame = nil -- ScrollingFrame
CliTerminal.inputBox = nil
CliTerminal.currentMode = "user" -- user, privileged, config, config-if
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
function CliTerminal:Init(outputBox, inputBox, deviceName, deviceType, deviceConfig, commandParser)
	self.outputBox = outputBox
	self.inputBox = inputBox
	self.deviceName = deviceName or "Device"
	self.deviceType = deviceType or "Router"
	self.deviceConfig = deviceConfig or {}
	self.commandParser = commandParser
	self.currentMode = "user"
	self.commandHistory = {}
	self.historyIndex = 0
	
	-- Configure OutputBox
	self.outputBox.TextEditable = false
	self.outputBox.ClearTextOnFocus = false
	self.outputBox.MultiLine = true
	self.outputBox.TextXAlignment = Enum.TextXAlignment.Left
	self.outputBox.TextYAlignment = Enum.TextYAlignment.Top
	self.outputBox.Font = Enum.Font.RobotoMono
	self.outputBox.TextColor3 = Color3.fromRGB(0, 255, 0)
	self.outputBox.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	self.outputBox.TextSize = 14
	self.outputBox.Text = ""
	self.outputBox.TextWrapped = true
	
	-- Add padding to OutputBox using UIPadding
	local outputPadding = self.outputBox:FindFirstChildOfClass("UIPadding")
	if not outputPadding then
		outputPadding = Instance.new("UIPadding")
		outputPadding.Parent = self.outputBox
	end
	outputPadding.PaddingLeft = UDim.new(0, 10)
	outputPadding.PaddingRight = UDim.new(0, 10)
	outputPadding.PaddingTop = UDim.new(0, 10)
	outputPadding.PaddingBottom = UDim.new(0, 10)
	
	-- Configure InputBox
	self.inputBox.ClearTextOnFocus = false
	self.inputBox.Font = Enum.Font.RobotoMono
	self.inputBox.TextColor3 = Color3.fromRGB(255, 255, 255) -- White text
	self.inputBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45) -- Dark gray background
	self.inputBox.BorderColor3 = Color3.fromRGB(0, 255, 0) -- Green border
	self.inputBox.BorderSizePixel = 1
	self.inputBox.TextSize = 14
	self.inputBox.PlaceholderText = ""
	self.inputBox.Text = ""
	self.inputBox.TextXAlignment = Enum.TextXAlignment.Left -- Left align
	self.inputBox.TextWrapped = false
	self.inputBox.ZIndex = 10 -- Make sure it's above OutputBox
	
	-- Add padding to InputBox using UIPadding
	local inputPadding = self.inputBox:FindFirstChildOfClass("UIPadding")
	if not inputPadding then
		inputPadding = Instance.new("UIPadding")
		inputPadding.Parent = self.inputBox
	end
	inputPadding.PaddingLeft = UDim.new(0, 10)
	inputPadding.PaddingRight = UDim.new(0, 10)
	
	-- Auto-focus on InputBox so user can type immediately
	task.wait(0.1)
	self.inputBox:CaptureFocus()
	
	-- Show welcome message
	self:PrintWelcome()
	
	-- Setup input handler
	self:SetupInputHandler()
	
	print("[CliTerminal] Initialized for", self.deviceName, self.deviceType)
end

-- Print welcome message
function CliTerminal:PrintWelcome()
	local welcome = string.format([[
Cisco IOS Simulation
Copyright (c) 2024 SekolahIndonesia

Type 'help' for available commands
Type '?' for command help

%s]], self:GetPrompt())
	
	self.outputBox.Text = welcome
	self:ScrollToBottom()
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
				self:AppendOutput(self:GetPrompt())
			end
			self.inputBox.Text = ""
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
	self:AppendOutput(self:GetPrompt() .. command)
	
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
			
			-- Show output
			if result.output and result.output ~= "" then
				self:AppendOutput(result.output)
			end
		else
			-- Show error
			self:AppendOutput(result.error or "Invalid command")
		end
	else
		self:AppendOutput("Command parser not initialized")
	end
	
	-- Show next prompt
	self:AppendOutput(self:GetPrompt())
end

-- Append output to OutputBox
function CliTerminal:AppendOutput(text: string)
	if self.outputBox.Text == "" then
		self.outputBox.Text = text
	else
		self.outputBox.Text = self.outputBox.Text .. "\n" .. text
	end
	
	-- Auto-scroll to bottom by setting TextYAlignment temporarily
	-- This is a workaround since TextBox doesn't have direct scrolling
	task.spawn(function()
		task.wait(0.05)
		-- Calculate if text is longer than visible area
		local textSize = game:GetService("TextService"):GetTextSize(
			self.outputBox.Text,
			self.outputBox.TextSize,
			self.outputBox.Font,
			Vector2.new(self.outputBox.AbsoluteSize.X - 20, math.huge)
		)
		
		-- If text exceeds visible area, trim old lines from top
		if textSize.Y > self.outputBox.AbsoluteSize.Y then
			-- Keep only last N lines that fit
			local lines = string.split(self.outputBox.Text, "\n")
			local maxLines = math.floor(self.outputBox.AbsoluteSize.Y / (self.outputBox.TextSize * 1.2))
			
			if #lines > maxLines then
				-- Keep last maxLines only
				local newLines = {}
				for i = #lines - maxLines + 1, #lines do
					table.insert(newLines, lines[i])
				end
				self.outputBox.Text = table.concat(newLines, "\n")
			end
		end
	end)
end

-- Scroll to bottom
function CliTerminal:ScrollToBottom()
	-- TextBox doesn't support scrolling directly
	-- This function is kept for compatibility but doesn't do anything
	-- Auto-scroll is now handled in AppendOutput
end

-- Get current device config (for saving)
function CliTerminal:GetDeviceConfig(): table
	return self.deviceConfig
end

-- Clear terminal
function CliTerminal:Clear()
	self.outputBox.Text = self:GetPrompt()
end

-- Cleanup
function CliTerminal:Destroy()
	self.outputBox = nil
	self.inputBox = nil
	self.commandParser = nil
	self.commandHistory = {}
end

return CliTerminal
