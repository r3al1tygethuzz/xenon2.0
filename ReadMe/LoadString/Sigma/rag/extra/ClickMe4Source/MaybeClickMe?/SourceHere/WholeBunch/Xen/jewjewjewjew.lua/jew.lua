--// XENON MENU - BLACK + GREY + RED THEME, HOME TAB, AIM 360° IN AIM & PICKER LISTS
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Camera = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Clean up old GUI and Drawings if rerunning
if CoreGui:FindFirstChild("XenonMenuGui") then
    CoreGui.XenonMenuGui:Destroy()
end
if LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("XenonMenuGui") then
    LocalPlayer.PlayerGui.XenonMenuGui:Destroy()
end

for _, name in ipairs({ "XenonFOVCircle", "XenonSilentLine", "XenonSilentDot" }) do
    if getgenv()[name] then
        pcall(function() getgenv()[name]:Remove() end)
        getgenv()[name] = nil
    end
end

if getgenv().XenonESPDrawings then
    for _, o in pairs(getgenv().XenonESPDrawings) do
        pcall(function()
            if o.box then o.box:Remove() end
            if o.name then o.name:Remove() end
            if o.line then o.line:Remove() end
        end)
    end
    getgenv().XenonESPDrawings = {}
end

if getgenv().XenonRJRESPObjs then
    for _, o in pairs(getgenv().XenonRJRESPObjs) do
        pcall(function()
            if o.gui then o.gui:Destroy() end
            if o.highlight then o.highlight:Destroy() end
        end)
    end
    getgenv().XenonRJRESPObjs = {}
end

local FileName = "XenonMenuSettings_BlackGreyRed.json"

getgenv().Xenon = {
    -- Home & Interface
    Language = "EN",
    SoundEnabled = true,
    MasterVolume = 100,
    TextOverlayEnabled = true,

    -- PVP & Floating Buttons
    KA = false,
    ESP = false,
    HB = false,
    SuperHB = false,
    CamLock_Player = false,
    SilentAim_Player = false,
    SilentAim_NPC = false,
    FastAttack = false,
    V4_Active = false,
    LockButtons = false,
    CamLock_Active = false,
    ShowZone = false,
    Aim_Active = false,
    Jump_Active = false,
    SuperDash_Active = false,
    Speed_Active = false,
    WalkSpeedValue = 35,

    -- Aim Range
    NormalZone_Active = true,
    SuperZone_Active = false,
    Aim360 = false,

    -- Aim & Hitbox Parameters
    MinHBSize = 4,
    MaxHBSize = 40,
    TruckHBSize = 80,
    RenderDist = 600,
    MaxDist = 700,
    FOV = 250,
    SilentAimPlayerRange = 700,
    PredictionStrength = 0.165,
    Smoothness = 0.15,
    CurrentTarget = nil,
    LockEnabled = false,

    -- Player Aim & Filter
    SelectedAimPlayer = "",
    AimSelectedPlayer_Active = false,
    AimMode = "Nearest",
    IgnorePvPOff = false,
    IgnoreSameTeam = false,
    IgnoreSafeZone = false,

    -- Main Combat & Auto
    FastAttackMode = "Mode 2",
    FastAttackMobs = false,
    FastAttackPlayer = false,
    FruitM1 = false,
    VoidFruitM1 = false,
    AutoHaki = false,
    AutoKen = false,
    AutoV3 = false,
    AutoV4 = false,
    AutoFlee = false,
    AutoFleeHP = 30,
    BoatNoclip = false,

    -- RJR ESP
    RJR_ESPEnabled = false,
    RJR_ESP_Name = true,
    RJR_ESP_Level = true,
    RJR_ESP_Bounty = true,
    RJR_ESP_Fruit = true,
    RJR_ESP_Distance = true,
    RJR_ESP_HP = true,
    RJR_ESP_Highlight = false,
    RJR_ESP_Layout = "Classic",
    RJR_ESP_TextSize = 14,

    -- Teleport
    SelectPly = "",
    TeleportPly = false,
    Lock2 = false,
    TweenNearest = false,
    SpectatePlys = false,
    TweenSpeed = 180,
    TeleportOffsetX = 0,
    TeleportOffsetY = 0,
    TeleportOffsetZ = 0,

    -- Misc
    translateSpeed = 50,
    translateAccel = false,
    jumpHeight = 50,
    jumpEnabled = false,
    InfiniteJump = false,
    Noclip = false,
    DodgeNoCooldown = false,
    DashLengthEnabled = false,
    DashLength = 5,
    WalkOnWater = false,
    RemoveWater = false,
    RemoveLava = false,
    RemoveFog = false,
    ClickJump = false,
    BringMobs = false,

    -- Server
    ServerRegion = "Singapore",
    HopPlayerRange = "1-12",
    HopBountyRange = "Above 3M",
    HopMinPlayers = 1,
    HopMaxPlayers = 12,
    HopMinBounty = 3000001,

    -- Default floating button positions
    CamBtnPos = { 0.88, 0, 0.45, 0 },
    AimBtnPos = { 0.88, 0, 0.32, 0 },
    JumpBtnPos = { 0.88, 0, 0.58, 0 },
    V4BtnPos = { 0.88, 0, 0.71, 0 },
    DashBtnPos = { 0.78, 0, 0.58, 0 },
    ZoneBtnPos = { 0.5, 0, 0.5, 0 },

    PlayerTimers = {},
}

-- Black + Grey + Red theme palette
local Theme = {
    BgDark = Color3.fromRGB(8, 8, 8),
    SidebarBg = Color3.fromRGB(16, 16, 16),
    CardBg = Color3.fromRGB(24, 24, 24),
    CardHover = Color3.fromRGB(34, 34, 34),
    HeaderBg = Color3.fromRGB(12, 12, 12),
    Green = Color3.fromRGB(220, 40, 40),
    Red = Color3.fromRGB(255, 80, 80),
    RedSoft = Color3.fromRGB(70, 18, 22),
    GreenSoft = Color3.fromRGB(45, 14, 16),
    TextPrimary = Color3.fromRGB(240, 240, 240),
    TextSecondary = Color3.fromRGB(160, 160, 160),
    OffPill = Color3.fromRGB(55, 55, 55),
    Stroke = Color3.fromRGB(70, 70, 70),
}

local function addBlackRedGradient(inst, rotation)
    local g = Instance.new("UIGradient", inst)
    g.Rotation = rotation or 45
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.Green),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 150, 150)),
        ColorSequenceKeypoint.new(1, Theme.Red),
    })
    return g
end

local function applyGameAudio()
    pcall(function()
        local gs = UserSettings():GetService("UserGameSettings")
        local vol = getgenv().Xenon.SoundEnabled and (tonumber(getgenv().Xenon.MasterVolume) or 100) / 100 or 0
        gs.MasterVolume = math.clamp(vol, 0, 1)
    end)
end

local GUI = Instance.new("ScreenGui")
GUI.Name = "XenonMenuGui"
GUI.ResetOnSpawn = false
GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if not pcall(function() GUI.Parent = CoreGui end) then
    GUI.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- ==========================================
-- ON-SCREEN FLOATING BUTTONS
-- ==========================================
local function makeFloatingBtn(name, text, textColor, textSize, ringColor)
    local btn = Instance.new("TextButton", GUI)
    btn.Name = name
    btn.Size = UDim2.new(0, 46, 0, 46)
    btn.BackgroundColor3 = Theme.CardBg
    btn.BackgroundTransparency = 0.2
    btn.Text = text
    btn.TextColor3 = textColor or Theme.TextPrimary
    btn.Visible = false
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = textSize or 11
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local st = Instance.new("UIStroke", btn)
    st.Color = ringColor or Theme.Green
    st.Thickness = 1.6
    st.Transparency = 0.25
    return btn
end

local CamBtn = makeFloatingBtn("XenonCamBtn", "LOCK", Theme.Red, 10, Theme.Red)
local AimBtn = makeFloatingBtn("XenonAimBtn", "AIM", Theme.Green, 10, Theme.Green)
local JumpBtn = makeFloatingBtn("XenonJumpBtn", "JUMP", Theme.TextPrimary, 10, Theme.Green)
local V4Btn = makeFloatingBtn("XenonV4Btn", "Y", Theme.Green, 16, Theme.Red)
local DashBtn = makeFloatingBtn("XenonDashBtn", "DASH", Theme.Red, 10, Theme.Green)

local ZoneDragButton = Instance.new("TextButton", GUI)
ZoneDragButton.Size = UDim2.new(0, 36, 0, 36)
ZoneDragButton.AnchorPoint = Vector2.new(0.5, 0.5)
ZoneDragButton.BackgroundColor3 = Theme.Green
ZoneDragButton.BackgroundTransparency = 0.5
ZoneDragButton.Text = "ZONE"
ZoneDragButton.TextColor3 = Theme.BgDark
ZoneDragButton.Font = Enum.Font.GothamBold
ZoneDragButton.TextSize = 10
ZoneDragButton.Visible = false
Instance.new("UICorner", ZoneDragButton).CornerRadius = UDim.new(1, 0)
local zStroke = Instance.new("UIStroke", ZoneDragButton)
zStroke.Color = Theme.Red
zStroke.Thickness = 1.4

local function applyDefaultPos()
    local C = getgenv().Xenon
    CamBtn.Position = UDim2.new(unpack(C.CamBtnPos))
    AimBtn.Position = UDim2.new(unpack(C.AimBtnPos))
    JumpBtn.Position = UDim2.new(unpack(C.JumpBtnPos))
    V4Btn.Position = UDim2.new(unpack(C.V4BtnPos))
    DashBtn.Position = UDim2.new(unpack(C.DashBtnPos))
    ZoneDragButton.Position = UDim2.new(unpack(C.ZoneBtnPos))
end
applyDefaultPos()

local function LoadSettings()
    pcall(function()
        if readfile and isfile and isfile(FileName) then
            local data = HttpService:JSONDecode(readfile(FileName))
            if type(data) == "table" then
                for k, v in pairs(data) do
                    if getgenv().Xenon[k] ~= nil then
                        getgenv().Xenon[k] = v
                    end
                end
                if data.CamBtnPos then CamBtn.Position = UDim2.new(unpack(data.CamBtnPos)) end
                if data.AimBtnPos then AimBtn.Position = UDim2.new(unpack(data.AimBtnPos)) end
                if data.JumpBtnPos then JumpBtn.Position = UDim2.new(unpack(data.JumpBtnPos)) end
                if data.V4BtnPos then V4Btn.Position = UDim2.new(unpack(data.V4BtnPos)) end
                if data.DashBtnPos then DashBtn.Position = UDim2.new(unpack(data.DashBtnPos)) end
                if data.ZoneBtnPos then ZoneDragButton.Position = UDim2.new(unpack(data.ZoneBtnPos)) end
            end
        end
    end)
end
LoadSettings()
applyGameAudio()

local function SaveSettings()
    pcall(function()
        local C = getgenv().Xenon
        local payload = {}
        for k, v in pairs(C) do
            if type(v) ~= "table" and type(v) ~= "function" then
                payload[k] = v
            end
        end
        payload.CamBtnPos = { CamBtn.Position.X.Scale, CamBtn.Position.X.Offset, CamBtn.Position.Y.Scale, CamBtn.Position.Y.Offset }
        payload.AimBtnPos = { AimBtn.Position.X.Scale, AimBtn.Position.X.Offset, AimBtn.Position.Y.Scale, AimBtn.Position.Y.Offset }
        payload.JumpBtnPos = { JumpBtn.Position.X.Scale, JumpBtn.Position.X.Offset, JumpBtn.Position.Y.Scale, JumpBtn.Position.Y.Offset }
        payload.V4BtnPos = { V4Btn.Position.X.Scale, V4Btn.Position.X.Offset, V4Btn.Position.Y.Scale, V4Btn.Position.Y.Offset }
        payload.DashBtnPos = { DashBtn.Position.X.Scale, DashBtn.Position.X.Offset, DashBtn.Position.Y.Scale, DashBtn.Position.Y.Offset }
        payload.ZoneBtnPos = { ZoneDragButton.Position.X.Scale, ZoneDragButton.Position.X.Offset, ZoneDragButton.Position.Y.Scale, ZoneDragButton.Position.Y.Offset }
        if writefile then
            writefile(FileName, HttpService:JSONEncode(payload))
        end
    end)
end

-- Round menu open icon (black/red)
local Toggle = Instance.new("ImageButton", GUI)
Toggle.Name = "XenonToggleIcon"
Toggle.Size = UDim2.new(0, 52, 0, 52)
Toggle.Position = UDim2.new(0.02, 0, 0.12, 0)
Toggle.BackgroundColor3 = Theme.BgDark
Toggle.BackgroundTransparency = 0.12
Toggle.Image = "rbxassetid://2075786475"
Toggle.Draggable = true
Toggle.Active = true
Instance.new("UICorner", Toggle).CornerRadius = UDim.new(1, 0)

local ToggleStroke = Instance.new("UIStroke", Toggle)
ToggleStroke.Color = Color3.new(1, 1, 1)
ToggleStroke.Thickness = 2.4
addBlackRedGradient(ToggleStroke, 135)

-- Floating button logic: V4, Super Dash, Jump
V4Btn.MouseButton1Click:Connect(function()
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
        task.wait(0.05)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
    end)
    V4Btn.BackgroundColor3 = Theme.Green
    V4Btn.TextColor3 = Theme.BgDark
    task.delay(0.15, function()
        V4Btn.BackgroundColor3 = Theme.CardBg
        V4Btn.TextColor3 = Theme.Green
    end)
end)

local isDashing = false
local function doSuperDash()
    if isDashing then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    isDashing = true
    DashBtn.BackgroundColor3 = Theme.Red
    DashBtn.TextColor3 = Theme.TextPrimary
    local camLook = Camera.CFrame.LookVector
    local flatDir = Vector3.new(camLook.X, 0, camLook.Z)
    flatDir = flatDir.Magnitude > 0.01 and flatDir.Unit or root.CFrame.LookVector
    task.spawn(function()
        for _ = 1, 10 do
            if root and root.Parent then
                root.CFrame = root.CFrame + (flatDir * 20)
                root.AssemblyLinearVelocity = Vector3.zero
            end
            task.wait(0.015)
        end
        isDashing = false
        DashBtn.BackgroundColor3 = Theme.CardBg
        DashBtn.TextColor3 = Theme.Red
    end)
end
DashBtn.MouseButton1Click:Connect(doSuperDash)

local holdingJump = false
local function doJump()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
        root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 240, root.AssemblyLinearVelocity.Z)
    end
end
JumpBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        holdingJump = true
        task.spawn(function()
            while holdingJump do
                doJump()
                task.wait(0.01)
            end
        end)
    end
end)
JumpBtn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        holdingJump = false
    end
end)

local FOVCircle = Drawing.new("Circle")
FOVCircle.Visible = false
FOVCircle.Radius = getgenv().Xenon.FOV
FOVCircle.Filled = false
FOVCircle.Color = Theme.Green
FOVCircle.Thickness = 1.6
FOVCircle.Transparency = 0.85
getgenv().XenonFOVCircle = FOVCircle

local SilentLine = Drawing.new("Line")
SilentLine.Visible = false
SilentLine.Color = Theme.Red
SilentLine.Thickness = 2
SilentLine.Transparency = 0.95
getgenv().XenonSilentLine = SilentLine

local SilentDot = Drawing.new("Circle")
SilentDot.Visible = false
SilentDot.Radius = 5
SilentDot.Filled = true
SilentDot.Color = Theme.Red
SilentDot.Thickness = 1
SilentDot.Transparency = 0.95
getgenv().XenonSilentDot = SilentDot

local draggingZone = false
ZoneDragButton.MouseButton1Down:Connect(function()
    if getgenv().Xenon.ShowZone and not getgenv().Xenon.Aim360 and not getgenv().Xenon.LockButtons then
        draggingZone = true
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingZone = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if not getgenv().Xenon.LockButtons and draggingZone and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        ZoneDragButton.Position = UDim2.new(0, input.Position.X, 0, input.Position.Y)
    end
end)

-- ==========================================
-- XENON MENU MAIN FRAME (BLACK/GREY/RED)
-- ==========================================
local Main = Instance.new("Frame", GUI)
Main.Size = UDim2.new(0, 500, 0, 300)
Main.Position = UDim2.new(0.14, 0, 0.18, 0)
Main.BackgroundColor3 = Theme.BgDark
Main.Visible = false
Main.Draggable = true
Main.Active = true
Main.ClipsDescendants = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Color3.new(1, 1, 1)
MainStroke.Thickness = 2
MainStroke.Transparency = 0.1
addBlackRedGradient(MainStroke, 45)

local BGImage = Instance.new("ImageLabel", Main)
BGImage.Size = UDim2.new(1, 0, 1, 0)
BGImage.BackgroundTransparency = 1
BGImage.Image = "rbxassetid://2075594493"
BGImage.ImageTransparency = 0.84
BGImage.ScaleType = Enum.ScaleType.Crop
BGImage.ZIndex = 0
Instance.new("UICorner", BGImage).CornerRadius = UDim.new(0, 12)

-- Header Bar
local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Theme.HeaderBg
Header.BackgroundTransparency = 0.12
Header.ZIndex = 2

local HeaderLine = Instance.new("Frame", Header)
HeaderLine.Size = UDim2.new(1, 0, 0, 2)
HeaderLine.Position = UDim2.new(0, 0, 1, -2)
HeaderLine.BackgroundColor3 = Color3.new(1, 1, 1)
HeaderLine.BorderSizePixel = 0
HeaderLine.ZIndex = 3
addBlackRedGradient(HeaderLine, 0)

local BrandTitle = Instance.new("TextLabel", Header)
BrandTitle.Size = UDim2.new(0, 126, 1, 0)
BrandTitle.Position = UDim2.new(0, 12, 0, 0)
BrandTitle.BackgroundTransparency = 1
BrandTitle.Text = "XENON MENU"
BrandTitle.TextColor3 = Color3.new(1, 1, 1)
BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
BrandTitle.Font = Enum.Font.GothamBold
BrandTitle.TextSize = 14
BrandTitle.ZIndex = 3
addBlackRedGradient(BrandTitle, 0)

local CurrentTabLabel = Instance.new("TextLabel", Header)
CurrentTabLabel.Size = UDim2.new(0, 180, 1, 0)
CurrentTabLabel.Position = UDim2.new(0, 136, 0, 0)
CurrentTabLabel.BackgroundTransparency = 1
CurrentTabLabel.Text = "• Home"
CurrentTabLabel.TextColor3 = Theme.Green
CurrentTabLabel.TextXAlignment = Enum.TextXAlignment.Left
CurrentTabLabel.Font = Enum.Font.GothamSemibold
CurrentTabLabel.TextSize = 12
CurrentTabLabel.ZIndex = 3

local CloseBtn = Instance.new("TextButton", Header)
CloseBtn.Size = UDim2.new(0, 26, 0, 24)
CloseBtn.AnchorPoint = Vector2.new(1, 0.5)
CloseBtn.Position = UDim2.new(1, -8, 0.5, 0)
CloseBtn.BackgroundColor3 = Theme.RedSoft
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Theme.Red
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 16
CloseBtn.ZIndex = 3
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)
CloseBtn.MouseButton1Click:Connect(function()
    Main.Visible = false
end)

-- Left Sidebar
local Sidebar = Instance.new("Frame", Main)
Sidebar.Size = UDim2.new(0, 124, 1, -36)
Sidebar.Position = UDim2.new(0, 0, 0, 36)
Sidebar.BackgroundColor3 = Theme.SidebarBg
Sidebar.BackgroundTransparency = 0.22
Sidebar.ZIndex = 2

local SidebarLine = Instance.new("Frame", Sidebar)
SidebarLine.Size = UDim2.new(0, 1, 1, 0)
SidebarLine.Position = UDim2.new(1, -1, 0, 0)
SidebarLine.BackgroundColor3 = Theme.Stroke
SidebarLine.BorderSizePixel = 0
SidebarLine.ZIndex = 3

local LockBtnMenu = Instance.new("TextButton", Sidebar)
LockBtnMenu.Size = UDim2.new(1, -14, 0, 26)
LockBtnMenu.Position = UDim2.new(0, 7, 0, 7)
LockBtnMenu.BackgroundColor3 = getgenv().Xenon.LockButtons and Theme.GreenSoft or Theme.RedSoft
LockBtnMenu.Text = getgenv().Xenon.LockButtons and "🔒 Lock Buttons: ON" or "🔓 Lock Buttons: OFF"
LockBtnMenu.TextColor3 = getgenv().Xenon.LockButtons and Theme.Green or Theme.Red
LockBtnMenu.Font = Enum.Font.GothamSemibold
LockBtnMenu.TextSize = 11
LockBtnMenu.ZIndex = 3
Instance.new("UICorner", LockBtnMenu).CornerRadius = UDim.new(0, 7)

LockBtnMenu.MouseButton1Click:Connect(function()
    getgenv().Xenon.LockButtons = not getgenv().Xenon.LockButtons
    local state = getgenv().Xenon.LockButtons
    LockBtnMenu.Text = state and "🔒 Lock Buttons: ON" or "🔓 Lock Buttons: OFF"
    LockBtnMenu.TextColor3 = state and Theme.Green or Theme.Red
    LockBtnMenu.BackgroundColor3 = state and Theme.GreenSoft or Theme.RedSoft
end)

local TabHolder = Instance.new("ScrollingFrame", Sidebar)
TabHolder.Size = UDim2.new(1, -10, 1, -66)
TabHolder.Position = UDim2.new(0, 5, 0, 38)
TabHolder.BackgroundTransparency = 1
TabHolder.ScrollBarThickness = 2
TabHolder.ScrollBarImageColor3 = Theme.Red
TabHolder.CanvasSize = UDim2.new(0, 0, 0, 340)
TabHolder.ZIndex = 3

local TabListLayout = Instance.new("UIListLayout", TabHolder)
TabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabListLayout.Padding = UDim.new(0, 4)
TabListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    TabHolder.CanvasSize = UDim2.new(0, 0, 0, TabListLayout.AbsoluteContentSize.Y + 8)
end)

local AntibanLabel = Instance.new("TextLabel", Sidebar)
AntibanLabel.Size = UDim2.new(1, 0, 0, 22)
AntibanLabel.Position = UDim2.new(0, 0, 1, -24)
AntibanLabel.BackgroundTransparency = 1
AntibanLabel.Text = "● Antiban Active"
AntibanLabel.TextColor3 = Theme.Green
AntibanLabel.Font = Enum.Font.GothamBold
AntibanLabel.TextSize = 10
AntibanLabel.ZIndex = 3

-- Right content area + quick search bar
local RightArea = Instance.new("Frame", Main)
RightArea.Size = UDim2.new(1, -132, 1, -44)
RightArea.Position = UDim2.new(0, 128, 0, 40)
RightArea.BackgroundTransparency = 1
RightArea.ZIndex = 2

local SearchBox = Instance.new("TextBox", RightArea)
SearchBox.Size = UDim2.new(1, -6, 0, 28)
SearchBox.Position = UDim2.new(0, 2, 0, 0)
SearchBox.BackgroundColor3 = Theme.CardBg
SearchBox.PlaceholderText = "🔍 Quick search features..."
SearchBox.PlaceholderColor3 = Theme.TextSecondary
SearchBox.Text = ""
SearchBox.TextColor3 = Theme.TextPrimary
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ClearTextOnFocus = false
SearchBox.Font = Enum.Font.Gotham
SearchBox.TextSize = 11
SearchBox.ZIndex = 3
Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(0, 7)
local SearchPad = Instance.new("UIPadding", SearchBox)
SearchPad.PaddingLeft = UDim.new(0, 10)
SearchPad.PaddingRight = UDim.new(0, 10)
local SearchStroke = Instance.new("UIStroke", SearchBox)
SearchStroke.Color = Color3.new(1, 1, 1)
SearchStroke.Thickness = 1.1
SearchStroke.Transparency = 0.25
addBlackRedGradient(SearchStroke, 0)

local Container = Instance.new("Frame", RightArea)
Container.Size = UDim2.new(1, 0, 1, -34)
Container.Position = UDim2.new(0, 0, 0, 34)
Container.BackgroundTransparency = 1
Container.ZIndex = 2

-- ==========================================
-- LIVE SELECTION LIST (PICKER POPUP)
-- ==========================================
local PickerOverlay = Instance.new("Frame", Main)
PickerOverlay.Name = "PickerPopup"
PickerOverlay.Size = UDim2.new(1, 0, 1, -36)
PickerOverlay.Position = UDim2.new(0, 0, 0, 36)
PickerOverlay.BackgroundColor3 = Color3.fromRGB(6, 6, 6)
PickerOverlay.BackgroundTransparency = 0.08
PickerOverlay.Visible = false
PickerOverlay.ZIndex = 20

local PickerBox = Instance.new("Frame", PickerOverlay)
PickerBox.Size = UDim2.new(0.82, 0, 0.86, 0)
PickerBox.AnchorPoint = Vector2.new(0.5, 0.5)
PickerBox.Position = UDim2.new(0.5, 0, 0.5, 0)
PickerBox.BackgroundColor3 = Theme.SidebarBg
PickerBox.ZIndex = 21
Instance.new("UICorner", PickerBox).CornerRadius = UDim.new(0, 10)
local pbStroke = Instance.new("UIStroke", PickerBox)
pbStroke.Color = Color3.new(1, 1, 1)
pbStroke.Thickness = 1.6
addBlackRedGradient(pbStroke, 45)

local PickerTitle = Instance.new("TextLabel", PickerBox)
PickerTitle.Size = UDim2.new(1, -72, 0, 30)
PickerTitle.Position = UDim2.new(0, 10, 0, 2)
PickerTitle.BackgroundTransparency = 1
PickerTitle.Text = "SELECTION LIST"
PickerTitle.TextColor3 = Theme.Green
PickerTitle.TextXAlignment = Enum.TextXAlignment.Left
PickerTitle.Font = Enum.Font.GothamBold
PickerTitle.TextSize = 12
PickerTitle.ZIndex = 22

local PickerRefreshBtn = Instance.new("TextButton", PickerBox)
PickerRefreshBtn.Size = UDim2.new(0, 28, 0, 22)
PickerRefreshBtn.AnchorPoint = Vector2.new(1, 0)
PickerRefreshBtn.Position = UDim2.new(1, -38, 0, 6)
PickerRefreshBtn.BackgroundColor3 = Theme.GreenSoft
PickerRefreshBtn.Text = "↻"
PickerRefreshBtn.TextColor3 = Theme.Green
PickerRefreshBtn.Font = Enum.Font.GothamBold
PickerRefreshBtn.TextSize = 13
PickerRefreshBtn.ZIndex = 22
Instance.new("UICorner", PickerRefreshBtn).CornerRadius = UDim.new(0, 6)

local PickerCloseBtn = Instance.new("TextButton", PickerBox)
PickerCloseBtn.Size = UDim2.new(0, 26, 0, 22)
PickerCloseBtn.AnchorPoint = Vector2.new(1, 0)
PickerCloseBtn.Position = UDim2.new(1, -8, 0, 6)
PickerCloseBtn.BackgroundColor3 = Theme.RedSoft
PickerCloseBtn.Text = "×"
PickerCloseBtn.TextColor3 = Theme.Red
PickerCloseBtn.Font = Enum.Font.GothamBold
PickerCloseBtn.TextSize = 14
PickerCloseBtn.ZIndex = 22
Instance.new("UICorner", PickerCloseBtn).CornerRadius = UDim.new(0, 6)

local PickerScroll = Instance.new("ScrollingFrame", PickerBox)
PickerScroll.Size = UDim2.new(1, -16, 1, -40)
PickerScroll.Position = UDim2.new(0, 8, 0, 34)
PickerScroll.BackgroundTransparency = 1
PickerScroll.ScrollBarThickness = 3
PickerScroll.ScrollBarImageColor3 = Theme.Red
PickerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PickerScroll.ZIndex = 22

local PickerLayout = Instance.new("UIListLayout", PickerScroll)
PickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
PickerLayout.Padding = UDim.new(0, 5)
PickerLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    PickerScroll.CanvasSize = UDim2.new(0, 0, 0, PickerLayout.AbsoluteContentSize.Y + 10)
end)

local activePickerRefresh = nil
local function openPickerPopup(titleText, getOptionsFn, getCurrentFn, onSelectFn)
    PickerTitle.Text = titleText
    for _, child in ipairs(PickerScroll:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    local opts = getOptionsFn and getOptionsFn() or {}
    local curVal = getCurrentFn and tostring(getCurrentFn()) or ""

    if #opts == 0 then
        local emptyLbl = Instance.new("TextLabel", PickerScroll)
        emptyLbl.Size = UDim2.new(1, 0, 0, 34)
        emptyLbl.BackgroundColor3 = Theme.CardBg
        emptyLbl.Text = "No options available"
        emptyLbl.TextColor3 = Theme.TextSecondary
        emptyLbl.Font = Enum.Font.GothamSemibold
        emptyLbl.TextSize = 11
        emptyLbl.ZIndex = 23
        Instance.new("UICorner", emptyLbl).CornerRadius = UDim.new(0, 7)
    else
        for _, opt in ipairs(opts) do
            local optStr = tostring(opt)
            local isSelected = (optStr == curVal)
            local itemBtn = Instance.new("TextButton", PickerScroll)
            itemBtn.Size = UDim2.new(1, 0, 0, 30)
            itemBtn.BackgroundColor3 = isSelected and Theme.GreenSoft or Theme.CardBg
            itemBtn.Text = (isSelected and "✓  " or "    ") .. optStr
            itemBtn.TextColor3 = isSelected and Theme.Green or Theme.TextPrimary
            itemBtn.TextXAlignment = Enum.TextXAlignment.Left
            itemBtn.Font = isSelected and Enum.Font.GothamBold or Enum.Font.GothamSemibold
            itemBtn.TextSize = 11
            itemBtn.ZIndex = 23
            Instance.new("UICorner", itemBtn).CornerRadius = UDim.new(0, 7)
            local iStroke = Instance.new("UIStroke", itemBtn)
            iStroke.Color = isSelected and Theme.Green or Theme.Red
            iStroke.Thickness = 1
            iStroke.Transparency = isSelected and 0.2 or 0.6

            itemBtn.MouseButton1Click:Connect(function()
                if onSelectFn then onSelectFn(opt) end
                PickerOverlay.Visible = false
            end)
        end
    end

    activePickerRefresh = function()
        openPickerPopup(titleText, getOptionsFn, getCurrentFn, onSelectFn)
    end
    PickerOverlay.Visible = true
end

PickerRefreshBtn.MouseButton1Click:Connect(function()
    if activePickerRefresh then activePickerRefresh() end
end)
PickerCloseBtn.MouseButton1Click:Connect(function()
    PickerOverlay.Visible = false
end)

-- Frame resize button
local ResizeButton = Instance.new("TextButton", Main)
ResizeButton.Size = UDim2.new(0, 20, 0, 20)
ResizeButton.AnchorPoint = Vector2.new(1, 1)
ResizeButton.Position = UDim2.new(1, -3, 1, -3)
ResizeButton.BackgroundColor3 = Theme.Red
ResizeButton.Text = "↗"
ResizeButton.TextColor3 = Theme.TextPrimary
ResizeButton.Font = Enum.Font.GothamBold
ResizeButton.TextSize = 11
ResizeButton.ZIndex = 25
Instance.new("UICorner", ResizeButton).CornerRadius = UDim.new(0, 5)

local resizing = false
ResizeButton.MouseButton1Down:Connect(function() resizing = true end)
UserInputService.InputChanged:Connect(function(input)
    if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local deltaX = input.Position.X - Main.AbsolutePosition.X
        local deltaY = input.Position.Y - Main.AbsolutePosition.Y
        local newW = math.clamp(deltaX, 420, 760)
        local newH = math.clamp(deltaY, 250, 500)
        Main.Size = UDim2.new(0, newW, 0, newH)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end)

local Pages = {}
local TabButtons = {}
local ActiveTabName = "Home"

local function applySearchFilter()
    local q = string.lower(SearchBox.Text or "")
    local page = Pages[ActiveTabName]
    if not page then return end
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") then
            local tag = child:GetAttribute("SearchTag")
            if tag then
                child.Visible = (q == "" or string.find(tag, q, 1, true) ~= nil)
            end
        end
    end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(applySearchFilter)

local function createTabMenu(tabName)
    local tabBtn = Instance.new("TextButton", TabHolder)
    tabBtn.Size = UDim2.new(1, -2, 0, 28)
    tabBtn.BackgroundColor3 = Theme.CardBg
    tabBtn.BackgroundTransparency = 0.25
    tabBtn.Text = tabName
    tabBtn.TextColor3 = Theme.TextSecondary
    tabBtn.Font = Enum.Font.GothamSemibold
    tabBtn.TextSize = 11
    tabBtn.ZIndex = 3
    Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 7)

    local indicator = Instance.new("Frame", tabBtn)
    indicator.Name = "Indicator"
    indicator.Size = UDim2.new(0, 3, 0, 16)
    indicator.Position = UDim2.new(0, 3, 0.5, -8)
    indicator.BackgroundColor3 = Theme.Red
    indicator.Visible = false
    indicator.ZIndex = 4
    Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

    local page = Instance.new("ScrollingFrame", Container)
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.CanvasSize = UDim2.new(0, 0, 0, 500)
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Theme.Green
    page.Visible = false
    page.ZIndex = 2

    local layout = Instance.new("UIListLayout", page)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 6)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        page.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14)
    end)

    Pages[tabName] = page
    TabButtons[tabName] = tabBtn

    tabBtn.MouseButton1Click:Connect(function()
        PickerOverlay.Visible = false
        ActiveTabName = tabName
        CurrentTabLabel.Text = "• " .. tabName
        for name, p in pairs(Pages) do
            local isSel = (name == tabName)
            p.Visible = isSel
            local tb = TabButtons[name]
            tb.BackgroundColor3 = isSel and Theme.Green or Theme.CardBg
            tb.BackgroundTransparency = isSel and 0 or 0.25
            tb.TextColor3 = isSel and Theme.BgDark or Theme.TextSecondary
            tb.Font = isSel and Enum.Font.GothamBold or Enum.Font.GothamSemibold
            local ind = tb:FindFirstChild("Indicator")
            if ind then ind.Visible = isSel end
        end
        applySearchFilter()
    end)

    return page
end

local homePage = createTabMenu("Home")
local pvpPage = createTabMenu("PVP")
local combatPage = createTabMenu("Combat")
local aimEspPage = createTabMenu("Aim & ESP")
local shopPage = createTabMenu("Shop")
local tpPage = createTabMenu("Teleport")
local miscPage = createTabMenu("Utilities")
local serverPage = createTabMenu("Server")
local superBaKhiPage = createTabMenu("Super Power")
local utilityPage = createTabMenu("Buttons")

Pages["Home"].Visible = true
TabButtons["Home"].BackgroundColor3 = Theme.Green
TabButtons["Home"].BackgroundTransparency = 0
TabButtons["Home"].TextColor3 = Theme.BgDark
TabButtons["Home"].Font = Enum.Font.GothamBold
TabButtons["Home"].Indicator.Visible = true

-- ==========================================
-- UI COMPONENTS (BLACK/GREY/RED)
-- ==========================================
local menuButtons = {}
local setButtonState
local updateRangeMode

local function addSection(parentPage, title, accentColor)
    local lbl = Instance.new("TextLabel", parentPage)
    lbl.Size = UDim2.new(1, -8, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = "  " .. string.upper(title)
    lbl.TextColor3 = accentColor or Theme.Green
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.ZIndex = 2
    lbl:SetAttribute("SearchTag", string.lower(title))
    return lbl
end

local function addBtn(parentPage, name, key, callback)
    local currentState = getgenv().Xenon[key] or false

    local card = Instance.new("TextButton", parentPage)
    card.Size = UDim2.new(1, -8, 0, 32)
    card.BackgroundColor3 = Theme.CardBg
    card.AutoButtonColor = false
    card.Text = ""
    card.ZIndex = 2
    card:SetAttribute("SearchTag", string.lower(name))
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", card)
    stroke.Color = currentState and Theme.Green or Theme.Red
    stroke.Thickness = 1
    stroke.Transparency = currentState and 0.25 or 0.55

    local title = Instance.new("TextLabel", card)
    title.Size = UDim2.new(1, -62, 1, 0)
    title.Position = UDim2.new(0, 11, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = name
    title.TextColor3 = currentState and Theme.TextPrimary or Theme.TextSecondary
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Font = Enum.Font.GothamSemibold
    title.TextSize = 12
    title.ZIndex = 3

    local pill = Instance.new("Frame", card)
    pill.Size = UDim2.new(0, 38, 0, 20)
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -10, 0.5, 0)
    pill.BackgroundColor3 = currentState and Theme.Green or Theme.OffPill
    pill.ZIndex = 3
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local dot = Instance.new("Frame", pill)
    dot.Size = UDim2.new(0, 14, 0, 14)
    dot.AnchorPoint = Vector2.new(0, 0.5)
    dot.Position = currentState and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
    dot.BackgroundColor3 = currentState and Theme.BgDark or Theme.Red
    dot.ZIndex = 4
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local function render(state)
        TweenService:Create(pill, TweenInfo.new(0.15), { BackgroundColor3 = state and Theme.Green or Theme.OffPill }):Play()
        TweenService:Create(dot, TweenInfo.new(0.15), {
            Position = state and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = state and Theme.BgDark or Theme.Red
        }):Play()
        title.TextColor3 = state and Theme.TextPrimary or Theme.TextSecondary
        stroke.Color = state and Theme.Green or Theme.Red
        stroke.Transparency = state and 0.25 or 0.55
    end

    menuButtons[key] = { render = render }

    card.MouseButton1Click:Connect(function()
        getgenv().Xenon[key] = not getgenv().Xenon[key]
        local state = getgenv().Xenon[key]
        render(state)
        if callback then callback(state, card) end
    end)
    return card
end

setButtonState = function(key, state)
    getgenv().Xenon[key] = state
    local item = menuButtons[key]
    if item and item.render then
        item.render(state)
    end
end

local function addActionBtn(parentPage, name, callback, badgeText, badgeBg, badgeFg)
    local b = Instance.new("TextButton", parentPage)
    b.Size = UDim2.new(1, -8, 0, 31)
    b.BackgroundColor3 = Theme.CardBg
    b.AutoButtonColor = false
    b.Text = ""
    b.ZIndex = 2
    b:SetAttribute("SearchTag", string.lower(name))
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", b)
    st.Color = Theme.Stroke
    st.Thickness = 1

    local lbl = Instance.new("TextLabel", b)
    lbl.Size = UDim2.new(1, -96, 1, 0)
    lbl.Position = UDim2.new(0, 11, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = Theme.TextPrimary
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 11
    lbl.ZIndex = 3

    local badge = Instance.new("TextLabel", b)
    badge.Size = UDim2.new(0, 78, 0, 20)
    badge.AnchorPoint = Vector2.new(1, 0.5)
    badge.Position = UDim2.new(1, -8, 0.5, 0)
    badge.BackgroundColor3 = badgeBg or Theme.RedSoft
    badge.Text = badgeText or "SELECT"
    badge.TextColor3 = badgeFg or Theme.Red
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 10
    badge.ZIndex = 3
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

    b.MouseButton1Click:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), { BackgroundColor3 = Theme.CardHover }):Play()
        task.delay(0.12, function()
            TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = Theme.CardBg }):Play()
        end)
        if callback then callback(lbl, badge) end
    end)
    return b, lbl, badge
end

local function addSlider(parentPage, titleText, key, minVal, maxVal, step, isFloat, onValueChanged)
    local frame = Instance.new("Frame", parentPage)
    frame.Size = UDim2.new(1, -8, 0, 38)
    frame.BackgroundColor3 = Theme.CardBg
    frame.ZIndex = 2
    frame:SetAttribute("SearchTag", string.lower(titleText))
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", frame)
    st.Color = Theme.Stroke
    st.Thickness = 1

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -64, 0, 18)
    label.Position = UDim2.new(0, 11, 0, 2)
    label.BackgroundTransparency = 1
    label.Text = titleText
    label.TextColor3 = Theme.TextSecondary
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.GothamSemibold
    label.TextSize = 11
    label.ZIndex = 3

    local valLabel = Instance.new("TextLabel", frame)
    valLabel.Size = UDim2.new(0, 52, 0, 18)
    valLabel.AnchorPoint = Vector2.new(1, 0)
    valLabel.Position = UDim2.new(1, -10, 0, 2)
    valLabel.BackgroundTransparency = 1
    valLabel.Text = tostring(getgenv().Xenon[key])
    valLabel.TextColor3 = Theme.Green
    valLabel.TextXAlignment = Enum.TextXAlignment.Right
    valLabel.Font = Enum.Font.GothamBold
    valLabel.TextSize = 11
    valLabel.ZIndex = 3

    local barBg = Instance.new("Frame", frame)
    barBg.Size = UDim2.new(1, -22, 0, 6)
    barBg.Position = UDim2.new(0, 11, 0, 25)
    barBg.BackgroundColor3 = Theme.BgDark
    barBg.ZIndex = 3
    Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

    local initRatio = math.clamp(((tonumber(getgenv().Xenon[key]) or minVal) - minVal) / (maxVal - minVal), 0, 1)

    local barFill = Instance.new("Frame", barBg)
    barFill.Size = UDim2.new(initRatio, 0, 1, 0)
    barFill.BackgroundColor3 = Color3.new(1, 1, 1)
    barFill.ZIndex = 4
    Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
    addBlackRedGradient(barFill, 0)

    local knob = Instance.new("TextButton", barBg)
    knob.Size = UDim2.new(0, 13, 0, 13)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(initRatio, 0, 0.5, 0)
    knob.BackgroundColor3 = Theme.Red
    knob.Text = ""
    knob.ZIndex = 5
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local draggingSlider = false
    local function updateFromX(inputX)
        local absPos = barBg.AbsolutePosition.X
        local absSize = barBg.AbsoluteSize.X
        if absSize <= 0 then return end
        local ratio = math.clamp((inputX - absPos) / absSize, 0, 1)
        local raw = minVal + (maxVal - minVal) * ratio
        local val = math.floor(raw / step + 0.5) * step
        if isFloat then
            val = tonumber(string.format("%.3f", val))
        end
        getgenv().Xenon[key] = val
        valLabel.Text = tostring(val)
        barFill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        if onValueChanged then onValueChanged(val) end
    end

    local function beginDrag(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            Main.Draggable = false
            updateFromX(input.Position.X)
        end
    end

    barBg.InputBegan:Connect(beginDrag)
    knob.InputBegan:Connect(beginDrag)
    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            draggingSlider = false
            Main.Draggable = true
        end
    end)
end

local function addPickerRow(parentPage, titleText, key, getOptionsFn, onChanged)
    local initText = (getgenv().Xenon[key] ~= nil and tostring(getgenv().Xenon[key]) ~= "") and tostring(getgenv().Xenon[key]) or "List"
    local _, _, badge = addActionBtn(parentPage, titleText, function(_, bg)
        openPickerPopup(
            titleText,
            getOptionsFn,
            function() return getgenv().Xenon[key] end,
            function(picked)
                getgenv().Xenon[key] = picked
                bg.Text = tostring(picked)
                if onChanged then onChanged(picked) end
            end
        )
    end, initText, Theme.GreenSoft, Theme.Green)
    badge.Size = UDim2.new(0, 96, 0, 20)
    return badge
end

local function runCommF(...)
    local args = { ... }
    pcall(function()
        local cf = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
        if cf then cf:InvokeServer(unpack(args)) end
    end)
end

updateRangeMode = function(selectedMode)
    local C = getgenv().Xenon
    C.NormalZone_Active = (selectedMode == "Normal")
    C.SuperZone_Active = (selectedMode == "Super")
    C.Aim360 = (selectedMode == "360")

    setButtonState("NormalZone_Active", C.NormalZone_Active)
    setButtonState("SuperZone_Active", C.SuperZone_Active)
    setButtonState("Aim360", C.Aim360)

    ZoneDragButton.Visible = C.ShowZone and not C.Aim360
end

local function getOtherPlayerNames()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then table.insert(t, p.Name) end
    end
    table.sort(t)
    return t
end

-- ==========================================
-- 0. HOME TAB
-- ==========================================
addSection(homePage, "Player Info", Theme.Green)

local profileCard = Instance.new("Frame", homePage)
profileCard.Size = UDim2.new(1, -8, 0, 52)
profileCard.BackgroundColor3 = Theme.CardBg
profileCard.ZIndex = 2
profileCard:SetAttribute("SearchTag", "home profile player info")
Instance.new("UICorner", profileCard).CornerRadius = UDim.new(0, 8)
local pStroke = Instance.new("UIStroke", profileCard)
pStroke.Color = Color3.new(1, 1, 1)
pStroke.Thickness = 1.1
pStroke.Transparency = 0.2
addBlackRedGradient(pStroke, 45)

local avatarImg = Instance.new("ImageLabel", profileCard)
avatarImg.Size = UDim2.new(0, 38, 0, 38)
avatarImg.Position = UDim2.new(0, 8, 0.5, -19)
avatarImg.BackgroundColor3 = Theme.BgDark
avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150"
avatarImg.ZIndex = 3
Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)
local avStroke = Instance.new("UIStroke", avatarImg)
avStroke.Color = Theme.Green
avStroke.Thickness = 1.5

local dispLbl = Instance.new("TextLabel", profileCard)
dispLbl.Size = UDim2.new(1, -56, 0, 20)
dispLbl.Position = UDim2.new(0, 52, 0, 6)
dispLbl.BackgroundTransparency = 1
dispLbl.Text = LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ")"
dispLbl.TextColor3 = Theme.TextPrimary
dispLbl.TextXAlignment = Enum.TextXAlignment.Left
dispLbl.Font = Enum.Font.GothamBold
dispLbl.TextSize = 12
dispLbl.ZIndex = 3

local statusLbl = Instance.new("TextLabel", profileCard)
statusLbl.Size = UDim2.new(1, -56, 0, 18)
statusLbl.Position = UDim2.new(0, 52, 0, 26)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "ID: " .. tostring(LocalPlayer.UserId) .. "  •  Xenon Black/Red"
statusLbl.TextColor3 = Theme.Red
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.Font = Enum.Font.GothamSemibold
statusLbl.TextSize = 10
statusLbl.ZIndex = 3

addSection(homePage, "Quick Controls", Theme.Red)
addBtn(homePage, "Text Overlay (ESP / Zone)", "TextOverlayEnabled")
addBtn(homePage, "Game Sound", "SoundEnabled", function()
    applyGameAudio()
end)
addSlider(homePage, "Volume (%)", "MasterVolume", 0, 100, 1, false, function()
    applyGameAudio()
end)
addPickerRow(homePage, "Language", "Language", function()
    return { "EN", "VI" }
end)

addSection(homePage, "Save & Restore", Theme.Green)
addActionBtn(homePage, "Save Home & Menu Settings", function(_, bg)
    SaveSettings()
    bg.Text = "SAVED"
    bg.BackgroundColor3 = Theme.GreenSoft
    bg.TextColor3 = Theme.Green
    task.delay(1, function()
        bg.Text = "SAVE"
        bg.BackgroundColor3 = Theme.RedSoft
        bg.TextColor3 = Theme.Red
    end)
end, "SAVE", Theme.RedSoft, Theme.Red)

addActionBtn(homePage, "Reset Floating Button Positions", function(_, bg)
    applyDefaultPos()
    bg.Text = "DONE"
    bg.BackgroundColor3 = Theme.GreenSoft
    bg.TextColor3 = Theme.Green
    task.delay(1, function()
        bg.Text = "RESET"
        bg.BackgroundColor3 = Theme.RedSoft
        bg.TextColor3 = Theme.Red
    end)
end, "RESET", Theme.RedSoft, Theme.Red)

-- ==========================================
-- 1. PVP TAB
-- ==========================================
addSection(pvpPage, "Movement & Speed", Theme.Green)
addBtn(pvpPage, "Speed", "Speed_Active")
addSlider(pvpPage, "Walk Speed", "WalkSpeedValue", 16, 150, 1, false)
addBtn(pvpPage, "Jump Button", "Jump_Active", function(v) JumpBtn.Visible = v end)
addBtn(pvpPage, "Super Dash (~200m)", "SuperDash_Active", function(v) DashBtn.Visible = v end)

addSection(pvpPage, "PVP Combat", Theme.Red)
addBtn(pvpPage, "Player Hitbox", "HB")
addBtn(pvpPage, "Lock Players", "CamLock_Player", function(v)
    CamBtn.Visible = v or getgenv().Xenon.CamLock_Active
end)
addBtn(pvpPage, "Silent Aim Player", "SilentAim_Player", function(v)
    AimBtn.Visible = v or getgenv().Xenon.Aim_Active
    setButtonState("Aim_Active", v)
end)
addBtn(pvpPage, "V4 Button (Y)", "V4_Active", function(v) V4Btn.Visible = v end)

-- ==========================================
-- 2. COMBAT TAB
-- ==========================================
addSection(combatPage, "Fast Attack", Theme.Green)
addPickerRow(combatPage, "Fast Attack Mode", "FastAttackMode", function()
    return { "Mode 1", "Mode 2" }
end)
addBtn(combatPage, "Fast Attack Mobs", "FastAttackMobs")
addBtn(combatPage, "Fast Attack Player", "FastAttackPlayer")
addBtn(combatPage, "Fruit M1", "FruitM1")
addBtn(combatPage, "Void Fruit M1", "VoidFruitM1")

addSection(combatPage, "Auto Assist", Theme.Red)
addBtn(combatPage, "Auto Haki (Buso)", "AutoHaki")
addBtn(combatPage, "Auto Ken (Observation)", "AutoKen")
addBtn(combatPage, "Auto Race V3", "AutoV3")
addBtn(combatPage, "Auto Race V4", "AutoV4")
addBtn(combatPage, "Auto Flee (Run when low)", "AutoFlee")
addSlider(combatPage, "Flee HP Threshold (%)", "AutoFleeHP", 1, 100, 1, false)

-- ==========================================
-- 3. AIM & ESP TAB (AIM 360° PLACED ONLY IN AIM)
-- ==========================================
addSection(aimEspPage, "Aim", Theme.Green)
addBtn(aimEspPage, "Aim 360°", "Aim360", function(v)
    if v then updateRangeMode("360") end
end)

addPickerRow(aimEspPage, "Select Player", "SelectedAimPlayer", getOtherPlayerNames)
addBtn(aimEspPage, "Aim Selected Player", "AimSelectedPlayer_Active")
addPickerRow(aimEspPage, "Aim Mode", "AimMode", function()
    return { "Nearest", "Auto aim" }
end)
addBtn(aimEspPage, "Ignore PVP Off", "IgnorePvPOff")
addBtn(aimEspPage, "Ignore Same Team", "IgnoreSameTeam")
addBtn(aimEspPage, "Ignore Safe Zone", "IgnoreSafeZone")
addSlider(aimEspPage, "Aim Range", "SilentAimPlayerRange", 50, 1000, 10, false)
addSlider(aimEspPage, "Camera Smoothness", "Smoothness", 0.01, 1, 0.01, true)
addSlider(aimEspPage, "Prediction Strength", "PredictionStrength", 0, 0.5, 0.005, true)
addSlider(aimEspPage, "Zone Radius", "FOV", 20, 800, 5, false)

-- RJR ESP
local rjrRunning = false
local rjrObjs = {}
getgenv().XenonRJRESPObjs = rjrObjs
local rjrCache = {}

local function removeRJR(plr)
    local o = rjrObjs[plr]
    if o then
        pcall(function()
            if o.gui then o.gui:Destroy() end
            if o.highlight then o.highlight:Destroy() end
        end)
        rjrObjs[plr] = nil
    end
end

local function createRJR(plr)
    if plr == LocalPlayer or not plr.Character then return end
    local head = plr.Character:FindFirstChild("Head")
    if not head then return end
    local bb = Instance.new("BillboardGui")
    bb.Adornee = head
    bb.Size = UDim2.new(0, 220, 0, 140)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextSize = tonumber(getgenv().Xenon.RJR_ESP_TextSize) or 14
    lbl.RichText = true
    lbl.Font = Enum.Font.SourceSansBold
    lbl.TextStrokeTransparency = 0
    lbl.Parent = bb

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -60, 0, 6)
    bar.Position = UDim2.new(0.5, 0, 1, -8)
    bar.AnchorPoint = Vector2.new(0.5, 1)
    bar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    bar.Visible = false
    bar.Parent = bb

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Green
    fill.BorderSizePixel = 0
    fill.Parent = bar

    rjrObjs[plr] = { gui = bb, label = lbl, bar = bar, fill = fill, char = plr.Character }
end

local function tickRJR()
    local C = getgenv().Xenon
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        local char = plr.Character
        local head = char and char:FindFirstChild("Head")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not head or not hum or not hrp or hum.Health <= 0 or hum.MaxHealth <= 0 then
            removeRJR(plr)
            continue
        end
        local o = rjrObjs[plr]
        if not o or o.char ~= char or not o.gui.Parent then
            removeRJR(plr)
            createRJR(plr)
            o = rjrObjs[plr]
        end
        if not o then continue end

        local c = rjrCache[plr]
        if not c or tick() - c.t > 5 then
            c = { lvl = "?", fruit = "None", bty = 0, t = tick() }
            pcall(function() c.lvl = plr.Data.Level.Value end)
            pcall(function()
                local f = plr.Data.DevilFruit.Value
                if f and tostring(f) ~= "" and tostring(f) ~= "None" then c.fruit = tostring(f) end
            end)
            pcall(function() c.bty = plr.leaderstats["Bounty/Honor"].Value end)
            rjrCache[plr] = c
        end

        local teamName = (plr.Team and plr.Team.Name) or ""
        local teamCol = teamName == "Marines" and Color3.fromRGB(0, 170, 255) or (teamName == "Pirates" and Theme.Red or Color3.fromRGB(255, 255, 0))
        local teamTag = teamName == "Marines" and "Marines" or (teamName == "Pirates" and "Pirates" or "Unknown")
        local dist = math.floor((hrp.Position - myRoot.Position).Magnitude)
        local hpPct = math.floor((hum.Health / hum.MaxHealth) * 100)
        local showBar = (C.RJR_ESP_Layout == "Health Bar Style")

        o.bar.Visible = showBar and C.TextOverlayEnabled
        if showBar then
            o.fill.Size = UDim2.new(math.clamp(hpPct / 100, 0, 1), 0, 1, 0)
            o.fill.BackgroundColor3 = hpPct > 50 and Theme.Green or (hpPct > 25 and Color3.fromRGB(255, 200, 0) or Theme.Red)
        end

        local lines = {}
        if C.TextOverlayEnabled then
            if C.RJR_ESP_Name then
                table.insert(lines, string.format("[%s] <font color=\"rgb(%d,%d,%d)\">%s</font>", teamTag, math.floor(teamCol.R * 255), math.floor(teamCol.G * 255), math.floor(teamCol.B * 255), plr.Name))
            end
            if C.RJR_ESP_Level then table.insert(lines, "<font color=\"rgb(220,40,40)\">Lv." .. tostring(c.lvl) .. "</font>") end
            if C.RJR_ESP_Fruit then table.insert(lines, "<font color=\"rgb(255,105,180)\">Fruit: " .. c.fruit .. "</font>") end
            if C.RJR_ESP_Bounty then
                local bStr = c.bty >= 1000000 and string.format("%.1fM", c.bty / 1000000) or string.format("%.1fK", c.bty / 1000)
                table.insert(lines, "<font color=\"rgb(255,215,0)\">Bounty: " .. bStr .. "</font>")
            end
            if C.RJR_ESP_Distance then table.insert(lines, "<font color=\"rgb(0,255,255)\">" .. tostring(dist) .. "m</font>") end
            if C.RJR_ESP_HP and not showBar then table.insert(lines, "<font color=\"rgb(255,80,80)\">HP " .. tostring(hpPct) .. "%</font>") end
        end
        o.label.Text = table.concat(lines, "\n")

        if C.RJR_ESP_Highlight then
            if not o.highlight or not o.highlight.Parent then
                local hl = Instance.new("Highlight")
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.FillTransparency = 0.5
                hl.Parent = char
                o.highlight = hl
            end
            o.highlight.FillColor = teamCol
            o.highlight.OutlineColor = teamCol
        elseif o.highlight then
            o.highlight:Destroy()
            o.highlight = nil
        end
    end
end

local function setRJRESP(on)
    rjrRunning = on
    if on then
        for _, p in ipairs(Players:GetPlayers()) do createRJR(p) end
        task.spawn(function()
            while rjrRunning do
                pcall(tickRJR)
                task.wait(0.1)
            end
        end)
    else
        for p in pairs(rjrObjs) do removeRJR(p) end
    end
end
Players.PlayerRemoving:Connect(function(p) removeRJR(p); rjrCache[p] = nil end)

addSection(aimEspPage, "ESP Display (RJR)", Theme.Red)
addBtn(aimEspPage, "Enable RJR ESP", "RJR_ESPEnabled", setRJRESP)
addPickerRow(aimEspPage, "Display Style", "RJR_ESP_Layout", function()
    return { "Classic", "Health Bar Style" }
end)
addBtn(aimEspPage, "Show Name & Team", "RJR_ESP_Name")
addBtn(aimEspPage, "Show Level", "RJR_ESP_Level")
addBtn(aimEspPage, "Show Devil Fruit", "RJR_ESP_Fruit")
addBtn(aimEspPage, "Show Bounty", "RJR_ESP_Bounty")
addBtn(aimEspPage, "Show Distance", "RJR_ESP_Distance")
addBtn(aimEspPage, "Show HP Percentage", "RJR_ESP_HP")
addBtn(aimEspPage, "Highlight Character", "RJR_ESP_Highlight")

-- ==========================================
-- 4. SHOP TAB
-- ==========================================
addSection(shopPage, "Stats, Race & Faction", Theme.Green)
addActionBtn(shopPage, "Refund Stats", function() runCommF("BlackbeardReward", "Refund", "2") end, "2.5K F")
addActionBtn(shopPage, "Random Race Reroll", function() runCommF("BlackbeardReward", "Reroll", "2") end, "3K F")
addActionBtn(shopPage, "Switch To Ghoul Race", function() runCommF("Ectoplasm", "Change", 4) end, "CHANGE")
addActionBtn(shopPage, "Switch To Cyborg Race", function() runCommF("CyborgTrainer", "Buy") end, "CHANGE")
addActionBtn(shopPage, "Join Pirates", function() runCommF("SetTeam", "Pirates") end, "TEAM")
addActionBtn(shopPage, "Join Marines", function() runCommF("SetTeam", "Marines") end, "TEAM")

addSection(shopPage, "Devil Fruits", Theme.Red)
addActionBtn(shopPage, "Random Fruit Spin (Gacha)", function() runCommF("Cousin", "Buy") end, "SPIN")
addActionBtn(shopPage, "Store All Fruits In Inventory", function()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChild("Backpack")
    for _, container in ipairs({ bp, char }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and string.find(item.Name, "Fruit") then
                    local originalName = item:GetAttribute("OriginalName") or item.Name
                    runCommF("StoreFruit", originalName, item)
                end
            end
        end
    end
end, "STORE")

addSection(shopPage, "Fighting Styles", Theme.Green)
local fightingStyles = {
    { "Black Leg", "BuyBlackLeg" },
    { "Electro", "BuyElectro" },
    { "Fishman Karate", "BuyFishmanKarate" },
    { "Dragon Claw", "BlackbeardReward", "DragonClaw", "2" },
    { "Superhuman", "BuySuperhuman" },
    { "Death Step", "BuyDeathStep" },
    { "Sharkman Karate", "BuySharkmanKarate" },
    { "Electric Claw", "BuyElectricClaw" },
    { "Dragon Talon", "BuyDragonTalon" },
    { "Godhuman", "BuyGodhuman" },
    { "Sanguine Art", "BuySanguineArt" },
}
for _, fs in ipairs(fightingStyles) do
    addActionBtn(shopPage, "Learn " .. fs[1], function()
        if fs[3] then runCommF(fs[2], fs[3], fs[4]) else runCommF(fs[2]) end
    end, "LEARN", Theme.GreenSoft, Theme.Green)
end

addSection(shopPage, "Basic Skills", Theme.Red)
addActionBtn(shopPage, "Buy Air Jump (Geppo)", function() runCommF("BuyHaki", "Geppo") end, "BUY")
addActionBtn(shopPage, "Buy Armament Haki (Aura)", function() runCommF("BuyHaki", "Buso") end, "BUY")
addActionBtn(shopPage, "Buy Flash Step (Soru)", function() runCommF("BuyHaki", "Soru") end, "BUY")
addActionBtn(shopPage, "Buy Observation Haki (Instinct)", function() runCommF("KenTalk", "Buy") end, "BUY")

addSection(shopPage, "Swords, Guns & Accessories", Theme.Green)
local weapons = {
    { "Dual Katana", "BuyItem", "Dual Katana" },
    { "Iron Mace", "BuyItem", "Iron Mace" },
    { "Pipe", "BuyItem", "Pipe" },
    { "Bisento", "BuyItem", "Bisento" },
    { "Soul Cane", "BuyItem", "Soul Cane" },
    { "Kabucha (Gun)", "BlackbeardReward", "Slingshot", "2" },
    { "Bizarre Rifle", "Ectoplasm", "Buy", 1 },
    { "Black Cape", "BuyItem", "Black Cape" },
    { "Swordsman Hat", "BuyItem", "Swordsman Hat" },
    { "Tomoe Ring", "BuyItem", "Tomoe Ring" },
}
for _, wp in ipairs(weapons) do
    addActionBtn(shopPage, "Buy " .. wp[1], function()
        if wp[4] then runCommF(wp[2], wp[3], wp[4]) else runCommF(wp[2], wp[3]) end
    end, "BUY", Theme.GreenSoft, Theme.Green)
end

-- ==========================================
-- 5. TELEPORT TAB
-- ==========================================
local activeTw, tpConn, chaseConn, chaseMode = nil, nil, nil, nil
local function cancelTw()
    if activeTw then pcall(function() activeTw:Cancel() end); activeTw = nil end
end
local function setCollide(on)
    local c = LocalPlayer.Character
    if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = on end
    end
end
local function goTween(cf, spd)
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end
    spd = math.clamp(tonumber(spd) or 180, 1, 500)
    local d = (cf.Position - hrp.Position).Magnitude
    cancelTw()
    setCollide(false)
    activeTw = TweenService:Create(hrp, TweenInfo.new(d / spd, Enum.EasingStyle.Linear), { CFrame = cf })
    activeTw:Play()
    activeTw.Completed:Connect(function() setCollide(true) end)
end
local function stopChase()
    chaseMode = nil
    if chaseConn then chaseConn:Disconnect(); chaseConn = nil end
    cancelTw()
end
local function startChase(mode)
    stopChase()
    chaseMode = mode
    chaseConn = RunService.Stepped:Connect(function()
        if not chaseMode then return end
        local C = getgenv().Xenon
        local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not myHRP then return end
        local targetHRP = nil
        if chaseMode == "player" then
            local p = Players:FindFirstChild(C.SelectPly or "")
            targetHRP = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        elseif chaseMode == "nearest" then
            local best = math.huge
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local h = p.Character:FindFirstChild("HumanoidRootPart")
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if h and hum and hum.Health > 0 then
                        local d = (h.Position - myHRP.Position).Magnitude
                        if d < best then best, targetHRP = d, h end
                    end
                end
            end
        end
        if not targetHRP then return end
        local off = Vector3.new(C.TeleportOffsetX or 0, C.TeleportOffsetY or 0, C.TeleportOffsetZ or 0)
        if (myHRP.Position - targetHRP.Position).Magnitude <= 70 then
            cancelTw()
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.CFrame = targetHRP.CFrame + off
        else
            goTween(targetHRP.CFrame + off, C.TweenSpeed)
        end
    end)
end

addSection(tpPage, "Teleport To Player", Theme.Green)
addPickerRow(tpPage, "Select Player", "SelectPly", getOtherPlayerNames)

addBtn(tpPage, "Tween To Player", "TeleportPly", function(v)
    if tpConn then tpConn:Disconnect(); tpConn = nil end
    if v then
        tpConn = RunService.Stepped:Connect(function()
            if not getgenv().Xenon.TeleportPly then return end
            local C = getgenv().Xenon
            local p = Players:FindFirstChild(C.SelectPly or "")
            local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if r then goTween(r.CFrame + Vector3.new(C.TeleportOffsetX or 0, C.TeleportOffsetY or 0, C.TeleportOffsetZ or 0), C.TweenSpeed) end
        end)
    else
        cancelTw()
    end
end)
addBtn(tpPage, "Lock 2 (Stick Close)", "Lock2", function(v)
    if v then setButtonState("TweenNearest", false); startChase("player") else stopChase() end
end)
addBtn(tpPage, "Tween Nearest Player", "TweenNearest", function(v)
    if v then setButtonState("Lock2", false); startChase("nearest") else stopChase() end
end)
addBtn(tpPage, "Spectate", "SpectatePlys", function(v)
    if v then
        task.spawn(function()
            repeat
                task.wait(0.1)
                local p = Players:FindFirstChild(getgenv().Xenon.SelectPly or "")
                local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                if not h or h.Health <= 0 then
                    setButtonState("SpectatePlys", false)
                    break
                end
                Camera.CameraSubject = h
            until not getgenv().Xenon.SpectatePlys
            local mh = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if mh then Camera.CameraSubject = mh end
        end)
    end
end)
addSlider(tpPage, "Tween Speed", "TweenSpeed", 10, 500, 5, false)
addSlider(tpPage, "Offset Y Height", "TeleportOffsetY", -100, 100, 1, false)

local World2 = game.PlaceId == 4442272183 or game.PlaceId == 79091703265657
local World3 = game.PlaceId == 7449423635 or game.PlaceId == 100117331123089
local points = World2 and {
    { name = "Mansion (Sea 2)", pos = Vector3.new(-390, 332, 673) },
    { name = "Swan Room", pos = Vector3.new(2285, 15, 905) },
} or (World3 and {
    { name = "Castle On The Sea", pos = Vector3.new(-4999.45, 314.56, -3010.54) },
    { name = "Floating Turtle", pos = Vector3.new(-11352.54, 331.77, -10368.93) },
    { name = "Mansion (Sea 3)", pos = Vector3.new(-12592.93, 336.96, -7470.36) },
    { name = "Hydra Island", pos = Vector3.new(5404.45, 1004.13, 506.21) },
} or {})

if #points > 0 then
    addSection(tpPage, "Quick Teleport Locations", Theme.Red)
    for _, pt in ipairs(points) do
        addActionBtn(tpPage, pt.name, function()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                setCollide(false)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.new(pt.pos)
                runCommF("requestEntrance", pt.pos)
            end
        end, "TP", Theme.GreenSoft, Theme.Green)
    end
end

-- ==========================================
-- 6. UTILITIES TAB
-- ==========================================
local jumpConn, noclipConn, walkWaterT, remWaterT, clickJumpConn, bringConn

addSection(miscPage, "Movement & Character", Theme.Green)
addSlider(miscPage, "Translate Speed", "translateSpeed", 16, 500, 2, false)
addBtn(miscPage, "Translate Accel", "translateAccel", function(v)
    if not v then
        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed = 16 end
    end
end)
addSlider(miscPage, "Jump Height", "jumpHeight", 50, 500, 5, false)
addBtn(miscPage, "Jump Enabled", "jumpEnabled", function(v)
    local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if h then
        if h.UseJumpPower then h.JumpPower = v and (getgenv().Xenon.jumpHeight or 50) or 50
        else h.JumpHeight = v and (getgenv().Xenon.jumpHeight or 50) or 7.2 end
    end
end)
addBtn(miscPage, "Infinite Jump", "InfiniteJump", function(v)
    if jumpConn then jumpConn:Disconnect(); jumpConn = nil end
    if v then
        jumpConn = UserInputService.JumpRequest:Connect(function()
            if not getgenv().Xenon.InfiniteJump then return end
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if h and r and h.Health > 0 then
                h:ChangeState(Enum.HumanoidStateType.Jumping)
                r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, 65, r.AssemblyLinearVelocity.Z)
            end
        end)
    end
end)
addBtn(miscPage, "Noclip (Through Walls)", "Noclip", function(v)
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    if v then
        noclipConn = RunService.Stepped:Connect(function()
            if not getgenv().Xenon.Noclip then return end
            local c = LocalPlayer.Character
            if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
        end)
    end
end)
addBtn(miscPage, "Dodge No Cooldown", "DodgeNoCooldown", function(v)
    if v and getgc and getupvalues and setupvalue then
        task.spawn(function()
            while getgenv().Xenon.DodgeNoCooldown do
                for _, fn in ipairs(getgc()) do
                    if typeof(fn) == "function" and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Dodge") then
                        pcall(function()
                            if getfenv(fn).script == LocalPlayer.Character.Dodge then
                                for i, uv in ipairs(getupvalues(fn)) do
                                    if tostring(uv) == "0.4" then setupvalue(fn, i, 0) end
                                end
                            end
                        end)
                    end
                end
                task.wait(0.25)
            end
        end)
    end
end)
addBtn(miscPage, "Dash Length", "DashLengthEnabled", function(v)
    local c = LocalPlayer.Character
    if c then
        c:SetAttribute("DashLength", v and (getgenv().Xenon.DashLength or 5) or 1)
        c:SetAttribute("DashLengthAir", v and (getgenv().Xenon.DashLength or 5) or 1)
    end
end)
addSlider(miscPage, "Dash Length Value", "DashLength", 1, 200, 1, false)
addBtn(miscPage, "Click Jump (Click to teleport)", "ClickJump", function(v)
    if clickJumpConn then clickJumpConn:Disconnect(); clickJumpConn = nil end
    if v then
        clickJumpConn = UserInputService.InputBegan:Connect(function(inp, gp)
            if gp or not getgenv().Xenon.ClickJump or inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local ok, ray = pcall(function() return Camera:ViewportPointToRay(UserInputService:GetMouseLocation().X, UserInputService:GetMouseLocation().Y) end)
                if ok and ray and ray.Direction.Magnitude > 0.001 then
                    r.AssemblyLinearVelocity = Vector3.zero
                    r.CFrame = CFrame.new(r.Position + ray.Direction.Unit * 300)
                end
            end
        end)
    end
end)
addBtn(miscPage, "Bring Mobs", "BringMobs", function(v)
    if bringConn then bringConn:Disconnect(); bringConn = nil end
    if v then
        bringConn = RunService.Heartbeat:Connect(function()
            if not getgenv().Xenon.BringMobs then return end
            local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local enemies = Workspace:FindFirstChild("Enemies")
            if not r or not enemies then return end
            pcall(function()
                if sethiddenproperty then sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge) end
                local feet = r.Position - Vector3.new(0, 17, 0)
                for _, m in ipairs(enemies:GetChildren()) do
                    local mr = m:FindFirstChild("HumanoidRootPart")
                    local mh = m:FindFirstChildOfClass("Humanoid")
                    if mr and mh and mh.Health > 0 and (mr.Position - feet).Magnitude <= 500 then
                        mh.WalkSpeed = 0; mr.CanCollide = false; mr.CFrame = CFrame.new(feet)
                    end
                end
            end)
        end)
    end
end)

addSection(miscPage, "Environment & Graphics", Theme.Red)
addBtn(miscPage, "Walk On Water", "WalkOnWater", function(v)
    if walkWaterT then task.cancel(walkWaterT); walkWaterT = nil end
    if v then
        walkWaterT = task.spawn(function()
            while getgenv().Xenon.WalkOnWater do
                pcall(function()
                    local wb = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("WaterBase-Plane")
                    if wb then wb.Size = Vector3.new(1000, 112, 1000) end
                end)
                task.wait(0.2)
            end
        end)
    else
        pcall(function()
            local wb = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("WaterBase-Plane")
            if wb then wb.Size = Vector3.new(1000, 80, 1000) end
        end)
    end
end)
addBtn(miscPage, "Remove Water", "RemoveWater", function(v)
    if remWaterT then task.cancel(remWaterT); remWaterT = nil end
    if v then
        remWaterT = task.spawn(function()
            while getgenv().Xenon.RemoveWater do
                pcall(function()
                    local wb = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("WaterBase-Plane")
                    if wb then wb:Destroy() end
                end)
                task.wait(5)
            end
        end)
    end
end)
addBtn(miscPage, "Remove Lava", "RemoveLava", function(v)
    if v then
        for _, o in ipairs(Workspace:GetDescendants()) do
            if o.Name == "Lava" or o.Name == "LavaParts" then pcall(function() o:Destroy() end) end
        end
    end
end)
addBtn(miscPage, "Remove Fog", "RemoveFog", function(v)
    if v then
        pcall(function()
            Lighting.FogEnd = 9e9
            if Lighting:FindFirstChild("LightingLayers") then Lighting.LightingLayers:Destroy() end
            if Lighting:FindFirstChild("Sky") then Lighting.Sky:Destroy() end
        end)
    end
end)
addActionBtn(miscPage, "FPS Boost (Reduce Lag)", function()
    pcall(function()
        for _, d in ipairs(game:GetDescendants()) do
            if d:IsA("BasePart") then d.Material = Enum.Material.Plastic; d.Reflectance = 0
            elseif d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1
            elseif d:IsA("ParticleEmitter") or d:IsA("Trail") then d.Lifetime = NumberRange.new(0)
            elseif d:IsA("Fire") or d:IsA("SpotLight") or d:IsA("Smoke") then d.Enabled = false end
        end
    end)
end, "OPTIMIZE", Theme.GreenSoft, Theme.Green)
addActionBtn(miscPage, "Unlock FPS (999)", function()
    if setfpscap then pcall(setfpscap, 999) end
end, "UNLOCK", Theme.GreenSoft, Theme.Green)

-- ==========================================
-- 7. SERVER TAB (SERVER HOP WITH SELECTION LIST)
-- ==========================================
addSection(serverPage, "Server Hop", Theme.Green)
addPickerRow(serverPage, "Region", "ServerRegion", function()
    return { "Singapore", "Oregon", "Florida", "Texas", "California", "Hong Kong", "Germany", "Brazil" }
end)
addPickerRow(serverPage, "Player Count", "HopPlayerRange", function()
    return { "1-12", "3-12", "5-12", "7-12", "9-12" }
end, function(lbl)
    local a, b = tostring(lbl):match("(%d+)%-(%d+)")
    getgenv().Xenon.HopMinPlayers = tonumber(a) or 1
    getgenv().Xenon.HopMaxPlayers = tonumber(b) or 12
end)
addPickerRow(serverPage, "Bounty Level", "HopBountyRange", function()
    return { "Above 3M", "Above 5M", "Above 10M", "Above 15M", "Above 25M" }
end, function(lbl)
    local numStr = tostring(lbl):match("([%d%.]+)")
    getgenv().Xenon.HopMinBounty = (tonumber(numStr) or 3) * 1000000 + 1
end)
addActionBtn(serverPage, "Find & Switch Server (Server Hop)", function(_, bg)
    if getgenv().XenonHopping then return end
    getgenv().XenonHopping = true
    bg.Text = "SEARCHING..."
    task.spawn(function()
        local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        if browser then
            local C = getgenv().Xenon
            local regQ = tostring(C.ServerRegion or ""):lower()
            if regQ == "germany" then regQ = "germany" end
            for page = 1, 50 do
                local ok, list = pcall(function() return browser:InvokeServer(page) end)
                if ok and type(list) == "table" then
                    for jobId, info in pairs(list) do
                        if jobId ~= game.JobId and type(info) == "table" then
                            local reg = tostring(info.Region or ""):lower()
                            local cnt = tonumber(info.Count) or 0
                            local bty = tonumber(info.Bounty) or 0
                            if (regQ == "" or reg:find(regQ, 1, true)) and cnt >= C.HopMinPlayers and cnt <= C.HopMaxPlayers and bty >= C.HopMinBounty then
                                pcall(function() browser:InvokeServer("teleport", jobId) end)
                                task.wait(2)
                                getgenv().XenonHopping = false
                                bg.Text = "HOP"
                                return
                            end
                        end
                    end
                end
                task.wait(0.05)
            end
        end
        getgenv().XenonHopping = false
        bg.Text = "RETRY"
        task.wait(1.5)
        bg.Text = "HOP"
    end)
end, "HOP")
addActionBtn(serverPage, "Rejoin Current Server", function()
    pcall(function() ReplicatedStorage:WaitForChild("__ServerBrowser"):InvokeServer("teleport", game.JobId) end)
end, "REJOIN", Theme.GreenSoft, Theme.Green)
addActionBtn(serverPage, "Copy JobId", function(_, bg)
    if setclipboard then pcall(setclipboard, tostring(game.JobId)) end
    bg.Text = "COPIED"
    task.delay(1, function() bg.Text = "COPY" end)
end, "COPY", Theme.GreenSoft, Theme.Green)

-- ==========================================
-- 8. SUPER POWER TAB
-- ==========================================
addSection(superBaKhiPage, "Special Power", Theme.Red)
addBtn(superBaKhiPage, "Kill Aura", "KA")
addBtn(superBaKhiPage, "Truck Hitbox (Size 80)", "SuperHB")
addBtn(superBaKhiPage, "Aim NPC", "SilentAim_NPC")
addBtn(superBaKhiPage, "Fast Attack", "FastAttack")

-- Boat Noclip
do
    local BoatNoclip = { gen = 0, boat = nil, saved = setmetatable({}, { __mode = "k" }) }
    local function strip(p)
        if p:IsA("BasePart") and p.CanCollide then
            BoatNoclip.saved[p] = true
            p.CanCollide = false
        end
    end
    local function clear()
        for p in pairs(BoatNoclip.saved) do
            BoatNoclip.saved[p] = nil
            if p.Parent then pcall(function() p.CanCollide = true end) end
        end
        BoatNoclip.boat = nil
    end
    local function riding()
        local ch = LocalPlayer.Character
        local hm = ch and ch:FindFirstChildOfClass("Humanoid")
        local st = hm and hm.SeatPart
        if not st then return nil end
        local boats = Workspace:FindFirstChild("Boats")
        if boats then
            for _, b in ipairs(boats:GetChildren()) do
                if st:IsDescendantOf(b) then return b end
            end
        end
        return nil
    end
    addBtn(superBaKhiPage, "Boat Noclip (Boat Through Objects)", "BoatNoclip", function(v)
        BoatNoclip.gen += 1
        local g = BoatNoclip.gen
        if v then
            task.spawn(function()
                while BoatNoclip.gen == g and getgenv().Xenon.BoatNoclip do
                    pcall(function()
                        local b = riding()
                        if b ~= BoatNoclip.boat then clear(); BoatNoclip.boat = b end
                        if b then
                            for _, d in ipairs(b:GetDescendants()) do strip(d) end
                            if LocalPlayer.Character then
                                for _, d in ipairs(LocalPlayer.Character:GetDescendants()) do strip(d) end
                            end
                        end
                    end)
                    task.wait(0.1)
                end
            end)
        else
            clear()
        end
    end)
end

-- ==========================================
-- 9. BUTTONS & SETTINGS TAB
-- ==========================================
addSection(utilityPage, "Display & Floating Buttons", Theme.Green)
addBtn(utilityPage, "ESP Box + Distance", "ESP")
addBtn(utilityPage, "Show Lock Button", "CamLock_Active", function(v)
    CamBtn.Visible = v or getgenv().Xenon.CamLock_Player
    if not v then setButtonState("CamLock_Player", false) end
end)
addBtn(utilityPage, "Show Aim Button", "Aim_Active", function(v)
    AimBtn.Visible = v or getgenv().Xenon.SilentAim_Player
    if not v then setButtonState("SilentAim_Player", false) end
end)
addBtn(utilityPage, "Show Zone Circle", "ShowZone", function(v)
    ZoneDragButton.Visible = v and not getgenv().Xenon.Aim360
end)
addBtn(utilityPage, "Normal Zone Mode", "NormalZone_Active", function(v)
    if v then updateRangeMode("Normal") end
end)
addBtn(utilityPage, "Super Zone Mode", "SuperZone_Active", function(v)
    if v then updateRangeMode("Super") end
end)

addSection(utilityPage, "Configuration", Theme.Red)
addActionBtn(utilityPage, "Save Current Configuration", function(_, bg)
    SaveSettings()
    bg.Text = "SAVED"
    task.delay(1, function() bg.Text = "SAVE" end)
end, "SAVE")
addActionBtn(utilityPage, "Reset Floating Button Positions", function(_, bg)
    applyDefaultPos()
    bg.Text = "DONE"
    task.delay(1, function() bg.Text = "RESET" end)
end, "RESET")

-- Sync initial state after LoadSettings
CamBtn.Visible = getgenv().Xenon.CamLock_Player or getgenv().Xenon.CamLock_Active
AimBtn.Visible = getgenv().Xenon.SilentAim_Player or getgenv().Xenon.Aim_Active
JumpBtn.Visible = getgenv().Xenon.Jump_Active
V4Btn.Visible = getgenv().Xenon.V4_Active
DashBtn.Visible = getgenv().Xenon.SuperDash_Active
if getgenv().Xenon.Aim360 then updateRangeMode("360")
elseif getgenv().Xenon.SuperZone_Active then updateRangeMode("Super")
else updateRangeMode("Normal") end
if getgenv().Xenon.RJR_ESPEnabled then setRJRESP(true) end

Toggle.MouseButton1Click:Connect(function()
    Main.Visible = not Main.Visible
end)

local function drag(gui)
    local d, s, sp
    gui.InputBegan:Connect(function(i)
        if not getgenv().Xenon.LockButtons and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            d = true; s = i.Position; sp = gui.Position
        end
    end)
    gui.InputChanged:Connect(function(i)
        if not getgenv().Xenon.LockButtons and d and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local delta = i.Position - s
            gui.Position = UDim2.new(sp.X.Scale, sp.X.Offset + delta.X, sp.Y.Scale, sp.Y.Offset + delta.Y)
        end
    end)
    gui.InputEnded:Connect(function() d = false end)
end
for _, b in ipairs({ CamBtn, AimBtn, JumpBtn, V4Btn, DashBtn }) do drag(b) end

CamBtn.MouseButton1Click:Connect(function()
    getgenv().Xenon.LockEnabled = not getgenv().Xenon.LockEnabled
    CamBtn.BackgroundColor3 = getgenv().Xenon.LockEnabled and Theme.Red or Theme.CardBg
    CamBtn.TextColor3 = getgenv().Xenon.LockEnabled and Theme.TextPrimary or Theme.Red
end)

AimBtn.MouseButton1Click:Connect(function()
    local nextState = not getgenv().Xenon.SilentAim_Player
    setButtonState("SilentAim_Player", nextState)
    setButtonState("Aim_Active", nextState)
    AimBtn.BackgroundColor3 = nextState and Theme.Green or Theme.CardBg
    AimBtn.TextColor3 = nextState and Theme.BgDark or Theme.Green
end)

-- ==========================================
-- ENGINE: FAST ATTACK, FRUIT M1, AUTO HAKI/KEN/V3/V4/FLEE
-- ==========================================
do
    local Net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
    local RegisterAttack = Net and Net:FindFirstChild("RE/RegisterAttack")
    local RegisterHit = Net and Net:FindFirstChild("RE/RegisterHit")

    task.spawn(function()
        while true do
            local C = getgenv().Xenon
            if not (C.FastAttackMobs or C.FastAttackPlayer) then
                task.wait(0.25)
                continue
            end
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if char and root and RegisterAttack and RegisterHit then
                local function collect(container, isPlrMode)
                    local list = {}
                    if not container then return list end
                    for _, m in ipairs(container:GetChildren()) do
                        if m ~= char and (Players:GetPlayerFromCharacter(m) ~= nil) == isPlrMode then
                            local tr = m:FindFirstChild("HumanoidRootPart")
                            local th = m:FindFirstChildOfClass("Humanoid")
                            if tr and th and th.Health > 0 and (tr.Position - root.Position).Magnitude < 500 then
                                table.insert(list, { m, tr })
                            end
                        end
                    end
                    return list
                end
                if C.FastAttackMobs then
                    local hits = collect(Workspace:FindFirstChild("Enemies"), false)
                    if #hits > 0 then
                        pcall(function()
                            RegisterAttack:FireServer(0)
                            RegisterHit:FireServer(hits[1][2], hits)
                        end)
                    end
                end
                if C.FastAttackPlayer then
                    local hits = collect(Workspace:FindFirstChild("Characters") or Workspace, true)
                    if #hits > 0 then
                        pcall(function()
                            RegisterAttack:FireServer(0)
                            RegisterHit:FireServer(hits[1][2], hits)
                        end)
                    end
                end
            end
            task.wait(0.06)
        end
    end)

    local function getFruitTool()
        for _, src in ipairs({ LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack") }) do
            if src then
                for _, t in ipairs(src:GetChildren()) do
                    if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then return t end
                end
            end
        end
        return nil
    end

    task.spawn(function()
        while true do
            if not getgenv().Xenon.FruitM1 then task.wait(0.2); continue end
            local fruit = getFruitTool()
            local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
            local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if remote and myHRP then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        local r = p.Character:FindFirstChild("HumanoidRootPart")
                        local h = p.Character:FindFirstChildOfClass("Humanoid")
                        if r and h and h.Health > 0 and (r.Position - myHRP.Position).Magnitude < 500 then
                            local d = (r.Position - myHRP.Position).Unit
                            pcall(function() remote:FireServer(Vector3.new(d.X, d.Y, d.Z), 1, true) end)
                        end
                    end
                end
            end
            task.wait(0.12)
        end
    end)

    task.spawn(function()
        local voidVec = Vector3.new(9e30, 9e30, 9e30)
        while true do
            if not getgenv().Xenon.VoidFruitM1 then task.wait(0.3); continue end
            local fruit = getFruitTool()
            local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
            if remote then
                pcall(function() remote:FireServer(voidVec, 5, true) end)
            end
            task.wait(0.3)
        end
    end)

    task.spawn(function()
        while true do
            task.wait(2)
            local C = getgenv().Xenon
            if C.AutoHaki and LocalPlayer.Character and not LocalPlayer.Character:FindFirstChild("HasBuso") then
                runCommF("Buso")
            end
            if C.AutoV3 then
                pcall(function()
                    local ce = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
                    if ce then ce:FireServer("ActivateAbility") end
                end)
            end
        end
    end)

    task.spawn(function()
        while true do
            task.wait(1.2)
            local C = getgenv().Xenon
            if C.AutoKen then
                pcall(function()
                    local ch = LocalPlayer.Character
                    local hm = ch and ch:FindFirstChildOfClass("Humanoid")
                    if ch and hm and hm.Health > 0 and not ch:FindFirstChild("KenDisabled") and CollectionService:HasTag(ch, "Ken") then
                        local ce = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
                        if ce then ce:FireServer("Ken", true) end
                    end
                end)
            end
            if C.AutoV4 then
                pcall(function()
                    local ch = LocalPlayer.Character
                    local en = ch and ch:FindFirstChild("RaceEnergy")
                    local tr = ch and ch:FindFirstChild("RaceTransformed")
                    if en and en.Value >= 1 and tr and not tr.Value then
                        local aw = (LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild("Awakening")) or (ch and ch:FindFirstChild("Awakening"))
                        if aw and aw:FindFirstChild("RemoteFunction") then aw.RemoteFunction:InvokeServer(true) end
                    end
                end)
            end
        end
    end)

    local fleeDone = false
    task.spawn(function()
        while true do
            task.wait(0.25)
            local C = getgenv().Xenon
            if C.AutoFlee then
                pcall(function()
                    local hm = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    if hm and hm.Health > 0 and hm.MaxHealth > 0 then
                        if (hm.Health / hm.MaxHealth) * 100 <= (C.AutoFleeHP or 30) then
                            if not fleeDone then
                                fleeDone = true
                                local map = Workspace:FindFirstChild("Map")
                                local holder = World3 and map and map:FindFirstChild("Boat Castle") or (World2 and map and map:FindFirstChild("CircleIsland"))
                                local btn = holder and holder:FindFirstChild("RaidSummon2")
                                if btn then
                                    btn = btn:FindFirstChild("Button") or btn:FindFirstChild("Main") or btn
                                    local det = btn:FindFirstChild("ClickDetector")
                                    local prm = btn:FindFirstChild("ProximityPrompt")
                                    if det and fireclickdetector then fireclickdetector(det)
                                    elseif prm and fireproximityprompt then fireproximityprompt(prm) end
                                end
                            end
                        else
                            fleeDone = false
                        end
                    end
                end)
            else
                fleeDone = false
            end
        end
    end)
end

-- ==========================================
-- ENGINE: TARGET SELECTOR (AIM 360° SUPPORT), SILENT AIM, HITBOX, KILL AURA & ESP
-- ==========================================
local function isValidAimPlayer(plr)
    local C = getgenv().Xenon
    if not plr or plr == LocalPlayer or not plr.Character then return false end
    if C.IgnorePvPOff and plr:GetAttribute("PvpDisabled") == true then return false end
    if C.IgnoreSameTeam and LocalPlayer.Team and plr.Team and LocalPlayer.Team == plr.Team then return false end
    if C.IgnoreSafeZone and plr.Character:FindFirstChild("TempSafeZone") then return false end
    return true
end

task.spawn(function()
    while task.wait(0.08) do
        local C = getgenv().Xenon
        local baseRadius = tonumber(C.FOV) or (C.SuperZone_Active and 500 or 250)
        C.FOV = baseRadius

        local best, shortest = nil, (C.Aim360 and C.MaxDist or baseRadius)
        local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

        if root then
            if C.AimSelectedPlayer_Active and C.SelectedAimPlayer ~= "" then
                local p = Players:FindFirstChild(C.SelectedAimPlayer)
                if isValidAimPlayer(p) then
                    local hPart = p.Character:FindFirstChild("HumanoidRootPart")
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hPart and hum and hum.Health > 0 and (hPart.Position - root.Position).Magnitude <= (C.SilentAimPlayerRange or 700) then
                        best = hPart
                    end
                end
            else
                local potential = {}
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then table.insert(potential, p.Character) end
                end
                if Workspace:FindFirstChild("Enemies") then
                    for _, e in ipairs(Workspace.Enemies:GetChildren()) do table.insert(potential, e) end
                end

                local circleCenter = C.ShowZone
                    and Vector2.new(ZoneDragButton.AbsolutePosition.X + ZoneDragButton.AbsoluteSize.X / 2, ZoneDragButton.AbsolutePosition.Y + ZoneDragButton.AbsoluteSize.Y / 2)
                    or Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

                local preferNearest = (C.AimMode ~= "Auto aim") or C.Aim360
                if preferNearest then shortest = math.huge end

                for _, char in ipairs(potential) do
                    local ownerPlr = Players:GetPlayerFromCharacter(char)
                    local isNPC = (ownerPlr == nil)
                    if not isNPC and not isValidAimPlayer(ownerPlr) then continue end

                    local hPart = char:FindFirstChild("HumanoidRootPart")
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hPart and hum and hum.Health > 0 then
                        local mag = (hPart.Position - root.Position).Magnitude
                        local allowed = isNPC and C.MaxDist or (C.SilentAimPlayerRange or 700)
                        if mag <= allowed then
                            if (isNPC and C.SilentAim_NPC) or (not isNPC and (C.SilentAim_Player or C.CamLock_Player)) then
                                if C.Aim360 or preferNearest then
                                    if mag < shortest then shortest, best = mag, hPart end
                                else
                                    local screenPos, onScreen = Camera:WorldToViewportPoint(hPart.Position)
                                    if onScreen then
                                        local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - circleCenter).Magnitude
                                        if screenDist <= baseRadius and screenDist < shortest then
                                            shortest, best = screenDist, hPart
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        C.CurrentTarget = best
    end
end)

task.spawn(function()
    while task.wait() do
        if getgenv().Xenon.FastAttack and LocalPlayer.Character then
            runCommF("Attack", {})
        end
    end
end)

if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
    pcall(function()
        local old
        old = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            local args = { ... }
            local C = getgenv().Xenon
            local anyAim = C.SilentAim_Player or C.AimSelectedPlayer_Active or C.SilentAim_NPC
            if not checkcaller() and (method == "FireServer" or method == "InvokeServer") and C.CurrentTarget and anyAim then
                local pred = C.CurrentTarget.Position + ((C.CurrentTarget.AssemblyLinearVelocity or Vector3.zero) * C.PredictionStrength)
                for i, v in ipairs(args) do
                    if typeof(v) == "Vector3" then args[i] = pred
                    elseif typeof(v) == "CFrame" then args[i] = CFrame.new(v.Position, pred) end
                end
            end
            return old(self, unpack(args))
        end)
    end)
end

local lastAuraTick = 0
local espDrawings = {}
getgenv().XenonESPDrawings = espDrawings

RunService.RenderStepped:Connect(function()
    local C = getgenv().Xenon
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

    if myHum and myHum.Health > 0 then
        if C.Speed_Active then
            myHum.WalkSpeed = C.WalkSpeedValue
        elseif C.translateAccel then
            myHum.WalkSpeed = math.clamp(C.translateSpeed or 50, 1, 2000)
        end
    end

    local anyAim = C.SilentAim_Player or C.AimSelectedPlayer_Active
    local circleCenter = C.ShowZone
        and Vector2.new(ZoneDragButton.AbsolutePosition.X + ZoneDragButton.AbsoluteSize.X / 2, ZoneDragButton.AbsolutePosition.Y + ZoneDragButton.AbsoluteSize.Y / 2)
        or Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    FOVCircle.Visible = ((C.ShowZone or anyAim or C.SilentAim_NPC) and not C.Aim360) == true
    FOVCircle.Radius = C.FOV
    FOVCircle.Position = circleCenter
    ZoneDragButton.Visible = C.ShowZone and not C.Aim360

    AimBtn.BackgroundColor3 = anyAim and Theme.Green or Theme.CardBg
    AimBtn.TextColor3 = anyAim and Theme.BgDark or Theme.Green
    CamBtn.BackgroundColor3 = C.LockEnabled and Theme.Red or Theme.CardBg
    CamBtn.TextColor3 = C.LockEnabled and Theme.TextPrimary or Theme.Red

    if C.LockEnabled and C.CurrentTarget and C.CurrentTarget.Parent then
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, C.CurrentTarget.Position), C.Smoothness)
    end

    if anyAim and C.CurrentTarget and C.CurrentTarget.Parent then
        local sp, vis = Camera:WorldToViewportPoint(C.CurrentTarget.Position)
        if vis and sp.Z > 0 then
            local pt = Vector2.new(sp.X, sp.Y)
            SilentLine.From = circleCenter
            SilentLine.To = pt
            SilentLine.Visible = true
            SilentDot.Position = pt
            SilentDot.Visible = true
        else
            SilentLine.Visible = false
            SilentDot.Visible = false
        end
    else
        SilentLine.Visible = false
        SilentDot.Visible = false
    end

    -- Hitbox
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local distToMe = myRoot and (myRoot.Position - hrp.Position).Magnitude or 999
                if C.SuperHB and distToMe <= C.RenderDist then
                    hrp.Size = Vector3.new(C.TruckHBSize, C.TruckHBSize, C.TruckHBSize)
                    hrp.Transparency = 0.4; hrp.CanCollide = false
                elseif C.HB and distToMe <= C.RenderDist then
                    local alpha = math.clamp((distToMe - 4) / 26, 0, 1)
                    local sz = C.MinHBSize + (C.MaxHBSize - C.MinHBSize) * alpha
                    hrp.Size = Vector3.new(sz, sz, sz)
                    hrp.Transparency = 0.4; hrp.CanCollide = false
                else
                    hrp.Size = Vector3.new(2, 2, 1)
                    hrp.Transparency = 1; hrp.CanCollide = false
                end
            end
        end
    end

    -- Kill Aura
    if C.KA then
        if tick() - lastAuraTick >= 2.0 then
            lastAuraTick = tick()
            pcall(function()
                if not myRoot then return end
                local searchFolder = Workspace:FindFirstChild("Enemies") or Workspace
                for _, obj in ipairs(searchFolder:GetDescendants()) do
                    if obj:IsA("Model") and obj ~= myChar then
                        local hum, hrp = obj:FindFirstChildOfClass("Humanoid"), obj:FindFirstChild("HumanoidRootPart")
                        if hum and hrp and hum.Health > 0 and (myRoot.Position - hrp.Position).Magnitude <= 100 then
                            if Players:GetPlayerFromCharacter(obj) == nil then
                                hum:TakeDamage(3387500)
                            else
                                local pName = obj.Name
                                if not C.PlayerTimers[pName] then
                                    C.PlayerTimers[pName] = tick()
                                elseif tick() - C.PlayerTimers[pName] >= 1.0 then
                                    hum:TakeDamage(50)
                                    C.PlayerTimers[pName] = tick()
                                end
                            end
                        end
                    end
                end
            end)
        end
    else
        C.PlayerTimers = {}
    end

    -- ESP Drawing
    if C.ESP then
        local activeDrawings = {}
        local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                local hrp = p.Character.HumanoidRootPart
                if hum and hum.Health > 0 then
                    local drawingObj = espDrawings[p]
                    if not drawingObj then
                        local box = Drawing.new("Square")
                        box.Color = Theme.Green; box.Thickness = 1.5; box.Filled = false
                        local nameTag = Drawing.new("Text")
                        nameTag.Color = Color3.fromRGB(255, 255, 255); nameTag.Size = 14; nameTag.Center = true; nameTag.Outline = true
                        local line = Drawing.new("Line")
                        line.Color = Theme.Red; line.Thickness = 1; line.Transparency = 0.75
                        drawingObj = { box = box, name = nameTag, line = line }
                        espDrawings[p] = drawingObj
                    end
                    activeDrawings[p] = true
                    local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                    if onScreen and pos.Z > 0 then
                        local size = Vector2.new(2500 / pos.Z, 3500 / pos.Z)
                        drawingObj.box.Size = size
                        drawingObj.box.Position = Vector2.new(pos.X - size.X / 2, pos.Y - size.Y / 2)
                        drawingObj.box.Visible = true
                        if C.TextOverlayEnabled then
                            local distText = myRoot and (" [" .. math.floor((myRoot.Position - hrp.Position).Magnitude) .. "m]") or ""
                            drawingObj.name.Text = p.Name .. " [" .. math.floor(hum.Health) .. " HP]" .. distText
                            drawingObj.name.Position = Vector2.new(pos.X, pos.Y - size.Y / 2 - 20)
                            drawingObj.name.Visible = true
                        else
                            drawingObj.name.Visible = false
                        end
                        drawingObj.line.From = screenCenter
                        drawingObj.line.To = Vector2.new(pos.X, pos.Y)
                        drawingObj.line.Visible = true
                    else
                        drawingObj.box.Visible = false; drawingObj.name.Visible = false; drawingObj.line.Visible = false
                    end
                end
            end
        end
        for p, obj in pairs(espDrawings) do
            if not activeDrawings[p] then
                obj.box:Remove(); obj.name:Remove(); obj.line:Remove()
                espDrawings[p] = nil
            end
        end
    else
        for _, obj in pairs(espDrawings) do
            obj.box:Remove(); obj.name:Remove(); obj.line:Remove()
        end
        espDrawings = {}
        getgenv().XenonESPDrawings = espDrawings
    end
end)
