local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local P = string.char(0xE2, 0x81, 0x82) -- Tiền tố MultiboxFramework (\xE2\x81\x82)

local MACRO_FILE = "TDAutoHub_Macro_v4.json"
local macroSteps = {}

local STATE = {
    Recording = false,
    Playing = false,
    AutoStart = false,
    AutoSkip = false,
    StopRequested = false,
}

local isInternalFire = false
local cachedMoneyLabel = nil
local lastKnownMoney = 0
local serverTrackedMoney = nil
local selectedTroopModel = nil

-- Xóa UI cũ nếu chạy lại
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
if not pcall(function() local _ = guiParent.Name end) then
    guiParent = PlayerGui
end
local oldGui = guiParent:FindFirstChild("TDMacroHub")
if oldGui then oldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TDMacroHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local function addCorner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = obj
    return c
end

local function addStroke(obj, color, trans)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(48, 52, 62)
    s.Transparency = trans or 0.4
    s.Thickness = 1
    s.Parent = obj
    return s
end

-- Khung chính (294x460 tối ưu cảm ứng mobile)
local FULL_HEIGHT = 460
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 294, 0, FULL_HEIGHT)
MainFrame.Position = UDim2.new(0.5, -147, 0.5, -math.floor(FULL_HEIGHT / 2))
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
addCorner(MainFrame, 10)
addStroke(MainFrame, Color3.fromRGB(55, 60, 72), 0.3)

-- Header kéo thả
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(24, 27, 35)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -76, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "TD Macro Hub v4.1 (v3 Engine + UI Upg)"
Title.TextColor3 = Color3.fromRGB(235, 238, 245)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 26)
MinBtn.Position = UDim2.new(1, -60, 0, 5)
MinBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(210, 215, 225)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 15
MinBtn.Parent = Header
addCorner(MinBtn, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -30, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(48, 30, 34)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(240, 110, 115)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 15
CloseBtn.Parent = Header
addCorner(CloseBtn, 6)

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

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -20, 1, -46)
Body.Position = UDim2.new(0, 10, 0, 40)
Body.BackgroundTransparency = 1
Body.Parent = MainFrame

-- 1. Thanh trạng thái
local StatusBar = Instance.new("Frame")
StatusBar.Size = UDim2.new(1, 0, 0, 32)
StatusBar.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
StatusBar.Parent = Body
addCorner(StatusBar, 8)
addStroke(StatusBar)

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 10, 0, 10)
StatusDot.Position = UDim2.new(0, 12, 0.5, -5)
StatusDot.BackgroundColor3 = Color3.fromRGB(90, 210, 130)
StatusDot.Parent = StatusBar
addCorner(StatusDot, 99)

local StatusText = Instance.new("TextLabel")
StatusText.Size = UDim2.new(1, -34, 1, 0)
StatusText.Position = UDim2.new(0, 28, 0, 0)
StatusText.BackgroundTransparency = 1
StatusText.Text = "Sẵn sàng hoạt động"
StatusText.TextColor3 = Color3.fromRGB(225, 230, 240)
StatusText.Font = Enum.Font.GothamMedium
StatusText.TextSize = 11
StatusText.TextXAlignment = Enum.TextXAlignment.Left
StatusText.TextTruncate = Enum.TextTruncate.AtEnd
StatusText.Parent = StatusBar

-- 2. Hàng nút Macro chính: Ghi (Record) & Phát (Play)
local RecordBtn = Instance.new("TextButton")
RecordBtn.Size = UDim2.new(0.5, -3, 0, 34)
RecordBtn.Position = UDim2.new(0, 0, 0, 38)
RecordBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 62)
RecordBtn.Text = "● Ghi Macro"
RecordBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RecordBtn.Font = Enum.Font.GothamBold
RecordBtn.TextSize = 12
RecordBtn.Parent = Body
addCorner(RecordBtn, 8)

local PlayBtn = Instance.new("TextButton")
PlayBtn.Size = UDim2.new(0.5, -3, 0, 34)
PlayBtn.Position = UDim2.new(0.5, 3, 0, 38)
PlayBtn.BackgroundColor3 = Color3.fromRGB(40, 125, 235)
PlayBtn.Text = "▶ Phát Macro"
PlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PlayBtn.Font = Enum.Font.GothamBold
PlayBtn.TextSize = 12
PlayBtn.Parent = Body
addCorner(PlayBtn, 8)

-- 3. Hàng nút phụ: Lưu File, Xóa Kịch Bản, Xóa Log
local SaveFileBtn = Instance.new("TextButton")
SaveFileBtn.Size = UDim2.new(0.36, -2, 0, 28)
SaveFileBtn.Position = UDim2.new(0, 0, 0, 78)
SaveFileBtn.BackgroundColor3 = Color3.fromRGB(36, 138, 92)
SaveFileBtn.Text = "Lưu File"
SaveFileBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SaveFileBtn.Font = Enum.Font.GothamBold
SaveFileBtn.TextSize = 11
SaveFileBtn.Parent = Body
addCorner(SaveFileBtn, 7)

local ClearMacroBtn = Instance.new("TextButton")
ClearMacroBtn.Size = UDim2.new(0.34, -2, 0, 28)
ClearMacroBtn.Position = UDim2.new(0.36, 2, 0, 78)
ClearMacroBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 66)
ClearMacroBtn.Text = "Xóa Bước"
ClearMacroBtn.TextColor3 = Color3.fromRGB(220, 226, 238)
ClearMacroBtn.Font = Enum.Font.GothamBold
ClearMacroBtn.TextSize = 11
ClearMacroBtn.Parent = Body
addCorner(ClearMacroBtn, 7)

local ClearLogBtn = Instance.new("TextButton")
ClearLogBtn.Size = UDim2.new(0.30, 0, 0, 28)
ClearLogBtn.Position = UDim2.new(0.70, 2, 0, 78)
ClearLogBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
ClearLogBtn.Text = "Xóa Log"
ClearLogBtn.TextColor3 = Color3.fromRGB(190, 196, 210)
ClearLogBtn.Font = Enum.Font.GothamMedium
ClearLogBtn.TextSize = 11
ClearLogBtn.Parent = Body
addCorner(ClearLogBtn, 7)

-- 4. Hai công tắc bổ trợ: Auto Start Lobby & Auto Skip Wave
local function createMiniToggle(xScale, wScale, labelText)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(wScale, -2, 0, 30)
    btn.Position = UDim2.new(xScale, xScale > 0 and 2 or 0, 0, 112)
    btn.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
    btn.Text = labelText .. ": TẮT"
    btn.TextColor3 = Color3.fromRGB(175, 182, 198)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = Body
    addCorner(btn, 7)
    addStroke(btn)

    local active = false
    local function setVal(v)
        active = v
        btn.BackgroundColor3 = active and Color3.fromRGB(35, 95, 180) or Color3.fromRGB(28, 32, 42)
        btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 182, 198)
        btn.Text = labelText .. (active and ": BẬT" or ": TẮT")
    end
    return btn, setVal
end

local AutoStartToggle, setAutoStartUI = createMiniToggle(0, 0.5, "Start Sảnh")
local AutoSkipToggle, setAutoSkipUI = createMiniToggle(0.5, 0.5, "Auto Skip")

-- 5. Bảng thông số Tiền hiện tại & Tiến độ Macro
local InfoBox = Instance.new("Frame")
InfoBox.Size = UDim2.new(1, 0, 0, 58)
InfoBox.Position = UDim2.new(0, 0, 0, 148)
InfoBox.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
InfoBox.Parent = Body
addCorner(InfoBox, 8)
addStroke(InfoBox)

local MoneyStat = Instance.new("TextLabel")
MoneyStat.Size = UDim2.new(1, -20, 0, 18)
MoneyStat.Position = UDim2.new(0, 10, 0, 5)
MoneyStat.BackgroundTransparency = 1
MoneyStat.Text = "Tiền trong trận: Đang dò..."
MoneyStat.TextColor3 = Color3.fromRGB(250, 205, 90)
MoneyStat.Font = Enum.Font.GothamBold
MoneyStat.TextSize = 11
MoneyStat.TextXAlignment = Enum.TextXAlignment.Left
MoneyStat.Parent = InfoBox

local MacroStat = Instance.new("TextLabel")
MacroStat.Size = UDim2.new(1, -20, 0, 18)
MacroStat.Position = UDim2.new(0, 10, 0, 23)
MacroStat.BackgroundTransparency = 1
MacroStat.Text = "Kịch bản: 0 bước đã ghi"
MacroStat.TextColor3 = Color3.fromRGB(210, 218, 232)
MacroStat.Font = Enum.Font.Gotham
MacroStat.TextSize = 11
MacroStat.TextXAlignment = Enum.TextXAlignment.Left
MacroStat.Parent = InfoBox

local NextStepStat = Instance.new("TextLabel")
NextStepStat.Size = UDim2.new(1, -20, 0, 16)
NextStepStat.Position = UDim2.new(0, 10, 0, 40)
NextStepStat.BackgroundTransparency = 1
NextStepStat.Text = "Chờ lệnh phát..."
NextStepStat.TextColor3 = Color3.fromRGB(130, 210, 165)
NextStepStat.Font = Enum.Font.Gotham
NextStepStat.TextSize = 10
NextStepStat.TextXAlignment = Enum.TextXAlignment.Left
NextStepStat.TextTruncate = Enum.TextTruncate.AtEnd
NextStepStat.Parent = InfoBox

-- 6. Khung nhật ký trực tiếp
local LogFrame = Instance.new("ScrollingFrame")
LogFrame.Size = UDim2.new(1, 0, 1, -212)
LogFrame.Position = UDim2.new(0, 0, 0, 212)
LogFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 21)
LogFrame.BorderSizePixel = 0
LogFrame.ScrollBarThickness = 3
LogFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
LogFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogFrame.Parent = Body
addCorner(LogFrame, 8)
addStroke(LogFrame)

local LogLayout = Instance.new("UIListLayout")
LogLayout.Padding = UDim.new(0, 4)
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
    StatusDot.BackgroundColor3 = color or Color3.fromRGB(90, 210, 130)
end

local function addLog(msg, color)
    logOrder += 1
    local item = Instance.new("TextLabel")
    item.LayoutOrder = logOrder
    item.Size = UDim2.new(1, 0, 0, 0)
    item.AutomaticSize = Enum.AutomaticSize.Y
    item.BackgroundTransparency = 1
    item.Text = string.format("[%s] %s", os.date("%H:%M:%S"), msg)
    item.TextColor3 = color or Color3.fromRGB(205, 212, 224)
    item.Font = Enum.Font.Code
    item.TextSize = 11
    item.TextWrapped = true
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Parent = LogFrame
    task.defer(function()
        LogFrame.CanvasPosition = Vector2.new(0, math.huge)
    end)
end

-- =========================================================================
-- HỆ THỐNG ĐỌC TIỀN TRONG TRẬN (KHÔI PHỤC BỘ DÒ V3 + LỌC CHÍNH XÁC TIỀN CHÍNH)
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

    -- Quét trên PlayerGui nhưng BỎ QUA InspectMenu và Shop để không đọc nhầm giá nâng cấp/giá unit!
    local matchGui = PlayerGui:FindFirstChild("Match")
    local inspectMenu = matchGui and matchGui:FindFirstChild("InspectMenu")

    for _, obj in ipairs(PlayerGui:GetDescendants()) do
        if obj:IsA("TextLabel") and obj.Visible and not obj:IsDescendantOf(ScreenGui) then
            if inspectMenu and obj:IsDescendantOf(inspectMenu) then
                continue
            end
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

    if serverTrackedMoney then
        return serverTrackedMoney
    end

    return nil
end

-- =========================================================================
-- LƯU & ĐỌC FILE MACRO (.JSON)
-- =========================================================================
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

local function saveMacroToDisk()
    if not writefile then
        addLog("Executor không hỗ trợ writefile.", Color3.fromRGB(245, 105, 110))
        return
    end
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
        writefile(MACRO_FILE, encoded)
        addLog(string.format("Đã lưu %d bước vào %s!", #macroSteps, MACRO_FILE), Color3.fromRGB(115, 220, 145))
    end
end

local function loadMacroFromDisk()
    if isfile and readfile and isfile(MACRO_FILE) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(MACRO_FILE))
        end)
        if ok and type(data) == "table" and #data > 0 then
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
            addLog(string.format("Đã tải %d bước từ file %s.", #macroSteps, MACRO_FILE), Color3.fromRGB(130, 195, 255))
        end
    end
end

local function updateMacroStat()
    MacroStat.Text = string.format("Kịch bản: %d bước đã ghi", #macroSteps)
end

-- =========================================================================
-- TÌM UNIT TRÊN SÂN (WORKSPACE.TROOPS) & KÍCH HOẠT NÚT UPGRADE UI
-- =========================================================================
local function getTroopsFolder()
    return workspace:FindFirstChild("Troops") or workspace:FindFirstChild("Units")
end

local function countTroopsOnField()
    local tf = getTroopsFolder()
    return tf and #tf:GetChildren() or 0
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

local function findTroopByPos(unitName, targetPos)
    local troopsFolder = getTroopsFolder()
    if not troopsFolder then return nil end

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
    return bestModel
end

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
        addLog("Không tìm thấy UpgradeButton trong InspectMenu!", Color3.fromRGB(245, 105, 110))
        return false
    end

    local troop = findTroopByPos(unitName, unitPos)
    if troop then
        local cd = troop:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and fireclickdetector then
            pcall(fireclickdetector, cd)
            task.wait(0.15)
        end

        if inspect and not inspect.Visible then
            local cam = workspace.CurrentCamera
            if cam then
                local screenPt, onScreen = cam:WorldToViewportPoint(troop:GetPivot().Position + Vector3.new(0, 2, 0))
                if onScreen then
                    local vim = game:GetService("VirtualInputManager")
                    pcall(function()
                        vim:SendMouseButtonEvent(screenPt.X, screenPt.Y, 0, true, game, 1)
                        task.wait(0.05)
                        vim:SendMouseButtonEvent(screenPt.X, screenPt.Y, 0, false, game, 1)
                    end)
                    task.wait(0.2)
                end
            end
        end
    end

    if firesignal then
        pcall(firesignal, upgBtn.Activated)
        pcall(firesignal, upgBtn.MouseButton1Click)
        pcall(firesignal, upgBtn.MouseButton1Down)
    else
        local absPos = upgBtn.AbsolutePosition
        local absSize = upgBtn.AbsoluteSize
        local cx = absPos.X + absSize.X * 0.5
        local cy = absPos.Y + absSize.Y * 0.5
        local vim = game:GetService("VirtualInputManager")
        pcall(function()
            vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            task.wait(0.05)
            vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
        end)
    end
    return true
end

-- =========================================================================
-- KẾT NỐI DATAREMOTE (Y HỆT V3) + NÚT UPGRADE UI
-- =========================================================================
local container = ReplicatedStorage:FindFirstChild("NetworkingContainer")
local DataRemote = (container and container:FindFirstChild("DataRemote"))
    or ReplicatedStorage:FindFirstChild("DataRemote", true)

local function sendPacket(args)
    if not DataRemote then return end
    isInternalFire = true
    DataRemote:FireServer({args})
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

-- Lắng nghe cập nhật tiền từ Server giống hệt v3 (dự phòng khi UI tiền chưa hiện)
if DataRemote then
    DataRemote.OnClientEvent:Connect(function(arg1)
        if type(arg1) ~= "table" then return end
        local function scanForCash(tbl, depth)
            if depth > 4 or type(tbl) ~= "table" then return end
            for k, v in pairs(tbl) do
                if type(k) == "string" then
                    local kl = k:lower()
                    if (kl == "cash" or kl == "money" or kl == "coins" or kl == "gold") and type(v) == "number" then
                        serverTrackedMoney = v
                    end
                elseif type(v) == "table" then
                    scanForCash(v, depth + 1)
                end
            end
        end
        scanForCash(arg1, 1)
    end)
end

local function recordPacketAsync(pkt, moneyBefore)
    local cmd = pkt[1]
    local p2 = pkt[2]
    if type(cmd) ~= "string" then return end

    -- Chỉ ghi lệnh đặt quân (cmd == P .. "e") và chọn độ khó (cmd == P .. "}")
    if cmd ~= P .. "e" and cmd ~= P .. "}" then return end

    task.wait(0.35)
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

    local stepLabel = (cmd == P .. "e" and typeof(pkt[3]) == "Vector3")
        and string.format("Đặt %s (%.0f, %.0f)", tostring(p2), pkt[3].X, pkt[3].Z)
        or ("Chọn độ khó: " .. tostring(p2))

    table.insert(macroSteps, {
        type = "packet",
        label = stepLabel,
        cost = requiredMoney,
        args = pkt,
    })
    updateMacroStat()
    addLog(string.format("[Ghi #%d] %s | Cần: $%d", #macroSteps, stepLabel, requiredMoney), Color3.fromRGB(250, 195, 85))
end

local hookInstalled = false
if DataRemote then
    local lastHookTime = 0
    local function onDataRemoteFired(firstArg)
        if not STATE.Recording or isInternalFire then return end
        if type(firstArg) ~= "table" then return end

        local now = os.clock()
        if (now - lastHookTime) < 0.03 then return end
        lastHookTime = now

        local packets = {}
        if type(firstArg[1]) == "table" then
            for _, p in ipairs(firstArg) do
                table.insert(packets, clonePacket(p))
            end
        elseif type(firstArg[1]) == "string" then
            table.insert(packets, clonePacket(firstArg))
        end

        if #packets > 0 then
            local moneyBefore = lastKnownMoney or 0
            for _, pkt in ipairs(packets) do
                task.spawn(recordPacketAsync, pkt, moneyBefore)
            end
        end
    end

    if hookmetamethod and getnamecallmethod then
        local ok = pcall(function()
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
        if ok then hookInstalled = true end
    end

    if hookfunction and DataRemote.FireServer then
        local ok = pcall(function()
            local oldFire
            oldFire = hookfunction(DataRemote.FireServer, function(self, ...)
                if self == DataRemote then
                    local arg1 = ...
                    onDataRemoteFired(arg1)
                end
                return oldFire(self, ...)
            end)
        end)
        if ok then hookInstalled = true end
    end
end

-- Bắt sự kiện bấm nút UpgradeButton trực tiếp từ PlayerGui.Match.InspectMenu.Upgrade.UpgradeButton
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
            task.wait(0.35)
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
        task.wait(1)
    end
end)

-- =========================================================================
-- LUỒNG PHÁT MACRO V3 ENGINE: KIỂM TRA TIỀN + XÁC NHẬN ĐẶT THÀNH CÔNG (RETRY)
-- =========================================================================
local function waitForEnoughMoney(need, idx, label)
    if need <= 0 then return true end
    setStatus(string.format("Bước %d/%d: Chờ đủ $%d...", idx, #macroSteps, need), Color3.fromRGB(245, 195, 80))
    NextStepStat.Text = string.format("Kế tiếp: %s (Cần $%d)", label, need)

    while not STATE.StopRequested do
        local curMoney = getCurrentMoney()
        if curMoney and curMoney >= need then
            -- Đợi thêm 0.15s cho server đồng bộ số dư rồi kiểm tra lại lần nữa
            task.wait(0.15)
            local recheck = getCurrentMoney()
            if recheck and recheck >= need then
                return true
            end
        end
        task.wait(0.2)
    end
    return false
end

local function playMacro()
    if STATE.Playing then
        STATE.StopRequested = true
        addLog("Đang dừng phát Macro...", Color3.fromRGB(245, 195, 80))
        return
    end
    if #macroSteps == 0 then
        addLog("Kịch bản trống! Hãy bấm '● Ghi Macro' trước.", Color3.fromRGB(245, 105, 110))
        return
    end

    STATE.Playing = true
    STATE.StopRequested = false
    PlayBtn.Text = "■ Dừng Phát"
    PlayBtn.BackgroundColor3 = Color3.fromRGB(215, 125, 40)

    addLog(string.format("Bắt đầu chạy Macro (%d bước)...", #macroSteps), Color3.fromRGB(115, 220, 145))

    for idx, step in ipairs(macroSteps) do
        if STATE.StopRequested then break end

        local need = step.cost or 0
        if not waitForEnoughMoney(need, idx, step.label) then
            break
        end

        if STATE.StopRequested then break end

        setStatus(string.format("Thực hiện %d/%d: %s", idx, #macroSteps, step.label), Color3.fromRGB(95, 175, 255))

        if step.type == "ui_upgrade" then
            triggerUpgradeViaUI(step.unitName, step.unitPos)
        elseif step.args then
            local isPlaceCmd = (step.args[1] == P .. "e")
            if isPlaceCmd then
                -- Gửi lệnh đặt quân và tự thử lại nếu tiền vừa trừ chưa kịp đồng bộ
                local placed = false
                for attempt = 1, 5 do
                    if STATE.StopRequested then break end
                    waitForEnoughMoney(need, idx, step.label)
                    local beforeCount = countTroopsOnField()
                    local beforeMoney = getCurrentMoney() or 0
                    sendPacket(step.args)
                    task.wait(0.45)
                    local afterCount = countTroopsOnField()
                    local afterMoney = getCurrentMoney() or beforeMoney
                    if afterCount > beforeCount or (beforeMoney - afterMoney) >= (need * 0.5) then
                        placed = true
                        break
                    end
                end
                if not placed and not STATE.StopRequested then
                    addLog(string.format("Cảnh báo: Bước %d (%s) chưa xác nhận được unit!", idx, step.label), Color3.fromRGB(245, 180, 80))
                end
            else
                sendPacket(step.args)
            end
        end

        addLog(string.format("[Phát %d/%d] %s", idx, #macroSteps, step.label), Color3.fromRGB(130, 195, 255))
        task.wait(0.5)
    end

    STATE.Playing = false
    STATE.StopRequested = false
    PlayBtn.Text = "▶ Phát Macro"
    PlayBtn.BackgroundColor3 = Color3.fromRGB(40, 125, 235)
    NextStepStat.Text = "Đã hoàn tất kịch bản."
    setStatus("Hoàn tất Macro!", Color3.fromRGB(90, 210, 130))
    addLog("Đã chạy xong toàn bộ kịch bản Macro.", Color3.fromRGB(115, 220, 145))
end

-- =========================================================================
-- SỰ KIỆN NÚT BẤM & VÒNG LẶP CẬP NHẬT TIỀN
-- =========================================================================
RecordBtn.MouseButton1Click:Connect(function()
    if STATE.Playing then
        addLog("Hãy dừng Phát Macro trước khi Ghi.", Color3.fromRGB(245, 105, 110))
        return
    end
    STATE.Recording = not STATE.Recording
    if STATE.Recording then
        RecordBtn.Text = "■ Dừng Ghi"
        RecordBtn.BackgroundColor3 = Color3.fromRGB(235, 145, 45)
        setStatus("ĐANG GHI MACRO - Đặt & Nâng cấp!", Color3.fromRGB(245, 95, 100))
        addLog("Bắt đầu ghi: Đặt quân & bấm UpgradeButton sẽ tự lưu chi phí.", Color3.fromRGB(250, 195, 85))
    else
        RecordBtn.Text = "● Ghi Macro"
        RecordBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 62)
        setStatus("Đã dừng ghi | Lưu " .. #macroSteps .. " bước", Color3.fromRGB(90, 210, 130))
        addLog("Đã dừng ghi Macro.", Color3.fromRGB(115, 220, 145))
    end
end)

PlayBtn.MouseButton1Click:Connect(function()
    if STATE.Recording then
        STATE.Recording = false
        RecordBtn.Text = "● Ghi Macro"
        RecordBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 62)
    end
    task.spawn(playMacro)
end)

SaveFileBtn.MouseButton1Click:Connect(saveMacroToDisk)

ClearMacroBtn.MouseButton1Click:Connect(function()
    macroSteps = {}
    updateMacroStat()
    NextStepStat.Text = "Kịch bản đã trống."
    addLog("Đã xóa sạch các bước Macro hiện tại.", Color3.fromRGB(245, 195, 80))
end)

ClearLogBtn.MouseButton1Click:Connect(function()
    for _, child in ipairs(LogFrame:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
end)

AutoStartToggle.MouseButton1Click:Connect(function()
    STATE.AutoStart = not STATE.AutoStart
    setAutoStartUI(STATE.AutoStart)
end)

AutoSkipToggle.MouseButton1Click:Connect(function()
    STATE.AutoSkip = not STATE.AutoSkip
    setAutoSkipUI(STATE.AutoSkip)
    if STATE.AutoSkip and DataRemote then
        sendPacket({P .. "l"})
    end
end)

task.spawn(function()
    while ScreenGui.Parent do
        local m = getCurrentMoney()
        if m then
            lastKnownMoney = m
            MoneyStat.Text = string.format("Tiền trong trận: $%d", m)
        else
            MoneyStat.Text = "Tiền trong trận: (Không tìm thấy)"
        end
        task.wait(0.25)
    end
end)

task.spawn(function()
    while ScreenGui.Parent do
        if STATE.AutoStart then
            local lobby = PlayerGui:FindFirstChild("Lobby")
            local qf = lobby and lobby:FindFirstChild("QueueFrame")
            local rb = qf and qf:FindFirstChild("ReadyButton")
            if qf and qf.Visible and rb and rb.Visible and firesignal then
                pcall(firesignal, rb.Activated)
                pcall(firesignal, rb.MouseButton1Click)
                task.wait(2.5)
            end
        end
        if STATE.AutoSkip and DataRemote and PlayerGui:FindFirstChild("Match") then
            sendPacket({P .. "l"})
        end
        task.wait(1.5)
    end
end)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    MinBtn.Text = minimized and "+" or "-"
    TweenService:Create(MainFrame, TweenInfo.new(0.2), {
        Size = minimized and UDim2.new(0, 294, 0, 36) or UDim2.new(0, 294, 0, FULL_HEIGHT)
    }):Play()
end)

CloseBtn.MouseButton1Click:Connect(function()
    STATE.StopRequested = true
    ScreenGui:Destroy()
end)

loadMacroFromDisk()
updateMacroStat()
addLog("TD Macro Hub v4.1 sẵn sàng! (v3 Money Check + Retry)", Color3.fromRGB(115, 220, 145))
