-- ====================================================================
-- BLOCKADE BATTLEFRONT: GOD-MODE AUTO-FARM (PULL MOBS, AUTO-KILL, AUTO-COLLECT)
-- ====================================================================

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- Очистка старых версий скрипта
if CoreGui:FindFirstChild("Ultimate_Sky_Farm") then
    CoreGui.Ultimate_Sky_Farm:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Ultimate_Sky_Farm"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

-- Предметы для сбора
local Targets = {
    ["clock spider"] = {Name = "🕷️ CLOCK SPIDER", Color = Color3.fromRGB(255, 140, 0)},
    ["x-18 core"] = {Name = "🔮 X-18 CORE", Color = Color3.fromRGB(150, 150, 150)},
    ["green core energy"] = {Name = "🟢 GREEN CORE ENERGY", Color = Color3.fromRGB(0, 255, 0)},
    ["energy core base"] = {Name = "💎 ENERGY CORE BASE", Color = Color3.fromRGB(0, 220, 255)}
}

local activeESP = {}
local isTeleporting = false

-- ====================================================================
-- СОЗДАНИЕ ПЛАТФОРМЫ В НЕБЕ
-- ====================================================================
local SkyPlatform = Workspace:FindFirstChild("AFK_Sky_Platform")
if not SkyPlatform then
    SkyPlatform = Instance.new("Part")
    SkyPlatform.Name = "AFK_Sky_Platform"
    SkyPlatform.Size = Vector3.new(25, 1, 25)
    SkyPlatform.Position = Vector3.new(0, 600, 0) -- Высота 600 метров
    SkyPlatform.Anchored = true
    SkyPlatform.CanCollide = true
    SkyPlatform.Transparency = 0.7
    SkyPlatform.Color = Color3.fromRGB(0, 255, 150)
    SkyPlatform.Parent = Workspace
end

-- Телепорт на платформу
local function teleportToSafety()
    local character = LocalPlayer.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if rootPart then
        rootPart.CFrame = SkyPlatform.CFrame + Vector3.new(0, 3, 0)
    end
end

task.wait(1)
teleportToSafety()

-- ====================================================================
-- АВТО-УДАР И СТЯЖКА ЗОМБИ (KILL AURA)
-- ====================================================================
task.spawn(function()
    while task.wait(0.1) do
        local character = LocalPlayer.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not rootPart then continue end
        
        -- 1. Экипируем оружие в руку (если оно лежит в инвентаре)
        local tool = LocalPlayer.Backpack:FindFirstChildOfClass("Tool")
        if tool then
            tool.Parent = character
        end
        
        -- Находим активное оружие в руке
        local activeTool = character:FindFirstChildOfClass("Tool")
        if activeTool then
            activeTool:Activate() -- Бьем/стреляем
        end
        
        -- 2. Стягиваем зомби к себе на платформу
        for _, obj in pairs(Workspace:GetDescendants()) do
            -- Ищем существ с жизнями (Humanoid), которые не являются игроками
            if obj:IsA("Humanoid") and obj.Parent and obj.Parent ~= character then
                local enemyRoot = obj.Parent:FindFirstChild("HumanoidRootPart")
                local isPlayer = Players:GetPlayerFromCharacter(obj.Parent)
                
                if enemyRoot and not isPlayer and obj.Health > 0 then
                    -- Телепортируем зомби прямо перед собой (на расстоянии 3 метров)
                    enemyRoot.CFrame = rootPart.CFrame * CFrame.new(0, 0, -3)
                    
                    -- Замораживаем зомби, чтобы они не упали и не ударили нас в ответ
                    enemyRoot.Anchored = true
                end
            end
        end
    end
end)

-- ====================================================================
-- АВТО-СБОР ПРЕДМЕТОВ (НА СЛУЧАЙ СПАВНА ВНИЗУ)
-- ====================================================================
local function autoCollect(part)
    local character = LocalPlayer.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    
    if rootPart and not isTeleporting then
        isTeleporting = true
        local originalPosition = rootPart.CFrame
        
        rootPart.CFrame = part.CFrame + Vector3.new(0, 2, 0)
        task.wait(0.5)
        
        teleportToSafety()
        isTeleporting = false
    end
end

-- Сканирование на ядра/пауков
RunService.Heartbeat:Connect(function()
    local character = LocalPlayer.Character
    
    for _, obj in pairs(Workspace:GetDescendants()) do
        if character and obj:IsDescendantOf(character) then continue end
        if obj == SkyPlatform then continue end
        
        local nameLower = string.lower(obj.Name)
        local info = Targets[nameLower]
        
        if info then
            local partToAttach = nil
            if obj:IsA("BasePart") then
                partToAttach = obj
            elseif obj:IsA("Model") then
                partToAttach = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
            end
            
            if partToAttach and not activeESP[partToAttach] then
                -- ESP
                local Billboard = Instance.new("BillboardGui", ScreenGui)
                Billboard.Size = UDim2.new(0, 200, 0, 50)
                Billboard.AlwaysOnTop = true
                Billboard.Adornee = partToAttach
                
                local Label = Instance.new("TextLabel", Billboard)
                Label.Size = UDim2.new(1, 0, 1, 0)
                Label.BackgroundTransparency = 1
                Label.TextColor3 = info.Color
                Label.TextStrokeTransparency = 0
                Label.TextSize = 18
                Label.Font = Enum.Font.SourceSansBold
                Label.Text = info.Name
                
                activeESP[partToAttach] = Billboard
                
                -- Подбираем
                task.spawn(function()
                    autoCollect(partToAttach)
                end)
            end
        end
    end
    
    -- Очистка старых маркеров
    for part, billboard in pairs(activeESP) do
        if not part or not part.Parent or not part:IsDescendantOf(Workspace) then
            billboard:Destroy()
            activeESP[part] = nil
        end
    end
end)

-- ====================================================================
-- ANTI-AFK И FULLBRIGHT
-- ====================================================================
LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new(0,0))
end)

local function ApplyFullbright()
    Lighting.Ambient = Color3.fromRGB(255, 255, 255)
    Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    Lighting.Brightness = 4
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 999999
end
Lighting.Changed:Connect(ApplyFullbright)
ApplyFullbright()

print("[ПОЛНЫЙ АВТО-ФАРМ ЗАПУЩЕН]: Убиваем зомби в небе и собираем ядра!")
