--[[
    Xenon LIP v2.4 - English UI and pointer-aligned aiming fixes
    Fix: use a supported color-picker API with a safe fallback
    The color callback accepts Fluent Color3 values.
]]

if _G.__XenonLIP_Loaded then
    warn("[Xenon LIP] Already loaded; skipping duplicate execution")
    return
end
_G.__XenonLIP_Loaded = true

-- ============================================================
-- Loading UI (preserved)
-- ============================================================
local TweenService = game:GetService("TweenService")
local CoreGui      = game:GetService("CoreGui")
local Players      = game:GetService("Players")

local LoadingGui, LoadingStatus, LoadingFill, FinishLoading
do
    LoadingGui = Instance.new("ScreenGui")
    LoadingGui.Name = "XenonLoading"
    LoadingGui.ResetOnSpawn = false
    LoadingGui.IgnoreGuiInset = true
    LoadingGui.DisplayOrder = 999999
    LoadingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local parented = false
    pcall(function()
        if type(gethui) == "function" then LoadingGui.Parent = gethui(); parented = true end
    end)
    if not parented then
        pcall(function() LoadingGui.Parent = CoreGui end)
    end

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    bg.BackgroundTransparency = 0.15
    bg.BorderSizePixel = 0
    bg.Parent = LoadingGui

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(340, 128)
    card.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    card.BorderSizePixel = 0
    card.Parent = LoadingGui
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 10); corner.Parent = card
    local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(220, 50, 50); stroke.Thickness = 1; stroke.Transparency = 0.35; stroke.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 0, 28)
    title.Position = UDim2.fromOffset(20, 16)
    title.BackgroundTransparency = 1
    title.Text = "Xenon LIP"
    title.TextColor3 = Color3.fromRGB(235, 235, 235)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    LoadingStatus = Instance.new("TextLabel")
    LoadingStatus.Size = UDim2.new(1, -40, 0, 18)
    LoadingStatus.Position = UDim2.fromOffset(20, 48)
    LoadingStatus.BackgroundTransparency = 1
    LoadingStatus.Text = "Starting..."
    LoadingStatus.TextColor3 = Color3.fromRGB(175, 175, 175)
    LoadingStatus.Font = Enum.Font.GothamMedium
    LoadingStatus.TextSize = 12
    LoadingStatus.TextXAlignment = Enum.TextXAlignment.Left
    LoadingStatus.Parent = card

    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(1, -40, 0, 6)
    barBg.Position = UDim2.fromOffset(20, 88)
    barBg.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
    barBg.BorderSizePixel = 0
    barBg.Parent = card
    local bbc = Instance.new("UICorner"); bbc.CornerRadius = UDim.new(1, 0); bbc.Parent = barBg

    LoadingFill = Instance.new("Frame")
    LoadingFill.Size = UDim2.fromScale(0.05, 1)
    LoadingFill.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
    LoadingFill.BorderSizePixel = 0
    LoadingFill.Parent = barBg
    local bfc = Instance.new("UICorner"); bfc.CornerRadius = UDim.new(1, 0); bfc.Parent = LoadingFill

    local finished = false
    FinishLoading = function()
        if finished or not LoadingGui or not LoadingGui.Parent then return end
        finished = true
        LoadingStatus.Text = "Ready"
        pcall(function() TweenService:Create(LoadingFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(1, 1) }):Play() end)
        task.delay(0.25, function()
            if not LoadingGui or not LoadingGui.Parent then return end
            pcall(function()
                TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
                TweenService:Create(title, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
                TweenService:Create(LoadingStatus, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
                TweenService:Create(barBg, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
                TweenService:Create(LoadingFill, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
                TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
                TweenService:Create(bg, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
            end)
            task.delay(0.4, function()
                if LoadingGui then pcall(function() LoadingGui:Destroy() end) end
            end)
        end)
    end
end

local function setLoadingStatus(text, progress)
    if LoadingStatus and LoadingStatus.Parent then LoadingStatus.Text = tostring(text or "") end
    if LoadingFill and LoadingFill.Parent and type(progress) == "number" then
        pcall(function()
            TweenService:Create(LoadingFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(math.max(0.05, math.clamp(progress, 0, 1)), 1)
            }):Play()
        end)
    end
end

-- ============================================================
-- Main initialization
-- ============================================================
task.spawn(function()
    local okInit, initErr = pcall(function()
        setLoadingStatus("Waiting for game to load...", 0.08)
        if not game:IsLoaded() then game.Loaded:Wait() end

        local LocalPlayer = Players.LocalPlayer
        local t0 = tick()
        while not LocalPlayer and tick() - t0 < 30 do
            LocalPlayer = Players.LocalPlayer
            if not LocalPlayer then task.wait(0.05) end
        end
        if not LocalPlayer then error("LocalPlayer did not appear within 30 seconds") end

        local RunService        = game:GetService("RunService")
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local UserInputService  = game:GetService("UserInputService")
        local VirtualUser       = game:GetService("VirtualUser")
        local VirtualInputManager = game:GetService("VirtualInputManager")
        local Workspace         = game:GetService("Workspace")
        local Teams             = game:GetService("Teams")
        local GuiService        = game:GetService("GuiService")

        local Camera = Workspace.CurrentCamera
        Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
            local cam = Workspace.CurrentCamera
            if cam then Camera = cam end
        end)

        -- ============================================================
        -- Library loading
        -- ============================================================
        setLoadingStatus("Loading UI library...", 0.25)

        local function fetchCached(url, name)
            local cacheDir  = "XenonLIP_cache"
            local cacheFile = cacheDir .. "/" .. name
            local canFS = type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
            if canFS then
                local okE, e = pcall(isfile, cacheFile)
                if okE and e then
                    local okR, d = pcall(readfile, cacheFile)
                    if okR and type(d) == "string" and #d > 100 then return d, true end
                end
            end
            local src
            local ok1, r1 = pcall(function() return game:HttpGetAsync(url) end)
            if ok1 and type(r1) == "string" and #r1 > 100 then src = r1 end
            if not src then
                local ok2, r2 = pcall(function()
                    local req = (syn and syn.request) or (http and http.request) or http_request or request
                    if type(req) == "function" then
                        local resp = req({ Url = url, Method = "GET" })
                        return resp and (resp.Body or resp.body)
                    end
                end)
                if ok2 and type(r2) == "string" and #r2 > 100 then src = r2 end
            end
            if not src then error("Fetch failed: " .. url) end
            if canFS then
                pcall(function()
                    if type(makefolder) == "function" then pcall(makefolder, cacheDir) end
                    writefile(cacheFile, src)
                end)
            end
            return src, false
        end

        local libSources, libErrors = {}, {}
        local function fetchAsync(key, url, name)
            task.spawn(function()
                local ok, s = pcall(fetchCached, url, name)
                if ok then libSources[key] = s else libErrors[key] = tostring(s) end
                libSources[key.."_done"] = true
            end)
        end
        fetchAsync("lib",  "https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Fluent.luau", "Fluent_English_v1.luau")
        fetchAsync("save", "https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Addons/SaveManager.luau", "SaveManager.luau")
        fetchAsync("iface","https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Addons/InterfaceManager.luau", "InterfaceManager.luau")

        local tLib = tick()
        while not (libSources.lib_done and libSources.save_done and libSources.iface_done) do
            if tick() - tLib > 20 then break end
            task.wait(0.03)
        end
        if libErrors.lib or libErrors.save or libErrors.iface or not libSources.lib or not libSources.save or not libSources.iface then
            error("Library loading failed")
        end

        setLoadingStatus("Initializing UI...", 0.5)
        local Library          = loadstring(libSources.lib)()
        local SaveManager      = loadstring(libSources.save)()
        local InterfaceManager = loadstring(libSources.iface)()

        InterfaceManager:SetFolder("XenonLIP")
        pcall(function() InterfaceManager:LoadSettings() end)

        local Window = Library:CreateWindow{
            Title = "Xenon LIP",
            SubTitle = "v2.4 (English UI and aiming alignment fixes)",
            TabWidth = 150,
            Size = UDim2.fromOffset(640, 460),
            Resize = true,
            MinSize = Vector2.new(480, 380),
            Acrylic = true,
            Theme = "Darker",
            MinimizeKey = Enum.KeyCode.RightShift,
            Alignment = InterfaceManager.Settings and InterfaceManager.Settings.Alignment or "Left",
        }

        local Tabs = {
            Combat   = Window:CreateTab{ Title = "Combat",    Icon = "crosshair" },
            Teams    = Window:CreateTab{ Title = "Teams",     Icon = "users" },
            TPs      = Window:CreateTab{ Title = "Teleports", Icon = "map-pin" },
            Movement = Window:CreateTab{ Title = "Movement",  Icon = "footprints" },
            Settings = Window:CreateTab{ Title = "Settings",  Icon = "settings" },
        }
        local Options = Library.Options

        -- ============================================================
        -- Events and team references (preserved)
        -- ============================================================
        setLoadingStatus("Resolving RemoteEvent...", 0.65)

        local Events = ReplicatedStorage:WaitForChild("Events", 10)
        local RemoteEvent = Events and Events:WaitForChild("RemoteEvent", 10)
        if not RemoteEvent then warn("[Xenon LIP] RemoteEvent was not found") end

        local function findTeam(...)
            for _, name in ipairs({...}) do
                local t = Teams:FindFirstChild(name)
                if t then return t end
            end
            return nil
        end
        local TeamRefs = {
            Neutral  = findTeam("Neutral"),
            Prisoner = findTeam("Prisoners", "Prisoner", "Prisioner"),
            Police   = findTeam("Police"),
        }

        -- ============================================================
        -- Configuration
        -- ============================================================
        local Config = {
            AimlockEnabled   = false,
            AimlockFOV       = 250,
            AimlockSmooth    = 0.2,
            AimlockPart      = "Head",
            AimlockPredict   = 0.08,
            AimlockPriority  = "Crosshair",
            AimlockLock      = true,

            TriggerEnabled   = false,
            TriggerDelay     = 0.20,
            WallCheckEnabled = true,
            TriggerStable    = 3,

            HBEEnabled = false,
            HBESize    = 8,

            AKEnabled      = false,
            AKInterval     = 0.15,
            AKSelectMode   = "Nearest",

            AuraEnabled    = false,
            AuraRadius     = 40,
            AuraInterval   = 0.30,
            AuraLimit      = 3,
            AuraShowRadius = true,

            ESPEnabled     = false,
            ESPShowNames   = true,
            ESPShowDist    = true,
            ESPShowHealth  = true,
            ESPColor       = Color3.fromRGB(255, 60, 60),

            FlyEnabled    = false,
            FlySpeed      = 60,
            NoClipEnabled = false,
            AntiAFKEnabled = false,
        }

        -- ============================================================
        -- Helper functions
        -- ============================================================
        local function getChar()  return LocalPlayer.Character end
        local function getRoot()
            local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart")
        end
        local function getHum()
            local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid")
        end
        local function getEquippedTool()
            local c = getChar(); return c and c:FindFirstChildOfClass("Tool")
        end
        local function isAlive(plr)
            if not plr or not plr.Parent then return false end
            local c = plr.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            return h ~= nil and h.Health > 0
        end
        local function isEnemy(plr)
            if plr == LocalPlayer then return false end
            if plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then return false end
            return true
        end
        local function getAimPart(plr, partName)
            local c = plr.Character
            if not c then return nil end
            if partName == "Head" then return c:FindFirstChild("Head") end
            if partName == "Torso" then return c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso") end
            if partName == "Nearest" then
                for _, n in ipairs({"Head", "UpperTorso", "Torso", "HumanoidRootPart"}) do
                    local p = c:FindFirstChild(n)
                    if p then return p end
                end
            end
            return c:FindFirstChild("Head")
        end

        local function swapTeam(teamName)
            if not RemoteEvent then return end
            local target = TeamRefs[teamName]
            if not target then warn("[Xenon LIP] Unknown team", teamName); return end
            task.spawn(function()
                if TeamRefs.Neutral then
                    pcall(function() RemoteEvent:FireServer(1, TeamRefs.Neutral) end)
                    task.wait(0.5)
                end
                pcall(function() RemoteEvent:FireServer(1, target) end)
            end)
        end

        local function teleportTo(vec3)
            local root = getRoot()
            if not root then return end
            root.CFrame = CFrame.new(vec3)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            task.wait(0.1)
            root.CFrame = CFrame.new(vec3)
        end

        local function hasLineOfSight(targetPart)
            if not targetPart then return false end
            local char = getChar()
            local head = char and char:FindFirstChild("Head")
            if not head then return false end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { char, targetPart.Parent }
            params.IgnoreWater = true
            local result = Workspace:Raycast(head.Position, targetPart.Position - head.Position, params)
            return result == nil
        end

        -- ============================================================
        -- Shared target selector
        -- ============================================================
        local TargetSelector = {}
        do
            local function predictPos(part, seconds)
                local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
                if not ok or not vel then return part.Position end
                return part.Position + vel * (seconds or 0)
            end

            function TargetSelector.getCandidates(partName, wallCheck, fovPixels)
                local list = {}
                local myRoot = getRoot()
                if not myRoot then return list end
                local localPos = myRoot.Position
                local camera = Workspace.CurrentCamera
                if not camera then return list end
                -- Compare targets against the real pointer position, not the viewport
                -- midpoint. GetMouseLocation returns screen coordinates (including inset).
                local pointer = UserInputService:GetMouseLocation()
                local center = Vector2.new(pointer.X, pointer.Y)
                for _, plr in ipairs(Players:GetPlayers()) do
                    if isEnemy(plr) and isAlive(plr) then
                        local part = getAimPart(plr, partName)
                        if part then
                            local worldPos = predictPos(part, Config.AimlockPredict)
                            local sp, onScreen = camera:WorldToScreenPoint(worldPos)
                            if onScreen and sp.Z > 0 then
                                local screenPos = Vector2.new(sp.X, sp.Y)
                                local screenDist = (screenPos - center).Magnitude
                                local worldDist  = (worldPos - localPos).Magnitude
                                local inFov = (not fovPixels) or screenDist <= fovPixels
                                local los   = (not wallCheck) or hasLineOfSight(part)
                                if inFov and los then
                                    table.insert(list, {
                                        player = plr, part = part, worldPos = worldPos,
                                        screenPos = screenPos, screenDist = screenDist, worldDist = worldDist,
                                    })
                                end
                            end
                        end
                    end
                end
                return list
            end

            function TargetSelector.pickBest(list, priority, lockedPlayer)
                if not list or #list == 0 then return nil end
                if lockedPlayer then
                    for _, c in ipairs(list) do
                        if c.player == lockedPlayer then return c end
                    end
                end
                local best
                for _, c in ipairs(list) do
                    if not best then best = c
                    elseif priority == "Distance" then
                        if c.worldDist < best.worldDist then best = c end
                    else
                        if c.screenDist < best.screenDist then best = c end
                    end
                end
                return best
            end
        end

        -- ============================================================
        -- Indicator GUI
        -- ============================================================
        local IndicatorGui = Instance.new("ScreenGui")
        IndicatorGui.Name = "XenonIndicators"
        IndicatorGui.ResetOnSpawn = false
        IndicatorGui.IgnoreGuiInset = true
        pcall(function()
            if type(gethui) == "function" then IndicatorGui.Parent = gethui()
            else IndicatorGui.Parent = CoreGui end
        end)

        local AimIndicator = Instance.new("Frame")
        AimIndicator.AnchorPoint = Vector2.new(0.5, 0.5)
        AimIndicator.Size = UDim2.fromOffset(14, 14)
        AimIndicator.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
        AimIndicator.BackgroundTransparency = 0.15
        AimIndicator.BorderSizePixel = 0
        AimIndicator.Visible = false
        AimIndicator.Parent = IndicatorGui
        local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(1, 0); c1.Parent = AimIndicator
        local s1 = Instance.new("UIStroke"); s1.Color = Color3.fromRGB(255,255,255); s1.Thickness = 1.5; s1.Parent = AimIndicator

        local TargetLabel = Instance.new("TextLabel")
        TargetLabel.AnchorPoint = Vector2.new(0.5, 1)
        TargetLabel.Size = UDim2.fromOffset(160, 16)
        TargetLabel.BackgroundTransparency = 1
        TargetLabel.TextColor3 = Color3.fromRGB(255, 220, 220)
        TargetLabel.Font = Enum.Font.GothamBold
        TargetLabel.TextSize = 12
        TargetLabel.Visible = false
        TargetLabel.Parent = IndicatorGui

        local function updateAimIndicator(target)
            if not target then
                AimIndicator.Visible = false
                TargetLabel.Visible = false
                return
            end
            local currentCamera = Workspace.CurrentCamera
            if not currentCamera then
                AimIndicator.Visible = false
                TargetLabel.Visible = false
                return
            end
            local sp, onScreen = currentCamera:WorldToScreenPoint(target.worldPos)
            if not onScreen or sp.Z <= 0 then
                AimIndicator.Visible = false
                TargetLabel.Visible = false
                return
            end
            -- IndicatorGui.IgnoreGuiInset is true; screen coordinates are used directly.
            AimIndicator.Position = UDim2.fromOffset(sp.X, sp.Y)
            AimIndicator.Visible = true
            TargetLabel.Position = UDim2.fromOffset(sp.X, sp.Y - 18)
            TargetLabel.Text = string.format("%s  [%.0fm]", target.player.Name, target.worldDist)
            TargetLabel.Visible = true
        end

        -- ============================================================
        -- HBE
        -- ============================================================
        local HBE_Tracked = {}
        local function applyHBE(plr)
            if plr == LocalPlayer then return end
            local c = plr.Character
            local root = c and c:FindFirstChild("HumanoidRootPart")
            if not root then return end
            if root:GetAttribute("XenonHBE_OrigSize") then return end
            root:SetAttribute("XenonHBE_OrigSize", root.Size)
            root:SetAttribute("XenonHBE_OrigTrans", root.Transparency)
            root:SetAttribute("XenonHBE_OrigCollide", root.CanCollide)
            root.Size = Vector3.new(Config.HBESize, Config.HBESize, Config.HBESize)
            root.Transparency = 0.6
            root.CanCollide = false
            HBE_Tracked[plr] = root
        end
        local function removeHBE(plr)
            local root = HBE_Tracked[plr]
            if root and root.Parent then
                local s = root:GetAttribute("XenonHBE_OrigSize")
                local t = root:GetAttribute("XenonHBE_OrigTrans")
                local c = root:GetAttribute("XenonHBE_OrigCollide")
                if s then root.Size = s end
                if t then root.Transparency = t end
                if c ~= nil then root.CanCollide = c end
                root:SetAttribute("XenonHBE_OrigSize", nil)
                root:SetAttribute("XenonHBE_OrigTrans", nil)
                root:SetAttribute("XenonHBE_OrigCollide", nil)
            end
            HBE_Tracked[plr] = nil
        end
        local function rescanHBE()
            if not Config.HBEEnabled then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then applyHBE(plr) end
            end
        end

        -- ============================================================
        -- Aimlock update loop
        -- ============================================================
        local aimLockedPlayer = nil
        RunService.RenderStepped:Connect(function()
            if not Config.AimlockEnabled then
                aimLockedPlayer = nil
                if AimIndicator.Visible then updateAimIndicator(nil) end
                return
            end
            local list = TargetSelector.getCandidates(Config.AimlockPart, false, Config.AimlockFOV)
            if #list == 0 then
                aimLockedPlayer = nil
                updateAimIndicator(nil)
                return
            end
            local locked = Config.AimlockLock and aimLockedPlayer or nil
            local target = TargetSelector.pickBest(list, Config.AimlockPriority, locked)
            if not target then
                aimLockedPlayer = nil
                updateAimIndicator(nil)
                return
            end
            aimLockedPlayer = target.player
            local camera = Workspace.CurrentCamera
            if not camera then return end
            Camera = camera
            local current = camera.CFrame
            local desired = CFrame.lookAt(current.Position, target.worldPos)
            camera.CFrame = current:Lerp(desired, math.clamp(Config.AimlockSmooth, 0, 1))
            updateAimIndicator(target)
        end)

        -- ============================================================
        -- Mouse input and crosshair detection
        -- ============================================================
        local function simulateClick()
            local loc = UserInputService:GetMouseLocation()
            local okDown = pcall(function()
                VirtualInputManager:SendMouseButtonEvent(math.floor(loc.X), math.floor(loc.Y), 0, true, game, 0)
            end)
            task.wait(0.01)
            local okUp = pcall(function()
                VirtualInputManager:SendMouseButtonEvent(math.floor(loc.X), math.floor(loc.Y), 0, false, game, 0)
            end)
            return okDown and okUp
        end

        -- Returns a player only when the exact screen-center ray hits that player's character.
        -- This deliberately does not move the mouse or modify the camera.
        local function getCrosshairTarget()
            local camera = Workspace.CurrentCamera
            if not camera then return nil end
            -- Use the same screen-space pointer position used by simulateClick().
            -- ScreenPointToRay accounts for the Roblox GUI inset; mixing this with
            -- ViewportPointToRay was causing a horizontal/vertical aim offset.
            local pointer = UserInputService:GetMouseLocation()
            local ray = camera:ScreenPointToRay(pointer.X, pointer.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { getChar() }
            params.IgnoreWater = true
            local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
            if not result then return nil end

            local hit = result.Instance
            local model = hit and hit:FindFirstAncestorOfClass("Model")
            if not model then return nil end
            local player = Players:GetPlayerFromCharacter(model)
            if not player or not isEnemy(player) or not isAlive(player) then return nil end

            local head = model:FindFirstChild("Head")
            if not head or not head:IsA("BasePart") then return nil end
            return {
                player = player,
                character = model,
                part = head,
                hitPart = hit,
                worldPos = head.Position,
            }
        end

        -- ============================================================
        -- Triggerbot: fire only when the crosshair is already on an enemy
        -- ============================================================
        local trigLastAt = 0
        local trigLastTarget = nil
        local trigStableFrames = 0

        RunService.RenderStepped:Connect(function()
            if not Config.TriggerEnabled then
                trigLastTarget = nil
                trigStableFrames = 0
                return
            end

            if not getEquippedTool() then
                trigLastTarget = nil
                trigStableFrames = 0
                return
            end

            local target = getCrosshairTarget()
            if not target then
                trigLastTarget = nil
                trigStableFrames = 0
                return
            end

            if Config.WallCheckEnabled and not hasLineOfSight(target.part) then
                trigLastTarget = nil
                trigStableFrames = 0
                return
            end

            if target.player == trigLastTarget then
                trigStableFrames = trigStableFrames + 1
            else
                trigLastTarget = target.player
                trigStableFrames = 1
            end

            if trigStableFrames < math.max(1, Config.TriggerStable) then return end

            local now = tick()
            if now - trigLastAt < Config.TriggerDelay then return end
            trigLastAt = now
            simulateClick()
        end)

        -- ============================================================
        -- Auto Kill All (client-side limitations)
        -- ============================================================
        local akLastAt = 0
        local akDeadMemory = {}

        local function equipBestCombatTool()
            local char = getChar()
            if not char then return nil end
            local backpack = LocalPlayer:FindFirstChild("Backpack")
            if not backpack then return nil end
            local hum = getHum()
            if not hum then return nil end
            local candidates = {}
            for _, item in ipairs(backpack:GetChildren()) do
                if item:IsA("Tool") then
                    local name = item.Name:lower()
                    if name:find("gun") or name:find("pistol") or name:find("rifle") or name:find("m9")
                       or name:find("revolver") or name:find("ak") or name:find("m4") or name:find("shotgun")
                       or name:find("minigun") or name:find("sniper") or name:find("fal") or name:find("awm")
                       or name:find("knife") or name:find("hammer") then
                        table.insert(candidates, item)
                    end
                end
            end
            if #candidates == 0 then
                for _, item in ipairs(backpack:GetChildren()) do
                    if item:IsA("Tool") then table.insert(candidates, item) end
                end
            end
            if #candidates > 0 then
                pcall(function() hum:EquipTool(candidates[1]) end)
                return candidates[1]
            end
            return nil
        end

        RunService.Heartbeat:Connect(function()
            if not Config.AKEnabled then return end
            local now = tick()
            if now - akLastAt < Config.AKInterval then return end
            local tool = getEquippedTool()
            if not tool then
                tool = equipBestCombatTool()
                if not tool then return end
                task.wait(0.1)
            end
            local enemies = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if isEnemy(plr) and isAlive(plr) and not akDeadMemory[plr] then
                    table.insert(enemies, plr)
                end
            end
            if #enemies == 0 then return end
            local chosen
            if Config.AKSelectMode == "Crosshair" then
                local best, bestD = nil, math.huge
                local v = Camera.ViewportSize
                local center = Vector2.new(v.X/2, v.Y/2)
                for _, plr in ipairs(enemies) do
                    local part = getAimPart(plr, "Head")
                    if part then
                        local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if d < bestD then bestD = d; best = plr end
                        end
                    end
                end
                chosen = best
            else
                local myRoot = getRoot()
                if myRoot then
                    local best, bestD = nil, math.huge
                    for _, plr in ipairs(enemies) do
                        local c = plr.Character
                        local r = c and c:FindFirstChild("HumanoidRootPart")
                        if r then
                            local d = (r.Position - myRoot.Position).Magnitude
                            if d < bestD then bestD = d; best = plr end
                        end
                    end
                    chosen = best
                end
            end
            if not chosen then return end
            local head = getAimPart(chosen, "Head")
            if head then
                local crosshairTarget = getCrosshairTarget()
                if crosshairTarget and crosshairTarget.player == chosen then
                    simulateClick()
                end
            end
            akLastAt = now
        end)

        Players.PlayerAdded:Connect(function(plr)
            plr.CharacterAdded:Connect(function() akDeadMemory[plr] = nil end)
            plr.CharacterRemoving:Connect(function()
                if Config.AKEnabled then akDeadMemory[plr] = true end
            end)
        end)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                plr.CharacterAdded:Connect(function() akDeadMemory[plr] = nil end)
                plr.CharacterRemoving:Connect(function()
                    if Config.AKEnabled then akDeadMemory[plr] = true end
                end)
            end
        end

        -- ============================================================
        -- Aura (client-side limitations)
        -- ============================================================
        local auraLastAt = 0
        RunService.Heartbeat:Connect(function()
            if not Config.AuraEnabled then return end
            local now = tick()
            if now - auraLastAt < Config.AuraInterval then return end
            local tool = getEquippedTool()
            if not tool then
                tool = equipBestCombatTool()
                if not tool then return end
                task.wait(0.1)
            end
            local myRoot = getRoot()
            if not myRoot then return end
            local myPos = myRoot.Position
            local inRange = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if isEnemy(plr) and isAlive(plr) then
                    local c = plr.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if r and (r.Position - myPos).Magnitude <= Config.AuraRadius then
                        table.insert(inRange, { plr = plr, dist = (r.Position - myPos).Magnitude })
                    end
                end
            end
            if #inRange == 0 then return end
            table.sort(inRange, function(a, b) return a.dist < b.dist end)
            local max = math.min(Config.AuraLimit, #inRange)
            for i = 1, max do
                local head = getAimPart(inRange[i].plr, "Head")
                if head then
                    local crosshairTarget = getCrosshairTarget()
                    if crosshairTarget and crosshairTarget.player == inRange[i].plr then
                        simulateClick()
                        task.wait(0.03)
                    end
                end
            end
            auraLastAt = now
        end)

        local AuraBillboard, AuraRing
        local function buildAuraVisual()
            if AuraBillboard then return end
            AuraBillboard = Instance.new("BillboardGui")
            AuraBillboard.Name = "XenonAura"
            AuraBillboard.Size = UDim2.fromScale(1, 1)
            AuraBillboard.AlwaysOnTop = true
            AuraBillboard.Adornee = getRoot()
            AuraBillboard.Parent = IndicatorGui
            AuraRing = Instance.new("Frame")
            AuraRing.AnchorPoint = Vector2.new(0.5, 0.5)
            AuraRing.Position = UDim2.fromScale(0.5, 0.5)
            AuraRing.BackgroundTransparency = 1
            AuraRing.Parent = AuraBillboard
            local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = AuraRing
            local ss = Instance.new("UIStroke"); ss.Color = Color3.fromRGB(200, 50, 255); ss.Thickness = 2; ss.Transparency = 0.3; ss.Parent = AuraRing
        end
        local function destroyAuraVisual()
            if AuraBillboard then pcall(function() AuraBillboard:Destroy() end) end
            AuraBillboard = nil
            AuraRing = nil
        end

        RunService.RenderStepped:Connect(function()
            if not Config.AuraEnabled or not Config.AuraShowRadius then
                if AuraBillboard then AuraBillboard.Enabled = false end
                return
            end
            local root = getRoot()
            if not root then return end
            if not AuraBillboard then buildAuraVisual() end
            AuraBillboard.Adornee = root
            AuraBillboard.Enabled = true
            local worldDiameter = Config.AuraRadius * 2
            local px = 0
            local sp1 = Camera:WorldToViewportPoint(root.Position)
            local sp2 = Camera:WorldToViewportPoint(root.Position + Camera.CFrame.RightVector * worldDiameter)
            if sp1.Z > 0 and sp2.Z > 0 then
                px = math.abs(sp2.X - sp1.X)
            end
            if px < 20 then px = 20 end
            AuraBillboard.Size = UDim2.fromOffset(px, px)
        end)

        -- ============================================================
        -- ESP
        -- ============================================================
        local ESPFolder = Instance.new("Folder")
        ESPFolder.Name = "XenonESP"
        ESPFolder.Parent = IndicatorGui

        local function createESP(plr)
            if not plr or plr == LocalPlayer then return end
            if ESPFolder:FindFirstChild(tostring(plr.UserId)) then return end
            local c = plr.Character
            local head = c and c:FindFirstChild("Head")
            if not head then return end
            local hl = Instance.new("Highlight")
            hl.Name = tostring(plr.UserId)
            hl.Adornee = c
            hl.FillColor = Config.ESPColor
            hl.FillTransparency = 0.65
            hl.OutlineColor = Config.ESPColor
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = ESPFolder
            local bb = Instance.new("BillboardGui")
            bb.Name = tostring(plr.UserId) .. "_BB"
            bb.Adornee = head
            bb.Size = UDim2.fromOffset(140, 46)
            bb.StudsOffset = Vector3.new(0, 2.2, 0)
            bb.AlwaysOnTop = true
            bb.Parent = ESPFolder
            local nameLbl = Instance.new("TextLabel")
            nameLbl.BackgroundTransparency = 1
            nameLbl.Size = UDim2.new(1, 0, 0.34, 0)
            nameLbl.Font = Enum.Font.GothamBold
            nameLbl.TextSize = 13
            nameLbl.TextColor3 = Config.ESPColor
            nameLbl.TextStrokeTransparency = 0.4
            nameLbl.Text = plr.Name
            nameLbl.Visible = Config.ESPShowNames
            nameLbl.Parent = bb
            local infoLbl = Instance.new("TextLabel")
            infoLbl.BackgroundTransparency = 1
            infoLbl.Size = UDim2.new(1, 0, 0.34, 0)
            infoLbl.Position = UDim2.new(0, 0, 0.34, 0)
            infoLbl.Font = Enum.Font.Gotham
            infoLbl.TextSize = 11
            infoLbl.TextColor3 = Color3.fromRGB(235, 235, 235)
            infoLbl.TextStrokeTransparency = 0.4
            infoLbl.Parent = bb
            local hpBarBg = Instance.new("Frame")
            hpBarBg.Position = UDim2.new(0.1, 0, 0.72, 0)
            hpBarBg.Size = UDim2.new(0.8, 0, 0.14, 0)
            hpBarBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            hpBarBg.BorderSizePixel = 0
            hpBarBg.Visible = Config.ESPShowHealth
            hpBarBg.Parent = bb
            local hbc = Instance.new("UICorner"); hbc.CornerRadius = UDim.new(1,0); hbc.Parent = hpBarBg
            local hpBar = Instance.new("Frame")
            hpBar.Size = UDim2.fromScale(1, 1)
            hpBar.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
            hpBar.BorderSizePixel = 0
            hpBar.Parent = hpBarBg
            local hpc = Instance.new("UICorner"); hpc.CornerRadius = UDim.new(1,0); hpc.Parent = hpBar
        end

        local function destroyESP(plr)
            for _, ch in ipairs(ESPFolder:GetChildren()) do
                if ch.Name == tostring(plr.UserId) or ch.Name == tostring(plr.UserId).."_BB" then
                    pcall(function() ch:Destroy() end)
                end
            end
        end

        local function refreshESP()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isEnemy(plr) and isAlive(plr) then
                    createESP(plr)
                else
                    destroyESP(plr)
                end
            end
        end

        RunService.Heartbeat:Connect(function()
            if not Config.ESPEnabled then return end
            local myRoot = getRoot()
            local myPos = myRoot and myRoot.Position or Vector3.zero
            for _, ch in ipairs(ESPFolder:GetChildren()) do
                if ch:IsA("BillboardGui") then
                    local plrName = ch.Name:gsub("_BB$", "")
                    local plr
                    for _, p in ipairs(Players:GetPlayers()) do
                        if tostring(p.UserId) == plrName then plr = p; break end
                    end
                    if plr and plr.Character then
                        local head = plr.Character:FindFirstChild("Head")
                        local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                        if head and hum then
                            local dist = (head.Position - myPos).Magnitude
                            local parts = {}
                            if Config.ESPShowDist then table.insert(parts, string.format("%.0fm", dist)) end
                            local infoLbl
                            for _, l in ipairs(ch:GetChildren()) do
                                if l:IsA("TextLabel") and l.Position.Y.Scale > 0.3 and l.Position.Y.Scale < 0.5 then
                                    infoLbl = l
                                end
                            end
                            if infoLbl then infoLbl.Text = table.concat(parts, "  ") end
                            for _, f in ipairs(ch:GetChildren()) do
                                if f:IsA("Frame") then
                                    local bar = f:FindFirstChildWhichIsA("Frame")
                                    if bar then
                                        local pct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                                        bar.Size = UDim2.fromScale(pct, 1)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end)

        Players.PlayerAdded:Connect(function(plr)
            if Config.ESPEnabled then
                task.wait(0.5)
                if isEnemy(plr) and isAlive(plr) then createESP(plr) end
            end
            plr.CharacterAdded:Connect(function()
                task.wait(0.5)
                if Config.ESPEnabled and isEnemy(plr) and isAlive(plr) then createESP(plr) end
            end)
            plr.CharacterRemoving:Connect(function() destroyESP(plr) end)
        end)
        Players.PlayerRemoving:Connect(function(plr)
            destroyESP(plr)
            akDeadMemory[plr] = nil
        end)

        -- ============================================================
        -- Fly / Noclip / Anti-AFK
        -- ============================================================
        local flyBody = nil
        local flyConn = nil
        local function startFly()
            local char = getChar()
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand = true end
            local bv = Instance.new("BodyVelocity")
            bv.Name = "XenonFlyBV"; bv.MaxForce = Vector3.new(1e6, 1e6, 1e6); bv.Velocity = Vector3.zero; bv.Parent = root
            local bg = Instance.new("BodyGyro")
            bg.Name = "XenonFlyBG"; bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6); bg.P = 10000; bg.D = 500; bg.Parent = root
            flyBody = { bv = bv, bg = bg, root = root, hum = hum }
            if flyConn then flyConn:Disconnect() end
            flyConn = RunService.RenderStepped:Connect(function()
                if not Config.FlyEnabled or not flyBody or not flyBody.root.Parent then return end
                local cam = Camera.CFrame
                local move = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0,1,0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0,1,0) end
                flyBody.bv.Velocity = move.Magnitude > 0 and move.Unit * Config.FlySpeed or Vector3.zero
                flyBody.bg.CFrame = CFrame.new(Vector3.zero, cam.LookVector)
            end)
        end
        local function stopFly()
            if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
            if flyBody then
                pcall(function() flyBody.bv:Destroy() end)
                pcall(function() flyBody.bg:Destroy() end)
                if flyBody.hum then pcall(function() flyBody.hum.PlatformStand = false end) end
                flyBody = nil
            end
        end

        RunService.Stepped:Connect(function()
            if not Config.NoClipEnabled then return end
            local c = getChar()
            if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)

        local antiAfkConn = nil
        local function startAntiAfk()
            if antiAfkConn then return end
            antiAfkConn = LocalPlayer.Idled:Connect(function()
                if not Config.AntiAFKEnabled then return end
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
            end)
        end
        local function stopAntiAfk()
            if antiAfkConn then pcall(function() antiAfkConn:Disconnect() end); antiAfkConn = nil end
        end

        LocalPlayer.CharacterAdded:Connect(function()
            stopFly()
            Config.FlyEnabled = false
            if Options and Options.FlyEnable then
                task.delay(0.5, function() pcall(function() Options.FlyEnable:SetValue(false) end) end)
            end
            task.delay(1.0, function()
                if Config.HBEEnabled then rescanHBE() end
                if Config.ESPEnabled then refreshESP() end
            end)
        end)

        -- ============================================================
        -- UI construction (color-picker compatibility)
        -- ============================================================
        setLoadingStatus("Building interface...", 0.9)

        Tabs.Combat:CreateSection("Aim Assistance")
        Tabs.Combat:CreateToggle("AimEnable", {
            Title = "Aimlock", Description = "Smoothly tracks the selected target part",
            Default = Config.AimlockEnabled, Callback = function(v) Config.AimlockEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AimFOV", {
            Title = "Aim FOV (screen pixels)", Default = Config.AimlockFOV, Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.AimlockFOV = v end,
        })
        Tabs.Combat:CreateSlider("AimSmooth", {
            Title = "Smoothness", Description = "0 = instant, 0.99 = very slow",
            Default = Config.AimlockSmooth, Min = 0, Max = 0.99, Rounding = 2,
            Callback = function(v) Config.AimlockSmooth = v end,
        })
        Tabs.Combat:CreateSlider("AimPredict", {
            Title = "Prediction (seconds)", Description = "Lead time; 0 disables prediction",
            Default = Config.AimlockPredict, Min = 0, Max = 0.3, Rounding = 2,
            Callback = function(v) Config.AimlockPredict = v end,
        })
        Tabs.Combat:CreateDropdown("AimPart", {
            Title = "Aim Part", Values = { "Head", "Torso", "Nearest" },
            Multi = false, Default = Config.AimlockPart,
            Callback = function(v) Config.AimlockPart = v end,
        })
        Tabs.Combat:CreateDropdown("AimPriority", {
            Title = "Target Priority", Values = { "Crosshair", "Distance" },
            Multi = false, Default = Config.AimlockPriority,
            Callback = function(v) Config.AimlockPriority = v end,
        })
        Tabs.Combat:CreateToggle("AimLock", {
            Title = "Sticky Target", Description = "Keep the current target until it dies or leaves the FOV",
            Default = Config.AimlockLock, Callback = function(v) Config.AimlockLock = v end,
        })

        Tabs.Combat:CreateSection("Triggerbot")
        Tabs.Combat:CreateToggle("TriggerEnable", {
            Title = "Triggerbot", Description = "Fires only when the pointer ray hits a valid enemy; does not move the camera or cursor",
            Default = Config.TriggerEnabled, Callback = function(v) Config.TriggerEnabled = v end,
        })
        Tabs.Combat:CreateSlider("TriggerDelay", {
            Title = "Reaction Delay (seconds)", Default = Config.TriggerDelay, Min = 0.05, Max = 0.5, Rounding = 2,
            Callback = function(v) Config.TriggerDelay = v end,
        })
        Tabs.Combat:CreateSlider("TriggerStable", {
            Title = "Required Target Stability (frames)", Default = Config.TriggerStable, Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.TriggerStable = v end,
        })
        Tabs.Combat:CreateToggle("WallCheck", {
            Title = "Wall Check", Default = Config.WallCheckEnabled,
            Callback = function(v) Config.WallCheckEnabled = v end,
        })

        Tabs.Combat:CreateSection("Auto Kill (client-side limitations)")
        Tabs.Combat:CreateParagraph("AKLimit", {
            Title = "Important Note",
            Content = "Uses the game weapon input path. The client cannot confirm whether the server accepted damage.",
        })
        Tabs.Combat:CreateToggle("AKEnable", {
            Title = "Auto Kill All", Default = Config.AKEnabled,
            Callback = function(v) Config.AKEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AKInterval", {
            Title = "Attack Interval (seconds)", Default = Config.AKInterval, Min = 0.05, Max = 1.0, Rounding = 2,
            Callback = function(v) Config.AKInterval = v end,
        })
        Tabs.Combat:CreateDropdown("AKSelect", {
            Title = "Target Selection", Values = { "Nearest", "Crosshair" },
            Multi = false, Default = Config.AKSelectMode,
            Callback = function(v) Config.AKSelectMode = v end,
        })
        Tabs.Combat:CreateButton({
            Title = "Emergency Stop Auto Kill",
            Callback = function()
                Config.AKEnabled = false
                if Options.AKEnable then pcall(function() Options.AKEnable:SetValue(false) end) end
            end,
        })

        Tabs.Combat:CreateSection("Aura (client-side limitations)")
        Tabs.Combat:CreateParagraph("AuraLimitNote", {
            Title = "Note", Content = "Uses normal weapon input; server-side damage approval cannot be guaranteed.",
        })
        Tabs.Combat:CreateToggle("AuraEnable", {
            Title = "Aura", Default = Config.AuraEnabled,
            Callback = function(v) Config.AuraEnabled = v; if not v then destroyAuraVisual() end end,
        })
        Tabs.Combat:CreateSlider("AuraRadius", {
            Title = "Radius (studs)", Default = Config.AuraRadius, Min = 10, Max = 150, Rounding = 0,
            Callback = function(v) Config.AuraRadius = v end,
        })
        Tabs.Combat:CreateSlider("AuraInterval", {
            Title = "Attack Interval (seconds)", Default = Config.AuraInterval, Min = 0.1, Max = 2.0, Rounding = 2,
            Callback = function(v) Config.AuraInterval = v end,
        })
        Tabs.Combat:CreateSlider("AuraLimit", {
            Title = "Maximum Targets per Cycle", Default = Config.AuraLimit, Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.AuraLimit = v end,
        })
        Tabs.Combat:CreateToggle("AuraShowRadius", {
            Title = "Show Radius Ring", Default = Config.AuraShowRadius,
            Callback = function(v) Config.AuraShowRadius = v end,
        })

        Tabs.Combat:CreateSection("ESP")
        Tabs.Combat:CreateToggle("ESPEnable", {
            Title = "Enemy ESP", Default = Config.ESPEnabled,
            Callback = function(v)
                Config.ESPEnabled = v
                if v then refreshESP()
                else for _, c in ipairs(ESPFolder:GetChildren()) do pcall(function() c:Destroy() end) end end
            end,
        })
        Tabs.Combat:CreateToggle("ESPNames", {
            Title = "Show Names", Default = Config.ESPShowNames,
            Callback = function(v) Config.ESPShowNames = v end,
        })
        Tabs.Combat:CreateToggle("ESPDist", {
            Title = "Show Distance", Default = Config.ESPShowDist,
            Callback = function(v) Config.ESPShowDist = v end,
        })
        Tabs.Combat:CreateToggle("ESPHealth", {
            Title = "Show Health", Default = Config.ESPShowHealth,
            Callback = function(v) Config.ESPShowHealth = v end,
        })

        -- Color picker compatibility: detect the API actually exposed by this Fluent build.
        local function applyESPColor(v)
            if typeof(v) ~= "Color3" then return end
            Config.ESPColor = v
            for _, ch in ipairs(ESPFolder:GetChildren()) do
                if ch:IsA("Highlight") then
                    ch.FillColor = v
                    ch.OutlineColor = v
                elseif ch:IsA("BillboardGui") then
                    for _, label in ipairs(ch:GetChildren()) do
                        if label:IsA("TextLabel") then label.TextColor3 = v end
                    end
                end
            end
        end

        local colorPickerAdded = false
        for _, methodName in ipairs({ "AddColorpicker", "AddColorPicker", "CreateColorpicker", "CreateColorPicker" }) do
            local method = Tabs.Combat[methodName]
            if type(method) == "function" then
                local ok = pcall(function()
                    method(Tabs.Combat, "ESPColor", {
                        Title = "ESP Color",
                        Default = Config.ESPColor,
                        Callback = applyESPColor,
                    })
                end)
                if ok then colorPickerAdded = true; break end
            end
        end

        if not colorPickerAdded then
            local palette = {
                Color3.fromRGB(255, 60, 60),
                Color3.fromRGB(255, 170, 0),
                Color3.fromRGB(80, 200, 255),
                Color3.fromRGB(120, 255, 120),
                Color3.fromRGB(210, 120, 255),
                Color3.fromRGB(255, 255, 255),
            }
            local paletteIndex = 1
            Tabs.Combat:CreateButton({
                Title = "Cycle ESP Color",
                Description = "Color picker API unavailable; click to cycle colors",
                Callback = function()
                    paletteIndex = (paletteIndex % #palette) + 1
                    applyESPColor(palette[paletteIndex])
                end,
            })
        end

        Tabs.Combat:CreateSection("Hitbox Settings")
        Tabs.Combat:CreateToggle("HBEEnable", {
            Title = "Hitbox Expansion", Description = "Client-side visual hitbox adjustment",
            Default = Config.HBEEnabled,
            Callback = function(v)
                Config.HBEEnabled = v
                if v then rescanHBE()
                else for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end end
            end,
        })
        Tabs.Combat:CreateSlider("HBESize", {
            Title = "Hitbox Size", Default = Config.HBESize, Min = 4, Max = 25, Rounding = 0,
            Callback = function(v)
                Config.HBESize = v
                if Config.HBEEnabled then
                    for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
                    rescanHBE()
                end
            end,
        })
        Players.PlayerAdded:Connect(function(plr)
            plr.CharacterAdded:Connect(function()
                task.wait(0.5)
                if Config.HBEEnabled then applyHBE(plr) end
            end)
        end)

        -- Teams / Teleports / Movement / Settings (preserved)
        Tabs.Teams:CreateButton({ Title = "Switch to Neutral",   Callback = function() swapTeam("Neutral")  end })
        Tabs.Teams:CreateButton({ Title = "Switch to Prisoner", Callback = function() swapTeam("Prisoner") end })
        Tabs.Teams:CreateButton({ Title = "Switch to Police",    Callback = function() swapTeam("Police")   end })

        Tabs.TPs:CreateButton({ Title = "Teleport - Escape Point", Description = "-440.34, 947.76, 3.55", Callback = function() teleportTo(Vector3.new(-440.34, 947.76, 3.55)) end })
        Tabs.TPs:CreateButton({ Title = "Teleport - Criminal Area", Description = "-1420.21, 1075.13, 21.45", Callback = function() teleportTo(Vector3.new(-1420.21, 1075.13, 21.45)) end })
        Tabs.TPs:CreateButton({ Title = "Teleport - RPG", Description = "-1153.33, 1058.53, -84.23", Callback = function() teleportTo(Vector3.new(-1153.33, 1058.53, -84.23)) end })
        Tabs.TPs:CreateButton({ Title = "Teleport - Minigun", Description = "-1005.94, 1085.19, -204.55", Callback = function() teleportTo(Vector3.new(-1005.94, 1085.19, -204.55)) end })

        Tabs.Movement:CreateToggle("FlyEnable", {
            Title = "Fly", Description = "WASD movement; Space/Ctrl to ascend or descend",
            Default = Config.FlyEnabled,
            Callback = function(v) Config.FlyEnabled = v; if v then startFly() else stopFly() end end,
        })
        Tabs.Movement:CreateSlider("FlySpeed", {
            Title = "Fly Speed", Default = Config.FlySpeed, Min = 10, Max = 300, Rounding = 0,
            Callback = function(v) Config.FlySpeed = v end,
        })
        Tabs.Movement:CreateToggle("NoClipEnable", {
            Title = "Noclip", Default = Config.NoClipEnabled,
            Callback = function(v) Config.NoClipEnabled = v end,
        })

        Tabs.Settings:CreateToggle("AntiAFK", {
            Title = "Anti-AFK", Default = Config.AntiAFKEnabled,
            Callback = function(v) Config.AntiAFKEnabled = v; if v then startAntiAfk() else stopAntiAfk() end end,
        })
        Tabs.Settings:CreateParagraph("Debug", {
            Title = "Debug Information",
            Content = string.format(
                "RemoteEvent: %s\nTeams: Neutral=%s Prisoner=%s Police=%s\nAim coordinates: pointer-aligned screen space\nColor picker: compatibility fallback enabled",
                RemoteEvent and "Found" or "Not found",
                TeamRefs.Neutral and "ok" or "?",
                TeamRefs.Prisoner and "ok" or "?",
                TeamRefs.Police and "ok" or "?"
            ),
        })

        SaveManager:SetLibrary(Library)
        InterfaceManager:SetLibrary(Library)
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({})
        SaveManager:SetFolder("XenonLIP/configs")
        InterfaceManager:BuildInterfaceSection(Tabs.Settings)
        SaveManager:BuildConfigSection(Tabs.Settings)

        Window:SelectTab(1)
        setLoadingStatus("Ready", 1)
        FinishLoading()

        Library:Notify{
            Title = "Xenon LIP v2.4",
            Content = "Loaded. Aim and trigger use the same pointer coordinates.\nAll Xenon interface text is English.",
            Duration = 8,
        }

        task.spawn(function()
            task.wait(0.25)
            pcall(function() SaveManager:LoadAutoloadConfig() end)
        end)
    end)

    if not okInit then
        local errText = tostring(initErr)
        warn("[Xenon LIP] Load failed:", errText)
        if LoadingStatus and LoadingStatus.Parent then
            LoadingStatus.Text = "Load failed (see console)"
            LoadingStatus.TextColor3 = Color3.fromRGB(255, 90, 90)
        end
        if LoadingFill and LoadingFill.Parent then
            LoadingFill.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
            pcall(function() LoadingFill.Size = UDim2.fromScale(1, 1) end)
        end
    end
end)
