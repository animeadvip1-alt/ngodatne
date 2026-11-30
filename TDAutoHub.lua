local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local P = string.char(0xE2, 0x81, 0x82) -- Tiền tố MultiboxFramework (\xE2\x81\x82)

-- Cấu hình chuẩn theo log thực tế từ ActionCobaltSpy
local CONFIG = {
    Difficulty = "Easy",
    StartDelay = 1.5,
    PlaceDelay = 0.6,
    SkipDelay = 0.6,
    DefaultUnit = "FrozenSpeakerman",
    CmdDiff = P .. "}",
    CmdPlace = P .. "e",
    CmdSkip = P .. "l",
    Placements = {
        {unit = "FrozenSpeakerman", pos = Vector3.new(-5020.1, 4.8, 839.8), rot = 1},
        {unit = "FrozenSpeakerman", pos = Vector3.new(-5016.7, 4.8, 837.6), rot = 1},
        {unit = "FrozenSpeakerman", pos = Vector3.new(-5011.4, 4.8, 833.5), rot = 1},
        {unit = "FrozenSpeakerman", pos = Vector3.new(-5012.7, 4.8, 832.4), rot = 1},
    }
}

-- Xóa UI cũ nếu chạy lại
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
if not pcall(function() local _ = guiParent.Name end) then
    guiParent = PlayerGui
end
local oldGui = guiParent:FindFirstChild("TDAutoHub_V3Style")
if oldGui then oldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TDAutoHub_V3Style"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local function addCorner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = obj
    return c
end

local function addStroke(obj, color, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(48, 52, 62)
    s.Transparency = transparency or 0.4
    s.Thickness = 1
    s.Parent = obj
    return s
end

local FULL_HEIGHT = 475

-- Khung chính (tối ưu cảm ứng mobile)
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

-- Thanh tiêu đề kéo thả
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(24, 27, 35)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -76, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "TD Auto Hub"
Title.TextColor3 = Color3.fromRGB(235, 238, 245)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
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

local function createToggleCard(yPos, labelText)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 36)
    card.Position = UDim2.new(0, 0, 0, yPos)
    card.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
    card.Parent = Body
    addCorner(card, 8)
    addStroke(card)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -66, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(230, 234, 242)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    local bg = Instance.new("TextButton")
    bg.Size = UDim2.new(0, 42, 0, 22)
    bg.Position = UDim2.new(1, -52, 0.5, -11)
    bg.BackgroundColor3 = Color3.fromRGB(52, 56, 68)
    bg.Text = ""
    bg.AutoButtonColor = false
    bg.Parent = card
    addCorner(bg, 99)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(240, 242, 248)
    knob.Parent = bg
    addCorner(knob, 99)

    local function setVisual(state)
        TweenService:Create(bg, TweenInfo.new(0.18), {
            BackgroundColor3 = state and Color3.fromRGB(46, 125, 235) or Color3.fromRGB(52, 56, 68)
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.18), {
            Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
        }):Play()
    end

    return bg, setVisual
end

-- 1. Thanh trạng thái
local StatusBar = Instance.new("Frame")
StatusBar.Size = UDim2.new(1, 0, 0, 32)
StatusBar.Position = UDim2.new(0, 0, 0, 0)
StatusBar.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
StatusBar.Parent = Body
addCorner(StatusBar, 8)
addStroke(StatusBar)

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 10, 0, 10)
StatusDot.Position = UDim2.new(0, 12, 0.5, -5)
StatusDot.BackgroundColor3 = Color3.fromRGB(245, 185, 65)
StatusDot.Parent = StatusBar
addCorner(StatusDot, 99)

local StatusText = Instance.new("TextLabel")
StatusText.Size = UDim2.new(1, -34, 1, 0)
StatusText.Position = UDim2.new(0, 28, 0, 0)
StatusText.BackgroundTransparency = 1
StatusText.Text = "Đang khởi tạo..."
StatusText.TextColor3 = Color3.fromRGB(225, 230, 240)
StatusText.Font = Enum.Font.GothamMedium
StatusText.TextSize = 12
StatusText.TextXAlignment = Enum.TextXAlignment.Left
StatusText.TextTruncate = Enum.TextTruncate.AtEnd
StatusText.Parent = StatusBar

-- 2. Ba công tắc gạt (Lobby Start, Đặt Quân, Auto Skip)
local AutoStartBtn, setAutoStartVisual = createToggleCard(38, "Tự bấm Start (Sảnh Lobby)")
local AutoPlaceBtn, setAutoPlaceVisual = createToggleCard(80, "Tự chọn Easy + Đặt quân")
local AutoSkipBtn, setAutoSkipVisual = createToggleCard(122, "Auto Skip Wave")

-- 3. Hàng nút quản lý tọa độ cảm ứng
local SavePosBtn = Instance.new("TextButton")
SavePosBtn.Size = UDim2.new(0.44, -2, 0, 30)
SavePosBtn.Position = UDim2.new(0, 0, 0, 164)
SavePosBtn.BackgroundColor3 = Color3.fromRGB(38, 145, 95)
SavePosBtn.Text = "+ Lưu TĐ đứng"
SavePosBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SavePosBtn.Font = Enum.Font.GothamBold
SavePosBtn.TextSize = 11
SavePosBtn.Parent = Body
addCorner(SavePosBtn, 7)

local ClearPosBtn = Instance.new("TextButton")
ClearPosBtn.Size = UDim2.new(0.28, -2, 0, 30)
ClearPosBtn.Position = UDim2.new(0.44, 2, 0, 164)
ClearPosBtn.BackgroundColor3 = Color3.fromRGB(155, 55, 60)
ClearPosBtn.Text = "Xóa TĐ"
ClearPosBtn.TextColor3 = Color3.fromRGB(255, 235, 235)
ClearPosBtn.Font = Enum.Font.GothamBold
ClearPosBtn.TextSize = 11
ClearPosBtn.Parent = Body
addCorner(ClearPosBtn, 7)

local CopyPosBtn = Instance.new("TextButton")
CopyPosBtn.Size = UDim2.new(0.28, 0, 0, 30)
CopyPosBtn.Position = UDim2.new(0.72, 2, 0, 164)
CopyPosBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
CopyPosBtn.Text = "Copy TĐ"
CopyPosBtn.TextColor3 = Color3.fromRGB(220, 226, 238)
CopyPosBtn.Font = Enum.Font.GothamBold
CopyPosBtn.TextSize = 11
CopyPosBtn.Parent = Body
addCorner(CopyPosBtn, 7)

-- 4. Hàng nút thao tác nhanh
local RunOnceBtn = Instance.new("TextButton")
RunOnceBtn.Size = UDim2.new(0.64, -2, 0, 30)
RunOnceBtn.Position = UDim2.new(0, 0, 0, 200)
RunOnceBtn.BackgroundColor3 = Color3.fromRGB(46, 125, 235)
RunOnceBtn.Text = "Chạy đặt quân ngay"
RunOnceBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RunOnceBtn.Font = Enum.Font.GothamBold
RunOnceBtn.TextSize = 12
RunOnceBtn.Parent = Body
addCorner(RunOnceBtn, 7)

local ClearLogBtn = Instance.new("TextButton")
ClearLogBtn.Size = UDim2.new(0.36, -2, 0, 30)
ClearLogBtn.Position = UDim2.new(0.64, 2, 0, 200)
ClearLogBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
ClearLogBtn.Text = "Xóa Log"
ClearLogBtn.TextColor3 = Color3.fromRGB(200, 206, 218)
ClearLogBtn.Font = Enum.Font.GothamMedium
ClearLogBtn.TextSize = 12
ClearLogBtn.Parent = Body
addCorner(ClearLogBtn, 7)

-- 5. Bảng thông tin trực tiếp
local InfoBox = Instance.new("Frame")
InfoBox.Size = UDim2.new(1, 0, 0, 62)
InfoBox.Position = UDim2.new(0, 0, 0, 236)
InfoBox.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
InfoBox.Parent = Body
addCorner(InfoBox, 8)
addStroke(InfoBox)

local RemoteStat = Instance.new("TextLabel")
RemoteStat.Size = UDim2.new(1, -20, 0, 18)
RemoteStat.Position = UDim2.new(0, 10, 0, 4)
RemoteStat.BackgroundTransparency = 1
RemoteStat.Text = "Remote: Đang dò..."
RemoteStat.TextColor3 = Color3.fromRGB(175, 185, 205)
RemoteStat.Font = Enum.Font.Gotham
RemoteStat.TextSize = 11
RemoteStat.TextXAlignment = Enum.TextXAlignment.Left
RemoteStat.Parent = InfoBox

local CoordStat = Instance.new("TextLabel")
CoordStat.Size = UDim2.new(1, -20, 0, 18)
CoordStat.Position = UDim2.new(0, 10, 0, 22)
CoordStat.BackgroundTransparency = 1
CoordStat.Text = string.format("Đội hình: %d %s", #CONFIG.Placements, CONFIG.DefaultUnit)
CoordStat.TextColor3 = Color3.fromRGB(215, 220, 232)
CoordStat.Font = Enum.Font.Gotham
CoordStat.TextSize = 11
CoordStat.TextXAlignment = Enum.TextXAlignment.Left
CoordStat.Parent = InfoBox

local ServerStat = Instance.new("TextLabel")
ServerStat.Size = UDim2.new(1, -20, 0, 18)
ServerStat.Position = UDim2.new(0, 10, 0, 40)
ServerStat.BackgroundTransparency = 1
ServerStat.Text = "Server phản hồi: Chưa có dữ liệu"
ServerStat.TextColor3 = Color3.fromRGB(130, 210, 165)
ServerStat.Font = Enum.Font.Gotham
ServerStat.TextSize = 11
ServerStat.TextXAlignment = Enum.TextXAlignment.Left
ServerStat.TextTruncate = Enum.TextTruncate.AtEnd
ServerStat.Parent = InfoBox

-- 6. Khung nhật ký hoạt động
local LogFrame = Instance.new("ScrollingFrame")
LogFrame.Size = UDim2.new(1, 0, 1, -304)
LogFrame.Position = UDim2.new(0, 0, 0, 304)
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

-- Hàm hỗ trợ UI & Log
local logOrder = 0
local function setStatus(text, color)
    StatusText.Text = text
    StatusDot.BackgroundColor3 = color or Color3.fromRGB(90, 210, 130)
end

local function updateCoordStat()
    CoordStat.Text = string.format("Đội hình: %d %s", #CONFIG.Placements, CONFIG.DefaultUnit)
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

local function round1(n)
    return math.floor(n * 10 + 0.5) / 10
end

local function clickGuiButton(btn)
    if not btn or not btn:IsA("GuiButton") then return false end
    if firesignal then
        pcall(firesignal, btn.Activated)
        pcall(firesignal, btn.MouseButton1Click)
        return true
    end
    return false
end

local isRunning = false
local autoStartEnabled = false
local autoPlaceEnabled = false
local autoSkipEnabled = false
local isInternalFire = false

-- Tìm DataRemote
local container = ReplicatedStorage:FindFirstChild("NetworkingContainer")
local DataRemote = (container and container:FindFirstChild("DataRemote"))
    or ReplicatedStorage:FindFirstChild("DataRemote", true)

-- Gửi gói tin đúng chuẩn bảng lồng bảng {{...}} của MultiboxFramework
local function sendBatch(packets)
    if not DataRemote then return end
    isInternalFire = true
    DataRemote:FireServer(packets)
    isInternalFire = false
end

local function sendOne(cmd, ...)
    local pkt = {cmd}
    for _, v in ipairs({...}) do
        table.insert(pkt, v)
    end
    sendBatch({pkt})
end

-- Auto-Sniff tự học mã nếu game cập nhật
local sniffEnabled = false
if DataRemote and hookmetamethod and getnamecallmethod then
    local ok = pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if not isInternalFire and self == DataRemote and method == "FireServer" then
                local rawArgs = {...}
                local batch = rawArgs[1]
                if type(batch) == "table" and type(batch[1]) == "table" then
                    task.spawn(function()
                        for _, pkt in ipairs(batch) do
                            local cmd = pkt[1]
                            local p2 = pkt[2]
                            local isHeartbeat = (#pkt == 2 and type(p2) == "string" and #p2 == 16)
                            if type(cmd) == "string" and not isHeartbeat then
                                if type(p2) == "string" and (p2 == "Easy" or p2 == "Medium" or p2 == "Hard" or p2 == "Nightmare" or p2 == "Endless") then
                                    if CONFIG.CmdDiff ~= cmd then
                                        CONFIG.CmdDiff = cmd
                                        addLog("[Sniff] Cập nhật mã độ khó (" .. p2 .. ")", Color3.fromRGB(130, 195, 255))
                                    end
                                elseif typeof(pkt[3]) == "Vector3" then
                                    if CONFIG.CmdPlace ~= cmd then
                                        CONFIG.CmdPlace = cmd
                                        addLog("[Sniff] Cập nhật mã đặt quân!", Color3.fromRGB(130, 195, 255))
                                    end
                                    if type(p2) == "string" and CONFIG.DefaultUnit ~= p2 then
                                        CONFIG.DefaultUnit = p2
                                        updateCoordStat()
                                    end
                                elseif #pkt == 1 and cmd ~= P .. "\xFA" then
                                    if CONFIG.CmdSkip ~= cmd then
                                        CONFIG.CmdSkip = cmd
                                        addLog("[Sniff] Cập nhật mã Skip Wave!", Color3.fromRGB(130, 195, 255))
                                    end
                                end
                            end
                        end
                    end)
                end
            end
            return oldNamecall(self, ...)
        end)
    end)
    sniffEnabled = ok
end

if DataRemote then
    RemoteStat.Text = "Remote: Đã kết nối {{...}}" .. (sniffEnabled and " + Sniff" or "")
    RemoteStat.TextColor3 = Color3.fromRGB(115, 220, 145)
    setStatus("Sẵn sàng hoạt động", Color3.fromRGB(90, 210, 130))
    addLog("Đã kết nối DataRemote (chuẩn gói tin 2 lớp {{...}}).", Color3.fromRGB(115, 220, 145))

    -- Lắng nghe phản hồi từ server (xử lý cả gói đơn lẫn danh sách lồng bảng)
    DataRemote.OnClientEvent:Connect(function(arg1, arg2)
        local packets = {}
        if type(arg1) == "table" then
            if type(arg1[1]) == "table" then
                packets = arg1
            else
                packets = {arg1}
            end
        else
            packets = {{arg1, arg2}}
        end

        for _, pkt in ipairs(packets) do
            local cmd, payload = pkt[1], pkt[2]
            if cmd == P .. "/" or (type(payload) == "string" and string.find(string.lower(payload), "wave")) then
                local msg = tostring(payload)
                ServerStat.Text = "Server: " .. msg
                addLog("Server: " .. msg, Color3.fromRGB(130, 195, 255))

                if autoSkipEnabled and string.find(string.lower(msg), "wave") then
                    task.delay(CONFIG.SkipDelay, function()
                        if autoSkipEnabled and DataRemote then
                            sendOne(CONFIG.CmdSkip)
                            addLog("Auto Skip: Đã gửi {{" .. "\\xE2\\x81\\x82l}}", Color3.fromRGB(245, 195, 80))
                        end
                    end)
                end
            elseif cmd == P .. "k" or type(payload) == "number" then
                ServerStat.Text = "Server: Đã đặt " .. tostring(payload) .. " đơn vị"
                addLog("Xác nhận trên sân: " .. tostring(payload) .. " đơn vị", Color3.fromRGB(115, 220, 145))
            end
        end
    end)
else
    RemoteStat.Text = "Remote: Không tìm thấy DataRemote"
    RemoteStat.TextColor3 = Color3.fromRGB(245, 105, 110)
    setStatus("Lỗi: Thiếu DataRemote", Color3.fromRGB(245, 105, 110))
    addLog("Không tìm thấy DataRemote trong ReplicatedStorage.", Color3.fromRGB(245, 105, 110))
end

-- Vòng lặp tự bấm Start khi đứng vào ô chờ ở Lobby
task.spawn(function()
    while task.wait(0.8) do
        if autoStartEnabled then
            local lobby = PlayerGui:FindFirstChild("Lobby")
            local queueFrame = lobby and lobby:FindFirstChild("QueueFrame")
            local readyBtn = queueFrame and queueFrame:FindFirstChild("ReadyButton")
            if queueFrame and queueFrame.Visible and readyBtn and readyBtn.Visible then
                if clickGuiButton(readyBtn) then
                    setStatus("Đã bấm Start phòng chờ!", Color3.fromRGB(95, 175, 255))
                    addLog("Lobby: Tự bấm nút ReadyButton (Start).", Color3.fromRGB(130, 195, 255))
                    task.wait(2.5)
                end
            end
        end
    end
end)

-- Vòng lặp duy trì Auto Skip theo nhịp giống game gốc (nếu server không gửi thông báo wave)
task.spawn(function()
    while task.wait(2.5) do
        if autoSkipEnabled and DataRemote and PlayerGui:FindFirstChild("Match") then
            sendOne(CONFIG.CmdSkip)
        end
    end
end)

-- Hàm chọn độ khó & đặt toàn bộ đội hình
local function runSequence()
    if isRunning then
        addLog("Đang chạy tiến trình, vui lòng chờ...", Color3.fromRGB(245, 195, 80))
        return
    end
    if not DataRemote then
        addLog("Thiếu DataRemote.", Color3.fromRGB(245, 105, 110))
        return
    end
    if #CONFIG.Placements == 0 then
        addLog("Danh sách tọa độ trống! Bấm '+ Lưu TĐ đứng' trước.", Color3.fromRGB(245, 105, 110))
        return
    end

    isRunning = true
    setStatus("Chọn độ khó " .. CONFIG.Difficulty .. "...", Color3.fromRGB(95, 175, 255))
    sendOne(CONFIG.CmdDiff, CONFIG.Difficulty)
    addLog("Gửi chọn độ khó: " .. CONFIG.Difficulty)

    task.wait(CONFIG.StartDelay)

    for i, d in ipairs(CONFIG.Placements) do
        setStatus(string.format("Đặt %s (%d/%d)...", d.unit, i, #CONFIG.Placements), Color3.fromRGB(245, 195, 80))
        sendOne(CONFIG.CmdPlace, d.unit, d.pos, d.rot)
        addLog(string.format("Đặt #%d %s tại (%.1f, %.1f, %.1f)", i, d.unit, d.pos.X, d.pos.Y, d.pos.Z))
        task.wait(CONFIG.PlaceDelay)
    end

    isRunning = false
    setStatus("Hoàn tất lượt đặt quân", Color3.fromRGB(90, 210, 130))
    addLog("Đã gửi xong toàn bộ lệnh đặt đơn vị.", Color3.fromRGB(115, 220, 145))
end

-- Sự kiện 3 công tắc gạt
AutoStartBtn.MouseButton1Click:Connect(function()
    autoStartEnabled = not autoStartEnabled
    setAutoStartVisual(autoStartEnabled)
    addLog(autoStartEnabled and "Đã BẬT tự bấm Start ở sảnh." or "Đã TẮT tự bấm Start ở sảnh.",
        autoStartEnabled and Color3.fromRGB(115, 220, 145) or Color3.fromRGB(245, 195, 80))
end)

AutoPlaceBtn.MouseButton1Click:Connect(function()
    autoPlaceEnabled = not autoPlaceEnabled
    setAutoPlaceVisual(autoPlaceEnabled)
    if autoPlaceEnabled then
        addLog("Đã BẬT tự động đặt quân.", Color3.fromRGB(115, 220, 145))
        task.spawn(runSequence)
    else
        setStatus("Đã tạm dừng đặt quân", Color3.fromRGB(170, 175, 190))
        addLog("Đã TẮT tự động đặt quân.", Color3.fromRGB(245, 195, 80))
    end
end)

AutoSkipBtn.MouseButton1Click:Connect(function()
    autoSkipEnabled = not autoSkipEnabled
    setAutoSkipVisual(autoSkipEnabled)
    if autoSkipEnabled then
        addLog("Đã BẬT Auto Skip Wave.", Color3.fromRGB(115, 220, 145))
        if DataRemote then
            sendOne(CONFIG.CmdSkip)
            addLog("Gửi lệnh skip wave ngay lập tức.", Color3.fromRGB(245, 195, 80))
        end
    else
        addLog("Đã TẮT Auto Skip Wave.", Color3.fromRGB(245, 195, 80))
    end
end)

-- Sự kiện 3 nút quản lý tọa độ
SavePosBtn.MouseButton1Click:Connect(function()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        addLog("Không tìm thấy vị trí nhân vật.", Color3.fromRGB(245, 105, 110))
        return
    end

    local filter = {char}
    local troopsFolder = workspace:FindFirstChild("Troops")
    if troopsFolder then table.insert(filter, troopsFolder) end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = filter

    local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -15, 0), rayParams)
    local groundY = hit and hit.Position.Y or (hrp.Position.Y - 2.7)

    local pos = Vector3.new(round1(hrp.Position.X), round1(groundY), round1(hrp.Position.Z))
    table.insert(CONFIG.Placements, {unit = CONFIG.DefaultUnit, pos = pos, rot = 1})
    updateCoordStat()
    addLog(string.format("Đã lưu #%d: (%.1f, %.1f, %.1f)", #CONFIG.Placements, pos.X, pos.Y, pos.Z), Color3.fromRGB(115, 220, 145))
end)

ClearPosBtn.MouseButton1Click:Connect(function()
    CONFIG.Placements = {}
    updateCoordStat()
    addLog("Đã xóa toàn bộ danh sách tọa độ.", Color3.fromRGB(245, 195, 80))
end)

CopyPosBtn.MouseButton1Click:Connect(function()
    if #CONFIG.Placements == 0 then
        addLog("Danh sách tọa độ trống, không có gì để copy.", Color3.fromRGB(245, 105, 110))
        return
    end

    local lines = {"    Placements = {"}
    for _, d in ipairs(CONFIG.Placements) do
        table.insert(lines, string.format('        {unit = "%s", pos = Vector3.new(%.1f, %.1f, %.1f), rot = %d},',
            d.unit, d.pos.X, d.pos.Y, d.pos.Z, d.rot))
    end
    table.insert(lines, "    }")
    local out = table.concat(lines, "\n")

    local clipFn = setclipboard or toclipboard
    if clipFn then
        clipFn(out)
        addLog(string.format("Đã copy %d tọa độ vào bộ nhớ tạm!", #CONFIG.Placements), Color3.fromRGB(130, 195, 255))
    else
        addLog("Executor không hỗ trợ copy tự động.", Color3.fromRGB(245, 105, 110))
    end
end)

-- Nút chạy ngay & xóa log
RunOnceBtn.MouseButton1Click:Connect(function()
    task.spawn(runSequence)
end)

ClearLogBtn.MouseButton1Click:Connect(function()
    for _, child in ipairs(LogFrame:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
end)

-- Thu gọn / Đóng UI
local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    MinBtn.Text = minimized and "+" or "-"
    TweenService:Create(MainFrame, TweenInfo.new(0.2), {
        Size = minimized and UDim2.new(0, 294, 0, 36) or UDim2.new(0, 294, 0, FULL_HEIGHT)
    }):Play()
end)

CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then
        MainFrame.Visible = not MainFrame.Visible
    end
end)
