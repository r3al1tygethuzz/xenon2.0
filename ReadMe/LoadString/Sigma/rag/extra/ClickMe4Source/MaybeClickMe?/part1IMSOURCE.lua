-- XENON v16.0 | Part A: core (services, config, state, failsafe, classifiers, movement)
-- Hard Time only (place 13388465281)
-- Hierarchical farm (Registers > ATMs > Cash > Dumpsters). Bank/casino/jewelry/gunpowder
-- removed. Vault money bags blacklisted. UI lives in Part C.

if game.PlaceId ~= 13388465281 then
    warn(string.format("[XENON] wrong place (%d) — Hard Time is 13388465281", game.PlaceId))
    return
end

if _G.__XenonRunning then
    warn("[XENON] already running — skipping duplicate load")
    return
end
_G.__XenonRunning = true

print("[XENON] part A: boot")

-- ============================================================
-- SERVICES
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local VirtualUser       = game:GetService("VirtualUser")
local UserInputService  = game:GetService("UserInputService")
local CoreGui           = game:GetService("CoreGui")
local HttpService       = game:GetService("HttpService")
local Lighting          = game:GetService("Lighting")
local SoundService      = game:GetService("SoundService")
local TeleportService   = game:GetService("TeleportService")
local GuiService        = game:GetService("GuiService")
local Stats             = game:GetService("Stats")

local localPlayer = Players.LocalPlayer
if not localPlayer then
    repeat task.wait(0.1) until Players.LocalPlayer
    localPlayer = Players.LocalPlayer
end

local FONT = Enum.Font.SourceSans
local FONT_BOLD = Enum.Font.SourceSansBold

-- ============================================================
-- STATE
-- ============================================================
local state = {
    farms = {
        SuperFarm = false,
        BoxesFarm = false,
    },
    superTargets = {
        Registers = true,
        ATMs      = true,
        Cash      = true,
        Dumpsters = true,
    },
    farmOrder = { "Registers", "ATMs", "Cash", "Dumpsters" },
    protection = {
        AntiAFK        = false,
        FPSBoost       = false,
        DamageFailsafe = true,
        LowGFX         = false,
        AntiAdmin      = true,
    },
    esp = {
        PlayerESP  = false,
        Registers  = false,
        Cash       = false,
        Dumpsters  = false,
        ATMs       = false,
    },
    movement = { mode = "TP" }, -- "TP" or "Tween"
    running = true,
    currentTab = "Farms",
}

local tunables = {
    tpStandOffset    = 5,
    tpInterval       = 0.45,
    registerDwell    = 0.35,
    atmDwell         = 1.6,
    cashDwell        = 0.12,
    tweenSpeed       = 14,
    tweenPauseEvery  = 12,
    tweenPauseDur    = 0.4,
    maxTPsPerMinute  = 90,
}

-- ============================================================
-- CONSTANTS
-- ============================================================
local ATM_PICKUP_RADIUS       = 6
local ATM_CASH_SPAWN_WAIT     = 0.9
local ATM_HOLD_DEFAULT        = 0.6
local ATM_HOLD_SLACK          = 0.15
local REGISTER_CASH_RADIUS    = 15
local FARM_PROMPT_RADIUS      = 10
local HARD_RESET_MIN_GAP      = 3

local TP_COOLDOWN_AFTER       = 12
local TP_BREATH_DURATION      = 2.75
local MAX_TPS_PER_MINUTE      = tunables.maxTPsPerMinute
local TP_RATE_WINDOW          = 60

local TP_ACTIONS_BEFORE_RESET    = 6
local TWEEN_ACTIONS_BEFORE_RESET = 30
local EARLY_RESET_PERCENT        = 0.55
local FAILSAFE_COMBAT_COOLDOWN   = 150
local RESET_WALLCLOCK_INTERVAL   = 300
local SUPFERFARM_WATCHDOG_INTERVAL = 5
local SCAN_LIVE_INTERVAL         = 1.0
local MEMORY_TTL                 = 45
local MEMORY_CAP                 = 400

local BOX_PICKUP_POS     = Vector3.new(-1286.81, 1.95, -512.01)
local BOX_DROPOFF_POS    = Vector3.new(-1334.87, 1.91, -484.50)
local BOX_PROMPT_RADIUS  = 8
local BOX_PICKUP_DWELL   = 1.2
local BOX_DROPOFF_DWELL  = 1.2
local BOX_LOOP_DELAY     = 0.15
local BOX_REWARD_COOLDOWN= 0.4

local UNDER_Y            = -6.14
local TWEEN_MIN_GAP      = 0.18
local TWEEN_LEG_TIMEOUT  = 6
local IDLE_POS           = Vector3.new(-912.79, 1.90, -1136.18)
local IDLE_THRESHOLD     = 30

-- Pawn shop for dumpster sell routine
local PAWN_SHOP  = Vector3.new(-1305.85, 2.39, -845.55)
local SELL_BTN   = Vector2.new(559, 274)
local CLOSE_BTN  = Vector2.new(946, 198)

-- ============================================================
-- SESSION STATS
-- ============================================================
local CASH_PER_REGISTER = 45
local CASH_PER_ATM      = 120
local CASH_PER_FLOOR    = 15
local CASH_PER_DUMPSTER = 25

local sessionStats = {
    startTime = 0,
    endTime = 0,
    isRunning = false,
    pickups = { Registers = 0, ATMs = 0, Cash = 0, Dumpsters = 0 },
    resets = 0,
    estimatedCash = 0,
}

function sessionStats.start()
    if sessionStats.isRunning then return end
    sessionStats.isRunning = true
    if sessionStats.startTime == 0 then sessionStats.startTime = tick() end
end

function sessionStats.stop()
    sessionStats.isRunning = false
    sessionStats.endTime = tick()
end

function sessionStats.elapsed()
    if sessionStats.startTime == 0 then return 0 end
    local endT = sessionStats.isRunning and tick() or (sessionStats.endTime > 0 and sessionStats.endTime or tick())
    return endT - sessionStats.startTime
end

function sessionStats.recordPickup(kind)
    if sessionStats.pickups[kind] then
        sessionStats.pickups[kind] = sessionStats.pickups[kind] + 1
    end
    if kind == "Registers" then
        sessionStats.estimatedCash = sessionStats.estimatedCash + CASH_PER_REGISTER
    elseif kind == "ATMs" then
        sessionStats.estimatedCash = sessionStats.estimatedCash + CASH_PER_ATM
    elseif kind == "Cash" then
        sessionStats.estimatedCash = sessionStats.estimatedCash + CASH_PER_FLOOR
    elseif kind == "Dumpsters" then
        sessionStats.estimatedCash = sessionStats.estimatedCash + CASH_PER_DUMPSTER
    end
end

function sessionStats.recordReset()
    sessionStats.resets = sessionStats.resets + 1
end

function sessionStats.totalPickups()
    local n = 0
    for _, v in pairs(sessionStats.pickups) do n = n + v end
    return n
end

function sessionStats.perHour()
    local el = sessionStats.elapsed()
    if el <= 0 then return 0 end
    return (sessionStats.estimatedCash / el) * 3600
end

function sessionStats.formatTime(sec)
    sec = math.floor(sec)
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then return string.format("%dh %dm %ds", h, m, s) end
    if m > 0 then return string.format("%dm %ds", m, s) end
    return string.format("%ds", s)
end

-- ============================================================
-- CONFIG PERSISTENCE
-- ============================================================
local XenonConfig = {
    FILE = "Xenon_config.json",
    VERSION = 2,
    dirty = false,
    lastChange = 0,
    loaded = false,
    ioWorking = nil,
}

function XenonConfig.testIO()
    if XenonConfig.ioWorking ~= nil then return XenonConfig.ioWorking end
    if type(writefile) ~= "function" or type(readfile) ~= "function" then
        XenonConfig.ioWorking = false
        return false
    end
    local probe = "xenon_io_probe.txt"
    local wok = pcall(writefile, probe, "ok")
    if not wok then
        XenonConfig.ioWorking = false
        return false
    end
    local rok, rres = pcall(readfile, probe)
    if type(delfile) == "function" then pcall(delfile, probe) end
    if not rok or type(rres) ~= "string" then
        XenonConfig.ioWorking = false
        return false
    end
    XenonConfig.ioWorking = true
    return true
end

function XenonConfig.exists(name)
    if type(isfile) ~= "function" then
        if XenonConfig.ioWorking ~= true then return false end
        local ok, res = pcall(readfile, name)
        return ok and type(res) == "string" and #res > 0
    end
    local ok, res = pcall(isfile, name)
    if not ok then return false end
    return res == true
end

function XenonConfig.gather()
    return {
        version = XenonConfig.VERSION,
        savedAt = tick(),
        farms = {
            SuperFarm = state.farms.SuperFarm,
        },
        superTargets = {
            Registers = state.superTargets.Registers,
            ATMs      = state.superTargets.ATMs,
            Cash      = state.superTargets.Cash,
            Dumpsters = state.superTargets.Dumpsters,
        },
        protection = {
            AntiAdmin      = state.protection.AntiAdmin,
            DamageFailsafe = state.protection.DamageFailsafe,
            AntiAFK        = state.protection.AntiAFK,
            FPSBoost       = state.protection.FPSBoost,
            LowGFX         = state.protection.LowGFX,
        },
        movement = { mode = state.movement.mode },
        tunables = {
            tweenSpeed      = tunables.tweenSpeed,
            maxTPsPerMinute = tunables.maxTPsPerMinute,
        },
        thresholds = {
            TP_ACTIONS_BEFORE_RESET    = TP_ACTIONS_BEFORE_RESET,
            TWEEN_ACTIONS_BEFORE_RESET = TWEEN_ACTIONS_BEFORE_RESET,
            EARLY_RESET_PERCENT        = EARLY_RESET_PERCENT,
            HARD_RESET_MIN_GAP         = HARD_RESET_MIN_GAP,
        },
    }
end

function XenonConfig.apply(cfg)
    if type(cfg) ~= "table" then return end
    if type(cfg.farms) == "table" and type(cfg.farms.SuperFarm) == "boolean" then
        state.farms.SuperFarm = cfg.farms.SuperFarm
    end
    if type(cfg.superTargets) == "table" then
        for k, v in pairs(cfg.superTargets) do
            if state.superTargets[k] ~= nil and type(v) == "boolean" then
                state.superTargets[k] = v
            end
        end
    end
    if type(cfg.protection) == "table" then
        for k, v in pairs(cfg.protection) do
            if state.protection[k] ~= nil and type(v) == "boolean" then
                state.protection[k] = v
            end
        end
    end
    if type(cfg.movement) == "table" and type(cfg.movement.mode) == "string" then
        state.movement.mode = cfg.movement.mode
    end
    if type(cfg.tunables) == "table" then
        local t = cfg.tunables
        if type(t.tweenSpeed) == "number" then tunables.tweenSpeed = t.tweenSpeed end
        if type(t.maxTPsPerMinute) == "number" then tunables.maxTPsPerMinute = t.maxTPsPerMinute end
    end
    if type(cfg.thresholds) == "table" then
        local t = cfg.thresholds
        if type(t.TP_ACTIONS_BEFORE_RESET) == "number" then
            TP_ACTIONS_BEFORE_RESET = t.TP_ACTIONS_BEFORE_RESET
        end
        if type(t.TWEEN_ACTIONS_BEFORE_RESET) == "number" then
            TWEEN_ACTIONS_BEFORE_RESET = t.TWEEN_ACTIONS_BEFORE_RESET
        end
        if type(t.EARLY_RESET_PERCENT) == "number" then
            EARLY_RESET_PERCENT = math.clamp(t.EARLY_RESET_PERCENT, 0.1, 1.0)
        end
        if type(t.HARD_RESET_MIN_GAP) == "number" then
            HARD_RESET_MIN_GAP = math.max(1, t.HARD_RESET_MIN_GAP)
        end
    end
end

function XenonConfig.decode(raw)
    if type(raw) ~= "string" or #raw == 0 then return nil end
    local okj, res = pcall(function() return HttpService:JSONDecode(raw) end)
    if okj and type(res) == "table" then return res end
    local okL, fn = pcall(function() return loadstring("return " .. raw) end)
    if okL and type(fn) == "function" then
        local okR, r2 = pcall(fn)
        if okR and type(r2) == "table" then return r2 end
    end
    return nil
end

function XenonConfig.load()
    if not XenonConfig.testIO() then
        XenonConfig.loaded = true
        return
    end
    if not XenonConfig.exists(XenonConfig.FILE) then
        XenonConfig.loaded = true
        return
    end
    local ok, raw = pcall(readfile, XenonConfig.FILE)
    if not ok or type(raw) ~= "string" or #raw == 0 then
        XenonConfig.loaded = true
        return
    end
    local decoded = XenonConfig.decode(raw)
    if type(decoded) ~= "table" then
        XenonConfig.loaded = true
        return
    end
    XenonConfig.apply(decoded)
    XenonConfig.loaded = true
    print("[XENON] config: loaded")
end

function XenonConfig.flush()
    if XenonConfig.ioWorking ~= true then return end
    if not XenonConfig.dirty then return end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(XenonConfig.gather()) end)
    if not ok or type(encoded) ~= "string" then
        XenonConfig.dirty = false
        return
    end
    local wok = pcall(writefile, XenonConfig.FILE, encoded)
    if not wok then
        XenonConfig.ioWorking = false
    end
    XenonConfig.dirty = false
end

function XenonConfig.markDirty()
    XenonConfig.dirty = true
    XenonConfig.lastChange = tick()
end

XenonConfig.load()

task.spawn(function()
    while state.running do
        task.wait(0.1)
        if XenonConfig.dirty and (tick() - XenonConfig.lastChange) >= 0.5 then
            XenonConfig.flush()
        end
    end
end)

pcall(function()
    game:BindToClose(function()
        XenonConfig.flush()
        task.wait(0.25)
    end)
end)

-- ============================================================
-- FLAGS
-- ============================================================
local failsafeActive       = false
local lastDamageAt         = 0
local isResetting          = false
local hardResetInFlight    = false
local lastHardResetAt      = 0
local lastResetWallclock   = tick()
local lastHealth           = nil
local healthConn           = nil
local antiAFKConnection    = nil
local fpsBoostPrev         = nil
local lowGfxPrev           = nil
local lowGfxConns          = {}
local lowGfxEnabled        = false
local stripQueue           = {}
local stripProcessing      = false
local lastTweenTime        = 0
local playerESPEnabled     = false
local trackedPlayers       = {}
local superFarmLastTick    = 0
local superFarmRunning     = false
local tpActionsSinceReset  = 0
local tweenActionsSinceReset = 0
local tweenInFlight        = false
local isRagdolled          = false
local tweenLegCounter      = 0
local tpTimestamps         = {}
local dumpsterSelling      = false
local boxesFarmGeneration  = 0

local teleportSystem = {
    generation       = 0,
    lastTPTime       = 0,
    consecutiveFast  = 0,
    successfulTPs    = 0,
    farms = {
        Dumpster = { memory = {} },
        Cash     = { memory = {} },
        Register = { memory = {} },
        ATM      = { memory = {} },
    },
}

local selectedFarmKey = nil
local startFarmModule
local forceResetCharacter
local triggerReset

-- ============================================================
-- HRP CACHE
-- ============================================================
local _cachedHRP, _cachedHum = nil, nil

RunService.Heartbeat:Connect(function()
    local ch = localPlayer.Character
    if ch then
        local h = ch:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then
            _cachedHRP = ch:FindFirstChild("HumanoidRootPart")
            _cachedHum = h
            return
        end
    end
    _cachedHRP = nil
    _cachedHum = nil
end)

local function getHRP() return _cachedHRP end
local function getHumanoid() return _cachedHum end

-- tween-mode under-floor enforcement
RunService.Heartbeat:Connect(function()
    if state.movement.mode ~= "Tween" then return end
    if isRagdolled or tweenInFlight then return end
    if not state.farms.SuperFarm and not state.farms.BoxesFarm then return end
    local hrp = _cachedHRP
    if not hrp then return end
    if hrp.Position.Y > UNDER_Y + 0.5 then
        hrp.CFrame = CFrame.new(hrp.Position.X, UNDER_Y, hrp.Position.Z)
        hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
    end
end)

local function detectRagdoll()
    local char = localPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local ok, st = pcall(function() return hum:GetState() end)
    if ok and st == Enum.HumanoidStateType.Ragdoll then return true end
    if char:FindFirstChild("Ragdoll") or char:FindFirstChild("RagdollTrigger") then return true end
    if char:GetAttribute("Ragdolled") == true then return true end
    return false
end

-- ============================================================
-- MEMORY (visited-part tracking)
-- ============================================================
local function markMemory(key, obj)
    local mem = teleportSystem.farms[key] and teleportSystem.farms[key].memory
    if not mem then return end
    mem[obj] = tick()
    local count = 0
    for _ in pairs(mem) do count = count + 1 end
    if count > MEMORY_CAP then
        local oldest, oldestT = nil, math.huge
        for k, t in pairs(mem) do
            if t < oldestT then oldest, oldestT = k, t end
        end
        if oldest then mem[oldest] = nil end
    end
end

local function memoryFresh(key, obj)
    local mem = teleportSystem.farms[key] and teleportSystem.farms[key].memory
    if not mem then return false end
    local t = mem[obj]
    if not t then return false end
    if tick() - t > MEMORY_TTL then mem[obj] = nil; return false end
    return true
end

local function sweepMemory()
    local now = tick()
    for _, farm in pairs(teleportSystem.farms) do
        for k, t in pairs(farm.memory) do
            if now - t > MEMORY_TTL then farm.memory[k] = nil end
        end
    end
end

-- ============================================================
-- INTRO SKIP
-- ============================================================
local INTRO_SOUND_NAMES = {
    "Theme", "ThemeSong", "Music", "IntroMusic", "IntroTheme", "Intro",
    "BackgroundMusic", "BGM", "Soundtrack", "MainTheme", "MenuMusic",
}

local function muteIntroSounds()
    local function tryMute(s)
        if not s:IsA("Sound") or not s.IsPlaying then return end
        local n = string.lower(s.Name)
        local id = string.lower(s.SoundId)
        for _, k in ipairs(INTRO_SOUND_NAMES) do
            if n:find(string.lower(k)) then s.Volume = 0; s:Stop(); return end
        end
        if id:find("music") or id:find("theme") or id:find("song") then
            s.Volume = 0
            s:Stop()
        end
    end
    for _, c in ipairs({
        SoundService,
        localPlayer:FindFirstChild("PlayerGui"),
        localPlayer:FindFirstChild("PlayerScripts"),
        ReplicatedStorage,
    }) do
        if c then
            pcall(function()
                for _, s in ipairs(c:GetDescendants()) do tryMute(s) end
            end)
        end
    end
end

local IntroWeaponEvent = nil
task.spawn(function()
    pcall(function()
        local ev = ReplicatedStorage:WaitForChild("Events", 20)
        if ev then IntroWeaponEvent = ev:WaitForChild("WeaponEvent", 20) end
    end)
end)

local function skipIntro()
    if IntroWeaponEvent then
        pcall(function() firesignal(IntroWeaponEvent.OnClientEvent, "IntroEnd") end)
        pcall(function() IntroWeaponEvent:FireServer("RequestToEndIntro") end)
    end
    muteIntroSounds()
end

task.spawn(function()
    for _ = 1, 12 do skipIntro(); task.wait(0.35) end
end)

task.spawn(function()
    task.wait(4)
    for _ = 1, 4 do skipIntro(); task.wait(1.5) end
end)

pcall(function()
    localPlayer.CharacterAdded:Connect(function()
        task.wait(0.35)
        skipIntro()
    end)
end)

-- ============================================================
-- AS: action/state helpers
-- ============================================================
local AS = {}

function AS.getHRP()
    local ch = localPlayer.Character
    if not ch then return nil end
    local h = ch:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then return ch:FindFirstChild("HumanoidRootPart") end
    return nil
end

function AS.getHumanoid()
    local ch = localPlayer.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

function AS.zeroVelocity()
    local hrp = AS.getHRP()
    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end
end

local function throttleTPRate()
    local now = tick()
    local cutoff = now - TP_RATE_WINDOW
    local i = 1
    while i <= #tpTimestamps and tpTimestamps[i] < cutoff do
        table.remove(tpTimestamps, i)
    end
    if #tpTimestamps >= tunables.maxTPsPerMinute then
        local oldest = tpTimestamps[1]
        local waitFor = (oldest + TP_RATE_WINDOW) - now
        if waitFor > 0 then
            task.wait(waitFor + 0.05)
        end
        now = tick()
        cutoff = now - TP_RATE_WINDOW
        i = 1
        while i <= #tpTimestamps and tpTimestamps[i] < cutoff do
            table.remove(tpTimestamps, i)
        end
    end
    table.insert(tpTimestamps, tick())
end

function AS.tpTo(pos, lookAt, countAsFarm)
    local hrp = AS.getHRP()
    if not hrp then return false end
    if countAsFarm then throttleTPRate() end
    local hum = AS.getHumanoid()
    if hum then
        hum.PlatformStand = true
        hum.WalkSpeed = 0
        hum.JumpPower = 0
    end
    hrp.CFrame = CFrame.new(pos)
    if lookAt then
        local look = lookAt - pos
        if look.Magnitude > 0.01 then
            hrp.CFrame = CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z))
        end
    end
    hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    task.wait(0.05)
    if hum then
        hum.PlatformStand = false
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
    if countAsFarm then
        local now = tick()
        local el = now - teleportSystem.lastTPTime
        teleportSystem.lastTPTime = now
        if el < tunables.tpInterval + 0.15 then
            teleportSystem.consecutiveFast = teleportSystem.consecutiveFast + 1
        else
            teleportSystem.consecutiveFast = math.max(0, teleportSystem.consecutiveFast - 1)
        end
        if teleportSystem.consecutiveFast >= TP_COOLDOWN_AFTER then
            teleportSystem.consecutiveFast = 0
            task.wait(TP_BREATH_DURATION)
        end
    end
    return true
end

function AS.firePromptFast(pr)
    if not pr or not pr.Enabled then return false end
    if fireproximityprompt then
        pcall(function() fireproximityprompt(pr) end)
        return true
    end
    pcall(function()
        pr:InputHoldBegin()
        task.wait(0.05)
        pr:InputHoldEnd()
    end)
    return true
end

function AS.firePromptHoldExact(pr)
    if not pr or not pr.Parent or not pr.Enabled then return false end
    local dur = pr.HoldDuration or 0
    if dur <= 0 then dur = ATM_HOLD_DEFAULT end
    dur = dur + ATM_HOLD_SLACK
    local began = pcall(function() pr:InputHoldBegin() end)
    if not began then return false end
    task.wait(dur)
    if pr and pr.Parent then pcall(function() pr:InputHoldEnd() end) end
    return true
end

function AS.dwellNear(pos, seconds, radius)
    radius = radius or FARM_PROMPT_RADIUS
    local t0 = tick()
    while tick() - t0 < seconds do
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") and d.Enabled then
                local root = d.Parent
                local p = root and (root:IsA("BasePart") and root or root:FindFirstAncestorWhichIsA("BasePart"))
                if p and (p.Position - pos).Magnitude <= radius then
                    AS.firePromptFast(d)
                    task.wait(0.14)
                end
            end
        end
        task.wait(0.05)
    end
end

function AS.firePromptAt(pos, tries, radius)
    tries = tries or 2
    radius = radius or FARM_PROMPT_RADIUS
    local best, bd = nil, radius
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled then
            local root = d.Parent
            local p = root and (root:IsA("BasePart") and root or root:FindFirstAncestorWhichIsA("BasePart"))
            if p then
                local dist = (p.Position - pos).Magnitude
                if dist < bd then bd = dist; best = d end
            end
        end
    end
    if not best then return false end
    for _ = 1, tries do AS.firePromptFast(best); task.wait(0.14) end
    return true
end

local function goToIdle()
    local hrp = AS.getHRP()
    if not hrp then return end
    if (hrp.Position - IDLE_POS).Magnitude <= IDLE_THRESHOLD then return end
    AS.tpTo(IDLE_POS + Vector3.new(0, tunables.tpStandOffset, 0))
end

local function forceIdle()
    AS.tpTo(IDLE_POS + Vector3.new(0, tunables.tpStandOffset, 0))
end

local function forceIdleUnder()
    local hrp = AS.getHRP()
    if not hrp then return end
    hrp.CFrame = CFrame.new(IDLE_POS.X, UNDER_Y, IDLE_POS.Z)
    AS.zeroVelocity()
end

task.spawn(function()
    task.wait(5.5)
    goToIdle()
end)

-- ============================================================
-- PROMPT INDEX
-- ============================================================
local promptIndex = {}
local promptIndexSet = {}

local function indexPrompt(pp)
    if not pp:IsA("ProximityPrompt") then return end
    if promptIndexSet[pp] then return end
    promptIndexSet[pp] = true
    table.insert(promptIndex, pp)
end

local function unindexPrompt(pp)
    if not promptIndexSet[pp] then return end
    promptIndexSet[pp] = nil
    for i = #promptIndex, 1, -1 do
        if promptIndex[i] == pp then table.remove(promptIndex, i); break end
    end
end

local function buildPromptIndex()
    promptIndex = {}
    promptIndexSet = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            promptIndexSet[d] = true
            table.insert(promptIndex, d)
        end
    end
end

task.spawn(function()
    task.wait(1)
    buildPromptIndex()
    print("[XENON] prompt index: " .. tostring(#promptIndex))
    Workspace.DescendantAdded:Connect(indexPrompt)
    Workspace.DescendantRemoving:Connect(unindexPrompt)
end)

local function promptBasePos(pr)
    local root = pr.Parent
    if not root then return nil end
    if root:IsA("BasePart") then return root.Position end
    local a = root:FindFirstAncestorWhichIsA("BasePart")
    if a then return a.Position end
    return nil
end

local function speedPrompt(pp)
    if pp:IsA("ProximityPrompt") then
        pcall(function() pp.HoldDuration = 0.1 end)
    end
end

task.spawn(function()
    task.wait(1.5)
    for _, pp in ipairs(promptIndex) do speedPrompt(pp) end
    Workspace.DescendantAdded:Connect(function(d)
        task.spawn(function() speedPrompt(d) end)
    end)
end)

-- ============================================================
-- CLASSIFIERS (with vault money-bag blacklist)
-- ============================================================
local BLACKLISTED = {
    "casino", "bank", "vault", "gunpowder", "gunpowder_vault",
    "safebox", "deposit", "atm", "safe", "crate", "cashregister",
    "vaultcash", "money bag", "moneybag", "pawnshop", "pawn shop",
}

local function isBlacklisted(part)
    local own = string.lower(part.Name)
    for _, b in ipairs(BLACKLISTED) do
        if own:find(b, 1, true) then return true end
    end
    local p = part.Parent
    local d = 0
    while p and p ~= Workspace and d < 8 do
        local pn = string.lower(p.Name)
        for _, b in ipairs(BLACKLISTED) do
            if pn:find(b, 1, true) then return true end
        end
        p = p.Parent
        d = d + 1
    end
    return false
end

local function isValidFloorCash(d)
    if not d:IsA("BasePart") then return false end
    if d.Transparency >= 0.5 or d.Size.Y > 3 or d.Size.Y <= 0.1 then return false end
    if isBlacklisted(d) then return false end
    local n = string.lower(d.Name)
    local pn = d.Parent and string.lower(d.Parent.Name) or ""
    local match = n == "cash" or n == "cashspawn" or n == "part"
        or pn == "cash" or pn == "cashspawn" or pn == "part"
        or n:find("cash", 1, true) or n:find("money", 1, true)
    if not match then return false end
    if n == "money bag" or n == "moneybag" then return false end
    local pr = d:FindFirstChildWhichIsA("ProximityPrompt", true)
    return pr and pr.Enabled
end

local function isAtmPart(d)
    if not d or not d:IsA("BasePart") then return false end
    local n = string.lower(d.Name)
    local pn = d.Parent and string.lower(d.Parent.Name) or ""
    if not (n:find("atm", 1, true) or pn:find("atm", 1, true)) then return false end
    if d.Size.Magnitude < 1.5 then return false end
    return true
end

local function isRegisterPart(d)
    if not d or not d:IsA("BasePart") then return false end
    local n = string.lower(d.Name)
    local pn = d.Parent and string.lower(d.Parent.Name) or ""
    if not (n:find("register", 1, true) or pn:find("register", 1, true)) then return false end
    if n:find("button", 1, true) or n:find("gui", 1, true) then return false end
    if isBlacklisted(d) then return false end
    return true
end

local function isDumpsterPart(d)
    if not d or not d:IsA("BasePart") then return false end
    local n = string.lower(d.Name)
    local pn = d.Parent and string.lower(d.Parent.Name) or ""
    if not (n:find("dumpster", 1, true) or pn:find("dumpster", 1, true)
        or n:find("searchable", 1, true) or n:find("prop", 1, true)) then return false end
    if isBlacklisted(d) then return false end
    return true
end

local function findPromptIn(d)
    local direct = d:FindFirstChildWhichIsA("ProximityPrompt", false)
    if direct and direct.Enabled then return direct end
    return d:FindFirstChildWhichIsA("ProximityPrompt", true)
end

local function liveFindClosest(kind, fromPos, memoryKey)
    local best, bestPrompt, bestDist = nil, nil, math.huge
    for _, pr in ipairs(promptIndex) do
        if pr.Enabled and pr.Parent then
            local root = pr.Parent
            local part = root:IsA("BasePart") and root or root:FindFirstAncestorWhichIsA("BasePart")
            if part and part.Parent then
                local ok = false
                if kind == "Registers" then ok = isRegisterPart(part)
                elseif kind == "Cash" then ok = isValidFloorCash(part)
                elseif kind == "Dumpsters" then ok = isDumpsterPart(part)
                elseif kind == "ATMs" then ok = isAtmPart(part) end
                if ok and not memoryFresh(memoryKey, part) then
                    local dist = (fromPos - part.Position).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        best = part
                        bestPrompt = pr
                    end
                end
            end
        end
    end
    return best, bestPrompt, bestDist
end

-- ============================================================
-- MOVEMENT
-- ============================================================
local function chainTeleport(pos, countAsFarm, lift)
    return AS.tpTo(pos + Vector3.new(0, lift or tunables.tpStandOffset, 0), nil, countAsFarm)
end

local function tweenLeg(targetCFrame)
    local hrp = AS.getHRP()
    if not hrp then return false end
    local cam = workspace.CurrentCamera
    if cam then
        local hum = AS.getHumanoid()
        if hum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = hum
        end
    end
    local dist = (hrp.Position - targetCFrame.Position).Magnitude
    if dist < 0.5 then return true end
    local now = tick()
    local sinceLast = now - lastTweenTime
    if sinceLast < TWEEN_MIN_GAP then task.wait(TWEEN_MIN_GAP - sinceLast) end
    lastTweenTime = tick()

    tweenLegCounter = tweenLegCounter + 1
    if tunables.tweenPauseEvery > 0 and tweenLegCounter >= tunables.tweenPauseEvery then
        tweenLegCounter = 0
        task.wait(tunables.tweenPauseDur)
    end

    tweenInFlight = true
    local speed = tunables.tweenSpeed
    if speed <= 0 then speed = 14 end
    local t = TweenService:Create(
        hrp,
        TweenInfo.new(math.max(dist / speed, 0.05), Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
        { CFrame = targetCFrame }
    )
    t:Play()
    local waited = 0
    while t.PlaybackState == Enum.PlaybackState.Playing and waited < TWEEN_LEG_TIMEOUT do
        task.wait(0.03)
        waited = waited + 0.03
        if AS.getHRP() ~= hrp then tweenInFlight = false; return false end
    end
    local endHrp = AS.getHRP()
    if endHrp then
        endHrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        endHrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end
    tweenInFlight = false
    return true
end

local function tweenToTargetXZ(targetPos)
    local hrp = AS.getHRP()
    if not hrp then return false end
    local hum = AS.getHumanoid()
    if hum then
        hum.PlatformStand = true
        hum.WalkSpeed = 0
        hum.JumpPower = 0
    end
    if math.abs(hrp.Position.Y - UNDER_Y) > 0.5 then
        hrp.CFrame = CFrame.new(hrp.Position.X, UNDER_Y, hrp.Position.Z)
    end
    tweenLeg(CFrame.new(targetPos.X, UNDER_Y, targetPos.Z))
    local endHrp = AS.getHRP()
    if endHrp and math.abs(endHrp.Position.Y - UNDER_Y) > 0.5 then
        endHrp.CFrame = CFrame.new(endHrp.Position.X, UNDER_Y, endHrp.Position.Z)
    end
    if hum then
        hum.PlatformStand = false
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
    return true
end

local function moveTo(pos, countAsFarm, lift)
    if state.movement.mode == "Tween" then return tweenToTargetXZ(pos) end
    return chainTeleport(pos, countAsFarm, lift)
end

local function boxPathMove(targetPos)
    local hrp = AS.getHRP()
    if not hrp then return false end
    local hum = AS.getHumanoid()
    if hum then
        hum.PlatformStand = true
        hum.WalkSpeed = 0
        hum.JumpPower = 0
    end
    if state.movement.mode == "Tween" then
        if math.abs(hrp.Position.Y - UNDER_Y) > 0.5 then
            hrp.CFrame = CFrame.new(hrp.Position.X, UNDER_Y, hrp.Position.Z)
        end
        tweenLeg(CFrame.new(targetPos.X, UNDER_Y, targetPos.Z))
    else
        chainTeleport(targetPos, true)
    end
    if hum then
        hum.PlatformStand = false
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
    return true
end

-- ============================================================
-- PROMPT FIRING
-- ============================================================
local function fireOwnPrompts(target)
    if not target or not target.Parent then return 0 end
    local fired = 0
    local dp = target:FindFirstChildWhichIsA("ProximityPrompt", false)
    if dp and dp.Enabled then
        AS.firePromptFast(dp)
        fired = fired + 1
    end
    for _, d in ipairs(target:GetDescendants()) do
        if d ~= dp and d:IsA("ProximityPrompt") and d.Enabled then
            AS.firePromptFast(d)
            fired = fired + 1
        end
    end
    return fired
end

local function firePromptsVeryClose(targetPart, radius)
    radius = radius or 2.5
    if not targetPart or not targetPart.Parent then return 0 end
    local basePos = targetPart.Position
    local fired = 0
    for _, pr in ipairs(promptIndex) do
        if pr.Enabled then
            local bp = promptBasePos(pr)
            if bp and (bp - basePos).Magnitude <= radius then
                AS.firePromptFast(pr)
                fired = fired + 1
            end
        end
    end
    return fired
end

local function fireRegisterCashSweep(reg, rp)
    for _ = 1, 3 do
        if rp and rp.Enabled then AS.firePromptFast(rp) end
        task.wait(0.05)
    end
    task.wait(0.12)
    local regPos = reg.Position
    local nearby = {}
    for _, pr in ipairs(promptIndex) do
        if pr.Enabled then
            local root = pr.Parent
            local part = nil
            if root and root:IsA("BasePart") then
                part = root
            elseif root then
                part = root:FindFirstAncestorWhichIsA("BasePart")
            end
            if part and isValidFloorCash(part) and (part.Position - regPos).Magnitude <= REGISTER_CASH_RADIUS then
                table.insert(nearby, pr)
            end
        end
    end
    local sweepStart = tick()
    local lastFireAt = 0
    while tick() - sweepStart < (tunables.registerDwell * 3) do
        local fired = 0
        for _, pr in ipairs(nearby) do
            if pr.Enabled then AS.firePromptFast(pr); fired = fired + 1 end
        end
        if fired > 0 then
            lastFireAt = tick()
        elseif lastFireAt > 0 and tick() - lastFireAt > 0.25 then
            break
        end
        task.wait(0.04)
    end
    for _, pr in ipairs(nearby) do
        if pr.Enabled then AS.firePromptFast(pr) end
    end
end

local function fireAllPromptsNear(pos, dwell, radius)
    radius = radius or BOX_PROMPT_RADIUS
    local t0 = tick()
    while tick() - t0 < dwell do
        for _, pr in ipairs(promptIndex) do
            if pr.Enabled then
                local bp = promptBasePos(pr)
                if bp and (bp - pos).Magnitude <= radius then AS.firePromptFast(pr) end
            end
        end
        task.wait(0.05)
    end
end

-- ============================================================
-- PART CACHE (per-kind part lists)
-- ============================================================
local CACHE_CAP = 200
local PartCache = {
    cash      = { parts = {}, lastScan = 0, interval = 0.8 },
    registers = { parts = {}, lastScan = 0, interval = 0.8 },
    dumpsters = { parts = {}, lastScan = 0, interval = 0.8 },
    atms      = { parts = {}, lastScan = 0, interval = 4.0 },
}

local function warmCache()
    PartCache.cash.lastScan = 0
    PartCache.registers.lastScan = 0
    PartCache.dumpsters.lastScan = 0
    PartCache.atms.lastScan = 0
end

local function refreshCache(kind)
    local now = tick()
    if now - PartCache[kind].lastScan < PartCache[kind].interval and #PartCache[kind].parts > 0 then return end
    PartCache[kind].lastScan = now
    local out = {}
    local seen = {}
    for _, pr in ipairs(promptIndex) do
        if pr.Enabled then
            local root = pr.Parent
            local d = nil
            if root and root:IsA("BasePart") then
                d = root
            elseif root then
                d = root:FindFirstAncestorWhichIsA("BasePart")
            end
            if d and not seen[d] then
                local ok = false
                if kind == "cash" then ok = isValidFloorCash(d)
                elseif kind == "registers" then ok = isRegisterPart(d)
                elseif kind == "dumpsters" then ok = isDumpsterPart(d)
                elseif kind == "atms" then ok = isAtmPart(d) end
                if ok then
                    seen[d] = true
                    table.insert(out, d)
                end
            end
        end
        if #out >= CACHE_CAP then break end
    end
    PartCache[kind].parts = out
end

local function getCash()
    local hrp = AS.getHRP()
    if not hrp then return nil, nil end
    refreshCache("cash")
    local c, cp, cd = nil, nil, 1e9
    for _, d in ipairs(PartCache.cash.parts) do
        if not memoryFresh("Cash", d) then
            local pr = d:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and pr.Enabled then
                local dist = (hrp.Position - d.Position).Magnitude
                if dist < cd then cd = dist; c = d; cp = pr end
            end
        end
    end
    return c, cp
end

local function getRegisters()
    local hrp = AS.getHRP()
    if not hrp then return nil, nil end
    refreshCache("registers")
    local c, cp, cd = nil, nil, 1e9
    for _, d in ipairs(PartCache.registers.parts) do
        if d.Parent and not memoryFresh("Register", d) then
            local pr = d:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and pr.Parent and pr.Enabled then
                local dist = (hrp.Position - d.Position).Magnitude
                if dist < cd then cd = dist; c = d; cp = pr end
            end
        end
    end
    return c, cp
end

local function getATMs()
    local hrp = AS.getHRP()
    if not hrp then return nil, nil end
    refreshCache("atms")
    local c, cp, cd = nil, nil, 1e9
    for _, d in ipairs(PartCache.atms.parts) do
        if d.Parent and not memoryFresh("ATM", d) then
            local pr = findPromptIn(d)
            if pr and pr.Parent and pr.Enabled and pr.Parent.Parent then
                local dist = (hrp.Position - d.Position).Magnitude
                if dist < cd then cd = dist; c = d; cp = pr end
            end
        end
    end
    return c, cp
end

local function getDumpsters()
    local list = {}
    local hrp = AS.getHRP()
    if not hrp then return list end
    refreshCache("dumpsters")
    for _, d in ipairs(PartCache.dumpsters.parts) do
        if d.Parent and not memoryFresh("Dumpster", d) then
            local pr = d:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and pr.Enabled then
                table.insert(list, {
                    Part = d,
                    Prompt = pr,
                    Dist = (hrp.Position - d.Position).Magnitude,
                })
            end
        end
    end
    table.sort(list, function(a, b) return a.Dist < b.Dist end)
    return list
end

-- ============================================================
-- RESET LOGIC
-- ============================================================
local function effectiveTpThreshold()
    return math.max(1, math.floor(TP_ACTIONS_BEFORE_RESET * EARLY_RESET_PERCENT + 0.5))
end

local function effectiveTweenThreshold()
    return math.max(1, math.floor(TWEEN_ACTIONS_BEFORE_RESET * EARLY_RESET_PERCENT + 0.5))
end

triggerReset = function(reason)
    print("[XENON] reset — " .. tostring(reason))
    tpActionsSinceReset = 0
    tweenActionsSinceReset = 0
    if isResetting or hardResetInFlight then return end
    task.spawn(function() forceResetCharacter(true) end)
end

forceResetCharacter = function(force)
    if isResetting or hardResetInFlight then return end
    if not force and tick() - lastHardResetAt < HARD_RESET_MIN_GAP then return end
    lastHardResetAt = tick()
    hardResetInFlight = true
    isResetting = true
    teleportSystem.generation = teleportSystem.generation + 1
    teleportSystem.successfulTPs = 0
    tpActionsSinceReset = 0
    tweenActionsSinceReset = 0
    lastResetWallclock = tick()
    sweepMemory()
    sessionStats.recordReset()

    local E = ReplicatedStorage:FindFirstChild("Events")
    if E then
        local r = E:FindFirstChild("Reset")
        if r then
            for _ = 1, 3 do
                pcall(function() r:FireServer("Reset") end)
                task.wait(0.08)
            end
        end
    end

    local old = localPlayer.Character
    local t = 0
    repeat
        task.wait(0.05)
        t = t + 0.05
        pcall(function()
            if E and E:FindFirstChild("Reset") then E.Reset:FireServer("Reset") end
        end)
    until (localPlayer.Character and localPlayer.Character ~= old
        and localPlayer.Character:FindFirstChild("HumanoidRootPart")) or t > 4

    task.wait(0.15)
    task.spawn(skipIntro)
    warmCache()
    teleportSystem.generation = teleportSystem.generation + 1
    isResetting = false
    hardResetInFlight = false
    print("[XENON]   reset complete")

    if selectedFarmKey and state.farms[selectedFarmKey] then
        task.spawn(function() startFarmModule(selectedFarmKey) end)
    else
        if state.movement.mode == "Tween" then forceIdleUnder() else forceIdle() end
    end
end

local function bumpAction()
    if state.movement.mode == "TP" then
        tpActionsSinceReset = tpActionsSinceReset + 1
        if tpActionsSinceReset >= effectiveTpThreshold() then triggerReset("TP threshold") end
    else
        tweenActionsSinceReset = tweenActionsSinceReset + 1
        if tweenActionsSinceReset >= effectiveTweenThreshold() then triggerReset("Tween threshold") end
    end
end

-- ============================================================
-- DAMAGE FAILSAFE
-- ============================================================
local function failsafeLoop()
    print("[XENON] failsafe: waiting")
    if state.movement.mode == "Tween" then
        AS.tpTo(Vector3.new(IDLE_POS.X, UNDER_Y, IDLE_POS.Z))
    else
        AS.tpTo(IDLE_POS + Vector3.new(0, tunables.tpStandOffset, 0))
    end

    while state.running and failsafeActive do
        local remaining = FAILSAFE_COMBAT_COOLDOWN - (tick() - lastDamageAt)
        local hrp = AS.getHRP()
        if hrp and (hrp.Position - IDLE_POS).Magnitude > 20 then
            if state.movement.mode == "Tween" then
                AS.tpTo(Vector3.new(IDLE_POS.X, UNDER_Y, IDLE_POS.Z))
            else
                AS.tpTo(IDLE_POS + Vector3.new(0, tunables.tpStandOffset, 0))
            end
        end
        if remaining <= 0 then break end
        task.wait(0.5)
    end

    local hum = AS.getHumanoid()
    if not hum or hum.Health <= 0 then
        failsafeActive = false
        lastHealth = nil
        return
    end

    print("[XENON] failsafe: resetting")
    local E = ReplicatedStorage:FindFirstChild("Events")
    local r = E and E:FindFirstChild("Reset")
    if not r then failsafeActive = false; return end
    local old = localPlayer.Character
    local tt = tick()
    while state.running and failsafeActive and tick() - tt < 10 do
        pcall(function() r:FireServer("Reset") end)
        task.wait(0.4)
        local nc = localPlayer.Character
        if nc and nc ~= old and nc:FindFirstChild("HumanoidRootPart") then break end
    end
    task.wait(0.5)
    if selectedFarmKey and state.farms[selectedFarmKey] then
        startFarmModule(selectedFarmKey)
    else
        goToIdle()
    end
    failsafeActive = false
    lastHealth = nil
end

local function armFailsafe()
    if failsafeActive then return end
    failsafeActive = true
    lastDamageAt = tick()
    task.spawn(failsafeLoop)
end

local function onHumanoid(h)
    if healthConn then
        pcall(function() healthConn:Disconnect() end)
        healthConn = nil
    end
    lastHealth = h.Health
    local firstEvent = true
    healthConn = h.HealthChanged:Connect(function(nh)
        if not state.protection.DamageFailsafe then return end
        if firstEvent then firstEvent = false; lastHealth = nh; return end
        if nh >= lastHealth then lastHealth = nh; return end
        lastHealth = nh
        if nh <= 0 then return end
        armFailsafe()
    end)
end

local function attachFailsafe(c)
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h then
        local ok = pcall(function() h = c:WaitForChild("Humanoid", 5) end)
        if not ok or not h then return end
    end
    onHumanoid(h)
end

if localPlayer.Character then attachFailsafe(localPlayer.Character) end
localPlayer.CharacterAdded:Connect(function(c)
    task.wait(0.5)
    attachFailsafe(c)
end)

-- ============================================================
-- ANTI-AFK
-- ============================================================
local function antiAFKEnable()
    if antiAFKConnection then return end
    antiAFKConnection = localPlayer.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end)
end

local function antiAFKDisable()
    if antiAFKConnection then
        pcall(function() antiAFKConnection:Disconnect() end)
        antiAFKConnection = nil
    end
end

-- ============================================================
-- FPS BOOST / LOW GFX
-- ============================================================
local function fpsBoostEnable()
    fpsBoostPrev = {
        GlobalShadows  = Lighting.GlobalShadows,
        FogEnd         = Lighting.FogEnd,
        Brightness     = Lighting.Brightness,
        EDS            = Lighting.EnvironmentDiffuseScale,
        ESS            = Lighting.EnvironmentSpecularScale,
        QualityLevel   = settings().Rendering.QualityLevel,
    }
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        Lighting.Brightness = 2
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    end)
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
end

local function fpsBoostDisable()
    if not fpsBoostPrev then return end
    pcall(function()
        Lighting.GlobalShadows = fpsBoostPrev.GlobalShadows
        Lighting.FogEnd = fpsBoostPrev.FogEnd
        Lighting.Brightness = fpsBoostPrev.Brightness
        Lighting.EnvironmentDiffuseScale = fpsBoostPrev.EDS
        Lighting.EnvironmentSpecularScale = fpsBoostPrev.ESS
        settings().Rendering.QualityLevel = fpsBoostPrev.QualityLevel
    end)
end

local function stripOne(i)
    if i:FindFirstAncestor("XenonESPFolder") or i:FindFirstAncestor("XenonFarmHighlights") then return end
    pcall(function()
        if i:IsA("ParticleEmitter") or i:IsA("Trail") or i:IsA("Smoke") or i:IsA("Fire")
            or i:IsA("Sparkles") or i:IsA("Beam") or i:IsA("BloomEffect") or i:IsA("BlurEffect")
            or i:IsA("ColorCorrectionEffect") or i:IsA("SunRaysEffect")
            or i:IsA("DepthOfFieldEffect") or i:IsA("Atmosphere") then
            i.Enabled = false
        end
        if i:IsA("Decal") or i:IsA("Texture") then i.Transparency = 1 end
    end)
end

local function processStripQueue()
    if stripProcessing then return end
    stripProcessing = true
    task.spawn(function()
        while lowGfxEnabled and #stripQueue > 0 do
            local batch = 40
            while batch > 0 and #stripQueue > 0 do
                local item = table.remove(stripQueue)
                stripOne(item)
                batch = batch - 1
            end
            RunService.Heartbeat:Wait()
        end
        stripProcessing = false
    end)
end

local function lowGfxEnable()
    if lowGfxEnabled then return end
    lowGfxEnabled = true
    lowGfxPrev = {
        QualityLevel    = settings().Rendering.QualityLevel,
        GlobalShadows   = Lighting.GlobalShadows,
        FogEnd          = Lighting.FogEnd,
        Brightness      = Lighting.Brightness,
        Ambient         = Lighting.Ambient,
        OutdoorAmbient  = Lighting.OutdoorAmbient,
        EDS             = Lighting.EnvironmentDiffuseScale,
        ESS             = Lighting.EnvironmentSpecularScale,
    }
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        Lighting.Brightness = 1
        Lighting.Ambient = Color3.fromRGB(120, 120, 120)
        Lighting.OutdoorAmbient = Color3.fromRGB(120, 120, 120)
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    end)
    for _, d in ipairs(Workspace:GetDescendants()) do table.insert(stripQueue, d) end
    for _, d in ipairs(Lighting:GetDescendants()) do table.insert(stripQueue, d) end
    processStripQueue()
    table.insert(lowGfxConns, Workspace.DescendantAdded:Connect(function(d)
        if not lowGfxEnabled then return end
        table.insert(stripQueue, d)
        processStripQueue()
    end))
    table.insert(lowGfxConns, Lighting.DescendantAdded:Connect(function(d)
        if not lowGfxEnabled then return end
        table.insert(stripQueue, d)
        processStripQueue()
    end))
end

local function lowGfxDisable()
    lowGfxEnabled = false
    stripQueue = {}
    if lowGfxPrev then
        pcall(function() settings().Rendering.QualityLevel = lowGfxPrev.QualityLevel end)
        pcall(function()
            Lighting.GlobalShadows = lowGfxPrev.GlobalShadows
            Lighting.FogEnd = lowGfxPrev.FogEnd
            Lighting.Brightness = lowGfxPrev.Brightness
            Lighting.Ambient = lowGfxPrev.Ambient
            Lighting.OutdoorAmbient = lowGfxPrev.OutdoorAmbient
            Lighting.EnvironmentDiffuseScale = lowGfxPrev.EDS
            Lighting.EnvironmentSpecularScale = lowGfxPrev.ESS
        end)
    end
    for _, c in ipairs(lowGfxConns) do pcall(function() c:Disconnect() end) end
    lowGfxConns = {}
    lowGfxPrev = nil
end

-- ============================================================
-- ADMIN ROSTER
-- ============================================================
local ADMIN_ROSTER = {
    { userId = 7057703919, username = "u_nregretful",  display = "McChickenpls" },
    { userId = 8949298535, username = "nsomniakk",     display = "nso" },
    { userId = 1922797141, username = "GamerGardenia", display = "Matcha" },
    { userId = 1129299091, username = "emiromania3",   display = "emiromania3" },
    { userId = 335940915,  username = "TrueMystic04",  display = "Mystic" },
    { userId = 2393081430, username = "Be1ahu",        display = "Belahu" },
    { userId = 93463931,   username = "SithJJ",        display = "SithJJ" },
}

local WATCHLIST = {}
for _, e in ipairs(ADMIN_ROSTER) do
    WATCHLIST[e.userId] = { username = e.username, display = e.display }
end

local antiAdmin = {
    enabled = true,
    autoLeave = true,
    checkInterval = 4,
    isHandlingAdmin = false,
}

local function getAdminRosterSnapshot()
    local inServer = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= localPlayer and WATCHLIST[p.UserId] then
            inServer[p.UserId] = p.Name
        end
    end
    local out = {}
    for _, e in ipairs(ADMIN_ROSTER) do
        table.insert(out, {
            userId = e.userId,
            username = e.username,
            display = e.display,
            inServer = inServer[e.userId] ~= nil,
            playerName = inServer[e.userId],
        })
    end
    return out
end

local function checkWatchlistInServer()
    local found = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= localPlayer and WATCHLIST[p.UserId] then
            table.insert(found, p.Name)
        end
    end
    return found
end

local rejoinInFlight = false
local lastRejoinAt = 0

local function tryRejoin()
    if rejoinInFlight then return end
    if tick() - lastRejoinAt < 10 then return end
    rejoinInFlight = true
    lastRejoinAt = tick()
    local jobId = game.JobId
    local placeId = game.PlaceId
    print("[XENON] rejoin: job " .. tostring(jobId))
    task.wait(0.2)
    if jobId and #jobId > 0 then
        local ok = pcall(function()
            TeleportService:TeleportToPlaceInstance(placeId, jobId, localPlayer)
        end)
        if ok then rejoinInFlight = false; return end
    end
    pcall(function() TeleportService:Teleport(placeId) end)
    rejoinInFlight = false
end

local function handleAdminDetection(reason)
    if antiAdmin.isHandlingAdmin then return end
    antiAdmin.isHandlingAdmin = true
    print("[XENON] ADMIN DETECTED — " .. reason)
    task.wait(0.4)
    local tp = (syn and syn.teleport) or (fluxus and fluxus.teleport) or nil
    if tp then pcall(function() tp(game.PlaceId) end); return end
    tryRejoin()
end

pcall(function()
    GuiService.ErrorMessageChanged:Connect(function(msg)
        if msg and msg ~= "" then
            print("[XENON] GuiService error: " .. tostring(msg))
            task.spawn(function()
                task.wait(0.5)
                tryRejoin()
            end)
        end
    end)
end)

pcall(function()
    TeleportService.TeleportInitFailed:Connect(function(player, result, errMsg)
        if player ~= localPlayer then return end
        print("[XENON] teleport failed: " .. tostring(result) .. " " .. tostring(errMsg))
        task.spawn(function()
            task.wait(1)
            if not rejoinInFlight then tryRejoin() end
        end)
    end)
end)

task.spawn(function()
    task.wait(2)
    while state.running and antiAdmin.enabled do
        task.wait(antiAdmin.checkInterval)
        local hits = checkWatchlistInServer()
        if #hits > 0 and antiAdmin.autoLeave then
            handleAdminDetection("WATCHLIST: " .. table.concat(hits, ", "))
            break
        end
    end
end)

-- ============================================================
-- ESP (players only — farm highlights are Part B)
-- ============================================================
local ESP_FOLDER_NAME = "XenonESPFolder"
local ESPFolder = workspace:FindFirstChild(ESP_FOLDER_NAME)
if not ESPFolder then
    ESPFolder = Instance.new("Folder")
    ESPFolder.Name = ESP_FOLDER_NAME
    ESPFolder.Parent = workspace
end

local ESP_COLOR = Color3.fromRGB(255, 45, 65)

local function createESP(player)
    if player == localPlayer or trackedPlayers[player] then return end
    local d = {
        Highlight  = Instance.new("Highlight"),
        Billboard  = Instance.new("BillboardGui"),
        TextLabel  = Instance.new("TextLabel"),
        Box        = Instance.new("BoxHandleAdornment"),
    }
    d.Highlight.FillColor = ESP_COLOR
    d.Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    d.Highlight.FillTransparency = 0.5
    d.Highlight.OutlineTransparency = 0
    d.Highlight.Parent = ESPFolder
    d.Highlight.Enabled = false

    d.Billboard.Size = UDim2.new(0, 200, 0, 50)
    d.Billboard.StudsOffset = Vector3.new(0, 3, 0)
    d.Billboard.AlwaysOnTop = true
    d.Billboard.Parent = ESPFolder
    d.Billboard.Enabled = false

    d.TextLabel.Size = UDim2.new(1, 0, 1, 0)
    d.TextLabel.BackgroundTransparency = 1
    d.TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    d.TextLabel.TextStrokeTransparency = 0
    d.TextLabel.TextSize = 14
    d.TextLabel.Font = FONT
    d.TextLabel.Text = player.Name
    d.TextLabel.Parent = d.Billboard

    d.Box.Size = Vector3.new(4, 5, 2)
    d.Box.Color3 = ESP_COLOR
    d.Box.Transparency = 0.7
    d.Box.AlwaysOnTop = true
    d.Box.ZIndex = 5
    d.Box.Parent = ESPFolder
    d.Box.Visible = false

    trackedPlayers[player] = d
end

local function removeESP(player)
    local d = trackedPlayers[player]
    if d then
        if d.Highlight then d.Highlight:Destroy() end
        if d.Billboard then d.Billboard:Destroy() end
        if d.Box then d.Box:Destroy() end
        trackedPlayers[player] = nil
    end
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= localPlayer then createESP(p) end
end

Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)

local lastESPUpdate = 0
RunService.Heartbeat:Connect(function()
    if not state.esp.PlayerESP then return end
    local now = tick()
    if now - lastESPUpdate < 0.5 then return end
    lastESPUpdate = now
    local lr = AS.getHRP()
    if not lr then return end
    for player, d in pairs(trackedPlayers) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if char and root and hum and hum.Health > 0 then
            d.Highlight.Adornee = char
            d.Billboard.Adornee = root
            d.Box.Adornee = root
            d.TextLabel.Text = string.format("%s\n[%d m]", player.Name, math.floor((root.Position - lr.Position).Magnitude))
            d.Highlight.Enabled = true
            d.Billboard.Enabled = true
            d.Box.Visible = true
        else
            d.Highlight.Adornee = nil
            d.Billboard.Adornee = nil
            d.Box.Adornee = nil
            d.Highlight.Enabled = false
            d.Billboard.Enabled = false
            d.Box.Visible = false
        end
    end
end)

-- ============================================================
-- FORWARD DECLS + EXPORTS
-- ============================================================
_G.Xenon = _G.Xenon or {}
local C = _G.Xenon

C.Players           = Players
C.RunService        = RunService
C.Workspace         = Workspace
C.ReplicatedStorage = ReplicatedStorage
C.TweenService      = TweenService
C.VirtualUser       = VirtualUser
C.UserInputService  = UserInputService
C.CoreGui           = CoreGui
C.HttpService       = HttpService
C.Lighting          = Lighting
C.SoundService      = SoundService
C.TeleportService   = TeleportService
C.GuiService        = GuiService
C.localPlayer       = localPlayer
C.FONT              = FONT
C.FONT_BOLD         = FONT_BOLD
C.state             = state
C.tunables          = tunables
C.XenonConfig       = XenonConfig
C.sessionStats      = sessionStats
C.ADMIN_ROSTER      = ADMIN_ROSTER
C.WATCHLIST         = WATCHLIST
C.getAdminRosterSnapshot = getAdminRosterSnapshot
C.getAdminCount = function() return #ADMIN_ROSTER end
C.teleportSystem    = teleportSystem
C.trackedPlayers    = trackedPlayers
C.antiAdmin         = antiAdmin
C.moveTo            = moveTo
C.boxPathMove       = boxPathMove
C.fireOwnPrompts    = fireOwnPrompts
C.firePromptsVeryClose = firePromptsVeryClose
C.fireRegisterCashSweep = fireRegisterCashSweep
C.fireAllPromptsNear    = fireAllPromptsNear
C.warmCache         = warmCache
C.getCash           = getCash
C.getRegisters      = getRegisters
C.getATMs           = getATMs
C.getDumpsters      = getDumpsters
C.liveFindClosest   = liveFindClosest
C.AS                = AS
C.markMemory        = markMemory
C.memoryFresh       = memoryFresh
C.isRagdolled       = function() return detectRagdoll() end
C.bumpAction        = bumpAction
C.forceResetCharacter = function() forceResetCharacter() end
C.triggerReset      = function(r) triggerReset(r) end
C.forceIdle         = forceIdle
C.forceIdleUnder    = forceIdleUnder
C.fpsBoostEnable    = fpsBoostEnable
C.fpsBoostDisable   = fpsBoostDisable
C.lowGfxEnable      = lowGfxEnable
C.lowGfxDisable     = lowGfxDisable
C.antiAFKEnable     = antiAFKEnable
C.antiAFKDisable    = antiAFKDisable
C.PAWN_SHOP         = PAWN_SHOP
C.SELL_BTN          = SELL_BTN
C.CLOSE_BTN         = CLOSE_BTN
C.BOX_PICKUP_POS    = BOX_PICKUP_POS
C.BOX_DROPOFF_POS   = BOX_DROPOFF_POS
C.BOX_PROMPT_RADIUS = BOX_PROMPT_RADIUS
C.BOX_PICKUP_DWELL  = BOX_PICKUP_DWELL
C.BOX_DROPOFF_DWELL = BOX_DROPOFF_DWELL
C.BOX_LOOP_DELAY    = BOX_LOOP_DELAY
C.BOX_REWARD_COOLDOWN = BOX_REWARD_COOLDOWN
C.isValidFloorCash  = isValidFloorCash
C.isAtmPart         = isAtmPart
C.isRegisterPart    = isRegisterPart
C.isDumpsterPart    = isDumpsterPart
C.promptIndex       = promptIndex
C.buildPromptIndex  = buildPromptIndex
C.goToIdle          = goToIdle
C.farmHighlights    = {}  -- filled by Part B
C.boxesFarmGenerationRef = function() return boxesFarmGeneration end

print("[XENON] ✓ part A done — core loaded, exports on _G.Xenon")
-- XENON v16.0 | Part B: farm loops (hierarchical), boxes farm, sell, highlights, watchdog
-- Paste directly under Part A. Same file. Same run.

print("[XENON] part B: farm loops")

-- ============================================================
-- FARM HIGHLIGHTS (per-target ESP for Registers/Cash/Dumpsters/ATMs)
-- ============================================================
local FARM_FOLDER = "XenonFarmHighlights"
local farmFolder = workspace:FindFirstChild(FARM_FOLDER)
if not farmFolder then
    farmFolder = Instance.new("Folder")
    farmFolder.Name = FARM_FOLDER
    farmFolder.Parent = workspace
end

local farmHighlights = {
    Registers = { enabled = false, color = Color3.fromRGB(255, 45, 65),  objects = {}, label = "Register" },
    Cash      = { enabled = false, color = Color3.fromRGB(255, 90, 105), objects = {}, label = "Cash" },
    Dumpsters = { enabled = false, color = Color3.fromRGB(190, 25, 40),  objects = {}, label = "Dumpster" },
    ATMs      = { enabled = false, color = Color3.fromRGB(235, 55, 75),  objects = {}, label = "ATM" },
}
C.farmHighlights = farmHighlights

local function resolveOutlineTarget(part)
    if not part then return nil end
    if part:IsA("BasePart") then
        local model = part:FindFirstAncestorOfClass("Model")
        if model and #model:GetDescendants() <= 40 then return model end
    end
    return part
end

local function clearHighlightEntry(t, target)
    local data = farmHighlights[t].objects[target]
    if data then
        if data.Highlight then data.Highlight:Destroy() end
        if data.Billboard then data.Billboard:Destroy() end
        farmHighlights[t].objects[target] = nil
    end
end

local function createFarmHighlight(part, t)
    local target = resolveOutlineTarget(part)
    if not target then return end
    if farmHighlights[t].objects[target] then clearHighlightEntry(t, target) end

    local hl = Instance.new("Highlight")
    hl.Adornee = target
    hl.FillColor = farmHighlights[t].color
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.7
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.Occluded
    hl.Parent = farmFolder
    hl.Enabled = farmHighlights[t].enabled

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 120, 0, 30)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.Parent = farmFolder
    bb.Enabled = farmHighlights[t].enabled

    local lb = Instance.new("TextLabel")
    lb.Size = UDim2.new(1, 0, 1, 0)
    lb.BackgroundTransparency = 1
    lb.TextColor3 = Color3.fromRGB(255, 255, 255)
    lb.TextStrokeTransparency = 0
    lb.TextSize = 12
    lb.Font = FONT
    lb.Text = farmHighlights[t].label
    lb.Parent = bb

    bb.Adornee = target
    farmHighlights[t].objects[target] = {
        Highlight = hl,
        Billboard = bb,
        Label     = lb,
        Part      = target,
    }
end

local lastHighlightScan = { Registers = 0, Cash = 0, Dumpsters = 0, ATMs = 0 }
local HIGHLIGHT_SCAN_DEBOUNCE = 3.0

local function scanAndHighlight(t)
    local now = tick()
    if now - lastHighlightScan[t] < HIGHLIGHT_SCAN_DEBOUNCE then return end
    lastHighlightScan[t] = now
    for target, _ in pairs(farmHighlights[t].objects) do clearHighlightEntry(t, target) end
    if not farmHighlights[t].enabled then return end

    local seenTargets = {}
    for _, pr in ipairs(C.promptIndex) do
        if pr.Enabled then
            local root = pr.Parent
            local d = nil
            if root and root:IsA("BasePart") then
                d = root
            elseif root then
                d = root:FindFirstAncestorWhichIsA("BasePart")
            end
            if d then
                local yes = false
                if t == "Registers" then yes = C.isRegisterPart(d)
                elseif t == "Cash" then yes = C.isValidFloorCash(d)
                elseif t == "Dumpsters" then yes = C.isDumpsterPart(d)
                elseif t == "ATMs" then yes = C.isAtmPart(d) end
                if yes then
                    local target = resolveOutlineTarget(d)
                    if target and not seenTargets[target] then
                        seenTargets[target] = true
                        createFarmHighlight(d, t)
                    end
                end
            end
        end
    end
end

C.scanAndHighlight = scanAndHighlight

task.spawn(function()
    while state.running do
        for t, data in pairs(farmHighlights) do
            if data.enabled then pcall(function() scanAndHighlight(t) end) end
        end
        task.wait(3.0)
    end
end)

-- ============================================================
-- DUMPSTER SELL ROUTINE
-- ============================================================
local function countBackpackTools()
    local bp = localPlayer:FindFirstChild("Backpack")
    if not bp then return 0 end
    local c = 0
    for _, ch in ipairs(bp:GetChildren()) do
        if ch:IsA("Tool") or ch:IsA("HopperBin") then c = c + 1 end
    end
    return c
end

local function dumpsterSellRoutine()
    if dumpsterSelling then return end
    dumpsterSelling = true
    C.moveTo(C.PAWN_SHOP, false)
    task.wait(0.12)

    local items = countBackpackTools()
    local tries = 0
    while items > 0 and tries < 20 do
        tries = tries + 1
        pcall(function()
            UserInputService:SetMouseLocation(C.SELL_BTN.X, C.SELL_BTN.Y)
            task.wait(0.02)
            UserInputService:MouseButton1Click(C.SELL_BTN)
        end)
        task.wait(0.06)
        items = countBackpackTools()
        if items == 0 then
            pcall(function()
                UserInputService:SetMouseLocation(C.CLOSE_BTN.X, C.CLOSE_BTN.Y)
                task.wait(0.02)
                UserInputService:MouseButton1Click(C.CLOSE_BTN)
            end)
            break
        end
    end
    dumpsterSelling = false
end

C.dumpsterSellRoutine = dumpsterSellRoutine

-- ============================================================
-- BOXES FARM
-- ============================================================
local function fireBoxJobEvent(action)
    local E = ReplicatedStorage:FindFirstChild("Events")
    if not E then return false end
    local we = E:FindFirstChild("WeaponEvent")
    if not we then return false end
    pcall(function() we:FireServer("StartOrEndJob", action) end)
    return true
end

local function boxesFarmLoop(myGen)
    if not fireBoxJobEvent("BOX JOB") then
        warn("[XENON] boxes: WeaponEvent missing")
        state.farms.BoxesFarm = false
        return
    end
    while state.farms.BoxesFarm and state.running do
        if myGen ~= boxesFarmGeneration then return end
        if failsafeActive or isResetting or detectRagdoll() then task.wait(0.4); continue end

        C.boxPathMove(C.BOX_PICKUP_POS)
        task.wait(0.10)
        C.fireAllPromptsNear(C.BOX_PICKUP_POS, C.BOX_PICKUP_DWELL, C.BOX_PROMPT_RADIUS)
        if not state.farms.BoxesFarm then break end
        C.bumpAction()

        C.boxPathMove(C.BOX_DROPOFF_POS)
        task.wait(0.10)
        C.fireAllPromptsNear(C.BOX_DROPOFF_POS, C.BOX_DROPOFF_DWELL, C.BOX_PROMPT_RADIUS)
        C.bumpAction()

        task.wait(C.BOX_REWARD_COOLDOWN + C.BOX_LOOP_DELAY)
    end
    fireBoxJobEvent("None")
end

local function startBoxesFarm()
    if state.farms.BoxesFarm then return end
    state.farms.BoxesFarm = true
    selectedFarmKey = "BoxesFarm"
    boxesFarmGeneration = boxesFarmGeneration + 1
    local myGen = boxesFarmGeneration
    task.spawn(function()
        local ok, err = pcall(boxesFarmLoop, myGen)
        if not ok then warn("[XENON] BoxesFarm: " .. tostring(err)) end
    end)
end

local function stopBoxesFarm()
    if not state.farms.BoxesFarm then
        fireBoxJobEvent("None")
        return
    end
    state.farms.BoxesFarm = false
    boxesFarmGeneration = boxesFarmGeneration + 1
    fireBoxJobEvent("None")
    if selectedFarmKey == "BoxesFarm" then selectedFarmKey = nil end
    task.spawn(function()
        if state.movement.mode == "Tween" then C.forceIdleUnder() else C.forceIdle() end
    end)
end

C.startBoxesFarm = startBoxesFarm
C.stopBoxesFarm  = stopBoxesFarm

-- ============================================================
-- HIERARCHICAL SUPER FARM
-- Strict tiers: Registers > ATMs > Cash > Dumpsters
-- If any register exists anywhere with a live prompt, we take it.
-- Only fall to ATMs when zero registers remain, etc.
-- Within a tier, closest wins.
-- ============================================================

local function pickInTier(tier, here)
    -- returns part, prompt, kindLabel or nil
    if tier == "Registers" then
        local part, prompt = C.getRegisters()
        if part and prompt then return part, prompt, "Registers" end
        local p2, pr2 = C.liveFindClosest("Registers", here, "Register")
        if p2 and pr2 then return p2, pr2, "Registers" end
        return nil
    elseif tier == "ATMs" then
        local part, prompt = C.getATMs()
        if part and prompt then return part, prompt, "ATMs" end
        local p2, pr2 = C.liveFindClosest("ATMs", here, "ATM")
        if p2 and pr2 then return p2, pr2, "ATMs" end
        return nil
    elseif tier == "Cash" then
        local part, prompt = C.getCash()
        if part and prompt then return part, prompt, "Cash" end
        local p2, pr2 = C.liveFindClosest("Cash", here, "Cash")
        if p2 and pr2 then return p2, pr2, "Cash" end
        return nil
    elseif tier == "Dumpsters" then
        local ds = C.getDumpsters()
        if #ds > 0 then return ds[1].Part, ds[1].Prompt, "Dumpsters" end
        local p2, pr2 = C.liveFindClosest("Dumpsters", here, "Dumpster")
        if p2 and pr2 then return p2, pr2, "Dumpsters" end
        return nil
    end
    return nil
end

local function handleRegister(part, prompt)
    C.moveTo(part.Position, true)
    task.wait(0.10)
    C.fireRegisterCashSweep(part, prompt)
    C.markMemory("Register", part)
    C.markMemory("Register", prompt)
    sessionStats.recordPickup("Registers")
    task.wait(tunables.cashDwell)
end

local function handleATM(part, prompt)
    C.moveTo(part.Position, true)
    task.wait(0.10)
    if not (prompt.Parent and prompt.Enabled) then
        C.markMemory("ATM", part)
        return
    end
    C.AS.firePromptHoldExact(prompt)
    task.wait(ATM_CASH_SPAWN_WAIT)

    local atmPos = part.Position
    local t0 = tick()
    local lastFireAt = 0
    local firstFireAt = 0
    local pickupRadius = ATM_PICKUP_RADIUS * 2.5

    while tick() - t0 < (tunables.atmDwell + 1.5) do
        local fired = C.fireOwnPrompts(part)
        for _, pr in ipairs(C.promptIndex) do
            if pr.Enabled then
                local bp = promptBasePos(pr)
                if bp and (bp - atmPos).Magnitude <= pickupRadius then
                    C.AS.firePromptFast(pr)
                    fired = fired + 1
                end
            end
        end
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("BasePart") then
                local dn = string.lower(d.Name)
                local dp = d.Parent and string.lower(d.Parent.Name) or ""
                local looksLikeCash = (dn:find("cash", 1, true) or dn:find("money", 1, true)
                    or dn == "part" or dp:find("cash", 1, true) or dp:find("cashspawn", 1, true))
                if looksLikeCash and not isBlacklisted(d) and (d.Position - atmPos).Magnitude <= pickupRadius then
                    local p2 = d:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if p2 and p2.Enabled then
                        C.AS.firePromptFast(p2)
                        fired = fired + 1
                    else
                        local hrp2 = C.AS.getHRP()
                        if hrp2 and firetouchinterest then
                            pcall(function()
                                firetouchinterest(hrp2, d, 0)
                                task.wait(0.02)
                                firetouchinterest(hrp2, d, 1)
                            end)
                            fired = fired + 1
                        end
                    end
                end
            end
        end
        if fired > 0 then
            lastFireAt = tick()
            if firstFireAt == 0 then firstFireAt = tick() end
        end
        if firstFireAt > 0 and (tick() - lastFireAt) > 0.4 then break end
        if firstFireAt == 0 and (tick() - t0) > (tunables.atmDwell + 1.2) then break end
        task.wait(0.08)
    end

    C.markMemory("ATM", part)
    C.markMemory("ATM", prompt)
    sessionStats.recordPickup("ATMs")
end

local function handleCash(part, prompt)
    C.moveTo(part.Position, true)
    task.wait(0.10)
    for _ = 1, 3 do
        C.firePromptsVeryClose(part, 3.5)
        task.wait(0.05)
    end
    C.markMemory("Cash", part)
    C.markMemory("Cash", prompt)
    sessionStats.recordPickup("Cash")
    task.wait(tunables.cashDwell)
end

local function handleDumpster(part, prompt)
    C.moveTo(part.Position, true)
    task.wait(0.10)
    for _ = 1, 2 do
        C.firePromptsVeryClose(part, 2.5)
        task.wait(0.06)
    end
    C.markMemory("Dumpster", part)
    C.markMemory("Dumpster", prompt)
    sessionStats.recordPickup("Dumpsters")

    local remaining = C.getDumpsters()
    if #remaining <= 1 then
        task.wait(0.25)
        dumpsterSellRoutine()
    end
    task.wait(tunables.cashDwell)
end

local function superFarmLoop(myGen)
    superFarmRunning = true
    superFarmLastTick = tick()
    sessionStats.start()

    while state.farms.SuperFarm and state.running do
        superFarmLastTick = tick()
        if failsafeActive or isResetting or detectRagdoll() then task.wait(0.4); continue end
        if myGen ~= teleportSystem.generation then superFarmRunning = false; return end

        if (tick() - lastResetWallclock) >= RESET_WALLCLOCK_INTERVAL then
            triggerReset("wallclock")
            superFarmRunning = false
            return
        end

        local hrp = C.AS.getHRP()
        if not hrp then task.wait(0.25); continue end
        local here = hrp.Position

        -- strict-tier selection: check each tier in order, first non-nil wins
        local pickPart, pickPrompt, pickKind = nil, nil, nil
        for _, tier in ipairs(state.farmOrder) do
            if state.superTargets[tier] then
                local p, pr, k = pickInTier(tier, here)
                if p and pr then
                    pickPart, pickPrompt, pickKind = p, pr, k
                    break
                end
            end
        end

        if not pickPart then
            if state.movement.mode == "Tween" then C.forceIdleUnder() else C.forceIdle() end
            task.wait(SCAN_LIVE_INTERVAL)
            warmCache()
        else
            if not pickPart.Parent or not pickPrompt.Enabled then
                C.markMemory(pickKind, pickPart)
                C.markMemory(pickKind, pickPrompt)
                task.wait(0.05)
            else
                if pickKind == "Registers" then
                    handleRegister(pickPart, pickPrompt)
                elseif pickKind == "ATMs" then
                    handleATM(pickPart, pickPrompt)
                elseif pickKind == "Cash" then
                    handleCash(pickPart, pickPrompt)
                elseif pickKind == "Dumpsters" then
                    handleDumpster(pickPart, pickPrompt)
                end
                C.bumpAction()
                task.wait(0.05)
            end
        end
    end
    superFarmRunning = false
end

startFarmModule = function(name)
    if not state.farms[name] then
        task.spawn(function()
            if state.movement.mode == "Tween" then C.forceIdleUnder() else C.forceIdle() end
        end)
        return
    end

    if name == "SuperFarm" then
        if superFarmRunning and (tick() - superFarmLastTick) < 2 then return end
        local myGen = teleportSystem.generation
        task.spawn(function()
            local ok, err = pcall(superFarmLoop, myGen)
            if not ok then warn("[XENON] SuperFarm: " .. tostring(err)) end
            superFarmRunning = false
        end)
        selectedFarmKey = name
        return
    end

    if name == "BoxesFarm" then
        startBoxesFarm()
        return
    end
end

C.startFarmModule = startFarmModule
C.superFarmRunning = function() return superFarmRunning end

-- ============================================================
-- WATCHDOG (restart stale farm) + MEMORY SWEEP
-- ============================================================
task.spawn(function()
    while state.running do
        task.wait(SUPFERFARM_WATCHDOG_INTERVAL)
        if state.farms.SuperFarm then
            local age = tick() - superFarmLastTick
            if age > 6 and not detectRagdoll() then
                print(string.format("[XENON] watchdog: farm stale (%.1fs)", age))
                superFarmRunning = false
                warmCache()
                startFarmModule("SuperFarm")
            end
        end
    end
end)

task.spawn(function()
    while state.running do
        task.wait(30)
        pcall(sweepMemory)
    end
end)

print("[XENON] ✓ part B done — farm loops ready")
-- XENON v16.0 | Part C: UI (lilac library, red accent) + Farms / Settings / Stats tabs
-- Paste directly under Part B. Same file. Same run.

print("[XENON] part C: building UI")
-- ============================================================
-- DEVICE DETECTION
-- ============================================================
local UserInputService = game:GetService("UserInputService")
local GuiService       = game:GetService("GuiService")
local camera           = workspace.CurrentCamera

local DEVICE = {
    type = "Desktop",       -- Desktop | Mobile | Tablet | Console
    isTouch = UserInputService.TouchEnabled,
    isKeyboard = UserInputService.KeyboardEnabled,
    isGamepad = UserInputService.GamepadEnabled,
    isConsole = false,
    viewportW = 0,
    viewportH = 0,
}

pcall(function()
    if GuiService:IsTenFootInterface() then
        DEVICE.isConsole = true
    end
end)

if DEVICE.isConsole then
    DEVICE.type = "Console"
elseif DEVICE.isTouch and not DEVICE.isKeyboard then
    -- distinguish phone vs tablet by viewport size (phones are short on the short axis)
    local vp = camera and camera.ViewportSize or Vector2.new(800, 600)
    if math.min(vp.X, vp.Y) < 500 then
        DEVICE.type = "Mobile"
    else
        DEVICE.type = "Tablet"
    end
elseif DEVICE.isKeyboard then
    DEVICE.type = "Desktop"
else
    DEVICE.type = "Mobile"
end

-- target window dimensions per device
local DEVICE_PRESET = {
    Desktop = { Width = 740, Height = 640, TabHeight = 38, TabTextSize = 15, ScaleMax = 1.00 },
    Tablet  = { Width = 620, Height = 560, TabHeight = 34, TabTextSize = 14, ScaleMax = 1.10 },
    Mobile  = { Width = 480, Height = 460, TabHeight = 30, TabTextSize = 13, ScaleMax = 1.20 },
    Console = { Width = 640, Height = 540, TabHeight = 34, TabTextSize = 14, ScaleMax = 1.00 },
}

local PRESET = DEVICE_PRESET[DEVICE.type] or DEVICE_PRESET.Desktop
print(string.format("[XENON] device: %s (%dx%d)", DEVICE.type,
    camera and camera.ViewportSize.X or 0,
    camera and camera.ViewportSize.Y or 0))

-- ============================================================
-- UI LIBRARY (recolored to Xenon red)
-- ============================================================
local Library = {}
Library.__index = Library

local CURRENT_FONT_FACE = nil
local DEFAULT_ACCENT = Color3.fromRGB(255, 45, 65)   -- Xenon red

local THEME = {
    WindowBgTop       = Color3.fromRGB(24, 10, 14),
    WindowBgBottom    = Color3.fromRGB(13, 6, 8),
    CardBgTop         = Color3.fromRGB(25, 12, 16),
    CardBgBottom      = Color3.fromRGB(15, 7, 10),
    HeaderTrough      = Color3.fromRGB(16, 8, 11),
    ElementBgTop      = Color3.fromRGB(27, 13, 18),
    ElementBgBottom   = Color3.fromRGB(17, 8, 11),
    BorderMain        = Color3.fromRGB(215, 40, 55),
    BorderCard        = Color3.fromRGB(72, 22, 32),
    BorderElement     = Color3.fromRGB(88, 28, 40),
    BorderTabActive   = Color3.fromRGB(155, 45, 65),
    AccentLilacLight  = Color3.fromRGB(255, 45, 65),
    AccentLilacMid    = Color3.fromRGB(210, 0, 30),
    AccentLilacDeep   = Color3.fromRGB(160, 0, 25),
    SliderFillLeft    = Color3.fromRGB(255, 45, 65),
    SliderFillRight   = Color3.fromRGB(210, 0, 30),
    DropListTop       = Color3.fromRGB(48, 16, 22),
    DropListMid       = Color3.fromRGB(32, 10, 16),
    DropListBottom    = Color3.fromRGB(19, 6, 10),
    TextSelectedWhite = Color3.fromRGB(255, 255, 255),
    TextPrimary       = Color3.fromRGB(245, 235, 237),
    TextSecondary     = Color3.fromRGB(185, 150, 158),
    TextMuted         = Color3.fromRGB(135, 105, 112),
}

local ThemedRegistry = {
    WindowGradients       = {},
    CardGradients         = {},
    ElementGradients      = {},
    SubTabActiveGradients = {},
    TabActiveGradients    = {},
    AccentLineGradients   = {},
    SliderGradients       = {},
    DropListGradients     = {},
    MainStrokes           = {},
    CardStrokes           = {},
    ElementStrokes        = {},
    TabActiveStrokes      = {},
    AccentHighlights      = {},
    AccentTexts           = {},
    AccentImages          = {},
    Scrollbars            = {},
    ToggleCheckboxes      = {},
    PrimaryTexts          = {},
    SecondaryTexts        = {},
    MutedTexts            = {},
    DropdownLabels        = {},
}

local activeDropdownClose = nil
local activeSliderBar     = nil
local activeSliderInput   = nil

local function applyFontToObject(obj)
    if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then return end
    if CURRENT_FONT_FACE then
        pcall(function() obj.FontFace = CURRENT_FONT_FACE end)
    else
        pcall(function()
            if obj.Font == Enum.Font.SourceSansBold or obj.Font == Enum.Font.GothamBold
                or obj.Font == Enum.Font.RobotoCondensed or obj.Font == Enum.Font.ArialBold then
                obj.Font = FONT_BOLD
            else
                obj.Font = FONT
            end
        end)
    end
end

local function enableDrag(handle, targetFrame)
    local dragging, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
end

function Library:CreateWindow(config)
    config = config or {}
    local titleName       = config.Name or config.Title or "Xenon"
    local WIN_WIDTH       = tonumber(config.Width)        or 740
    local WIN_HEIGHT      = tonumber(config.Height)       or 640
    local TAB_HEIGHT      = tonumber(config.TabHeight)    or 38
    local TAB_TEXT_SIZE   = tonumber(config.TabTextSize)  or 15
    local SUB_HEADER_HEIGHT = tonumber(config.SubHeaderHeight) or 44
    local EDGE_PAD        = 14

    local TABS_Y, SUBHEADER_Y, CONTENT_Y
    local function computeLayout()
        TABS_Y      = 28
        SUBHEADER_Y = TABS_Y + TAB_HEIGHT + 6
        CONTENT_Y   = SUBHEADER_Y + SUB_HEADER_HEIGHT + 8
    end
    computeLayout()

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = titleName
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.DisplayOrder = 2147483647
    pcall(function() ScreenGui.Parent = (gethui and gethui()) or CoreGui end)
    if not ScreenGui.Parent then
        ScreenGui.Parent = localPlayer:WaitForChild("PlayerGui")
    end

    ScreenGui.DescendantAdded:Connect(function(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            applyFontToObject(obj)
            task.defer(function()
                if obj and obj.Parent then applyFontToObject(obj) end
            end)
        end
    end)

    local ConfigFeatureEntries = {}

    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    MainFrame.Size = UDim2.new(0, WIN_WIDTH, 0, WIN_HEIGHT)
    MainFrame.Position = UDim2.new(0.5, 0, 0.42, 0)
    MainFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    MainFrame.BorderSizePixel = 0
    MainFrame.ClipsDescendants = false
    MainFrame.ZIndex = 10
    MainFrame.Parent = ScreenGui
    enableDrag(MainFrame, MainFrame)

    local mainGradient = Instance.new("UIGradient")
    mainGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, THEME.WindowBgTop),
        ColorSequenceKeypoint.new(1, THEME.WindowBgBottom),
    })
    mainGradient.Rotation = 90
    mainGradient.Parent = MainFrame
    table.insert(ThemedRegistry.WindowGradients, mainGradient)

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = THEME.BorderMain
    MainStroke.Thickness = 1.4
    MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    MainStroke.Parent = MainFrame
    table.insert(ThemedRegistry.MainStrokes, MainStroke)

    local UiScale = Instance.new("UIScale")
    UiScale.Parent = MainFrame

    local function updateScale()
    local camera = workspace.CurrentCamera
    if camera then
        local vp = camera.ViewportSize
        local scaleX = (vp.X - 16) / WIN_WIDTH
        local scaleY = (vp.Y - 16) / WIN_HEIGHT
        UiScale.Scale = math.clamp(math.min(scaleX, scaleY, 1.25), 0.50, 1.35)
        end
    end
    updateScale()
    if workspace.CurrentCamera then
        workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end

    local TopTitle = Instance.new("TextLabel")
    TopTitle.Text = titleName
    TopTitle.Font = FONT
    TopTitle.TextSize = 14
    TopTitle.TextColor3 = THEME.TextSecondary
    TopTitle.TextXAlignment = Enum.TextXAlignment.Left
    TopTitle.TextYAlignment = Enum.TextYAlignment.Center
    TopTitle.BackgroundTransparency = 1
    TopTitle.Position = UDim2.new(0, EDGE_PAD, 0, 8)
    TopTitle.Size = UDim2.new(1, -(EDGE_PAD * 2), 0, 16)
    TopTitle.ZIndex = 5
    TopTitle.Parent = MainFrame
    enableDrag(TopTitle, MainFrame)
    table.insert(ThemedRegistry.SecondaryTexts, TopTitle)

    local TabsHolder = Instance.new("Frame")
    TabsHolder.BackgroundTransparency = 1
    TabsHolder.Position = UDim2.new(0, EDGE_PAD, 0, TABS_Y)
    TabsHolder.Size = UDim2.new(1, -(EDGE_PAD * 2), 0, TAB_HEIGHT)
    TabsHolder.Parent = MainFrame

    local TabsLayout = Instance.new("UIListLayout")
    TabsLayout.FillDirection = Enum.FillDirection.Horizontal
    TabsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    TabsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    TabsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TabsLayout.Padding = UDim.new(0, 4)
    TabsLayout.Parent = TabsHolder

    local SubHeaderBar = Instance.new("Frame")
    SubHeaderBar.BackgroundColor3 = Color3.fromRGB(15, 11, 14)
    SubHeaderBar.BorderSizePixel = 0
    SubHeaderBar.Position = UDim2.new(0, EDGE_PAD, 0, SUBHEADER_Y)
    SubHeaderBar.Size = UDim2.new(1, -(EDGE_PAD * 2), 0, SUB_HEADER_HEIGHT)
    SubHeaderBar.ClipsDescendants = true
    SubHeaderBar.Parent = MainFrame

    local subBarGrad = Instance.new("UIGradient")
    subBarGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, THEME.ElementBgTop),
        ColorSequenceKeypoint.new(1, THEME.ElementBgBottom),
    })
    subBarGrad.Rotation = 90
    subBarGrad.Parent = SubHeaderBar
    table.insert(ThemedRegistry.ElementGradients, subBarGrad)

    local subBarStroke = Instance.new("UIStroke")
    subBarStroke.Color = THEME.BorderCard
    subBarStroke.Thickness = 1
    subBarStroke.Parent = SubHeaderBar
    table.insert(ThemedRegistry.CardStrokes, subBarStroke)

    -- subtab bar reused for each main tab's optional subtabs
    local SubTab1Btn = Instance.new("TextButton")
    SubTab1Btn.Size = UDim2.new(1, -4, 1, -6)
    SubTab1Btn.Position = UDim2.new(0, 2, 0, 3)
    SubTab1Btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SubTab1Btn.BorderSizePixel = 0
    SubTab1Btn.Text = ""
    SubTab1Btn.AutoButtonColor = false
    SubTab1Btn.ClipsDescendants = true
    SubTab1Btn.Parent = SubHeaderBar

    local subTab1BaseGrad = Instance.new("UIGradient")
    subTab1BaseGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, THEME.CardBgTop),
        ColorSequenceKeypoint.new(1, THEME.CardBgBottom),
    })
    subTab1BaseGrad.Rotation = 90
    subTab1BaseGrad.Parent = SubTab1Btn
    table.insert(ThemedRegistry.CardGradients, subTab1BaseGrad)

    local subTab1Label = Instance.new("TextLabel")
    subTab1Label.Text = "❖"
    subTab1Label.Font = FONT_BOLD
    subTab1Label.TextSize = 22
    subTab1Label.TextColor3 = THEME.AccentLilacLight
    subTab1Label.BackgroundTransparency = 1
    subTab1Label.AnchorPoint = Vector2.new(0.5, 0.5)
    subTab1Label.Position = UDim2.new(0.5, 0, 0.5, 0)
    subTab1Label.Size = UDim2.new(1, 0, 1, 0)
    subTab1Label.ZIndex = 4
    subTab1Label.Parent = SubTab1Btn

    local SubTab2Btn = Instance.new("TextButton")
    SubTab2Btn.Size = UDim2.new(0.5, -3, 1, -6)
    SubTab2Btn.Position = UDim2.new(0.5, 1, 0, 3)
    SubTab2Btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SubTab2Btn.BorderSizePixel = 0
    SubTab2Btn.Text = ""
    SubTab2Btn.AutoButtonColor = false
    SubTab2Btn.ClipsDescendants = true
    SubTab2Btn.Visible = false
    SubTab2Btn.Parent = SubHeaderBar

    local subTab2BaseGrad = Instance.new("UIGradient")
    subTab2BaseGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, THEME.CardBgTop),
        ColorSequenceKeypoint.new(1, THEME.CardBgBottom),
    })
    subTab2BaseGrad.Rotation = 90
    subTab2BaseGrad.Parent = SubTab2Btn
    table.insert(ThemedRegistry.CardGradients, subTab2BaseGrad)

    local subTab2Label = Instance.new("TextLabel")
    subTab2Label.Text = "☁"
    subTab2Label.Font = FONT_BOLD
    subTab2Label.TextSize = 22
    subTab2Label.TextColor3 = THEME.TextSecondary
    subTab2Label.BackgroundTransparency = 1
    subTab2Label.AnchorPoint = Vector2.new(0.5, 0.5)
    subTab2Label.Position = UDim2.new(0.5, 0, 0.5, 0)
    subTab2Label.Size = UDim2.new(1, 0, 1, 0)
    subTab2Label.ZIndex = 4
    subTab2Label.Parent = SubTab2Btn

    local ContentArea = Instance.new("Frame")
    ContentArea.BackgroundTransparency = 1
    ContentArea.Position = UDim2.new(0, EDGE_PAD, 0, CONTENT_Y)
    ContentArea.Size = UDim2.new(1, -(EDGE_PAD * 2), 0, WIN_HEIGHT - CONTENT_Y - EDGE_PAD)
    ContentArea.ClipsDescendants = false
    ContentArea.Parent = MainFrame

    local currentMainTab = nil
    local currentSubIndex = 1
    local TabButtons  = {}
    local TabPages    = {}
    local TabSubConfig = {}
    local savedSubTabs = {}

    local function switchSubTab(subIndex)
        if activeDropdownClose then activeDropdownClose() end
        currentSubIndex = subIndex
        savedSubTabs[currentMainTab] = subIndex

        local cfg = TabSubConfig[currentMainTab] or {}
        local item1 = cfg[1]
        local item2 = cfg[2]

        if item1 and item1.page then item1.page.Visible = (subIndex == 1) end
        if item2 and item2.page then item2.page.Visible = (subIndex == 2) end

        local isFirst = (subIndex == 1)
        subTab1Label.TextColor3 = isFirst and THEME.AccentLilacLight or THEME.TextSecondary
        subTab2Label.TextColor3 = (not isFirst) and THEME.AccentLilacLight or THEME.TextSecondary
    end

    SubTab1Btn.MouseButton1Click:Connect(function() switchSubTab(1) end)
    SubTab2Btn.MouseButton1Click:Connect(function()
        local cfg = TabSubConfig[currentMainTab] or {}
        if #cfg > 1 then switchSubTab(2) end
    end)

    local function updateSubTabsForMainTab(mainTabName)
        currentMainTab = mainTabName
        local cfg = TabSubConfig[mainTabName] or {}
        local subCount = #cfg

        if subCount <= 1 then
            SubTab2Btn.Visible = false
            SubTab1Btn.Size = UDim2.new(1, -4, 1, -6)
            SubTab1Btn.Position = UDim2.new(0, 2, 0, 3)
            if cfg[1] then
                subTab1Label.Text = cfg[1].iconText or "❖"
            else
                subTab1Label.Text = "❖"
            end
            switchSubTab(1)
        else
            SubTab2Btn.Visible = true
            SubTab1Btn.Size = UDim2.new(0.5, -3, 1, -6)
            SubTab1Btn.Position = UDim2.new(0, 2, 0, 3)
            SubTab2Btn.Size = UDim2.new(0.5, -3, 1, -6)
            SubTab2Btn.Position = UDim2.new(0.5, 1, 0, 3)
            subTab1Label.Text = cfg[1].iconText or "❖"
            subTab2Label.Text = cfg[2].iconText or "☁"
            switchSubTab(savedSubTabs[mainTabName] or 1)
        end
    end

    local function switchTab(targetName)
        if activeDropdownClose then activeDropdownClose() end
        for name, page in pairs(TabPages) do
            page.Visible = (name == targetName)
        end
        for name, data in pairs(TabButtons) do
            local isActive = (name == targetName)
            data.Stroke.Color = isActive and THEME.BorderTabActive or THEME.BorderCard
            data.Label.TextColor3 = isActive and THEME.TextPrimary or THEME.TextSecondary
        end
        updateSubTabsForMainTab(targetName)
    end

    -- ========================================================
    -- TAB BUILDER
    -- ========================================================
    local function makeTab(tabName, tabIconText)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 140, 1, 0)
        btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.ClipsDescendants = true
        btn.Parent = TabsHolder

        local btnGrad = Instance.new("UIGradient")
        btnGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.CardBgTop),
            ColorSequenceKeypoint.new(1, THEME.CardBgBottom),
        })
        btnGrad.Rotation = 90
        btnGrad.Parent = btn
        table.insert(ThemedRegistry.CardGradients, btnGrad)

        local btnStroke = Instance.new("UIStroke")
        btnStroke.Color = THEME.BorderCard
        btnStroke.Thickness = 1
        btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        btnStroke.Parent = btn

        local lbl = Instance.new("TextLabel")
        lbl.Text = (tabIconText and (tabIconText .. "  ") or "") .. tabName
        lbl.Font = FONT_BOLD
        lbl.TextSize = TAB_TEXT_SIZE
        lbl.TextColor3 = THEME.TextSecondary
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.ZIndex = 2
        lbl.Parent = btn

        local page = Instance.new("Frame")
        page.BackgroundTransparency = 1
        page.Size = UDim2.new(1, 0, 1, 0)
        page.Visible = false
        page.Parent = ContentArea

        TabButtons[tabName] = { Btn = btn, Stroke = btnStroke, Label = lbl }
        TabPages[tabName]   = page
        TabSubConfig[tabName] = {}

        btn.MouseButton1Click:Connect(function() switchTab(tabName) end)

        return {
            Page = page,
            SetSubtabs = function(items)
                TabSubConfig[tabName] = items
            end,
        }
    end

    -- ========================================================
    -- ROW BUILDERS (cards, toggles, sliders, dropdowns, buttons)
    -- ========================================================
    local function createSectionCard(parent, title, sizeY, layoutOrder)
        local card = Instance.new("Frame")
        card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        card.BorderSizePixel = 0
        card.Size = UDim2.new(1, 0, 0, sizeY or 40)
        card.LayoutOrder = layoutOrder or 0
        card.ClipsDescendants = false
        card.Parent = parent

        local cardGrad = Instance.new("UIGradient")
        cardGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.CardBgTop),
            ColorSequenceKeypoint.new(1, THEME.CardBgBottom),
        })
        cardGrad.Rotation = 90
        cardGrad.Parent = card
        table.insert(ThemedRegistry.CardGradients, cardGrad)

        local stroke = Instance.new("UIStroke")
        stroke.Color = THEME.BorderCard
        stroke.Thickness = 1
        stroke.Parent = card
        table.insert(ThemedRegistry.CardStrokes, stroke)

        local topLine = Instance.new("Frame")
        topLine.BorderSizePixel = 0
        topLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        topLine.Size = UDim2.new(1, 0, 0, 1)
        topLine.Parent = card

        local lineGrad = Instance.new("UIGradient")
        lineGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.AccentLilacLight),
            ColorSequenceKeypoint.new(0.65, THEME.AccentLilacLight),
            ColorSequenceKeypoint.new(1, THEME.AccentLilacDeep),
        })
        lineGrad.Parent = topLine

        local titleLabel = Instance.new("TextLabel")
        titleLabel.Text = title
        titleLabel.Font = FONT_BOLD
        titleLabel.TextSize = 14
        titleLabel.TextColor3 = THEME.TextPrimary
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.TextYAlignment = Enum.TextYAlignment.Center
        titleLabel.BackgroundTransparency = 1
        titleLabel.Position = UDim2.new(0, 10, 0, 4)
        titleLabel.Size = UDim2.new(1, -20, 0, 18)
        titleLabel.ZIndex = 3
        titleLabel.Parent = card
        table.insert(ThemedRegistry.PrimaryTexts, titleLabel)

        local container = Instance.new("Frame")
        container.BackgroundTransparency = 1
        container.Position = UDim2.new(0, 10, 0, 24)
        container.Size = UDim2.new(1, -20, 0, 0)
        container.ClipsDescendants = false
        container.Parent = card

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 4)
        layout.Parent = container

        local function updateCardSize()
            local h = layout.AbsoluteContentSize.Y
            if h > 0 then
                container.Size = UDim2.new(1, -20, 0, h)
                card.Size = UDim2.new(1, 0, 0, h + 32)
            end
        end
        layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCardSize)
        task.defer(updateCardSize)

        return card, container
    end

    local function createToggle(parent, text, defaultVal, callback, flag)
        flag = flag or text
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 22)
        row.BackgroundTransparency = 1
        row.Parent = parent

        local toggleBtn = Instance.new("TextButton")
        toggleBtn.Size = UDim2.new(1, 0, 1, 0)
        toggleBtn.BackgroundTransparency = 1
        toggleBtn.Text = ""
        toggleBtn.AutoButtonColor = false
        toggleBtn.Parent = row

        local box = Instance.new("Frame")
        box.Size = UDim2.new(0, 13, 0, 13)
        box.Position = UDim2.new(0, 0, 0.5, -6)
        box.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        box.BorderSizePixel = 0
        box.Parent = toggleBtn

        local boxGrad = Instance.new("UIGradient")
        boxGrad.Rotation = 90
        boxGrad.Parent = box

        local boxStroke = Instance.new("UIStroke")
        boxStroke.Color = THEME.BorderElement
        boxStroke.Thickness = 1
        boxStroke.Parent = box
        table.insert(ThemedRegistry.ElementStrokes, boxStroke)

        local label = Instance.new("TextLabel")
        label.Text = text
        label.Font = FONT
        label.TextSize = 14
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, 22, 0, 0)
        label.Size = UDim2.new(1, -22, 1, 0)
        label.Parent = toggleBtn

        local s = defaultVal == true
        local function update()
            if s then
                boxGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, THEME.AccentLilacLight),
                    ColorSequenceKeypoint.new(1, THEME.AccentLilacDeep),
                })
                label.TextColor3 = THEME.TextPrimary
            else
                boxGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, THEME.ElementBgTop),
                    ColorSequenceKeypoint.new(1, THEME.ElementBgBottom),
                })
                label.TextColor3 = THEME.TextSecondary
            end
        end
        update()
        table.insert(ThemedRegistry.ToggleCheckboxes, update)

        toggleBtn.MouseButton1Click:Connect(function()
            if activeDropdownClose then activeDropdownClose() end
            s = not s
            update()
            if callback then callback(s) end
        end)

        ConfigFeatureEntries[flag] = {
            Get = function() return s end,
            Set = function(v)
                s = (v == true)
                update()
                if callback then callback(s) end
            end,
        }

        return { Set = function(v) ConfigFeatureEntries[flag].Set(v) end, Get = function() return s end }
    end

    local function createCompactSlider(parent, labelText, defaultVal, minVal, maxVal, callback, flag, precise)
        flag = flag or labelText
        precise = precise or 0

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 30)
        row.BackgroundTransparency = 1
        row.Parent = parent

        local label = Instance.new("TextLabel")
        label.Text = labelText
        label.Font = FONT
        label.TextSize = 13
        label.TextColor3 = THEME.TextSecondary
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 0, 14)
        label.Parent = row
        table.insert(ThemedRegistry.SecondaryTexts, label)

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, 0, 0, 10)
        bar.Position = UDim2.new(0, 0, 0, 18)
        bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        bar.BorderSizePixel = 0
        bar.ClipsDescendants = true
        bar.Parent = row

        local barGrad = Instance.new("UIGradient")
        barGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.ElementBgTop),
            ColorSequenceKeypoint.new(1, THEME.ElementBgBottom),
        })
        barGrad.Rotation = 90
        barGrad.Parent = bar
        table.insert(ThemedRegistry.ElementGradients, barGrad)

        local currentVal = defaultVal
        local initPct = math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(initPct, 0, 1, 0)
        fill.BackgroundColor3 = THEME.AccentLilacLight
        fill.BorderSizePixel = 0
        fill.Parent = bar

        local fillGrad = Instance.new("UIGradient")
        fillGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.SliderFillLeft),
            ColorSequenceKeypoint.new(1, THEME.SliderFillRight),
        })
        fillGrad.Parent = fill
        table.insert(ThemedRegistry.SliderGradients, fillGrad)

        local valLabel = Instance.new("TextLabel")
        valLabel.Text = (precise > 0) and string.format("%." .. precise .. "f", defaultVal)
            or tostring(math.floor(defaultVal))
        valLabel.Font = FONT
        valLabel.TextSize = 10
        valLabel.TextColor3 = THEME.TextPrimary
        valLabel.BackgroundTransparency = 1
        valLabel.Size = UDim2.new(1, 0, 1, 0)
        valLabel.ZIndex = 5
        valLabel.Parent = bar

        local isSliding = false
        local function updateSlider(input)
            local relX = math.clamp(input.Position.X - bar.AbsolutePosition.X, 0, bar.AbsoluteSize.X)
            local pct = math.clamp(relX / bar.AbsoluteSize.X, 0, 1)
            local raw = minVal + (maxVal - minVal) * pct
            if precise > 0 then
                local f = 10 ^ precise
                currentVal = math.round(raw * f) / f
                valLabel.Text = string.format("%." .. precise .. "f", currentVal)
            else
                currentVal = math.floor(raw)
                valLabel.Text = tostring(currentVal)
            end
            fill.Size = UDim2.new(pct, 0, 1, 0)
            if callback then callback(currentVal) end
        end

        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                isSliding = true
                activeSliderBar = bar
                activeSliderInput = input
                updateSlider(input)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if isSliding and (input == activeSliderInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
                isSliding = false
                if activeSliderBar == bar then
                    activeSliderBar = nil
                    activeSliderInput = nil
                end
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if isSliding and activeSliderBar == bar
                and (input == activeSliderInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
                updateSlider(input)
            end
        end)

        ConfigFeatureEntries[flag] = {
            Get = function() return currentVal end,
            Set = function(v)
                if type(v) == "number" then
                    currentVal = math.clamp(v, minVal, maxVal)
                    local pct = (currentVal - minVal) / (maxVal - minVal)
                    fill.Size = UDim2.new(pct, 0, 1, 0)
                    valLabel.Text = (precise > 0) and string.format("%." .. precise .. "f", currentVal)
                        or tostring(math.floor(currentVal))
                    if callback then callback(currentVal) end
                end
            end,
        }

        return { Set = function(v) ConfigFeatureEntries[flag].Set(v) end, Get = function() return currentVal end }
    end

    local function createDropdown(parent, title, defaultVal, options, onSelected, flag)
        flag = flag or title
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 44)
        row.BackgroundTransparency = 1
        row.ZIndex = 10
        row.Parent = parent

        local titleLabel = Instance.new("TextLabel")
        titleLabel.Text = title
        titleLabel.Font = FONT
        titleLabel.TextSize = 13
        titleLabel.TextColor3 = THEME.TextSecondary
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.BackgroundTransparency = 1
        titleLabel.Size = UDim2.new(1, 0, 0, 14)
        titleLabel.Parent = row
        table.insert(ThemedRegistry.SecondaryTexts, titleLabel)

        local box = Instance.new("TextButton")
        box.Size = UDim2.new(1, 0, 0, 22)
        box.Position = UDim2.new(0, 0, 0, 18)
        box.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        box.BorderSizePixel = 0
        box.Text = ""
        box.AutoButtonColor = false
        box.ZIndex = 11
        box.ClipsDescendants = false
        box.Parent = row

        local boxGrad = Instance.new("UIGradient")
        boxGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.ElementBgTop),
            ColorSequenceKeypoint.new(1, THEME.ElementBgBottom),
        })
        boxGrad.Rotation = 90
        boxGrad.Parent = box
        table.insert(ThemedRegistry.ElementGradients, boxGrad)

        local boxStroke = Instance.new("UIStroke")
        boxStroke.Color = THEME.BorderElement
        boxStroke.Thickness = 1
        boxStroke.Parent = box
        table.insert(ThemedRegistry.ElementStrokes, boxStroke)

        local valLabel = Instance.new("TextLabel")
        valLabel.Text = defaultVal
        valLabel.Font = FONT
        valLabel.TextSize = 13
        valLabel.TextColor3 = THEME.TextPrimary
        valLabel.TextXAlignment = Enum.TextXAlignment.Left
        valLabel.BackgroundTransparency = 1
        valLabel.Position = UDim2.new(0, 7, 0, 0)
        valLabel.Size = UDim2.new(1, -26, 1, 0)
        valLabel.ZIndex = 12
        valLabel.Parent = box
        table.insert(ThemedRegistry.PrimaryTexts, valLabel)

        local plus = Instance.new("TextLabel")
        plus.Text = "+"
        plus.Font = FONT
        plus.TextSize = 15
        plus.TextColor3 = THEME.TextSecondary
        plus.BackgroundTransparency = 1
        plus.Position = UDim2.new(1, -18, 0, 0)
        plus.Size = UDim2.new(0, 14, 1, 0)
        plus.ZIndex = 12
        plus.Parent = box

        local optionHeight = 22
        local fullHeight = (#options * optionHeight) + 4

        local listFrame = Instance.new("Frame")
        listFrame.Size = UDim2.new(1, 0, 0, 0)
        listFrame.Position = UDim2.new(0, 0, 1, 3)
        listFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        listFrame.BorderSizePixel = 0
        listFrame.ClipsDescendants = true
        listFrame.Visible = false
        listFrame.ZIndex = 80
        listFrame.Parent = box

        local listGrad = Instance.new("UIGradient")
        listGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.DropListTop),
            ColorSequenceKeypoint.new(0.45, THEME.DropListMid),
            ColorSequenceKeypoint.new(1, THEME.DropListBottom),
        })
        listGrad.Rotation = 90
        listGrad.Parent = listFrame
        table.insert(ThemedRegistry.DropListGradients, listGrad)

        local listStroke = Instance.new("UIStroke")
        listStroke.Color = THEME.BorderCard
        listStroke.Thickness = 1
        listStroke.Parent = listFrame
        table.insert(ThemedRegistry.CardStrokes, listStroke)

        local listLayout = Instance.new("UIListLayout")
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding = UDim.new(0, 1)
        listLayout.Parent = listFrame

        local isOpen = false
        local function closeDropdown()
            if not isOpen then return end
            isOpen = false
            TweenService:Create(plus, TweenInfo.new(0.2), {Rotation = 0}):Play()
            local t = TweenService:Create(listFrame, TweenInfo.new(0.18), {Size = UDim2.new(1, 0, 0, 0)})
            t:Play()
            t.Completed:Connect(function()
                if not isOpen then listFrame.Visible = false end
            end)
            if activeDropdownClose == closeDropdown then activeDropdownClose = nil end
        end
        local function openDropdown()
            if activeDropdownClose and activeDropdownClose ~= closeDropdown then activeDropdownClose() end
            isOpen = true
            activeDropdownClose = closeDropdown
            listFrame.Visible = true
            TweenService:Create(plus, TweenInfo.new(0.2), {Rotation = 45}):Play()
            TweenService:Create(listFrame, TweenInfo.new(0.22), {Size = UDim2.new(1, 0, 0, fullHeight)}):Play()
        end
        box.MouseButton1Click:Connect(function()
            if isOpen then closeDropdown() else openDropdown() end
        end)

        for idx, optText in ipairs(options) do
            local optBtn = Instance.new("TextButton")
            optBtn.Size = UDim2.new(1, 0, 0, optionHeight)
            optBtn.BackgroundTransparency = 1
            optBtn.Text = ""
            optBtn.AutoButtonColor = false
            optBtn.LayoutOrder = idx
            optBtn.ZIndex = 81
            optBtn.Parent = listFrame

            local optLabel = Instance.new("TextLabel")
            optLabel.Text = optText
            optLabel.Font = FONT
            optLabel.TextSize = 13
            optLabel.TextColor3 = (optText == defaultVal and THEME.TextSelectedWhite) or THEME.TextMuted
            optLabel.TextXAlignment = Enum.TextXAlignment.Left
            optLabel.BackgroundTransparency = 1
            optLabel.Position = UDim2.new(0, 9, 0, 0)
            optLabel.Size = UDim2.new(1, -18, 1, 0)
            optLabel.ZIndex = 82
            optLabel.Parent = optBtn

            optBtn.MouseButton1Click:Connect(function()
                valLabel.Text = optText
                for _, ch in ipairs(listFrame:GetChildren()) do
                    if ch:IsA("TextButton") then
                        local l = ch:FindFirstChildOfClass("TextLabel")
                        if l then l.TextColor3 = (l.Text == optText and THEME.TextSelectedWhite) or THEME.TextMuted end
                    end
                end
                closeDropdown()
                if onSelected then onSelected(optText) end
            end)
        end

        ConfigFeatureEntries[flag] = {
            Get = function() return valLabel.Text end,
            Set = function(v)
                if table.find(options, v) then
                    valLabel.Text = v
                    if onSelected then onSelected(v) end
                end
            end,
        }

        return { Set = function(v) ConfigFeatureEntries[flag].Set(v) end, Get = function() return valLabel.Text end }
    end

    local function createActionButton(parent, text, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 24)
        btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = parent

        local btnGrad = Instance.new("UIGradient")
        btnGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.ElementBgTop),
            ColorSequenceKeypoint.new(1, THEME.ElementBgBottom),
        })
        btnGrad.Rotation = 90
        btnGrad.Parent = btn
        table.insert(ThemedRegistry.ElementGradients, btnGrad)

        local btnStroke = Instance.new("UIStroke")
        btnStroke.Color = THEME.BorderElement
        btnStroke.Thickness = 1
        btnStroke.Parent = btn
        table.insert(ThemedRegistry.ElementStrokes, btnStroke)

        local btnLabel = Instance.new("TextLabel")
        btnLabel.Text = text
        btnLabel.Font = FONT_BOLD
        btnLabel.TextSize = 13
        btnLabel.TextColor3 = THEME.TextPrimary
        btnLabel.BackgroundTransparency = 1
        btnLabel.Size = UDim2.new(1, 0, 1, 0)
        btnLabel.ZIndex = 2
        btnLabel.Parent = btn
        table.insert(ThemedRegistry.PrimaryTexts, btnLabel)

        btn.MouseEnter:Connect(function()
            TweenService:Create(btnStroke, TweenInfo.new(0.15), {Color = THEME.AccentLilacLight}):Play()
            TweenService:Create(btnLabel, TweenInfo.new(0.15), {TextColor3 = THEME.AccentLilacLight}):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btnStroke, TweenInfo.new(0.15), {Color = THEME.BorderElement}):Play()
            TweenService:Create(btnLabel, TweenInfo.new(0.15), {TextColor3 = THEME.TextPrimary}):Play()
        end)
        btn.MouseButton1Click:Connect(function()
            if activeDropdownClose then activeDropdownClose() end
            if callback then callback() end
        end)

        return btn
    end

    local function createLabelRow(parent, text, color)
        local lbl = Instance.new("TextLabel")
        lbl.Text = text
        lbl.Font = FONT
        lbl.TextSize = 13
        lbl.TextColor3 = color or THEME.TextPrimary
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextYAlignment = Enum.TextYAlignment.Center
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, 0, 0, 20)
        lbl.Parent = parent
        table.insert(ThemedRegistry.PrimaryTexts, lbl)
        return {
            SetText = function(t) lbl.Text = t end,
            Label = lbl,
        }
    end

    -- ========================================================
    -- BUILD THE THREE TABS
    -- ========================================================
    local FarmsTab    = makeTab("Farms", "⚡")
    local SettingsTab = makeTab("Settings", "⚙")
    local StatsTab    = makeTab("Stats", "▤")

    local function makeColumn(parent)
        local col = Instance.new("ScrollingFrame")
        col.BackgroundTransparency = 1
        col.Size = UDim2.new(1, 0, 1, 0)
        col.BorderSizePixel = 0
        col.ScrollBarThickness = 3
        col.ScrollBarImageColor3 = THEME.AccentLilacLight
        col.ScrollBarImageTransparency = 0.3
        col.CanvasSize = UDim2.new(0, 0, 0, 0)
        col.AutomaticCanvasSize = Enum.AutomaticSize.Y
        col.ScrollingDirection = Enum.ScrollingDirection.Y
        col.ClipsDescendants = true
        col.Parent = parent
        table.insert(ThemedRegistry.Scrollbars, col)

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 8)
        layout.Parent = col

        local pad = Instance.new("UIPadding")
        pad.PaddingRight = UDim.new(0, 6)
        pad.Parent = col

        return col
    end

    -- ----- FARMS TAB -----
    local farmsCol = makeColumn(FarmsTab.Page)
    local farmCard, farmBody = createSectionCard(farmsCol, "Super Farm (hierarchical)", 0, 1)
    createToggle(farmBody, "Enable Super Farm", state.farms.SuperFarm, function(v)
        state.farms.SuperFarm = v
        XenonConfig.markDirty()
        if v then
            C.startFarmModule("SuperFarm")
            sessionStats.start()
        else
            selectedFarmKey = nil
            if state.movement.mode == "Tween" then C.forceIdleUnder() else C.forceIdle() end
            sessionStats.stop()
        end
    end, "SuperFarm")

    local targetCard, targetBody = createSectionCard(farmsCol, "Targets (priority order)", 0, 2)
    createToggle(targetBody, "1. Registers", state.superTargets.Registers, function(v)
        state.superTargets.Registers = v; XenonConfig.markDirty()
    end, "T_Registers")
    createToggle(targetBody, "2. ATMs", state.superTargets.ATMs, function(v)
        state.superTargets.ATMs = v; XenonConfig.markDirty()
    end, "T_ATMs")
    createToggle(targetBody, "3. Cash", state.superTargets.Cash, function(v)
        state.superTargets.Cash = v; XenonConfig.markDirty()
    end, "T_Cash")
    createToggle(targetBody, "4. Dumpsters", state.superTargets.Dumpsters, function(v)
        state.superTargets.Dumpsters = v; XenonConfig.markDirty()
    end, "T_Dumpsters")

    local moveCard, moveBody = createSectionCard(farmsCol, "Movement & Resets", 0, 3)
    createDropdown(moveBody, "Movement Mode", state.movement.mode, { "TP", "Tween" }, function(v)
        state.movement.mode = v
        XenonConfig.markDirty()
    end, "MoveMode")
    createActionButton(moveBody, "Force Reset Character", function()
        C.forceResetCharacter()
    end)

    local jobCard, jobBody = createSectionCard(farmsCol, "Jobs", 0, 4)
    createToggle(jobBody, "Boxes Farm", state.farms.BoxesFarm, function(v)
        if v then C.startBoxesFarm() else C.stopBoxesFarm() end
    end, "BoxesFarm")
    createActionButton(jobBody, "Sell Items (Pawn Shop)", function()
        C.moveTo(C.PAWN_SHOP, false)
    end)

    -- ----- SETTINGS TAB -----
    local setCol = makeColumn(SettingsTab.Page)
    local protCard, protBody = createSectionCard(setCol, "Protection", 0, 1)
    createToggle(protBody, "Anti-Admin (auto hop)", state.protection.AntiAdmin, function(v)
        state.protection.AntiAdmin = v
        antiAdmin.enabled = v
        XenonConfig.markDirty()
    end, "Prot_AntiAdmin")
    createToggle(protBody, "Damage Failsafe", state.protection.DamageFailsafe, function(v)
        state.protection.DamageFailsafe = v; XenonConfig.markDirty()
    end, "Prot_Failsafe")
    createToggle(protBody, "Anti-AFK", state.protection.AntiAFK, function(v)
        state.protection.AntiAFK = v
        if v then C.antiAFKEnable() else C.antiAFKDisable() end
        XenonConfig.markDirty()
    end, "Prot_AntiAFK")
    createToggle(protBody, "FPS Boost", state.protection.FPSBoost, function(v)
        state.protection.FPSBoost = v
        if v then C.fpsBoostEnable() else C.fpsBoostDisable() end
        XenonConfig.markDirty()
    end, "Prot_FPS")
    createToggle(protBody, "Low GFX", state.protection.LowGFX, function(v)
        state.protection.LowGFX = v
        if v then C.lowGfxEnable() else C.lowGfxDisable() end
        XenonConfig.markDirty()
    end, "Prot_LowGFX")

    local espCard, espBody = createSectionCard(setCol, "ESP", 0, 2)
    createToggle(espBody, "Player ESP", state.esp.PlayerESP, function(v)
        state.esp.PlayerESP = v
    end, "ESP_Player")
    createToggle(espBody, "Highlight Registers", state.esp.Registers, function(v)
        farmHighlights.Registers.enabled = v
        scanAndHighlight("Registers")
    end, "ESP_Registers")
    createToggle(espBody, "Highlight ATMs", state.esp.ATMs, function(v)
        farmHighlights.ATMs.enabled = v
        scanAndHighlight("ATMs")
    end, "ESP_ATMs")
    createToggle(espBody, "Highlight Cash", state.esp.Cash, function(v)
        farmHighlights.Cash.enabled = v
        scanAndHighlight("Cash")
    end, "ESP_Cash")
    createToggle(espBody, "Highlight Dumpsters", state.esp.Dumpsters, function(v)
        farmHighlights.Dumpsters.enabled = v
        scanAndHighlight("Dumpsters")
    end, "ESP_Dumpsters")

    local tuneCard, tuneBody = createSectionCard(setCol, "Tuning", 0, 3)
    createCompactSlider(tuneBody, "Tween Speed (studs/sec)", tunables.tweenSpeed, 4, 60, function(v)
        tunables.tweenSpeed = v
        XenonConfig.markDirty()
    end, "Tune_TweenSpeed", 0)
    createCompactSlider(tuneBody, "Max TPs per minute", tunables.maxTPsPerMinute, 30, 240, function(v)
        tunables.maxTPsPerMinute = v
        XenonConfig.markDirty()
    end, "Tune_MaxTPM", 0)
    createCompactSlider(tuneBody, "Reset after N TP actions", TP_ACTIONS_BEFORE_RESET, 2, 30, function(v)
        TP_ACTIONS_BEFORE_RESET = v
        XenonConfig.markDirty()
    end, "Tune_TPReset", 0)

    -- ----- STATS TAB -----
    local statsCol = makeColumn(StatsTab.Page)
    local liveCard, liveBody = createSectionCard(statsCol, "Live Session", 0, 1)
    local stTimeLbl  = createLabelRow(liveBody, "Elapsed: 0s")
    local stTotalLbl = createLabelRow(liveBody, "Total pickups: 0")
    local stCashLbl  = createLabelRow(liveBody, "Estimated cash: $0")
    local stRateLbl  = createLabelRow(liveBody, "Cash/hour: $0")
    local stResetLbl = createLabelRow(liveBody, "Resets: 0")

    local pickCard, pickBody = createSectionCard(statsCol, "Pickups (by category)", 0, 2)
    local stRegLbl  = createLabelRow(pickBody, "Registers:  0")
    local stAtmLbl  = createLabelRow(pickBody, "ATMs:       0")
    local stCashPLbl = createLabelRow(pickBody, "Cash:       0")
    local stDumpLbl = createLabelRow(pickBody, "Dumpsters:  0")

    local adminCard, adminBody = createSectionCard(statsCol, "Admin Roster (live)", 0, 3)
    local adminLabels = {}
    for _, entry in ipairs(ADMIN_ROSTER) do
        local lbl = createLabelRow(adminBody, string.format("%s — offline", entry.display), THEME.TextMuted)
        adminLabels[entry.userId] = lbl
    end

    -- ----- stats refresh loop -----
    task.spawn(function()
        while state.running do
            task.wait(0.5)
            local el = sessionStats.elapsed()
            stTimeLbl:SetText("Elapsed: " .. sessionStats.formatTime(el))
            stTotalLbl:SetText("Total pickups: " .. sessionStats.totalPickups())
            stCashLbl:SetText("Estimated cash: $" .. tostring(math.floor(sessionStats.estimatedCash)))
            stRateLbl:SetText("Cash/hour: $" .. tostring(math.floor(sessionStats.perHour())))
            stResetLbl:SetText("Resets: " .. sessionStats.resets)

            stRegLbl:SetText(string.format("Registers:  %d", sessionStats.pickups.Registers))
            stAtmLbl:SetText(string.format("ATMs:       %d", sessionStats.pickups.ATMs))
            stCashPLbl:SetText(string.format("Cash:       %d", sessionStats.pickups.Cash))
            stDumpLbl:SetText(string.format("Dumpsters:  %d", sessionStats.pickups.Dumpsters))

            local snap = getAdminRosterSnapshot()
            for _, e in ipairs(snap) do
                local lbl = adminLabels[e.userId]
                if lbl then
                    if e.inServer then
                        lbl:SetText(string.format("● %s — IN SERVER (%s)", e.display, e.playerName))
                        lbl.Label.TextColor3 = THEME.AccentLilacLight
                    else
                        lbl:SetText(string.format("○ %s — offline", e.display))
                        lbl.Label.TextColor3 = THEME.TextMuted
                    end
                end
            end
        end
    end)

    -- load saved values into controls
    task.defer(function()
        for flag, entry in pairs(ConfigFeatureEntries) do
            if flag == "SuperFarm" then entry.Set(state.farms.SuperFarm)
            elseif flag == "T_Registers" then entry.Set(state.superTargets.Registers)
            elseif flag == "T_ATMs" then entry.Set(state.superTargets.ATMs)
            elseif flag == "T_Cash" then entry.Set(state.superTargets.Cash)
            elseif flag == "T_Dumpsters" then entry.Set(state.superTargets.Dumpsters)
            elseif flag == "MoveMode" then entry.Set(state.movement.mode)
            elseif flag == "Prot_AntiAdmin" then entry.Set(state.protection.AntiAdmin)
            elseif flag == "Prot_Failsafe" then entry.Set(state.protection.DamageFailsafe)
            elseif flag == "Prot_AntiAFK" then entry.Set(state.protection.AntiAFK)
            elseif flag == "Prot_FPS" then entry.Set(state.protection.FPSBoost)
            elseif flag == "Prot_LowGFX" then entry.Set(state.protection.LowGFX)
            elseif flag == "Tune_TweenSpeed" then entry.Set(tunables.tweenSpeed)
            elseif flag == "Tune_MaxTPM" then entry.Set(tunables.maxTPsPerMinute)
            elseif flag == "Tune_TPReset" then entry.Set(TP_ACTIONS_BEFORE_RESET)
            end
        end
    end)

    switchTab("Farms")

    return {
        MainFrame = MainFrame,
        switchTab = switchTab,
        ConfigFeatureEntries = ConfigFeatureEntries,
    }
end

-- ============================================================
-- BOOT THE WINDOW
-- ============================================================
local window = Library:CreateWindow({
    Name = "Xenon",
    Width = PRESET.Width,
    Height = PRESET.Height,
    TabHeight = PRESET.TabHeight,
    TabTextSize = PRESET.TabTextSize,
})

C.window = window

-- ============================================================
-- MINIMIZE / RESTORE (floating button + right shift keybind)
-- ============================================================
local MainFrame = window.MainFrame
local ScreenGui = MainFrame.Parent

local floatBtn = Instance.new("TextButton")
floatBtn.Size = UDim2.new(0, 44, 0, 44)
floatBtn.Position = UDim2.new(0, 20, 0.5, -22)
floatBtn.BackgroundColor3 = Color3.fromRGB(15, 6, 8)
floatBtn.Text = "X"
floatBtn.TextColor3 = THEME.AccentLilacLight
floatBtn.Font = FONT_BOLD
floatBtn.TextSize = 20
floatBtn.AutoButtonColor = false
floatBtn.Visible = false
floatBtn.ZIndex = 50
floatBtn.Parent = ScreenGui

local floatStroke = Instance.new("UIStroke")
floatStroke.Color = THEME.BorderMain
floatStroke.Thickness = 1.4
floatStroke.Parent = floatBtn

local floatCorner = Instance.new("UICorner")
floatCorner.CornerRadius = UDim.new(0.5, 0)
floatCorner.Parent = floatBtn

floatBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = true
    floatBtn.Visible = false
end)

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 20, 0, 16)
minimizeBtn.Position = UDim2.new(1, -28, 0, 8)
minimizeBtn.BackgroundTransparency = 1
minimizeBtn.Text = "—"
minimizeBtn.TextColor3 = THEME.TextSecondary
minimizeBtn.Font = FONT_BOLD
minimizeBtn.TextSize = 14
minimizeBtn.AutoButtonColor = false
minimizeBtn.ZIndex = 20
minimizeBtn.Parent = MainFrame

minimizeBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    floatBtn.Visible = true
end)

minimizeBtn.MouseEnter:Connect(function()
    TweenService:Create(minimizeBtn, TweenInfo.new(0.12), {TextColor3 = THEME.AccentLilacLight}):Play()
end)
minimizeBtn.MouseLeave:Connect(function()
    TweenService:Create(minimizeBtn, TweenInfo.new(0.12), {TextColor3 = THEME.TextSecondary}):Play()
end)

local fDrag, fStart, fPos
floatBtn.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        fDrag = true
        fStart = inp.Position
        fPos = floatBtn.Position
    end
end)
UserInputService.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        fDrag = false
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if fDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
        local d = inp.Position - fStart
        floatBtn.Position = UDim2.new(
            fPos.X.Scale, fPos.X.Offset + d.X,
            fPos.Y.Scale, fPos.Y.Offset + d.Y
        )
    end
end)

UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.RightShift then
        if MainFrame.Visible then
            MainFrame.Visible = false
            floatBtn.Visible = true
        else
            MainFrame.Visible = true
            floatBtn.Visible = false
        end
    end
end)

-- restore farm if config had it on
if state.farms.SuperFarm then
    task.spawn(function()
        task.wait(2)
        C.startFarmModule("SuperFarm")
    end)
end

print("[XENON] ✓ part C done — UI built, Xenon ready")
print("[XENON] ============================================")
print("[XENON] full build loaded")
print("[XENON] ============================================")
