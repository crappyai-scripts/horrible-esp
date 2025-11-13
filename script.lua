

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Configuration
local ESP_ENABLED = true
local AIMBOT_ENABLED = true
local AIM_KEY = Enum.KeyCode.Q
local MAX_DISTANCE = 500

-- ESP Storage
local ESPFolders = {}
local ESPElements = {}

-- Initialize ESP
local function initializeESP()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "ESPGui"
    screenGui.Parent = game.CoreGui
    ESPFolders.screenGui = screenGui
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            createESPForPlayer(player)
        end
    end
    
    Players.PlayerAdded:Connect(function(player)
        createESPForPlayer(player)
    end)
    
    Players.PlayerRemoving:function(player)
        if ESPElements[player] then
            ESPElements[player].box:Destroy()
            ESPElements[player].label:Destroy()
            ESPElements[player] = nil
        end
    end
end

-- Create ESP for a player
local function createESPForPlayer(player)
    local espBox = Instance.new("Frame")
    local espLabel = Instance.new("TextLabel")
    
    espBox.Name = player.Name .. "_ESPBox"
    espBox.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    espBox.BorderSizePixel = 2
    espBox.BorderColor3 = Color3.fromRGB(255, 255, 255)
    espBox.BackgroundTransparency = 0.7
    espBox.Size = UDim2.new(0, 100, 0, 150)
    espBox.Visible = false
    espBox.Parent = ESPFolders.screenGui
    
    espLabel.Name = player.Name .. "_ESPLabel"
    espLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    espLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    espLabel.Text = player.Name
    espLabel.Size = UDim2.new(0, 100, 0, 20)
    espLabel.Position = UDim2.new(0, 0, 0, -20)
    espLabel.Visible = false
    espLabel.Parent = espBox
    
    ESPElements[player] = {
        box = espBox,
        label = espLabel
    }
end

-- Update ESP positions
local function updateESP()
    for player, esp in pairs(ESPElements) do
        if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            local rootPart = player.Character.HumanoidRootPart
            local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
            
            if onScreen then
                local distance = (rootPart.Position - Camera.CFrame.Position).Magnitude
                local scale = 1000 / distance
                
                esp.box.Size = UDim2.new(0, scale, 0, scale * 1.5)
                esp.box.Position = UDim2.new(0, screenPos.X - scale/2, 0, screenPos.Y - scale*1.5/2)
                esp.box.Visible = ESP_ENABLED
                
                esp.label.Text = player.Name .. " [" .. math.floor(distance) .. "m]"
                esp.label.Position = UDim2.new(0, 0, 0, -20)
                esp.label.Visible = ESP_ENABLED
                
                -- Color based on team
                if player.Team then
                    esp.box.BorderColor3 = player.Team.TeamColor.Color
                else
                    esp.box.BorderColor3 = Color3.fromRGB(255, 0, 0)
                end
            else
                esp.box.Visible = false
                esp.label.Visible = false
            end
        else
            esp.box.Visible = false
            esp.label.Visible = false
        end
    end
end

-- Find closest player to crosshair
local function findClosestToCrosshair()
    local closestPlayer = nil
    local closestDistance = math.huge
    local crosshairPos = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            local rootPart = player.Character.HumanoidRootPart
            local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
            
            if onScreen then
                local distance = (rootPart.Position - Camera.CFrame.Position).Magnitude
                if distance <= MAX_DISTANCE then
                    local screenPoint = Vector2.new(screenPos.X, screenPos.Y)
                    local distanceToCrosshair = (screenPoint - crosshairPos).Magnitude
                    
                    if distanceToCrosshair < closestDistance then
                        closestDistance = distanceToCrosshair
                        closestPlayer = player
                    end
                end
            end
        end
    end
    
    return closestPlayer
end

-- Smooth aim function
local function smoothAim(targetPosition, smoothness)
    local currentCFrame = Camera.CFrame
    local targetLookVector = (targetPosition - currentCFrame.Position).Unit
    
    local currentLookVector = currentCFrame.LookVector
    local newLookVector = currentLookVector:Lerp(targetLookVector, smoothness)
    
    return CFrame.lookAt(currentCFrame.Position, currentCFrame.Position + newLookVector)
end

-- Aim at target
local function aimAtTarget(targetPlayer)
    if not targetPlayer or not targetPlayer.Character then return end
    
    local targetPart = targetPlayer.Character:FindFirstChild("HumanoidRootPart") or targetPlayer.Character:FindFirstChild("Head")
    if not targetPart then return end
    
    -- Add prediction for moving targets
    local targetPosition = targetPart.Position
    if targetPart.Velocity.Magnitude > 0 then
        local distance = (targetPosition - Camera.CFrame.Position).Magnitude
        local travelTime = distance / 1000 -- Adjust based on projectile speed
        targetPosition = targetPosition + targetPart.Velocity * travelTime
    end
    
    -- Smooth aiming
    Camera.CFrame = smoothAim(targetPosition, 0.3)
end

-- Keybind handling
local function setupKeybinds()
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        
        if input.KeyCode == AIM_KEY and AIMBOT_ENABLED then
            local target = findClosestToCrosshair()
            if target then
                aimAtTarget(target)
            end
        end
    end)
end

-- Auto-aim feature
local function autoAim()
    if not AIMBOT_ENABLED then return end
    
    local target = findClosestToCrosshair()
    if target and UserInputService:IsKeyDown(AIM_KEY) then
        aimAtTarget(target)
    end
end

-- Toggle functions
local function toggleESP()
    ESP_ENABLED = not ESP_ENABLED
    print("ESP:", ESP_ENABLED and "ENABLED" or "DISABLED")
end

local function toggleAimbot()
    AIMBOT_ENABLED = not AIMBOT_ENABLED
    print("Aimbot:", AIMBOT_ENABLED and "ENABLED" or "DISABLED")
end

-- Main loop
local function main()
    initializeESP()
    setupKeybinds()
    
    RunService.RenderStepped:Connect(function()
        if ESP_ENABLED then
            updateESP()
        end
        autoAim()
    end)
end

-- Start the system
main()

-- Export controls for testing
return {
    toggleESP = toggleESP,
    toggleAimbot = toggleAimbot,
    setAimKey = function(key)
        AIM_KEY = key
    end,
    setMaxDistance = function(distance)
        MAX_DISTANCE = distance
    end
}
