-- // AR2 HUB | V15.4 ULTRA VISUALS (MEGA SHADERS + FIXED TRACERS) //
-- // NOWE: Chromatic Aberration, Vignette, Neon Glow, Thermal Vision, Kill Streaks, Animated Crosshair //
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local Stats = game:GetService("Stats")
local Terrain = Workspace:FindFirstChildOfClass("Terrain")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local guiInset = GuiService:GetGuiInset().Y

-- ==========================================
-- NOWE SHADERY I EFECTY WIZUALNE
-- ==========================================
-- 1. VIGNETTE (Ciemne rogi - efekt filmowy)
local vignetteGui = Instance.new("ScreenGui")
vignetteGui.Name = "AR2_Vignette"
vignetteGui.IgnoreGuiInset = true
vignetteGui.ResetOnSpawn = false
vignetteGui.DisplayOrder = 3
vignetteGui.Parent = player:WaitForChild("PlayerGui")

local vignetteFrame = Instance.new("ImageLabel")
vignetteFrame.Name = "VignetteOverlay"
vignetteFrame.Size = UDim2.new(1, 0, 1, 0)
vignetteFrame.BackgroundTransparency = 1
vignetteFrame.Image = "rbxassetid://115642432572459" -- Radial gradient
vignetteFrame.ImageColor3 = Color3.fromRGB(0, 0, 0)
vignetteFrame.ImageTransparency = 1
vignetteFrame.ScaleType = Enum.ScaleType.Stretch
vignetteFrame.ZIndex = 100
vignetteFrame.Parent = vignetteGui

-- 2. CHROMATIC ABERRATION (Efekt zniekształcenia kolorów)
local chromaticGui = Instance.new("ScreenGui")
chromaticGui.Name = "AR2_Chromatic"
chromaticGui.IgnoreGuiInset = true
chromaticGui.ResetOnSpawn = false
chromaticGui.DisplayOrder = 4
chromaticGui.Parent = player:WaitForChild("PlayerGui")

local chromaR = Instance.new("Frame")
chromaR.Name = "ChromaRed"
chromaR.Size = UDim2.new(1, 0, 1, 0)
chromaR.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
chromaR.BackgroundTransparency = 1
chromaR.ZIndex = 99
chromaR.Parent = chromaticGui

local chromaB = Instance.new("Frame")
chromaB.Name = "ChromaBlue"
chromaB.Size = UDim2.new(1, 0, 1, 0)
chromaB.BackgroundColor3 = Color3.fromRGB(0, 0, 255)
chromaB.BackgroundTransparency = 1
chromaB.ZIndex = 99
chromaB.Parent = chromaticGui

-- 3. DAMAGE FLASH (Błysk przy trafieniu)
local damageFlash = Instance.new("Frame")
damageFlash.Name = "DamageFlash"
damageFlash.Size = UDim2.new(1, 0, 1, 0)
damageFlash.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
damageFlash.BackgroundTransparency = 1
damageFlash.ZIndex = 101
damageFlash.Parent = vignetteGui

-- 4. KILL STREAK GUI
local killStreakGui = Instance.new("ScreenGui")
killStreakGui.Name = "AR2_KillStreak"
killStreakGui.IgnoreGuiInset = true
killStreakGui.ResetOnSpawn = false
killStreakGui.DisplayOrder = 50
killStreakGui.Parent = player:WaitForChild("PlayerGui")

local killStreakLabel = Instance.new("TextLabel")
killStreakLabel.Size = UDim2.new(0, 400, 0, 80)
killStreakLabel.Position = UDim2.new(0.5, -200, 0.3, 0)
killStreakLabel.BackgroundTransparency = 1
killStreakLabel.Text = ""
killStreakLabel.TextColor3 = Color3.fromRGB(255, 50, 150)
killStreakLabel.Font = Enum.Font.GothamBlack
killStreakLabel.TextSize = 60
killStreakLabel.TextTransparency = 1
killStreakLabel.TextStrokeTransparency = 0
killStreakLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
killStreakLabel.Parent = killStreakGui

local killCount = 0
local lastKillTime = 0

-- ZMIENNE STANU
local Settings = {
    AimbotDistance = 1000, AimbotFOV = 150, Smoothness = 1.0, HitboxSize = 3,
    FOVThickness = 2, SilentAimHitChance = 100, CamFOV = 70, WalkSpeed = 16, JumpPower = 50,
    ESP = false, ESPRGB = false, ESPFilled = true, TracerFromMouse = false,
    Aimbot = false, AimbotLegit = false, Triggerbot = false, SilentAim = false, KillAura = false, KillAuraTiming = 0,
    SpinBot = false, SpinSpeed = 20,
    BulletTracers = false, Hitbox = false, Fullbright = false, PerfBoost = false, Watermark = false,
    Crosshair = false, WallCheck = true, TeamCheck = true, FOVRGB = false, AntiAFK = false,
    Noclip = false, SpeedHack = false, JumpHack = false, ForceThirdPerson = false, TargetESP = false,
    FreeLook = false, NoFall = false, BetterSaturation = false,
    AimbotPrediction = 0.0,
    Friends = {},
    Keybinds = { KillAura = "R", Aimbot = "None", ESP = "None" },
    
    -- NOWE SHADERY
    VignetteShader = false,
    ChromaticShader = false,
    ThermalVision = false,
    NeonGlowESP = false,
    KillEffects = true,
    AnimatedCrosshair = false,
    VignetteIntensity = 50,
    ChromaticIntensity = 30,
    GlowPulseSpeed = 5,
    ThermalColor = "Red"
}

local isHoldingAimbot = false
local aimMode = nil
local menuVisible = true
local isFlicking = false
local noclipConnection = nil
local lockedTarget = nil
local listeningForBind = nil
local listeningBtn = nil
local nextKaFireTick = 0
local nextKaTargetTick = 0
local currentKaTarget = nil
local optimizationRunning = false
local isFreeLooking = false
local noFallConn = nil
local kaRangePart = nil
local gunOffset = Vector3.new(1.5, -1.2, 2) -- Offset strzału z ramienia

local legitState = "Head"
local legitNextDecision = 0
local legitMissOffset = Vector3.zero
local legitNoiseTime = 0
local crosshairRotation = 0

-- KONFIGURACJA
local configFile = "AR2_Hub_ULTRA_V15_4.json"
local function saveConfig()
    pcall(function() writefile(configFile, HttpService:JSONEncode(Settings)) end)
end
local function loadConfig()
    pcall(function()
        if isfile(configFile) then
            local data = HttpService:JSONDecode(readfile(configFile))
            for k, v in pairs(data) do
                if k == "Keybinds" then
                    for bk, bv in pairs(v) do Settings.Keybinds[bk] = bv end
                elseif k == "Friends" then
                    Settings.Friends = v
                else
                    Settings[k] = v
                end
            end
        end
    end)
    if not Settings.Keybinds then Settings.Keybinds = {} end
    if not Settings.Friends then Settings.Friends = {} end
end
loadConfig()

-- CZYSZCZENIE
local playerGui = player:WaitForChild("PlayerGui")
for _, name in pairs({"AR2_Menu_V1", "AR2_ESP_V1", "AR2_Misc_V1", "AR2_TargetEsp_V1", "AR2_Keybinds_V1", "AR2_HitMarker_V1", "AR2_Notifs_V1", "AR2_Shaders_V1", "AR2_Vignette", "AR2_Chromatic", "AR2_KillStreak"}) do
    local gui = playerGui:FindFirstChild(name)
    if gui then gui:Destroy() end
end
pcall(function() RunService:UnbindFromRenderStep("AR2_AimbotRender") end)
if noclipConnection then noclipConnection:Disconnect() end
if noFallConn then noFallConn:Disconnect() end

-- WARSTWY GUI
local function createGui(name, order)
    local gui = Instance.new("ScreenGui")
    gui.Parent = playerGui
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = order
    return gui
end

local menuGui = createGui("AR2_Menu_V1", 10)
local espGui = createGui("AR2_ESP_V1", 1)
local miscGui = createGui("AR2_Misc_V1", 2)
local targetEspGui = createGui("AR2_TargetEsp_V1", 5)
local keybindListGui = createGui("AR2_Keybinds_V1", 4)
local hitMarkerGui = createGui("AR2_HitMarker_V1", 6)
local notifGui = createGui("AR2_Notifs_V1", 20)
local shaderGui = createGui("AR2_Shaders_V1", 3)

-- RECREATE VIGNETTE/CHROMATIC
vignetteGui = createGui("AR2_Vignette", 3)
chromaticGui = createGui("AR2_Chromatic", 4)
killStreakGui = createGui("AR2_KillStreak", 50)

vignetteFrame = Instance.new("ImageLabel")
vignetteFrame.Size = UDim2.new(1, 0, 1, 0)
vignetteFrame.BackgroundTransparency = 1
vignetteFrame.Image = "rbxassetid://115642432572459"
vignetteFrame.ImageColor3 = Color3.fromRGB(0, 0, 0)
vignetteFrame.ImageTransparency = 1
vignetteFrame.ScaleType = Enum.ScaleType.Stretch
vignetteFrame.Parent = vignetteGui

chromaR = Instance.new("Frame")
chromaR.Size = UDim2.new(1, 0, 1, 0)
chromaR.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
chromaR.BackgroundTransparency = 1
chromaR.Parent = chromaticGui

chromaB = Instance.new("Frame")
chromaB.Size = UDim2.new(1, 0, 1, 0)
chromaB.BackgroundColor3 = Color3.fromRGB(0, 0, 255)
chromaB.BackgroundTransparency = 1
chromaB.Parent = chromaticGui

damageFlash = Instance.new("Frame")
damageFlash.Size = UDim2.new(1, 0, 1, 0)
damageFlash.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
damageFlash.BackgroundTransparency = 1
damageFlash.Parent = vignetteGui

killStreakLabel = Instance.new("TextLabel")
killStreakLabel.Size = UDim2.new(0, 500, 0, 100)
killStreakLabel.Position = UDim2.new(0.5, -250, 0.3, 0)
killStreakLabel.BackgroundTransparency = 1
killStreakLabel.Text = ""
killStreakLabel.TextColor3 = Color3.fromRGB(255, 50, 150)
killStreakLabel.Font = Enum.Font.GothamBlack
killStreakLabel.TextSize = 60
killStreakLabel.TextTransparency = 1
killStreakLabel.TextStrokeTransparency = 0
killStreakLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
killStreakLabel.Parent = killStreakGui

-- FUNKCJE POMOCNICZE
local function createCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function tween(instance, info, props)
    local activeTween = instance:FindFirstChild("AR2_ActiveTween")
    if activeTween then activeTween:Cancel() end
    local t = TweenService:Create(instance, info, props)
    t.Name = "AR2_ActiveTween"
    t.Parent = instance
    t:Play()
    t.Completed:Connect(function() t:Destroy() end)
    return t
end

-- ==========================================
-- NOWE FUNKCJE WIZUALNE
-- ==========================================

-- DAMAGE FLASH EFFECT
local function triggerDamageFlash()
    damageFlash.BackgroundTransparency = 0.7
    tween(damageFlash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})
end

-- KILL STREAK EFFECT
local function triggerKillStreak()
    killCount = killCount + 1
    local now = tick()
    if now - lastKillTime > 3 then
        killCount = 1
    end
    lastKillTime = now
    
    if killCount >= 2 then
        local streakText = ""
        local color = Color3.fromRGB(255, 50, 150)
        
        if killCount == 2 then streakText = "DOUBLE KILL!"
        elseif killCount == 3 then streakText = "TRIPLE KILL!" color = Color3.fromRGB(255, 150, 0)
        elseif killCount == 4 then streakText = "QUADRA KILL!" color = Color3.fromRGB(255, 50, 50)
        elseif killCount >= 5 then streakText = "PENTAKILL!" color = Color3.fromRGB(255, 215, 0)
        end
        
        killStreakLabel.TextColor3 = color
        killStreakLabel.Text = streakText
        killStreakLabel.TextSize = 60
        killStreakLabel.TextTransparency = 0
        
        -- Animacja wjazdu
        killStreakLabel.Position = UDim2.new(0.5, -250, 0.25, 0)
        tween(killStreakLabel, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, -250, 0.3, 0),
            TextSize = 80
        })
        
        task.delay(1.5, function()
            tween(killStreakLabel, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                TextTransparency = 1,
                Position = UDim2.new(0.5, -250, 0.25, 0)
            })
        end)
    end
    
    triggerDamageFlash()
end

-- FLOATING DAMAGE NUMBERS
local function showDamageNumber(position, damage)
    local screenPos, onScreen = camera:WorldToViewportPoint(position)
    if not onScreen then return end
    
    local gui = Instance.new("ScreenGui")
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100
    gui.Parent = playerGui
    
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 100, 0, 40)
    lbl.Position = UDim2.new(0, screenPos.X - 50, 0, screenPos.Y - 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = "-" .. damage
    lbl.TextColor3 = Color3.fromRGB(255, 50, 50)
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 30
    lbl.TextStrokeTransparency = 0
    lbl.Parent = gui
    
    tween(lbl, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, screenPos.X - 50 + math.random(-30, 30), 0, screenPos.Y - 100),
        TextTransparency = 1,
        TextStrokeTransparency = 1
    })
    
    task.delay(1.5, function() gui:Destroy() end)
end

-- ULEPSZONY HIT MARKER
local hitMarkerParts = {}
for i = 1, 8 do
    local line = Instance.new("Frame")
    line.Parent = hitMarkerGui
    line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    line.BorderSizePixel = 0
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.Visible = false
    local s = Instance.new("UIStroke")
    s.Parent = line
    s.Color = Color3.fromRGB(150, 50, 255)
    s.Thickness = 1
    table.insert(hitMarkerParts, line)
end

local function showHitMarker()
    local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
    local offsets = {
        {pos = Vector2.new(-4, -4), rot = 45, size = UDim2.new(0, 6, 0, 2)},
        {pos = Vector2.new(4, -4), rot = -45, size = UDim2.new(0, 6, 0, 2)},
        {pos = Vector2.new(-4, 4), rot = -45, size = UDim2.new(0, 6, 0, 2)},
        {pos = Vector2.new(4, 4), rot = 45, size = UDim2.new(0, 6, 0, 2)},
        {pos = Vector2.new(0, -6), rot = 0, size = UDim2.new(0, 2, 0, 4)},
        {pos = Vector2.new(0, 6), rot = 0, size = UDim2.new(0, 2, 0, 4)},
        {pos = Vector2.new(-6, 0), rot = 0, size = UDim2.new(0, 4, 0, 2)},
        {pos = Vector2.new(6, 0), rot = 0, size = UDim2.new(0, 4, 0, 2)}
    }
    
    for i, line in ipairs(hitMarkerParts) do
        line.Position = UDim2.new(0, center.X + offsets[i].pos.X, 0, center.Y + offsets[i].pos.Y)
        line.Rotation = offsets[i].rot
        line.Size = offsets[i].size
        line.Visible = true
        line.Transparency = 0
        
        tween(line, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Transparency = 1,
            Position = UDim2.new(0, center.X + offsets[i].pos.X * 3, 0, center.Y + offsets[i].pos.Y * 3)
        })
    end
    
    triggerDamageFlash()
    task.delay(0.3, function()
        for _, line in ipairs(hitMarkerParts) do line.Visible = false end
    end)
end

-- NOTIFICATIONS
local notifContainer = Instance.new("Frame")
notifContainer.Parent = notifGui
notifContainer.Size = UDim2.new(0, 280, 1, -20)
notifContainer.Position = UDim2.new(1, -290, 0, 10)
notifContainer.BackgroundTransparency = 1

local notifLayout = Instance.new("UIListLayout")
notifLayout.Parent = notifContainer
notifLayout.Padding = UDim.new(0, 8)
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom

local function showNotif(title, msg, color)
    local notif = Instance.new("Frame")
    notif.Parent = notifContainer
    notif.Size = UDim2.new(1, 0, 0, 50)
    notif.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
    notif.BackgroundTransparency = 0.1
    createCorner(notif, 8)
    
    local stroke = Instance.new("UIStroke")
    stroke.Parent = notif
    stroke.Color = color or Color3.fromRGB(150, 50, 255)
    stroke.Thickness = 2
    stroke.Transparency = 0.3
    
    local glow = Instance.new("Frame")
    glow.Parent = notif
    glow.Size = UDim2.new(0, 3, 1, 0)
    glow.BackgroundColor3 = color or Color3.fromRGB(150, 50, 255)
    glow.BorderSizePixel = 0
    
    local titleLbl = Instance.new("TextLabel")
    titleLbl.Parent = notif
    titleLbl.Size = UDim2.new(1, -15, 0, 18)
    titleLbl.Position = UDim2.new(0, 10, 0, 5)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = title
    titleLbl.TextColor3 = color or Color3.fromRGB(150, 50, 255)
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 12
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    
    local msgLbl = Instance.new("TextLabel")
    msgLbl.Parent = notif
    msgLbl.Size = UDim2.new(1, -15, 0, 22)
    msgLbl.Position = UDim2.new(0, 10, 0, 24)
    msgLbl.BackgroundTransparency = 1
    msgLbl.Text = msg
    msgLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
    msgLbl.Font = Enum.Font.GothamMedium
    msgLbl.TextSize = 12
    msgLbl.TextXAlignment = Enum.TextXAlignment.Left
    
    notif.Position = UDim2.new(1, 20, 0, 0)
    tween(notif, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)})
    
    task.delay(3, function()
        tween(notif, TweenInfo.new(0.3), {Position = UDim2.new(1, 20, 0, 0), BackgroundTransparency = 1})
        tween(stroke, TweenInfo.new(0.3), {Transparency = 1})
        tween(glow, TweenInfo.new(0.3), {BackgroundTransparency = 1})
        tween(titleLbl, TweenInfo.new(0.3), {TextTransparency = 1})
        tween(msgLbl, TweenInfo.new(0.3), {TextTransparency = 1})
        task.delay(0.3, function() notif:Destroy() end)
    end)
end

-- ARRAYLIST
local keybindContainer = Instance.new("Frame")
keybindContainer.Parent = keybindListGui
keybindContainer.Size = UDim2.new(0, 220, 0, 0)
keybindContainer.Position = UDim2.new(1, -230, 0, 10)
keybindContainer.BackgroundTransparency = 1

local kbLayout = Instance.new("UIListLayout")
kbLayout.Parent = keybindContainer
kbLayout.Padding = UDim.new(0, 3)
kbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right

local keybindUIItems = {}
local function refreshKeybindsUI()
    for _, item in pairs(keybindUIItems) do if item then item:Destroy() end end
    keybindUIItems = {}
    local count = 0
    for key, state in pairs(Settings) do
        if type(state) == "boolean" and state == true and Settings.Keybinds[key] ~= nil then
            if key ~= "TeamCheck" and key ~= "WallCheck" and key ~= "ESPRGB" and key ~= "FOVRGB" and key ~= "ESPFilled" and key ~= "VignetteShader" and key ~= "ChromaticShader" and key ~= "ThermalVision" and key ~= "NeonGlowESP" and key ~= "KillEffects" and key ~= "AnimatedCrosshair" then
                count = count + 1
                local bindName = Settings.Keybinds[key]
                local item = Instance.new("TextLabel")
                item.Parent = keybindContainer
                item.Size = UDim2.new(1, 0, 0, 20)
                item.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
                item.BackgroundTransparency = 0.2
                item.Font = Enum.Font.GothamBold
                item.TextSize = 12
                item.TextColor3 = Color3.fromRGB(240, 240, 240)
                item.TextXAlignment = Enum.TextXAlignment.Right
                item.TextYAlignment = Enum.TextYAlignment.Center
                item.Text = key .. " [" .. bindName .. "]"
                local itemStroke = Instance.new("UIStroke")
                itemStroke.Parent = item
                itemStroke.Color = Color3.fromRGB(150, 50, 255)
                itemStroke.Thickness = 1
                itemStroke.Transparency = 0.5
                keybindUIItems[key] = item
            end
        end
    end
    if count > 0 then
        keybindContainer.Visible = true
        keybindContainer.Size = UDim2.new(0, 220, 0, 20 * count + 2)
    else
        keybindContainer.Visible = false
    end
end

-- TARGET ESP 2D HUD
local targetFrame = Instance.new("Frame")
targetFrame.Parent = targetEspGui
targetFrame.Size = UDim2.new(0, 260, 0, 80)
targetFrame.Position = UDim2.new(0.5, -130, 0, 150)
targetFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
targetFrame.BackgroundTransparency = 0.1
createCorner(targetFrame, 10)
targetFrame.Visible = false
targetFrame.Active = true

local targetStroke = Instance.new("UIStroke")
targetStroke.Parent = targetFrame
targetStroke.Color = Color3.fromRGB(150, 50, 255)
targetStroke.Thickness = 2
targetStroke.Transparency = 0.3

-- Animowane narożniki HUD
for i, pos in ipairs({
    UDim2.new(0, 0, 0, 0),
    UDim2.new(1, 0, 0, 0),
    UDim2.new(0, 0, 1, 0),
    UDim2.new(1, 0, 1, 0)
}) do
    local corner = Instance.new("Frame")
    corner.Parent = targetFrame
    corner.Size = UDim2.new(0, 20, 0, 3)
    corner.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
    corner.BorderSizePixel = 0
    corner.AnchorPoint = Vector2.new(0.5, 0.5)
    corner.Position = pos
    corner.Rotation = (i-1) * 90
    
    local corner2 = Instance.new("Frame")
    corner2.Parent = targetFrame
    corner2.Size = UDim2.new(0, 3, 0, 20)
    corner2.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
    corner2.BorderSizePixel = 0
    corner2.AnchorPoint = Vector2.new(0.5, 0.5)
    corner2.Position = pos
    corner2.Rotation = (i-1) * 90
end

local tAvatar = Instance.new("ImageLabel")
tAvatar.Parent = targetFrame
tAvatar.Size = UDim2.new(0, 50, 0, 50)
tAvatar.Position = UDim2.new(0, 12, 0.5, -25)
tAvatar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
tAvatar.Image = ""
createCorner(tAvatar, 999)
local avStroke = Instance.new("UIStroke")
avStroke.Parent = tAvatar
avStroke.Color = Color3.fromRGB(150, 50, 255)
avStroke.Thickness = 2

local tStatus = Instance.new("TextLabel")
tStatus.Parent = targetFrame
tStatus.Size = UDim2.new(1, -80, 0, 18)
tStatus.Position = UDim2.new(0, 70, 0, 8)
tStatus.BackgroundTransparency = 1
tStatus.Text = "● TARGET LOCKED"
tStatus.TextColor3 = Color3.fromRGB(255, 50, 50)
tStatus.Font = Enum.Font.GothamBold
tStatus.TextSize = 11
tStatus.TextXAlignment = Enum.TextXAlignment.Left

local tName = Instance.new("TextLabel")
tName.Parent = targetFrame
tName.Size = UDim2.new(1, -80, 0, 20)
tName.Position = UDim2.new(0, 70, 0, 22)
tName.BackgroundTransparency = 1
tName.Text = "Player Name"
tName.TextColor3 = Color3.fromRGB(255, 255, 255)
tName.Font = Enum.Font.GothamBold
tName.TextSize = 15
tName.TextXAlignment = Enum.TextXAlignment.Left

local tHPText = Instance.new("TextLabel")
tHPText.Parent = targetFrame
tHPText.Size = UDim2.new(0, 50, 0, 18)
tHPText.Position = UDim2.new(1, -55, 0, 8)
tHPText.BackgroundTransparency = 1
tHPText.Text = "100HP"
tHPText.TextColor3 = Color3.fromRGB(255, 255, 255)
tHPText.Font = Enum.Font.GothamBold
tHPText.TextSize = 12
tHPText.TextXAlignment = Enum.TextXAlignment.Right

local tHPBarBg = Instance.new("Frame")
tHPBarBg.Parent = targetFrame
tHPBarBg.Size = UDim2.new(1, -90, 0, 8)
tHPBarBg.Position = UDim2.new(0, 70, 1, -18)
tHPBarBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
createCorner(tHPBarBg, 4)

local tHPBarFill = Instance.new("Frame")
tHPBarFill.Parent = tHPBarBg
tHPBarFill.Size = UDim2.new(1, 0, 1, 0)
tHPBarFill.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
createCorner(tHPBarFill, 4)

local tHPGradient = Instance.new("UIGradient")
tHPGradient.Parent = tHPBarFill
tHPGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 50)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 50)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 100))
})

-- Dragging
local tDragging, tDragInput, tDragStart, tStartPos
targetFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        tDragging = true; tDragStart = input.Position; tStartPos = targetFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then tDragging = false end
        end)
    end
end)
targetFrame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then tDragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == tDragInput and tDragging then
        local delta = input.Position - tDragStart
        targetFrame.Position = UDim2.new(tStartPos.X.Scale, tStartPos.X.Offset + delta.X, tStartPos.Y.Scale, tStartPos.Y.Offset + delta.Y)
    end
end)

-- WATERMARK
local watermark = Instance.new("Frame")
watermark.Parent = miscGui
watermark.Size = UDim2.new(0, 200, 0, 40)
watermark.Position = UDim2.new(1, -210, 0, 10)
watermark.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
watermark.BackgroundTransparency = 0.1
watermark.Active = true
createCorner(watermark, 8)

local wmStroke = Instance.new("UIStroke")
wmStroke.Parent = watermark
wmStroke.Color = Color3.fromRGB(150, 50, 255)
wmStroke.Thickness = 1.5
wmStroke.Transparency = 0.3

local wmText = Instance.new("TextLabel")
wmText.Parent = watermark
wmText.Size = UDim2.new(1, 0, 1, 0)
wmText.BackgroundTransparency = 1
wmText.Text = "AR2 | ULTRA V15.4 | 60 FPS"
wmText.TextColor3 = Color3.fromRGB(255, 255, 255)
wmText.Font = Enum.Font.Code
wmText.TextSize = 12
wmText.TextXAlignment = Enum.TextXAlignment.Center

watermark.Visible = Settings.Watermark

local frames = 0
local currentFps = 60
RunService.RenderStepped:Connect(function() frames = frames + 1 end)
task.spawn(function()
    while true do
        task.wait(1)
        currentFps = frames
        frames = 0
    end
end)
task.spawn(function()
    while true do
        task.wait(0.5)
        if Settings.Watermark then
            wmText.Text = string.format("AR2 | ULTRA | %d FPS", currentFps)
            watermark.Visible = true
        else
            watermark.Visible = false
        end
    end
end)

-- KILL AURA RANGE
kaRangePart = Instance.new("Part")
kaRangePart.Anchored = true
kaRangePart.CanCollide = false
kaRangePart.CanQuery = false
kaRangePart.Material = Enum.Material.Neon
kaRangePart.Color = Color3.fromRGB(255, 50, 50)
kaRangePart.Shape = Enum.PartType.Cylinder
kaRangePart.Size = Vector3.new(0.1, Settings.AimbotDistance * 2, Settings.AimbotDistance * 2)
kaRangePart.Transparency = 0.9
kaRangePart.Parent = Workspace
kaRangePart.CFrame = CFrame.new(0, -1000, 0)

-- SHADERS
local fbEffect = Instance.new("ColorCorrectionEffect")
fbEffect.Parent = Lighting
fbEffect.Enabled = Settings.Fullbright
fbEffect.Brightness = 0.15
fbEffect.Contrast = 0.15

local satEffect = Instance.new("ColorCorrectionEffect")
satEffect.Name = "AR2_Saturation"
satEffect.Parent = Lighting
satEffect.Saturation = 0.6
satEffect.Contrast = 0.05
satEffect.Enabled = Settings.BetterSaturation

-- ULEPSZONY CROSSHAIR (ANIMOWANY)
local chCenter = Instance.new("Frame")
chCenter.Parent = miscGui
chCenter.Size = UDim2.new(0, 4, 0, 4)
chCenter.Position = UDim2.new(0.5, -2, 0.5, -2)
chCenter.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
chCenter.BorderSizePixel = 0
chCenter.Visible = Settings.Crosshair
createCorner(chCenter, 999)

local chGlow = Instance.new("UIStroke")
chGlow.Parent = chCenter
chGlow.Color = Color3.fromRGB(255, 255, 255)
chGlow.Thickness = 1
chGlow.Transparency = 0.5

local chLines = {}
for i = 1, 4 do
    local line = Instance.new("Frame")
    line.Parent = miscGui
    line.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
    line.BorderSizePixel = 0
    line.Visible = Settings.Crosshair
    
    local lineStroke = Instance.new("UIStroke")
    lineStroke.Parent = line
    lineStroke.Color = Color3.fromRGB(255, 255, 255)
    lineStroke.Thickness = 1
    lineStroke.Transparency = 0.7
    
    table.insert(chLines, line)
end

-- Animacja crosshaira
task.spawn(function()
    while true do
        if Settings.AnimatedCrosshair and Settings.Crosshair then
            crosshairRotation = crosshairRotation + 2
            task.wait(0.016)
        else
            task.wait(0.1)
        end
    end
end)

-- Pulsowanie crosshaira
task.spawn(function()
    while true do
        if Settings.Crosshair then
            tween(chCenter, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true), {
                Size = UDim2.new(0, 6, 0, 6)
            })
        end
        task.wait(1)
    end
end)

local fovCircle = Instance.new("Frame")
fovCircle.Parent = espGui
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
fovCircle.BackgroundTransparency = 1
fovCircle.BorderSizePixel = 0
createCorner(fovCircle, 999)

local fovStroke = Instance.new("UIStroke")
fovStroke.Parent = fovCircle
fovStroke.Color = Color3.fromRGB(150, 50, 255)
fovStroke.Thickness = Settings.FOVThickness
fovStroke.Transparency = 0.8

-- MENU UI
local mainFrame = Instance.new("Frame")
mainFrame.Parent = menuGui
mainFrame.Size = UDim2.new(0, 380, 0, 560)
mainFrame.Position = UDim2.new(0.5, -190, 0.5, -280)
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
mainFrame.Active = true
createCorner(mainFrame, 10)

local mainStroke = Instance.new("UIStroke")
mainStroke.Parent = mainFrame
mainStroke.Color = Color3.fromRGB(30, 30, 35)
mainStroke.Thickness = 1.5

local header = Instance.new("Frame")
header.Parent = mainFrame
header.Size = UDim2.new(1, 0, 0, 45)
header.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
createCorner(header, 10)

local headerGrad = Instance.new("UIGradient")
headerGrad.Parent = header
headerGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 20, 24)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(40, 20, 60)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 20, 24))
})
task.spawn(function()
    while header and header.Parent do
        for i = 0, 1, 0.01 do
            headerGrad.Offset = Vector2.new(i, 0)
            task.wait(0.02)
        end
    end
end)

local headerTitle = Instance.new("TextLabel")
headerTitle.Parent = header
headerTitle.Size = UDim2.new(1, -10, 1, 0)
headerTitle.Position = UDim2.new(0, 15, 0, 0)
headerTitle.BackgroundTransparency = 1
headerTitle.Text = "⚡ AR2 HUB | ULTRA V15.4"
headerTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
headerTitle.Font = Enum.Font.GothamBold
headerTitle.TextSize = 14
headerTitle.TextXAlignment = Enum.TextXAlignment.Left

local hideHint = Instance.new("TextLabel")
hideHint.Parent = header
hideHint.Size = UDim2.new(0, 70, 1, 0)
hideHint.Position = UDim2.new(1, -75, 0, 0)
hideHint.BackgroundTransparency = 1
hideHint.Text = "[RCTRL]"
hideHint.TextColor3 = Color3.fromRGB(150, 50, 255)
hideHint.Font = Enum.Font.GothamBold
hideHint.TextSize = 12

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Parent = mainFrame
scrollFrame.Size = UDim2.new(1, 0, 1, -45)
scrollFrame.Position = UDim2.new(0, 0, 0, 45)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 3
scrollFrame.ScrollBarImageColor3 = Color3.fromRGB(150, 50, 255)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = scrollFrame
listLayout.Padding = UDim.new(0, 6)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local padding = Instance.new("UIPadding")
padding.Parent = scrollFrame
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)

local function createSection(text)
    local lbl = Instance.new("TextLabel")
    lbl.Parent = scrollFrame
    lbl.Size = UDim2.new(1, -20, 0, 25)
    lbl.BackgroundTransparency = 1
    lbl.Text = "── " .. text .. " ──"
    lbl.TextColor3 = Color3.fromRGB(150, 50, 255)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    return lbl
end

local function createToggle(text, key)
    local btn = Instance.new("TextButton")
    btn.Parent = scrollFrame
    btn.Size = UDim2.new(1, -20, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    btn.Text = ""
    btn.AutoButtonColor = false
    createCorner(btn, 6)
    
    local stroke = Instance.new("UIStroke")
    stroke.Parent = btn
    stroke.Color = Color3.fromRGB(30, 30, 35)
    stroke.Thickness = 1
    
    local statusBg = Instance.new("Frame")
    statusBg.Parent = btn
    statusBg.Size = UDim2.new(0, 28, 0, 14)
    statusBg.Position = UDim2.new(1, -38, 0.5, -7)
    statusBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    createCorner(statusBg, 999)
    
    local statusDot = Instance.new("Frame")
    statusDot.Parent = statusBg
    statusDot.Size = UDim2.new(0, 10, 0, 10)
    statusDot.Position = UDim2.new(0, 2, 0.5, -5)
    statusDot.BackgroundColor3 = Color3.fromRGB(180, 180, 180)
    createCorner(statusDot, 999)
    
    local bindBtn = Instance.new("TextButton")
    bindBtn.Parent = btn
    bindBtn.Size = UDim2.new(0, 40, 0, 18)
    bindBtn.Position = UDim2.new(1, -82, 0.5, -9)
    bindBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    bindBtn.Text = "Brak"
    bindBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
    bindBtn.Font = Enum.Font.GothamMedium
    bindBtn.TextSize = 10
    bindBtn.AutoButtonColor = false
    createCorner(bindBtn, 4)
    
    local label = Instance.new("TextLabel")
    label.Parent = btn
    label.Size = UDim2.new(1, -130, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(230, 230, 230)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    
    if Settings.Keybinds[key] then
        bindBtn.Text = Settings.Keybinds[key]
        bindBtn.TextColor3 = Color3.fromRGB(150, 50, 255)
    end
    
    btn.MouseEnter:Connect(function()
        tween(btn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(28, 28, 32)})
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(20, 20, 24)})
    end)
    
    return btn, statusBg, statusDot, label, bindBtn
end

local function createSlider(text, min, max, default, callback)
    local container = Instance.new("Frame")
    container.Parent = scrollFrame
    container.Size = UDim2.new(1, -20, 0, 45)
    container.BackgroundTransparency = 1
    
    local txt = Instance.new("TextLabel")
    txt.Parent = container
    txt.Size = UDim2.new(1, 0, 0, 16)
    txt.BackgroundTransparency = 1
    txt.Text = text .. ": " .. default
    txt.TextColor3 = Color3.fromRGB(200, 200, 210)
    txt.Font = Enum.Font.GothamMedium
    txt.TextSize = 11
    txt.TextXAlignment = Enum.TextXAlignment.Left
    
    local track = Instance.new("Frame")
    track.Parent = container
    track.Size = UDim2.new(1, 0, 0, 3)
    track.Position = UDim2.new(0, 0, 0, 28)
    track.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    createCorner(track, 999)
    
    local fill = Instance.new("Frame")
    fill.Parent = track
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
    createCorner(fill, 999)
    
    local knob = Instance.new("Frame")
    knob.Parent = track
    knob.Size = UDim2.new(0, 10, 0, 10)
    knob.Position = UDim2.new(fill.Size.X.Scale, -5, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    createCorner(knob, 999)
    
    local knobGlow = Instance.new("UIStroke")
    knobGlow.Parent = knob
    knobGlow.Color = Color3.fromRGB(150, 50, 255)
    knobGlow.Thickness = 2
    knobGlow.Transparency = 0.5
    
    local dragging = false
    local function update(inputPos)
        if not track or track.AbsoluteSize.X == 0 then return end
        local rel = inputPos.X - track.AbsolutePosition.X
        local percent = math.clamp(rel / track.AbsoluteSize.X, 0, 1)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        knob.Position = UDim2.new(percent, -5, 0.5, -5)
        local val = math.floor(min + (percent * (max - min)))
        txt.Text = text .. ": " .. val
        callback(val)
    end
    
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            update(input.Position)
        end
    end)
    track.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            update(input.Position)
        end
    end)
    return container
end

local order = 1
local function addElement(el)
    el.LayoutOrder = order
    order = order + 1
end

local UI = {}

addElement(createSection("🎯 COMBAT"))
UI.aimbotBtn, UI.aimbotStatus, UI.aimbotDot, UI.aimbotLabel, UI.aimbotBind = createToggle("Aimbot (RMB=Head | MMB=Body)", "Aimbot")
addElement(UI.aimbotBtn)
UI.legitBtn, UI.legitStatus, UI.legitDot, UI.legitLabel, UI.legitBind = createToggle("Aimbot Legit (Humanizer)", "AimbotLegit")
addElement(UI.legitBtn)
UI.sFov = createSlider("FOV Size", 50, 500, Settings.AimbotFOV, function(val) Settings.AimbotFOV = val end)
addElement(UI.sFov)
UI.sSpeedAim = createSlider("Aimbot Speed (1-10)", 1, 10, Settings.Smoothness * 10, function(val) Settings.Smoothness = val / 10 end)
addElement(UI.sSpeedAim)
UI.sDist = createSlider("Aimbot Distance", 100, 2000, Settings.AimbotDistance, function(val) Settings.AimbotDistance = val end)
addElement(UI.sDist)
UI.sPrediction = createSlider("Prediction (0-30)", 0, 30, Settings.AimbotPrediction * 100, function(val) Settings.AimbotPrediction = val / 100 end)
addElement(UI.sPrediction)

UI.kaBtn, UI.kaStatus, UI.kaDot, UI.kaLabel, UI.kaBind = createToggle("Kill Aura (20-35 CPS)", "KillAura")
addElement(UI.kaBtn)
UI.triggerBtn, UI.triggerStatus, UI.triggerDot, UI.triggerLabel, UI.triggerBind = createToggle("Triggerbot", "Triggerbot")
addElement(UI.triggerBtn)
UI.silentAimBtn, UI.silentAimStatus, UI.silentAimDot, UI.silentAimLabel, UI.silentAimBind = createToggle("Silent Aim", "SilentAim")
addElement(UI.silentAimBtn)
UI.sHitChance = createSlider("Hit Chance %", 1, 100, Settings.SilentAimHitChance, function(val) Settings.SilentAimHitChance = val end)
addElement(UI.sHitChance)
UI.bulletBtn, UI.bulletStatus, UI.bulletDot, UI.bulletLabel, UI.bulletBind = createToggle("Bullet Tracers", "BulletTracers")
addElement(UI.bulletBtn)
UI.hitboxBtn, UI.hitboxStatus, UI.hitboxDot, UI.hitboxLabel, UI.hitboxBind = createToggle("Hitbox Expander", "Hitbox")
addElement(UI.hitboxBtn)
UI.sHitbox = createSlider("Hitbox Size", 1, 10, Settings.HitboxSize, function(val) Settings.HitboxSize = val end)
addElement(UI.sHitbox)
UI.spinBtn, UI.spinStatus, UI.spinDot, UI.spinLabel, UI.spinBind = createToggle("Spin Bot", "SpinBot")
addElement(UI.spinBtn)
UI.sSpin = createSlider("Spin Speed", 1, 100, Settings.SpinSpeed, function(val) Settings.SpinSpeed = val end)
addElement(UI.sSpin)

addElement(createSection("👁️ ESP & VISUALS"))
UI.espBtn, UI.espStatus, UI.espDot, UI.espLabel, UI.espBind = createToggle("Player ESP", "ESP")
addElement(UI.espBtn)
UI.espRGBBtn, UI.espRGBStatus, UI.espRGBDot, UI.espRGBLabel, UI.espRGBBind = createToggle("ESP RGB Mode", "ESPRGB")
addElement(UI.espRGBBtn)
UI.espFillBtn, UI.espFillStatus, UI.espFillDot, UI.espFillLabel, UI.espFillBind = createToggle("ESP Filled Box", "ESPFilled")
addElement(UI.espFillBtn)
UI.tEspBtn, UI.tEspStatus, UI.tEspDot, UI.tEspLabel, UI.tEspBind = createToggle("Target ESP 3D", "TargetESP")
addElement(UI.tEspBtn)
UI.tracerMouseBtn, UI.tracerMouseStatus, UI.tracerMouseDot, UI.tracerMouseLabel, UI.tracerMouseBind = createToggle("Tracer from Mouse", "TracerFromMouse")
addElement(UI.tracerMouseBtn)
UI.chBtn, UI.chStatus, UI.chDot, UI.chLabel, UI.chBind = createToggle("Crosshair", "Crosshair")
addElement(UI.chBtn)
UI.animCrosshairBtn, UI.animCrosshairStatus, UI.animCrosshairDot, UI.animCrosshairLabel, UI.animCrosshairBind = createToggle("Animated Crosshair", "AnimatedCrosshair")
addElement(UI.animCrosshairBtn)
UI.fbBtn, UI.fbStatus, UI.fbDot, UI.fbLabel, UI.fbBind = createToggle("Fullbright", "Fullbright")
addElement(UI.fbBtn)
UI.satBtn, UI.satStatus, UI.satDot, UI.satLabel, UI.satBind = createToggle("Better Saturation", "BetterSaturation")
addElement(UI.satBtn)

addElement(createSection("🎨 SHADERS (NEW!)"))
UI.vignetteBtn, UI.vignetteStatus, UI.vignetteDot, UI.vignetteLabel, UI.vignetteBind = createToggle("Vignette Shader", "VignetteShader")
addElement(UI.vignetteBtn)
UI.sVignette = createSlider("Vignette Intensity", 0, 100, Settings.VignetteIntensity, function(val) Settings.VignetteIntensity = val end)
addElement(UI.sVignette)

UI.chromaticBtn, UI.chromaticStatus, UI.chromaticDot, UI.chromaticLabel, UI.chromaticBind = createToggle("Chromatic Aberration", "ChromaticShader")
addElement(UI.chromaticBtn)
UI.sChromatic = createSlider("Chromatic Intensity", 0, 100, Settings.ChromaticIntensity, function(val) Settings.ChromaticIntensity = val end)
addElement(UI.sChromatic)

UI.thermalBtn, UI.thermalStatus, UI.thermalDot, UI.thermalLabel, UI.thermalBind = createToggle("Thermal Vision (ESP)", "ThermalVision")
addElement(UI.thermalBtn)

UI.neonBtn, UI.neonStatus, UI.neonDot, UI.neonLabel, UI.neonBind = createToggle("Neon Glow ESP", "NeonGlowESP")
addElement(UI.neonBtn)
UI.sGlowPulse = createSlider("Glow Pulse Speed", 1, 20, Settings.GlowPulseSpeed, function(val) Settings.GlowPulseSpeed = val end)
addElement(UI.sGlowPulse)

UI.killEffectsBtn, UI.killEffectsStatus, UI.killEffectsDot, UI.killEffectsLabel, UI.killEffectsBind = createToggle("Kill Streak Effects", "KillEffects")
addElement(UI.killEffectsBtn)

addElement(createSection("🏃 MOVEMENT"))
UI.afkBtn, UI.afkStatus, UI.afkDot, UI.afkLabel, UI.afkBind = createToggle("Anti-AFK", "AntiAFK")
addElement(UI.afkBtn)
UI.noclipBtn, UI.noclipStatus, UI.noclipDot, UI.noclipLabel, UI.noclipBind = createToggle("Noclip", "Noclip")
addElement(UI.noclipBtn)
UI.nfBtn, UI.nfStatus, UI.nfDot, UI.nfLabel, UI.nfBind = createToggle("No Fall Damage", "NoFall")
addElement(UI.nfBtn)
UI.speedBtn, UI.speedStatus, UI.speedDot, UI.speedLabel, UI.speedBind = createToggle("Speed Hack", "SpeedHack")
addElement(UI.speedBtn)
UI.sSpeed = createSlider("WalkSpeed", 16, 200, Settings.WalkSpeed, function(val) Settings.WalkSpeed = val end)
addElement(UI.sSpeed)
UI.jumpBtn, UI.jumpStatus, UI.jumpDot, UI.jumpLabel, UI.jumpBind = createToggle("Jump Hack", "JumpHack")
addElement(UI.jumpBtn)
UI.sJump = createSlider("Jump Power", 20, 100, Settings.JumpPower, function(val) Settings.JumpPower = val end)
addElement(UI.sJump)
UI.tpBtn, UI.tpStatus, UI.tpDot, UI.tpLabel, UI.tpBind = createToggle("Force 3rd Person", "ForceThirdPerson")
addElement(UI.tpBtn)
UI.flBtn, UI.flStatus, UI.flDot, UI.flLabel, UI.flBind = createToggle("FreeLook (Hold V)", "FreeLook")
addElement(UI.flBtn)
UI.perfBtn, UI.perfStatus, UI.perfDot, UI.perfLabel, UI.perfBind = createToggle("Performance Boost", "PerfBoost")
addElement(UI.perfBtn)

addElement(createSection("👥 FRIENDS"))
local friendContainer = Instance.new("Frame")
friendContainer.Parent = scrollFrame
friendContainer.Size = UDim2.new(1, -20, 0, 70)
friendContainer.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
createCorner(friendContainer, 6)
addElement(friendContainer)

local friendInput = Instance.new("TextBox")
friendInput.Parent = friendContainer
friendInput.Size = UDim2.new(0.6, 0, 0, 30)
friendInput.Position = UDim2.new(0, 5, 0, 5)
friendInput.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
friendInput.Text = ""
friendInput.TextColor3 = Color3.fromRGB(255, 255, 255)
friendInput.Font = Enum.Font.GothamMedium
friendInput.TextSize = 12
friendInput.PlaceholderText = "Nick znajomego..."
friendInput.PlaceholderColor3 = Color3.fromRGB(100, 100, 100)
friendInput.TextXAlignment = Enum.TextXAlignment.Center
createCorner(friendInput, 4)

local friendBtn = Instance.new("TextButton")
friendBtn.Parent = friendContainer
friendBtn.Size = UDim2.new(0.35, 0, 0, 30)
friendBtn.Position = UDim2.new(0.65, 0, 0, 5)
friendBtn.BackgroundColor3 = Color3.fromRGB(88, 28, 135)
friendBtn.Text = "Add/Remove"
friendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
friendBtn.Font = Enum.Font.GothamBold
friendBtn.TextSize = 11
createCorner(friendBtn, 4)

local friendListLabel = Instance.new("TextLabel")
friendListLabel.Parent = friendContainer
friendListLabel.Size = UDim2.new(1, -10, 0, 20)
friendListLabel.Position = UDim2.new(0, 5, 0, 40)
friendListLabel.BackgroundTransparency = 1
friendListLabel.Text = "Znajomi: Brak"
friendListLabel.TextColor3 = Color3.fromRGB(150, 50, 255)
friendListLabel.Font = Enum.Font.GothamMedium
friendListLabel.TextSize = 11
friendListLabel.TextXAlignment = Enum.TextXAlignment.Left

local function updateFriendsListUI()
    if #Settings.Friends == 0 then
        friendListLabel.Text = "Znajomi: Brak"
    else
        friendListLabel.Text = "Znajomi: " .. table.concat(Settings.Friends, ", ")
    end
end

friendBtn.MouseButton1Click:Connect(function()
    local name = friendInput.Text
    if name ~= "" then
        local found = false
        for i, n in ipairs(Settings.Friends) do
            if n:lower() == name:lower() then
                table.remove(Settings.Friends, i)
                found = true
                break
            end
        end
        if not found then
            table.insert(Settings.Friends, name)
        end
        friendInput.Text = ""
        updateFriendsListUI()
        saveConfig()
    end
end)
updateFriendsListUI()

addElement(createSection("⚙️ MISC"))
UI.wcBtn, UI.wcStatus, UI.wcDot, UI.wcLabel, UI.wcBind = createToggle("Wall Check", "WallCheck")
addElement(UI.wcBtn)
UI.tcBtn, UI.tcStatus, UI.tcDot, UI.tcLabel, UI.tcBind = createToggle("Team Check", "TeamCheck")
addElement(UI.tcBtn)
UI.wmBtn, UI.wmStatus, UI.wmDot, UI.wmLabel, UI.wmBind = createToggle("Watermark", "Watermark")
addElement(UI.wmBtn)
UI.fovRgbBtn, UI.fovRgbStatus, UI.fovRgbDot, UI.fovRgbLabel, UI.fovRgbBind = createToggle("FOV Circle RGB", "FOVRGB")
addElement(UI.fovRgbBtn)
UI.sThick = createSlider("FOV Thickness", 1, 10, Settings.FOVThickness, function(val) Settings.FOVThickness = val end)
addElement(UI.sThick)
UI.sCamFOV = createSlider("Camera FOV", 70, 120, Settings.CamFOV, function(val) Settings.CamFOV = val; if camera then camera.FieldOfView = val end end)
addElement(UI.sCamFOV)

local function setupDefaultToggle(btn, statusBg, statusDot, label, state)
    if state then
        tween(statusBg, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(88, 28, 135)})
        tween(statusDot, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(1, -12, 0.5, -5), BackgroundColor3 = Color3.fromRGB(255, 255, 255)})
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
    else
        tween(statusBg, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(30, 30, 35)})
        tween(statusDot, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, -5), BackgroundColor3 = Color3.fromRGB(180, 180, 180)})
        label.TextColor3 = Color3.fromRGB(230, 230, 230)
    end
end

setupDefaultToggle(UI.afkBtn, UI.afkStatus, UI.afkDot, UI.afkLabel, Settings.AntiAFK)
setupDefaultToggle(UI.noclipBtn, UI.noclipStatus, UI.noclipDot, UI.noclipLabel, Settings.Noclip)
setupDefaultToggle(UI.nfBtn, UI.nfStatus, UI.nfDot, UI.nfLabel, Settings.NoFall)
setupDefaultToggle(UI.tpBtn, UI.tpStatus, UI.tpDot, UI.tpLabel, Settings.ForceThirdPerson)
setupDefaultToggle(UI.flBtn, UI.flStatus, UI.flDot, UI.flLabel, Settings.FreeLook)
setupDefaultToggle(UI.speedBtn, UI.speedStatus, UI.speedDot, UI.speedLabel, Settings.SpeedHack)
setupDefaultToggle(UI.jumpBtn, UI.jumpStatus, UI.jumpDot, UI.jumpLabel, Settings.JumpHack)
setupDefaultToggle(UI.perfBtn, UI.perfStatus, UI.perfDot, UI.perfLabel, Settings.PerfBoost)
setupDefaultToggle(UI.wmBtn, UI.wmStatus, UI.wmDot, UI.wmLabel, Settings.Watermark)
setupDefaultToggle(UI.aimbotBtn, UI.aimbotStatus, UI.aimbotDot, UI.aimbotLabel, Settings.Aimbot)
setupDefaultToggle(UI.legitBtn, UI.legitStatus, UI.legitDot, UI.legitLabel, Settings.AimbotLegit)
setupDefaultToggle(UI.satBtn, UI.satStatus, UI.satDot, UI.satLabel, Settings.BetterSaturation)
setupDefaultToggle(UI.fovRgbBtn, UI.fovRgbStatus, UI.fovRgbDot, UI.fovRgbLabel, Settings.FOVRGB)
setupDefaultToggle(UI.espBtn, UI.espStatus, UI.espDot, UI.espLabel, Settings.ESP)
setupDefaultToggle(UI.espRGBBtn, UI.espRGBStatus, UI.espRGBDot, UI.espRGBLabel, Settings.ESPRGB)
setupDefaultToggle(UI.espFillBtn, UI.espFillStatus, UI.espFillDot, UI.espFillLabel, Settings.ESPFilled)
setupDefaultToggle(UI.tEspBtn, UI.tEspStatus, UI.tEspDot, UI.tEspLabel, Settings.TargetESP)
setupDefaultToggle(UI.tracerMouseBtn, UI.tracerMouseStatus, UI.tracerMouseDot, UI.tracerMouseLabel, Settings.TracerFromMouse)
setupDefaultToggle(UI.triggerBtn, UI.triggerStatus, UI.triggerDot, UI.triggerLabel, Settings.Triggerbot)
setupDefaultToggle(UI.silentAimBtn, UI.silentAimStatus, UI.silentAimDot, UI.silentAimLabel, Settings.SilentAim)
setupDefaultToggle(UI.kaBtn, UI.kaStatus, UI.kaDot, UI.kaLabel, Settings.KillAura)
setupDefaultToggle(UI.spinBtn, UI.spinStatus, UI.spinDot, UI.spinLabel, Settings.SpinBot)
setupDefaultToggle(UI.bulletBtn, UI.bulletStatus, UI.bulletDot, UI.bulletLabel, Settings.BulletTracers)
setupDefaultToggle(UI.hitboxBtn, UI.hitboxStatus, UI.hitboxDot, UI.hitboxLabel, Settings.Hitbox)
setupDefaultToggle(UI.fbBtn, UI.fbStatus, UI.fbDot, UI.fbLabel, Settings.Fullbright)
setupDefaultToggle(UI.chBtn, UI.chStatus, UI.chDot, UI.chLabel, Settings.Crosshair)
setupDefaultToggle(UI.wcBtn, UI.wcStatus, UI.wcDot, UI.wcLabel, Settings.WallCheck)
setupDefaultToggle(UI.tcBtn, UI.tcStatus, UI.tcDot, UI.tcLabel, Settings.TeamCheck)
setupDefaultToggle(UI.animCrosshairBtn, UI.animCrosshairStatus, UI.animCrosshairDot, UI.animCrosshairLabel, Settings.AnimatedCrosshair)
setupDefaultToggle(UI.vignetteBtn, UI.vignetteStatus, UI.vignetteDot, UI.vignetteLabel, Settings.VignetteShader)
setupDefaultToggle(UI.chromaticBtn, UI.chromaticStatus, UI.chromaticDot, UI.chromaticLabel, Settings.ChromaticShader)
setupDefaultToggle(UI.thermalBtn, UI.thermalStatus, UI.thermalDot, UI.thermalLabel, Settings.ThermalVision)
setupDefaultToggle(UI.neonBtn, UI.neonStatus, UI.neonDot, UI.neonLabel, Settings.NeonGlowESP)
setupDefaultToggle(UI.killEffectsBtn, UI.killEffectsStatus, UI.killEffectsDot, UI.killEffectsLabel, Settings.KillEffects)

mainFrame.Position = UDim2.new(0.5, -190, 0.5, -200)
tween(mainFrame, TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, -190, 0.5, -280)})

local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputState == Enum.UserInputState.Begin then
        dragging = true; dragStart = input.Position; startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- LOGIKA MODUŁÓW
local antiAfkConn
local function setupAntiAFK(state)
    if antiAfkConn then antiAfkConn:Disconnect() antiAfkConn = nil end
    if state then
        antiAfkConn = player.Idled:Connect(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end
setupAntiAFK(Settings.AntiAFK)

local function setupNoclip(state)
    if noclipConnection then noclipConnection:Disconnect() noclipConnection = nil end
    if state then
        noclipConnection = RunService.Stepped:Connect(function()
            local char = player.Character
            if char then
                for _, part in pairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end)
    end
end
setupNoclip(Settings.Noclip)

local function setupNoFall(state)
    if noFallConn then noFallConn:Disconnect() noFallConn = nil end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if state and hum then
        local lastHealth = hum.Health
        noFallConn = hum.StateChanged:Connect(function(old, new)
            if new == Enum.HumanoidStateType.Landed and old == Enum.HumanoidStateType.Freefall then
                task.spawn(function()
                    if hum.Health < lastHealth then
                        hum.Health = lastHealth
                    end
                end)
            end
            lastHealth = hum.Health
        end)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
    elseif hum then
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
    end
end

local function setupPerfBoost(state)
    if state then
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        Lighting.Brightness = 2
        pcall(function() setfpscap(999) end)
        pcall(function() settings().Rendering.QualityLevel = 1 end)
        task.spawn(function()
            optimizationRunning = true
            if Terrain then
                Terrain.WaterWaveSize = 0
                Terrain.WaterWaveSpeed = 0
            end
            for _, v in pairs(Workspace:GetDescendants()) do
                if not optimizationRunning then break end
                if v:IsA("BasePart") then
                    v.CastShadow = false
                    v.Material = Enum.Material.Plastic
                elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then
                    v.Enabled = false
                end
                task.wait(0.001)
            end
        end)
    else
        optimizationRunning = false
        Lighting.GlobalShadows = true
        Lighting.FogEnd = 100000
        Lighting.Brightness = 1
        pcall(function() setfpscap(60) end)
        pcall(function() settings().Rendering.QualityLevel = 3 end)
    end
end
setupPerfBoost(Settings.PerfBoost)

task.spawn(function()
    while true do
        task.wait(0.2)
        local char = player.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                if not char:GetAttribute("AR2_OrigJumpSet") then
                    char:SetAttribute("AR2_OrigJumpPower", hum.JumpPower)
                    char:SetAttribute("AR2_OrigJumpHeight", hum.JumpHeight)
                    char:SetAttribute("AR2_OrigUseJumpPower", hum.UseJumpPower)
                    char:SetAttribute("AR2_OrigWalkSpeed", hum.WalkSpeed)
                    char:SetAttribute("AR2_OrigJumpSet", true)
                end
                if Settings.SpeedHack then
                    if hum.WalkSpeed ~= Settings.WalkSpeed then hum.WalkSpeed = Settings.WalkSpeed end
                else
                    local origSpeed = char:GetAttribute("AR2_OrigWalkSpeed")
                    if origSpeed and hum.WalkSpeed ~= origSpeed then hum.WalkSpeed = origSpeed end
                end
                if Settings.JumpHack then
                    hum.UseJumpPower = true
                    if hum.JumpPower ~= Settings.JumpPower then hum.JumpPower = Settings.JumpPower end
                else
                    local origUseJP = char:GetAttribute("AR2_OrigUseJumpPower")
                    if origUseJP ~= nil then
                        if origUseJP then
                            hum.UseJumpPower = true
                            local origJP = char:GetAttribute("AR2_OrigJumpPower")
                            if hum.JumpPower ~= origJP then hum.JumpPower = origJP end
                        else
                            hum.UseJumpPower = false
                            local origJH = char:GetAttribute("AR2_OrigJumpHeight")
                            if hum.JumpHeight ~= origJH then hum.JumpHeight = origJH end
                        end
                    end
                end
            end
        end
        if Settings.ForceThirdPerson then
            player.CameraMode = Enum.CameraMode.Classic
            player.CameraMaxZoomDistance = 128
            player.CameraMinZoomDistance = 0.5
        end
    end
end)

-- TEAM CHECK & FRIEND CHECK
local function isFriend(plr)
    if not plr then return false end
    for _, name in ipairs(Settings.Friends) do
        if name:lower() == plr.Name:lower() or name:lower() == plr.DisplayName:lower() then
            return true
        end
    end
    return false
end

local function isTeammate(plr)
    if not Settings.TeamCheck then return false end
    if not plr or plr == player then return true end
    if plr.Team and player.Team and plr.Team == player.Team and plr.Team.Name ~= "Neutral" then
        return true
    end
    local pAttr = player:GetAttribute("Team") or player:GetAttribute("TeamId")
    local tAttr = plr:GetAttribute("Team") or plr:GetAttribute("TeamId")
    if pAttr ~= nil and tAttr ~= nil and pAttr == tAttr and pAttr ~= "" then
        return true
    end
    return false
end

local function shouldIgnore(plr)
    return isTeammate(plr) or isFriend(plr)
end

-- AIMBOT LOGIC
local function isPartVisible(targetPart)
    if not Settings.WallCheck then return true end
    if not camera then camera = Workspace.CurrentCamera end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {player.Character, targetPart.Parent}
    local origin = camera.CFrame.Position
    local dir = (targetPart.Position - origin)
    local hit = Workspace:Raycast(origin, dir.Unit * (dir.Magnitude + 1), params)
    return hit == nil
end

local function getBestVisiblePart(char, mode)
    if not char then return nil end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return nil end
    local rootPart = char:FindFirstChild("HumanoidRootPart")
    if not rootPart or rootPart.Anchored then return nil end
    local partsToCheck = {}
    if mode == "Head" then
        partsToCheck = {char:FindFirstChild("Head"), char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"), rootPart}
    else
        partsToCheck = {char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"), char:FindFirstChild("Head"), rootPart}
    end
    for _, part in ipairs(partsToCheck) do
        if part and part:IsA("BasePart") then
            if isPartVisible(part) then return part end
        end
    end
    return nil
end

local function getPredictedPosition(targetPart)
    local vel = targetPart.AssemblyLinearVelocity
    if vel.Magnitude > 1 then
        local ping = 0
        pcall(function() ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        local pingSec = ping / 1000
        local predictionTime = Settings.AimbotPrediction + (pingSec * 0.5)
        return targetPart.Position + (vel * predictionTime)
    end
    return targetPart.Position
end

local function getBestTarget(mode)
    if not camera then camera = Workspace.CurrentCamera end
    local localChar = player.Character
    if not localChar or not camera then return nil end
    local localRoot = localChar:FindFirstChild("HumanoidRootPart")
    if not localRoot then return nil end
    
    local mousePos = UserInputService:GetMouseLocation()
    local bestDist2D = Settings.AimbotFOV
    local bestPart, bestChar = nil, nil
    
    local function checkChar(char)
        local hum = char:FindFirstChildOfClass("Humanoid")
        local root = char:FindFirstChild("HumanoidRootPart")
        if not (hum and hum.Health > 0 and root and not root.Anchored) then return end
        local dist3D = (root.Position - localRoot.Position).Magnitude
        if dist3D > Settings.AimbotDistance then return end
        
        local visiblePart = getBestVisiblePart(char, mode)
        if visiblePart then
            local predictedPos = getPredictedPosition(visiblePart)
            local screenPos = camera:WorldToViewportPoint(predictedPos)
            if screenPos.Z > 0 then
                local viewportMouse = mousePos - Vector2.new(0, guiInset)
                local screenPos2D = Vector2.new(screenPos.X, screenPos.Y)
                local dist2D = (screenPos2D - viewportMouse).Magnitude
                if dist2D < bestDist2D then
                    bestDist2D = dist2D
                    bestPart = visiblePart
                    bestChar = char
                end
            end
        end
    end
    
    if lockedTarget and lockedTarget.Parent then
        local plr = Players:GetPlayerFromCharacter(lockedTarget)
        if plr and not shouldIgnore(plr) then
            checkChar(lockedTarget)
            if bestPart then return bestPart end
        end
    end
    lockedTarget = nil
    
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= player and not shouldIgnore(plr) and plr.Character then
            checkChar(plr.Character)
        end
    end
    if bestChar then lockedTarget = bestChar end
    return bestPart
end

-- NAPRAWIONE TRACERS - Startują z pozycji broni/ramienia
local function drawBulletTracer(startPos, endPos)
    local distance = (startPos - endPos).Magnitude
    if distance < 0.1 then return end
    
    -- Oblicz pozycję startu z offsetem ramienia
    local camCF = camera.CFrame
    local gunWorldPos = camCF:PointToWorldSpace(gunOffset)
    
    -- Główny tracer (neonowy)
    local tracerPart = Instance.new("Part")
    tracerPart.Anchored = true
    tracerPart.CanCollide = false
    tracerPart.CanQuery = false
    tracerPart.Material = Enum.Material.Neon
    tracerPart.Color = Color3.fromRGB(150, 50, 255)
    tracerPart.Transparency = 0
    tracerPart.Size = Vector3.new(0.2, 0.2, distance)
    tracerPart.CFrame = CFrame.lookAt(gunWorldPos, endPos) * CFrame.new(0, 0, -distance / 2)
    tracerPart.Parent = Workspace
    
    -- Glow tracer (większy, przezroczysty)
    local glowTracer = Instance.new("Part")
    glowTracer.Anchored = true
    glowTracer.CanCollide = false
    glowTracer.CanQuery = false
    glowTracer.Material = Enum.Material.Neon
    glowTracer.Color = Color3.fromRGB(200, 100, 255)
    glowTracer.Transparency = 0.7
    glowTracer.Size = Vector3.new(0.5, 0.5, distance)
    glowTracer.CFrame = tracerPart.CFrame
    glowTracer.Parent = Workspace
    
    tween(tracerPart, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1, Size = Vector3.new(0.05, 0.05, distance)})
    tween(glowTracer, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1})
    Debris:AddItem(tracerPart, 0.4)
    Debris:AddItem(glowTracer, 0.4)
    
    -- Efekt uderzenia na końcu
    local impactPart = Instance.new("Part")
    impactPart.Anchored = true
    impactPart.CanCollide = false
    impactPart.CanQuery = false
    impactPart.Material = Enum.Material.Neon
    impactPart.Color = Color3.fromRGB(255, 255, 255)
    impactPart.Shape = Enum.PartType.Ball
    impactPart.Size = Vector3.new(0.3, 0.3, 0.3)
    impactPart.Position = endPos
    impactPart.Parent = Workspace
    
    tween(impactPart, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Transparency = 1,
        Size = Vector3.new(1, 1, 1)
    })
    Debris:AddItem(impactPart, 0.4)
end

local function fireWeapon(targetPos)
    local localChar = player.Character
    if not localChar then return end
    local tool = localChar:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
    else
        if mouse1click then pcall(mouse1click) end
    end
    if targetPos then showHitMarker() end
end

local function getKillAuraTarget()
    local localChar = player.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    if not localRoot then return nil end
    local closestDist = Settings.AimbotDistance
    local kaTarget = nil
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= player and not shouldIgnore(plr) and plr.Character then
            local char = plr.Character
            local root = char:FindFirstChild("HumanoidRootPart")
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if root and humanoid and humanoid.Health > 0 and not root.Anchored then
                local dist3D = (root.Position - localRoot.Position).Magnitude
                if dist3D <= closestDist then
                    local visPart = getBestVisiblePart(char, "Head")
                    if visPart then
                        closestDist = dist3D
                        kaTarget = visPart
                    end
                end
            end
        end
    end
    return kaTarget
end

local function isTargetValid(targetPart)
    if not targetPart or not targetPart.Parent then return false end
    local char = targetPart.Parent
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    local localChar = player.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    local plr = Players:GetPlayerFromCharacter(char)
    if plr and shouldIgnore(plr) then return false end
    if hum and hum.Health > 0 and root and localRoot then
        local dist3D = (root.Position - localRoot.Position).Magnitude
        if dist3D <= Settings.AimbotDistance and isPartVisible(targetPart) then
            return true
        end
    end
    return false
end

local function calculateRotationTicks(targetPos, currentCF)
    local lookDir = currentCF.LookVector
    local toTarget = (targetPos - currentCF.Position).Unit
    local angle = math.acos(math.clamp(lookDir:Dot(toTarget), -1, 1))
    local speedPerTick = Settings.Smoothness * 2.5
    return math.max(1, math.ceil(angle / speedPerTick))
end

-- ESP RENDERING Z THERMAL VISION I NEON GLOW
local espObjects = {}
local function clearESPForChar(char)
    if espObjects[char] then
        local data = espObjects[char]
        if data.Highlight then data.Highlight:Destroy() end
        if data.Container then data.Container:Destroy() end
        if data.GlowPart then data.GlowPart:Destroy() end
        espObjects[char] = nil
    end
end

local function createCornerBox(parent)
    local c = Instance.new("Frame")
    c.Parent = parent
    c.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    c.BorderSizePixel = 0
    local cStroke = Instance.new("UIStroke")
    cStroke.Parent = c
    cStroke.Color = Color3.fromRGB(0, 0, 0)
    cStroke.Thickness = 1
    cStroke.Transparency = 0.2
    return c
end

local function applyESP(targetPlayer, char)
    if espObjects[char] or not char or not char.Parent then return end
    
    local highlight = Instance.new("Highlight")
    highlight.Parent = char
    highlight.FillTransparency = 0.6
    highlight.OutlineTransparency = 0
    highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    
    local container = Instance.new("Frame")
    container.Parent = espGui
    container.BackgroundTransparency = 1
    container.Visible = false
    
    local corners = {
        createCornerBox(container), createCornerBox(container), createCornerBox(container), createCornerBox(container),
        createCornerBox(container), createCornerBox(container), createCornerBox(container), createCornerBox(container)
    }
    
    local filledBox = Instance.new("Frame")
    filledBox.Parent = container
    filledBox.BackgroundTransparency = 0.85
    filledBox.Visible = Settings.ESPFilled
    
    local tracer = Instance.new("Frame")
    tracer.Parent = container
    tracer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    tracer.BorderSizePixel = 0
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.Visible = false
    
    local hpBg = Instance.new("Frame")
    hpBg.Parent = container
    hpBg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    hpBg.BackgroundTransparency = 0.2
    createCorner(hpBg, 2)
    
    local hpFill = Instance.new("Frame")
    hpFill.Parent = hpBg
    hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
    createCorner(hpFill, 2)
    
    local hpGrad = Instance.new("UIGradient")
    hpGrad.Parent = hpFill
    hpGrad.Rotation = 90
    hpGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 50)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 100))
    })
    
    local function createLabel(yPos, color, size)
        local lbl = Instance.new("TextLabel")
        lbl.Parent = container
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, 0, 0, 15)
        lbl.Position = UDim2.new(0, 0, 0, yPos)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = size or 13
        lbl.TextColor3 = color
        lbl.TextStrokeTransparency = 0
        lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        return lbl
    end
    
    espObjects[char] = {
        Highlight = highlight,
        Container = container,
        Corners = corners,
        FilledBox = filledBox,
        Tracer = tracer,
        HpBg = hpBg,
        HpFill = hpFill,
        NameLabel = createLabel(-30, Color3.fromRGB(255, 255, 255)),
        DistLabel = createLabel(0, Color3.fromRGB(200, 200, 200)),
        HPNumLabel = createLabel(-15, Color3.fromRGB(255, 255, 255), 12),
        Player = targetPlayer
    }
end

local function refreshESP()
    if not Settings.ESP then return end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and p.Character and not espObjects[p.Character] then
            applyESP(p, p.Character)
        end
    end
end

task.spawn(function()
    while true do
        task.wait(1)
        refreshESP()
    end
end)

local toRemove = {}
RunService.RenderStepped:Connect(function()
    if isFlicking then return end
    if not camera then camera = Workspace.CurrentCamera end
    if not camera then return end
    
    table.clear(toRemove)
    for char, _ in pairs(espObjects) do
        if not char or not char.Parent then table.insert(toRemove, char) end
    end
    for _, char in ipairs(toRemove) do clearESPForChar(char) end
    
    if not Settings.ESP then return end
    local localChar = player.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    if not localRoot then return end
    
    local localPos = localRoot.Position
    local viewportSize = camera.ViewportSize
    local centerBottom = Vector2.new(viewportSize.X * 0.5, viewportSize.Y)
    local currentColor = Color3.fromRGB(150, 50, 255)
    if Settings.ESPRGB then currentColor = Color3.fromHSV(tick() % 5 / 5, 1, 1) end
    
    -- THERMAL VISION COLOR CALC
    local function getThermalColor(health, maxHealth, distance)
        local hpRatio = health / maxHealth
        local distRatio = math.clamp(distance / 200, 0, 1)
        
        -- Hot (red/yellow) for close/high HP, Cool (blue/purple) for far/low HP
        local hotColor = Color3.fromRGB(255, 100, 50)
        local warmColor = Color3.fromRGB(255, 200, 50)
        local coolColor = Color3.fromRGB(50, 100, 255)
        
        if hpRatio > 0.7 then
            return hotColor:Lerp(warmColor, distRatio)
        else
            return warmColor:Lerp(coolColor, 1 - hpRatio)
        end
    end
    
    for char, data in pairs(espObjects) do
        if char and char.Parent then
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            local rootPart = char:FindFirstChild("HumanoidRootPart")
            local head = char:FindFirstChild("Head")
            if humanoid and humanoid.Health > 0 and rootPart and head then
                local distance = (rootPart.Position - localPos).Magnitude
                local isTeammateVar = isTeammate(data.Player)
                local isFriendVar = isFriend(data.Player)
                local isVis = isPartVisible(head) or isPartVisible(rootPart)
                
                if distance <= 12000 then
                    local screenPosRoot = camera:WorldToViewportPoint(rootPart.Position)
                    local screenPosHead = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1, 0))
                    local screenPosLegs = camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0))
                    if screenPosRoot.Z > 0 then
                        local minY = screenPosHead.Y
                        local maxY = screenPosLegs.Y
                        local height = maxY - minY
                        local width = height * 0.45
                        local minX = screenPosRoot.X - width * 0.5
                        local maxX = minX + width
                        
                        local boxColor = Color3.fromRGB(200, 200, 200)
                        
                        if Settings.ThermalVision then
                            boxColor = getThermalColor(humanoid.Health, humanoid.MaxHealth, distance)
                        elseif isFriendVar then
                            boxColor = Color3.fromRGB(0, 255, 100)
                        elseif isTeammateVar then
                            boxColor = Color3.fromRGB(0, 150, 255)
                        elseif isVis then
                            boxColor = Color3.fromRGB(150, 50, 255)
                            if Settings.ESPRGB then boxColor = currentColor end
                        end
                        
                        -- NEON GLOW EFFECT
                        if Settings.NeonGlowESP and isVis then
                            local pulse = (math.sin(tick() * Settings.GlowPulseSpeed) + 1) / 2
                            local glowColor = boxColor:Lerp(Color3.fromRGB(255, 255, 255), pulse * 0.5)
                            data.Highlight.FillColor = glowColor
                            data.Highlight.FillTransparency = 0.3 + pulse * 0.3
                            data.Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                            data.Highlight.OutlineTransparency = 0.2
                        else
                            data.Highlight.FillColor = boxColor
                            data.Highlight.FillTransparency = 0.6
                            data.Highlight.OutlineColor = isVis and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
                            data.Highlight.OutlineTransparency = 0
                        end
                        
                        local alpha = 1
                        local cornerLen = math.min(width, height) * 0.3
                        local thick = 2
                        
                        local textScale = math.clamp(width / 50, 8, 14)
                        data.NameLabel.TextSize = textScale
                        data.DistLabel.TextSize = textScale - 1
                        data.HPNumLabel.TextSize = textScale - 2
                        
                        data.FilledBox.Size = UDim2.new(0, width, 0, height)
                        data.FilledBox.Position = UDim2.new(0, minX, 0, minY)
                        data.FilledBox.BackgroundColor3 = boxColor
                        data.FilledBox.BackgroundTransparency = Settings.ESPFilled and 0.85 or 1
                        data.FilledBox.Visible = true
                        
                        local c = data.Corners
                        for i = 1, 8 do
                            c[i].BackgroundColor3 = boxColor
                            c[i].BackgroundTransparency = 1 - alpha
                        end
                        
                        c[1].Size = UDim2.new(0, cornerLen, 0, thick); c[1].Position = UDim2.new(0, minX, 0, minY)
                        c[2].Size = UDim2.new(0, thick, 0, cornerLen); c[2].Position = UDim2.new(0, minX, 0, minY)
                        c[3].Size = UDim2.new(0, cornerLen, 0, thick); c[3].Position = UDim2.new(0, maxX - cornerLen, 0, minY)
                        c[4].Size = UDim2.new(0, thick, 0, cornerLen); c[4].Position = UDim2.new(0, maxX - thick, 0, minY)
                        c[5].Size = UDim2.new(0, cornerLen, 0, thick); c[5].Position = UDim2.new(0, minX, 0, maxY - thick)
                        c[6].Size = UDim2.new(0, thick, 0, cornerLen); c[6].Position = UDim2.new(0, minX, 0, maxY - cornerLen)
                        c[7].Size = UDim2.new(0, cornerLen, 0, thick); c[7].Position = UDim2.new(0, maxX - cornerLen, 0, maxY - thick)
                        c[8].Size = UDim2.new(0, thick, 0, cornerLen); c[8].Position = UDim2.new(0, maxX - thick, 0, maxY - cornerLen)
                        
                        local hpPercent = humanoid.Health / humanoid.MaxHealth
                        data.HpBg.Size = UDim2.new(0, 4, 0, height)
                        data.HpBg.Position = UDim2.new(0, minX - 8, 0, minY)
                        data.HpFill.Size = UDim2.new(1, 0, hpPercent, 0)
                        data.HpFill.Position = UDim2.new(0, 0, 1 - hpPercent, 0)
                        
                        data.HPNumLabel.Text = math.floor(humanoid.Health) .. "/" .. math.floor(humanoid.MaxHealth)
                        data.HPNumLabel.Position = UDim2.new(0, minX, 0, minY - 15)
                        data.HPNumLabel.TextTransparency = 1 - alpha
                        
                        data.NameLabel.Position = UDim2.new(0, minX, 0, minY - 30)
                        data.NameLabel.Size = UDim2.new(0, width, 0, 15)
                        data.NameLabel.Text = char.Name
                        data.NameLabel.TextTransparency = 1 - alpha
                        
                        data.DistLabel.Position = UDim2.new(0, minX, 0, maxY + 3)
                        data.DistLabel.Size = UDim2.new(0, width, 0, 15)
                        data.DistLabel.Text = "[" .. math.floor(distance) .. "m]"
                        data.DistLabel.TextTransparency = 1 - alpha
                        
                        data.Container.Visible = true
                        if distance <= 500 then
                            local targetPos2D = Vector2.new(screenPosRoot.X, screenPosRoot.Y)
                            local mouseViewport = UserInputService:GetMouseLocation() - Vector2.new(0, guiInset)
                            local originPos = Settings.TracerFromMouse and mouseViewport or centerBottom
                            local dist2D = (targetPos2D - originPos).Magnitude
                            local angle = math.deg(math.atan2(targetPos2D.Y - originPos.Y, targetPos2D.X - originPos.X))
                            data.Tracer.Size = UDim2.new(0, dist2D, 0, 1)
                            data.Tracer.Position = UDim2.new(0, (originPos.X + targetPos2D.X) * 0.5, 0, (originPos.Y + targetPos2D.Y) * 0.5)
                            data.Tracer.Rotation = angle
                            data.Tracer.BackgroundColor3 = boxColor
                            data.Tracer.BackgroundTransparency = 1 - alpha
                            data.Tracer.Visible = true
                        else data.Tracer.Visible = false end
                    else data.Container.Visible = false; data.Tracer.Visible = false end
                else data.Container.Visible = false; data.Tracer.Visible = false end
            else data.Container.Visible = false; data.Tracer.Visible = false end
        end
    end
end)

local function setupPlayer(plr)
    plr.CharacterRemoving:Connect(function(char) clearESPForChar(char) end)
    plr.CharacterAdded:Connect(function(char)
        task.wait(0.5)
        if Settings.ESP and plr.Character == char and not espObjects[char] then applyESP(plr, char) end
    end)
    if plr.Character then
        task.wait(0.5)
        if Settings.ESP and not espObjects[plr.Character] then applyESP(plr, plr.Character) end
    end
end

local function setupLocalPlayer(plr)
    plr.CharacterAdded:Connect(function(char)
        task.wait(0.5)
        setupNoFall(Settings.NoFall)
    end)
    if plr.Character then
        task.wait(0.5)
        setupNoFall(Settings.NoFall)
    end
end

for _, p in pairs(Players:GetPlayers()) do
    if p ~= player then
        setupPlayer(p)
    else
        setupLocalPlayer(p)
    end
end
Players.PlayerAdded:Connect(function(plr)
    if plr == player then setupLocalPlayer(plr) else setupPlayer(plr) end
end)
Players.PlayerRemoving:Connect(function(plr) if plr.Character then clearESPForChar(plr.Character) end end)

local function animateToggle(statusBg, statusDot, state)
    if state then
        tween(statusBg, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(88, 28, 135)})
        tween(statusDot, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(1, -12, 0.5, -5), BackgroundColor3 = Color3.fromRGB(255, 255, 255)})
    else
        tween(statusBg, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(30, 30, 35)})
        tween(statusDot, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, -5), BackgroundColor3 = Color3.fromRGB(180, 180, 180)})
    end
end

local toggles = {
    {btn = UI.afkBtn, status = UI.afkStatus, dot = UI.afkDot, label = UI.afkLabel, bind = UI.afkBind, key = "AntiAFK", extra = function(state) setupAntiAFK(state) end},
    {btn = UI.noclipBtn, status = UI.noclipStatus, dot = UI.noclipDot, label = UI.noclipLabel, bind = UI.noclipBind, key = "Noclip", extra = function(state) setupNoclip(state) end},
    {btn = UI.nfBtn, status = UI.nfStatus, dot = UI.nfDot, label = UI.nfLabel, bind = UI.nfBind, key = "NoFall", extra = function(state) setupNoFall(state) end},
    {btn = UI.tpBtn, status = UI.tpStatus, dot = UI.tpDot, label = UI.tpLabel, bind = UI.tpBind, key = "ForceThirdPerson"},
    {btn = UI.flBtn, status = UI.flStatus, dot = UI.flDot, label = UI.flLabel, bind = UI.flBind, key = "FreeLook"},
    {btn = UI.speedBtn, status = UI.speedStatus, dot = UI.speedDot, label = UI.speedLabel, bind = UI.speedBind, key = "SpeedHack"},
    {btn = UI.jumpBtn, status = UI.jumpStatus, dot = UI.jumpDot, label = UI.jumpLabel, bind = UI.jumpBind, key = "JumpHack"},
    {btn = UI.perfBtn, status = UI.perfStatus, dot = UI.perfDot, label = UI.perfLabel, bind = UI.perfBind, key = "PerfBoost", extra = function(state) setupPerfBoost(state) end},
    {btn = UI.wmBtn, status = UI.wmStatus, dot = UI.wmDot, label = UI.wmLabel, bind = UI.wmBind, key = "Watermark"},
    {btn = UI.satBtn, status = UI.satStatus, dot = UI.satDot, label = UI.satLabel, bind = UI.satBind, key = "BetterSaturation", extra = function(state) satEffect.Enabled = state end},
    {btn = UI.espBtn, status = UI.espStatus, dot = UI.espDot, label = UI.espLabel, bind = UI.espBind, key = "ESP", extra = function(state)
        if state then refreshESP() else for char, _ in pairs(espObjects) do clearESPForChar(char) end end
    end},
    {btn = UI.espRGBBtn, status = UI.espRGBStatus, dot = UI.espRGBDot, label = UI.espRGBLabel, bind = UI.espRGBBind, key = "ESPRGB"},
    {btn = UI.espFillBtn, status = UI.espFillStatus, dot = UI.espFillDot, label = UI.espFillLabel, bind = UI.espFillBind, key = "ESPFilled"},
    {btn = UI.tEspBtn, status = UI.tEspStatus, dot = UI.tEspDot, label = UI.tEspLabel, bind = UI.tEspBind, key = "TargetESP"},
    {btn = UI.tracerMouseBtn, status = UI.tracerMouseStatus, dot = UI.tracerMouseDot, label = UI.tracerMouseLabel, bind = UI.tracerMouseBind, key = "TracerFromMouse"},
    {btn = UI.aimbotBtn, status = UI.aimbotStatus, dot = UI.aimbotDot, label = UI.aimbotLabel, bind = UI.aimbotBind, key = "Aimbot"},
    {btn = UI.legitBtn, status = UI.legitStatus, dot = UI.legitDot, label = UI.legitLabel, bind = UI.legitBind, key = "AimbotLegit"},
    {btn = UI.fovRgbBtn, status = UI.fovRgbStatus, dot = UI.fovRgbDot, label = UI.fovRgbLabel, bind = UI.fovRgbBind, key = "FOVRGB"},
    {btn = UI.spinBtn, status = UI.spinStatus, dot = UI.spinDot, label = UI.spinLabel, bind = UI.spinBind, key = "SpinBot"},
    {btn = UI.hitboxBtn, status = UI.hitboxStatus, dot = UI.hitboxDot, label = UI.hitboxLabel, bind = UI.hitboxBind, key = "Hitbox", extra = function(state)
        if not state then
            for _, p in pairs(Players:GetPlayers()) do
                if p.Character then
                    for _, part in pairs(p.Character:GetChildren()) do
                        if part:IsA("BasePart") and part:FindFirstChild("OriginalSize") then
                            part.Size = part.OriginalSize.Value
                            part.Transparency = part.OriginalTransparency.Value
                        end
                    end
                end
            end
        end
    end},
    {btn = UI.fbBtn, status = UI.fbStatus, dot = UI.fbDot, label = UI.fbLabel, bind = UI.fbBind, key = "Fullbright", extra = function(state) fbEffect.Enabled = state end},
    {btn = UI.chBtn, status = UI.chStatus, dot = UI.chDot, label = UI.chLabel, bind = UI.chBind, key = "Crosshair", extra = function(state)
        chCenter.Visible = state
        for _, line in pairs(chLines) do line.Visible = state end
    end},
    {btn = UI.wcBtn, status = UI.wcStatus, dot = UI.wcDot, label = UI.wcLabel, bind = UI.wcBind, key = "WallCheck"},
    {btn = UI.tcBtn, status = UI.tcStatus, dot = UI.tcDot, label = UI.tcLabel, bind = UI.tcBind, key = "TeamCheck"},
    {btn = UI.triggerBtn, status = UI.triggerStatus, dot = UI.triggerDot, label = UI.triggerLabel, bind = UI.triggerBind, key = "Triggerbot"},
    {btn = UI.silentAimBtn, status = UI.silentAimStatus, dot = UI.silentAimDot, label = UI.silentAimLabel, bind = UI.silentAimBind, key = "SilentAim"},
    {btn = UI.kaBtn, status = UI.kaStatus, dot = UI.kaDot, label = UI.kaLabel, bind = UI.kaBind, key = "KillAura"},
    {btn = UI.bulletBtn, status = UI.bulletStatus, dot = UI.bulletDot, label = UI.bulletLabel, bind = UI.bulletBind, key = "BulletTracers"},
    {btn = UI.animCrosshairBtn, status = UI.animCrosshairStatus, dot = UI.animCrosshairDot, label = UI.animCrosshairLabel, bind = UI.animCrosshairBind, key = "AnimatedCrosshair"},
    {btn = UI.vignetteBtn, status = UI.vignetteStatus, dot = UI.vignetteDot, label = UI.vignetteLabel, bind = UI.vignetteBind, key = "VignetteShader"},
    {btn = UI.chromaticBtn, status = UI.chromaticStatus, dot = UI.chromaticDot, label = UI.chromaticLabel, bind = UI.chromaticBind, key = "ChromaticShader"},
    {btn = UI.thermalBtn, status = UI.thermalStatus, dot = UI.thermalDot, label = UI.thermalLabel, bind = UI.thermalBind, key = "ThermalVision"},
    {btn = UI.neonBtn, status = UI.neonStatus, dot = UI.neonDot, label = UI.neonLabel, bind = UI.neonBind, key = "NeonGlowESP"},
    {btn = UI.killEffectsBtn, status = UI.killEffectsStatus, dot = UI.killEffectsDot, label = UI.killEffectsLabel, bind = UI.killEffectsBind, key = "KillEffects"}
}

local function doToggle(key)
    for _, t in pairs(toggles) do
        if t.key == key then
            Settings[key] = not Settings[key]
            animateToggle(t.status, t.dot, Settings[key])
            t.label.TextColor3 = Settings[key] and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(230, 230, 230)
            if t.extra then t.extra(Settings[key]) end
            saveConfig()
            refreshKeybindsUI()
            
            local color = Settings[key] and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(255, 50, 50)
            local msg = Settings[key] and "Włączony" or "Wyłączony"
            showNotif("⚡ " .. key, msg, color)
            break
        end
    end
end

for _, t in pairs(toggles) do
    t.btn.MouseButton1Click:Connect(function() doToggle(t.key) end)
    t.bind.MouseButton1Click:Connect(function()
        t.bind.Text = "..."
        t.bind.TextColor3 = Color3.fromRGB(150, 50, 255)
        listeningForBind = t.key
        listeningBtn = t.bind
    end)
end

task.spawn(function()
    while true do
        task.wait(5)
        saveConfig()
    end
end)

-- 3D TARGET ESP
local ghostHighlight = nil
local holoRing = Instance.new("Part")
holoRing.Anchored = true
holoRing.CanCollide = false
holoRing.CanQuery = false
holoRing.Material = Enum.Material.Neon
holoRing.Color = Color3.fromRGB(150, 50, 255)
holoRing.Shape = Enum.PartType.Cylinder
holoRing.Size = Vector3.new(0.1, 6, 6)
holoRing.Transparency = 0.5
holoRing.Parent = nil

local holoBeam = Instance.new("Part")
holoBeam.Anchored = true
holoBeam.CanCollide = false
holoBeam.CanQuery = false
holoBeam.Material = Enum.Material.Neon
holoBeam.Color = Color3.fromRGB(150, 50, 255)
holoBeam.Size = Vector3.new(0.2, 20, 0.2)
holoBeam.Transparency = 0.7
holoBeam.Parent = nil

RunService.Heartbeat:Connect(function()
    if isFlicking then return end
    local localChar = player.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    local hum = localChar and localChar:FindFirstChildOfClass("Humanoid")
    if hum then
        if isFreeLooking and Settings.FreeLook then hum.AutoRotate = false else hum.AutoRotate = true end
    end
    if Settings.SpinBot and localRoot and not isFreeLooking then
        if not (Settings.KillAura and isTargetValid(currentKaTarget)) then
            localRoot.CFrame = localRoot.CFrame * CFrame.Angles(0, math.rad(Settings.SpinSpeed), 0)
        end
    end
    
    if Settings.KillAura and localRoot then
        if currentKaTarget then
            kaRangePart.CFrame = CFrame.new(localRoot.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
            kaRangePart.Size = Vector3.new(0.1, Settings.AimbotDistance * 2, Settings.AimbotDistance * 2)
            kaRangePart.Transparency = 0.8 + math.sin(tick() * 10) * 0.1
            kaRangePart.Color = Color3.fromRGB(255, 50, 50)
            kaRangePart.Parent = Workspace
        else
            kaRangePart.Parent = nil
        end
    else
        kaRangePart.Parent = nil
    end
    
    if Settings.KillAura and not isHoldingAimbot and Settings.KillAuraTiming == 2 then
        if not camera then camera = Workspace.CurrentCamera end
        if not isTargetValid(currentKaTarget) or tick() >= nextKaTargetTick then
            currentKaTarget = getKillAuraTarget()
            nextKaTargetTick = tick() + 0.5
        end
        if currentKaTarget then
            local camPos = camera.CFrame.Position
            local targetPos = getPredictedPosition(currentKaTarget)
            camera.CFrame = CFrame.lookAt(camPos, targetPos)
            if tick() >= nextKaFireTick then
                fireWeapon(targetPos)
                nextKaFireTick = tick() + (1 / math.random(20, 35))
                tween(fovStroke, TweenInfo.new(0.1), {Thickness = Settings.FOVThickness + 2, Transparency = 0})
                task.delay(0.1, function() tween(fovStroke, TweenInfo.new(0.2), {Thickness = Settings.FOVThickness, Transparency = 0.8}) end)
                if Settings.BulletTracers then drawBulletTracer(camPos, targetPos) end
            end
        end
    end
end)

RunService:BindToRenderStep("AR2_AimbotRender", Enum.RenderPriority.Camera.Value + 1, function()
    if isFlicking then return end
    if not camera then camera = Workspace.CurrentCamera end
    if not camera then return end
    
    local mousePos = UserInputService:GetMouseLocation()
    local viewportMouse = mousePos - Vector2.new(0, guiInset)
    fovCircle.Position = UDim2.new(0, viewportMouse.X, 0, viewportMouse.Y)
    fovCircle.Size = UDim2.new(0, Settings.AimbotFOV * 2, 0, Settings.AimbotFOV * 2)
    
    if Settings.KillAura and not isHoldingAimbot and (Settings.KillAuraTiming == 0 or Settings.KillAuraTiming == 1) then
        if not isTargetValid(currentKaTarget) or tick() >= nextKaTargetTick then
            currentKaTarget = getKillAuraTarget()
            nextKaTargetTick = tick() + 0.5
        end
        if currentKaTarget then
            local camPos = camera.CFrame.Position
            local targetPos = getPredictedPosition(currentKaTarget)
            local targetCF = CFrame.lookAt(camPos, targetPos)
            if Settings.KillAuraTiming == 1 then
                local ticks = calculateRotationTicks(targetPos, camera.CFrame)
                if ticks <= 1 then
                    camera.CFrame = targetCF
                    if tick() >= nextKaFireTick then
                        fireWeapon(targetPos)
                        nextKaFireTick = tick() + (1 / math.random(20, 35))
                        tween(fovStroke, TweenInfo.new(0.1), {Thickness = Settings.FOVThickness + 2, Transparency = 0})
                        task.delay(0.1, function() tween(fovStroke, TweenInfo.new(0.2), {Thickness = Settings.FOVThickness, Transparency = 0.8}) end)
                        if Settings.BulletTracers then drawBulletTracer(camPos, targetPos) end
                    end
                end
            else
                camera.CFrame = camera.CFrame:Lerp(targetCF, math.clamp(Settings.Smoothness * 5, 0.05, 1.0))
                if tick() >= nextKaFireTick then
                    fireWeapon(targetPos)
                    nextKaFireTick = tick() + (1 / math.random(20, 35))
                    tween(fovStroke, TweenInfo.new(0.1), {Thickness = Settings.FOVThickness + 2, Transparency = 0})
                    task.delay(0.1, function() tween(fovStroke, TweenInfo.new(0.2), {Thickness = Settings.FOVThickness, Transparency = 0.8}) end)
                    if Settings.BulletTracers then drawBulletTracer(camPos, targetPos) end
                end
            end
        end
    end
    
    if Settings.Aimbot and isHoldingAimbot and aimMode then
        local target = getBestTarget(aimMode)
        if target and target.Parent then
            local char = target.Parent
            local aimPart = target
            local isMissing = false
            
            if Settings.AimbotLegit then
                if tick() >= legitNextDecision then
                    legitNextDecision = tick() + math.random(2, 5) / 10
                    local roll = math.random(1, 100)
                    if roll <= 30 then
                        legitState = "Head"
                        local head = char:FindFirstChild("Head")
                        if head then aimPart = head end
                    elseif roll <= 80 then
                        legitState = "Torso"
                        local body = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
                        if body then aimPart = body end
                    else
                        legitState = "Miss"
                    end
                end
                if legitState == "Miss" then isMissing = true end
            end
            
            local predictedPos = getPredictedPosition(aimPart)
            
            if Settings.AimbotLegit then
                if isMissing then
                    local missOffset = Vector3.new(math.random(-40, 40), math.random(-40, 40), math.random(-40, 40)) / 100
                    predictedPos = predictedPos + missOffset
                else
                    legitNoiseTime = legitNoiseTime + 0.1
                    local jitterX = math.sin(legitNoiseTime * 3) * 0.05
                    local jitterY = math.cos(legitNoiseTime * 2) * 0.05
                    predictedPos = predictedPos + Vector3.new(jitterX, jitterY, 0)
                end
            end
            
            local localRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if localRoot then
                local dist3D = (predictedPos - localRoot.Position).Magnitude
                local comp = math.clamp(dist3D * 0.012, 0, 1.5)
                predictedPos = predictedPos + Vector3.new(0, comp, 0)
            end
            
            local targetCF = CFrame.lookAt(camera.CFrame.Position, predictedPos)
            camera.CFrame = camera.CFrame:Lerp(targetCF, math.clamp(Settings.Smoothness * 2.0, 0.2, 1.0))
            
            fovStroke.Color = isMissing and Color3.fromRGB(255, 255, 0) or Color3.fromRGB(255, 50, 150)
            fovStroke.Transparency = 0.5
            UI.aimbotLabel.Text = isMissing and "[ MISSING ]" or "[ LOCKED: " .. aimPart.Name:upper() .. " ]"
        else
            if Settings.FOVRGB then fovStroke.Color = Color3.fromHSV(tick() % 5 / 5, 1, 1) else fovStroke.Color = Color3.fromRGB(150, 50, 255) end
            fovStroke.Transparency = 0.8
            UI.aimbotLabel.Text = "Aimbot (RMB | MMB)"
        end
    else
        if Settings.FOVRGB then fovStroke.Color = Color3.fromHSV(tick() % 5 / 5, 1, 1) else fovStroke.Color = Color3.fromRGB(150, 50, 255) end
        fovStroke.Transparency = 0.8
    end
    
    local hasTarget = (isHoldingAimbot and lockedTarget and lockedTarget.Parent) or (Settings.KillAura and currentKaTarget ~= nil)
    if Settings.TargetESP and hasTarget then
        local targetChar = lockedTarget or (currentKaTarget and currentKaTarget.Parent)
        local hum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
        local head = targetChar and targetChar:FindFirstChild("Head")
        if hum and head and hum.Health > 0 then
            if not targetFrame.Visible then
                targetFrame.Visible = true
                targetFrame.Size = UDim2.new(0, 260, 0, 0)
                tween(targetFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, 260, 0, 80)})
            end
            tStatus.Text = "● TARGET LOCKED"
            tName.Text = targetChar.Name
            tHPText.Text = math.floor(hum.Health) .. "HP"
            local hpPercent = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            tween(tHPBarFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(hpPercent, 0, 1, 0)})
            if tAvatar.Image == "" then
                local plr = Players:GetPlayerFromCharacter(targetChar)
                if plr then
                    local ok, url = pcall(function() return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420) end)
                    if ok and url then tAvatar.Image = url end
                end
            end
            
            if not ghostHighlight then
                ghostHighlight = Instance.new("Highlight")
                ghostHighlight.FillColor = Color3.fromRGB(150, 50, 255)
                ghostHighlight.FillTransparency = 0.6
                ghostHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                ghostHighlight.OutlineTransparency = 0.3
                ghostHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                ghostHighlight.Parent = targetChar
            end
            ghostHighlight.FillTransparency = 0.5 + math.sin(tick() * 4) * 0.2
            
            local ringCFrame = CFrame.new(head.Position - Vector3.new(0, 2, 0)) * CFrame.Angles(0, tick() * 3, math.rad(90))
            holoRing.CFrame = ringCFrame
            holoRing.Parent = Workspace
            
            holoBeam.Position = head.Position + Vector3.new(0, 10, 0)
            holoBeam.Transparency = 0.5 + math.sin(tick() * 5) * 0.2
            holoBeam.Parent = Workspace
        else
            if targetFrame.Visible then
                tween(targetFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 260, 0, 0)})
                task.delay(0.2, function() targetFrame.Visible = false end)
            end
            tAvatar.Image = ""
            if ghostHighlight then ghostHighlight:Destroy() ghostHighlight = nil end
            if holoRing.Parent then holoRing.Parent = nil end
            if holoBeam.Parent then holoBeam.Parent = nil end
        end
    else
        if targetFrame.Visible then
            tween(targetFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 260, 0, 0)})
            task.delay(0.2, function() targetFrame.Visible = false end)
        end
        tAvatar.Image = ""
        if ghostHighlight then ghostHighlight:Destroy() ghostHighlight = nil end
        if holoRing.Parent then holoRing.Parent = nil end
        if holoBeam.Parent then holoBeam.Parent = nil end
    end
    
    -- ANIMATED CROSSHAIR
    if Settings.Crosshair then
        local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
        
        local offset = 8
        local lineLen = 10
        
        if Settings.AnimatedCrosshair then
            offset = offset + math.sin(tick() * 5) * 2
            lineLen = lineLen + math.sin(tick() * 3) * 3
        end
        
        chLines[1].Size = UDim2.new(0, lineLen, 0, 2); chLines[1].Position = UDim2.new(0, center.X - offset - lineLen, 0, center.Y - 1)
        chLines[2].Size = UDim2.new(0, lineLen, 0, 2); chLines[2].Position = UDim2.new(0, center.X + offset, 0, center.Y - 1)
        chLines[3].Size = UDim2.new(0, 2, 0, lineLen); chLines[3].Position = UDim2.new(0, center.X - 1, 0, center.Y - offset - lineLen)
        chLines[4].Size = UDim2.new(0, 2, 0, lineLen); chLines[4].Position = UDim2.new(0, center.X - 1, 0, center.Y + offset)
        
        -- Center dot glow
        chCenter.Position = UDim2.new(0, center.X - 2, 0, center.Y - 2)
    end
    
    -- CHROMATIC ABERRATION SHADER
    if Settings.ChromaticShader then
        local intensity = Settings.ChromaticIntensity / 100
        local offset = 3 * intensity
        chromaR.Position = UDim2.new(0, -offset, 0, 0)
        chromaR.BackgroundTransparency = 1 - (0.15 * intensity)
        chromaB.Position = UDim2.new(0, offset, 0, 0)
        chromaB.BackgroundTransparency = 1 - (0.15 * intensity)
    else
        chromaR.BackgroundTransparency = 1
        chromaB.BackgroundTransparency = 1
    end
    
    -- VIGNETTE SHADER
    if Settings.VignetteShader then
        vignetteFrame.ImageTransparency = 1 - (Settings.VignetteIntensity / 100 * 0.7)
    else
        vignetteFrame.ImageTransparency = 1
    end
    
    if Settings.Hitbox then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= player and not shouldIgnore(p) and p.Character then
                for _, part in pairs(p.Character:GetChildren()) do
                    if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                        if not part:FindFirstChild("OriginalSize") then
                            local origSize = Instance.new("Vector3Value")
                            origSize.Name = "OriginalSize"
                            origSize.Value = part.Size
                            origSize.Parent = part
                            local origTrans = Instance.new("NumberValue")
                            origTrans.Name = "OriginalTransparency"
                            origTrans.Value = part.Transparency
                            origTrans.Parent = part
                        end
                        if part.Name == "Head" or part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso" then
                            local targetSize = Vector3.new(Settings.HitboxSize, Settings.HitboxSize, Settings.HitboxSize)
                            if part.Size ~= targetSize then
                                part.Size = targetSize
                                part.Transparency = 0.5
                                part.CanCollide = false
                            end
                        end
                    end
                end
            end
        end
    end
    
    if Settings.Triggerbot then
        local centerScreen = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
        local unitRay = camera:ViewportPointToRay(centerScreen.X, centerScreen.Y)
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.FilterDescendantsInstances = {player.Character}
        local rayResult = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 5000, rayParams)
        if rayResult and rayResult.Instance then
            local hitChar = rayResult.Instance.Parent
            local hitPlayer = Players:GetPlayerFromCharacter(hitChar)
            if hitPlayer and hitPlayer ~= player and not shouldIgnore(hitPlayer) then
                local hum = hitChar:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then fireWeapon(rayResult.Position) end
            end
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.RightControl then
        menuVisible = not menuVisible
        mainFrame.Visible = menuVisible
        return
    end
    
    if input.KeyCode == Enum.KeyCode.V and Settings.FreeLook and player.CameraMode == Enum.CameraMode.Classic then
        isFreeLooking = true
    end
    
    if listeningForBind then
        if input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Escape then
            Settings.Keybinds[listeningForBind] = nil
            if listeningBtn then
                listeningBtn.Text = "Brak"
                listeningBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
            end
            listeningForBind = nil
            listeningBtn = nil
            saveConfig()
            refreshKeybindsUI()
        elseif input.KeyCode ~= Enum.KeyCode.Unknown then
            Settings.Keybinds[listeningForBind] = input.KeyCode.Name
            if listeningBtn then
                listeningBtn.Text = input.KeyCode.Name
                listeningBtn.TextColor3 = Color3.fromRGB(150, 50, 255)
            end
            listeningForBind = nil
            listeningBtn = nil
            saveConfig()
            refreshKeybindsUI()
        end
        return
    end
    if gameProcessed then return end
    if input.KeyCode ~= Enum.KeyCode.Unknown then
        for key, bindName in pairs(Settings.Keybinds) do
            if input.KeyCode.Name == bindName then
                doToggle(key)
                return
            end
        end
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
        if Settings.Aimbot then
            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                isHoldingAimbot = true
                aimMode = "Head"
                animateToggle(UI.aimbotStatus, UI.aimbotDot, true)
            elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
                isHoldingAimbot = true
                aimMode = "Torso"
                animateToggle(UI.aimbotStatus, UI.aimbotDot, true)
            end
        end
        return
    end
    
    if Settings.SilentAim and input.UserInputType == Enum.UserInputType.MouseButton1 and not isFlicking then
        local target = getBestTarget("Head")
        if target and math.random(1, 100) <= Settings.SilentAimHitChance then
            isFlicking = true
            local originalCF = camera.CFrame
            local localRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local dist3D = localRoot and (target.Position - localRoot.Position).Magnitude or 0
            local comp = math.clamp(dist3D * 0.012, 0, 1.5)
            local targetPos = target.Position + Vector3.new(0, comp, 0)
            
            camera.CFrame = CFrame.lookAt(originalCF.Position, targetPos)
            RunService.RenderStepped:Wait()
            
            fireWeapon()
            
            if Settings.BulletTracers then drawBulletTracer(originalCF.Position, targetPos) end
            showHitMarker()
            
            RunService.RenderStepped:Wait()
            
            if camera then camera.CFrame = originalCF end
            isFlicking = false
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
        isHoldingAimbot = false
        aimMode = nil
        lockedTarget = nil
        if Settings.Aimbot then
            animateToggle(UI.aimbotStatus, UI.aimbotDot, false)
            UI.aimbotLabel.Text = "Aimbot (RMB | MMB)"
        end
    end
    if input.KeyCode == Enum.KeyCode.V then isFreeLooking = false end
end)

refreshKeybindsUI()
print("⚡ AR2 HUB ULTRA V15.4 LOADED")
print("🎨 Nowe shadery: Vignette, Chromatic Aberration, Thermal Vision, Neon Glow")
print("🔫 Naprawione tracery (z ramienia + efekty uderzenia)")
print("💀 Kill Streak System (Double, Triple, Penta)")
