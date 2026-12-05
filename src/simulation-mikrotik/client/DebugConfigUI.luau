-- DebugConfigUI.luau
-- Diagnostic tool to check ConfigUI setup

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local function DebugConfigUI()
	print("\n========================================")
	print("🔍 CONFIG UI DIAGNOSTIC REPORT")
	print("========================================\n")
	
	-- Check StarterGui
	print("📦 CHECKING STARTERGUI...")
	local configUIInStarter = StarterGui:FindFirstChild("ConfigUI")
	if configUIInStarter then
		print("✅ ConfigUI exists in StarterGui")
		
		local panelInStarter = configUIInStarter:FindFirstChild("ConfigPanel")
		if panelInStarter then
			print("✅ ConfigPanel exists")
			print("   - Visible:", panelInStarter.Visible)
			
			-- Check CloseButton
			local closeBtn = panelInStarter:FindFirstChild("CloseButton")
			if closeBtn then
				print("✅ CloseButton found")
			else
				print("❌ CloseButton NOT found")
			end
			
			-- Check ConfigInsideFrame
			local insideFrame = panelInStarter:FindFirstChild("ConfigInsideFrame")
			if insideFrame then
				print("✅ ConfigInsideFrame found")
				
				-- Check all inputs
				local hostInput = insideFrame:FindFirstChild("HostInput")
				local ipInput = insideFrame:FindFirstChild("IPInput")
				local subnetInput = insideFrame:FindFirstChild("SubnetInput")
				local gatewayInput = insideFrame:FindFirstChild("GatewayInput")
				local saveBtn = insideFrame:FindFirstChild("SaveButton")
				local cancelBtn = insideFrame:FindFirstChild("CancelButton")
				
				print("   📝 Inputs:")
				print("      - HostInput:", hostInput and "✅" or "❌")
				print("      - IPInput:", ipInput and "✅" or "❌")
				print("      - SubnetInput:", subnetInput and "✅" or "❌")
				print("      - GatewayInput:", gatewayInput and "✅" or "❌")
				print("   🔘 Buttons:")
				print("      - SaveButton:", saveBtn and "✅" or "❌")
				print("      - CancelButton:", cancelBtn and "✅" or "❌")
				
				-- List all children in ConfigInsideFrame
				print("\n   📂 All children in ConfigInsideFrame:")
				for _, child in ipairs(insideFrame:GetChildren()) do
					print("      -", child.Name, "(" .. child.ClassName .. ")")
				end
			else
				print("❌ ConfigInsideFrame NOT found")
				print("\n   📂 Children in ConfigPanel:")
				for _, child in ipairs(panelInStarter:GetChildren()) do
					print("      -", child.Name, "(" .. child.ClassName .. ")")
				end
			end
		else
			print("❌ ConfigPanel NOT found in ConfigUI")
			print("\n   📂 Children in ConfigUI:")
			for _, child in ipairs(configUIInStarter:GetChildren()) do
				print("      -", child.Name, "(" .. child.ClassName .. ")")
			end
		end
	else
		print("❌ ConfigUI NOT found in StarterGui")
		print("\n   📂 ScreenGuis in StarterGui:")
		for _, gui in ipairs(StarterGui:GetChildren()) do
			if gui:IsA("ScreenGui") then
				print("      -", gui.Name)
			end
		end
	end
	
	-- Wait for PlayerGui
	task.wait(2)
	
	print("\n📦 CHECKING PLAYERGUI...")
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	
	local configUIInPlayer = playerGui:FindFirstChild("ConfigUI")
	if configUIInPlayer then
		print("✅ ConfigUI cloned to PlayerGui")
		local panelInPlayer = configUIInPlayer:FindFirstChild("ConfigPanel")
		if panelInPlayer then
			print("✅ ConfigPanel exists in PlayerGui")
			print("   - Visible:", panelInPlayer.Visible)
		else
			print("❌ ConfigPanel NOT found in PlayerGui")
		end
	else
		print("❌ ConfigUI NOT cloned to PlayerGui")
		print("   This means ConfigPanel:Init() might have failed")
	end
	
	print("\n========================================")
	print("🏁 DIAGNOSTIC COMPLETE")
	print("========================================\n")
end

-- Auto-run on client start
task.spawn(function()
	task.wait(1) -- Wait for everything to load
	DebugConfigUI()
end)

return {}
