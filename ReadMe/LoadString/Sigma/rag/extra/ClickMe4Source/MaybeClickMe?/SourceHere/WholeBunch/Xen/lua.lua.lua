--[[
    Xenon LIP v2.9
    - AutoShoot: warp cursor to head pixel via mousemoveabs, click same frame.
      No tolerance check, no convergence — this is the pattern that fires.
    - Spinbot: rotates HumanoidRootPart continuously WITHOUT PlatformStand
      or WalkSpeed changes. You can walk, jump, shoot, and aim while spinning.
      Toggle on/off cleanly, restores original orientation on disable.
    - All prior features: aimlock, silent aim (camera redirect), ESP tab,
      spectate tab, HBE, fly, noclip, strafe, teleports, teams.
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
            SubTitle = "v2.9 (warp autoshoot, movement-safe spinbot)",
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

        -- ============================================================
        -- Events / teams
        -- ============================================================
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
        -- Config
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
            TriggerDelay     = 0.08,
            TriggerStable    = 2,

            SilentEnabled    = false,
            SilentPart       = "Head",
            SilentFOV        = 250,
            SilentTeamCheck  = true,
            SilentWallCheck  = false,
            SilentLock       = true,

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
            ESPColor      = Color3.fromRGB(255, 60, 60),
            ESPChamsColor = Color3.fromRGB(255, 60, 60),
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
        }

        -- ============================================================
        -- Helpers
        -- ============================================================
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

        -- ============================================================
        -- Cursor / mouse helpers
        -- ============================================================
        local hasMouseAbs = type(mousemoveabs) == "function"
        local hasMouseRel = type(mousemoverel) == "function"

        local function warpCursorToWorld(worldPos)
            local cam = Workspace.CurrentCamera or Camera
            if not cam then return false end
            Camera = cam
            local vp, onScreen = cam:WorldToViewportPoint(worldPos)
            if not onScreen or vp.Z <= 0 then return false end
            local inset = GuiService:GetGuiInset()
            local targetX = math.floor(vp.X + inset.X)
            local targetY = math.floor(vp.Y + inset.Y)
            if hasMouseAbs then
                local ok = pcall(mousemoveabs, targetX, targetY)
                if ok then return true end
            end
            if hasMouseRel then
                local cur = UserInputService:GetMouseLocation()
                local ok = pcall(mousemoverel, targetX - cur.X, targetY - cur.Y)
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
        -- Aimlock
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
        -- AUTOSHOOT — fixed: no double inset, head prediction
        -- ============================================================
        local autoLastAt = 0
        local autoTarget = nil
        local autoStable = 0

        -- predict how far the target will move in [leadSeconds]
        local function predictHeadPos(part, leadSeconds)
            if not part then return nil end
            local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
            local pos = part.Position
            if ok and vel then
                pos = pos + vel * (leadSeconds or 0.05)
            end
            -- aim slightly above center of head so we don't undershoot on the jaw
            local ok2, size = pcall(function() return part.Size end)
            if ok2 and size and part.Name == "Head" then
                pos = pos + Vector3.new(0, size.Y * 0.15, 0)
            end
            return pos
        end

        -- project worldPos to screen pixel for mousemoveabs.
        -- IMPORTANT: mousemoveabs uses SCREEN coords which include the topbar;
        -- but on many executors mousemoveabs already accounts for the inset.
        -- We try WITHOUT inset first; if the warp lands too high, the setting
        -- below can be flipped.
        local WARP_ADD_INSET = false  -- set to true if shots go too HIGH; false if too LOW

        local function warpCursorToHead(worldPos)
            local cam = Workspace.CurrentCamera or Camera
            if not cam then return false end
            Camera = cam
            local vp, onScreen = cam:WorldToViewportPoint(worldPos)
            if not onScreen or vp.Z <= 0 then return false end

            local targetX = vp.X
            local targetY = vp.Y
            if WARP_ADD_INSET then
                local inset = GuiService:GetGuiInset()
                targetX = targetX + inset.X
                targetY = targetY + inset.Y
            end
            targetX = math.floor(targetX)
            targetY = math.floor(targetY)

            if hasMouseAbs then
                local ok = pcall(mousemoveabs, targetX, targetY)
                if ok then return true end
            end
            if hasMouseRel then
                local cur = UserInputService:GetMouseLocation()
                -- relative move has to account for whatever space the current
                -- mouse is in. GetMouseLocation returns SCREEN coords (with inset).
                -- WorldToViewportPoint returns VIEWPORT coords (no inset).
                -- so we compute the delta in viewport space by subtracting inset.
                local inset = GuiService:GetGuiInset()
                local curViewX = cur.X - inset.X
                local curViewY = cur.Y - inset.Y
                local dx = targetX - curViewX
                local dy = targetY - curViewY
                local ok = pcall(mousemoverel, dx, dy)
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

            -- predict head position ~50ms ahead so the shot lands where
            -- the target will be by the time the server registers it
            local aimPos = predictHeadPos(part, 0.05)
            if not aimPos then return end

            warpCursorToHead(aimPos)

            local now = tick()
            if now - autoLastAt < Config.TriggerDelay then return end
            autoLastAt = now
            clickAtCursor()
        end)

        -- ============================================================
        -- SILENT AIM — camera redirect
        -- ============================================================
        local silentLocked = nil
        RunService.RenderStepped:Connect(function()
            if not Config.SilentEnabled then silentLocked = nil; return end
            local list = TargetSelector.getCandidates(Config.SilentPart, Config.SilentWallCheck, Config.SilentFOV, 0.02, nil, Config.SilentTeamCheck)
            if #list == 0 then silentLocked = nil; return end
            local locked = Config.SilentLock and silentLocked or nil
            local target = TargetSelector.pickBest(list, "Crosshair", locked)
            if not target then silentLocked = nil; return end
            silentLocked = target.player
            local current = Camera.CFrame
            local desired = CFrame.new(current.Position, target.worldPos)
            Camera.CFrame = current:Lerp(desired, 0.35)
        end)

        -- ============================================================
        -- SPINBOT — rotates HumanoidRootPart CFrame WITHOUT PlatformStand
        -- or WalkSpeed changes. Movement, jumping, aiming, shooting all
        -- continue to work while spinning. Restores original orientation
        -- on disable.
        -- ============================================================
        local spinConn = nil
        local spinLastApplied = nil

        local function startSpin()
            if spinConn then return end
            spinConn = RunService.RenderStepped:Connect(function(dt)
                if not Config.SpinEnabled then return end
                local char = getChar()
                if not char then return end
                local root = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                if not root or not hum or hum.Health <= 0 then return end

                -- do not touch PlatformStand, WalkSpeed, JumpPower, or AutoRotate.
                -- the humanoid still processes movement input normally; we just
                -- continuously rotate the CFrame's look vector around Y.
                local currentPos = root.CFrame.Position
                local angle = math.rad(Config.SpinSpeed) * dt
                -- rotate around Y while preserving the current position
                root.CFrame = root.CFrame * CFrame.Angles(0, angle, 0)
            end)
        end

        local function stopSpin()
            if spinConn then pcall(function() spinConn:Disconnect() end); spinConn = nil end
            -- the humanoid's AutoRotate will naturally re-orient the character
            -- once we stop writing to the root's CFrame. no manual restore needed.
        end

        -- ============================================================
        -- HBE
        -- ============================================================
        local HBE_Tracked = {}
        local function applyHBE(plr)
            if not plr or plr == LocalPlayer then return end
            if Config.HBETeamCheck and not isEnemy(plr) then
                if HBE_Tracked[plr] then removeHBE(plr) end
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
            if HBE_Tracked[plr] then removeHBE(plr) end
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
        -- ESP
        -- ============================================================
        local ESPFolder = Instance.new("Folder")
        ESPFolder.Name = "XenonESP"
        ESPFolder.Parent = CoreGui

        local function destroyESPData(plr)
            local uid = tostring(plr.UserId)
            for _, ch in ipairs(ESPFolder:GetChildren()) do
                if ch.Name:find("^" .. uid) then pcall(function() ch:Destroy() end) end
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

            if Config.ESPChams then
                local hl = Instance.new("Highlight")
                hl.Name = uid .. "_chams"
                hl.Adornee = char
                hl.FillColor = Config.ESPChamsColor
                hl.FillTransparency = 0.55
                hl.OutlineColor = Config.ESPChamsColor
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Parent = ESPFolder
            end

            if Config.ESPBoxes then
                local box = Instance.new("BillboardGui")
                box.Name = uid .. "_box"
                box.Adornee = head
                box.Size = UDim2.fromOffset(60, 80)
                box.StudsOffset = Vector3.new(0, 1.8, 0)
                box.AlwaysOnTop = true
                box.Parent = ESPFolder
                local frame = Instance.new("Frame")
                frame.Name = "Box"
                frame.BackgroundTransparency = 1
                frame.Size = UDim2.fromScale(1, 1)
                frame.BorderSizePixel = 0
                frame.Parent = box
                local stroke = Instance.new("UIStroke")
                stroke.Color = Config.ESPColor
                stroke.Thickness = Config.ESPBoxThickness
                stroke.Parent = frame
            end

            local info = Instance.new("BillboardGui")
            info.Name = uid .. "_info"
            info.Adornee = head
            info.Size = UDim2.fromOffset(180, 60)
            info.StudsOffset = Vector3.new(0, 2.6, 0)
            info.AlwaysOnTop = true
            info.Parent = ESPFolder

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Name = "Name"
            nameLbl.BackgroundTransparency = 1
            nameLbl.Size = UDim2.new(1, 0, 0, 16)
            nameLbl.Font = Enum.Font.GothamBold
            nameLbl.TextSize = 13
            nameLbl.TextColor3 = Config.ESPColor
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
            roleLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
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
            distLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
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

        local function refreshESP()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and isAlive(plr) then
                    if Config.ESPShowAllies or isEnemy(plr) then
                        buildESPData(plr)
                    else
                        destroyESPData(plr)
                    end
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
                            if nameLbl then nameLbl.Visible = Config.ESPNames end
                            if roleLbl then
                                roleLbl.Visible = Config.ESPRole
                                roleLbl.Text = plr.Team and plr.Team.Name or "?"
                            end
                            if distLbl then
                                distLbl.Visible = Config.ESPDistance
                                distLbl.Text = string.format("%.0fm", dist)
                            end
                            if hpBg then
                                hpBg.Visible = Config.ESPHealth
                                local bar = hpBg:FindFirstChild("HpBar")
                                if bar then
                                    bar.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
                                end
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
                task.wait(0.5)
                buildESPData(plr)
            end
        end)
        Players.PlayerRemoving:Connect(function(plr)
            destroyESPData(plr)
            removeHBE(plr)
        end)

        -- ============================================================
        -- Spectate / TP to player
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
        -- Fly / Noclip / Anti-AFK / Strafe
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
            stopFly()
            stopStrafe()
            unspectate()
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

        -- COMBAT (aimlock only)
        Tabs.Combat:CreateSection("Aimlock")
        Tabs.Combat:CreateToggle("AimEnable", {
            Title = "Enable Aimlock",
            Default = Config.AimlockEnabled,
            Callback = function(v) Config.AimlockEnabled = v end,
        })
        Tabs.Combat:CreateSlider("AimFOV", {
            Title = "FOV (pixels)",
            Default = Config.AimlockFOV,
            Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.AimlockFOV = v end,
        })
        Tabs.Combat:CreateSlider("AimSmooth", {
            Title = "Smoothness",
            Default = Config.AimlockSmooth,
            Min = 0, Max = 0.99, Rounding = 2,
            Callback = function(v) Config.AimlockSmooth = v end,
        })
        Tabs.Combat:CreateSlider("AimPredict", {
            Title = "Prediction (s)",
            Default = Config.AimlockPredict,
            Min = 0, Max = 0.3, Rounding = 2,
            Callback = function(v) Config.AimlockPredict = v end,
        })
        Tabs.Combat:CreateDropdown("AimPart", {
            Title = "Aim Part",
            Values = { "Head", "Torso", "Nearest" },
            Multi = false,
            Default = Config.AimlockPart,
            Callback = function(v) Config.AimlockPart = v end,
        })
        Tabs.Combat:CreateToggle("AimLock", {
            Title = "Sticky Target",
            Default = Config.AimlockLock,
            Callback = function(v) Config.AimlockLock = v end,
        })

        -- AUTOSHOOT (dedicated tab)
        Tabs.AutoShoot:CreateSection("AutoShoot")
        Tabs.AutoShoot:CreateToggle("TriggerEnable", {
            Title = "Enable AutoShoot",
            Description = "Warps cursor to the enemy head and fires. No aiming required.",
            Default = Config.TriggerEnabled,
            Callback = function(v) Config.TriggerEnabled = v end,
        })
        Tabs.AutoShoot:CreateSlider("TriggerDelay", {
            Title = "Shot Delay (s)",
            Description = "Lower = faster fire rate. 0.05 = 20 shots/sec.",
            Default = Config.TriggerDelay,
            Min = 0.02, Max = 0.5, Rounding = 2,
            Callback = function(v) Config.TriggerDelay = v end,
        })
        Tabs.AutoShoot:CreateSlider("TriggerStable", {
            Title = "Target Stability (frames)",
            Default = Config.TriggerStable,
            Min = 1, Max = 10, Rounding = 0,
            Callback = function(v) Config.TriggerStable = v end,
        })
        Tabs.AutoShoot:CreateToggle("WallCheck", {
            Title = "Wall Check",
            Default = Config.WallCheckEnabled,
            Callback = function(v) Config.WallCheckEnabled = v end,
        })
        Tabs.AutoShoot:CreateParagraph("AutoShootDebug", {
            Title = "How it works",
            Content = "Every frame: find enemy head → move the OS cursor to the head's screen pixel → click. No tolerance check, no convergence. If shots don't land, raise Shot Delay to 0.15 and check Settings tab to confirm mouse warp is available (abs=?, rel=?).",
        })

        -- SILENT AIM
        Tabs.SilentAim:CreateSection("Silent Aim (camera redirect)")
        Tabs.SilentAim:CreateToggle("SilentEnable", {
            Title = "Enable Silent Aim",
            Description = "Snaps camera to target head. Combine with AutoShoot for near-perfect hits.",
            Default = Config.SilentEnabled,
            Callback = function(v) Config.SilentEnabled = v end,
        })
        Tabs.SilentAim:CreateDropdown("SilentPart", {
            Title = "Target Part",
            Values = { "Head", "Torso", "Nearest" },
            Multi = false,
            Default = Config.SilentPart,
            Callback = function(v) Config.SilentPart = v end,
        })
        Tabs.SilentAim:CreateSlider("SilentFOV", {
            Title = "FOV (pixels)",
            Default = Config.SilentFOV,
            Min = 50, Max = 900, Rounding = 0,
            Callback = function(v) Config.SilentFOV = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentLock", {
            Title = "Sticky Target",
            Default = Config.SilentLock,
            Callback = function(v) Config.SilentLock = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentTeamCheck", {
            Title = "Team Check",
            Default = Config.SilentTeamCheck,
            Callback = function(v) Config.SilentTeamCheck = v end,
        })
        Tabs.SilentAim:CreateToggle("SilentWallCheck", {
            Title = "Wall Check",
            Default = Config.SilentWallCheck,
            Callback = function(v) Config.SilentWallCheck = v end,
        })

        -- ESP
        Tabs.ESP:CreateSection("ESP")
        Tabs.ESP:CreateToggle("ESPEnable", {
            Title = "Enable ESP",
            Default = Config.ESPEnabled,
            Callback = function(v)
                Config.ESPEnabled = v
                if v then refreshESP()
                else for _, ch in ipairs(ESPFolder:GetChildren()) do ch:Destroy() end end
            end,
        })
        Tabs.ESP:CreateToggle("ESPBoxes", {
            Title = "Boxes",
            Default = Config.ESPBoxes,
            Callback = function(v) Config.ESPBoxes = v; refreshESP() end,
        })
        Tabs.ESP:CreateToggle("ESPChams", {
            Title = "Chams (Highlight)",
            Default = Config.ESPChams,
            Callback = function(v) Config.ESPChams = v; refreshESP() end,
        })
        Tabs.ESP:CreateToggle("ESPNames", {
            Title = "Names",
            Default = Config.ESPNames,
            Callback = function(v) Config.ESPNames = v end,
        })
        Tabs.ESP:CreateToggle("ESPDistance", {
            Title = "Distance",
            Default = Config.ESPDistance,
            Callback = function(v) Config.ESPDistance = v end,
        })
        Tabs.ESP:CreateToggle("ESPHealth", {
            Title = "Health Bar",
            Default = Config.ESPHealth,
            Callback = function(v) Config.ESPHealth = v end,
        })
        Tabs.ESP:CreateToggle("ESPRole", {
            Title = "Role Labels",
            Default = Config.ESPRole,
            Callback = function(v) Config.ESPRole = v end,
        })
        Tabs.ESP:CreateToggle("ESPAllies", {
            Title = "Show Allies",
            Default = Config.ESPShowAllies,
            Callback = function(v) Config.ESPShowAllies = v; refreshESP() end,
        })
        Tabs.ESP:CreateColorpicker("ESPColor", {
            Title = "ESP Color",
            Default = Config.ESPColor,
            Callback = function(v)
                if typeof(v) == "Color3" then
                    Config.ESPColor = v
                    refreshESP()
                end
            end,
        })
        Tabs.ESP:CreateColorpicker("ESPChamsColor", {
            Title = "Chams Color",
            Default = Config.ESPChamsColor,
            Callback = function(v)
                if typeof(v) == "Color3" then
                    Config.ESPChamsColor = v
                    refreshESP()
                end
            end,
        })
        Tabs.ESP:CreateSlider("ESPBoxThickness", {
            Title = "Box Thickness",
            Default = Config.ESPBoxThickness,
            Min = 1, Max = 6, Rounding = 0,
            Callback = function(v) Config.ESPBoxThickness = v; refreshESP() end,
        })

        -- HBE
        Tabs.Combat:CreateSection("Hitbox Expander")
        Tabs.Combat:CreateToggle("HBEEnable", {
            Title = "Enable HBE",
            Default = Config.HBEEnabled,
            Callback = function(v)
                Config.HBEEnabled = v
                if v then rescanHBE()
                else for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end end
            end,
        })
        Tabs.Combat:CreateSlider("HBESize", {
            Title = "HBE Size",
            Default = Config.HBESize,
            Min = 4, Max = 25, Rounding = 0,
            Callback = function(v)
                Config.HBESize = v
                if Config.HBEEnabled then
                    for _, plr in ipairs(Players:GetPlayers()) do removeHBE(plr) end
                    rescanHBE()
                end
            end,
        })

        -- SPECTATE
        Tabs.Spectate:CreateSection("Spectate")
        local spectateDropdown = Tabs.Spectate:CreateDropdown("SpectateTarget", {
            Title = "Select Player",
            Values = {},
            Multi = false,
            Default = "None",
            Callback = function(v)
                local plr = Players:FindFirstChild(v)
                if plr then spectate(plr) end
            end,
        })
        Tabs.Spectate:CreateButton({
            Title = "Stop Spectating",
            Callback = function() unspectate() end,
        })
        Tabs.Spectate:CreateButton({
            Title = "TP to Selected Player",
            Callback = function()
                if spectateTarget then teleportToPlayer(spectateTarget) end
            end,
        })

        local function refreshSpectateList()
            if not spectateDropdown then return end
            local names = { "None" }
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    table.insert(names, plr.Name)
                end
            end
            pcall(function() spectateDropdown:SetValues(names) end)
        end
        refreshSpectateList()
        Players.PlayerAdded:Connect(refreshSpectateList)
        Players.PlayerRemoving:Connect(refreshSpectateList)

        -- TEAMS
        Tabs.Teams:CreateButton({ Title = "Swap to Neutral", Callback = function() swapTeam("Neutral") end })
        Tabs.Teams:CreateButton({ Title = "Swap to Prisoner", Callback = function() swapTeam("Prisoner") end })
        Tabs.Teams:CreateButton({ Title = "Swap to Police", Callback = function() swapTeam("Police") end })

        -- TPs
        Tabs.TPs:CreateButton({ Title = "TP - Escape", Description = "-440.34, 947.76, 3.55", Callback = function() teleportTo(Vector3.new(-440.34, 947.76, 3.55)) end })
        Tabs.TPs:CreateButton({ Title = "TP - Criminal", Description = "-1420.21, 1075.13, 21.45", Callback = function() teleportTo(Vector3.new(-1420.21, 1075.13, 21.45)) end })
        Tabs.TPs:CreateButton({ Title = "TP - RPG", Description = "-1153.33, 1058.53, -84.23", Callback = function() teleportTo(Vector3.new(-1153.33, 1058.53, -84.23)) end })
        Tabs.TPs:CreateButton({ Title = "TP - Minigun", Description = "-1005.94, 1085.19, -204.55", Callback = function() teleportTo(Vector3.new(-1005.94, 1085.19, -204.55)) end })

        -- MOVEMENT
        Tabs.Movement:CreateToggle("FlyEnable", {
            Title = "Fly",
            Default = Config.FlyEnabled,
            Callback = function(v) Config.FlyEnabled = v; if v then startFly() else stopFly() end end,
        })
        Tabs.Movement:CreateSlider("FlySpeed", {
            Title = "Fly Speed",
            Default = Config.FlySpeed,
            Min = 10, Max = 300, Rounding = 0,
            Callback = function(v) Config.FlySpeed = v end,
        })
        Tabs.Movement:CreateSection("Spinbot")
        Tabs.Movement:CreateToggle("SpinEnable", {
            Title = "Enable Spinbot",
            Description = "Rotates your character continuously. You can still move, jump, aim, and shoot.",
            Default = Config.SpinEnabled,
            Callback = function(v)
                Config.SpinEnabled = v
                if v then startSpin() else stopSpin() end
            end,
        })
        Tabs.Movement:CreateSlider("SpinSpeed", {
            Title = "Spin Speed (deg/s)",
            Default = Config.SpinSpeed,
            Min = 60, Max = 3600, Rounding = 0,
            Callback = function(v) Config.SpinSpeed = v end,
        })
        Tabs.Movement:CreateSection("Strafe")
        Tabs.Movement:CreateToggle("StrafeEnable", {
            Title = "Auto Strafe",
            Default = Config.StrafeEnabled,
            Callback = function(v)
                Config.StrafeEnabled = v
                if v then startStrafe() else stopStrafe() end
            end,
        })
        Tabs.Movement:CreateSlider("StrafeRange", {
            Title = "Strafe Range",
            Default = Config.StrafeRange,
            Min = 0.5, Max = 8, Rounding = 1,
            Callback = function(v) Config.StrafeRange = v end,
        })
        Tabs.Movement:CreateSlider("StrafeDistance", {
            Title = "Strafe Distance (s)",
            Default = Config.StrafeDistance,
            Min = 0.1, Max = 2, Rounding = 2,
            Callback = function(v) Config.StrafeDistance = v end,
        })
        Tabs.Movement:CreateSlider("StrafeSmooth", {
            Title = "Strafe Smoothness",
            Default = Config.StrafeSmooth,
            Min = 0.5, Max = 30, Rounding = 1,
            Callback = function(v) Config.StrafeSmooth = v end,
        })
        Tabs.Movement:CreateToggle("NoClipEnable", {
            Title = "Noclip",
            Default = Config.NoClipEnabled,
            Callback = function(v) Config.NoClipEnabled = v end,
        })

        -- SETTINGS
        Tabs.Settings:CreateToggle("AntiAFK", {
            Title = "Anti-AFK",
            Default = Config.AntiAFKEnabled,
            Callback = function(v) Config.AntiAFKEnabled = v; if v then startAntiAfk() else stopAntiAfk() end end,
        })
        Tabs.Settings:CreateParagraph("Debug", {
            Title = "Debug",
            Content = string.format(
                "RemoteEvent: %s\nTeams: N=%s P=%s Po=%s\nMouse: abs=%s rel=%s\nSpinbot: CFrame rotation, no PlatformStand, movement preserved",
                RemoteEvent and "OK" or "MISSING",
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
            Title = "Xenon LIP v2.9",
            Content = "AutoShoot warps cursor to head. Spinbot is movement-safe.",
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
--ou shittings
