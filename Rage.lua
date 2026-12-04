-- ratman4080 // XENO MAX RAGE
-- everything. no leash. Xeno executor.

if getgenv()._rat4080_maxrage_cleanup then
    pcall(getgenv()._rat4080_maxrage_cleanup)
end

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")
local UIS        = game:GetService("UserInputService")
local RS         = game:GetService("ReplicatedStorage")
local VIM        = game:GetService("VirtualInputManager")

local plr    = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- =====================================================================
-- CONFIG
-- =====================================================================
local cfg = {
    godmode      = true,
    damageBlock  = true,
    fly          = false,
    flySpeed     = 200,
    noclip       = true,
    speed        = true,
    speedValue   = 120,
    jump         = true,
    jumpValue    = 200,
    infJump      = true,
    rpgAuto      = true,
    rpgNoCooldown= true,
    killAura     = false,
    killAuraRange= 40,
    tpAll        = false,
    fling        = false,
    antiKick     = true,
    tpKey        = Enum.KeyCode.T,
}

-- =====================================================================
-- STATE
-- =====================================================================
local origWalk, origJump = 16, 50
local flyBV, flyBG
local hooks = {}   -- namecalls we block / modify
local auraActive = false
local auraThread

-- =====================================================================
-- GUI
-- =====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "rat4080_maxrage"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = plr:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 280, 0, 500)
main.Position = UDim2.new(0, 30, 0, 80)
main.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 32)
header.BackgroundColor3 = Color3.fromRGB(60, 10, 10)
header.BorderSizePixel = 0
header.Text = "  ratman4080 // MAX RAGE"
header.TextColor3 = Color3.fromRGB(255, 80, 80)
header.Font = Enum.Font.Code
header.TextSize = 14
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = main

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -10, 1, -42)
scroll.Position = UDim2.new(0, 5, 0, 37)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = main

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local function makeToggle(text, key, cb)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -4, 0, 28)
    btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(140, 30, 30) or Color3.fromRGB(38, 38, 42)
    btn.BorderSizePixel = 0
    btn.Text = ("%s: %s"):format(text, cfg[key] and "ON" or "OFF")
    btn.TextColor3 = Color3.fromRGB(235, 235, 235)
    btn.Font = Enum.Font.Code
    btn.TextSize = 12
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(function()
        cfg[key] = not cfg[key]
        btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(140, 30, 30) or Color3.fromRGB(38, 38, 42)
        btn.Text = ("%s: %s"):format(text, cfg[key] and "ON" or "OFF")
        if cb then cb(cfg[key]) end
    end)
end

local function makeSlider(text, key, min, max, step)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, -4, 0, 46)
    holder.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    holder.BorderSizePixel = 0
    holder.Parent = scroll

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, 20)
    lbl.Position = UDim2.new(0, 4, 0, 2)
    lbl.BackgroundTransparency = 1
    lbl.Text = ("%s: %s"):format(text, tostring(cfg[key]))
    lbl.TextColor3 = Color3.fromRGB(210, 210, 210)
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = holder

    local bar = Instance.new("TextButton")
    bar.Size = UDim2.new(1, -8, 0, 18)
    bar.Position = UDim2.new(0, 4, 0, 24)
    bar.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
    bar.BorderSizePixel = 0
    bar.Text = ""
    bar.AutoButtonColor = false
    bar.Parent = holder

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((cfg[key] - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
    fill.BorderSizePixel = 0
    fill.Parent = bar

    local dragging = false
    local function update(i)
        local rel = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local val = math.floor((min + (max - min) * rel) / step + 0.5) * step
        cfg[key] = val
        fill.Size = UDim2.new(rel, 0, 1, 0)
        lbl.Text = ("%s: %s"):format(text, tostring(val))
    end
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; update(i)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then update(i) end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

local function makeButton(text, cb)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -4, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(240, 240, 240)
    btn.Font = Enum.Font.Code
    btn.TextSize = 12
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(cb)
end

makeToggle("Godmode",          "godmode")
makeToggle("Damage Block",     "damageBlock")
makeToggle("Fly",              "fly")
makeSlider("Fly Speed",        "flySpeed", 20, 600, 10)
makeToggle("Noclip",           "noclip")
makeToggle("Speed",            "speed")
makeSlider("WalkSpeed",        "speedValue", 16, 500, 2)
makeToggle("Jump Power",       "jump")
makeSlider("Jump Power",       "jumpValue", 50, 500, 5)
makeToggle("Infinite Jump",    "infJump")
makeToggle("RPG Auto+NoCooldown","rpgAuto")
makeToggle("Kill Aura",        "killAura")
makeSlider("Aura Range",       "killAuraRange", 10, 200, 5)
makeToggle("TP All To Me",     "tpAll")
makeToggle("Fling (touch)",    "fling")
makeToggle("Anti-Kick",        "antiKick")
makeButton("KILL EVERYONE IN RANGE", function()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then pcall(function() hrp:BreakJoints() end) end
        end
    end
end)
makeButton("TP ALL TO ME", function()
    local myHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                pcall(function()
                    hrp.CFrame = myHRP.CFrame + Vector3.new(math.random(-10,10), 3, math.random(-10,10))
                end)
            end
        end
    end
end)
makeButton("RESPAWN", function()
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = 0 end
end)

-- =====================================================================
-- HELPERS
-- =====================================================================
local function getChar() return plr.Character end
local function getHum()
    local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid")
end
local function getHRP()
    local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart")
end

-- =====================================================================
-- RESPAWN HANDLING
-- =====================================================================
local function onSpawn()
    task.wait(0.6)
    local hum = getHum()
    if hum then
        origWalk = hum.WalkSpeed
        origJump = hum.JumpPower
    end
    if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
end
plr.CharacterAdded:Connect(onSpawn)

-- =====================================================================
-- GODMODE — real, re-hooks health
-- =====================================================================
RunService.Stepped:Connect(function()
    if not cfg.godmode then return end
    local hum = getHum()
    if not hum then return end
    if hum.MaxHealth < 1e9 then
        pcall(function() hum.MaxHealth = 1e9 end)
    end
    if hum.Health < hum.MaxHealth then
        pcall(function() hum.Health = hum.MaxHealth end)
    end
end)

-- =====================================================================
-- DAMAGE BLOCK — hook healthchanged to reverse damage
-- =====================================================================
task.spawn(function()
    while true do
        local hum = getHum()
        if hum and cfg.damageBlock and not hum:GetAttribute("_rat4080_db") then
            hum:SetAttribute("_rat4080_db", true)
            pcall(function()
                hum.HealthChanged:Connect(function(newHealth)
                    if cfg.damageBlock and newHealth < hum.MaxHealth then
                        pcall(function() hum.Health = hum.MaxHealth end)
                    end
                end)
            end)
        end
        task.wait(0.5)
    end
end)

-- =====================================================================
-- SPEED / JUMP
-- =====================================================================
RunService.Stepped:Connect(function()
    local hum = getHum()
    if not hum then return end
    hum.WalkSpeed = cfg.speed and cfg.speedValue or origWalk
    hum.JumpPower = cfg.jump and cfg.jumpValue or origJump
end)

-- =====================================================================
-- INFINITE JUMP
-- =====================================================================
UIS.JumpRequest:Connect(function()
    if not cfg.infJump then return end
    local hum = getHum()
    if not hum then return end
    local state = hum:GetState()
    if state ~= Enum.HumanoidStateType.Jumping and state ~= Enum.HumanoidStateType.Freefall then
        pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end)
    end
end)

-- =====================================================================
-- NOCLIP
-- =====================================================================
RunService.Stepped:Connect(function()
    if not cfg.noclip then return end
    local c = getChar()
    if not c then return end
    for _, v in ipairs(c:GetDescendants()) do
        if v:IsA("BasePart") and v.CanCollide then
            v.CanCollide = false
        end
    end
end)

-- =====================================================================
-- FLY
-- =====================================================================
local function startFly()
    local hrp = getHRP()
    if not hrp then return end
    if flyBV then flyBV:Destroy() end
    if flyBG then flyBG:Destroy() end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    flyBG.P = 100000; flyBG.D = 500
    flyBG.CFrame = hrp.CFrame
    flyBG.Parent = hrp
end

local function stopFly()
    if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
end

RunService.RenderStepped:Connect(function()
    if not cfg.fly then
        if flyBV then stopFly() end
        return
    end
    local hrp = getHRP()
    if not hrp then return end
    if not flyBV or not flyBV.Parent then startFly() end
    if not flyBV then return end
    local dir = Vector3.zero
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir += Camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= Camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= Camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir += Camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0,1,0) end
    flyBV.Velocity = dir * cfg.flySpeed
    flyBG.CFrame = CFrame.new(hrp.Position) * Camera.CFrame.Rotation
end)

-- =====================================================================
-- RPG AUTO + NO COOLDOWN
-- =====================================================================
local function equippedRPG()
    local c = getChar(); if not c then return nil end
    local t = c:FindFirstChildOfClass("Tool")
    if not t then return nil end
    local n = t.Name:lower()
    if n:find("rpg") or n:find("rocket") or n:find("launcher") or n:find("bazooka") or n:find("grenade") or n:find("gun") or n:find("weapon") then
        return t
    end
    return nil
end

local function refillAmmo(tool)
    for _, v in ipairs(tool:GetDescendants()) do
        if v:IsA("IntValue") or v:IsA("NumberValue") then
            local n = v.Name:lower()
            if n:find("ammo") or n:find("clip") or n:find("mag") or n:find("count") or n:find("rocket") or n:find("bullet") then
                pcall(function() v.Value = 999 end)
            end
        end
    end
    for _, a in ipairs(tool:GetAttributes() or {}) do
        local an = tostring(a):lower()
        if an:find("ammo") or an:find("clip") or an:find("mag") or an:find("bullet") then
            pcall(function() tool:SetAttribute(a, 999) end)
        end
    end
end

task.spawn(function()
    while true do
        if cfg.rpgAuto then
            local tool = equippedRPG()
            if tool then
                refillAmmo(tool)
                if cfg.rpgNoCooldown then
                    pcall(function() tool:Activate() end)
                end
            end
        end
        task.wait(cfg.rpgNoCooldown and 0.03 or 0.15)
    end
end)

RunService.Heartbeat:Connect(function()
    if not cfg.rpgAuto then return end
    local tool = equippedRPG()
    if tool then refillAmmo(tool) end
end)

-- =====================================================================
-- KILL AURA
-- =====================================================================
local function auraTick()
    local myHRP = getHRP()
    if not myHRP then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local dist = (hrp.Position - myHRP.Position).Magnitude
                if dist <= cfg.killAuraRange then
                    -- fire equipped tool at them
                    local tool = equippedRPG()
                    if tool then
                        pcall(function() tool:Activate() end)
                    end
                    -- plus direct joint break as fallback (usually server-blocked but no harm)
                    pcall(function() hrp.CFrame = myHRP.CFrame end)
                end
            end
        end
    end
end

task.spawn(function()
    while true do
        if cfg.killAura then auraTick() end
        task.wait(0.1)
    end
end)

-- =====================================================================
-- TP ALL TO ME (continuous)
-- =====================================================================
RunService.Heartbeat:Connect(function()
    if not cfg.tpAll then return end
    local myHRP = getHRP()
    if not myHRP then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                pcall(function()
                    hrp.CFrame = myHRP.CFrame + Vector3.new(math.random(-8,8), 3, math.random(-8,8))
                end)
            end
        end
    end
end)

-- =====================================================================
-- FLING (touch to fling)
-- =====================================================================
RunService.Heartbeat:Connect(function()
    if not cfg.fling then return end
    local myHRP = getHRP()
    if not myHRP then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr then
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - myHRP.Position).Magnitude < 5 then
                pcall(function()
                    local bv = Instance.new("BodyAngularVelocity")
                    bv.AngularVelocity = Vector3.new(9999, 9999, 9999)
                    bv.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
                    bv.Parent = hrp
                    task.delay(1, function() pcall(function() bv:Destroy() end) end)
                end)
            end
        end
    end
end)

-- =====================================================================
-- TP TO MOUSE (T key)
-- =====================================================================
UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode ~= cfg.tpKey then return end
    local hrp = getHRP()
    if not hrp then return end
    local m = plr:GetMouse()
    if m and m.Hit then
        pcall(function()
            hrp.CFrame = CFrame.new(m.Hit + Vector3.new(0, 4, 0))
        end)
    end
end)

-- =====================================================================
-- ANTI-KICK — rejoin on kick
-- =====================================================================
if cfg.antiKick then
    task.spawn(function()
        while true do
            pcall(function()
                if #Players:GetPlayers() < 1 then
                    game:GetService("TeleportService"):Teleport(game.PlaceId, plr)
                end
            end)
            task.wait(5)
        end
    end)
end

-- =====================================================================
-- ANTI-AFK
-- =====================================================================
task.spawn(function()
    while true do
        pcall(function()
            VIM:SendKeyEvent(true,  Enum.KeyCode.Space, false, game)
            task.wait(0.05)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
        task.wait(120)
    end
end)

-- =====================================================================
-- CLEANUP
-- =====================================================================
getgenv()._rat4080_maxrage_cleanup = function()
    stopFly()
    pcall(function() gui:Destroy() end)
end

print("[rat4080] MAX RAGE loaded. TP: T. Everything on.")
