--LIFE IN PRISION SCRIPT
--MADE BY THE GUARDIAN 
--I AM THE GUARDIAN--
-- Life In Prison — Xenon v1.2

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
            SubTitle = "v1.2",
            TabWidth = 140,
            Size = UDim2.fromOffset(600, 420),
            Resize = true,
            MinSize = Vector2.new(460, 360),
            Acrylic = true,
            Theme = "Darker",
            MinimizeKey = Enum.KeyCode.RightShift,
            Alignment = InterfaceManager.Settings and InterfaceManager.Settings.Alignment or "Left",
        }

        local Tabs = {
            Combat   = Window:CreateTab{ Title = "Combat",   Icon = "crosshair" },
            Teams    = Window:CreateTab{ Title = "Teams",    Icon = "users" },
            TPs      = Window:CreateTab{ Title = "Teleports",Icon = "map-pin" },
            Movement = Window:CreateTab{ Title = "Movement", Icon = "footprints" },
            Settings = Window:CreateTab{ Title = "Settings", Icon = "settings" },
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
        -- STATE
        -- ============================================================
        local AimlockEnabled  = false
        local AimlockFOV      = 250
        local AimlockSmooth   = 0.2
        local AimlockPart     = "Head"

        local TriggerEnabled   = false
        local TriggerDelay     = 0.2
        local TriggerUseMouse  = true
        local WallCheckEnabled = true

        local HBEEnabled      = false
        local HBESize         = 8

        local FlyEnabled      = false
        local FlySpeed        = 60
        local flyBody         = nil
        local flyConn         = nil

        local NoClipEnabled   = false

        local AntiAFKEnabled  = false
        local antiAfkConn     = nil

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
            local c = plr.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            return h and h.Health > 0
        end
        local function getAimPart(plr, partName)
            local c = plr.Character
            if not c then return nil end
            if partName == "Head" then return c:FindFirstChild("Head") end
            if partName == "Torso" then return c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso") end
            if partName == "Nearest" then
                for _, n in ipairs({"Head", "Torso", "UpperTorso", "HumanoidRootPart"}) do
                    local p = c:FindFirstChild(n)
                    if p then return p end
                end
            end
            return c:FindFirstChild("Head")
        end

        -- Team swap: one-shot through Neutral.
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
        -- HBE
        -- ============================================================
        local HBE_Tracked = {}
        local function applyHBE(plr)
            if plr == LocalPlayer then return end
            local c = plr.Character
            local root = c and c:FindFirstChild("HumanoidRootPart")
            if not root then return end
            if root:GetAttribute("XenonHBE_Orig") then return end
            root:SetAttribute("XenonHBE_Orig", root.Size)
            root.Size = Vector3.new(HBESize, HBESize, HBESize)
            root.Transparency = 0.6
            root.CanCollide = false
            HBE_Tracked[plr] = true
        end
        local function removeHBE(plr)
            local c = plr.Character
            local root = c and c:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local orig = root:GetAttribute("XenonHBE_Orig")
            if orig then
                root.Size = orig
                root.Transparency = 0
                root.CanCollide = true
                root:RemoveAttribute("XenonHBE_Orig")
            end
            HBE_Tracked[plr] = nil
        end
        local function rescanHBE()
            if not HBEEnabled then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then applyHBE(plr) end
            end
        end

        -- ============================================================
        -- AIMLOCK
        -- ============================================================
        local function findAimTarget()
            local viewport = Camera.ViewportSize
            local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
            local best, bestDist = nil, AimlockFOV
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) and plr.Team ~= LocalPlayer.Team then
                    local part = getAimPart(plr, AimlockPart)
                    if part then
                        local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if d < bestDist then
                                bestDist = d
                                best = { player = plr, part = part }
                            end
                        end
                    end
                end
            end
            return best
        end

        RunService.RenderStepped:Connect(function()
            if not AimlockEnabled then return end
            local t = findAimTarget()
            if not t or not t.part then return end
            local current = Camera.CFrame
            local desired = CFrame.new(current.Position, t.part.Position)
            Camera.CFrame = current:Lerp(desired, math.clamp(AimlockSmooth, 0, 1))
        end)

        -- ============================================================
        -- MOUSE WARP
        -- ============================================================
        local hasMouseAbs = type(mousemoveabs) == "function"
        local hasMouseRel = type(mousemoverel) == "function"

        local function warpMouseTo(worldPos)
            if not TriggerUseMouse then return false end
            local sp, onScreen = Camera:WorldToViewportPoint(worldPos)
            if not onScreen then return false end
            local inset = GuiService:GetGuiInset()
            local screenX = sp.X + inset.X
            local screenY = sp.Y + inset.Y
            if hasMouseAbs then
                local ok = pcall(mousemoveabs, screenX, screenY)
                if ok then return true end
            end
            if hasMouseRel then
                local cur = UserInputService:GetMouseLocation()
                local dx = screenX - (cur.X + inset.X)
                local dy = screenY - (cur.Y + inset.Y)
                local ok = pcall(mousemoverel, dx, dy)
                if ok then return true end
            end
            return false
        end
                -- ============================================================
        -- TRIGGERBOT — click simulation with stable-target filter
        -- ============================================================
        local lastTriggerAt = 0
        local lastTargetPlayer = nil
        local stableTargetFrames = 0

        local function simulateClick()
            local loc = UserInputService:GetMouseLocation()
            local ok1, err1 = pcall(function()
                VirtualInputManager:SendMouseButtonEvent(
                    math.floor(loc.X), math.floor(loc.Y),
                    0, true, game, 0
                )
            end)
            local ok2, err2 = pcall(function()
                VirtualInputManager:SendMouseButtonEvent(
                    math.floor(loc.X), math.floor(loc.Y),
                    0, false, game, 0
                )
            end)
            if not ok1 then warn("[Xenon] down err:", err1) end
            if not ok2 then warn("[Xenon] up err:", err2) end
        end

        RunService.RenderStepped:Connect(function()
            if not TriggerEnabled then
                lastTargetPlayer = nil
                stableTargetFrames = 0
                return
            end

            local tool = getEquippedTool()
            if not tool then
                lastTargetPlayer = nil
                stableTargetFrames = 0
                return
            end

            local t = findAimTarget()
            if not t or not t.part then
                lastTargetPlayer = nil
                stableTargetFrames = 0
                return
            end

            -- target stability: require the same player for 2+ frames
            -- so we don't waste clicks flickering between two enemies
            if t.player == lastTargetPlayer then
                stableTargetFrames = stableTargetFrames + 1
            else
                lastTargetPlayer = t.player
                stableTargetFrames = 1
            end
            if stableTargetFrames < 2 then return end

            -- wall check
            if WallCheckEnabled and not hasLineOfSight(t.part) then return end

            -- cooldown
            local now = tick()
            if now - lastTriggerAt < TriggerDelay then return end

            -- warp mouse to target head
            if TriggerUseMouse then
                warpMouseTo(t.part.Position)
            end

            -- click
            lastTriggerAt = now
            simulateClick()
        end)

        -- ============================================================
        -- FLY
        -- ============================================================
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
                if not FlyEnabled or not flyBody or not flyBody.root.Parent then return end
                local cam = Camera.CFrame
                local move = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0,1,0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0,1,0) end
                flyBody.bv.Velocity = move.Magnitude > 0 and move.Unit * FlySpeed or Vector3.zero
                flyBody.bg.CFrame = CFrame.new(Vector3.zero, cam.LookVector)
            end)
        end

        local function stopFly()
            if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
            if flyBody then
                pcall(function() flyBody.bv:Destroy() end)
                pcall(function() flyBody.bg:Destroy() end)
                if flyBody.hum then flyBody.hum.PlatformStand = false end
                flyBody = nil
            end
        end

        -- ============================================================
        -- NOCLIP
        -- ============================================================
        RunService.Stepped:Connect(function()
            if not NoClipEnabled then return end
            local c = getChar()
            if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)

        -- ============================================================
        -- ANTI-AFK
        -- ============================================================
        local function startAntiAfk()
            if antiAfkConn then return end
            antiAfkConn = LocalPlayer.Idled:Connect(function()
                if not AntiAFKEnabled then return end
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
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
            FlyEnabled = false
            task.delay(0.5, function()
                if Options and Options.FlyEnable then
                    pcall(function() Options.FlyEnable:SetValue(false) end)
                end
            end)
        end)

        -- ============================================================
        -- UI BUILD
        -- ============================================================
        setLoadingStatus("Building interface...", 0.9)

        -- COMBAT
        Tabs.Combat:CreateToggle("AimEnable", {
            Title = "Aimlock",
            Description = "locks camera onto nearest enemy",
            Default = false,
            Callback = function(v) AimlockEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AimFOV", {
            Title = "Aim FOV",
            Default = AimlockFOV,
            Min = 50, Max = 800, Rounding = 0,
            Callback = function(v) AimlockFOV = v end,
        })
        Tabs.Combat:CreateSlider("AimSmooth", {
            Title = "Smoothness",
            Description = "0 = snap, 1 = slow",
            Default = AimlockSmooth,
            Min = 0, Max = 0.99, Rounding = 2,
            Callback = function(v) AimlockSmooth = v end,
        })
        Tabs.Combat:CreateDropdown("AimPart", {
            Title = "Aim Part",
            Values = { "Head", "Torso", "Nearest" },
            Multi = false,
            Default = "Head",
            Callback = function(v) AimlockPart = v end,
        })
        Tabs.Combat:CreateToggle("TriggerEnable", {
            Title = "Triggerbot",
            Description = "moves mouse to target and simulates a click",
            Default = false,
            Callback = function(v) TriggerEnabled = v end,
        })
        Tabs.Combat:CreateSlider("TriggerDelay", {
            Title = "Trigger Delay (s)",
            Description = "0.2 = 5 shots/sec (recommended for LIP)",
            Default = 0.2,
            Min = 0.05, Max = 0.5, Rounding = 2,
            Callback = function(v) TriggerDelay = v end,
        })
        Tabs.Combat:CreateToggle("TriggerMouse", {
            Title = "Warp Mouse",
            Description = "moves your cursor to the target's head before clicking",
            Default = true,
            Callback = function(v) TriggerUseMouse = v end,
        })
        Tabs.Combat:CreateToggle("WallCheck", {
            Title = "Wall Check",
            Description = "skips firing when a wall is between you and the target",
            Default = true,
            Callback = function(v) WallCheckEnabled = v end,
        })
        Tabs.Combat:CreateToggle("HBEEnable", {
            Title = "Hitbox Expander",
            Description = "enlarges other players' HRP (client-side)",
            Default = false,
            Callback = function(v)
                HBEEnabled = v
                if v then rescanHBE()
                else for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end end
            end,
        })
        Tabs.Combat:CreateSlider("HBESize", {
            Title = "Hitbox Size",
            Default = HBESize,
            Min = 4, Max = 25, Rounding = 0,
            Callback = function(v)
                HBESize = v
                if HBEEnabled then
                    for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
                    rescanHBE()
                end
            end,
        })

        Players.PlayerAdded:Connect(function(plr)
            plr.CharacterAdded:Connect(function()
                task.wait(0.5)
                if HBEEnabled then applyHBE(plr) end
            end)
        end)

        -- TEAMS
        Tabs.Teams:CreateButton({
            Title = "Swap to Neutral",
            Callback = function() swapTeam("Neutral") end,
        })
        Tabs.Teams:CreateButton({
            Title = "Swap to Prisoners",
            Callback = function() swapTeam("Prisoner") end,
        })
        Tabs.Teams:CreateButton({
            Title = "Swap to Police",
            Callback = function() swapTeam("Police") end,
        })

        -- TELEPORTS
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

        -- MOVEMENT
        Tabs.Movement:CreateToggle("FlyEnable", {
            Title = "Fly",
            Description = "WASD to move, Space/Ctrl for up/down",
            Default = false,
            Callback = function(v)
                FlyEnabled = v
                if v then startFly() else stopFly() end
            end,
        })
        Tabs.Movement:CreateSlider("FlySpeed", {
            Title = "Fly Speed",
            Default = FlySpeed,
            Min = 10, Max = 300, Rounding = 0,
            Callback = function(v) FlySpeed = v end,
        })
        Tabs.Movement:CreateToggle("NoClipEnable", {
            Title = "Noclip",
            Default = false,
            Callback = function(v) NoClipEnabled = v end,
        })

        -- SETTINGS
        Tabs.Settings:CreateToggle("AntiAFK", {
            Title = "Anti-AFK",
            Default = false,
            Callback = function(v)
                AntiAFKEnabled = v
                if v then startAntiAfk() else stopAntiAfk() end
            end,
        })
        Tabs.Settings:CreateParagraph("Debug", {
            Title = "Debug",
            Content = string.format(
                "RemoteEvent: %s\nTeams: Neutral=%s Prisoner=%s Police=%s\nMouse warp: abs=%s rel=%s",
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
            Content = "Loaded. RightShift toggles menu.",
            Duration = 6,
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
