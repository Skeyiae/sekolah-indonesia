-- CableRenderer.luau
-- Render visual cables (Beams) between connected devices

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DeviceTypes = require(ReplicatedStorage.Shared.DeviceTypes)

local CableRenderer = {}
CableRenderer.cables = {} -- {connectionID: {beam: Beam, attachment0: Attachment, attachment1: Attachment}}

-- Cable color constants
local CABLE_COLORS = {
	Straight = Color3.fromRGB(255, 140, 0), -- Orange
	Crossover = Color3.fromRGB(255, 50, 50), -- Red
}

-- Helper: Create attachments for beam endpoints
local function CreateAttachment(parent: BasePart, name: string): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.Position = Vector3.new(0, 0, 0) -- Center of the part
	attachment.Parent = parent
	return attachment
end

-- Helper: Create beam between two attachments
local function CreateBeam(attachment0: Attachment, attachment1: Attachment, cableType: string): Beam
	local beam = Instance.new("Beam")
	beam.Name = "CableBeam"
	beam.Attachment0 = attachment0
	beam.Attachment1 = attachment1
	
	-- Visual properties
	beam.Width0 = 0.2
	beam.Width1 = 0.2
	beam.FaceCamera = true
	beam.Transparency = NumberSequence.new(0.3)
	
	-- Set color based on cable type
	local color = CABLE_COLORS[cableType] or CABLE_COLORS.Straight
	beam.Color = ColorSequence.new(color)
	
	-- Additional properties for better visuals
	beam.LightEmission = 0.2
	beam.LightInfluence = 0.8
	beam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 2
	
	return beam
end

-- Create a cable visual between two devices
function CableRenderer:CreateCable(connection: table, deviceA_Model: BasePart, deviceB_Model: BasePart): boolean
	if not connection or not deviceA_Model or not deviceB_Model then
		warn("[CableRenderer] Invalid parameters for CreateCable")
		return false
	end
	
	local connectionID = connection.ID
	
	-- Check if cable already exists
	if self.cables[connectionID] then
		warn("[CableRenderer] Cable already exists for connection:", connectionID)
		return false
	end
	
	-- Create attachments on both device models
	local attachment0 = CreateAttachment(deviceA_Model, "CableAttachment_" .. connectionID .. "_A")
	local attachment1 = CreateAttachment(deviceB_Model, "CableAttachment_" .. connectionID .. "_B")
	
	-- Create beam
	local beam = CreateBeam(attachment0, attachment1, connection.CableType)
	beam.Parent = workspace
	
	-- Store cable data
	self.cables[connectionID] = {
		beam = beam,
		attachment0 = attachment0,
		attachment1 = attachment1,
		connection = connection,
		deviceA_Model = deviceA_Model,
		deviceB_Model = deviceB_Model,
	}
	
	print(
		"[CableRenderer] Created",
		connection.CableType,
		"cable visual for connection:",
		connectionID
	)
	
	return true
end

-- Remove a cable visual by connection ID
function CableRenderer:RemoveCable(connectionID: string): boolean
	local cableData = self.cables[connectionID]
	
	if not cableData then
		warn("[CableRenderer] Cable not found for connection:", connectionID)
		return false
	end
	
	-- Clean up beam and attachments
	if cableData.beam then
		cableData.beam:Destroy()
	end
	if cableData.attachment0 then
		cableData.attachment0:Destroy()
	end
	if cableData.attachment1 then
		cableData.attachment1:Destroy()
	end
	
	-- Remove from table
	self.cables[connectionID] = nil
	
	print("[CableRenderer] Removed cable visual for connection:", connectionID)
	
	return true
end

-- Update a cable visual position (if device moved)
function CableRenderer:UpdateCable(connectionID: string): boolean
	local cableData = self.cables[connectionID]
	
	if not cableData then
		warn("[CableRenderer] Cable not found for update:", connectionID)
		return false
	end
	
	-- Attachments automatically follow their parent parts, so no manual update needed
	-- But we can refresh the beam if needed
	if cableData.beam and cableData.attachment0 and cableData.attachment1 then
		-- Beam automatically updates its visual based on attachment positions
		print("[CableRenderer] Cable visual updated for connection:", connectionID)
		return true
	end
	
	return false
end

-- Get all cable visuals
function CableRenderer:GetAllCables(): table
	return self.cables
end

-- Get cable count
function CableRenderer:GetCableCount(): number
	local count = 0
	for _ in pairs(self.cables) do
		count = count + 1
	end
	return count
end

-- Remove all cables (cleanup)
function CableRenderer:RemoveAllCables()
	for connectionID, _ in pairs(self.cables) do
		self:RemoveCable(connectionID)
	end
	print("[CableRenderer] All cables removed")
end

-- Initialize the cable renderer system
function CableRenderer:Init()
	print("[CableRenderer] Initialized")
end

return CableRenderer
