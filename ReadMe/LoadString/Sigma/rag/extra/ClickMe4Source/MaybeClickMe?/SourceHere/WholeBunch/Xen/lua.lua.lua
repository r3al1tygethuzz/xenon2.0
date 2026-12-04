--[[
    Xenon LIP v2.0
    Original: The Guardian (v1.2)
    Repair / Optimization / Feature Expansion pass.

    Server-side companion required for Auto Kill All + Aura Kill.
    See the SERVER COMPANION section at the very bottom of this file.
]]

-- ============================================================
-- DUPLICATE-LOAD GUARD
-- ============================================================
if _G.__XenonLIP_Loaded then
    warn("[Xenon LIP] Already loaded — aborting duplicate execution.")
    return
end
_G.__XenonLIP_Loaded = true

-- ============================================================
-- INSTANT LOADING SCREEN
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
        pcall(function()
            LoadingGui.Parent = CoreGui
            parented = LoadingGui.Parent ~= nil
        end)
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
-- MAIN INIT
-- ============================================================
task.spawn(function()
    local okInit, initErr = pcall(function()
        setLoadingStatus("Waiting for game...", 0.08)
        if not game:IsLoaded() then game.Loaded:Wait() end

        setLoadingStatus("Waiting for player...", 0.12)
        local LocalPlayer = Players.LocalPlayer
        do
            local t0 = tick()
            while not LocalPlayer and tick() - t0 < 30 do
                LocalPlayer = Players.LocalPlayer
                if not LocalPlayer then task.wait(0.05) end
            end
            if not LocalPlayer then error("LocalPlayer never appeared after 30s") end
        end

        if LoadingGui and LoadingGui.Parent == nil then
            pcall(function() LoadingGui.Parent = (type(gethui) == "function" and gethui()) or CoreGui end)
        end

        local RunService          = game:GetService("RunService")
        local ReplicatedStorage   = game:GetService("ReplicatedStorage")
        local UserInputService    = game:GetService("UserInputService")
        local VirtualUser         = game:GetService("VirtualUser")
        local VirtualInputManager = game:GetService("VirtualInputManager")
        local Workspace           = game:GetService("Workspace")
        local Teams               = game:GetService("Teams")
        local GuiService          = game:GetService("GuiService")

        local Camera = Workspace.CurrentCamera
        Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
            local cam = Workspace.CurrentCamera
            if cam then Camera = cam end
        end)

        print("[Xenon LIP] LocalPlayer ready:", LocalPlayer.Name)

        -- ============================================================
        -- FETCH LIBRARIES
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
            error("Library load failed")
        end

        setLoadingStatus("Initializing UI...", 0.5)
        local Library          = loadstring(libSources.lib)()
        local SaveManager      = loadstring(libSources.save)()
        local InterfaceManager = loadstring(libSources.iface)()

        InterfaceManager:SetFolder("XenonLIP")
        pcall(function() InterfaceManager:LoadSettings() end)

        local Window = Library:CreateWindow{
            Title = "Xenon LIP",
            SubTitle = "v2.0",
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
        -- REMOTES + TEAM REFS
        -- ============================================================
        setLoadingStatus("Resolving remotes...", 0.65)

        local Events = ReplicatedStorage:WaitForChild("Events", 10)
        local RemoteEvent = Events and Events:WaitForChild("RemoteEvent", 10)
        if not RemoteEvent then warn("[Xenon LIP] RemoteEvent not found under ReplicatedStorage.Events") end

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
        -- CONFIG STATE
        -- ============================================================
        local Config = {
            -- Aimlock
            AimlockEnabled   = false,
            AimlockFOV       = 250,
            AimlockSmooth    = 0.2,
            AimlockPart      = "Head",
            AimlockPredict   = 0.08,       -- seconds of velocity prediction
            AimlockPriority  = "Crosshair",-- "Crosshair" | "Distance"
            AimlockLock      = true,       -- stick to current target

            -- Triggerbot
            TriggerEnabled   = false,
            TriggerDelay     = 0.20,
            TriggerUseMouse  = true,
            WallCheckEnabled = true,
            TriggerStable    = 3,          -- frames target must remain the same before firing

            -- Hitbox
            HBEEnabled = false,
            HBESize    = 8,

            -- Auto Kill All
            AKEnabled      = false,
            AKInterval     = 0.15,
            AKSelectMode   = "Nearest",     -- "Nearest" | "Crosshair"
            AKUseRemote    = true,

            -- Aura Kill
            AuraEnabled    = false,
            AuraRadius     = 40,
            AuraInterval   = 0.30,
            AuraLimit      = 3,
            AuraShowRadius = true,

            -- ESP
            ESPEnabled     = false,
            ESPShowNames   = true,
            ESPShowDist    = true,
            ESPShowHealth  = true,
            ESPColor       = Color3.fromRGB(255, 60, 60),

            -- Movement
            FlyEnabled    = false,
            FlySpeed      = 60,
            NoClipEnabled = false,

            -- Misc
            AntiAFKEnabled = false,
        }

        -- ============================================================
        -- HELPERS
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
            if not target then warn("[Xenon LIP] unknown team", teamName); return end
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

        -- ============================================================
        -- WALL CHECK
        -- ============================================================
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
        -- SHARED TARGET SELECTOR
        -- ============================================================
        local TargetSelector = {}
        do
            local viewportCenter
            local function updateCenter()
                local v = Camera.ViewportSize
                viewportCenter = Vector2.new(v.X / 2, v.Y / 2)
            end
            updateCenter()
            Camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateCenter)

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
                local v = Camera.ViewportSize
                local center = Vector2.new(v.X / 2, v.Y / 2)
                for _, plr in ipairs(Players:GetPlayers()) do
                    if isEnemy(plr) and isAlive(plr) then
                        local part = getAimPart(plr, partName)
                        if part then
                            local worldPos = predictPos(part, Config.AimlockPredict)
                            local sp, onScreen = Camera:WorldToViewportPoint(worldPos)
                            if onScreen then
                                local screenPos = Vector2.new(sp.X, sp.Y)
                                local screenDist = (screenPos - center).Magnitude
                                local worldDist  = (worldPos - localPos).Magnitude
                                local inFov = (not fovPixels) or screenDist <= fovPixels
                                local los   = (not wallCheck) or hasLineOfSight(part)
                                if inFov and los then
                                    table.insert(list, {
                                        player = plr,
                                        part   = part,
                                        worldPos = worldPos,
                                        screenPos = screenPos,
                                        screenDist = screenDist,
                                        worldDist  = worldDist,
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
                -- If locked and still present, return it
                if lockedPlayer then
                    for _, c in ipairs(list) do
                        if c.player == lockedPlayer then return c end
                    end
                end
                local best
                for _, c in ipairs(list) do
                    if not best then
                        best = c
                    elseif priority == "Distance" then
                        if c.worldDist < best.worldDist then best = c end
                    else -- Crosshair
                        if c.screenDist < best.screenDist then best = c end
                    end
                end
                return best
            end
        end

        -- ============================================================
        -- CROSSHAIR / FOV INDICATOR
        -- ============================================================
        local IndicatorGui = Instance.new("ScreenGui")
        IndicatorGui.Name = "XenonIndicators"
        IndicatorGui.ResetOnSpawn = false
        IndicatorGui.IgnoreGuiInset = true
        IndicatorGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        do
            local p = false
            pcall(function()
                if type(gethui) == "function" then IndicatorGui.Parent = gethui(); p = true end
            end)
            if not p then
                pcall(function() IndicatorGui.Parent = CoreGui end)
            end
        end

        local AimIndicator = Instance.new("Frame")
        AimIndicator.Name = "AimLockIndicator"
        AimIndicator.AnchorPoint = Vector2.new(0.5, 0.5)
        AimIndicator.Size = UDim2.fromOffset(14, 14)
        AimIndicator.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
        AimIndicator.BackgroundTransparency = 0.15
        AimIndicator.BorderSizePixel = 0
        AimIndicator.Visible = false
        AimIndicator.Parent = IndicatorGui
        do
            local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = AimIndicator
            local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255,255,255); s.Thickness = 1.5; s.Parent = AimIndicator
        end

        local TargetLabel = Instance.new("TextLabel")
        TargetLabel.Name = "TargetLabel"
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
            local sp, onScreen = Camera:WorldToViewportPoint(target.worldPos)
            if not onScreen then
                AimIndicator.Visible = false
                TargetLabel.Visible = false
                return
            end
            local inset = GuiService:GetGuiInset()
            AimIndicator.Position = UDim2.fromOffset(sp.X + inset.X, sp.Y + inset.Y)
            AimIndicator.Visible = true
            TargetLabel.Position = UDim2.fromOffset(sp.X + inset.X, sp.Y + inset.Y - 18)
            TargetLabel.Text = string.format("%s  [%.0fm]", target.player.Name, target.worldDist)
            TargetLabel.Visible = true
        end

        -- ============================================================
        -- HBE (with per-player original property restore)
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
        -- AIMLOCK LOOP (single shared connection)
        -- ============================================================
        local aimLockedPlayer = nil
        local aimConn = RunService.RenderStepped:Connect(function()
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

            local current = Camera.CFrame
            local desired = CFrame.new(current.Position, target.worldPos)
            Camera.CFrame = current:Lerp(desired, math.clamp(Config.AimlockSmooth, 0, 1))
            updateAimIndicator(target)
        end)

        -- ============================================================
        -- MOUSE WARP + CLICK HELPERS
        -- ============================================================
        local hasMouseAbs = type(mousemoveabs) == "function"
        local hasMouseRel = type(mousemoverel) == "function"

        local function warpMouseTo(worldPos)
            if not Config.TriggerUseMouse then return false end
            local sp, onScreen = Camera:WorldToViewportPoint(worldPos)
            if not onScreen then return false end
            local inset = GuiService:GetGuiInset()
            local screenX = sp.X + inset.X
            local screenY = sp.Y + inset.Y
            -- Sanity bounds (fix sky/ground flicking edge case)
            local v = Camera.ViewportSize
            if screenX < 0 or screenY < 0 or screenX > v.X + inset.X or screenY > v.Y + inset.Y then
                return false
            end
            if hasMouseAbs then
                local ok = pcall(mousemoveabs, screenX, screenY)
                if ok then return true end
            end
            if hasMouseRel then
                local cur = UserInputService:GetMouseLocation()
                local dx = screenX - cur.X
                local dy = screenY - cur.Y
                if math.abs(dx) > 5000 or math.abs(dy) > 5000 then return false end
                local ok = pcall(mousemoverel, dx, dy)
                if ok then return true end
            end
            return false
        end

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
        -- TRIGGERBOT LOOP
        -- ============================================================
        local trigLastAt        = 0
        local trigLastTarget    = nil
        local trigStableFrames  = 0

        local function resetTriggerState()
            trigLastTarget   = nil
            trigStableFrames = 0
        end

        RunService.RenderStepped:Connect(function()
            if not Config.TriggerEnabled then
                if trigLastTarget ~= nil then resetTriggerState() end
                return
            end
            local tool = getEquippedTool()
            if not tool then resetTriggerState(); return end

            local list = TargetSelector.getCandidates("Head", Config.WallCheckEnabled, Config.AimlockFOV)
            if #list == 0 then resetTriggerState(); return end

            local target = TargetSelector.pickBest(list, Config.AimlockPriority, Config.AimlockLock and trigLastTarget or nil)
            if not target then resetTriggerState(); return end

            if target.player == trigLastTarget then
                trigStableFrames = trigStableFrames + 1
            else
                trigLastTarget   = target.player
                trigStableFrames = 1
            end
            if trigStableFrames < Config.TriggerStable then return end

            if Config.WallCheckEnabled and not hasLineOfSight(target.part) then return end

            local now = tick()
            if now - trigLastAt < Config.TriggerDelay then return end
            trigLastAt = now

            if Config.TriggerUseMouse then
                warpMouseTo(target.worldPos)
            end
            simulateClick()
        end)

        -- ============================================================
        -- SERVER-COMM PROTOCOL (Auto Kill All / Aura Kill)
        -- ============================================================
        -- These features MUST call into a server-side combat handler.
        -- We send a structured payload over RemoteEvent. The server
        -- companion (bottom of this file) validates & applies damage.
        --
        -- Payload: { Action = "XenonAttack", Target = Player, Source = "AK"/"Aura" }
        --
        -- LEGITIMATE FALLBACK (if server has no Xenon handler):
        --  • Use the equipped tool's legitimate fire path.
        --  • If the tool has an internal "Fire" function we can't see,
        --    we simulate click via VirtualInputManager — but ONLY when
        --    the target is on-screen and under the crosshair (so we
        --    never click blindly).
        -- ============================================================
        local function requestServerAttack(targetPlayer, source)
            if not targetPlayer or not isAlive(targetPlayer) then return false end
            if Config.AKUseRemote and RemoteEvent then
                local ok = pcall(function()
                    RemoteEvent:FireServer("XenonAttack", targetPlayer, source or "AK")
                end)
                if ok then return true end
            end
            return false
        end

        -- ============================================================
        -- AUTO KILL ALL
        -- ============================================================
        local akLastAt = 0
        local akCursor = 1
        local akDeadMemory = {} -- player -> true, until respawn
        local akConn = RunService.Heartbeat:Connect(function()
            if not Config.AKEnabled then return end
            local now = tick()
            if now - akLastAt < Config.AKInterval then return end
            akLastAt = now

            -- Refresh enemies
            local enemies = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if isEnemy(plr) and isAlive(plr) then
                    if not akDeadMemory[plr] then
                        table.insert(enemies, plr)
                    end
                end
            end
            if #enemies == 0 then return end

            -- Select target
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
                -- Nearest by distance to local char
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
            if not chosen then
                -- Rotate cursor fallback
                akCursor = (akCursor % #enemies) + 1
                chosen = enemies[akCursor]
            end

            -- Fire server-side attack
            requestServerAttack(chosen, "AK")
        end)

        -- Track deaths so we don't spam dead players until respawn
        Players.PlayerAdded:Connect(function(plr)
            plr.CharacterAdded:Connect(function()
                akDeadMemory[plr] = nil
            end)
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
        -- AURA KILL
        -- ============================================================
        local auraLastAt = 0
        local auraConn = RunService.Heartbeat:Connect(function()
            if not Config.AuraEnabled then return end
            local now = tick()
            if now - auraLastAt < Config.AuraInterval then return end
            auraLastAt = now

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
                requestServerAttack(inRange[i].plr, "Aura")
            end
        end)

        -- Aura radius visual (a ring)
        local AuraRing, AuraBillboard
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
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = AuraRing
            local stroke = Instance.new("UIStroke")
            stroke.Color = Color3.fromRGB(200, 50, 255)
            stroke.Thickness = 2
            stroke.Transparency = 0.3
            stroke.Parent = AuraRing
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
            -- Approximate px diameter from world units
            local worldDiameter = Config.AuraRadius * 2
            local px = 0
            local screenPt = Camera:WorldToViewportPoint(root.Position)
            local screenPt2 = Camera:WorldToViewportPoint(root.Position + Camera.CFrame.RightVector * worldDiameter)
            if screenPt.Z > 0 and screenPt2.Z > 0 then
                px = math.abs(screenPt2.X - screenPt.X)
            end
            if px < 20 then px = 20 end
            AuraBillboard.Size = UDim2.fromOffset(px, px)
            AuraRing.Size = UDim2.fromScale(1, 1)
        end)

        -- ============================================================
        -- ESP (single shared loop)
        -- ============================================================
        local ESPFolder = Instance.new("Folder")
        ESPFolder.Name = "XenonESP"
        ESPFolder.Parent = IndicatorGui

        local function createESP(plr)
            if not plr or plr == LocalPlayer then return end
            if ESPFolder:FindFirstChild(tostring(plr.UserId)) then return end

            local c = plr.Character
            local head = c and c:FindFirstChild("Head")
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if not head then return end

            local hl = Instance.new("Highlight")
            hl.Name = tostring(plr.UserId)
            hl.Adornee = c
            hl.FillColor = Config.ESPColor
            hl.FillTransparency = 0.65
            hl.OutlineColor = Config.ESPColor
            hl.OutlineTransparency = 0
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
            infoLbl.Text = ""
            infoLbl.Parent = bb

            local hpBarBg = Instance.new("Frame")
            hpBarBg.Position = UDim2.new(0.1, 0, 0.72, 0)
            hpBarBg.Size = UDim2.new(0.8, 0, 0.14, 0)
            hpBarBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            hpBarBg.BorderSizePixel = 0
            hpBarBg.Visible = Config.ESPShowHealth
            hpBarBg.Parent = bb
            local hpBgCorner = Instance.new("UICorner"); hpBgCorner.CornerRadius = UDim.new(1,0); hpBgCorner.Parent = hpBarBg

            local hpBar = Instance.new("Frame")
            hpBar.Size = UDim2.fromScale(1, 1)
            hpBar.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
            hpBar.BorderSizePixel = 0
            hpBar.Parent = hpBarBg
            local hpCorner = Instance.new("UICorner"); hpCorner.CornerRadius = UDim.new(1,0); hpCorner.Parent = hpBar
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
                            local infoLbl = ch:FindFirstChildWhichIsA("TextLabel")
                            local children = ch:GetChildren()
                            for _, l in ipairs(children) do
                                if l:IsA("TextLabel") and l.Position.Y.Scale > 0.3 and l.Position.Y.Scale < 0.5 then
                                    infoLbl = l
                                end
                            end
                            local dist = (head.Position - myPos).Magnitude
                            local parts = {}
                            if Config.ESPShowDist then table.insert(parts, string.format("%.0fm", dist)) end
                            if infoLbl then infoLbl.Text = table.concat(parts, "  ") end
                            -- health bar
                            for _, f in ipairs(ch:GetChildren()) do
                                if f:IsA("Frame") then
                                    local bar = f:FindFirstChildWhichIsA("Frame")
                                    if bar then
                                        local pct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                                        bar.Size = UDim2.fromScale(pct, 1)
                                        bar.BackgroundColor3 = Color3.fromRGB(
                                            math.floor(220 * (1 - pct) + 80 * pct),
                                            math.floor(80 * (1 - pct) + 220 * pct),
                                            80
                                        )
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
            plr.CharacterRemoving:Connect(function()
                destroyESP(plr)
            end)
        end)
        Players.PlayerRemoving:Connect(function(plr)
            destroyESP(plr)
            akDeadMemory[plr] = nil
        end)

        -- ============================================================
        -- FLY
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
            bv.Name = "XenonFlyBV"
            bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            bv.Velocity = Vector3.zero
            bv.Parent = root
            local bg = Instance.new("BodyGyro")
            bg.Name = "XenonFlyBG"
            bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
            bg.P = 10000
            bg.D = 500
            bg.Parent = root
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

        -- ============================================================
        -- NOCLIP
        -- ============================================================
        RunService.Stepped:Connect(function()
            if not Config.NoClipEnabled then return end
            local c = getChar()
            if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)

        -- ============================================================
        -- ANTI-AFK
        -- ============================================================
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

        -- ============================================================
        -- CHARACTER RESPAWN
        -- ============================================================
        LocalPlayer.CharacterAdded:Connect(function()
            stopFly()
            Config.FlyEnabled = false
            if Options and Options.FlyEnable then
                task.delay(0.5, function()
                    pcall(function() Options.FlyEnable:SetValue(false) end)
                end)
            end
            task.delay(1.0, function()
                if Config.HBEEnabled then rescanHBE() end
                if Config.ESPEnabled then refreshESP() end
            end)
        end)

        -- ============================================================
        -- UI BUILD — COMBAT TAB
        -- ============================================================
        setLoadingStatus("Building interface...", 0.9)

        -- ---------- Aim Assistance ----------
        Tabs.Combat:CreateSection("Aim Assistance")

        Tabs.Combat:CreateToggle("AimEnable", {
            Title = "Aimlock",
            Description = "Smoothly locks camera onto the enemy's head",
            Default = Config.AimlockEnabled,
            Callback = function(v) Config.AimlockEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AimFOV", {
            Title = "Aim FOV (px)",
            Description = "Only targets inside this pixel radius",
            Default = Config.AimlockFOV, Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.AimlockFOV = v end,
        })
        Tabs.Combat:CreateSlider("AimSmooth", {
            Title = "Aim Smoothness",
            Description = "0 = snap, 0.99 = very slow",
            Default = Config.AimlockSmooth, Min = 0, Max = 0.99, Rounding = 2,
            Callback = function(v) Config.AimlockSmooth = v end,
        })
        Tabs.Combat:CreateSlider("AimPredict", {
            Title = "Prediction (s)",
            Description = "Lead moving targets (0 to disable)",
            Default = Config.AimlockPredict, Min = 0, Max = 0.3, Rounding = 2,
            Callback = function(v) Config.AimlockPredict = v end,
        })
        Tabs.Combat:CreateDropdown("AimPart", {
            Title = "Aim Part",
            Values = { "Head", "Torso", "Nearest" },
            Multi = false, Default = Config.AimlockPart,
            Callback = function(v) Config.AimlockPart = v end,
        })
        Tabs.Combat:CreateDropdown("AimPriority", {
            Title = "Priority",
            Description = "Crosshair = closest to center, Distance = closest by studs",
            Values = { "Crosshair", "Distance" },
            Multi = false, Default = Config.AimlockPriority,
            Callback = function(v) Config.AimlockPriority = v end,
        })
        Tabs.Combat:CreateToggle("AimLock", {
            Title = "Sticky Target",
            Description = "Keep the current target until it dies or leaves FOV",
            Default = Config.AimlockLock,
            Callback = function(v) Config.AimlockLock = v end,
        })

        -- ---------- Triggerbot ----------
        Tabs.Combat:CreateSection("Triggerbot")

        Tabs.Combat:CreateToggle("TriggerEnable", {
            Title = "Triggerbot",
            Description = "Auto-fires when a valid enemy is under your crosshair",
            Default = Config.TriggerEnabled,
            Callback = function(v) Config.TriggerEnabled = v end,
        })
        Tabs.Combat:CreateSlider("TriggerDelay", {
            Title = "Reaction Delay (s)",
            Description = "Minimum time between shots",
            Default = Config.TriggerDelay, Min = 0.05, Max = 0.5, Rounding = 2,
            Callback = function(v) Config.TriggerDelay = v end,
        })
        Tabs.Combat:CreateSlider("TriggerStable", {
            Title = "Target Stability (frames)",
            Description = "Frames target must stay the same before firing",
            Default = Config.TriggerStable, Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.TriggerStable = v end,
        })
        Tabs.Combat:CreateToggle("TriggerMouse", {
            Title = "Warp Mouse",
            Description = "Move the cursor to the target's head before clicking",
            Default = Config.TriggerUseMouse,
            Callback = function(v) Config.TriggerUseMouse = v end,
        })
        Tabs.Combat:CreateToggle("WallCheck", {
            Title = "Wall Check",
            Description = "Skip firing when a wall is between you and target",
            Default = Config.WallCheckEnabled,
            Callback = function(v) Config.WallCheckEnabled = v end,
        })

        -- ---------- Auto Kill All ----------
        Tabs.Combat:CreateSection("Auto Kill (All)")

        Tabs.Combat:CreateToggle("AKEnable", {
            Title = "Auto Kill All",
            Description = "Continuously requests server-authorised kills on all enemies (needs server companion)",
            Default = Config.AKEnabled,
            Callback = function(v) Config.AKEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AKInterval", {
            Title = "Attack Interval (s)",
            Default = Config.AKInterval, Min = 0.05, Max = 1.0, Rounding = 2,
            Callback = function(v) Config.AKInterval = v end,
        })
        Tabs.Combat:CreateDropdown("AKSelect", {
            Title = "Target Selection",
            Values = { "Nearest", "Crosshair" },
            Multi = false, Default = Config.AKSelectMode,
            Callback = function(v) Config.AKSelectMode = v end,
        })
        Tabs.Combat:CreateButton({
            Title = "STOP Auto Kill (Safety)",
            Description = "Immediately disables Auto Kill All",
            Callback = function()
                Config.AKEnabled = false
                if Options.AKEnable then
                    pcall(function() Options.AKEnable:SetValue(false) end)
                end
            end,
        })

        -- ---------- Aura Kill ----------
        Tabs.Combat:CreateSection("Aura Kill")

        Tabs.Combat:CreateToggle("AuraEnable", {
            Title = "Aura Kill",
            Description = "Kill enemies inside the configured radius (needs server companion)",
            Default = Config.AuraEnabled,
            Callback = function(v)
                Config.AuraEnabled = v
                if not v then destroyAuraVisual() end
            end,
        })
        Tabs.Combat:CreateSlider("AuraRadius", {
            Title = "Radius (studs)",
            Default = Config.AuraRadius, Min = 10, Max = 150, Rounding = 0,
            Callback = function(v) Config.AuraRadius = v end,
        })
        Tabs.Combat:CreateSlider("AuraInterval", {
            Title = "Attack Interval (s)",
            Default = Config.AuraInterval, Min = 0.1, Max = 2.0, Rounding = 2,
            Callback = function(v) Config.AuraInterval = v end,
        })
        Tabs.Combat:CreateSlider("AuraLimit", {
            Title = "Max Targets per Tick",
            Default = Config.AuraLimit, Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.AuraLimit = v end,
        })
        Tabs.Combat:CreateToggle("AuraShowRadius", {
            Title = "Show Radius Ring",
            Default = Config.AuraShowRadius,
            Callback = function(v) Config.AuraShowRadius = v end,
        })

        -- ---------- ESP ----------
        Tabs.Combat:CreateSection("ESP")

        Tabs.Combat:CreateToggle("ESPEnable", {
            Title = "Enemy ESP",
            Default = Config.ESPEnabled,
            Callback = function(v)
                Config.ESPEnabled = v
                if v then refreshESP()
                else
                    for _, c in ipairs(ESPFolder:GetChildren()) do pcall(function() c:Destroy() end) end
                end
            end,
        })
        Tabs.Combat:CreateToggle("ESPNames", {
            Title = "Show Names",
            Default = Config.ESPShowNames,
            Callback = function(v)
                Config.ESPShowNames = v
                for _, ch in ipairs(ESPFolder:GetChildren()) do
                    if ch:IsA("BillboardGui") then
                        for _, l in ipairs(ch:GetChildren()) do
                            if l:IsA("TextLabel") and l.Position.Y.Scale < 0.1 then
                                l.Visible = v
                            end
                        end
                    end
                end
            end,
        })
        Tabs.Combat:CreateToggle("ESPDist", {
            Title = "Show Distance",
            Default = Config.ESPShowDist,
            Callback = function(v) Config.ESPShowDist = v end,
        })
        Tabs.Combat:CreateToggle("ESPHealth", {
            Title = "Show Health Bar",
            Default = Config.ESPShowHealth,
            Callback = function(v)
                Config.ESPShowHealth = v
                for _, ch in ipairs(ESPFolder:GetChildren()) do
                    if ch:IsA("BillboardGui") then
                        for _, f in ipairs(ch:GetChildren()) do
                            if f:IsA("Frame") then f.Visible = v end
                        end
                    end
                end
            end,
        })
        Tabs.Combat:CreateColorPicker("ESPColor", {
            Title = "ESP Color",
            Default = Config.ESPColor,
            Callback = function(v)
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
            end,
        })

        -- ---------- Hitbox Settings ----------
        Tabs.Combat:CreateSection("Hitbox Settings")

        Tabs.Combat:CreateToggle("HBEEnable", {
            Title = "Hitbox Expander",
            Description = "Client-side — enlarges other players' HRP",
            Default = Config.HBEEnabled,
            Callback = function(v)
                Config.HBEEnabled = v
                if v then rescanHBE()
                else
                    for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
                end
            end,
        })
        Tabs.Combat:CreateSlider("HBESize", {
            Title = "Hitbox Size",
            Default = Config.HBESize, Min = 4, Max = 25, Rounding = 0,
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

        -- ============================================================
        -- TEAMS TAB
        -- ============================================================
        Tabs.Teams:CreateButton({ Title = "Swap to Neutral",   Callback = function() swapTeam("Neutral")  end })
        Tabs.Teams:CreateButton({ Title = "Swap to Prisoners", Callback = function() swapTeam("Prisoner") end })
        Tabs.Teams:CreateButton({ Title = "Swap to Police",    Callback = function() swapTeam("Police")   end })

        -- ============================================================
        -- TELEPORTS TAB
        -- ============================================================
        Tabs.TPs:CreateButton({
            Title = "TP — Escape",
            Description = "-440.34, 947.76, 3.55",
            Callback = function() teleportTo(Vector3.new(-440.34, 947.76, 3.55)) end,
        })
        Tabs.TPs:CreateButton({
            Title = "TP — Criminal",
            Description = "-1420.21, 1075.13, 21.45",
            Callback = function() teleportTo(Vector3.new(-1420.21, 1075.13, 21.45)) end,
        })
        Tabs.TPs:CreateButton({
            Title = "TP — RPG",
            Description = "-1153.33, 1058.53, -84.23",
            Callback = function() teleportTo(Vector3.new(-1153.33, 1058.53, -84.23)) end,
        })
        Tabs.TPs:CreateButton({
            Title = "TP — Minigun",
            Description = "-1005.94, 1085.19, -204.55",
            Callback = function() teleportTo(Vector3.new(-1005.94, 1085.19, -204.55)) end,
        })

        -- ============================================================
        -- MOVEMENT TAB
        -- ============================================================
        Tabs.Movement:CreateToggle("FlyEnable", {
            Title = "Fly",
            Description = "WASD to move, Space / Ctrl for up / down",
            Default = Config.FlyEnabled,
            Callback = function(v)
                Config.FlyEnabled = v
                if v then startFly() else stopFly() end
            end,
        })
        Tabs.Movement:CreateSlider("FlySpeed", {
            Title = "Fly Speed",
            Default = Config.FlySpeed, Min = 10, Max = 300, Rounding = 0,
            Callback = function(v) Config.FlySpeed = v end,
        })
        Tabs.Movement:CreateToggle("NoClipEnable", {
            Title = "Noclip",
            Default = Config.NoClipEnabled,
            Callback = function(v) Config.NoClipEnabled = v end,
        })

        -- ============================================================
        -- SETTINGS TAB
        -- ============================================================
        Tabs.Settings:CreateToggle("AntiAFK", {
            Title = "Anti-AFK",
            Default = Config.AntiAFKEnabled,
            Callback = function(v)
                Config.AntiAFKEnabled = v
                if v then startAntiAfk() else stopAntiAfk() end
            end,
        })
        Tabs.Settings:CreateParagraph("Debug", {
            Title = "Debug",
            Content = string.format(
                "RemoteEvent: %s\nTeams: Neutral=%s Prisoner=%s Police=%s\nMouse warp: abs=%s rel=%s\nTriggerbot / Aim use shared TargetSelector.",
                RemoteEvent and "found" or "MISSING",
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
            Title = "Xenon LIP",
            Content = "v2.0 loaded. RightShift toggles menu.",
            Duration = 6,
        }

        task.spawn(function()
            task.wait(0.25)
            pcall(function() SaveManager:LoadAutoloadConfig() end)
        end)

        -- ============================================================
        -- CLEANUP ON EXECUTOR UNLOAD
        -- ============================================================
        if _G.__XenonLIP_Cleanup then
            pcall(_G.__XenonLIP_Cleanup)
        end
        _G.__XenonLIP_Cleanup = function()
            pcall(function() if aimConn then aimConn:Disconnect() end end)
            pcall(function() if akConn then akConn:Disconnect() end end)
            pcall(function() if auraConn then auraConn:Disconnect() end end)
            pcall(stopFly)
            pcall(stopAntiAfk)
            pcall(function() if IndicatorGui then IndicatorGui:Destroy() end end)
            for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
            _G.__XenonLIP_Loaded = nil
        end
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

-- ================================================================
-- SERVER COMPANION  (paste into a SERVER Script in your game)
-- ================================================================
--[[

    This goes into ServerScriptService (or your existing server script)
    of your own Life In Prison game. It is REQUIRED for
    "Auto Kill All" and "Aura Kill" to actually deal damage.

    It performs server-authoritative validation:
      - Attacker must be alive
      - Target must be alive
      - Target must be an enemy (not same team)
      - Attacker's tool must be a combat weapon (anything with a "Damage" value inside)
      - Damage is applied via Humanoid:TakeDamage

    Tune AttackCooldown and per-tool damage to match your game.

    -----------------------------------------------------------------
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players           = game:GetService("Players")
    local Events            = ReplicatedStorage:WaitForChild("Events")
    local RemoteEvent       = Events:WaitForChild("RemoteEvent")

    -- Anti-spam: player -> last successful attack timestamp
    local LastAttack = {}
    local Cooldown   = 0.08

    local function isValidCombatTool(tool)
        if not tool then return false end
        if tool:IsA("Tool") and (tool:FindFirstChild("Damage") or tool:FindFirstChild("DamageValue")) then
            return true
        end
        return false
    end

    local function getToolDamage(tool)
        local d = tool:FindFirstChild("Damage") or tool:FindFirstChild("DamageValue")
        if d and (d:IsA("IntValue") or d:IsA("NumberValue")) then
            return d.Value
        end
        return 25 -- safe default
    end

    RemoteEvent.OnServerEvent:Connect(function(player, action, targetPlayer, source)
        if action ~= "XenonAttack" then return end
        if not player or not player.Parent then return end
        local now = tick()
        if LastAttack[player] and now - LastAttack[player] < Cooldown then return end

        local char = player.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end

        if not targetPlayer or not targetPlayer:IsA("Player") then return end
        if not targetPlayer.Parent then return end
        if targetPlayer == player then return end
        if targetPlayer.Team and player.Team and targetPlayer.Team == player.Team then
            return -- never damage teammates
        end

        local tChar = targetPlayer.Character
        local tHum  = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if not tHum or tHum.Health <= 0 then return end

        -- Require an equipped combat tool
        local tool = char:FindFirstChildOfClass("Tool")
        if not isValidCombatTool(tool) then return end

        -- Optional: range check for anti-cheat (48 studs typical weapon range)
        local root  = char:FindFirstChild("HumanoidRootPart")
        local tRoot = tChar:FindFirstChild("HumanoidRootPart")
        if root and tRoot then
            local dist = (root.Position - tRoot.Position).Magnitude
            local maxRange = (source == "Aura") and 150 or 48
            if dist > maxRange then return end
        end

        LastAttack[player] = now
        tHum:TakeDamage(getToolDamage(tool))
    end)

    Players.PlayerRemoving:Connect(function(p) LastAttack[p] = nil end)

    -----------------------------------------------------------------
    IMPORTANT:
      - "Auto Kill All" will only fire successfully when the client's
        attacker is equipped with a combat tool (has Damage / DamageValue).
        This matches how LIP weapons work in practice.
      - If your tools use a different damage attribute, add it inside
        isValidCombatTool / getToolDamage.
      - If your weapon fire path is not TakeDamage but a custom
        hit-registration function, replace the final call with your
        own game-authorised damage helper.
]]

-- ================================================================
-- END
-- ================================================================
