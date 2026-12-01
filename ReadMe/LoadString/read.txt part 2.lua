-- ==============================================================================
-- Xenon v3.0 | zombie farm on the Evenesce UI library
-- features: whitelist targeting, Air/TP farm, ESP, death protector, autobuy,
--           gun inventory list, zombie census, anti-AFK, anti-AFK
-- removed:  spin bot (re-add later)
-- ==============================================================================

if not game:IsLoaded() then game.Loaded:Wait() end

local HUB_NAME = "Xenon"

-- ============================================================
-- SERVICES + SAFE LOCALPLAYER
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local VirtualUser       = game:GetService("VirtualUser")
local CoreGui           = game:GetService("CoreGui")
local Camera            = workspace.CurrentCamera

local LocalPlayer
do
    local t0 = tick()
    while not LocalPlayer and tick() - t0 < 30 do
        LocalPlayer = Players.LocalPlayer
        if not LocalPlayer then task.wait(0.1) end
    end
    if not LocalPlayer then error("[Xenon] LocalPlayer never appeared after 30s") end
end
print("[Xenon] LocalPlayer ready:", LocalPlayer.Name)

-- ============================================================
-- ZOMBIE / BOSS WHITELIST
-- ============================================================
local ZOMBIE_NAMES = {
    "Zombie", "Fast Zombie", "Explosive Zombie", "Slime", "Void Slime",
    "Sand Monster", "Ice Zombie", "Lava Zombie", "Vampire", "Ghost",
    "Angel", "Demon", "Archangel", "Santa", "Beast", "Crystal",
    "Predator Zombie", "Alien", "Pumpkin Zombie", "Elf",
}
local BOSS_NAMES = {
    "Mega Tank", "King Slime", "Dark Ghost", "Demon Overlord",
    "Dragon Beast", "Alien Leader",
}

local TARGET_NAME_SET = {}
for _, n in ipairs(ZOMBIE_NAMES) do
    TARGET_NAME_SET[n] = true
    TARGET_NAME_SET["Tank " .. n] = true
end
for _, n in ipairs(BOSS_NAMES) do
    TARGET_NAME_SET[n] = true
end

local function stripTankPrefix(name)
    if name:sub(1, 5) == "Tank " then return name:sub(6) end
    return name
end
local function isWhitelistedName(name)
    if TARGET_NAME_SET[name] then return true end
    return TARGET_NAME_SET[stripTankPrefix(name)] == true
end

-- ============================================================
-- UI LIBRARY (Evenesce)
-- ============================================================
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/chromatiks/evenesce/refs/heads/main/library.lua"))()

local Window = Library:Window({
    Name = "Xenon",
    Icon = "74643671263769",
})
Window:Watermark()

-- ============================================================
-- RUNTIME STATE
-- ============================================================
local FIRE_AUTO   = 0.05
local FIRE_SINGLE = 0.35
local FIRE_CUSTOM = 0.10
local AttackDelay = FIRE_AUTO

local HOVER_HEIGHT = 25
local HOVER_HORIZONTAL_OFFSET = 0
local TP_INTERVAL = 0.2

local Mode = "Air"

local AimbotEnabled  = false
local CurrentTarget  = nil
local MaxDistance    = 5000
local deadTargets    = {}
local lastFireAt     = 0
local lastTPAt       = 0
local hoverBody      = nil
local mainLoopActive = false

local ProtectEnabled    = false
local PROTECT_LOW_PCT   = 25
local PROTECT_HIGH_PCT  = 75
local PROTECT_TP_HEIGHT = 250
local protectActive     = false
local protectAnchor     = nil
local protectBody       = nil

local AntiAfkEnabled = false
local antiAfkConn    = nil

local AutoBuyEnabled   = false
local AUTOBUY_INTERVAL = 5
local lastBuyAt        = 0
local buyAttempts      = {}
local buyLog           = {}
local buyLogSize       = 8

-- ============================================================
-- REMOTES
-- ============================================================
local GunRemote = ReplicatedStorage:WaitForChild("Gun", 10)
if not GunRemote then warn("[Xenon] Gun remote not found") end

local CommunicationF = nil
task.spawn(function()
    local container = ReplicatedStorage:WaitForChild("RemoteEventContainer", 30)
    if not container then warn("[Xenon] RemoteEventContainer never loaded"); return end
    local comm = container:WaitForChild("CommunicationF", 15)
    if not comm then warn("[Xenon] CommunicationF never loaded"); return end
    CommunicationF = comm
    print("[Xenon] CommunicationF ready:", comm:GetFullName())
end)

-- ============================================================
-- MONEY / TOOL HELPERS
-- ============================================================
local function getCurrentMoney()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if not ls then return nil end
    local cash = ls:FindFirstChild("Cash")
    if not cash then return nil end
    return cash.Value
end

local function GetEquippedTool()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Tool")
end

local function getEquippedGunName()
    local char = LocalPlayer.Character
    if not char then return nil end
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") and c.Name ~= "Knife" and c.Name ~= "Handcuffs" then
            return c.Name
        end
    end
    return nil
end

local function EquipBestTool()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not hum or not backpack then return end
    local current = char:FindFirstChildOfClass("Tool")
    if current and current.Name ~= "Knife" then return end
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") and item.Name ~= "Knife" then
            hum:EquipTool(item)
            return
        end
    end
end

-- ============================================================
-- NPC DETECTION
-- ============================================================
local function IsNPCAlive(npc)
    if not npc or not npc.Parent or not npc:IsDescendantOf(workspace) then return false end
    local hum = npc:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    if hum.Health <= 0 then return false end
    if hum:GetState() == Enum.HumanoidStateType.Dead then return false end
    local hrp = npc:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    if hrp.Position.Y < -10 then return false end
    local animator = hum:FindFirstChildOfClass("Animator")
    if animator then
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            if track.Animation then
                local id = track.Animation.AnimationId:lower()
                if id:find("death") or id:find("die") then return false end
            end
        end
    end
    return true
end

local function MarkDead(npc)
    if npc then
        deadTargets[npc] = true
        task.delay(15, function() deadTargets[npc] = nil end)
    end
end

local function IsNPC(obj)
    if not obj:IsA("Model") then return false end
    if deadTargets[obj] then return false end
    if not isWhitelistedName(obj.Name) then return false end
    local hrp = obj:FindFirstChild("HumanoidRootPart")
    local hum = obj:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return false end
    if not IsNPCAlive(obj) then MarkDead(obj); return false end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character == obj then return false end
        if plr.Character and obj:IsDescendantOf(plr.Character) then return false end
    end
    return true
end

local function sweepDeadTargets()
    for npc in pairs(deadTargets) do
        if not npc.Parent or not npc:IsDescendantOf(workspace) then
            deadTargets[npc] = nil
        else
            local hum = npc:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > hum.MaxHealth * 0.5
               and hum:GetState() ~= Enum.HumanoidStateType.Dead then
                deadTargets[npc] = nil
            end
        end
    end
end

local function GetNearestNPC()
    local char = LocalPlayer.Character
    if not char then return nil end
    local myPos = char:GetPivot().Position
    local nearest, nearestDist = nil, MaxDistance
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= char and not deadTargets[obj]
           and isWhitelistedName(obj.Name) and IsNPC(obj) then
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hrp then
                local d = (myPos - hrp.Position).Magnitude
                if d < nearestDist then nearestDist = d; nearest = obj end
            end
        end
    end
    return nearest
end

-- ============================================================
-- FIRE
-- ============================================================
local function FireGunAt(npc)
    if not GunRemote then return end
    local head = npc and npc:FindFirstChild("Head")
    if not head then return end
    local tool = GetEquippedTool()
    if not tool or tool.Name == "Knife" then
        EquipBestTool()
        tool = GetEquippedTool()
        if not tool or tool.Name == "Knife" then return end
    end
    pcall(function()
        GunRemote:FireServer({
            Normal    = Vector3.new(0, 1, 0),
            Direction = head.Position,
            Name      = tool.Name,
            Hit       = head,
            Origin    = head.Position,
            Pos       = head.Position,
        })
    end)
end

-- ============================================================
-- HOVER / TP
-- ============================================================
local function stopHover()
    if hoverBody then pcall(function() hoverBody:Destroy() end); hoverBody = nil end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false; hum.WalkSpeed = 16; hum.JumpPower = 50; hum.AutoRotate = true end
end

local function updateHover(npc)
    if not npc or deadTargets[npc] or not IsNPCAlive(npc) then stopHover(); return end
    local char = LocalPlayer.Character
    if not char then stopHover(); return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    local head = npc:FindFirstChild("Head")
    if not hrp or not hum or not head then stopHover(); return end
    local desired = Vector3.new(head.Position.X + HOVER_HORIZONTAL_OFFSET,
                                head.Position.Y + HOVER_HEIGHT,
                                head.Position.Z)
    if not hoverBody or hoverBody.Parent ~= hrp then
        if hoverBody then pcall(function() hoverBody:Destroy() end) end
        hoverBody = Instance.new("BodyPosition")
        hoverBody.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        hoverBody.P = 15000; hoverBody.D = 1500
        hoverBody.Position = desired; hoverBody.Parent = hrp
    else
        hoverBody.Position = desired
    end
    hum.PlatformStand = true; hum.WalkSpeed = 0; hum.JumpPower = 0; hum.AutoRotate = false
end

local function tpAbove(npc)
    if not npc or deadTargets[npc] or not IsNPCAlive(npc) then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    local head = npc:FindFirstChild("Head")
    if not hrp or not hum or not head then return end
    local target = Vector3.new(head.Position.X + HOVER_HORIZONTAL_OFFSET,
                               head.Position.Y + HOVER_HEIGHT,
                               head.Position.Z)
    hum.PlatformStand = true; hum.WalkSpeed = 0; hum.JumpPower = 0
    hrp.CFrame = CFrame.new(target, head.Position)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

-- ============================================================
-- DEATH PROTECTOR
-- ============================================================
local function enterProtection(hrp, hum)
    if protectActive then return end
    protectActive = true
    protectAnchor = hrp.Position + Vector3.new(0, PROTECT_TP_HEIGHT, 0)
    if hoverBody then pcall(function() hoverBody:Destroy() end); hoverBody = nil end
    if protectBody then pcall(function() protectBody:Destroy() end) end
    protectBody = Instance.new("BodyPosition")
    protectBody.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    protectBody.P = 25000; protectBody.D = 3000
    protectBody.Position = protectAnchor
    protectBody.Parent = hrp
    hum.PlatformStand = true
    hum.WalkSpeed = 0
    hum.JumpPower = 0
    hum.AutoRotate = false
end

local function exitProtection(hrp, hum)
    if not protectActive then return end
    protectActive = false
    protectAnchor = nil
    if protectBody then pcall(function() protectBody:Destroy() end); protectBody = nil end
    hum.PlatformStand = false
    hum.WalkSpeed = 16
    hum.JumpPower = 50
    hum.AutoRotate = true
end

task.spawn(function()
    while true do
        task.wait(0.1)
        if not ProtectEnabled then
            if protectActive then
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hrp and hum then exitProtection(hrp, hum) end
            end
            continue
        end
        local char = LocalPlayer.Character
        if not char then continue end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then continue end
        local pct = hum.Health / math.max(hum.MaxHealth, 1) * 100
        if not protectActive then
            if pct <= PROTECT_LOW_PCT then enterProtection(hrp, hum) end
        else
            if protectBody then protectBody.Position = protectAnchor end
            hrp.CFrame = CFrame.new(protectAnchor)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            if pct >= PROTECT_HIGH_PCT then exitProtection(hrp, hum) end
        end
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    protectActive = false
    protectBody = nil
    protectAnchor = nil
    hoverBody = nil
end)

-- ============================================================
-- MAIN FARM LOOP
-- ============================================================
local function mainLoop()
    if mainLoopActive then return end
    mainLoopActive = true
    while AimbotEnabled do
        local now = tick()
        if protectActive then task.wait(0.2); continue end
        if CurrentTarget and not IsNPCAlive(CurrentTarget) then
            MarkDead(CurrentTarget)
            CurrentTarget = nil
            stopHover()
        end
        sweepDeadTargets()
        local npc = GetNearestNPC()
        if npc then
            CurrentTarget = npc
            if Mode == "Air" then
                updateHover(npc)
            elseif Mode == "TP" then
                if now - lastTPAt >= TP_INTERVAL then lastTPAt = now; tpAbove(npc) end
            end
            if now - lastFireAt >= AttackDelay then
                lastFireAt = now
                local hum = npc:FindFirstChildOfClass("Humanoid")
                FireGunAt(npc)
                if hum and hum.Health > 0 and hum.Health < (hum.MaxHealth * 0.05) then
                    task.delay(AttackDelay, function()
                        if npc and npc.Parent and IsNPCAlive(npc) then FireGunAt(npc) end
                    end)
                end
            end
        else
            CurrentTarget = nil
            stopHover()
        end
        task.wait(0.02)
    end
    stopHover()
    mainLoopActive = false
end

-- ============================================================
-- AUTOBUY
-- ============================================================
local GUNS = {
    { name = "Pistol",           price = 0 },
    { name = "Revolver",         price = 250 },
    { name = "Uzi",              price = 600 },
    { name = "Trench Shotgun",   price = 950 },
    { name = "M1 Garand",        price = 1250 },
    { name = "Type 100",         price = 2000 },
    { name = "M16",              price = 3000 },
    { name = "Sniper",           price = 4000 },
    { name = "Tactical Shotgun", price = 5000 },
    { name = "Thompson",         price = 7500 },
    { name = "Blaster",          price = 8500 },
    { name = "Machine Gun",      price = 9500 },
    { name = "Cobra",            price = 12500 },
    { name = "Fiery Cannon",     price = 15000 },
    { name = "Toxic",            price = 17500 },
    { name = "Retribution Ray",  price = 20000 },
    { name = "Platinum Gun",     price = 23000 },
    { name = "Scope Rifle",      price = 24000 },
    { name = "Space Gun",        price = 26000 },
    { name = "Railgun",          price = 28000 },
    { name = "Ghost",            price = 31000 },
    { name = "Alien Rifle",      price = 35000 },
    { name = "Ray Gun",          price = 38000 },
    { name = "Annihilator",      price = 40000 },
    { name = "Biohazard",        price = 43000 },
    { name = "Venom",            price = 45000 },
    { name = "Golden Pistol",    price = 50000 },
    { name = "Rainbow Blaster",  price = 65000 },
    { name = "Hex Spitter",      price = 80000 },
    { name = "Beam Launcher",    price = 90000 },
    { name = "Gatling Laser",    price = 100000 },
    { name = "Tri Laser",        price = 150000 },
    { name = "Techno Rifle",     price = 200000 },
    { name = "Minigun",          price = 500000 },
}

local function findGunIndex(gunName)
    if not gunName or gunName == "" then return nil end
    for i, g in ipairs(GUNS) do if g.name == gunName then return i end end
    local lower = string.lower(gunName)
    for i, g in ipairs(GUNS) do if string.lower(g.name) == lower then return i end end
    for i, g in ipairs(GUNS) do
        local gn = string.lower(g.name)
        if gn:find(lower, 1, true) or lower:find(gn, 1, true) then return i end
    end
    return nil
end

local autobuyFloorIndex = 1
local function refreshAutobuyFloor()
    local equipped = getEquippedGunName()
    local idx = findGunIndex(equipped)
    if idx and idx > autobuyFloorIndex then autobuyFloorIndex = idx end
    return autobuyFloorIndex, equipped
end

local function logBuy(msg)
    table.insert(buyLog, 1, msg)
    while #buyLog > buyLogSize do table.remove(buyLog) end
end

local function tryBuyGun(gunName)
    if not CommunicationF then return false, "no remote" end
    local ok, result = pcall(function()
        return CommunicationF:InvokeServer("BuyItem_Cash", gunName)
    end)
    if not ok then return false, "error: " .. tostring(result) end
    return true, result
end

local function tryEquipGun(gunName)
    if not CommunicationF then return false, "no remote" end
    local ok, result = pcall(function()
        return CommunicationF:InvokeServer("EquipItem", gunName)
    end)
    return ok, result
end

local function autobuyTick()
    if not AutoBuyEnabled or not CommunicationF then return end
    local now = tick()
    if now - lastBuyAt < AUTOBUY_INTERVAL then return end
    lastBuyAt = now
    refreshAutobuyFloor()
    local money = getCurrentMoney()
    if not money then return end
    for i = autobuyFloorIndex + 1, #GUNS do
        local gun = GUNS[i]
        if money < gun.price then break end
        local lastTry = buyAttempts[gun.name]
        if not lastTry or (now - lastTry) > 30 then
            local ok, response = tryBuyGun(gun.name)
            buyAttempts[gun.name] = now
            logBuy(gun.name .. " -> " .. tostring(response))
            if ok then
                local okEq, eqRes = tryEquipGun(gun.name)
                logBuy("equip " .. gun.name .. " -> " .. tostring(eqRes))
                refreshAutobuyFloor()
                return
            end
        end
    end
end

task.spawn(function() while true do task.wait(1); pcall(autobuyTick) end end)
task.spawn(function() task.wait(2); pcall(refreshAutobuyFloor) end)

-- ============================================================
-- ANTI-AFK
-- ============================================================
local function startAntiAfk()
    if antiAfkConn then return end
    antiAfkConn = LocalPlayer.Idled:Connect(function()
        if not AntiAfkEnabled then return end
        VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
    end)
end
local function stopAntiAfk()
    if antiAfkConn then pcall(function() antiAfkConn:Disconnect() end); antiAfkConn = nil end
end

-- ============================================================
-- ESP
-- ============================================================
local EspConfig = {
    Enabled     = false,
    Color       = Color3.fromRGB(255, 0, 0),
    Thickness   = 1.0,
    CornerType  = "Sharp",
    AppliedText = "Zombie",
}

local EspFolder = Instance.new("ScreenGui")
EspFolder.Name = "XenonZombieESP"
EspFolder.ResetOnSpawn = false
EspFolder.DisplayOrder = 999999
pcall(function() EspFolder.Parent = (gethui and gethui()) or CoreGui end)
if not EspFolder.Parent then EspFolder.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local EspFrames = {}

local function applyCornerStyle(c, style)
    if style == "Sharp" then c.CornerRadius = UDim.new(0, 0)
    elseif style == "Slight" then c.CornerRadius = UDim.new(0, 4)
    elseif style == "Rounded" then c.CornerRadius = UDim.new(0, 10) end
end

local function createBoxUI(npc)
    if not npc or EspFrames[npc] then return end
    local boxFrame = Instance.new("Frame")
    boxFrame.Name = "ZombieBox"
    boxFrame.BackgroundTransparency = 1
    boxFrame.BorderSizePixel = 0
    boxFrame.Visible = false
    boxFrame.Parent = EspFolder

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = EspConfig.Thickness
    stroke.Color = EspConfig.Color
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = boxFrame

    local corner = Instance.new("UICorner")
    applyCornerStyle(corner, EspConfig.CornerType)
    corner.Parent = boxFrame

    local topLabel = Instance.new("TextLabel")
    topLabel.Name = "CustomText"
    topLabel.BackgroundTransparency = 1
    topLabel.Size = UDim2.new(1, 40, 0, 16)
    topLabel.Position = UDim2.new(0.5, -20, 0, -18)
    topLabel.AnchorPoint = Vector2.new(0.5, 0)
    topLabel.Font = Enum.Font.SourceSansBold
    topLabel.TextSize = 13
    topLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    topLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    topLabel.TextStrokeTransparency = 0.2
    topLabel.TextXAlignment = Enum.TextXAlignment.Center
    topLabel.Text = EspConfig.AppliedText
    topLabel.Parent = boxFrame

    local healthBg = Instance.new("Frame")
    healthBg.Size = UDim2.new(0, 3, 1, 0)
    healthBg.Position = UDim2.new(1, 2, 0, 0)
    healthBg.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
    healthBg.BorderSizePixel = 0
    healthBg.Parent = boxFrame

    local healthFill = Instance.new("Frame")
    healthFill.Size = UDim2.new(1, 0, 1, 0)
    healthFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
    healthFill.BorderSizePixel = 0
    healthFill.Parent = healthBg

    EspFrames[npc] = { Frame = boxFrame, Stroke = stroke, Corner = corner, Label = topLabel, HealthFill = healthFill }
end

local function removeBoxUI(npc)
    if EspFrames[npc] then
        pcall(function() EspFrames[npc].Frame:Destroy() end)
        EspFrames[npc] = nil
    end
end

local function refreshESPScan()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and isWhitelistedName(obj.Name) and IsNPC(obj) then createBoxUI(obj) end
    end
end

RunService.RenderStepped:Connect(function()
    if not EspConfig.Enabled then
        for _, data in pairs(EspFrames) do
            if data.Frame.Visible then data.Frame.Visible = false end
        end
        return
    end
    for npc, data in pairs(EspFrames) do
        local root = npc:FindFirstChild("HumanoidRootPart")
        local hum  = npc:FindFirstChildOfClass("Humanoid")
        if root and hum and hum.Health > 0 and npc.Parent then
            local rootPos, onScreen = Camera:WorldToViewportPoint(root.Position)
            if onScreen then
                local topPos    = Camera:WorldToViewportPoint(root.Position + Vector3.new(0, 2.5, 0))
                local bottomPos = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
                local height = math.abs(topPos.Y - bottomPos.Y)
                local width = height * 0.65
                data.Frame.Size = UDim2.new(0, width, 0, height)
                data.Frame.Position = UDim2.new(0, rootPos.X - (width / 2), 0, topPos.Y)
                data.Stroke.Color = EspConfig.Color
                data.Stroke.Thickness = EspConfig.Thickness
                data.Label.Text = EspConfig.AppliedText
                applyCornerStyle(data.Corner, EspConfig.CornerType)
                data.HealthFill.Size = UDim2.new(1, 0, math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 0)
                data.HealthFill.BackgroundColor3 = (hum.Health / math.max(hum.MaxHealth, 1) > 0.5)
                    and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(255, 180, 60)
                data.Frame.Visible = true
            else
                data.Frame.Visible = false
            end
        else
            data.Frame.Visible = false
            if not npc.Parent then removeBoxUI(npc) end
        end
    end
end)

task.spawn(function() while true do task.wait(2); if EspConfig.Enabled then refreshESPScan() end end end)

-- ============================================================
-- UI BUILD (Evenesce)
-- ============================================================
local FarmTab = Window:Tab({ Name = "Farm", Icon = "crosshair" })
local FarmSub = FarmTab:SubSection({ Name = "Farm", Default = true })

-- CONTROL
local ControlSec = FarmSub:Section({ Name = "Control" })
ControlSec:Toggle({
    Name = "Enable Farm",
    Flag = "FarmEnable",
    Callback = function(v)
        AimbotEnabled = v
        deadTargets = {}
        if v then task.spawn(mainLoop) else stopHover() end
    end,
})
ControlSec:Dropdown({
    Name = "Farm Mode",
    Options = { "Air", "TP" },
    Default = "Air",
    Flag = "FarmMode",
    Callback = function(v) Mode = v; stopHover() end,
})
ControlSec:Dropdown({
    Name = "Fire Mode",
    Options = { "Auto (rapid)", "Single (slow)", "Custom" },
    Default = "Auto (rapid)",
    Flag = "FireMode",
    Callback = function(v)
        if v == "Auto (rapid)" then AttackDelay = FIRE_AUTO
        elseif v == "Single (slow)" then AttackDelay = FIRE_SINGLE
        elseif v == "Custom" then AttackDelay = FIRE_CUSTOM end
    end,
})
ControlSec:Textbox({
    Name = "Custom Delay (s)",
    Placeholder = "0.10",
    Flag = "CustomDelay",
    NoDivider = true,
    Callback = function(t)
        local n = tonumber(t)
        if n and n >= 0.01 and n <= 2 then
            FIRE_CUSTOM = n
            if AttackDelay == FIRE_CUSTOM or AttackDelay == 0.10 then AttackDelay = n end
        end
    end,
})
ControlSec:Slider({
    Name = "Fly Height (studs)",
    Min = 10, Max = 100, Default = HOVER_HEIGHT,
    Flag = "HoverHeight",
    Callback = function(v) HOVER_HEIGHT = v end,
})

-- TUNING
local TuneSec = FarmSub:Section({ Name = "Fire Tuning", Side = "Right" })
TuneSec:Slider({
    Name = "TP Interval (s)",
    Min = 0.05, Max = 1.0, Float = 0.05, Default = TP_INTERVAL,
    Flag = "TPInterval",
    Callback = function(v) TP_INTERVAL = v end,
})
TuneSec:Slider({
    Name = "Max Target Dist",
    Min = 100, Max = 10000, Default = MaxDistance,
    Flag = "MaxTargetDist",
    Callback = function(v) MaxDistance = v end,
})

-- DEATH PROTECTOR
local ProtectTab = Window:Tab({ Name = "Protect", Icon = "shield" })
local ProtectSub = ProtectTab:SubSection({ Name = "Death Protector", Default = true })
local ProtectSec = ProtectSub:Section({ Name = "Protection" })
ProtectSec:Toggle({
    Name = "Enable Protector",
    Flag = "ProtectEnable",
    Callback = function(v) ProtectEnabled = v end,
})
ProtectSec:Slider({
    Name = "Trigger at HP%",
    Min = 5, Max = 80, Default = PROTECT_LOW_PCT,
    Suffix = "%", Flag = "ProtectLow",
    Callback = function(v) PROTECT_LOW_PCT = v end,
})
ProtectSec:Slider({
    Name = "Release at HP%",
    Min = 20, Max = 100, Default = PROTECT_HIGH_PCT,
    Suffix = "%", Flag = "ProtectHigh",
    Callback = function(v) PROTECT_HIGH_PCT = v end,
})
ProtectSec:Slider({
    Name = "Float Height",
    Min = 50, Max = 500, Default = PROTECT_TP_HEIGHT,
    Flag = "ProtectHeight",
    Callback = function(v) PROTECT_TP_HEIGHT = v end,
})

-- AUTOBUY
local BuyTab = Window:Tab({ Name = "Autobuy", Icon = "shopping-cart" })
local BuySub = BuyTab:SubSection({ Name = "Auto-Buy", Default = true })

local BuySec = BuySub:Section({ Name = "Settings" })
BuySec:Toggle({
    Name = "Auto-Buy Next Gun",
    Flag = "AutoBuyEnable",
    Callback = function(v)
        AutoBuyEnabled = v
        buyAttempts = {}
        buyLog = {}
        refreshAutobuyFloor()
    end,
})
BuySec:Textbox({
    Name = "Buy Interval (s)",
    Placeholder = "5",
    Flag = "BuyInterval",
    NoDivider = true,
    Callback = function(t)
        local n = tonumber(t)
        if n and n >= 1 and n <= 60 then AUTOBUY_INTERVAL = n end
    end,
})

-- GUN INVENTORY LIST
-- Evenesce has no AddLabel, so we build a ScrollingFrame directly on the section's inner frame.
-- We look for the largest Frame that is a descendant of BuySub after the tab has rendered.
local function findSectionInner(section)
    -- walk up from the section's own children to find a frame with a UIListLayout
    for _, d in ipairs(BuySub:GetDescendants()) do
        if d:IsA("Frame") and d:FindFirstChildOfClass("UIListLayout") then
            return d
        end
    end
    return nil
end

local function getOwnedGunSet()
    local owned = {}
    local sources = {
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer:FindFirstChild("StarterGear"),
        LocalPlayer.Character,
    }
    for _, container in ipairs(sources) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then owned[item.Name] = true end
            end
        end
    end
    return owned
end

local function buildInventoryList()
    local inner = findSectionInner(BuySub)
    if not inner then
        warn("[Xenon] couldn't locate section inner frame for gun inventory")
        return
    end

    local frame = Instance.new("ScrollingFrame")
    frame.Name = "GunInventory"
    frame.Size = UDim2.new(1, 0, 0, 300)
    frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    frame.BorderSizePixel = 0
    frame.ScrollBarThickness = 3
    frame.ScrollBarImageColor3 = Color3.fromRGB(220, 50, 50)
    frame.CanvasSize = UDim2.new(0, 0, 0, #GUNS * 24 + 8)
    frame.Parent = inner

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 2)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = frame

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 4)
    pad.Parent = frame

    local rows = {}
    for i, gun in ipairs(GUNS) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -6, 0, 22)
        row.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        row.BorderSizePixel = 0
        row.LayoutOrder = i
        row.Parent = frame

        local rCorner = Instance.new("UICorner")
        rCorner.CornerRadius = UDim.new(0, 4)
        rCorner.Parent = row

        local mark = Instance.new("TextLabel")
        mark.Size = UDim2.new(0, 16, 1, 0)
        mark.Position = UDim2.new(0, 4, 0, 0)
        mark.BackgroundTransparency = 1
        mark.Text = "✗"
        mark.TextColor3 = Color3.fromRGB(200, 60, 60)
        mark.Font = Enum.Font.GothamBold
        mark.TextSize = 12
        mark.Parent = row

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -110, 1, 0)
        nameLbl.Position = UDim2.new(0, 24, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = gun.name
        nameLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
        nameLbl.Font = Enum.Font.GothamMedium
        nameLbl.TextSize = 11
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        nameLbl.Parent = row

        local priceLbl = Instance.new("TextLabel")
        priceLbl.Size = UDim2.new(0, 70, 1, 0)
        priceLbl.Position = UDim2.new(1, -74, 0, 0)
        priceLbl.BackgroundTransparency = 1
        priceLbl.Text = gun.price == 0 and "FREE" or ("$" .. gun.price)
        priceLbl.TextColor3 = Color3.fromRGB(220, 80, 80)
        priceLbl.Font = Enum.Font.Code
        priceLbl.TextSize = 11
        priceLbl.TextXAlignment = Enum.TextXAlignment.Right
        priceLbl.Parent = row

        rows[gun.name] = { frame = row, mark = mark, nameLbl = nameLbl, priceLbl = priceLbl }
    end

    local function refresh()
        local owned = getOwnedGunSet()
        for _, gun in ipairs(GUNS) do
            local r = rows[gun.name]
            if r then
                local has = owned[gun.name] == true
                r.mark.Text = has and "✓" or "✗"
                r.mark.TextColor3 = has and Color3.fromRGB(90, 220, 110) or Color3.fromRGB(200, 60, 60)
                r.frame.BackgroundColor3 = has and Color3.fromRGB(45, 22, 22) or Color3.fromRGB(30, 30, 30)
                r.nameLbl.TextColor3 = has and Color3.fromRGB(235, 235, 235) or Color3.fromRGB(150, 150, 150)
                r.priceLbl.TextColor3 = has and Color3.fromRGB(140, 140, 140) or Color3.fromRGB(220, 80, 80)
            end
        end
    end

    task.spawn(function()
        while true do task.wait(1); pcall(refresh) end
    end)
end

task.spawn(function()
    task.wait(2)
    pcall(buildInventoryList)
end)

-- VISUALS / ESP
local VisualTab = Window:Tab({ Name = "Visual", Icon = "eye" })
local VisualSub = VisualTab:SubSection({ Name = "Zombie ESP", Default = true })
local EspSec = VisualSub:Section({ Name = "Box ESP" })

EspSec:Toggle({
    Name = "Enable Box ESP",
    Flag = "EspEnable",
    Callback = function(v)
        EspConfig.Enabled = v
        if v then refreshESPScan()
        else for npc, _ in pairs(EspFrames) do removeBoxUI(npc) end end
    end,
})
EspSec:Colorpicker({
    Name = "Box Color",
    Flag = "EspColor",
    Callback = function(c) EspConfig.Color = c end,
})
EspSec:Slider({
    Name = "Box Thickness",
    Min = 0.5, Max = 6.0, Float = 0.1, Default = 1.0,
    Flag = "EspThickness",
    Callback = function(v) EspConfig.Thickness = v end,
})
EspSec:Dropdown({
    Name = "Corner Style",
    Options = { "Sharp", "Slight", "Rounded" },
    Default = "Sharp",
    Flag = "EspCorner",
    Callback = function(sel)
        EspConfig.CornerType = sel
        for _, data in pairs(EspFrames) do applyCornerStyle(data.Corner, sel) end
    end,
})
EspSec:Textbox({
    Name = "Custom Text",
    Placeholder = "Type text for box...",
    Flag = "EspText",
    NoDivider = true,
    Callback = function(t) EspConfig.AppliedText = t end,
})
EspSec:Button({
    Name = "Apply Custom Text",
    Callback = function()
        for _, data in pairs(EspFrames) do data.Label.Text = EspConfig.AppliedText end
    end,
})

-- ZOMBIE CENSUS (no label support → use Textbox as a read-only display + a Button to refresh)
local CensusTab = Window:Tab({ Name = "Census", Icon = "list" })
local CensusSub = CensusTab:SubSection({ Name = "Zombie Census", Default = true })
local CensusSec = CensusSub:Section({ Name = "Live Count" })

local censusBox = CensusSec:Textbox({
    Name = "Status",
    Placeholder = "alive: 0 | dead: 0",
    Flag = "CensusStatus",
    NoDivider = true,
    Callback = function() end,
})
CensusSec:Button({
    Name = "Refresh Census",
    Callback = function()
        local types = {}
        local totalAlive, totalDead = 0, 0
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Model") then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and isWhitelistedName(obj.Name) then
                    types[obj.Name] = types[obj.Name] or { alive = 0, dead = 0 }
                    if IsNPCAlive(obj) then
                        types[obj.Name].alive += 1; totalAlive += 1
                    else
                        types[obj.Name].dead  += 1; totalDead  += 1
                    end
                end
            end
        end
        local names = {}
        for n in pairs(types) do table.insert(names, n) end
        table.sort(names)
        local lines = { string.format("alive: %d | dead: %d", totalAlive, totalDead) }
        for _, n in ipairs(names) do
            table.insert(lines, string.format("%s: %d alive / %d dead", n, types[n].alive, types[n].dead))
        end
        pcall(function()
            if censusBox and censusBox.Set then censusBox:Set(table.concat(lines, "\n")) end
        end)
    end,
})

task.spawn(function()
    while true do
        task.wait(5)
        pcall(function()
            local types = {}
            local totalAlive, totalDead = 0, 0
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("Model") then
                    local hum = obj:FindFirstChildOfClass("Humanoid")
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and isWhitelistedName(obj.Name) then
                        types[obj.Name] = types[obj.Name] or { alive = 0, dead = 0 }
                        if IsNPCAlive(obj) then
                            types[obj.Name].alive += 1; totalAlive += 1
                        else
                            types[obj.Name].dead  += 1; totalDead  += 1
                        end
                    end
                end
            end
            if censusBox and censusBox.Set then
                censusBox:Set(string.format("alive: %d | dead: %d", totalAlive, totalDead))
            end
        end)
    end
end)

-- SETTINGS
local SettingsTab = Window:Tab({ Name = "Settings", Icon = "settings" })
local SettingsSub = SettingsTab:SubSection({ Name = "Misc", Default = true })
local SettingsSec = SettingsSub:Section({ Name = "General" })
SettingsSec:Toggle({
    Name = "Anti-AFK",
    Flag = "AntiAFK",
    Callback = function(v)
        AntiAfkEnabled = v
        if v then startAntiAfk() else stopAntiAfk() end
    end,
})

print("if Xen isn't yo daddy, then who is? Feat. hbV2")
Library:Notification({
    Name = "Xenon",
    Description = "Loaded. Press RightCTRL to toggle the menu.",
    Icon = "check",
    Duration = 6,
})
