--[[
    Xenon LIP v2.7
    - Triggerbot: head-accurate. Uses live head projection in GetMouseLocation space
      (no GUI-inset offset bug), prediction, convergence check, fires only when the
      live cursor is within 3px of the visible head top.
    - Automatic Strafe: CFrame-based. Uses the CHARACTER's right vector (not camera),
      does NOT call Humanoid:Move, does NOT write WalkSpeed, does NOT touch the camera.
      Character snaps left/right on your screen; restores to origin on disable.
    - All prior fixes retained (cursor-priority silent visual tracking, unified handlers,
      HBE early-out, Fly BodyGyro orientation fix).
]]
if _G.__XenonLIP_Loaded then
    warn("[Xenon LIP] Already loaded; duplicate execution skipped")
    return
end
_G.__XenonLIP_Loaded = true

-- ============================================================
-- Loading screen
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
    if not parented then pcall(function() LoadingGui.Parent = CoreGui end) end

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
                for _, o in ipairs({ card, title, LoadingStatus, barBg, LoadingFill, stroke, bg }) do
                    if o then
                        if o:IsA("Frame") then
                            TweenService:Create(o, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
                        elseif o:IsA("TextLabel") then
                            TweenService:Create(o, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
                        elseif o:IsA("UIStroke") then
                            TweenService:Create(o, TweenInfo.new(0.25), { Transparency = 1 }):Play()
                        end
                    end
                end
            end)
            task.delay(0.4, function() if LoadingGui then pcall(function() LoadingGui:Destroy() end) end end)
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
        setLoadingStatus("Waiting for game...", 0.08)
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
        -- Load libraries
        -- ============================================================
        setLoadingStatus("Loading UI libraries...", 0.25)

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
            if not src then error("Failed to fetch: " .. url) end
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
        fetchAsync("lib",  "https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Fluent.luau", "Fluent.luau")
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

        local Window = Library:CreateWindow{
            Title = "Xenon LIP",
            SubTitle = "v2.7 (head-accurate trigger, CFrame auto-strafe)",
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
            SilentAim = Window:CreateTab{ Title = "Silent Aim", Icon = "target" },
            Teams    = Window:CreateTab{ Title = "Teams",     Icon = "users" },
            TPs      = Window:CreateTab{ Title = "Teleports", Icon = "map-pin" },
            Movement = Window:CreateTab{ Title = "Movement",  Icon = "footprints" },
            Settings = Window:CreateTab{ Title = "Settings",  Icon = "settings" },
        }
        local Options = Library.Options
        pcall(function() InterfaceManager:LoadSettings() end)

        -- ============================================================
        -- Events and team references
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
            -- Aimlock
            AimlockEnabled   = false,
            AimlockFOV       = 250,
            AimlockSmooth    = 0.2,
            AimlockPart      = "Head",
            AimlockPredict   = 0.08,
            AimlockPriority  = "Crosshair",
            AimlockLock      = true,

            -- Silent visual tracking (no hit registration changes)
            SilentVisualEnabled = false,
            SilentSticky = true,
            SilentPrediction = 0.08,
            SilentMode = "Viewport",
            SilentHitChance = 100,
            SilentPart = "Head",
            SilentFOV = 250,
            SilentTeamCheck = true,
            SilentWallCheck = false,
            SilentShowLine = true,
            SilentShowName = true,
            SilentShowFOVCircle = true,
            SilentPriority = "Cursor", -- "Cursor" | "Center" | "Distance"

            -- Triggerbot
            TriggerEnabled   = false,
            TriggerDelay     = 0.20,
            TriggerUseMouse  = true,
            WallCheckEnabled = true,
            TriggerStable    = 3,

            -- HBE (local visual sizing)
            HBEEnabled = false,
            HBESize    = 8,
            HBETeamCheck = true,

            -- ESP
            ESPEnabled     = false,
            ESPShowNames   = true,
            ESPShowDist    = true,
            ESPShowHealth  = true,
            ESPColor       = Color3.fromRGB(255, 60, 60),

            -- Movement
            FlyEnabled    = false,
            FlySpeed      = 60,
            StrafeEnabled = false,
            StrafeSpeed   = 18,
            StrafeDistance = 0.6,
            StrafeSmooth  = 6,
            StrafeRange   = 2.5,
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
            if partName == "UpperTorso" then return c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") end
            if partName == "HumanoidRootPart" then return c:FindFirstChild("HumanoidRootPart") end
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

            function TargetSelector.getCandidates(partName, wallCheck, fovPixels, usePrediction, priorityRef, teamCheck)
                local list = {}
                local myRoot = getRoot()
                if not myRoot then return list end
                local localPos = myRoot.Position
                local camera = Workspace.CurrentCamera or Camera
                if not camera then return list end
                Camera = camera
                local v = camera.ViewportSize
                if not v or v.X <= 0 or v.Y <= 0 then return list end
                local ref = priorityRef or Vector2.new(v.X / 2, v.Y / 2)
                local predictSeconds = (type(usePrediction) == "number") and usePrediction or 0
                for _, plr in ipairs(Players:GetPlayers()) do
                    if isEnemy(plr) and isAlive(plr) then
                        if not (teamCheck and not isEnemy(plr)) then
                            local part = getAimPart(plr, partName)
                            if part then
                                local worldPos = part.Position
                                if predictSeconds > 0 then worldPos = predictPos(part, predictSeconds) end
                                local sp, onScreen = camera:WorldToViewportPoint(worldPos)
                                if onScreen then
                                    local screenPos = Vector2.new(sp.X, sp.Y)
                                    local screenDist = (screenPos - ref).Magnitude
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

        local SilentTargetLine = Instance.new("Frame")
        SilentTargetLine.Name = "SilentTargetLine"
        SilentTargetLine.AnchorPoint = Vector2.new(0, 0.5)
        SilentTargetLine.Size = UDim2.fromOffset(0, 2)
        SilentTargetLine.BackgroundColor3 = Color3.fromRGB(80, 200, 255)
        SilentTargetLine.BorderSizePixel = 0
        SilentTargetLine.Visible = false
        SilentTargetLine.ZIndex = 20
        SilentTargetLine.Parent = IndicatorGui

        local SilentTargetStatus = Instance.new("TextLabel")
        SilentTargetStatus.Name = "SilentTargetStatus"
        SilentTargetStatus.AnchorPoint = Vector2.new(0.5, 0)
        SilentTargetStatus.Size = UDim2.fromOffset(220, 18)
        SilentTargetStatus.BackgroundTransparency = 1
        SilentTargetStatus.TextColor3 = Color3.fromRGB(120, 220, 255)
        SilentTargetStatus.Font = Enum.Font.GothamBold
        SilentTargetStatus.TextSize = 12
        SilentTargetStatus.Visible = false
        SilentTargetStatus.ZIndex = 21
        SilentTargetStatus.Parent = IndicatorGui

        -- FOV circle for the silent tab (Drawing-based)
        local silentFovCircle = Drawing.new("Circle")
        silentFovCircle.Thickness = 1
        silentFovCircle.Transparency = 1
        silentFovCircle.Color = Color3.fromRGB(80, 200, 255)
        silentFovCircle.Filled = false
        silentFovCircle.Radius = Config.SilentFOV
        silentFovCircle.Visible = false

        local function updateAimIndicator(target)
            if not target then
                AimIndicator.Visible = false
                TargetLabel.Visible = false
                return
            end
            local sp, onScreen = Camera:WorldToViewportPoint(target.worldPos)
            if not onScreen then
                AimIndicator.Visible = false
                TargetLabel.Visible = false
                return
            end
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
            if not plr or plr == LocalPlayer then return end
            if Config.HBETeamCheck and not isEnemy(plr) then
                if HBE_Tracked[plr] then
                    local oldRoot = HBE_Tracked[plr]
                    if oldRoot and oldRoot.Parent then
                        local oldSize = oldRoot:GetAttribute("XenonHBE_OrigSize")
                        local oldTrans = oldRoot:GetAttribute("XenonHBE_OrigTrans")
                        local oldCollide = oldRoot:GetAttribute("XenonHBE_OrigCollide")
                        if oldSize then oldRoot.Size = oldSize end
                        if oldTrans then oldRoot.Transparency = oldTrans end
                        if oldCollide ~= nil then oldRoot.CanCollide = oldCollide end
                        oldRoot:SetAttribute("XenonHBE_OrigSize", nil)
                        oldRoot:SetAttribute("XenonHBE_OrigTrans", nil)
                        oldRoot:SetAttribute("XenonHBE_OrigCollide", nil)
                    end
                    HBE_Tracked[plr] = nil
                end
                return
            end
            local character = plr.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if not root then return end
            if HBE_Tracked[plr] == root then
                local s = Vector3.new(Config.HBESize, Config.HBESize, Config.HBESize)
                if root.Size ~= s then root.Size = s end
                return
            end
            if HBE_Tracked[plr] then
                local previous = HBE_Tracked[plr]
                if previous and previous.Parent then
                    local oldSize = previous:GetAttribute("XenonHBE_OrigSize")
                    local oldTrans = previous:GetAttribute("XenonHBE_OrigTrans")
                    local oldCollide = previous:GetAttribute("XenonHBE_OrigCollide")
                    if oldSize then previous.Size = oldSize end
                    if oldTrans then previous.Transparency = oldTrans end
                    if oldCollide ~= nil then previous.CanCollide = oldCollide end
                    previous:SetAttribute("XenonHBE_OrigSize", nil)
                    previous:SetAttribute("XenonHBE_OrigTrans", nil)
                    previous:SetAttribute("XenonHBE_OrigCollide", nil)
                end
            end
            if not root:GetAttribute("XenonHBE_OrigSize") then
                root:SetAttribute("XenonHBE_OrigSize", root.Size)
                root:SetAttribute("XenonHBE_OrigTrans", root.Transparency)
                root:SetAttribute("XenonHBE_OrigCollide", root.CanCollide)
            end
            root.Size = Vector3.new(Config.HBESize, Config.HBESize, Config.HBESize)
            root.Transparency = 0.6
            root.CanCollide = false
            HBE_Tracked[plr] = root
        end
        local function removeHBE(plr)
            local root = HBE_Tracked[plr]
            if root and root.Parent then
                local size = root:GetAttribute("XenonHBE_OrigSize")
                local transparency = root:GetAttribute("XenonHBE_OrigTrans")
                local canCollide = root:GetAttribute("XenonHBE_OrigCollide")
                if size then root.Size = size end
                if transparency then root.Transparency = transparency end
                if canCollide ~= nil then root.CanCollide = canCollide end
                root:SetAttribute("XenonHBE_OrigSize", nil)
                root:SetAttribute("XenonHBE_OrigTrans", nil)
                root:SetAttribute("XenonHBE_OrigCollide", nil)
            end
            HBE_Tracked[plr] = nil
        end
        local function rescanHBE()
            if not Config.HBEEnabled then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then applyHBE(plr)
                elseif HBE_Tracked[plr] then removeHBE(plr) end
            end
        end
        RunService.Heartbeat:Connect(function()
            if not Config.HBEEnabled then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then applyHBE(plr)
                elseif HBE_Tracked[plr] then removeHBE(plr) end
            end
        end)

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
            local list = TargetSelector.getCandidates(Config.AimlockPart, false, Config.AimlockFOV, Config.AimlockPredict, nil, true)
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
            local current = Camera.CFrame
            local desired = CFrame.new(current.Position, target.worldPos)
            Camera.CFrame = current:Lerp(desired, math.clamp(Config.AimlockSmooth, 0, 1))
            updateAimIndicator(target)
        end)

        -- ============================================================
        -- Mouse helpers
        -- ============================================================
        local hasMouseAbs = type(mousemoveabs) == "function"
        local hasMouseRel = type(mousemoverel) == "function"

        local function simulateClick()
            local loc = UserInputService:GetMouseLocation()
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(math.floor(loc.X), math.floor(loc.Y), 0, true, game, 0)
            end)
            task.wait(0.01)
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(math.floor(loc.X), math.floor(loc.Y), 0, false, game, 0)
            end)
        end

        -- ============================================================
        -- Triggerbot (head-accurate)
        -- ============================================================
        local trigLastAt = 0
        local trigLastTarget = nil
        local trigStableFrames = 0
        local trigLocked = nil
        local trigConvergeFrames = 0

        local function aimPointFor(part)
            if not part or not part.Parent then return nil end
            local p = part.Position
            if part.Name == "Head" then
                local ok, size = pcall(function() return part.Size end)
                if ok and size then
                    return p + Vector3.new(0, size.Y * 0.35, 0)
                end
            end
            return p
        end

        local function projectAimToMouseSpace(worldPos)
            local camera = Workspace.CurrentCamera or Camera
            if not camera then return false, 0, 0, 0, 0 end
            Camera = camera
            local vp, onScreen = camera:WorldToViewportPoint(worldPos)
            if not onScreen or vp.Z <= 0 then return false, 0, 0, 0, 0 end
            local viewport = camera.ViewportSize
            if vp.X < 0 or vp.Y < 0 or vp.X > viewport.X or vp.Y > viewport.Y then
                return false, 0, 0, 0, 0
            end
            local inset = GuiService:GetGuiInset()
            local targetX = vp.X + inset.X
            local targetY = vp.Y + inset.Y
            local current = UserInputService:GetMouseLocation()
            local dx = targetX - current.X
            local dy = targetY - current.Y
            local err = math.sqrt(dx * dx + dy * dy)
            return err <= 3, dx, dy, targetX, targetY
        end

        local function moveMouseToward(dx, dy)
            if hasMouseRel then
                local ok = pcall(mousemoverel, dx, dy)
                if ok then return true end
            end
            if hasMouseAbs then
                local cur = UserInputService:GetMouseLocation()
                local ok = pcall(mousemoveabs, cur.X + dx, cur.Y + dy)
                if ok then return true end
            end
            return false
        end

        local function fireAtCurrentCursor()
            local loc = UserInputService:GetMouseLocation()
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(
                    math.floor(loc.X), math.floor(loc.Y), 0, true, game, 0)
            end)
            task.wait(0.01)
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(
                    math.floor(loc.X), math.floor(loc.Y), 0, false, game, 0)
            end)
        end

        RunService.RenderStepped:Connect(function()
            if not Config.TriggerEnabled then
                trigLastTarget = nil
                trigStableFrames = 0
                trigLocked = nil
                trigConvergeFrames = 0
                return
            end
            local tool = getEquippedTool()
            if not tool then
                trigLastTarget = nil
                trigStableFrames = 0
                trigLocked = nil
                trigConvergeFrames = 0
                return
            end

            local list = TargetSelector.getCandidates(
                "Head",
                Config.WallCheckEnabled,
                Config.AimlockFOV,
                Config.AimlockPredict,
                nil,
                true
            )
            if #list == 0 then
                trigLastTarget = nil
                trigStableFrames = 0
                trigLocked = nil
                trigConvergeFrames = 0
                return
            end

            local target = TargetSelector.pickBest(
                list,
                Config.AimlockPriority,
                Config.AimlockLock and trigLastTarget or nil
            )
            if not target then
                trigLastTarget = nil
                trigStableFrames = 0
                trigLocked = nil
                trigConvergeFrames = 0
                return
            end

            if target.player == trigLastTarget then
                trigStableFrames = trigStableFrames + 1
            else
                trigLastTarget = target.player
                trigStableFrames = 1
                trigLocked = nil
                trigConvergeFrames = 0
            end
            if trigStableFrames < Config.TriggerStable then return end

            local aimPart = target.part
            if not aimPart or not aimPart.Parent then
                trigLocked = nil
                return
            end
            local aimWorld = aimPointFor(aimPart)
            if not aimWorld then
                trigLocked = nil
                return
            end

            local aligned, dx, dy = projectAimToMouseSpace(aimWorld)

            if not aligned then
                if moveMouseToward(dx, dy) then
                    trigConvergeFrames = trigConvergeFrames + 1
                    if trigConvergeFrames > 30 then
                        trigLocked = nil
                        trigConvergeFrames = 0
                    end
                end
                return
            end

            local now = tick()
            if now - trigLastAt < Config.TriggerDelay then return end

            trigLastAt = now
            fireAtCurrentCursor()
            trigConvergeFrames = 0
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
            plr.CharacterAdded:Connect(function()
                task.wait(0.5)
                if Config.ESPEnabled and isEnemy(plr) and isAlive(plr) then createESP(plr) end
                if Config.HBEEnabled and isEnemy(plr) then applyHBE(plr) end
            end)
            plr.CharacterRemoving:Connect(function()
                destroyESP(plr)
                removeHBE(plr)
            end)
            if Config.ESPEnabled and isEnemy(plr) and isAlive(plr) then createESP(plr) end
            if Config.HBEEnabled and isEnemy(plr) then applyHBE(plr) end
        end)
        Players.PlayerRemoving:Connect(function(plr)
            destroyESP(plr)
            removeHBE(plr)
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
                flyBody.bg.CFrame = CFrame.lookAt(Vector3.zero, cam.LookVector)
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

        -- ============================================================
        -- Automatic Strafe (CFrame-based, character-relative, no walking)
        --   - Uses CFrame offset on HumanoidRootPart, NOT Humanoid:Move
        --   - Offset along the CHARACTER's right vector (not camera)
        --   - Does not write WalkSpeed
        --   - Does not read or write Camera.CFrame
        -- ============================================================
        local strafeConn = nil
        local strafeHum = nil
        local strafeRoot = nil
        local strafeOriginCFrame = nil
        local strafeStart = 0
        local strafeAppliedOffset = 0

        local function stopStrafe()
            if strafeConn then pcall(function() strafeConn:Disconnect() end); strafeConn = nil end
            if strafeRoot and strafeRoot.Parent and strafeOriginCFrame then
                pcall(function()
                    strafeRoot.CFrame = strafeOriginCFrame
                    strafeRoot.AssemblyLinearVelocity = Vector3.zero
                    strafeRoot.AssemblyAngularVelocity = Vector3.zero
                end)
            end
            strafeHum = nil
            strafeRoot = nil
            strafeOriginCFrame = nil
            strafeAppliedOffset = 0
        end

        local function startStrafe()
            stopStrafe()
            local hum = getHum()
            local root = getRoot()
            if not hum or not root then return end
            strafeHum = hum
            strafeRoot = root
            strafeOriginCFrame = root.CFrame
            strafeStart = os.clock()
            strafeConn = RunService.RenderStepped:Connect(function(dt)
                if not Config.StrafeEnabled then stopStrafe(); return end
                local currentHum = getHum()
                local currentRoot = getRoot()
                if not currentHum or not currentRoot
                    or currentHum ~= strafeHum or currentRoot ~= strafeRoot then
                    stopStrafe()
                    return
                end
                local halfCycle = math.max(0.05, Config.StrafeDistance)
                local phase = (os.clock() - strafeStart) / halfCycle
                local wave = math.sin(phase * math.pi)
                local snap = math.clamp((Config.StrafeSmooth - 1) / 29, 0, 1)
                local signed = (wave >= 0) and 1 or -1
                local blend = wave * (1 - snap) + signed * snap
                if math.abs(blend) < 0.05 then blend = 0 end
                local targetOffset = blend * Config.StrafeRange
                local lerpRate = math.clamp(dt * 30, 0, 1)
                strafeAppliedOffset = strafeAppliedOffset + (targetOffset - strafeAppliedOffset) * lerpRate
                local origin = strafeOriginCFrame
                local right = origin.RightVector
                local newCF = origin + right * strafeAppliedOffset
                currentRoot.CFrame = newCF
                currentRoot.AssemblyLinearVelocity = Vector3.zero
                currentRoot.AssemblyAngularVelocity = Vector3.zero
            end)
        end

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
            stopStrafe()
            if Config.StrafeEnabled then
                task.delay(0.75, function() if Config.StrafeEnabled then startStrafe() end end)
            end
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
        -- UI
        -- ============================================================
        setLoadingStatus("Building interface...", 0.9)

        Tabs.Combat:CreateSection("Aim Assistance")
        Tabs.Combat:CreateToggle("AimEnable", {
            Title = "Aimlock", Description = "Smoothly tracks the selected enemy head.",
            Default = Config.AimlockEnabled, Callback = function(v) Config.AimlockEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AimFOV", {
            Title = "Aim FOV (pixels)", Default = Config.AimlockFOV, Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.AimlockFOV = v end,
        })
        Tabs.Combat:CreateSlider("AimSmooth", {
            Title = "Smoothness", Description = "Lower values move faster; higher values move slower.",
            Default = Config.AimlockSmooth, Min = 0, Max = 0.99, Rounding = 2,
            Callback = function(v) Config.AimlockSmooth = v end,
        })
        Tabs.Combat:CreateSlider("AimPredict", {
            Title = "Prediction (seconds)", Description = "Lead the target; set to 0 to disable.",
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
            Title = "Sticky Target", Description = "Keep the current target until it dies or leaves the FOV.",
            Default = Config.AimlockLock, Callback = function(v) Config.AimlockLock = v end,
        })

        Tabs.Combat:CreateSection("Triggerbot")
        Tabs.Combat:CreateToggle("TriggerEnable", {
            Title = "Triggerbot", Description = "Moves the cursor onto the enemy head, then fires only when verified aligned.",
            Default = Config.TriggerEnabled, Callback = function(v) Config.TriggerEnabled = v end,
        })
        Tabs.Combat:CreateSlider("TriggerDelay", {
            Title = "Reaction Delay (seconds)", Default = Config.TriggerDelay, Min = 0.05, Max = 0.5, Rounding = 2,
            Callback = function(v) Config.TriggerDelay = v end,
        })
        Tabs.Combat:CreateSlider("TriggerStable", {
            Title = "Target Stability (frames)", Default = Config.TriggerStable, Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.TriggerStable = v end,
        })
        Tabs.Combat:CreateToggle("TriggerMouse", {
            Title = "Move Cursor to Target", Default = Config.TriggerUseMouse,
            Callback = function(v) Config.TriggerUseMouse = v end,
        })
        Tabs.Combat:CreateToggle("WallCheck", {
            Title = "Wall Check", Default = Config.WallCheckEnabled,
            Callback = function(v) Config.WallCheckEnabled = v end,
        })

        -- ============================================================
        -- Silent Aim tab (visual target tracking)
        -- ============================================================
        Tabs.SilentAim:CreateSection("Target Tracking")
        Tabs.SilentAim:CreateToggle("SilentVisualEnable", {
            Title = "Enable Target Tracking",
            Description = "Selects and displays a target. Does not redirect shots.",
            Default = Config.SilentVisualEnabled,
            Callback = function(v)
                Config.SilentVisualEnabled = v
                if not v then
                    SilentTargetLine.Visible = false
                    SilentTargetStatus.Visible = false
                    silentFovCircle.Visible = false
                end
            end,
        })
        Tabs.SilentAim:CreateToggle("SilentSticky", {
            Title = "Sticky Aim", Description = "Keeps the selected visual target while it remains valid.",
            Default = Config.SilentSticky,
            Callback = function(v) Config.SilentSticky = v end,
        })
        Tabs.SilentAim:CreateDropdown("SilentMode", {
            Title = "Targeting Mode", Values = { "Raycast", "Viewport" },
            Multi = false, Default = Config.SilentMode,
            Callback = function(v) Config.SilentMode = v end,
        })
        Tabs.SilentAim:CreateDropdown("SilentPriority", {
            Title = "Selection Priority", Values = { "Cursor", "Center", "Distance" },
            Multi = false, Default = Config.SilentPriority,
            Callback = function(v) Config.SilentPriority = v end,
        })
        Tabs.SilentAim:CreateDropdown("SilentPart", {
            Title = "Target Part", Values = { "Head", "HumanoidRootPart", "UpperTorso" },
            Multi = false, Default = Config.SilentPart,
            Callback = function(v) Config.SilentPart = v end,
        })
        Tabs.SilentAim:CreateSlider("SilentFOV", {
            Title = "Target FOV (pixels)", Default = Config.SilentFOV, Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.SilentFOV = v; if silentFovCircle then silentFovCircle.Radius = v end end,
        })
        Tabs.SilentAim:CreateSlider("SilentPrediction", {
            Title = "Visual Prediction (seconds)", Description = "Offsets the target marker using target velocity only.",
            Default = Config.SilentPrediction, Min = 0, Max = 0.3, Rounding = 2,
            Callback = function(v) Config.SilentPrediction = v end,
        })
        Tabs.SilentAim:CreateSlider("SilentHitChance", {
            Title = "Hit Chance Preview (%)", Description = "Display setting only; it does not modify weapon hits.",
            Default = Config.SilentHitChance, Min = 0, Max = 100, Rounding = 0,
            Callback = function(v) Config.SilentHitChance = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentTeamCheck", {
            Title = "Team Check", Default = Config.SilentTeamCheck,
            Callback = function(v) Config.SilentTeamCheck = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentWallCheck", {
            Title = "Wall Check", Default = Config.SilentWallCheck,
            Callback = function(v) Config.SilentWallCheck = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentShowLine", {
            Title = "Draw Cursor-to-Target Line", Default = Config.SilentShowLine,
            Callback = function(v)
                Config.SilentShowLine = v
                if not v then SilentTargetLine.Visible = false end
            end,
        })
        Tabs.SilentAim:CreateToggle("SilentShowName", {
            Title = "Show Target Name", Default = Config.SilentShowName,
            Callback = function(v) Config.SilentShowName = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentShowFOVCircle", {
            Title = "Show FOV Circle", Default = Config.SilentShowFOVCircle,
            Callback = function(v) Config.SilentShowFOVCircle = v end,
        })

        -- ============================================================
        -- Silent visual tracker loop
        -- ============================================================
        local silentLockedPlayer = nil
        RunService.RenderStepped:Connect(function()
            if not Config.SilentVisualEnabled then
                silentLockedPlayer = nil
                SilentTargetLine.Visible = false
                SilentTargetStatus.Visible = false
                silentFovCircle.Visible = false
                return
            end

            local camera = Workspace.CurrentCamera or Camera
            if not camera then return end
            Camera = camera

            local mouse = UserInputService:GetMouseLocation()
            local inset = GuiService:GetGuiInset()
            local cursor = Vector2.new(mouse.X - inset.X, mouse.Y - inset.Y)

            if Config.SilentShowFOVCircle then
                silentFovCircle.Position = cursor
                silentFovCircle.Radius = Config.SilentFOV
                silentFovCircle.Visible = true
            else
                silentFovCircle.Visible = false
            end

            local priorityRef = cursor
            if Config.SilentPriority == "Center" then
                local v = camera.ViewportSize
                priorityRef = Vector2.new(v.X / 2, v.Y / 2)
            end

            local candidates = TargetSelector.getCandidates(
                Config.SilentPart,
                Config.SilentWallCheck,
                Config.SilentFOV,
                Config.SilentPrediction,
                priorityRef,
                Config.SilentTeamCheck
            )

            if Config.SilentMode == "Raycast" then
                local ray = camera:ViewportPointToRay(cursor.X, cursor.Y)
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = { getChar() }
                params.IgnoreWater = true
                local hit = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
                local hitPlayer = nil
                if hit and hit.Instance then
                    local model = hit.Instance:FindFirstAncestorOfClass("Model")
                    hitPlayer = model and Players:GetPlayerFromCharacter(model) or nil
                end
                local filtered = {}
                for _, candidate in ipairs(candidates) do
                    if candidate.player == hitPlayer then table.insert(filtered, candidate) end
                end
                candidates = filtered
            end

            local locked = Config.SilentSticky and silentLockedPlayer or nil
            local pickPriority = (Config.SilentPriority == "Distance") and "Distance" or "Crosshair"
            local target = TargetSelector.pickBest(candidates, pickPriority, locked)
            if not target or not target.part or not target.part.Parent then
                silentLockedPlayer = nil
                SilentTargetLine.Visible = false
                SilentTargetStatus.Visible = false
                return
            end
            silentLockedPlayer = target.player

            local predictedWorld = target.worldPos
            local screen, onScreen = camera:WorldToViewportPoint(predictedWorld)
            if not onScreen or screen.Z <= 0 then
                SilentTargetLine.Visible = false
                SilentTargetStatus.Visible = false
                return
            end

            local destination = Vector2.new(screen.X, screen.Y)
            local delta = destination - cursor
            local length = delta.Magnitude
            SilentTargetLine.Position = UDim2.fromOffset(cursor.X, cursor.Y)
            SilentTargetLine.Size = UDim2.fromOffset(length, 2)
            SilentTargetLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
            SilentTargetLine.Visible = Config.SilentShowLine

            if Config.SilentShowName then
                SilentTargetStatus.Position = UDim2.fromOffset(destination.X, destination.Y + 12)
                SilentTargetStatus.Text = string.format(
                    "%s | %s | %d%%",
                    target.player.Name,
                    Config.SilentMode,
                    Config.SilentHitChance
                )
                SilentTargetStatus.Visible = true
            else
                SilentTargetStatus.Visible = false
            end
        end)

        -- ============================================================
        -- Combat: ESP
        -- ============================================================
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
        Tabs.Combat:AddColorpicker("ESPColor", {
            Title = "ESP Color",
            Default = Config.ESPColor,
            Callback = function(v)
                if typeof(v) == "Color3" then
                    Config.ESPColor = v
                    for _, ch in ipairs(ESPFolder:GetChildren()) do
                        if ch:IsA("Highlight") then
                            ch.FillColor = v
                            ch.OutlineColor = v
                        elseif ch:IsA("BillboardGui") then
                            for _, l in ipairs(ch:GetChildren()) do
                                if l:IsA("TextLabel") then l.TextColor3 = v end
                            end
                        end
                    end
                end
            end,
        })

        Tabs.Combat:CreateSection("Hitbox Settings")
        Tabs.Combat:CreateToggle("HBEEnable", {
            Title = "Hitbox Expansion", Description = "Local visual/debug hitbox sizing. Does not change server hit detection.",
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
        Tabs.Combat:CreateToggle("HBETeamCheck", {
            Title = "HBE Team Check", Description = "Only apply local hitbox sizing to enemy players.",
            Default = Config.HBETeamCheck,
            Callback = function(v)
                Config.HBETeamCheck = v
                if Config.HBEEnabled then
                    for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
                    rescanHBE()
                end
            end,
        })

        -- ============================================================
        -- Teams / TPs / Movement / Settings
        -- ============================================================
        Tabs.Teams:CreateButton({ Title = "Switch to Neutral",   Callback = function() swapTeam("Neutral")  end })
        Tabs.Teams:CreateButton({ Title = "Switch to Prisoner", Callback = function() swapTeam("Prisoner") end })
        Tabs.Teams:CreateButton({ Title = "Switch to Police",    Callback = function() swapTeam("Police")   end })

        Tabs.TPs:CreateButton({ Title = "Teleport - Escape Point", Description = "-440.34, 947.76, 3.55", Callback = function() teleportTo(Vector3.new(-440.34, 947.76, 3.55)) end })
        Tabs.TPs:CreateButton({ Title = "Teleport - Criminal Area", Description = "-1420.21, 1075.13, 21.45", Callback = function() teleportTo(Vector3.new(-1420.21, 1075.13, 21.45)) end })
        Tabs.TPs:CreateButton({ Title = "Teleport - RPG", Description = "-1153.33, 1058.53, -84.23", Callback = function() teleportTo(Vector3.new(-1153.33, 1058.53, -84.23)) end })
        Tabs.TPs:CreateButton({ Title = "Teleport - Minigun", Description = "-1005.94, 1085.19, -204.55", Callback = function() teleportTo(Vector3.new(-1005.94, 1085.19, -204.55)) end })

        Tabs.Movement:CreateToggle("FlyEnable", {
            Title = "Fly", Description = "WASD to move; Space/Ctrl to ascend or descend.",
            Default = Config.FlyEnabled,
            Callback = function(v) Config.FlyEnabled = v; if v then startFly() else stopFly() end end,
        })
        Tabs.Movement:CreateSlider("FlySpeed", {
            Title = "Fly Speed", Default = Config.FlySpeed, Min = 10, Max = 300, Rounding = 0,
            Callback = function(v) Config.FlySpeed = v end,
        })
        Tabs.Movement:CreateSection("Strafe")
        Tabs.Movement:CreateToggle("StrafeEnable", {
            Title = "Automatic Strafe",
            Description = "Snaps the character left/right on your screen. No walking, no camera changes.",
            Default = Config.StrafeEnabled,
            Callback = function(v)
                Config.StrafeEnabled = v
                if v then startStrafe() else stopStrafe() end
            end,
        })
        Tabs.Movement:CreateSlider("StrafeRange", {
            Title = "Strafe Range (studs)", Default = Config.StrafeRange, Min = 0.5, Max = 8, Rounding = 1,
            Callback = function(v) Config.StrafeRange = v end,
        })
        Tabs.Movement:CreateSlider("StrafeDistance", {
            Title = "Strafe Distance (s)", Description = "Seconds per half-cycle; lower = faster snapping.",
            Default = Config.StrafeDistance, Min = 0.1, Max = 2, Rounding = 2,
            Callback = function(v) Config.StrafeDistance = v end,
        })
        Tabs.Movement:CreateSlider("StrafeSmooth", {
            Title = "Strafe Smoothness",
            Description = "0.5 = smooth sway, 30 = hard teleport-style snap.",
            Default = Config.StrafeSmooth, Min = 0.5, Max = 30, Rounding = 1,
            Callback = function(v) Config.StrafeSmooth = v end,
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
                "RemoteEvent: %s\nTeams: Neutral=%s Prisoner=%s Police=%s\nMouse APIs: absolute=%s relative=%s\nColor picker: AddColorpicker (Fluent)\nTrigger: head-accurate (3px tolerance, prediction on)\nStrafe: CFrame offset on HumanoidRootPart; character-relative; no WalkSpeed/camera writes\nSilent Aim: visual target tracking only (no hit registration)",
                RemoteEvent and "Found" or "Not found",
                TeamRefs.Neutral and "ok" or "?",
                TeamRefs.Prisoner and "ok" or "?",
                TeamRefs.Police and "ok" or "?",
                tostring(hasMouseAbs), tostring(hasMouseRel)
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
            Title = "Xenon LIP v2.7",
            Content = "Loaded. Head-accurate trigger and CFrame auto-strafe are active.",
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
            LoadingStatus.Text = "Load failed (check console)"
            LoadingStatus.TextColor3 = Color3.fromRGB(255, 90, 90)
        end
        if LoadingFill and LoadingFill.Parent then
            LoadingFill.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
            pcall(function() LoadingFill.Size = UDim2.fromScale(1, 1) end)
        end
    end
end)
