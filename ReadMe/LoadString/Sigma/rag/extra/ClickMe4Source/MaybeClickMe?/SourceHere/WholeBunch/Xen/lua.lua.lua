--[[
    Xenon LIP v3.4
    - Mouse-lock: hover a player inside the FOV, hold RMB (or configurable key),
      cursor snaps to their head and tracks until release.
    - Noclip: fixed ragdoll/stun fall-through. rescan on Heartbeat, reapply
      CanCollide = false every frame while enabled.
    - HBE: resizes every BasePart in the character (R15 compatible) instead of
      just HumanoidRootPart. logs to console on apply.
    - All prior features: aimlock, autoshoot, silent aim, ESP, spectate, teams,
      TP arrest, teleports, movement, spinbot.
]]
if _G.__XenonLIP_Loaded then
    warn("[Xenon LIP] Already loaded; duplicate execution skipped")
    return
end
_G.__XenonLIP_Loaded = true

local TweenService = game:GetService("TweenService")
local CoreGui      = game:GetService("CoreGui")
local Players      = game:GetService("Players")

-- ============================================================
-- Loading screen
-- ============================================================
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
-- Main init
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
            SubTitle = "v3.4 (mouse-lock, fixed noclip, fixed HBE)",
            TabWidth = 150,
            Size = UDim2.fromOffset(660, 480),
            Resize = true,
            MinSize = Vector2.new(480, 380),
            Acrylic = true,
            Theme = "Darker",
            MinimizeKey = Enum.KeyCode.RightShift,
            Alignment = InterfaceManager.Settings and InterfaceManager.Settings.Alignment or "Left",
        }

        local Tabs = {
            Combat    = Window:CreateTab{ Title = "Combat",    Icon = "crosshair" },
            MouseLock = Window:CreateTab{ Title = "Mouse Lock", Icon = "mouse-pointer" },
            AutoShoot = Window:CreateTab{ Title = "AutoShoot", Icon = "zap" },
            SilentAim = Window:CreateTab{ Title = "Silent Aim", Icon = "target" },
            ESP       = Window:CreateTab{ Title = "ESP",        Icon = "eye" },
            Spectate  = Window:CreateTab{ Title = "Spectate",   Icon = "users" },
            Teams     = Window:CreateTab{ Title = "Teams",      Icon = "shield" },
            TPs       = Window:CreateTab{ Title = "Teleports",  Icon = "map-pin" },
            Movement  = Window:CreateTab{ Title = "Movement",   Icon = "footprints" },
            Settings  = Window:CreateTab{ Title = "Settings",   Icon = "settings" },
        }
        local Options = Library.Options
        pcall(function() InterfaceManager:LoadSettings() end)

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

        local Config = {
            AimlockEnabled   = false,
            AimlockFOV       = 250,
            AimlockSmooth    = 0.2,
            AimlockPart      = "Head",
            AimlockPredict   = 0.08,
            AimlockPriority  = "Crosshair",
            AimlockLock      = true,

            MouseLockEnabled = false,
            MouseLockKey     = "RightMouse",
            MouseLockFOV     = 150,
            MouseLockPart    = "Head",
            MouseLockPredict = 0.02,

            TriggerEnabled   = false,
            TriggerDelay     = 0.08,
            TriggerStable    = 2,
            TriggerAccuracy  = 1.0,

            FOVCircleEnabled = true,
            FOVCircleColor   = Color3.fromRGB(255, 60, 60),
            FOVCircleThickness = 1.5,

            SilentEnabled    = false,
            SilentPart       = "Head",
            SilentFOV        = 250,
            SilentTeamCheck  = true,
            SilentWallCheck  = false,
            SilentLock       = true,
            SilentPredict    = 0.03,

            HBEEnabled   = false,
            HBESize      = 8,
            HBETeamCheck = true,

            ESPEnabled    = true,
            ESPBoxes      = true,
            ESPChams      = true,
            ESPNames      = true,
            ESPDistance   = true,
            ESPHealth     = true,
            ESPRole       = true,
            ESPShowAllies = false,
            ESPBoxThickness = 2,

            FlyEnabled     = false,
            FlySpeed       = 60,
            StrafeEnabled  = false,
            StrafeRange    = 2.5,
            StrafeDistance = 0.6,
            StrafeSmooth   = 6,
            NoClipEnabled  = false,
            AntiAFKEnabled = false,

            SpinEnabled = false,
            SpinSpeed   = 720,

            AutoArrestEnabled = false,
            ArrestRange       = 300,
            ArrestDelay       = 0.5,
            ArrestRequireHandcuffs = true,
        }

        local function getChar() return LocalPlayer.Character end
        local function getRoot() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end
        local function getHum()  local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end
        local function getEquippedTool() local c = getChar(); return c and c:FindFirstChildOfClass("Tool") end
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
            if not target then return end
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

        local function teleportToPlayer(plr)
            local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            if not theirRoot then return end
            local root = getRoot()
            if not root then return end
            root.CFrame = theirRoot.CFrame * CFrame.new(0, 0, 3)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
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

        local hasMouseAbs = type(mousemoveabs) == "function"
        local hasMouseRel = type(mousemoverel) == "function"
        local WARP_ADD_INSET = false

        local function projectToScreen(worldPos)
            local cam = Workspace.CurrentCamera or Camera
            if not cam then return nil end
            Camera = cam
            local vp, onScreen = cam:WorldToViewportPoint(worldPos)
            if not onScreen or vp.Z <= 0 then return nil end
            local x, y = vp.X, vp.Y
            if WARP_ADD_INSET then
                local inset = GuiService:GetGuiInset()
                x = x + inset.X
                y = y + inset.Y
            end
            return Vector2.new(x, y)
        end

        local function warpCursorTo(worldPos)
            local target = projectToScreen(worldPos)
            if not target then return false end
            if hasMouseAbs then
                local ok = pcall(mousemoveabs, math.floor(target.X), math.floor(target.Y))
                if ok then return true end
            end
            if hasMouseRel then
                local cur = UserInputService:GetMouseLocation()
                local inset = GuiService:GetGuiInset()
                local curViewX = cur.X - inset.X
                local curViewY = cur.Y - inset.Y
                local dx = target.X - curViewX
                local dy = target.Y - curViewY
                local ok = pcall(mousemoverel, dx, dy)
                if ok then return true end
            end
            return false
        end

        local function smoothWarpTo(worldPos, accuracy)
            local target = projectToScreen(worldPos)
            if not target then return false end
            local alpha = math.clamp(accuracy, 0.01, 1)
            if alpha >= 0.999 then return warpCursorTo(worldPos) end
            if hasMouseAbs then
                local cur = UserInputService:GetMouseLocation()
                local inset = GuiService:GetGuiInset()
                local curViewX = cur.X - inset.X
                local curViewY = cur.Y - inset.Y
                local nextX = curViewX + (target.X - curViewX) * alpha
                local nextY = curViewY + (target.Y - curViewY) * alpha
                local ok = pcall(mousemoveabs, math.floor(nextX), math.floor(nextY))
                if ok then return true end
            end
            return false
        end

        local function clickAtCursor()
            local loc = UserInputService:GetMouseLocation()
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(math.floor(loc.X), math.floor(loc.Y), 0, true, game, 0)
            end)
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(math.floor(loc.X), math.floor(loc.Y), 0, false, game, 0)
            end)
        end

        -- ============================================================
        -- Target selector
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
        -- FOV circle (Drawing API) — shared across aimlock, silent aim, mouse lock
        -- ============================================================
        local FOVCircle = Drawing.new("Circle")
        FOVCircle.Thickness = Config.FOVCircleThickness
        FOVCircle.Transparency = 1
        FOVCircle.Color = Config.FOVCircleColor
        FOVCircle.Filled = false
        FOVCircle.Radius = Config.AimlockFOV
        FOVCircle.Visible = false

        RunService.RenderStepped:Connect(function()
            if not Config.FOVCircleEnabled then
                FOVCircle.Visible = false
                return
            end
            local mouse = UserInputService:GetMouseLocation()
            FOVCircle.Position = Vector2.new(mouse.X, mouse.Y)
            FOVCircle.Radius = Config.MouseLockEnabled and Config.MouseLockFOV or Config.AimlockFOV
            FOVCircle.Color = Config.FOVCircleColor
            FOVCircle.Thickness = Config.FOVCircleThickness
            FOVCircle.Visible = true
        end)

        -- ============================================================
        -- Aimlock (camera)
        -- ============================================================
        local aimLockedPlayer = nil
        RunService.RenderStepped:Connect(function()
            if not Config.AimlockEnabled then aimLockedPlayer = nil; return end
            local list = TargetSelector.getCandidates(Config.AimlockPart, false, Config.AimlockFOV, Config.AimlockPredict, nil, true)
            if #list == 0 then aimLockedPlayer = nil; return end
            local locked = Config.AimlockLock and aimLockedPlayer or nil
            local target = TargetSelector.pickBest(list, Config.AimlockPriority, locked)
            if not target then aimLockedPlayer = nil; return end
            aimLockedPlayer = target.player
            local current = Camera.CFrame
            local desired = CFrame.new(current.Position, target.worldPos)
            Camera.CFrame = current:Lerp(desired, math.clamp(Config.AimlockSmooth, 0, 1))
        end)

        -- ============================================================
        -- MOUSE LOCK — locks cursor to nearest enemy head within FOV while held
        -- Different from aimlock: aimlock moves the camera, mouse lock moves
        -- only the cursor. Aim manually after locking.
        -- ============================================================
        local mouseLockActive = false
        local mouseLockTarget = nil

        local function isMouseLockKeyDown()
            if Config.MouseLockKey == "RightMouse" then
                return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
            elseif Config.MouseLockKey == "MiddleMouse" then
                return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)
            elseif Config.MouseLockKey == "Shift" then
                return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            elseif Config.MouseLockKey == "Control" then
                return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
            elseif Config.MouseLockKey == "Q" then
                return UserInputService:IsKeyDown(Enum.KeyCode.Q)
            elseif Config.MouseLockKey == "E" then
                return UserInputService:IsKeyDown(Enum.KeyCode.E)
            end
            return false
        end

        RunService.RenderStepped:Connect(function()
            if not Config.MouseLockEnabled then
                mouseLockActive = false
                mouseLockTarget = nil
                return
            end
            local keyDown = isMouseLockKeyDown()
            if not keyDown then
                mouseLockActive = false
                mouseLockTarget = nil
                return
            end

            -- acquire target if we don't have one
            if not mouseLockTarget or not isAlive(mouseLockTarget) then
                local mouse = UserInputService:GetMouseLocation()
                local list = TargetSelector.getCandidates(Config.MouseLockPart, false, Config.MouseLockFOV, Config.MouseLockPredict, mouse, true)
                if #list == 0 then
                    mouseLockTarget = nil
                    return
                end
                mouseLockTarget = TargetSelector.pickBest(list, "Crosshair", nil).player
            end

            if not mouseLockTarget then return end

            -- verify still in range
            local part = getAimPart(mouseLockTarget, Config.MouseLockPart)
            if not part then
                mouseLockTarget = nil
                return
            end

            -- warp cursor to the head every frame while held
            local headPos = part.Position
            if part.Name == "Head" then
                local ok, size = pcall(function() return part.Size end)
                if ok and size then
                    headPos = headPos + Vector3.new(0, size.Y * 0.15, 0)
                end
            end
            local ok2, vel = pcall(function() return part.AssemblyLinearVelocity end)
            if ok2 and vel then
                headPos = headPos + vel * Config.MouseLockPredict
            end
            warpCursorTo(headPos)
        end)

        -- ============================================================
        -- AUTOSHOOT
        -- ============================================================
        local autoLastAt = 0
        local autoTarget = nil
        local autoStable = 0

        local function predictHeadPos(part, leadSeconds)
            if not part then return nil end
            local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
            local pos = part.Position
            if ok and vel then pos = pos + vel * (leadSeconds or 0.05) end
            local ok2, size = pcall(function() return part.Size end)
            if ok2 and size and part.Name == "Head" then
                pos = pos + Vector3.new(0, size.Y * 0.15, 0)
            end
            return pos
        end

        RunService.RenderStepped:Connect(function()
            if not Config.TriggerEnabled then
                autoTarget = nil
                autoStable = 0
                return
            end
            local tool = getEquippedTool()
            if not tool then
                autoTarget = nil
                autoStable = 0
                return
            end

            local list = TargetSelector.getCandidates("Head", Config.WallCheckEnabled, Config.AimlockFOV, Config.AimlockPredict, nil, true)
            if #list == 0 then
                autoTarget = nil
                autoStable = 0
                return
            end

            local target = TargetSelector.pickBest(list, Config.AimlockPriority, Config.AimlockLock and autoTarget or nil)
            if not target then
                autoTarget = nil
                autoStable = 0
                return
            end

            if target.player == autoTarget then
                autoStable = autoStable + 1
            else
                autoTarget = target.player
                autoStable = 1
            end
            if autoStable < Config.TriggerStable then return end

            local part = target.part
            if not part or not part.Parent then return end
            local aimPos = predictHeadPos(part, 0.05)
            if not aimPos then return end

            smoothWarpTo(aimPos, math.clamp(Config.TriggerAccuracy, 0.01, 1))

            local now = tick()
            if now - autoLastAt < Config.TriggerDelay then return end
            autoLastAt = now
            clickAtCursor()
        end)

        -- ============================================================
        -- SILENT AIM
        -- ============================================================
        local silentLocked = nil
        local silentFiring = false

        local function silentFindTarget()
            local list = TargetSelector.getCandidates(
                Config.SilentPart, Config.SilentWallCheck, Config.SilentFOV,
                Config.SilentPredict, nil, Config.SilentTeamCheck
            )
            if #list == 0 then return nil end
            local locked = Config.SilentLock and silentLocked or nil
            local target = TargetSelector.pickBest(list, "Crosshair", locked)
            if target then silentLocked = target.player end
            return target
        end

        RunService.RenderStepped:Connect(function()
            if not Config.SilentEnabled then silentFiring = false; return end
            if not silentFiring then return end
            local target = silentFindTarget()
            if not target or not target.part then return end
            local head = target.part
            local headPos = head.Position
            if head.Name == "Head" then
                local ok, size = pcall(function() return head.Size end)
                if ok and size then
                    headPos = headPos + Vector3.new(0, size.Y * 0.15, 0)
                end
            end
            local ok2, vel = pcall(function() return head.AssemblyLinearVelocity end)
            if ok2 and vel then headPos = headPos + vel * Config.SilentPredict end
            warpCursorTo(headPos)
        end)

        UserInputService.InputBegan:Connect(function(input, processed)
            if processed then return end
            if not Config.SilentEnabled then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
               and input.UserInputType ~= Enum.UserInputType.Touch then return end
            silentFiring = true
            local target = silentFindTarget()
            if target and target.part then warpCursorTo(target.part.Position) end
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
               and input.UserInputType ~= Enum.UserInputType.Touch then return end
            silentFiring = false
        end)

        local originalClickAtCursor = clickAtCursor
        clickAtCursor = function()
            if Config.SilentEnabled then
                local target = silentFindTarget()
                if target and target.part then warpCursorTo(target.part.Position) end
            end
            originalClickAtCursor()
        end

        -- ============================================================
        -- HBE — resize every BasePart in the character (R15 compatible)
        -- The previous version only resized HumanoidRootPart, which doesn't
        -- change the actual visible hitbox or the raycast target on R15 rigs.
        -- This version resizes UpperTorso, LowerTorso, Torso, Head, and the
        -- HumanoidRootPart, and logs to console so you can verify it runs.
        -- ============================================================
        local HBE_Tracked = {}
        local function applyHBE(plr)
            if not plr or plr == LocalPlayer then return end
            if Config.HBETeamCheck and not isEnemy(plr) then
                if HBE_Tracked[plr] then removeHBE(plr) end
                return
            end
            local character = plr.Character
            if not character then return end
            if not character:FindFirstChildOfClass("Humanoid") then return end

            if HBE_Tracked[plr] then
                for _, part in pairs(HBE_Tracked[plr]) do
                    if part and part.Parent then
                        local s = Vector3.new(Config.HBESize, Config.HBESize, Config.HBESize)
                        if part.Size ~= s then part.Size = s end
                    end
                end
                return
            end

            local big = Vector3.new(Config.HBESize, Config.HBESize, Config.HBESize)
            local tracked = {}
            local applied = 0

            for _, name in ipairs({"HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso", "Head", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"}) do
                local part = character:FindFirstChild(name)
                if part and part:IsA("BasePart") then
                    if not part:GetAttribute("XenonHBE_OrigSize") then
                        part:SetAttribute("XenonHBE_OrigSize", part.Size)
                        part:SetAttribute("XenonHBE_OrigTrans", part.Transparency)
                    end
                    part.Size = big
                    part.Transparency = 0.6
                    tracked[#tracked + 1] = part
                    applied = applied + 1
                end
            end

            if applied > 0 then
                HBE_Tracked[plr] = tracked
                print(string.format("[Xenon HBE] applied to %s (%d parts)", plr.Name, applied))
            end
        end

        local function removeHBE(plr)
            local tracked = HBE_Tracked[plr]
            if tracked then
                for _, part in ipairs(tracked) do
                    if part and part.Parent then
                        local size = part:GetAttribute("XenonHBE_OrigSize")
                        local trans = part:GetAttribute("XenonHBE_OrigTrans")
                        if size then part.Size = size end
                        if trans then part.Transparency = trans end
                        part:RemoveAttribute("XenonHBE_OrigSize")
                        part:RemoveAttribute("XenonHBE_OrigTrans")
                    end
                end
            end
            HBE_Tracked[plr] = nil
        end

        local function rescanHBE()
            if not Config.HBEEnabled then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then applyHBE(plr) end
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
        -- NOCLIP — fixed ragdoll/stun fall-through
        -- Old version only ran on Stepped and didn't re-apply after ragdoll.
        -- Now runs on Heartbeat (after physics) and re-scans every frame.
        -- ============================================================
        RunService.Heartbeat:Connect(function()
            if not Config.NoClipEnabled then return end
            local c = getChar()
            if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    p.CanCollide = false
                end
            end
        end)

        -- ============================================================
        -- ESP
        -- ============================================================
        local ESPFolder = Instance.new("Folder")
        ESPFolder.Name = "XenonESP"
        ESPFolder.Parent = CoreGui

        local TeamColors = {
            Police   = Color3.fromRGB(0, 150, 255),
            Prisoner = Color3.fromRGB(255, 60, 60),
            Neutral  = Color3.fromRGB(200, 200, 200),
        }
        local ESPColorUnknown = Color3.fromRGB(255, 255, 100)
        local TeamBoxScale = { Police = 1.0, Prisoner = 1.0, Neutral = 1.0 }
        local ESPBoxDesign = "Outline"

        local function getTeamKey(plr)
            if not plr.Team then return "Unknown" end
            local n = plr.Team.Name
            if n == "Police" then return "Police" end
            if n == "Prisoners" or n == "Prisoner" or n == "Prisioner" then return "Prisoner" end
            if n == "Neutral" then return "Neutral" end
            return "Unknown"
        end

        local function getTeamColor(plr)
            local c = TeamColors[getTeamKey(plr)]
            return c or ESPColorUnknown
        end

        local function getTeamScale(plr)
            return TeamBoxScale[getTeamKey(plr)] or 1.0
        end

        local function destroyESPData(plr)
            local uid = tostring(plr.UserId)
            for _, ch in ipairs(ESPFolder:GetChildren()) do
                if ch.Name:find("^" .. uid) then pcall(function() ch:Destroy() end) end
            end
        end

        local function buildBox(box, color, scale)
            local frame = Instance.new("Frame")
            frame.Name = "Box"
            frame.BackgroundTransparency = 1
            frame.Size = UDim2.fromScale(1, 1)
            frame.BorderSizePixel = 0
            frame.Parent = box
            box.Size = UDim2.fromOffset(60 * scale, 80 * scale)
            if ESPBoxDesign == "Outline" then
                local s = Instance.new("UIStroke")
                s.Color = color
                s.Thickness = Config.ESPBoxThickness
                s.Parent = frame
            elseif ESPBoxDesign == "Filled" then
                frame.BackgroundColor3 = color
                frame.BackgroundTransparency = 0.85
                local s = Instance.new("UIStroke")
                s.Color = color
                s.Thickness = Config.ESPBoxThickness
                s.Parent = frame
            elseif ESPBoxDesign == "Corner" then
                local length = 10 * scale
                local thick = Config.ESPBoxThickness
                local function corner(px, py, rot)
                    local f = Instance.new("Frame")
                    f.BackgroundColor3 = color
                    f.BorderSizePixel = 0
                    f.Size = UDim2.fromOffset(length, thick)
                    f.Position = UDim2.fromScale(px, py)
                    f.AnchorPoint = Vector2.new(px, py)
                    f.Rotation = rot
                    f.Parent = frame
                end
                corner(0, 0, 0)
                corner(1, 0, 90)
                corner(1, 1, 180)
                corner(0, 1, 270)
            end
        end

        local function buildESPData(plr)
            if not plr or plr == LocalPlayer then return end
            if not isAlive(plr) then return end
            local char = plr.Character
            local head = char and char:FindFirstChild("Head")
            if not head then return end
            local uid = tostring(plr.UserId)
            destroyESPData(plr)
            local color = getTeamColor(plr)
            local scale = getTeamScale(plr)

            if Config.ESPChams then
                local hl = Instance.new("Highlight")
                hl.Name = uid .. "_chams"
                hl.Adornee = char
                hl.FillColor = color
                hl.FillTransparency = 0.55
                hl.OutlineColor = color
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Parent = ESPFolder
            end

            if Config.ESPBoxes then
                local box = Instance.new("BillboardGui")
                box.Name = uid .. "_box"
                box.Adornee = head
                box.StudsOffset = Vector3.new(0, 1.8 * scale, 0)
                box.AlwaysOnTop = true
                box.Parent = ESPFolder
                buildBox(box, color, scale)
            end

            local info = Instance.new("BillboardGui")
            info.Name = uid .. "_info"
            info.Adornee = head
            info.Size = UDim2.fromOffset(180, 60)
            info.StudsOffset = Vector3.new(0, 2.6 + (scale - 1) * 0.8, 0)
            info.AlwaysOnTop = true
            info.Parent = ESPFolder

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Name = "Name"
            nameLbl.BackgroundTransparency = 1
            nameLbl.Size = UDim2.new(1, 0, 0, 16)
            nameLbl.Font = Enum.Font.GothamBold
            nameLbl.TextSize = 13
            nameLbl.TextColor3 = color
            nameLbl.TextStrokeTransparency = 0.4
            nameLbl.Text = plr.Name
            nameLbl.Visible = Config.ESPNames
            nameLbl.Parent = info

            local roleLbl = Instance.new("TextLabel")
            roleLbl.Name = "Role"
            roleLbl.BackgroundTransparency = 1
            roleLbl.Size = UDim2.new(1, 0, 0, 13)
            roleLbl.Position = UDim2.new(0, 0, 0, 16)
            roleLbl.Font = Enum.Font.Gotham
            roleLbl.TextSize = 11
            roleLbl.TextColor3 = color
            roleLbl.TextStrokeTransparency = 0.4
            roleLbl.Visible = Config.ESPRole
            roleLbl.Parent = info

            local distLbl = Instance.new("TextLabel")
            distLbl.Name = "Dist"
            distLbl.BackgroundTransparency = 1
            distLbl.Size = UDim2.new(1, 0, 0, 13)
            distLbl.Position = UDim2.new(0, 0, 0, 29)
            distLbl.Font = Enum.Font.Gotham
            distLbl.TextSize = 11
            distLbl.TextColor3 = color
            distLbl.TextStrokeTransparency = 0.4
            distLbl.Visible = Config.ESPDistance
            distLbl.Parent = info

            local hpBg = Instance.new("Frame")
            hpBg.Name = "HpBg"
            hpBg.Position = UDim2.new(0.15, 0, 0.86, 0)
            hpBg.Size = UDim2.new(0.7, 0, 0.06, 0)
            hpBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            hpBg.BorderSizePixel = 0
            hpBg.Visible = Config.ESPHealth
            hpBg.Parent = info
            local hc = Instance.new("UICorner"); hc.CornerRadius = UDim.new(1, 0); hc.Parent = hpBg
            local hpBar = Instance.new("Frame")
            hpBar.Name = "HpBar"
            hpBar.Size = UDim2.fromScale(1, 1)
            hpBar.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
            hpBar.BorderSizePixel = 0
            hpBar.Parent = hpBg
            local hbc = Instance.new("UICorner"); hbc.CornerRadius = UDim.new(1, 0); hbc.Parent = hpBar
        end

        local function rebuildESP(plr)
            destroyESPData(plr)
            if Config.ESPEnabled and isAlive(plr) and (Config.ESPShowAllies or isEnemy(plr)) then
                buildESPData(plr)
            end
        end

        local function refreshESP()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then
                    if Config.ESPShowAllies or isEnemy(plr) then buildESPData(plr)
                    else destroyESPData(plr) end
                else
                    destroyESPData(plr)
                end
            end
        end

        RunService.Heartbeat:Connect(function()
            if not Config.ESPEnabled then
                for _, ch in ipairs(ESPFolder:GetChildren()) do ch:Destroy() end
                return
            end
            local myRoot = getRoot()
            local myPos = myRoot and myRoot.Position or Vector3.zero
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) and (Config.ESPShowAllies or isEnemy(plr)) then
                    local uid = tostring(plr.UserId)
                    local char = plr.Character
                    local head = char and char:FindFirstChild("Head")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if head and hum then
                        local info = ESPFolder:FindFirstChild(uid .. "_info")
                        if info then
                            local dist = (head.Position - myPos).Magnitude
                            local nameLbl = info:FindFirstChild("Name")
                            local roleLbl = info:FindFirstChild("Role")
                            local distLbl = info:FindFirstChild("Dist")
                            local hpBg = info:FindFirstChild("HpBg")
                            local color = getTeamColor(plr)
                            if nameLbl then nameLbl.Visible = Config.ESPNames; nameLbl.TextColor3 = color end
                            if roleLbl then
                                roleLbl.Visible = Config.ESPRole; roleLbl.TextColor3 = color
                                roleLbl.Text = plr.Team and plr.Team.Name or "?"
                            end
                            if distLbl then
                                distLbl.Visible = Config.ESPDistance; distLbl.TextColor3 = color
                                distLbl.Text = string.format("%.0fm", dist)
                            end
                            if hpBg then
                                hpBg.Visible = Config.ESPHealth
                                local bar = hpBg:FindFirstChild("HpBar")
                                if bar then bar.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1) end
                            end
                        else
                            buildESPData(plr)
                        end
                    end
                else
                    destroyESPData(plr)
                end
            end
        end)

        Players.PlayerAdded:Connect(function(plr)
            if Config.ESPEnabled and isAlive(plr) and (Config.ESPShowAllies or isEnemy(plr)) then
                task.wait(0.5); buildESPData(plr)
            end
            plr:GetPropertyChangedSignal("Team"):Connect(function()
                task.wait(0.1); rebuildESP(plr)
            end)
            plr.CharacterAdded:Connect(function()
                task.wait(0.5); rebuildESP(plr)
            end)
        end)
        Players.PlayerRemoving:Connect(function(plr)
            destroyESPData(plr)
            removeHBE(plr)
        end)

        -- ============================================================
        -- TP ARREST
        -- ============================================================
        local arrestLastAt = 0

        local function getPrisonerTeam()
            return TeamRefs.Prisoner
        end

        local function isCriminal(plr)
            if not plr or plr == LocalPlayer then return false end
            if not isAlive(plr) then return false end
            local t = getPrisonerTeam()
            if t then return plr.Team == t end
            if plr.Team then
                local n = plr.Team.Name
                return n == "Prisoners" or n == "Prisoner" or n == "Prisioner"
            end
            return false
        end

        local function getHandcuffsInBackpack()
            local bp = LocalPlayer:FindFirstChild("Backpack")
            if not bp then return nil end
            for _, item in ipairs(bp:GetChildren()) do
                if item:IsA("Tool") and item.Name == "Handcuffs" then return item end
            end
            return nil
        end

        local function getHandcuffsEquipped()
            local char = getChar()
            if not char then return nil end
            for _, item in ipairs(char:GetChildren()) do
                if item:IsA("Tool") and item.Name == "Handcuffs" then return item end
            end
            return nil
        end

        local function findArrestTarget()
            local myRoot = getRoot()
            if not myRoot then return nil end
            local best, bestDist = nil, Config.ArrestRange
            for _, plr in ipairs(Players:GetPlayers()) do
                if isCriminal(plr) then
                    local tRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    if tRoot then
                        local d = (myRoot.Position - tRoot.Position).Magnitude
                        if d < bestDist then
                            bestDist = d
                            best = plr
                        end
                    end
                end
            end
            return best
        end

        local function tpArrestTarget(plr)
            if not plr or not plr.Character then return false, "no character" end
            if not RemoteEvent then return false, "no remote" end

            local cuffs = getHandcuffsInBackpack()
            if not cuffs then
                local equipped = getHandcuffsEquipped()
                if equipped then
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    if bp then
                        pcall(function() equipped.Parent = bp end)
                        task.wait(0.1)
                        cuffs = getHandcuffsInBackpack()
                    end
                end
            end
            if not cuffs then
                if Config.ArrestRequireHandcuffs then return false, "no handcuffs in backpack" end
                return false, "no handcuffs"
            end

            local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
            local myRoot = getRoot()
            if not tRoot or not myRoot then return false, "no roots" end

            local targetPos = tRoot.CFrame * CFrame.new(0, 0, 2.5)
            myRoot.CFrame = targetPos
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.AssemblyAngularVelocity = Vector3.zero

            task.wait(0.05)

            local ok, err = pcall(function()
                RemoteEvent:FireServer(60, cuffs, plr)
            end)
            if not ok then return false, "remote error: " .. tostring(err) end
            return true
        end

        RunService.RenderStepped:Connect(function()
            if not Config.AutoArrestEnabled then return end
            local now = tick()
            if now - arrestLastAt < Config.ArrestDelay then return end
            local target = findArrestTarget()
            if not target then return end
            arrestLastAt = now
            local ok, err = tpArrestTarget(target)
            if not ok and err ~= "no handcuffs in backpack" and err ~= "no handcuffs" then
                warn("[Xenon Arrest]", err)
            end
        end)

        -- ============================================================
        -- Spectate
        -- ============================================================
        local spectateTarget = nil
        local function spectate(plr)
            if not plr or not plr.Character then return end
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            spectateTarget = plr
            local cam = Workspace.CurrentCamera
            if cam then cam.CameraSubject = hum end
        end
        local function unspectate()
            spectateTarget = nil
            local cam = Workspace.CurrentCamera
            local myChar = LocalPlayer.Character
            local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
            if cam and myHum then cam.CameraSubject = myHum end
        end

        -- ============================================================
        -- Fly / Strafe / Spinbot / Anti-AFK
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

        local spinConn = nil
        local function startSpin()
            if spinConn then return end
            spinConn = RunService.RenderStepped:Connect(function(dt)
                if not Config.SpinEnabled then return end
                local char = getChar()
                if not char then return end
                local root = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                if not root or not hum or hum.Health <= 0 then return end
                root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(Config.SpinSpeed) * dt, 0)
            end)
        end
        local function stopSpin()
            if spinConn then pcall(function() spinConn:Disconnect() end); spinConn = nil end
        end

        local strafeConn, strafeHum, strafeRoot, strafeOriginCFrame, strafeStart, strafeAppliedOffset
        local function stopStrafe()
            if strafeConn then pcall(function() strafeConn:Disconnect() end); strafeConn = nil end
            if strafeRoot and strafeRoot.Parent and strafeOriginCFrame then
                pcall(function()
                    strafeRoot.CFrame = strafeOriginCFrame
                    strafeRoot.AssemblyLinearVelocity = Vector3.zero
                    strafeRoot.AssemblyAngularVelocity = Vector3.zero
                end)
            end
            strafeHum = nil; strafeRoot = nil; strafeOriginCFrame = nil; strafeAppliedOffset = 0
        end
        local function startStrafe()
            stopStrafe()
            local hum = getHum()
            local root = getRoot()
            if not hum or not root then return end
            strafeHum = hum; strafeRoot = root
            strafeOriginCFrame = root.CFrame; strafeStart = os.clock(); strafeAppliedOffset = 0
            strafeConn = RunService.RenderStepped:Connect(function(dt)
                if not Config.StrafeEnabled then stopStrafe(); return end
                local currentHum = getHum()
                local currentRoot = getRoot()
                if not currentHum or not currentRoot or currentHum ~= strafeHum or currentRoot ~= strafeRoot then
                    stopStrafe(); return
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
                currentRoot.CFrame = strafeOriginCFrame + strafeOriginCFrame.RightVector * strafeAppliedOffset
            end)
        end

        local antiAfkConn = nil
        local function startAntiAfk()
            if antiAfkConn then return end
            antiAfkConn = LocalPlayer.Idled:Connect(function()
                if not Config.AntiAFKEnabled then return end
                pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
            end)
        end
        local function stopAntiAfk()
            if antiAfkConn then pcall(function() antiAfkConn:Disconnect() end); antiAfkConn = nil end
        end

        LocalPlayer.CharacterAdded:Connect(function()
            stopFly(); stopStrafe(); unspectate()
            if Config.StrafeEnabled then task.delay(0.75, function() if Config.StrafeEnabled then startStrafe() end end) end
            Config.FlyEnabled = false
            if Options and Options.FlyEnable then
                task.delay(0.5, function() pcall(function() Options.FlyEnable:SetValue(false) end) end)
            end
            task.delay(1.0, function()
                if Config.HBEEnabled then rescanHBE() end
                if Config.ESPEnabled then refreshESP() end
                if Config.SpinEnabled then startSpin() end
            end)
        end)

        -- ============================================================
        -- UI BUILD
        -- ============================================================
        setLoadingStatus("Building interface...", 0.9)

        -- COMBAT
        Tabs.Combat:CreateSection("Aimlock")
        Tabs.Combat:CreateToggle("AimEnable", {
            Title = "Enable Aimlock", Flag = "AimlockEnabled",
            Default = Config.AimlockEnabled,
            Callback = function(v) Config.AimlockEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AimFOV", {
            Title = "FOV (pixels)", Flag = "AimlockFOV",
            Default = Config.AimlockFOV, Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.AimlockFOV = v end,
        })
        Tabs.Combat:CreateSlider("AimSmooth", {
            Title = "Smoothness", Flag = "AimlockSmooth",
            Default = Config.AimlockSmooth, Min = 0, Max = 0.99, Rounding = 2,
            Callback = function(v) Config.AimlockSmooth = v end,
        })
        Tabs.Combat:CreateSlider("AimPredict", {
            Title = "Prediction (s)", Flag = "AimlockPredict",
            Default = Config.AimlockPredict, Min = 0, Max = 0.3, Rounding = 2,
            Callback = function(v) Config.AimlockPredict = v end,
        })
        Tabs.Combat:CreateDropdown("AimPart", {
            Title = "Aim Part", Flag = "AimlockPart",
            Values = { "Head", "Torso", "Nearest" }, Multi = false,
            Default = Config.AimlockPart,
            Callback = function(v) Config.AimlockPart = v end,
        })
        Tabs.Combat:CreateToggle("AimLock", {
            Title = "Sticky Target", Flag = "AimlockLock",
            Default = Config.AimlockLock,
            Callback = function(v) Config.AimlockLock = v end,
        })
        Tabs.Combat:CreateSection("FOV Circle")
        Tabs.Combat:CreateToggle("FOVCircleEnable", {
            Title = "Show FOV Circle", Flag = "FOVCircleEnabled",
            Default = Config.FOVCircleEnabled,
            Callback = function(v) Config.FOVCircleEnabled = v end,
        })
        Tabs.Combat:CreateColorpicker("FOVCircleColor", {
            Title = "FOV Circle Color", Flag = "FOVCircleColor",
            Default = Config.FOVCircleColor,
            Callback = function(v)
                if typeof(v) == "Color3" then Config.FOVCircleColor = v end
            end,
        })
        Tabs.Combat:CreateSlider("FOVCircleThickness", {
            Title = "FOV Circle Thickness", Flag = "FOVCircleThickness",
            Default = Config.FOVCircleThickness, Min = 1, Max = 4, Rounding = 1,
            Callback = function(v) Config.FOVCircleThickness = v end,
        })
        Tabs.Combat:CreateSection("Hitbox Expander")
        Tabs.Combat:CreateToggle("HBEEnable", {
            Title = "Enable HBE", Flag = "HBEEnabled",
            Default = Config.HBEEnabled,
            Callback = function(v)
                Config.HBEEnabled = v
                if v then rescanHBE()
                else for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end end
            end,
        })
        Tabs.Combat:CreateSlider("HBESize", {
            Title = "HBE Size", Flag = "HBESize",
            Default = Config.HBESize, Min = 4, Max = 25, Rounding = 0,
            Callback = function(v)
                Config.HBESize = v
                if Config.HBEEnabled then
                    for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
                    rescanHBE()
                end
            end,
        })

        -- MOUSE LOCK TAB
        Tabs.MouseLock:CreateSection("Mouse Lock")
        Tabs.MouseLock:CreateToggle("MouseLockEnable", {
            Title = "Enable Mouse Lock", Flag = "MouseLockEnabled",
            Description = "Hover near a player inside the FOV circle. While holding the lock key, cursor snaps to their head and tracks.",
            Default = Config.MouseLockEnabled,
            Callback = function(v) Config.MouseLockEnabled = v end,
        })
        Tabs.MouseLock:CreateDropdown("MouseLockKeySelect", {
            Title = "Lock Key", Flag = "MouseLockKey",
            Values = { "RightMouse", "MiddleMouse", "Shift", "Control", "Q", "E" },
            Multi = false,
            Default = Config.MouseLockKey,
            Callback = function(v) Config.MouseLockKey = v end,
        })
        Tabs.MouseLock:CreateSlider("MouseLockFOVSlider", {
            Title = "Lock FOV (pixels)", Flag = "MouseLockFOV",
            Description = "How close your cursor must be to their head for the lock to grab.",
            Default = Config.MouseLockFOV, Min = 20, Max = 500, Rounding = 0,
            Callback = function(v) Config.MouseLockFOV = v end,
        })
        Tabs.MouseLock:CreateDropdown("MouseLockPartSelect", {
            Title = "Lock Part", Flag = "MouseLockPart",
            Values = { "Head", "Torso", "Nearest" }, Multi = false,
            Default = Config.MouseLockPart,
            Callback = function(v) Config.MouseLockPart = v end,
        })
        Tabs.MouseLock:CreateSlider("MouseLockPredictSlider", {
            Title = "Lock Prediction (s)", Flag = "MouseLockPredict",
            Default = Config.MouseLockPredict, Min = 0, Max = 0.15, Rounding = 3,
            Callback = function(v) Config.MouseLockPredict = v end,
        })
        Tabs.MouseLock:CreateParagraph("MouseLockHelp", {
            Title = "How to use",
            Content = "1. Enable Mouse Lock. 2. Hover your cursor within the FOV circle of an enemy's head. 3. Hold the lock key (default right-click). Cursor snaps to their head and follows. 4. Release to stop. FOV circle on the Combat tab controls the range.",
        })

        -- AUTOSHOOT
        Tabs.AutoShoot:CreateSection("AutoShoot")
        Tabs.AutoShoot:CreateToggle("TriggerEnable", {
            Title = "Enable AutoShoot", Flag = "TriggerEnabled",
            Description = "Warp cursor to head and click.",
            Default = Config.TriggerEnabled,
            Callback = function(v) Config.TriggerEnabled = v end,
        })
        Tabs.AutoShoot:CreateSlider("TriggerDelay", {
            Title = "Shot Delay (s)", Flag = "TriggerDelay",
            Default = Config.TriggerDelay, Min = 0.02, Max = 0.5, Rounding = 2,
            Callback = function(v) Config.TriggerDelay = v end,
        })
        Tabs.AutoShoot:CreateSlider("TriggerStable", {
            Title = "Target Stability (frames)", Flag = "TriggerStable",
            Default = Config.TriggerStable, Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.TriggerStable = v end,
        })
        Tabs.AutoShoot:CreateSlider("TriggerAccuracy", {
            Title = "Aim Accuracy", Flag = "TriggerAccuracy",
            Default = Config.TriggerAccuracy, Min = 0.1, Max = 1.0, Rounding = 2,
            Callback = function(v) Config.TriggerAccuracy = v end,
        })
        Tabs.AutoShoot:CreateToggle("WallCheck", {
            Title = "Wall Check", Flag = "WallCheckEnabled",
            Default = Config.WallCheckEnabled,
            Callback = function(v) Config.WallCheckEnabled = v end,
        })

        -- SILENT AIM
        Tabs.SilentAim:CreateSection("Silent Aim (continuous)")
        Tabs.SilentAim:CreateToggle("SilentEnable", {
            Title = "Enable Silent Aim", Flag = "SilentEnabled",
            Description = "While fire is held, cursor is continuously warped to the target head.",
            Default = Config.SilentEnabled,
            Callback = function(v) Config.SilentEnabled = v end,
        })
        Tabs.SilentAim:CreateDropdown("SilentPart", {
            Title = "Target Part", Flag = "SilentPart",
            Values = { "Head", "Torso", "Nearest" }, Multi = false,
            Default = Config.SilentPart,
            Callback = function(v) Config.SilentPart = v end,
        })
        Tabs.SilentAim:CreateSlider("SilentFOV", {
            Title = "FOV (pixels)", Flag = "SilentFOV",
            Default = Config.SilentFOV, Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.SilentFOV = v end,
        })
        Tabs.SilentAim:CreateSlider("SilentPredict", {
            Title = "Prediction (s)", Flag = "SilentPredict",
            Default = Config.SilentPredict, Min = 0, Max = 0.15, Rounding = 3,
            Callback = function(v) Config.SilentPredict = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentLock", {
            Title = "Sticky Target", Flag = "SilentLock",
            Default = Config.SilentLock,
            Callback = function(v) Config.SilentLock = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentTeamCheck", {
            Title = "Team Check", Flag = "SilentTeamCheck",
            Default = Config.SilentTeamCheck,
            Callback = function(v) Config.SilentTeamCheck = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentWallCheck", {
            Title = "Wall Check", Flag = "SilentWallCheck",
            Default = Config.SilentWallCheck,
            Callback = function(v) Config.SilentWallCheck = v end,
        })

        -- ESP
        Tabs.ESP:CreateSection("ESP")
        Tabs.ESP:CreateToggle("ESPEnable", {
            Title = "Enable ESP", Flag = "ESPEnabled",
            Default = Config.ESPEnabled,
            Callback = function(v)
                Config.ESPEnabled = v
                if v then refreshESP()
                else for _, ch in ipairs(ESPFolder:GetChildren()) do ch:Destroy() end end
            end,
        })
        Tabs.ESP:CreateToggle("ESPBoxes", {
            Title = "Boxes", Flag = "ESPBoxes",
            Default = Config.ESPBoxes,
            Callback = function(v) Config.ESPBoxes = v; refreshESP() end,
        })
        Tabs.ESP:CreateToggle("ESPChams", {
            Title = "Chams (Highlight)", Flag = "ESPChams",
            Default = Config.ESPChams,
            Callback = function(v) Config.ESPChams = v; refreshESP() end,
        })
        Tabs.ESP:CreateToggle("ESPNames", {
            Title = "Names", Flag = "ESPNames",
            Default = Config.ESPNames,
            Callback = function(v) Config.ESPNames = v end,
        })
        Tabs.ESP:CreateToggle("ESPDistance", {
            Title = "Distance", Flag = "ESPDistance",
            Default = Config.ESPDistance,
            Callback = function(v) Config.ESPDistance = v end,
        })
        Tabs.ESP:CreateToggle("ESPHealth", {
            Title = "Health Bar", Flag = "ESPHealth",
            Default = Config.ESPHealth,
            Callback = function(v) Config.ESPHealth = v end,
        })
        Tabs.ESP:CreateToggle("ESPRole", {
            Title = "Role Labels", Flag = "ESPRole",
            Default = Config.ESPRole,
            Callback = function(v) Config.ESPRole = v end,
        })
        Tabs.ESP:CreateToggle("ESPAllies", {
            Title = "Show Allies", Flag = "ESPShowAllies",
            Default = Config.ESPShowAllies,
            Callback = function(v) Config.ESPShowAllies = v; refreshESP() end,
        })
        Tabs.ESP:CreateSection("Box Style")
        Tabs.ESP:CreateDropdown("ESPBoxDesign", {
            Title = "Box Design", Flag = "ESPBoxDesign",
            Values = { "Outline", "Corner", "Filled" }, Multi = false,
            Default = ESPBoxDesign,
            Callback = function(v) ESPBoxDesign = v; refreshESP() end,
        })
        Tabs.ESP:CreateSlider("ESPBoxThickness", {
            Title = "Box Thickness", Flag = "ESPBoxThickness",
            Default = Config.ESPBoxThickness, Min = 1, Max = 6, Rounding = 0,
            Callback = function(v) Config.ESPBoxThickness = v; refreshESP() end,
        })
        Tabs.ESP:CreateSection("Team Colors")
        Tabs.ESP:CreateColorpicker("ESPColorPolice", {
            Title = "Police Color", Flag = "ESPColorPolice",
            Default = TeamColors.Police,
            Callback = function(v)
                if typeof(v) == "Color3" then TeamColors.Police = v; refreshESP() end
            end,
        })
        Tabs.ESP:CreateColorpicker("ESPColorPrisoner", {
            Title = "Prisoner Color", Flag = "ESPColorPrisoner",
            Default = TeamColors.Prisoner,
            Callback = function(v)
                if typeof(v) == "Color3" then TeamColors.Prisoner = v; refreshESP() end
            end,
        })
        Tabs.ESP:CreateColorpicker("ESPColorNeutral", {
            Title = "Neutral Color", Flag = "ESPColorNeutral",
            Default = TeamColors.Neutral,
            Callback = function(v)
                if typeof(v) == "Color3" then TeamColors.Neutral = v; refreshESP() end
            end,
        })
        Tabs.ESP:CreateColorpicker("ESPColorUnknown", {
            Title = "Unknown Team Color", Flag = "ESPColorUnknown",
            Default = ESPColorUnknown,
            Callback = function(v)
                if typeof(v) == "Color3" then ESPColorUnknown = v; refreshESP() end
            end,
        })
        Tabs.ESP:CreateSection("Team Box Size")
        Tabs.ESP:CreateSlider("ESPBoxScalePolice", {
            Title = "Police Box Scale", Flag = "ESPBoxScalePolice",
            Default = TeamBoxScale.Police, Min = 0.5, Max = 3.0, Rounding = 2,
            Callback = function(v) TeamBoxScale.Police = v; refreshESP() end,
        })
        Tabs.ESP:CreateSlider("ESPBoxScalePrisoner", {
            Title = "Prisoner Box Scale", Flag = "ESPBoxScalePrisoner",
            Default = TeamBoxScale.Prisoner, Min = 0.5, Max = 3.0, Rounding = 2,
            Callback = function(v) TeamBoxScale.Prisoner = v; refreshESP() end,
        })
        Tabs.ESP:CreateSlider("ESPBoxScaleNeutral", {
            Title = "Neutral Box Scale", Flag = "ESPBoxScaleNeutral",
            Default = TeamBoxScale.Neutral, Min = 0.5, Max = 3.0, Rounding = 2,
            Callback = function(v) TeamBoxScale.Neutral = v; refreshESP() end,
        })

        -- TEAMS + AUTO ARREST
        Tabs.Teams:CreateSection("Team Swap")
        Tabs.Teams:CreateButton({ Title = "Swap to Neutral", Callback = function() swapTeam("Neutral") end })
        Tabs.Teams:CreateButton({ Title = "Swap to Prisoner", Callback = function() swapTeam("Prisoner") end })
        Tabs.Teams:CreateButton({ Title = "Swap to Police", Callback = function() swapTeam("Police") end })

        Tabs.Teams:CreateSection("Auto Arrest")
        Tabs.Teams:CreateToggle("AutoArrestEnable", {
            Title = "TP Arrest Criminals",
            Description = "Teleports to nearest prisoner and fires the arrest remote.",
            Default = Config.AutoArrestEnabled,
            Callback = function(v) Config.AutoArrestEnabled = v end,
        })
        Tabs.Teams:CreateSlider("ArrestRange", {
            Title = "Arrest Range (studs)",
            Default = Config.ArrestRange, Min = 10, Max = 1000, Rounding = 0,
            Callback = function(v) Config.ArrestRange = v end,
        })
        Tabs.Teams:CreateSlider("ArrestDelay", {
            Title = "Delay Between Arrests (s)",
            Default = Config.ArrestDelay, Min = 0.1, Max = 2.0, Rounding = 2,
            Callback = function(v) Config.ArrestDelay = v end,
        })
        Tabs.Teams:CreateToggle("ArrestRequireCuffs", {
            Title = "Require Handcuffs in Backpack",
            Default = Config.ArrestRequireHandcuffs,
            Callback = function(v) Config.ArrestRequireHandcuffs = v end,
        })

        -- SPECTATE
        Tabs.Spectate:CreateSection("Spectate")
        local spectateDropdown = Tabs.Spectate:CreateDropdown("SpectateTarget", {
            Title = "Select Player",
            Values = {}, Multi = false, Default = "None",
            Callback = function(v)
                local plr = Players:FindFirstChild(v)
                if plr then spectate(plr) end
            end,
        })
        Tabs.Spectate:CreateButton({ Title = "Stop Spectating", Callback = function() unspectate() end })
        Tabs.Spectate:CreateButton({
            Title = "TP to Selected Player",
            Callback = function() if spectateTarget then teleportToPlayer(spectateTarget) end end,
        })
        local function refreshSpectateList()
            if not spectateDropdown then return end
            local names = { "None" }
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then table.insert(names, plr.Name) end
            end
            pcall(function() spectateDropdown:SetValues(names) end)
        end
        refreshSpectateList()
        Players.PlayerAdded:Connect(refreshSpectateList)
        Players.PlayerRemoving:Connect(refreshSpectateList)

        -- TPs
        Tabs.TPs:CreateButton({ Title = "TP - Escape", Description = "-440.34, 947.76, 3.55", Callback = function() teleportTo(Vector3.new(-440.34, 947.76, 3.55)) end })
        Tabs.TPs:CreateButton({ Title = "TP - Criminal", Description = "-1420.21, 1075.13, 21.45", Callback = function() teleportTo(Vector3.new(-1420.21, 1075.13, 21.45)) end })
        Tabs.TPs:CreateButton({ Title = "TP - RPG", Description = "-1153.33, 1058.53, -84.23", Callback = function() teleportTo(Vector3.new(-1153.33, 1058.53, -84.23)) end })
        Tabs.TPs:CreateButton({ Title = "TP - Minigun", Description = "-1005.94, 1085.19, -204.55", Callback = function() teleportTo(Vector3.new(-1005.94, 1085.19, -204.55)) end })

        -- MOVEMENT
        Tabs.Movement:CreateToggle("FlyEnable", {
            Title = "Fly", Flag = "FlyEnabled",
            Default = Config.FlyEnabled,
            Callback = function(v) Config.FlyEnabled = v; if v then startFly() else stopFly() end end,
        })
        Tabs.Movement:CreateSlider("FlySpeed", {
            Title = "Fly Speed", Flag = "FlySpeed",
            Default = Config.FlySpeed, Min = 10, Max = 300, Rounding = 0,
            Callback = function(v) Config.FlySpeed = v end,
        })
        Tabs.Movement:CreateSection("Spinbot")
        Tabs.Movement:CreateToggle("SpinEnable", {
            Title = "Enable Spinbot", Flag = "SpinEnabled",
            Default = Config.SpinEnabled,
            Callback = function(v)
                Config.SpinEnabled = v
                if v then startSpin() else stopSpin() end
            end,
        })
        Tabs.Movement:CreateSlider("SpinSpeed", {
            Title = "Spin Speed (deg/s)", Flag = "SpinSpeed",
            Default = Config.SpinSpeed, Min = 60, Max = 3600, Rounding = 0,
            Callback = function(v) Config.SpinSpeed = v end,
        })
        Tabs.Movement:CreateSection("Strafe")
        Tabs.Movement:CreateToggle("StrafeEnable", {
            Title = "Auto Strafe", Flag = "StrafeEnabled",
            Default = Config.StrafeEnabled,
            Callback = function(v)
                Config.StrafeEnabled = v
                if v then startStrafe() else stopStrafe() end
            end,
        })
        Tabs.Movement:CreateSlider("StrafeRange", {
            Title = "Strafe Range", Flag = "StrafeRange",
            Default = Config.StrafeRange, Min = 0.5, Max = 8, Rounding = 1,
            Callback = function(v) Config.StrafeRange = v end,
        })
        Tabs.Movement:CreateSlider("StrafeDistance", {
            Title = "Strafe Distance (s)", Flag = "StrafeDistance",
            Default = Config.StrafeDistance, Min = 0.1, Max = 2, Rounding = 2,
            Callback = function(v) Config.StrafeDistance = v end,
        })
        Tabs.Movement:CreateSlider("StrafeSmooth", {
            Title = "Strafe Smoothness", Flag = "StrafeSmooth",
            Default = Config.StrafeSmooth, Min = 0.5, Max = 30, Rounding = 1,
            Callback = function(v) Config.StrafeSmooth = v end,
        })
        Tabs.Movement:CreateToggle("NoClipEnable", {
            Title = "Noclip", Flag = "NoClipEnabled",
            Default = Config.NoClipEnabled,
            Callback = function(v) Config.NoClipEnabled = v end,
        })

        Tabs.Settings:CreateToggle("AntiAFK", {
            Title = "Anti-AFK", Flag = "AntiAFKEnabled",
            Default = Config.AntiAFKEnabled,
            Callback = function(v) Config.AntiAFKEnabled = v; if v then startAntiAfk() else stopAntiAfk() end end,
        })
        Tabs.Settings:CreateParagraph("Debug", {
            Title = "Debug",
            Content = string.format(
                "RemoteEvent: %s\nTeams: N=%s P=%s Po=%s\nMouse: abs=%s rel=%s\nHBE: resizes every body part (R15 compatible)\nNoclip: Heartbeat rescan (no ragdoll fall-through)\nMouse lock: hold %s to lock cursor to head",
                RemoteEvent and "OK" or "MISSING",
                TeamRefs.Neutral and "ok" or "?",
                TeamRefs.Prisoner and "ok" or "?",
                TeamRefs.Police and "ok" or "?",
                tostring(hasMouseAbs), tostring(hasMouseRel),
                Config.MouseLockKey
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
            Title = "Xenon LIP v3.4",
            Content = "Mouse lock + fixed noclip + HBE (R15).",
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
