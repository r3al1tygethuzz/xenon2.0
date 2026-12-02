--I AM THE GUARDIAN--

-- ============================================================
-- INSTANT LOADING SCREEN (shows before any heavy work)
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
        if type(gethui) == "function" then
            LoadingGui.Parent = gethui()
            parented = true
        end
    end)
    if not parented then
        pcall(function()
            LoadingGui.Parent = CoreGui
            parented = LoadingGui.Parent ~= nil
        end)
    end

    local bg = Instance.new("Frame")
    bg.Name = "Bg"
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    bg.BackgroundTransparency = 0.15
    bg.BorderSizePixel = 0
    bg.Parent = LoadingGui

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(340, 128)
    card.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    card.BorderSizePixel = 0
    card.Parent = LoadingGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(220, 50, 50)
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 0, 28)
    title.Position = UDim2.fromOffset(20, 16)
    title.BackgroundTransparency = 1
    title.Text = "Xenon MM2"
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
    local barBgCorner = Instance.new("UICorner")
    barBgCorner.CornerRadius = UDim.new(1, 0)
    barBgCorner.Parent = barBg

    LoadingFill = Instance.new("Frame")
    LoadingFill.Size = UDim2.fromScale(0.05, 1)
    LoadingFill.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
    LoadingFill.BorderSizePixel = 0
    LoadingFill.Parent = barBg
    local barFillCorner = Instance.new("UICorner")
    barFillCorner.CornerRadius = UDim.new(1, 0)
    barFillCorner.Parent = LoadingFill

    local finished = false
    FinishLoading = function()
        if finished or not LoadingGui or not LoadingGui.Parent then return end
        finished = true
        LoadingStatus.Text = "Ready"
        pcall(function()
            TweenService:Create(LoadingFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(1, 1) }):Play()
        end)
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
    if LoadingStatus and LoadingStatus.Parent then
        LoadingStatus.Text = tostring(text or "")
    end
    if LoadingFill and LoadingFill.Parent and type(progress) == "number" then
        local p = math.clamp(progress, 0, 1)
        pcall(function()
            TweenService:Create(LoadingFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(math.max(0.05, p), 1)
            }):Play()
        end)
    end
end

-- ============================================================
-- MAIN INIT (spawned so script returns instantly)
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

        -- If loading GUI ended up in CoreGui only and PlayerGui becomes preferable later, keep it simple.
        if LoadingGui and LoadingGui.Parent == nil then
            pcall(function() LoadingGui.Parent = (type(gethui) == "function" and gethui()) or CoreGui end)
        end

        local RunService        = game:GetService("RunService")
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local UserInputService  = game:GetService("UserInputService")
        local VirtualUser       = game:GetService("VirtualUser")
        local Workspace         = game:GetService("Workspace")

        local Camera = Workspace.CurrentCamera
        Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
            local cam = Workspace.CurrentCamera
            if cam then Camera = cam end
        end)

        print("[Xenon] LocalPlayer ready:", LocalPlayer.Name)

        -- ============================================================
        -- FAST CACHED HTTP FETCH + PARALLEL LIBRARY LOAD
        -- ============================================================
        setLoadingStatus("Loading UI libraries...", 0.2)

        local function fetchCached(url, name)
            local cacheDir = "XenonMM2_cache"
            local cacheFile = cacheDir .. "/" .. name
            local canFS = type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"

            if canFS then
                local okExists, exists = pcall(isfile, cacheFile)
                if okExists and exists then
                    local okRead, data = pcall(readfile, cacheFile)
                    if okRead and type(data) == "string" and #data > 100 then
                        return data, true
                    end
                end
            end

            local src
            local ok1, r1 = pcall(function() return game:HttpGetAsync(url) end)
            if ok1 and type(r1) == "string" and #r1 > 100 then
                src = r1
            end

            if not src then
                local ok2, r2 = pcall(function()
                    local req = (syn and syn.request)
                        or (http and http.request)
                        or http_request
                        or request
                    if type(req) == "function" then
                        local resp = req({ Url = url, Method = "GET" })
                        return resp and (resp.Body or resp.body)
                    end
                end)
                if ok2 and type(r2) == "string" and #r2 > 100 then
                    src = r2
                end
            end

            if not src then
                error("Failed to fetch: " .. url)
            end

            if canFS then
                pcall(function()
                    if type(makefolder) == "function" then
                        pcall(makefolder, cacheDir)
                    end
                    writefile(cacheFile, src)
                end)
            end

            return src, false
        end

        local libSources, libErrors = {}, {}
        local function fetchAsync(key, url, name)
            task.spawn(function()
                local ok, srcOrErr = pcall(fetchCached, url, name)
                if ok then
                    libSources[key] = srcOrErr
                else
                    libErrors[key] = tostring(srcOrErr)
                end
                libSources[key .. "_done"] = true
            end)
        end

        fetchAsync("lib",  "https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Fluent.luau", "Fluent.luau")
        fetchAsync("save", "https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Addons/SaveManager.luau", "SaveManager.luau")
        fetchAsync("iface","https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Addons/InterfaceManager.luau", "InterfaceManager.luau")

        local tLib = tick()
        while not (libSources.lib_done and libSources.save_done and libSources.iface_done) do
            if tick() - tLib > 20 then
                break
            end
            task.wait(0.03)
        end

        if libErrors.lib or libErrors.save or libErrors.iface or not libSources.lib or not libSources.save or not libSources.iface then
            local msg = "Library load failed:\n"
                .. tostring(libErrors.lib or (libSources.lib and "" or "Fluent timeout"))
                .. "\n" .. tostring(libErrors.save or (libSources.save and "" or "SaveManager timeout"))
                .. "\n" .. tostring(libErrors.iface or (libSources.iface and "" or "InterfaceManager timeout"))
            error(msg)
        end

        setLoadingStatus("Initializing UI...", 0.45)
        local Library = loadstring(libSources.lib)()
        local SaveManager = loadstring(libSources.save)()
        local InterfaceManager = loadstring(libSources.iface)()

        InterfaceManager:SetFolder("XenonMM2")
        pcall(function() InterfaceManager:LoadSettings() end)

        local Window = Library:CreateWindow{
            Title = "Xenon MM2",
            SubTitle = "v3.4",
            TabWidth = 140,
            Size = UDim2.fromOffset(640, 440),
            Resize = true,
            MinSize = Vector2.new(470, 380),
            Acrylic = true,
            Theme = "Darker",
            MinimizeKey = Enum.KeyCode.RightShift,
            Alignment = InterfaceManager.Settings and InterfaceManager.Settings.Alignment or "Left",
        }

        local Tabs = {
            Murderer = Window:CreateTab{ Title = "Murderer", Icon = "knife" },
            Sheriff  = Window:CreateTab{ Title = "Sheriff",  Icon = "crosshair" },
            CoinFarm = Window:CreateTab{ Title = "Coins",    Icon = "coins" },
            ESP      = Window:CreateTab{ Title = "ESP",      Icon = "eye" },
            Movement = Window:CreateTab{ Title = "Movement", Icon = "footprints" },
            Settings = Window:CreateTab{ Title = "Settings", Icon = "settings" },
        }

        local Options = Library.Options

        -- ============================================================
        -- PARALLEL SAFE MODULE LOADER (MM2 framework)
        -- ============================================================
        setLoadingStatus("Loading MM2 modules...", 0.62)

        local function safeRequirePath(path, timeoutSec)
            local ok, result = pcall(function()
                local node = ReplicatedStorage
                for _, seg in ipairs(path) do
                    node = node:WaitForChild(seg, timeoutSec or 2)
                    if not node then error("missing " .. seg) end
                end
                return require(node)
            end)
            return ok and result or nil
        end

        local moduleResults = {}
        local modulePending = 0
        local moduleDone = 0
        local function loadModuleAsync(name, path)
            modulePending += 1
            task.spawn(function()
                moduleResults[name] = safeRequirePath(path, 2)
                moduleDone += 1
            end)
        end

        loadModuleAsync("CharacterRayOrigin", {"Modules", "CharacterRayOrigin"})
        loadModuleAsync("BulletRenderer",     {"Modules", "BulletRenderer"})
        loadModuleAsync("WeaponRaycast",      {"Modules", "WeaponRaycast"})
        loadModuleAsync("CollisionGroups",    {"Modules", "CollisionGroups"})
        loadModuleAsync("Tags",               {"Modules", "Tags"})
        loadModuleAsync("InvulnController",   {"Ability", "InvulnerableStateController"})

        local tMod = tick()
        while moduleDone < modulePending and tick() - tMod < 3 do
            task.wait(0.03)
        end

        local CharacterRayOrigin = moduleResults.CharacterRayOrigin
        local BulletRenderer     = moduleResults.BulletRenderer
        local WeaponRaycast      = moduleResults.WeaponRaycast
        local CollisionGroups    = moduleResults.CollisionGroups
        local Tags               = moduleResults.Tags
        local InvulnController   = moduleResults.InvulnController

        local Remotes        = ReplicatedStorage:FindFirstChild("Remotes")
        local ShootGunRemote = Remotes and Remotes:FindFirstChild("ShootGun")
        local StabRemote     = Remotes and Remotes:FindFirstChild("Stab")
        local ThrowStartRmt  = Remotes and Remotes:FindFirstChild("ThrowStart")
        local ThrowHitRmt    = Remotes and Remotes:FindFirstChild("ThrowHit")

        local HAS_COMBAT   = CharacterRayOrigin and BulletRenderer and WeaponRaycast
                             and CollisionGroups and ShootGunRemote ~= nil
        local HAS_KNIFE    = CharacterRayOrigin and WeaponRaycast and CollisionGroups
                             and StabRemote ~= nil
        local GUN_TAG      = (Tags and Tags.GUN_TOOL)   or "GUN_TOOL"
        local KNIFE_TAG    = (Tags and Tags.KNIFE_TOOL) or "KNIFE_TOOL"
        local SCREEN_GROUP = (CollisionGroups and CollisionGroups.SCREEN_RAYCAST) or "ScreenRaycast"

        -- ============================================================
        -- RUNTIME STATE
        -- ============================================================
        setLoadingStatus("Starting systems...", 0.78)

        local KNIFE_COOLDOWN = 0.15

        local KillAuraEnabled    = false
        local KillAuraRange      = 15
        local TeleportKillAll    = false
        local AutoShootMurderer  = false
        local AimAssistEnabled   = false
        local AimSmoothness      = 0.2
        local AutoGrabGun        = false

        local PlayerESP          = false
        local RoleESP            = false
        local GunESP             = false

        local SpeedBoostEnabled  = false
        local WalkSpeedValue     = 24
        local NoClipEnabled      = false

        local SpinBotEnabled     = false
        local SpinSpeed          = 1440
        local spinConn           = nil
        local spinAccum          = 0

        local AntiAFKEnabled     = false
        local antiAfkConn        = nil

        local NoclipActive       = false
        local OriginalCollide    = {}
        local OriginalWalk       = nil
        local LastKnifeAct       = 0
        local LastShotAct        = 0
        local CurrentTool        = nil
        local CurrentToolKind    = nil

        -- coin farm state
        local CoinFarmEnabled       = false
        local CoinTeleportDelay     = 0.4
        local CoinKeyword           = "coin"
        local CoinHeightOffset      = 0
        local CoinMoveSpeed         = 20
        local CoinDiveDepth         = 12
        local CoinCollected         = 0
        local CoinFrames            = {}
        local CoinFramesRefresh     = 0
        local CoinTargetIndex       = 0
        local CoinSwitchTime        = 0
        local CoinWasEmpty          = false
        local CoinTween             = nil
        local CoinTweenActive       = false
        local CoinProxy             = nil
        local CoinApplyConn         = nil
        local CoinLegSeq            = nil
        local CoinLegIdx            = 0
        local CoinOriginalWalk      = nil
        local CoinOriginalJump      = nil
        local FORCE_RESET_CF        = CFrame.new(13.15, 345.94, -112.90)

        -- ============================================================
        -- MM2 HELPERS
        -- ============================================================
        local function GetPlayerRole(player)
            if not player or not player.Character then return "Innocent" end
            local char = player.Character
            local backpack = player:FindFirstChild("Backpack")
            if char:FindFirstChild("Knife") or (backpack and backpack:FindFirstChild("Knife")) then
                return "Murderer"
            elseif char:FindFirstChild("Gun") or (backpack and backpack:FindFirstChild("Gun")) then
                return "Sheriff"
            end
            return "Innocent"
        end

        local function GetRoleColor(role)
            if role == "Murderer" then return Color3.fromRGB(255, 65, 84) end
            if role == "Sheriff"  then return Color3.fromRGB(0, 150, 255) end
            return Color3.fromRGB(46, 204, 113)
        end

        local function GetMurderer()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and GetPlayerRole(p) == "Murderer" then return p end
            end
            return nil
        end

        local function GetDroppedGun()
            for _, obj in ipairs(Workspace:GetChildren()) do
                if obj.Name == "GunDrop" or (obj:IsA("Tool") and obj.Name == "Gun") then
                    local handle = obj:IsA("BasePart") and obj or obj:FindFirstChild("Handle")
                    if handle and handle:IsA("BasePart") then return handle end
                end
            end
            return nil
        end

        local function IsInvulnerable(char)
            if not InvulnController then return false end
            local ok, res = pcall(function() return InvulnController.hasState(char) end)
            if ok and res ~= nil then return res and true or false end
            local ok2, res2 = pcall(function() return InvulnController.hasState(char.Parent) end)
            return ok2 and res2 and true or false
        end

        local function GetLocalPosition()
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            return root and root.Position or nil
        end

        local function GetCharOrigin()
            if not CharacterRayOrigin then return nil end
            local ok, origin = pcall(CharacterRayOrigin, LocalPlayer.Character)
            if ok and origin then return origin end
            return nil
        end

        local function safeActivate(tool)
            if not tool then return false end
            return pcall(function() tool:Activate() end)
        end

        local function safeTouch(partA, partB)
            if not partA or not partB then return end
            pcall(function() firetouchinterest(partA, partB, 0) end)
            pcall(function() firetouchinterest(partA, partB, 1) end)
        end

        -- ============================================================
        -- TOOL BINDING
        -- ============================================================
        local function bindTool(tool)
            CurrentTool = tool
            CurrentToolKind = nil
            if tool:FindFirstChild("GunScript") or tool.Name:find("Gun") then
                CurrentToolKind = "gun"
            elseif tool.Name == "Knife" then
                CurrentToolKind = "knife"
            end
        end

        local function scanCharacter(char)
            if not char then return end
            for _, child in ipairs(char:GetChildren()) do
                if child:IsA("Tool") then bindTool(child) end
            end
        end

        LocalPlayer.CharacterAdded:Connect(function(c)
            task.defer(function() scanCharacter(c) end)
        end)
        if LocalPlayer.Character then scanCharacter(LocalPlayer.Character) end

        -- ============================================================
        -- NOCLIP
        -- ============================================================
        local function SetNoclip(enabled)
            local char = LocalPlayer.Character
            if not char then return end
            if enabled then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        OriginalCollide[part] = true
                        part.CanCollide = false
                    end
                end
            else
                for part in pairs(OriginalCollide) do
                    if part and part.Parent then
                        pcall(function() part.CanCollide = true end)
                    end
                end
                OriginalCollide = {}
            end
            NoclipActive = enabled
        end

        -- ============================================================
        -- COIN FARM
        -- ============================================================
        local COIN_REJECT_PATTERNS = {
            "spawn", "marker", "point", "location", "respawn",
            "holder", "anchor", "origin", "trigger", "hitbox",
            "region", "area", "zone",
        }
        local function isRejectedAncestor(name)
            local lower = name:lower()
            for _, pat in ipairs(COIN_REJECT_PATTERNS) do
                if lower:find(pat, 1, true) then return true end
            end
            return false
        end

        local function isRealCoin(inst, keyword)
            if not inst or not inst.Parent then return false end
            if not inst:IsA("BasePart") then return false end
            if inst.Transparency >= 1 then return false end
            if inst.Size.Magnitude < 0.5 then return false end
            local anc = inst.Parent
            for _ = 1, 5 do
                if not anc or anc == Workspace then break end
                if isRejectedAncestor(anc.Name) then return false end
                anc = anc.Parent
            end
            local matches = inst.Name:lower():find(keyword, 1, true) ~= nil
            if not matches and inst.Parent then
                matches = inst.Parent.Name:lower():find(keyword, 1, true) ~= nil
            end
            return matches
        end

        local function GetCoinVisualFrames()
            local frames, seen = {}, {}
            local keyword = tostring(CoinKeyword or "coin"):lower()
            if keyword == "" then return frames end
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if isRealCoin(obj, keyword) then
                    local cf = obj.CFrame
                    local key = string.format("%.1f|%.1f|%.1f", cf.Position.X, cf.Position.Y, cf.Position.Z)
                    if not seen[key] then
                        seen[key] = true
                        table.insert(frames, cf)
                    end
                end
            end
            return frames
        end

        local function StopCoinTween()
            CoinTweenActive = false
            if CoinTween then
                local t = CoinTween; CoinTween = nil
                pcall(function() t:Cancel() end)
            end
            if CoinApplyConn then
                local c = CoinApplyConn; CoinApplyConn = nil
                pcall(function() c:Disconnect() end)
            end
            if CoinProxy then
                local p = CoinProxy; CoinProxy = nil
                pcall(function() p:Destroy() end)
            end
        end

        local function ResetCoinPath()
            StopCoinTween()
            CoinLegSeq = nil
            CoinLegIdx = 0
        end

        local function RestoreCoinMovement()
            ResetCoinPath()
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                if CoinOriginalWalk then hum.WalkSpeed = CoinOriginalWalk end
                if CoinOriginalJump then hum.JumpPower = CoinOriginalJump end
            end
            CoinOriginalWalk = nil
            CoinOriginalJump = nil
            CoinTargetIndex = 0
            CoinSwitchTime = 0
            CoinWasEmpty = false
        end

        local function RunCoinTween(root, targetCF)
            local startCF = root.CFrame
            local distance = (targetCF.Position - startCF.Position).Magnitude
            local duration = math.clamp(distance / math.max(CoinMoveSpeed, 1), 0.08, 2.2)

            StopCoinTween()

            CoinProxy = Instance.new("CFrameValue")
            CoinProxy.Value = startCF

            CoinApplyConn = RunService.Heartbeat:Connect(function()
                if not CoinProxy or not root.Parent then return end
                root.CFrame = CoinProxy.Value
            end)

            local thisTween = TweenService:Create(CoinProxy, TweenInfo.new(
                duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut
            ), { Value = targetCF })

            CoinTween = thisTween
            CoinTweenActive = true

            local finished = false
            thisTween.Completed:Connect(function()
                if finished then return end
                finished = true
                if not CoinFarmEnabled then StopCoinTween(); return end
                if CoinTween ~= thisTween then return end
                CoinTweenActive = false
                CoinTween = nil
                if CoinApplyConn then
                    local c = CoinApplyConn; CoinApplyConn = nil
                    pcall(function() c:Disconnect() end)
                end
                if CoinProxy then
                    local p = CoinProxy; CoinProxy = nil
                    pcall(function() p:Destroy() end)
                end
                CoinCollected = CoinCollected + 1
                if #CoinFrames > 0 then CoinTargetIndex = CoinTargetIndex + 1 end
                CoinSwitchTime = tick()
            end)

            thisTween:Play()
        end

        local function ForceResetCharacter(root)
            root.CFrame = FORCE_RESET_CF
            task.wait(0.2)
            local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum.Health = 0 end) end
        end

        RunService.Heartbeat:Connect(function()
            if not CoinFarmEnabled then return end
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            if not (root and hum) then return end
            if not CoinOriginalWalk then
                CoinOriginalWalk = hum.WalkSpeed
                CoinOriginalJump = hum.JumpPower
            end
            hum.WalkSpeed = 0
            hum.JumpPower = 0

            if CoinTweenActive then return end

            local now = tick()
            if now - CoinFramesRefresh > 0.35 then
                CoinFrames = GetCoinVisualFrames()
                CoinFramesRefresh = now
            end
            local frameCount = #CoinFrames
            if frameCount == 0 then
                if CoinCollected > 0 and not CoinWasEmpty then
                    ForceResetCharacter(root)
                    CoinCollected = 0
                    CoinTargetIndex = 1
                    CoinSwitchTime = tick()
                    CoinWasEmpty = true
                end
                return
            end
            CoinWasEmpty = false

            if CoinTargetIndex < 1 then CoinTargetIndex = 1 end
            if CoinTargetIndex > frameCount then
                ForceResetCharacter(root)
                CoinCollected = 0
                CoinTargetIndex = 1
                CoinSwitchTime = tick()
                return
            end

            if now - CoinSwitchTime < CoinTeleportDelay then return end

            local coinCF = CoinFrames[CoinTargetIndex]
            local targetCF = coinCF + Vector3.new(0, CoinHeightOffset, 0)
            RunCoinTween(root, targetCF)
        end)

        -- ============================================================
        -- COMBAT ENGINE
        -- ============================================================
        local function fireGunAt(worldAimPos)
            if not HAS_COMBAT then return false, "framework missing" end
            local tool = CurrentTool
            if not tool or CurrentToolKind ~= "gun" then return false, "no gun" end
            local now = tick()
            local cd = tool:GetAttribute("Cooldown") or 0.6
            if LastShotAct ~= 0 and (now - LastShotAct) < cd then return false, "cooldown" end
            local muzzle = tool:FindFirstChild("Muzzle", true)
            if not muzzle then return false, "no muzzle" end
            local origin = GetCharOrigin()
            if not origin then return false, "no origin" end
            local screenHit = nil
            pcall(function()
                screenHit = WeaponRaycast(Camera.CFrame.Position, worldAimPos, nil, SCREEN_GROUP)
            end)
            local endAim = (screenHit and screenHit.Position) or worldAimPos
            local weaponHit = nil
            pcall(function() weaponHit = WeaponRaycast(origin, endAim) end)
            if not weaponHit and screenHit then weaponHit = screenHit end
            local snd = tool:FindFirstChild("Fire")
            if snd then pcall(function() snd:Play() end) end
            if BulletRenderer and muzzle:IsA("BasePart") then
                pcall(BulletRenderer, muzzle.Position, (weaponHit and weaponHit.Position) or endAim,
                      tool:GetAttribute("BulletType"))
            end
            local ok = pcall(function()
                ShootGunRemote:FireServer(origin, endAim,
                    weaponHit and weaponHit.Instance or nil,
                    weaponHit and weaponHit.Position or nil)
            end)
            LastShotAct = now
            return ok
        end

        local function tryStabTarget(root)
            if not StabRemote or not root or not root.Parent then return false end
            local hum = root.Parent:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then return false end
            return pcall(function() StabRemote:FireServer(root) end)
        end

        local function throwKnifeAt(worldAimPos)
            if not (ThrowStartRmt and ThrowHitRmt) then return false end
            local tool = CurrentTool
            if not tool or CurrentToolKind ~= "knife" then return false end
            local origin = GetCharOrigin()
            if not origin then return false end
            local screenHit = nil
            pcall(function()
                screenHit = WeaponRaycast(Camera.CFrame.Position, worldAimPos, nil, SCREEN_GROUP)
            end)
            local endAim = (screenHit and screenHit.Position) or worldAimPos
            local weaponHit = nil
            pcall(function() weaponHit = WeaponRaycast(origin, endAim) end)
            if not weaponHit and screenHit then weaponHit = screenHit end
            local dir = (endAim - origin).Unit
            pcall(function() ThrowStartRmt:FireServer(origin, dir) end)
            pcall(function()
                ThrowHitRmt:FireServer(weaponHit and weaponHit.Instance or nil,
                    weaponHit and weaponHit.Position or nil)
            end)
            return true
        end

        local function getClosestTargetForAim()
            local myRole = GetPlayerRole(LocalPlayer)
            local closest, shortest = nil, math.huge
            local ml = UserInputService:GetMouseLocation()
            local mousePos = Vector2.new(ml.X, ml.Y)
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local targetRole = GetPlayerRole(p)
                    local shouldTarget = (myRole == "Sheriff") and (targetRole == "Murderer")
                                      or (myRole ~= "Sheriff") and (targetRole ~= "Innocent")
                    if shouldTarget and not IsInvulnerable(p.Character) then
                        local pos, onScreen = Camera:WorldToViewportPoint(p.Character.HumanoidRootPart.Position)
                        if onScreen then
                            local d = (Vector2.new(pos.X, pos.Y) - mousePos).Magnitude
                            if d < shortest then shortest, closest = d, p end
                        end
                    end
                end
            end
            return closest
        end

        RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if not (root and humanoid) then return end

            if SpeedBoostEnabled then
                if not OriginalWalk then OriginalWalk = humanoid.WalkSpeed end
                humanoid.WalkSpeed = WalkSpeedValue
            elseif OriginalWalk then
                humanoid.WalkSpeed = OriginalWalk
                OriginalWalk = nil
            end

            local wantNoclip = NoClipEnabled or TeleportKillAll or CoinFarmEnabled
            if wantNoclip ~= NoclipActive then SetNoclip(wantNoclip) end

            if AutoGrabGun then
                local gun = GetDroppedGun()
                if gun then root.CFrame = gun.CFrame end
            end

            if TeleportKillAll and GetPlayerRole(LocalPlayer) == "Murderer" then
                local knife = char:FindFirstChild("Knife")
                    or (LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild("Knife"))
                if knife then
                    if knife.Parent ~= char then knife.Parent = char end
                    for _, target in ipairs(Players:GetPlayers()) do
                        if target ~= LocalPlayer and target.Character then
                            local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
                            local tHum  = target.Character:FindFirstChildOfClass("Humanoid")
                            if tRoot and tHum and tHum.Health > 0 and not IsInvulnerable(target.Character) then
                                root.CFrame = tRoot.CFrame * CFrame.new(0, 0, 1.5)
                                safeActivate(knife)
                                safeTouch(knife:FindFirstChild("Handle"), tRoot)
                                task.wait(0.08)
                            end
                        end
                    end
                end
            end

            if KillAuraEnabled and not TeleportKillAll and GetPlayerRole(LocalPlayer) == "Murderer" then
                local now = tick()
                if now - LastKnifeAct >= KNIFE_COOLDOWN then
                    local knife = char:FindFirstChild("Knife")
                        or (LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild("Knife"))
                    if knife then
                        if knife.Parent ~= char then knife.Parent = char end
                        local knifeHandle = knife:FindFirstChild("Handle")
                        local touched = false
                        for _, target in ipairs(Players:GetPlayers()) do
                            if target ~= LocalPlayer and target.Character then
                                local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
                                if tRoot and (root.Position - tRoot.Position).Magnitude <= KillAuraRange
                                   and not IsInvulnerable(target.Character) then
                                    safeActivate(knife)
                                    safeTouch(knifeHandle, tRoot)
                                    touched = true
                                end
                            end
                        end
                        if touched then LastKnifeAct = now end
                    end
                end
            end

            if AutoShootMurderer and GetPlayerRole(LocalPlayer) == "Sheriff" then
                local murderer = GetMurderer()
                if murderer and murderer.Character then
                    local mRoot = murderer.Character:FindFirstChild("HumanoidRootPart")
                    local mHum  = murderer.Character:FindFirstChildOfClass("Humanoid")
                    if mRoot and mHum and mHum.Health > 0 then
                        fireGunAt(mRoot.Position)
                    end
                end
            end
        end)

        RunService.RenderStepped:Connect(function()
            if not AimAssistEnabled then return end
            if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
            local target = getClosestTargetForAim()
            if target and target.Character then
                local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
                if tRoot then
                    local current = Camera.CFrame
                    local desired = CFrame.new(current.Position, tRoot.Position)
                    Camera.CFrame = current:Lerp(desired, math.clamp(AimSmoothness, 0, 1))
                end
            end
        end)

        -- ============================================================
        -- ESP
        -- ============================================================
        local Highlights = {}
        local ESPTags = {}

        RunService.RenderStepped:Connect(function()
            local wantESP = PlayerESP or RoleESP
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    local char = player.Character
                    local existing = Highlights[player]
                    if wantESP and char and char:FindFirstChild("HumanoidRootPart") then
                        local color = GetRoleColor(GetPlayerRole(player))
                        if not existing or existing.Parent ~= char then
                            if existing then pcall(function() existing:Destroy() end) end
                            local hl = Instance.new("Highlight")
                            hl.Name = "XenonESP"
                            hl.FillTransparency = 0.6
                            hl.OutlineTransparency = 0.1
                            hl.Parent = char
                            Highlights[player] = hl
                            existing = hl
                        end
                        existing.FillColor    = color
                        existing.OutlineColor = color
                    elseif existing then
                        if existing.Parent then pcall(function() existing:Destroy() end) end
                        Highlights[player] = nil
                    end
                end
            end

            local gun = GetDroppedGun()
            if gun and GunESP then
                local tag = ESPTags["DroppedGun"]
                if not tag or tag.Parent ~= gun then
                    if tag then pcall(function() tag:Destroy() end) end
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "XenonGunESP"
                    bb.Size = UDim2.fromOffset(120, 30)
                    bb.StudsOffset = Vector3.new(0, 3, 0)
                    bb.AlwaysOnTop = true
                    local txt = Instance.new("TextLabel")
                    txt.Size = UDim2.fromScale(1, 1)
                    txt.BackgroundTransparency = 1
                    txt.TextColor3 = Color3.fromRGB(255, 40, 45)
                    txt.Font = Enum.Font.GothamBold
                    txt.TextSize = 12
                    txt.Text = "DROPPED GUN"
                    txt.Parent = bb
                    bb.Parent = gun
                    ESPTags["DroppedGun"] = bb
                end
            elseif ESPTags["DroppedGun"] then
                pcall(function() ESPTags["DroppedGun"]:Destroy() end)
                ESPTags["DroppedGun"] = nil
            end
        end)

        -- ============================================================
        -- SPIN BOT (movement-safe, rotates the waist joint not the root)
        -- ============================================================
        local function startSpinBot()
            if spinConn then return end
            spinAccum = 0
            spinConn = RunService.RenderStepped:Connect(function(dt)
                if not SpinBotEnabled then return end
                local char = LocalPlayer.Character
                if not char then return end
                local root = char:FindFirstChild("HumanoidRootPart")
                local waist = root and root:FindFirstChild("RootJoint")
                if not waist or not waist:IsA("Motor6D") then return end
                spinAccum = (spinAccum + math.rad(SpinSpeed) * dt) % (math.pi * 2)
                waist.C0 = CFrame.new(0, 0, 0) * CFrame.Angles(0, spinAccum, 0)
            end)
        end

        local function stopSpinBot()
            if spinConn then pcall(function() spinConn:Disconnect() end); spinConn = nil end
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local waist = root and root:FindFirstChild("RootJoint")
            if waist and waist:IsA("Motor6D") then
                waist.C0 = CFrame.new(0, 0, 0)
            end
        end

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
        -- UI BUILD
        -- ============================================================
        setLoadingStatus("Building interface...", 0.9)

        -- MURDERER
        Tabs.Murderer:CreateToggle("KillAura", {
            Title = "Knife Kill Aura",
            Description = "swings at any player in range while you're the murderer",
            Default = false,
            Callback = function(v) KillAuraEnabled = v end,
        })
        Tabs.Murderer:CreateSlider("KillAuraRange", {
            Title = "Kill Aura Range",
            Default = KillAuraRange,
            Min = 5, Max = 30, Rounding = 1,
            Callback = function(v) KillAuraRange = v end,
        })
        Tabs.Murderer:CreateToggle("TeleportKillAll", {
            Title = "Teleport Kill All",
            Default = false,
            Callback = function(v) TeleportKillAll = v end,
        })

        -- SHERIFF
        Tabs.Sheriff:CreateToggle("AutoShoot", {
            Title = "Auto Shoot Murderer",
            Default = false,
            Callback = function(v) AutoShootMurderer = v end,
        })
        Tabs.Sheriff:CreateToggle("AimAssist", {
            Title = "Gun Aim Assist (Hold RMB)",
            Default = false,
            Callback = function(v) AimAssistEnabled = v end,
        })
        Tabs.Sheriff:CreateSlider("AimSmooth", {
            Title = "Aim Smoothness %",
            Default = AimSmoothness * 100,
            Min = 1, Max = 100, Rounding = 0,
            Callback = function(v) AimSmoothness = v / 100 end,
        })
        Tabs.Sheriff:CreateToggle("AutoGrab", {
            Title = "Auto Grab Dropped Gun",
            Default = false,
            Callback = function(v) AutoGrabGun = v end,
        })

        -- COIN FARM
        Tabs.CoinFarm:CreateToggle("CoinEnable", {
            Title = "Enable Coin Farm",
            Description = "auto-collects all coins on the map",
            Default = false,
            Callback = function(v)
                CoinFarmEnabled = v
                if v then
                    CoinCollected = 0
                else
                    RestoreCoinMovement()
                end
            end,
        })
        Tabs.CoinFarm:CreateSlider("CoinTPDelay", {
            Title = "TP Delay",
            Description = "seconds between coins, x0.1",
            Default = CoinTeleportDelay * 10,
            Min = 2, Max = 30, Rounding = 0,
            Callback = function(v) CoinTeleportDelay = v / 10 end,
        })
        Tabs.CoinFarm:CreateSlider("CoinSpeed", {
            Title = "Tween Speed",
            Description = "studs / second",
            Default = CoinMoveSpeed,
            Min = 5, Max = 100, Rounding = 0,
            Callback = function(v) CoinMoveSpeed = v end,
        })
        Tabs.CoinFarm:CreateSlider("CoinDive", {
            Title = "Dive Depth",
            Description = "studs below the coin's path",
            Default = CoinDiveDepth,
            Min = 6, Max = 40, Rounding = 0,
            Callback = function(v) CoinDiveDepth = v end,
        })
        local coinStatusParagraph = Tabs.CoinFarm:CreateParagraph("CoinStatus", {
            Title = "Status",
            Content = "idle",
        })
        task.spawn(function()
            while true do
                task.wait(0.5)
                pcall(function()
                    if coinStatusParagraph then
                        if CoinFarmEnabled then
                            coinStatusParagraph:SetValue(string.format(
                                "farming  •  tracked %d  •  collected %d  •  target %d",
                                #CoinFrames, CoinCollected, CoinTargetIndex))
                        else
                            coinStatusParagraph:SetValue("idle")
                        end
                    end
                end)
            end
        end)

        -- ESP
        Tabs.ESP:CreateToggle("PlayerESP", {
            Title = "Player ESP",
            Description = "colored by role",
            Default = false,
            Callback = function(v) PlayerESP = v end,
        })
        Tabs.ESP:CreateToggle("RoleESP", {
            Title = "Role ESP",
            Default = false,
            Callback = function(v) RoleESP = v end,
        })
        Tabs.ESP:CreateToggle("GunESP", {
            Title = "Dropped Gun ESP",
            Default = false,
            Callback = function(v) GunESP = v end,
        })

        -- MOVEMENT
        Tabs.Movement:CreateToggle("SpeedBoost", {
            Title = "Speed Boost",
            Default = false,
            Callback = function(v) SpeedBoostEnabled = v end,
        })
        Tabs.Movement:CreateSlider("WalkSpeed", {
            Title = "Walk Speed",
            Default = WalkSpeedValue,
            Min = 16, Max = 60, Rounding = 0,
            Callback = function(v) WalkSpeedValue = v end,
        })
        Tabs.Movement:CreateToggle("NoClip", {
            Title = "Noclip",
            Default = false,
            Callback = function(v) NoClipEnabled = v end,
        })
        Tabs.Movement:CreateToggle("SpinEnable", {
            Title = "Spin Bot",
            Description = "movement-safe — you can walk while spinning",
            Default = false,
            Callback = function(v)
                SpinBotEnabled = v
                if v then startSpinBot() else stopSpinBot() end
            end,
        })
        Tabs.Movement:CreateSlider("SpinSpeed", {
            Title = "Spin Speed",
            Description = "degrees / second, max 7200",
            Default = SpinSpeed,
            Min = 30, Max = 7200, Rounding = 0,
            Callback = function(v) SpinSpeed = v end,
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
        Tabs.Settings:CreateParagraph("Frameworks", {
            Title = "Framework status",
            Content = string.format("Combat: %s\nKnife: %s",
                HAS_COMBAT and "linked" or "missing",
                HAS_KNIFE and "linked" or "missing"),
        })

        SaveManager:SetLibrary(Library)
        InterfaceManager:SetLibrary(Library)
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({})
        SaveManager:SetFolder("XenonMM2/configs")
        InterfaceManager:BuildInterfaceSection(Tabs.Settings)
        SaveManager:BuildConfigSection(Tabs.Settings)

        Window:SelectTab(1)

        setLoadingStatus("Ready", 1)
        FinishLoading()

        Library:Notify{
            Title = "Xenon MM2",
            Content = "Loaded. RightShift toggles menu.",
            Duration = 6,
        }

        -- Defer config load so it doesn't block startup/UI readiness
        task.spawn(function()
            task.wait(0.25)
            pcall(function() SaveManager:LoadAutoloadConfig() end)
        end)
    end)

    if not okInit then
        local errText = tostring(initErr)
        warn("[Xenon] Load failed:", errText)
        if LoadingStatus and LoadingStatus.Parent then
            LoadingStatus.Text = "Load failed (check console)"
            LoadingStatus.TextColor3 = Color3.fromRGB(255, 90, 90)
        end
        if LoadingFill and LoadingFill.Parent then
            LoadingFill.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
            pcall(function()
                LoadingFill.Size = UDim2.fromScale(1, 1)
            end)
        end
    end
end)
