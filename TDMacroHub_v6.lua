-- TD MACRO HUB v6.5 PRO (SAFE LOW-GFX & LOBBY AUTO-START FIX)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local P = string.char(0xE2, 0x81, 0x82)

-- =========================================================================
-- WORKSPACE RIÊNG: LƯU CONFIG & NHIỀU FILE MACRO (.JSON)
-- =========================================================================
local WORKSPACE_DIR = "TDAutoHub"
local MACRO_DIR = WORKSPACE_DIR .. "/macros"
local CONFIG_FILE = WORKSPACE_DIR .. "/config.json"

local function ensureWorkspace()
    if type(makefolder) == "function" and type(isfolder) == "function" then
        pcall(function()
            if not isfolder(WORKSPACE_DIR) then makefolder(WORKSPACE_DIR) end
            if not isfolder(MACRO_DIR) then makefolder(MACRO_DIR) end
        end)
    end
end
ensureWorkspace()

local CONFIG = {
    ActiveMacro = "default",
    AutoMacro = true,
    AutoReplay = true,
    AutoStart = false,
    AutoSkip = false,
    LoopPlay = true,
    StrictVerify = true,
    LowGFX = false,
    LearnedReplayCmd = "",
    CheckInterval = 0.08,
    ActionDelay = 0.25,
}

local macroSteps = {}

local STATE = {
    Recording = false,
    Playing = false,
    StopRequested = false,
    ActiveTab = "Main",
    LastReplaySent = 0,
}

local isInternalFire = false
local cachedMoneyLabel = nil
local lastKnownMoney = 0
local serverTrackedMoney = nil
local selectedTroopModel = nil

-- =========================================================================
-- KHỞI TẠO SCREENGUI AN TOÀN
-- =========================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TDMacroHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function mountScreenGui(gui)
    local mounted = false
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            pcall(function()
                local old = hui:FindFirstChild("TDMacroHub")
                if old then old:Destroy() end
                gui.Parent = hui
                mounted = (gui.Parent == hui)
            end)
        end
    end
    if not mounted then
        pcall(function()
            local cg = game:GetService("CoreGui")
            local old = cg:FindFirstChild("TDMacroHub")
            if old then old:Destroy() end
            gui.Parent = cg
            mounted = (gui.Parent == cg)
        end)
    end
    if not mounted then
        local old = PlayerGui:FindFirstChild("TDMacroHub")
        if old then old:Destroy() end
        gui.Parent = PlayerGui
    end
end
mountScreenGui(ScreenGui)

-- =========================================================================
-- UI HELPERS
-- =========================================================================
local COLORS = {
    BgMain = Color3.fromRGB(13, 15, 20),
    BgHeader = Color3.fromRGB(18, 21, 28),
    BgCard = Color3.fromRGB(21, 25, 34),
    BgCardHover = Color3.fromRGB(27, 32, 43),
    BgInput = Color3.fromRGB(10, 12, 16),
    Stroke = Color3.fromRGB(42, 48, 62),
    StrokeBright = Color3.fromRGB(64, 74, 96),
    Accent = Color3.fromRGB(56, 139, 253),
    AccentSoft = Color3.fromRGB(26, 56, 102),
    Emerald = Color3.fromRGB(34, 179, 115),
    EmeraldSoft = Color3.fromRGB(20, 74, 52),
    Red = Color3.fromRGB(220, 68, 75),
    Amber = Color3.fromRGB(240, 173, 55),
    TextMain = Color3.fromRGB(242, 245, 252),
    TextSub = Color3.fromRGB(162, 172, 192),
    TextMuted = Color3.fromRGB(108, 118, 138),
}

local function addCorner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = obj
    return c
end

local function addStroke(obj, color, trans)
    local s = Instance.new("UIStroke")
    s.Color = color or COLORS.Stroke
    s.Transparency = trans or 0.35
    s.Thickness = 1
    s.Parent = obj
    return s
end

local FULL_WIDTH = 324
local FULL_HEIGHT = 534

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, FULL_WIDTH, 0, FULL_HEIGHT)
MainFrame.Position = UDim2.new(0.5, -math.floor(FULL_WIDTH / 2), 0.5, -math.floor(FULL_HEIGHT / 2))
MainFrame.BackgroundColor3 = COLORS.BgMain
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
addCorner(MainFrame, 13)
addStroke(MainFrame, COLORS.StrokeBright, 0.25)

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundColor3 = COLORS.BgHeader
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local TopGlow = Instance.new("Frame")
TopGlow.Size = UDim2.new(1, 0, 0, 2)
TopGlow.BackgroundColor3 = COLORS.Accent
TopGlow.BorderSizePixel = 0
TopGlow.Parent = Header

local TitleBadge = Instance.new("Frame")
TitleBadge.Size = UDim2.new(0, 8, 0, 8)
TitleBadge.Position = UDim2.new(0, 13, 0.5, -4)
TitleBadge.BackgroundColor3 = COLORS.Emerald
TitleBadge.Parent = Header
addCorner(TitleBadge, 99)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -135, 1, 0)
Title.Position = UDim2.new(0, 27, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "TD MACRO HUB"
Title.TextColor3 = COLORS.TextMain
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 12
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local VerPill = Instance.new("TextLabel")
VerPill.Size = UDim2.new(0, 48, 0, 18)
VerPill.Position = UDim2.new(1, -120, 0.5, -9)
VerPill.BackgroundColor3 = COLORS.AccentSoft
VerPill.Text = "v6.5 PRO"
VerPill.TextColor3 = Color3.fromRGB(130, 195, 255)
VerPill.Font = Enum.Font.GothamBold
VerPill.TextSize = 9
VerPill.Parent = Header
addCorner(VerPill, 5)

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 26)
MinBtn.Position = UDim2.new(1, -64, 0.5, -13)
MinBtn.BackgroundColor3 = COLORS.BgCard
MinBtn.Text = "—"
MinBtn.TextColor3 = COLORS.TextSub
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 12
MinBtn.Parent = Header
addCorner(MinBtn, 7)
addStroke(MinBtn)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -33, 0.5, -13)
CloseBtn.BackgroundColor3 = Color3.fromRGB(48, 24, 29)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(245, 110, 118)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.Parent = Header
addCorner(CloseBtn, 7)

do
    local dragging, dragStart, startPos
    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = MainFrame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -22, 0, 32)
TabBar.Position = UDim2.new(0, 11, 0, 48)
TabBar.BackgroundColor3 = COLORS.BgInput
TabBar.Parent = MainFrame
addCorner(TabBar, 9)
addStroke(TabBar)

local tabButtons = {}
local tabPages = {}

local function createTabButton(name, label, index)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1 / 3, -4, 1, -6)
    btn.Position = UDim2.new((index - 1) / 3, 2, 0, 3)
    btn.BackgroundColor3 = (index == 1) and COLORS.BgCardHover or COLORS.BgInput
    btn.BackgroundTransparency = (index == 1) and 0 or 1
    btn.Text = label
    btn.TextColor3 = (index == 1) and COLORS.TextMain or COLORS.TextMuted
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = TabBar
    addCorner(btn, 7)
    tabButtons[name] = btn

    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, -22, 1, -90)
    page.Position = UDim2.new(0, 11, 0, 86)
    page.BackgroundTransparency = 1
    page.Visible = (index == 1)
    page.Parent = MainFrame
    tabPages[name] = page

    btn.MouseButton1Click:Connect(function()
        STATE.ActiveTab = name
        for tName, tBtn in pairs(tabButtons) do
            local active = (tName == name)
            tBtn.BackgroundTransparency = active and 0 or 1
            tBtn.BackgroundColor3 = active and COLORS.BgCardHover or COLORS.BgInput
            tBtn.TextColor3 = active and COLORS.TextMain or COLORS.TextMuted
        end
        for pName, pFrame in pairs(tabPages) do
            pFrame.Visible = (pName == name)
        end
    end)
    return page
end

local PageMain = createTabButton("Main", "Điều Khiển", 1)
local PageSteps = createTabButton("Steps", "Các Bước (0)", 2)
local PageFiles = createTabButton("Files", "Workspace", 3)

-- =========================================================================
-- TAB 1: ĐIỀU KHIỂN CHÍNH
-- =========================================================================
local StatusBar = Instance.new("Frame")
StatusBar.Size = UDim2.new(1, 0, 0, 32)
StatusBar.BackgroundColor3 = COLORS.BgCard
StatusBar.Parent = PageMain
addCorner(StatusBar, 8)
addStroke(StatusBar)

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 11, 0.5, -4)
StatusDot.BackgroundColor3 = COLORS.Emerald
StatusDot.Parent = StatusBar
addCorner(StatusDot, 99)

local StatusText = Instance.new("TextLabel")
StatusText.Size = UDim2.new(1, -28, 1, 0)
StatusText.Position = UDim2.new(0, 25, 0, 0)
StatusText.BackgroundTransparency = 1
StatusText.Text = "Sẵn sàng • Auto Macro & Replay bật"
StatusText.TextColor3 = COLORS.TextMain
StatusText.Font = Enum.Font.GothamMedium
StatusText.TextSize = 11
StatusText.TextXAlignment = Enum.TextXAlignment.Left
StatusText.TextTruncate = Enum.TextTruncate.AtEnd
StatusText.Parent = StatusBar

local RecordBtn = Instance.new("TextButton")
RecordBtn.Size = UDim2.new(0.5, -3, 0, 34)
RecordBtn.Position = UDim2.new(0, 0, 0, 38)
RecordBtn.BackgroundColor3 = COLORS.Red
RecordBtn.Text = "● Ghi Macro"
RecordBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RecordBtn.Font = Enum.Font.GothamBold
RecordBtn.TextSize = 12
RecordBtn.Parent = PageMain
addCorner(RecordBtn, 8)

local PlayBtn = Instance.new("TextButton")
PlayBtn.Size = UDim2.new(0.5, -3, 0, 34)
PlayBtn.Position = UDim2.new(0.5, 3, 0, 38)
PlayBtn.BackgroundColor3 = COLORS.Accent
PlayBtn.Text = "▶ Phát Ngay"
PlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PlayBtn.Font = Enum.Font.GothamBold
PlayBtn.TextSize = 12
PlayBtn.Parent = PageMain
addCorner(PlayBtn, 8)

local function createGridToggle(col, row, labelText, initialVal, activeColor, onToggle)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, -3, 0, 26)
    btn.Position = UDim2.new(col * 0.5, col == 1 and 3 or 0, 0, 78 + row * 31)
    btn.BackgroundColor3 = initialVal and (activeColor or COLORS.AccentSoft) or COLORS.BgCard
    btn.Text = labelText .. (initialVal and ": BẬT" or ": TẮT")
    btn.TextColor3 = initialVal and COLORS.TextMain or COLORS.TextSub
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = PageMain
    addCorner(btn, 7)
    local stroke = addStroke(btn, initialVal and COLORS.StrokeBright or COLORS.Stroke, 0.3)

    local val = initialVal
    local function refresh(newVal)
        val = newVal
        btn.BackgroundColor3 = val and (activeColor or COLORS.AccentSoft) or COLORS.BgCard
        btn.TextColor3 = val and COLORS.TextMain or COLORS.TextSub
        btn.Text = labelText .. (val and ": BẬT" or ": TẮT")
        stroke.Color = val and COLORS.StrokeBright or COLORS.Stroke
    end

    btn.MouseButton1Click:Connect(function()
        refresh(not val)
        if onToggle then onToggle(val) end
    end)
    return refresh
end

local refreshAutoMacroUI, refreshAutoReplayUI, refreshLowGfxUI, refreshAutoStartUI, refreshAutoSkipUI, refreshVerifyUI, refreshLoopPlayUI

local InfoBox = Instance.new("Frame")
InfoBox.Size = UDim2.new(1, 0, 0, 58)
InfoBox.Position = UDim2.new(0, 0, 0, 206)
InfoBox.BackgroundColor3 = COLORS.BgCard
InfoBox.Parent = PageMain
addCorner(InfoBox, 9)
addStroke(InfoBox)

local MoneyStat = Instance.new("TextLabel")
MoneyStat.Size = UDim2.new(0.55, -10, 0, 18)
MoneyStat.Position = UDim2.new(0, 10, 0, 5)
MoneyStat.BackgroundTransparency = 1
MoneyStat.Text = "Tiền: Đang dò..."
MoneyStat.TextColor3 = Color3.fromRGB(252, 211, 77)
MoneyStat.Font = Enum.Font.GothamBold
MoneyStat.TextSize = 11
MoneyStat.TextXAlignment = Enum.TextXAlignment.Left
MoneyStat.Parent = InfoBox

local ActiveMacroStat = Instance.new("TextLabel")
ActiveMacroStat.Size = UDim2.new(0.45, -10, 0, 18)
ActiveMacroStat.Position = UDim2.new(0.55, 0, 0, 5)
ActiveMacroStat.BackgroundTransparency = 1
ActiveMacroStat.Text = "File: default"
ActiveMacroStat.TextColor3 = Color3.fromRGB(130, 195, 255)
ActiveMacroStat.Font = Enum.Font.GothamBold
ActiveMacroStat.TextSize = 10
ActiveMacroStat.TextXAlignment = Enum.TextXAlignment.Right
ActiveMacroStat.TextTruncate = Enum.TextTruncate.AtEnd
ActiveMacroStat.Parent = InfoBox

local MacroStat = Instance.new("TextLabel")
MacroStat.Size = UDim2.new(1, -20, 0, 16)
MacroStat.Position = UDim2.new(0, 10, 0, 23)
MacroStat.BackgroundTransparency = 1
MacroStat.Text = "Kịch bản: 0 bước • Quét tiền: 80ms"
MacroStat.TextColor3 = COLORS.TextSub
MacroStat.Font = Enum.Font.Gotham
MacroStat.TextSize = 10
MacroStat.TextXAlignment = Enum.TextXAlignment.Left
MacroStat.Parent = InfoBox

local NextStepStat = Instance.new("TextLabel")
NextStepStat.Size = UDim2.new(1, -20, 0, 16)
NextStepStat.Position = UDim2.new(0, 10, 0, 39)
NextStepStat.BackgroundTransparency = 1
NextStepStat.Text = "Auto Macro: Chờ vào trận..."
NextStepStat.TextColor3 = Color3.fromRGB(110, 231, 183)
NextStepStat.Font = Enum.Font.GothamMedium
NextStepStat.TextSize = 10
NextStepStat.TextXAlignment = Enum.TextXAlignment.Left
NextStepStat.TextTruncate = Enum.TextTruncate.AtEnd
NextStepStat.Parent = InfoBox

local LogHeader = Instance.new("Frame")
LogHeader.Size = UDim2.new(1, 0, 0, 20)
LogHeader.Position = UDim2.new(0, 0, 0, 268)
LogHeader.BackgroundTransparency = 1
LogHeader.Parent = PageMain

local LogTitle = Instance.new("TextLabel")
LogTitle.Size = UDim2.new(0.6, 0, 1, 0)
LogTitle.BackgroundTransparency = 1
LogTitle.Text = "NHẬT KÝ HỆ THỐNG"
LogTitle.TextColor3 = COLORS.TextMuted
LogTitle.Font = Enum.Font.GothamBold
LogTitle.TextSize = 9
LogTitle.TextXAlignment = Enum.TextXAlignment.Left
LogTitle.Parent = LogHeader

local ClearLogBtn = Instance.new("TextButton")
ClearLogBtn.Size = UDim2.new(0, 56, 0, 18)
ClearLogBtn.Position = UDim2.new(1, -56, 0, 1)
ClearLogBtn.BackgroundColor3 = COLORS.BgCard
ClearLogBtn.Text = "Xóa Log"
ClearLogBtn.TextColor3 = COLORS.TextSub
ClearLogBtn.Font = Enum.Font.GothamMedium
ClearLogBtn.TextSize = 9
ClearLogBtn.Parent = LogHeader
addCorner(ClearLogBtn, 5)
addStroke(ClearLogBtn)

local LogFrame = Instance.new("ScrollingFrame")
LogFrame.Size = UDim2.new(1, 0, 1, -290)
LogFrame.Position = UDim2.new(0, 0, 0, 290)
LogFrame.BackgroundColor3 = COLORS.BgInput
LogFrame.BorderSizePixel = 0
LogFrame.ScrollBarThickness = 3
LogFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
LogFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogFrame.Parent = PageMain
addCorner(LogFrame, 8)
addStroke(LogFrame)

local LogLayout = Instance.new("UIListLayout")
LogLayout.Padding = UDim.new(0, 3)
LogLayout.SortOrder = Enum.SortOrder.LayoutOrder
LogLayout.Parent = LogFrame

local LogPad = Instance.new("UIPadding")
LogPad.PaddingTop = UDim.new(0, 6)
LogPad.PaddingBottom = UDim.new(0, 6)
LogPad.PaddingLeft = UDim.new(0, 8)
LogPad.PaddingRight = UDim.new(0, 8)
LogPad.Parent = LogFrame

local logOrder = 0
local function setStatus(text, color)
    StatusText.Text = text
    StatusDot.BackgroundColor3 = color or COLORS.Emerald
end

local function addLog(msg, color)
    logOrder = logOrder + 1
    local item = Instance.new("TextLabel")
    item.LayoutOrder = logOrder
    item.Size = UDim2.new(1, 0, 0, 0)
    item.AutomaticSize = Enum.AutomaticSize.Y
    item.BackgroundTransparency = 1
    item.Text = string.format("[%s] %s", os.date("%H:%M:%S"), msg)
    item.TextColor3 = color or Color3.fromRGB(205, 212, 224)
    item.Font = Enum.Font.Code
    item.TextSize = 10
    item.TextWrapped = true
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Parent = LogFrame
    task.defer(function()
        if LogFrame and LogFrame.Parent then
            LogFrame.CanvasPosition = Vector2.new(0, 999999)
        end
    end)
end

ClearLogBtn.MouseButton1Click:Connect(function()
    for _, child in ipairs(LogFrame:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
end)

-- =========================================================================
-- TAB 2: DANH SÁCH & CHỈNH SỬA CÁC BƯỚC MACRO
-- =========================================================================
local StepsTopBar = Instance.new("Frame")
StepsTopBar.Size = UDim2.new(1, 0, 0, 28)
StepsTopBar.BackgroundTransparency = 1
StepsTopBar.Parent = PageSteps

local StepsHint = Instance.new("TextLabel")
StepsHint.Size = UDim2.new(0.65, 0, 1, 0)
StepsHint.BackgroundTransparency = 1
StepsHint.Text = "Chạm 'Xóa' để bỏ bước dư/lỗi:"
StepsHint.TextColor3 = COLORS.TextSub
StepsHint.Font = Enum.Font.GothamMedium
StepsHint.TextSize = 10
StepsHint.TextXAlignment = Enum.TextXAlignment.Left
StepsHint.Parent = StepsTopBar

local ClearAllStepsBtn = Instance.new("TextButton")
ClearAllStepsBtn.Size = UDim2.new(0.35, 0, 1, 0)
ClearAllStepsBtn.Position = UDim2.new(0.65, 0, 0, 0)
ClearAllStepsBtn.BackgroundColor3 = COLORS.Red
ClearAllStepsBtn.Text = "Xóa Tất Cả"
ClearAllStepsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ClearAllStepsBtn.Font = Enum.Font.GothamBold
ClearAllStepsBtn.TextSize = 10
ClearAllStepsBtn.Parent = StepsTopBar
addCorner(ClearAllStepsBtn, 6)

local StepsScroll = Instance.new("ScrollingFrame")
StepsScroll.Size = UDim2.new(1, 0, 1, -34)
StepsScroll.Position = UDim2.new(0, 0, 0, 34)
StepsScroll.BackgroundColor3 = COLORS.BgInput
StepsScroll.BorderSizePixel = 0
StepsScroll.ScrollBarThickness = 3
StepsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
StepsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
StepsScroll.Parent = PageSteps
addCorner(StepsScroll, 8)
addStroke(StepsScroll)

local StepsLayout = Instance.new("UIListLayout")
StepsLayout.Padding = UDim.new(0, 5)
StepsLayout.SortOrder = Enum.SortOrder.LayoutOrder
StepsLayout.Parent = StepsScroll

local StepsPad = Instance.new("UIPadding")
StepsPad.PaddingTop = UDim.new(0, 6)
StepsPad.PaddingBottom = UDim.new(0, 6)
StepsPad.PaddingLeft = UDim.new(0, 6)
StepsPad.PaddingRight = UDim.new(0, 6)
StepsPad.Parent = StepsScroll

-- =========================================================================
-- TAB 3: QUẢN LÝ WORKSPACE RIÊNG (LƯU CONFIG & NHIỀU FILE MACRO)
-- =========================================================================
local WsBanner = Instance.new("Frame")
WsBanner.Size = UDim2.new(1, 0, 0, 36)
WsBanner.BackgroundColor3 = COLORS.BgCard
WsBanner.Parent = PageFiles
addCorner(WsBanner, 8)
addStroke(WsBanner)

local WsPathLabel = Instance.new("TextLabel")
WsPathLabel.Size = UDim2.new(1, -16, 1, 0)
WsPathLabel.Position = UDim2.new(0, 8, 0, 0)
WsPathLabel.BackgroundTransparency = 1
WsPathLabel.Text = "Thư mục: workspace/TDAutoHub/macros/\nConfig tự lưu: workspace/TDAutoHub/config.json"
WsPathLabel.TextColor3 = Color3.fromRGB(145, 205, 255)
WsPathLabel.Font = Enum.Font.Code
WsPathLabel.TextSize = 9
WsPathLabel.TextXAlignment = Enum.TextXAlignment.Left
WsPathLabel.Parent = WsBanner

local MacroNameBox = Instance.new("TextBox")
MacroNameBox.Size = UDim2.new(0.64, -3, 0, 32)
MacroNameBox.Position = UDim2.new(0, 0, 0, 42)
MacroNameBox.BackgroundColor3 = COLORS.BgInput
MacroNameBox.PlaceholderText = "Nhập tên file macro (vd: map1)..."
MacroNameBox.Text = CONFIG.ActiveMacro
MacroNameBox.TextColor3 = COLORS.TextMain
MacroNameBox.PlaceholderColor3 = COLORS.TextMuted
MacroNameBox.Font = Enum.Font.GothamMedium
MacroNameBox.TextSize = 11
MacroNameBox.ClearTextOnFocus = false
MacroNameBox.Parent = PageFiles
addCorner(MacroNameBox, 7)
addStroke(MacroNameBox)

local SaveNamedBtn = Instance.new("TextButton")
SaveNamedBtn.Size = UDim2.new(0.36, -3, 0, 32)
SaveNamedBtn.Position = UDim2.new(0.64, 3, 0, 42)
SaveNamedBtn.BackgroundColor3 = COLORS.Emerald
SaveNamedBtn.Text = "Lưu Macro"
SaveNamedBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SaveNamedBtn.Font = Enum.Font.GothamBold
SaveNamedBtn.TextSize = 11
SaveNamedBtn.Parent = PageFiles
addCorner(SaveNamedBtn, 7)

local FileListTitle = Instance.new("TextLabel")
FileListTitle.Size = UDim2.new(1, 0, 0, 18)
FileListTitle.Position = UDim2.new(0, 0, 0, 80)
FileListTitle.BackgroundTransparency = 1
FileListTitle.Text = "DANH SÁCH FILE MACRO ĐÃ LƯU"
FileListTitle.TextColor3 = COLORS.TextMuted
FileListTitle.Font = Enum.Font.GothamBold
FileListTitle.TextSize = 9
FileListTitle.TextXAlignment = Enum.TextXAlignment.Left
FileListTitle.Parent = PageFiles

local FilesScroll = Instance.new("ScrollingFrame")
FilesScroll.Size = UDim2.new(1, 0, 1, -100)
FilesScroll.Position = UDim2.new(0, 0, 0, 100)
FilesScroll.BackgroundColor3 = COLORS.BgInput
FilesScroll.BorderSizePixel = 0
FilesScroll.ScrollBarThickness = 3
FilesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
FilesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
FilesScroll.Parent = PageFiles
addCorner(FilesScroll, 8)
addStroke(FilesScroll)

local FilesLayout = Instance.new("UIListLayout")
FilesLayout.Padding = UDim.new(0, 5)
FilesLayout.SortOrder = Enum.SortOrder.LayoutOrder
FilesLayout.Parent = FilesScroll

local FilesPad = Instance.new("UIPadding")
FilesPad.PaddingTop = UDim.new(0, 6)
FilesPad.PaddingBottom = UDim.new(0, 6)
FilesPad.PaddingLeft = UDim.new(0, 6)
FilesPad.PaddingRight = UDim.new(0, 6)
FilesPad.Parent = FilesScroll

-- =========================================================================
-- HỆ THỐNG GIẢM ĐỒ HỌA AN TOÀN TUYỆT ĐỐI
-- (KHÔNG ĐỤNG BASEPART / DECAL / TEXTURE / ACCESSORY / LOBBY QUEUE)
-- =========================================================================
local lowGfxConn1 = nil

local function stripSafeEffectsOnly(obj)
    pcall(function()
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail")
            or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
            obj.Enabled = false
        elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
            obj.Enabled = false
        end
    end)
end

local function applyLowGraphicsMode(enabled)
    if lowGfxConn1 then lowGfxConn1:Disconnect(); lowGfxConn1 = nil end

    if not enabled then
        pcall(function()
            Lighting.GlobalShadows = true
            Lighting.FogEnd = 100000
        end)
        addLog("Đã tắt chế độ Giảm Đồ Họa.", COLORS.TextSub)
        return
    end

    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)

    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        for _, eff in ipairs(Lighting:GetChildren()) do
            if eff:IsA("PostEffect") then eff.Enabled = false end
        end
    end)

    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        pcall(function()
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 0
            terrain.Decoration = false
        end)
    end

    task.spawn(function()
        local descendants = workspace:GetDescendants()
        for i, inst in ipairs(descendants) do
            stripSafeEffectsOnly(inst)
            if i % 600 == 0 then
                task.wait()
            end
        end
    end)

    lowGfxConn1 = workspace.DescendantAdded:Connect(function(inst)
        if CONFIG.LowGFX then
            stripSafeEffectsOnly(inst)
        end
    end)

    addLog("Đã BẬT Giảm Đồ Họa an toàn (Giữ nguyên đặt unit, nâng cấp & Start sảnh).", COLORS.Emerald)
end

-- =========================================================================
-- QUẢN LÝ CONFIG & FILE MACRO TRONG WORKSPACE RIÊNG
-- =========================================================================
local function sanitizeFileName(raw)
    local clean = tostring(raw or "default"):gsub("[^%w_%-]", "")
    if clean == "" then clean = "default" end
    return clean
end

local function saveConfigToDisk()
    ensureWorkspace()
    if type(writefile) ~= "function" then return end
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, CONFIG)
    if ok then
        pcall(writefile, CONFIG_FILE, encoded)
    end
end

local function loadConfigFromDisk()
    ensureWorkspace()
    if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(CONFIG_FILE))
        end)
        if ok and type(data) == "table" then
            for k, v in pairs(data) do
                if CONFIG[k] ~= nil then
                    CONFIG[k] = v
                end
            end
        end
    end
end

local function encodeArgsForJson(args)
    local out = {}
    for i, v in ipairs(args) do
        local t = typeof(v)
        if t == "Vector3" then
            out[i] = {__type = "Vector3", x = v.X, y = v.Y, z = v.Z}
        elseif t == "CFrame" then
            local p = v.Position
            out[i] = {__type = "CFrame", x = p.X, y = p.Y, z = p.Z}
        else
            out[i] = v
        end
    end
    return out
end

local function decodeArgsFromJson(rawArgs)
    local out = {}
    for i, v in ipairs(rawArgs) do
        if type(v) == "table" and v.__type == "Vector3" then
            out[i] = Vector3.new(v.x, v.y, v.z)
        elseif type(v) == "table" and v.__type == "CFrame" then
            out[i] = CFrame.new(v.x, v.y, v.z)
        else
            out[i] = v
        end
    end
    return out
end

local rebuildStepsListUI, refreshWorkspaceFilesUI

local function updateMacroStat()
    MacroStat.Text = string.format("Kịch bản: %d bước • Quét tiền: 80ms", #macroSteps)
    ActiveMacroStat.Text = "File: " .. CONFIG.ActiveMacro
    tabButtons["Steps"].Text = string.format("Các Bước (%d)", #macroSteps)
    if rebuildStepsListUI then rebuildStepsListUI() end
end

local function saveMacroNamed(macroName)
    ensureWorkspace()
    if type(writefile) ~= "function" then
        addLog("Executor không hỗ trợ writefile.", COLORS.Red)
        return
    end
    local cleanName = sanitizeFileName(macroName)
    CONFIG.ActiveMacro = cleanName
    MacroNameBox.Text = cleanName
    saveConfigToDisk()

    local filePath = string.format("%s/%s.json", MACRO_DIR, cleanName)
    local serializable = {}
    for _, step in ipairs(macroSteps) do
        table.insert(serializable, {
            type = step.type,
            label = step.label,
            cost = step.cost or 0,
            args = step.args and encodeArgsForJson(step.args) or nil,
            unitName = step.unitName,
            unitPos = step.unitPos and {x = step.unitPos.X, y = step.unitPos.Y, z = step.unitPos.Z} or nil,
        })
    end
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, serializable)
    if ok then
        pcall(writefile, filePath, encoded)
        updateMacroStat()
        if refreshWorkspaceFilesUI then refreshWorkspaceFilesUI() end
        addLog(string.format("Đã lưu %d bước vào %s!", #macroSteps, filePath), COLORS.Emerald)
    end
end

local function loadMacroNamed(macroName)
    ensureWorkspace()
    local cleanName = sanitizeFileName(macroName)
    local filePath = string.format("%s/%s.json", MACRO_DIR, cleanName)

    if type(isfile) == "function" and type(readfile) == "function" and isfile(filePath) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(filePath))
        end)
        if ok and type(data) == "table" then
            local loaded = {}
            for _, item in ipairs(data) do
                table.insert(loaded, {
                    type = item.type or "packet",
                    label = item.label or "Bước đã lưu",
                    cost = item.cost or 0,
                    args = item.args and decodeArgsFromJson(item.args) or nil,
                    unitName = item.unitName,
                    unitPos = item.unitPos and Vector3.new(item.unitPos.x, item.unitPos.y, item.unitPos.z) or nil,
                })
            end
            macroSteps = loaded
            CONFIG.ActiveMacro = cleanName
            MacroNameBox.Text = cleanName
            saveConfigToDisk()
            updateMacroStat()
            if refreshWorkspaceFilesUI then refreshWorkspaceFilesUI() end
            addLog(string.format("Đã nạp %d bước từ '%s.json'.", #macroSteps, cleanName), Color3.fromRGB(130, 195, 255))
            return true
        end
    end
    return false
end

rebuildStepsListUI = function()
    for _, child in ipairs(StepsScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for i, step in ipairs(macroSteps) do
        local row = Instance.new("Frame")
        row.LayoutOrder = i
        row.Size = UDim2.new(1, 0, 0, 34)
        row.BackgroundColor3 = COLORS.BgCard
        row.Parent = StepsScroll
        addCorner(row, 6)
        addStroke(row)

        local badge = Instance.new("TextLabel")
        badge.Size = UDim2.new(0, 24, 0, 20)
        badge.Position = UDim2.new(0, 6, 0.5, -10)
        badge.BackgroundColor3 = (step.type == "ui_upgrade") and COLORS.AccentSoft or Color3.fromRGB(36, 42, 56)
        badge.Text = "#" .. i
        badge.TextColor3 = COLORS.TextMain
        badge.Font = Enum.Font.GothamBold
        badge.TextSize = 9
        badge.Parent = row
        addCorner(badge, 4)

        local info = Instance.new("TextLabel")
        info.Size = UDim2.new(1, -82, 1, 0)
        info.Position = UDim2.new(0, 35, 0, 0)
        info.BackgroundTransparency = 1
        info.Text = string.format("%s ($%d)", step.label, step.cost or 0)
        info.TextColor3 = COLORS.TextMain
        info.Font = Enum.Font.GothamMedium
        info.TextSize = 10
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.TextTruncate = Enum.TextTruncate.AtEnd
        info.Parent = row

        local delBtn = Instance.new("TextButton")
        delBtn.Size = UDim2.new(0, 38, 0, 22)
        delBtn.Position = UDim2.new(1, -43, 0.5, -11)
        delBtn.BackgroundColor3 = Color3.fromRGB(58, 28, 34)
        delBtn.Text = "Xóa"
        delBtn.TextColor3 = Color3.fromRGB(245, 115, 120)
        delBtn.Font = Enum.Font.GothamBold
        delBtn.TextSize = 9
        delBtn.Parent = row
        addCorner(delBtn, 5)

        delBtn.MouseButton1Click:Connect(function()
            table.remove(macroSteps, i)
            updateMacroStat()
            addLog(string.format("Đã xóa bước #%d khỏi kịch bản.", i), COLORS.Amber)
        end)
    end
end

refreshWorkspaceFilesUI = function()
    for _, child in ipairs(FilesScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    if type(listfiles) ~= "function" then return end
    ensureWorkspace()
    local ok, files = pcall(listfiles, MACRO_DIR)
    if not ok or type(files) ~= "table" then return end

    for idx, fullPath in ipairs(files) do
        local nameOnly = tostring(fullPath):match("([^/\\]+)%.json$")
        if nameOnly then
            local isCurrent = (nameOnly == CONFIG.ActiveMacro)
            local row = Instance.new("Frame")
            row.LayoutOrder = idx
            row.Size = UDim2.new(1, 0, 0, 34)
            row.BackgroundColor3 = isCurrent and COLORS.AccentSoft or COLORS.BgCard
            row.Parent = FilesScroll
            addCorner(row, 6)
            addStroke(row, isCurrent and COLORS.Accent or COLORS.Stroke, 0.25)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size = UDim2.new(1, -96, 1, 0)
            nameLbl.Position = UDim2.new(0, 8, 0, 0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Text = nameOnly .. ".json" .. (isCurrent and " [Đang chọn]" or "")
            nameLbl.TextColor3 = isCurrent and Color3.fromRGB(145, 205, 255) or COLORS.TextMain
            nameLbl.Font = Enum.Font.GothamBold
            nameLbl.TextSize = 10
            nameLbl.TextXAlignment = Enum.TextXAlignment.Left
            nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.Parent = row

            local loadBtn = Instance.new("TextButton")
            loadBtn.Size = UDim2.new(0, 42, 0, 22)
            loadBtn.Position = UDim2.new(1, -88, 0.5, -11)
            loadBtn.BackgroundColor3 = COLORS.Accent
            loadBtn.Text = "Nạp"
            loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            loadBtn.Font = Enum.Font.GothamBold
            loadBtn.TextSize = 9
            loadBtn.Parent = row
            addCorner(loadBtn, 5)

            local delBtn = Instance.new("TextButton")
            delBtn.Size = UDim2.new(0, 38, 0, 22)
            delBtn.Position = UDim2.new(1, -42, 0.5, -11)
            delBtn.BackgroundColor3 = Color3.fromRGB(58, 28, 34)
            delBtn.Text = "Xóa"
            delBtn.TextColor3 = Color3.fromRGB(245, 115, 120)
            delBtn.Font = Enum.Font.GothamBold
            delBtn.TextSize = 9
            delBtn.Parent = row
            addCorner(delBtn, 5)

            loadBtn.MouseButton1Click:Connect(function()
                loadMacroNamed(nameOnly)
            end)

            delBtn.MouseButton1Click:Connect(function()
                if type(delfile) == "function" then
                    pcall(delfile, fullPath)
                    refreshWorkspaceFilesUI()
                    addLog("Đã xóa file " .. nameOnly .. ".json", COLORS.Amber)
                end
            end)
        end
    end
end

SaveNamedBtn.MouseButton1Click:Connect(function()
    saveMacroNamed(MacroNameBox.Text)
end)

ClearAllStepsBtn.MouseButton1Click:Connect(function()
    macroSteps = {}
    updateMacroStat()
    NextStepStat.Text = "Kịch bản đã trống."
    addLog("Đã xóa toàn bộ các bước.", COLORS.Amber)
end)

-- =========================================================================
-- HỆ THỐNG ĐỌC TIỀN TỐC ĐỘ CAO (80MS FAST-POLL)
-- =========================================================================
local function parseMoneyText(str)
    if type(str) ~= "string" then return nil end
    local clean = str:gsub("<[^>]+>", "")
    local numStr, suffix = clean:match("%$?%s*([%d,]+%.?%d*)%s*([KkMmBb]?)")
    if not numStr or numStr == "" then return nil end
    numStr = numStr:gsub(",", "")
    local val = tonumber(numStr)
    if not val then return nil end
    suffix = (suffix or ""):upper()
    if suffix == "K" then val = val * 1000
    elseif suffix == "M" then val = val * 1000000
    elseif suffix == "B" then val = val * 1000000000 end
    return math.floor(val + 0.5)
end

local function getCurrentMoney()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        for _, child in ipairs(ls:GetChildren()) do
            if child:IsA("IntValue") or child:IsA("NumberValue") then
                local n = child.Name:lower()
                if n:find("cash") or n:find("money") or n:find("gold") or n:find("coin") then
                    return child.Value
                end
            end
        end
    end

    for _, attrName in ipairs({"Cash", "Money", "Coins", "Gold"}) do
        local v = LocalPlayer:GetAttribute(attrName)
        if type(v) == "number" then
            return v
        end
    end

    if cachedMoneyLabel and cachedMoneyLabel.Parent and not cachedMoneyLabel:IsDescendantOf(ScreenGui) then
        local parsed = parseMoneyText(cachedMoneyLabel.Text)
        if parsed then return parsed end
    end

    local matchGui = PlayerGui:FindFirstChild("Match")
    local inspectMenu = matchGui and matchGui:FindFirstChild("InspectMenu")

    for _, obj in ipairs(PlayerGui:GetDescendants()) do
        if obj:IsA("TextLabel") and obj.Visible and not obj:IsDescendantOf(ScreenGui) then
            local inInspect = inspectMenu and obj:IsDescendantOf(inspectMenu)
            if not inInspect then
                local nameLower = obj.Name:lower()
                local parentName = obj.Parent and obj.Parent.Name:lower() or ""
                local txt = obj.Text
                if #txt > 0 and #txt <= 25 and not txt:find("/") and not txt:find(":") then
                    local isMoneyName = nameLower:find("cash") or nameLower:find("money") or nameLower:find("coin")
                        or parentName:find("cash") or parentName:find("money")
                    local hasDollar = txt:find("%$") ~= nil
                    if isMoneyName or hasDollar then
                        local parsed = parseMoneyText(txt)
                        if parsed and parsed >= 0 then
                            cachedMoneyLabel = obj
                            return parsed
                        end
                    end
                end
            end
        end
    end

    return serverTrackedMoney
end

-- =========================================================================
-- TÌM UNIT TRÊN SÂN & XÁC THỰC TIỀN TRỪ / TỒN TẠI UNIT
-- =========================================================================
local function getTroopsFolder()
    return workspace:FindFirstChild("Troops") or workspace:FindFirstChild("Units")
end

local function findTroopNearPos(unitName, targetPos, maxRadius)
    local troopsFolder = getTroopsFolder()
    if not troopsFolder or not targetPos then return nil, 9999 end

    local bestModel, bestDist = nil, 9999
    for _, model in ipairs(troopsFolder:GetChildren()) do
        if model:IsA("Model") and (not unitName or model.Name == unitName) then
            local pos = model:GetPivot().Position
            local dist = (Vector2.new(pos.X, pos.Z) - Vector2.new(targetPos.X, targetPos.Z)).Magnitude
            if dist < bestDist then
                bestDist = dist
                bestModel = model
            end
        end
    end
    if maxRadius and bestDist > maxRadius then
        return nil, bestDist
    end
    return bestModel, bestDist
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local cam = workspace.CurrentCamera
        local troopsFolder = getTroopsFolder()
        if not cam or not troopsFolder then return end

        local ray = cam:ViewportPointToRay(input.Position.X, input.Position.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances = {troopsFolder}

        local result = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
        if result and result.Instance then
            local model = result.Instance:FindFirstAncestorOfClass("Model")
            if model and model.Parent == troopsFolder then
                selectedTroopModel = model
            end
        end
    end
end)

local function getUpgradeButton()
    local matchGui = PlayerGui:FindFirstChild("Match")
    local inspect = matchGui and matchGui:FindFirstChild("InspectMenu")
    local upgFrame = inspect and inspect:FindFirstChild("Upgrade")
    local upgBtn = upgFrame and upgFrame:FindFirstChild("UpgradeButton")
    return upgBtn, inspect
end

local function readInspectUpgradeCost()
    local upgBtn, inspect = getUpgradeButton()
    if upgBtn then
        local p = parseMoneyText(upgBtn.Text)
        if p and p > 0 then return p end
        for _, d in ipairs(upgBtn:GetDescendants()) do
            if d:IsA("TextLabel") then
                local subP = parseMoneyText(d.Text)
                if subP and subP > 0 then return subP end
            end
        end
    end
    if inspect then
        for _, d in ipairs(inspect:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text:find("%$") then
                local subP = parseMoneyText(d.Text)
                if subP and subP > 0 then return subP end
            end
        end
    end
    return nil
end

local function triggerUpgradeViaUI(unitName, unitPos)
    local upgBtn, inspect = getUpgradeButton()
    if not upgBtn then
        addLog("Không tìm thấy UpgradeButton trong InspectMenu!", COLORS.Red)
        return false
    end

    local troop = findTroopNearPos(unitName, unitPos, 8)
    if troop then
        local cd = troop:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and type(fireclickdetector) == "function" then
            pcall(fireclickdetector, cd)
            task.wait(0.08)
        end

        if inspect and not inspect.Visible then
            local cam = workspace.CurrentCamera
            if cam then
                local screenPt, onScreen = cam:WorldToViewportPoint(troop:GetPivot().Position + Vector3.new(0, 2, 0))
                if onScreen then
                    pcall(function()
                        local vim = game:GetService("VirtualInputManager")
                        vim:SendMouseButtonEvent(screenPt.X, screenPt.Y, 0, true, game, 1)
                        task.wait(0.03)
                        vim:SendMouseButtonEvent(screenPt.X, screenPt.Y, 0, false, game, 1)
                    end)
                    task.wait(0.12)
                end
            end
        end
    end

    if type(firesignal) == "function" then
        pcall(firesignal, upgBtn.Activated)
        pcall(firesignal, upgBtn.MouseButton1Click)
        pcall(firesignal, upgBtn.MouseButton1Down)
    else
        local absPos = upgBtn.AbsolutePosition
        local absSize = upgBtn.AbsoluteSize
        local cx = absPos.X + absSize.X * 0.5
        local cy = absPos.Y + absSize.Y * 0.5
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            task.wait(0.03)
            vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
        end)
    end
    return true
end

-- =========================================================================
-- KẾT NỐI DATAREMOTE & HỆ THỐNG AUTO REPLAY
-- =========================================================================
local container = ReplicatedStorage:FindFirstChild("NetworkingContainer")
local DataRemote = (container and container:FindFirstChild("DataRemote"))
    or ReplicatedStorage:FindFirstChild("DataRemote", true)

local function sendPacket(args)
    if not DataRemote then return end
    isInternalFire = true
    pcall(function()
        DataRemote:FireServer({args})
    end)
    isInternalFire = false
end

local function clonePacket(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = (type(v) == "table") and clonePacket(v) or v
    end
    return copy
end

local function isMatchFinishedUIActive()
    local matchGui = PlayerGui:FindFirstChild("Match")
    if not matchGui then return false end

    for _, obj in ipairs(matchGui:GetDescendants()) do
        if obj:IsA("GuiObject") and obj.Visible then
            local n = obj.Name:lower()
            if n:find("victory") or n:find("defeat") or n:find("gameover")
                or n:find("finished") or n:find("result") or n:find("endscreen")
                or n:find("replay") or n:find("playagain") then
                if obj.AbsoluteSize.X > 10 and obj.AbsoluteSize.Y > 10 then
                    return true
                end
            end
        end
    end
    return false
end

local function executeAutoReplay(reason)
    if not CONFIG.AutoReplay then return end
    local now = os.clock()
    if (now - STATE.LastReplaySent) < 3.5 then return end
    STATE.LastReplaySent = now

    if STATE.Playing then
        STATE.StopRequested = true
    end

    addLog("Auto Replay (" .. tostring(reason) .. "): Đang gửi phiếu chơi lại...", COLORS.Emerald)

    task.spawn(function()
        for _, rf in ipairs(ReplicatedStorage:GetDescendants()) do
            if rf:IsA("RemoteFunction") then
                local n = rf.Name:lower()
                if n:find("finished_vote") or n:find("vote") or n:find("replay") then
                    task.spawn(function()
                        pcall(function() rf:InvokeServer("replay") end)
                        pcall(function() rf:InvokeServer("Replay") end)
                    end)
                end
            end
        end
    end)

    if DataRemote then
        if CONFIG.LearnedReplayCmd and CONFIG.LearnedReplayCmd ~= "" then
            sendPacket({CONFIG.LearnedReplayCmd})
            sendPacket({CONFIG.LearnedReplayCmd, "replay"})
        end
        sendPacket({P .. "m"})
        sendPacket({P .. "m", "replay"})
        sendPacket({P .. "n"})
    end

    local matchGui = PlayerGui:FindFirstChild("Match")
    if matchGui then
        for _, obj in ipairs(matchGui:GetDescendants()) do
            if obj:IsA("GuiButton") and obj.Visible then
                local n = obj.Name:lower()
                local txt = ""
                if obj:IsA("TextButton") then
                    txt = obj.Text:lower()
                else
                    local lbl = obj:FindFirstChildWhichIsA("TextLabel", true)
                    if lbl then txt = lbl.Text:lower() end
                end

                if n:find("replay") or n:find("again") or txt:find("replay") or txt:find("again") or txt:find("chơi lại") then
                    if type(firesignal) == "function" then
                        pcall(firesignal, obj.Activated)
                        pcall(firesignal, obj.MouseButton1Click)
                        pcall(firesignal, obj.MouseButton1Down)
                    else
                        local absPos = obj.AbsolutePosition
                        local absSize = obj.AbsoluteSize
                        pcall(function()
                            local vim = game:GetService("VirtualInputManager")
                            vim:SendMouseButtonEvent(absPos.X + absSize.X * 0.5, absPos.Y + absSize.Y * 0.5, 0, true, game, 1)
                            task.wait(0.03)
                            vim:SendMouseButtonEvent(absPos.X + absSize.X * 0.5, absPos.Y + absSize.Y * 0.5, 0, false, game, 1)
                        end)
                    end
                end
            end
        end
    end
end

local function recordPacketAsync(pkt, moneyBefore)
    local cmd = pkt[1]
    local p2 = pkt[2]
    if type(cmd) ~= "string" then return end
    if cmd ~= P .. "e" and cmd ~= P .. "}" then return end

    task.wait(0.28)
    local moneyAfter = getCurrentMoney() or moneyBefore
    local spent = math.max(0, moneyBefore - moneyAfter)

    local requiredMoney = 0
    if cmd == P .. "}" then
        requiredMoney = 0
    elseif spent > 0 then
        requiredMoney = spent
    else
        requiredMoney = moneyBefore
    end

    local isPlace = (cmd == P .. "e" and typeof(pkt[3]) == "Vector3")
    local stepLabel = isPlace
        and string.format("Đặt %s (%.0f, %.0f)", tostring(p2), pkt[3].X, pkt[3].Z)
        or ("Chọn độ khó: " .. tostring(p2))

    table.insert(macroSteps, {
        type = "packet",
        label = stepLabel,
        cost = requiredMoney,
        args = pkt,
        unitName = isPlace and tostring(p2) or nil,
        unitPos = isPlace and pkt[3] or nil,
    })
    updateMacroStat()
    addLog(string.format("[Ghi #%d] %s | Cần: $%d", #macroSteps, stepLabel, requiredMoney), Color3.fromRGB(250, 195, 85))
end

task.spawn(function()
    pcall(function()
        for _, re in ipairs(ReplicatedStorage:GetDescendants()) do
            if re:IsA("RemoteEvent") then
                local n = re.Name:lower()
                if n:find("game_finished") or n:find("match_end") or n:find("finished") then
                    re.OnClientEvent:Connect(function()
                        if CONFIG.AutoReplay then
                            task.wait(0.6)
                            executeAutoReplay("ev_game_finished")
                        end
                    end)
                end
            end
        end
    end)

    if DataRemote then
        pcall(function()
            DataRemote.OnClientEvent:Connect(function(arg1)
                if type(arg1) ~= "table" then return end

                local finishedDetected = false
                local function scanIncoming(tbl, depth)
                    if depth > 4 or type(tbl) ~= "table" then return end
                    for k, v in pairs(tbl) do
                        if type(k) == "string" then
                            local kl = k:lower()
                            if (kl == "cash" or kl == "money" or kl == "coins" or kl == "gold") and type(v) == "number" then
                                serverTrackedMoney = v
                            elseif kl:find("finished") or kl:find("gameover") or kl:find("victory") or kl:find("defeat") then
                                finishedDetected = true
                            end
                        elseif type(v) == "string" then
                            local vl = v:lower()
                            if vl:find("game_finished") or vl:find("match_finished") or vl:find("victory") or vl:find("defeat") then
                                finishedDetected = true
                            end
                        elseif type(v) == "table" then
                            scanIncoming(v, depth + 1)
                        end
                    end
                end
                scanIncoming(arg1, 1)

                if finishedDetected and CONFIG.AutoReplay then
                    task.delay(0.8, function()
                        executeAutoReplay("DataRemote Event")
                    end)
                end
            end)
        end)

        local lastHookTime = 0
        local function onDataRemoteFired(firstArg)
            if isInternalFire then return end
            if type(firstArg) ~= "table" then return end

            local packets = {}
            if type(firstArg[1]) == "table" then
                for _, p in ipairs(firstArg) do
                    table.insert(packets, clonePacket(p))
                end
            elseif type(firstArg[1]) == "string" then
                table.insert(packets, clonePacket(firstArg))
            end

            for _, pkt in ipairs(packets) do
                local cmd = pkt[1]
                if type(cmd) == "string" and cmd:sub(1, #P) == P and isMatchFinishedUIActive() then
                    if cmd ~= P .. "e" and cmd ~= P .. "}" and cmd ~= P .. "l" then
                        if CONFIG.LearnedReplayCmd ~= cmd then
                            CONFIG.LearnedReplayCmd = cmd
                            saveConfigToDisk()
                            addLog("Auto-Sniff: Đã học mã lệnh Replay mới!", Color3.fromRGB(130, 195, 255))
                        end
                    end
                end
            end

            if not STATE.Recording then return end
            local now = os.clock()
            if (now - lastHookTime) < 0.03 then return end
            lastHookTime = now

            if #packets > 0 then
                local moneyBefore = lastKnownMoney or 0
                for _, pkt in ipairs(packets) do
                    task.spawn(recordPacketAsync, pkt, moneyBefore)
                end
            end
        end

        local hooked = false
        if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
            hooked = pcall(function()
                local oldNamecall
                oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
                    local method = getnamecallmethod()
                    if self == DataRemote and method == "FireServer" then
                        local arg1 = ...
                        onDataRemoteFired(arg1)
                    end
                    return oldNamecall(self, ...)
                end)
            end)
        end

        if not hooked and type(hookfunction) == "function" and DataRemote.FireServer then
            pcall(function()
                local oldFire
                oldFire = hookfunction(DataRemote.FireServer, function(self, ...)
                    if self == DataRemote then
                        local arg1 = ...
                        onDataRemoteFired(arg1)
                    end
                    return oldFire(self, ...)
                end)
            end)
        end
    end
end)

local connectedButtons = {}
local lastUpgradeClickTime = 0

local function hookUpgradeButtonUI(btn)
    if connectedButtons[btn] then return end
    connectedButtons[btn] = true

    btn.Activated:Connect(function()
        if not STATE.Recording or STATE.Playing then return end
        local now = os.clock()
        if (now - lastUpgradeClickTime) < 0.25 then return end
        lastUpgradeClickTime = now

        local moneyBefore = getCurrentMoney() or lastKnownMoney or 0
        local uiCost = readInspectUpgradeCost()

        local troop = selectedTroopModel
        if not troop or not troop.Parent then
            local tf = getTroopsFolder()
            local children = tf and tf:GetChildren()
            if children and #children > 0 then
                troop = children[#children]
            end
        end

        local uName = troop and troop.Name or "Unit"
        local uPos = troop and troop:GetPivot().Position or Vector3.new(0, 0, 0)

        task.spawn(function()
            task.wait(0.28)
            local moneyAfter = getCurrentMoney() or moneyBefore
            local spent = math.max(0, moneyBefore - moneyAfter)
            local requiredMoney = (spent > 0) and spent or (uiCost or moneyBefore)

            local stepLabel = string.format("Nâng cấp %s (%.0f, %.0f)", uName, uPos.X, uPos.Z)
            table.insert(macroSteps, {
                type = "ui_upgrade",
                label = stepLabel,
                cost = requiredMoney,
                unitName = uName,
                unitPos = uPos,
            })
            updateMacroStat()
            addLog(string.format("[Ghi #%d] %s | Cần: $%d", #macroSteps, stepLabel, requiredMoney), Color3.fromRGB(165, 225, 255))
        end)
    end)
end

task.spawn(function()
    while ScreenGui.Parent do
        local upgBtn = getUpgradeButton()
        if upgBtn then
            hookUpgradeButtonUI(upgBtn)
        end
        task.wait(0.8)
    end
end)

-- =========================================================================
-- FAST-EXECUTION & STRICT STEP VERIFICATION ENGINE
-- =========================================================================
local function waitForEnoughMoneyFast(need, idx, label)
    if need <= 0 then return true end
    setStatus(string.format("Bước %d/%d: Chờ đủ $%d...", idx, #macroSteps, need), COLORS.Amber)
    NextStepStat.Text = string.format("Kế tiếp: %s (Cần $%d)", label, need)

    while not STATE.StopRequested do
        local curMoney = getCurrentMoney()
        if curMoney and curMoney >= need then
            task.wait(0.06)
            local recheck = getCurrentMoney()
            if recheck and recheck >= need then
                return true
            end
        end
        task.wait(CONFIG.CheckInterval)
    end
    return false
end

local function verifyPlaceSuccess(step, moneyBefore, troopsCountBefore)
    local tf = getTroopsFolder()
    local troopsCountAfter = tf and #tf:GetChildren() or 0
    local moneyAfter = getCurrentMoney() or moneyBefore
    local moneyDeducted = (moneyBefore - moneyAfter) >= math.max(1, (step.cost or 0) * 0.5)

    local foundAtSpot = false
    if step.unitPos then
        local model = findTroopNearPos(step.unitName, step.unitPos, 4.5)
        if model then
            foundAtSpot = true
        end
    end

    return moneyDeducted or (troopsCountAfter > troopsCountBefore) or foundAtSpot
end

local function recheckPreviousStepIfFailed(prevStep, prevIdx)
    if not CONFIG.StrictVerify or not prevStep then return end
    local isPrevPlace = (prevStep.args and prevStep.args[1] == P .. "e")
    if not isPrevPlace or not prevStep.unitPos then return end

    local existingUnit = findTroopNearPos(prevStep.unitName, prevStep.unitPos, 4.5)
    if existingUnit then
        return
    end

    addLog(string.format("⚠ Phát hiện bước #%d (%s) chưa có unit! Đang đặt lại...", prevIdx, prevStep.label), COLORS.Amber)
    for retry = 1, 5 do
        if STATE.StopRequested then break end
        if not waitForEnoughMoneyFast(prevStep.cost or 0, prevIdx, "[Bù] " .. prevStep.label) then
            break
        end
        local mBefore = getCurrentMoney() or 0
        local tf = getTroopsFolder()
        local cBefore = tf and #tf:GetChildren() or 0

        sendPacket(prevStep.args)
        task.wait(0.28)

        if verifyPlaceSuccess(prevStep, mBefore, cBefore) then
            addLog(string.format("✓ Đã khắc phục xong bước #%d!", prevIdx), COLORS.Emerald)
            return
        end
    end
end

local function executeSingleStep(step, idx)
    local need = step.cost or 0
    if not waitForEnoughMoneyFast(need, idx, step.label) then
        return false
    end
    if STATE.StopRequested then return false end

    setStatus(string.format("Thực hiện %d/%d: %s", idx, #macroSteps, step.label), COLORS.Accent)

    if step.type == "ui_upgrade" then
        local mBefore = getCurrentMoney() or 0
        triggerUpgradeViaUI(step.unitName, step.unitPos)
        task.wait(0.22)
        local mAfter = getCurrentMoney() or mBefore
        if CONFIG.StrictVerify and need > 0 and (mBefore - mAfter) < (need * 0.5) and mAfter >= need then
            triggerUpgradeViaUI(step.unitName, step.unitPos)
            task.wait(0.22)
        end
    elseif step.args then
        local isPlaceCmd = (step.args[1] == P .. "e")
        if isPlaceCmd then
            local success = false
            for attempt = 1, 6 do
                if STATE.StopRequested then break end
                if not waitForEnoughMoneyFast(need, idx, step.label) then break end

                local mBefore = getCurrentMoney() or 0
                local tf = getTroopsFolder()
                local cBefore = tf and #tf:GetChildren() or 0

                sendPacket(step.args)
                task.wait(0.26)

                if verifyPlaceSuccess(step, mBefore, cBefore) then
                    success = true
                    break
                else
                    addLog(string.format("↻ Bước #%d chưa trừ tiền/chưa đặt xong, thử lại (%d/6)...", idx, attempt), COLORS.Amber)
                end
            end
            if not success and not STATE.StopRequested then
                addLog(string.format("✕ Bước #%d (%s) không xác nhận được sau 6 lần thử.", idx, step.label), COLORS.Red)
            end
        else
            sendPacket(step.args)
            task.wait(0.18)
        end
    end

    addLog(string.format("[Phát %d/%d] %s", idx, #macroSteps, step.label), Color3.fromRGB(130, 195, 255))
    return true
end

local function playMacro()
    if STATE.Playing then
        STATE.StopRequested = true
        addLog("Đang dừng phát Macro...", COLORS.Amber)
        return
    end
    if #macroSteps == 0 then
        addLog("Kịch bản trống! Hãy bấm '● Ghi Macro' trước.", COLORS.Red)
        return
    end

    STATE.Playing = true
    STATE.StopRequested = false
    PlayBtn.Text = "■ Dừng Phát"
    PlayBtn.BackgroundColor3 = COLORS.Amber

    repeat
        addLog(string.format("Bắt đầu chạy Macro (%d bước)...", #macroSteps), COLORS.Emerald)

        for idx, step in ipairs(macroSteps) do
            if STATE.StopRequested then break end

            if idx > 1 then
                recheckPreviousStepIfFailed(macroSteps[idx - 1], idx - 1)
            end

            if STATE.StopRequested then break end
            executeSingleStep(step, idx)
            task.wait(CONFIG.ActionDelay)
        end

        if not STATE.StopRequested and #macroSteps > 0 then
            recheckPreviousStepIfFailed(macroSteps[#macroSteps], #macroSteps)
        end

        if CONFIG.LoopPlay and not STATE.StopRequested then
            addLog("Chế độ Lặp Vòng: Chờ ván mới (3s)...", Color3.fromRGB(145, 205, 255))
            task.wait(3)
        end
    until not CONFIG.LoopPlay or STATE.StopRequested

    STATE.Playing = false
    STATE.StopRequested = false
    PlayBtn.Text = "▶ Phát Ngay"
    PlayBtn.BackgroundColor3 = COLORS.Accent
    NextStepStat.Text = "Đã hoàn tất kịch bản."
    setStatus("Hoàn tất Macro!", COLORS.Emerald)
    addLog("Đã chạy xong toàn bộ kịch bản Macro.", COLORS.Emerald)
end

-- =========================================================================
-- KHỞI TẠO 8 NÚT CÔNG TẮC & VÒNG LẶP TỰ ĐỘNG
-- =========================================================================
loadConfigFromDisk()

refreshAutoMacroUI = createGridToggle(0, 0, "Auto Macro", CONFIG.AutoMacro, COLORS.EmeraldSoft, function(v)
    CONFIG.AutoMacro = v
    saveConfigToDisk()
    if not v and STATE.Playing then
        STATE.StopRequested = true
    end
    addLog(v and "Đã BẬT Auto Macro (Tự chạy khi vào trận)" or "Đã TẮT Auto Macro", v and COLORS.Emerald or COLORS.Amber)
end)

refreshAutoReplayUI = createGridToggle(1, 0, "Auto Replay", CONFIG.AutoReplay, COLORS.EmeraldSoft, function(v)
    CONFIG.AutoReplay = v
    saveConfigToDisk()
    addLog(v and "Đã BẬT Auto Replay (Tự chơi lại khi hết trận)" or "Đã TẮT Auto Replay", v and COLORS.Emerald or COLORS.Amber)
end)

refreshLowGfxUI = createGridToggle(0, 1, "Giảm Đồ Họa", CONFIG.LowGFX, COLORS.AccentSoft, function(v)
    CONFIG.LowGFX = v
    saveConfigToDisk()
    applyLowGraphicsMode(v)
end)

refreshAutoSkipUI = createGridToggle(1, 1, "Auto Skip", CONFIG.AutoSkip, COLORS.AccentSoft, function(v)
    CONFIG.AutoSkip = v
    saveConfigToDisk()
    if v and DataRemote then sendPacket({P .. "l"}) end
end)

refreshAutoStartUI = createGridToggle(0, 2, "Start Sảnh", CONFIG.AutoStart, COLORS.AccentSoft, function(v)
    CONFIG.AutoStart = v
    saveConfigToDisk()
end)

refreshVerifyUI = createGridToggle(1, 2, "Check Lại Bước", CONFIG.StrictVerify, COLORS.AccentSoft, function(v)
    CONFIG.StrictVerify = v
    saveConfigToDisk()
end)

refreshLoopPlayUI = createGridToggle(0, 3, "Lặp Vòng", CONFIG.LoopPlay, COLORS.AccentSoft, function(v)
    CONFIG.LoopPlay = v
    saveConfigToDisk()
end)

local ManualReplayBtn = Instance.new("TextButton")
ManualReplayBtn.Size = UDim2.new(0.5, -3, 0, 26)
ManualReplayBtn.Position = UDim2.new(0.5, 3, 0, 78 + 3 * 31)
ManualReplayBtn.BackgroundColor3 = COLORS.BgCard
ManualReplayBtn.Text = "↻ Replay Ngay"
ManualReplayBtn.TextColor3 = Color3.fromRGB(130, 195, 255)
ManualReplayBtn.Font = Enum.Font.GothamBold
ManualReplayBtn.TextSize = 10
ManualReplayBtn.Parent = PageMain
addCorner(ManualReplayBtn, 7)
addStroke(ManualReplayBtn, COLORS.Accent, 0.35)

ManualReplayBtn.MouseButton1Click:Connect(function()
    STATE.LastReplaySent = 0
    local prev = CONFIG.AutoReplay
    CONFIG.AutoReplay = true
    executeAutoReplay("Thủ công")
    CONFIG.AutoReplay = prev
end)

RecordBtn.MouseButton1Click:Connect(function()
    if STATE.Playing then
        addLog("Hãy dừng Phát Macro trước khi Ghi.", COLORS.Red)
        return
    end
    STATE.Recording = not STATE.Recording
    if STATE.Recording then
        if CONFIG.AutoMacro then
            CONFIG.AutoMacro = false
            refreshAutoMacroUI(false)
            saveConfigToDisk()
        end
        RecordBtn.Text = "■ Dừng Ghi"
        RecordBtn.BackgroundColor3 = COLORS.Amber
        setStatus("ĐANG GHI MACRO - Đặt & Nâng cấp!", COLORS.Red)
        addLog("Đang ghi: Đặt quân & bấm UpgradeButton sẽ tự lưu chi phí.", COLORS.Amber)
    else
        RecordBtn.Text = "● Ghi Macro"
        RecordBtn.BackgroundColor3 = COLORS.Red
        setStatus("Đã dừng ghi | Lưu " .. #macroSteps .. " bước", COLORS.Emerald)
        addLog("Đã dừng ghi Macro.", COLORS.Emerald)
    end
end)

PlayBtn.MouseButton1Click:Connect(function()
    if STATE.Recording then
        STATE.Recording = false
        RecordBtn.Text = "● Ghi Macro"
        RecordBtn.BackgroundColor3 = COLORS.Red
    end
    task.spawn(playMacro)
end)

task.spawn(function()
    while ScreenGui.Parent do
        local m = getCurrentMoney()
        if m then
            lastKnownMoney = m
            MoneyStat.Text = string.format("Tiền: $%d", m)
        else
            MoneyStat.Text = "Tiền: (Đang dò...)"
        end
        task.wait(CONFIG.CheckInterval)
    end
end)

local function tryTriggerLobbyStart()
    local lobby = PlayerGui:FindFirstChild("Lobby")
    if not lobby then return false end

    local qf = lobby:FindFirstChild("QueueFrame", true)
    local rb = qf and (qf:FindFirstChild("ReadyButton", true) or qf:FindFirstChild("StartButton", true))
    if not rb then
        for _, obj in ipairs(lobby:GetDescendants()) do
            if obj:IsA("GuiButton") and obj.Visible then
                local n = obj.Name:lower()
                local txt = obj:IsA("TextButton") and obj.Text:lower() or ""
                if n:find("ready") or n:find("start") or txt:find("ready") or txt:find("start") then
                    rb = obj
                    break
                end
            end
        end
    end

    if rb and rb.Visible then
        if type(firesignal) == "function" then
            pcall(firesignal, rb.Activated)
            pcall(firesignal, rb.MouseButton1Click)
            pcall(firesignal, rb.MouseButton1Down)
        else
            local absPos = rb.AbsolutePosition
            local absSize = rb.AbsoluteSize
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendMouseButtonEvent(absPos.X + absSize.X * 0.5, absPos.Y + absSize.Y * 0.5, 0, true, game, 1)
                task.wait(0.03)
                vim:SendMouseButtonEvent(absPos.X + absSize.X * 0.5, absPos.Y + absSize.Y * 0.5, 0, false, game, 1)
            end)
        end
        return true
    end
    return false
end

task.spawn(function()
    while ScreenGui.Parent do
        local inMatch = PlayerGui:FindFirstChild("Match") ~= nil
        local matchFinished = inMatch and isMatchFinishedUIActive()

        if CONFIG.AutoReplay and matchFinished then
            executeAutoReplay("Phát hiện màn hình kết thúc")
        end

        if CONFIG.AutoMacro and inMatch and not matchFinished and not STATE.Playing and not STATE.Recording and #macroSteps > 0 then
            addLog("Auto Macro: Phát hiện vào trận, tự động chạy kịch bản...", COLORS.Emerald)
            task.spawn(playMacro)
            task.wait(1.5)
        end

        if CONFIG.AutoStart then
            if tryTriggerLobbyStart() then
                task.wait(2)
            end
        end

        if CONFIG.AutoSkip and DataRemote and inMatch and not matchFinished then
            sendPacket({P .. "l"})
        end
        task.wait(1.0)
    end
end)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    MinBtn.Text = minimized and "+" or "—"
    TweenService:Create(MainFrame, TweenInfo.new(0.18), {
        Size = minimized and UDim2.new(0, FULL_WIDTH, 0, 42) or UDim2.new(0, FULL_WIDTH, 0, FULL_HEIGHT)
    }):Play()
end)

CloseBtn.MouseButton1Click:Connect(function()
    STATE.StopRequested = true
    ScreenGui:Destroy()
end)

MacroNameBox.Text = CONFIG.ActiveMacro
if not loadMacroNamed(CONFIG.ActiveMacro) then
    updateMacroStat()
end
refreshWorkspaceFilesUI()

if CONFIG.LowGFX then
    applyLowGraphicsMode(true)
end

addLog("TD Macro Hub v6.5 Pro sẵn sàng!", COLORS.Emerald)
