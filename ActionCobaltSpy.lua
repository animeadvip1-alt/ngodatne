local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Cấu hình mặc định
local STATE = {
    Paused = false,
    LogUI = true,
    LogWorld = true,
    LogOut = true,
    LogIn = false, -- Tắt mặc định để tránh spam, bật bằng nút trên UI khi cần
    FilterSpam = true,
    MaxLogs = 120,
}

-- Bảng lưu lịch sử để copy
local logEntries = {}
local remoteCallTimes = {}

-- Xóa UI cũ nếu chạy lại
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
if not pcall(function() local _ = guiParent.Name end) then
    guiParent = PlayerGui
end
local oldGui = guiParent:FindFirstChild("ActionCobaltSpy")
if oldGui then oldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ActionCobaltSpy"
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
    s.Color = color or Color3.fromRGB(50, 55, 68)
    s.Transparency = trans or 0.35
    s.Thickness = 1
    s.Parent = obj
    return s
end

-- Khung chính (310x430 tối ưu màn hình dọc/ngang điện thoại)
local FULL_H = 430
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 310, 0, FULL_H)
MainFrame.Position = UDim2.new(0.5, -155, 0.5, -math.floor(FULL_H / 2))
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
addCorner(MainFrame, 10)
addStroke(MainFrame, Color3.fromRGB(60, 66, 82), 0.25)

-- Header kéo thả
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 34)
Header.BackgroundColor3 = Color3.fromRGB(23, 26, 34)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -74, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Action + Remote Spy"
Title.TextColor3 = Color3.fromRGB(235, 240, 248)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 24)
MinBtn.Position = UDim2.new(1, -56, 0, 5)
MinBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 52)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(215, 220, 230)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 14
MinBtn.Parent = Header
addCorner(MinBtn, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 24, 0, 24)
CloseBtn.Position = UDim2.new(1, -28, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(52, 30, 35)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(245, 110, 115)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 14
CloseBtn.Parent = Header
addCorner(CloseBtn, 6)

-- Kéo thả cảm ứng & chuột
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
Body.Size = UDim2.new(1, -16, 1, -40)
Body.Position = UDim2.new(0, 8, 0, 38)
Body.BackgroundTransparency = 1
Body.Parent = MainFrame

-- Hàng 1: Các nút bật/tắt bộ lọc cảm ứng
local FilterBar = Instance.new("Frame")
FilterBar.Size = UDim2.new(1, 0, 0, 28)
FilterBar.BackgroundTransparency = 1
FilterBar.Parent = Body

local function makeFilterBtn(text, xScale, wScale, initialState, onToggle)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(wScale, -3, 1, 0)
    btn.Position = UDim2.new(xScale, 1, 0, 0)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Text = text
    btn.Parent = FilterBar
    addCorner(btn, 6)

    local active = initialState
    local function refresh()
        btn.BackgroundColor3 = active and Color3.fromRGB(40, 115, 220) or Color3.fromRGB(30, 34, 44)
        btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 158, 175)
    end
    refresh()

    btn.MouseButton1Click:Connect(function()
        active = not active
        refresh()
        onToggle(active)
    end)
    return btn
end

makeFilterBtn("UI Click", 0.00, 0.25, STATE.LogUI, function(v) STATE.LogUI = v end)
makeFilterBtn("Gửi (Out)", 0.25, 0.25, STATE.LogOut, function(v) STATE.LogOut = v end)
makeFilterBtn("Nhận (In)", 0.50, 0.25, STATE.LogIn, function(v) STATE.LogIn = v end)
makeFilterBtn("Lọc Ping", 0.75, 0.25, STATE.FilterSpam, function(v) STATE.FilterSpam = v end)

-- Hàng 2: Nút điều khiển (Tạm dừng, Copy tất cả, Xóa)
local ActionBar = Instance.new("Frame")
ActionBar.Size = UDim2.new(1, 0, 0, 28)
ActionBar.Position = UDim2.new(0, 0, 0, 33)
ActionBar.BackgroundTransparency = 1
ActionBar.Parent = Body

local PauseBtn = Instance.new("TextButton")
PauseBtn.Size = UDim2.new(0.32, -2, 1, 0)
PauseBtn.Position = UDim2.new(0, 0, 0, 0)
PauseBtn.BackgroundColor3 = Color3.fromRGB(38, 135, 88)
PauseBtn.Text = "Đang ghi"
PauseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PauseBtn.Font = Enum.Font.GothamBold
PauseBtn.TextSize = 11
PauseBtn.Parent = ActionBar
addCorner(PauseBtn, 6)

local CopyAllBtn = Instance.new("TextButton")
CopyAllBtn.Size = UDim2.new(0.42, -2, 1, 0)
CopyAllBtn.Position = UDim2.new(0.32, 2, 0, 0)
CopyAllBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
CopyAllBtn.Text = "Copy toàn bộ"
CopyAllBtn.TextColor3 = Color3.fromRGB(225, 232, 245)
CopyAllBtn.Font = Enum.Font.GothamBold
CopyAllBtn.TextSize = 11
CopyAllBtn.Parent = ActionBar
addCorner(CopyAllBtn, 6)

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.new(0.26, 0, 1, 0)
ClearBtn.Position = UDim2.new(0.74, 2, 0, 0)
ClearBtn.BackgroundColor3 = Color3.fromRGB(145, 50, 56)
ClearBtn.Text = "Xóa"
ClearBtn.TextColor3 = Color3.fromRGB(255, 235, 235)
ClearBtn.Font = Enum.Font.GothamBold
ClearBtn.TextSize = 11
ClearBtn.Parent = ActionBar
addCorner(ClearBtn, 6)

-- Thanh gợi ý chạm để copy
local HintLabel = Instance.new("TextLabel")
HintLabel.Size = UDim2.new(1, 0, 0, 18)
HintLabel.Position = UDim2.new(0, 0, 0, 65)
HintLabel.BackgroundTransparency = 1
HintLabel.Text = "Chạm vào bất kỳ dòng log nào bên dưới để copy lệnh đó"
HintLabel.TextColor3 = Color3.fromRGB(145, 155, 175)
HintLabel.Font = Enum.Font.Gotham
HintLabel.TextSize = 10
HintLabel.TextXAlignment = Enum.TextXAlignment.Left
HintLabel.Parent = Body

-- Khung cuộn danh sách hoạt động
local LogScroll = Instance.new("ScrollingFrame")
LogScroll.Size = UDim2.new(1, 0, 1, -86)
LogScroll.Position = UDim2.new(0, 0, 0, 86)
LogScroll.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
LogScroll.BorderSizePixel = 0
LogScroll.ScrollBarThickness = 3
LogScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
LogScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogScroll.Parent = Body
addCorner(LogScroll, 8)
addStroke(LogScroll)

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 4)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = LogScroll

local ListPad = Instance.new("UIPadding")
ListPad.PaddingTop = UDim.new(0, 5)
ListPad.PaddingBottom = UDim.new(0, 5)
ListPad.PaddingLeft = UDim.new(0, 6)
ListPad.PaddingRight = UDim.new(0, 6)
ListPad.Parent = LogScroll

-- Hàm chuyển đổi dữ liệu sang chuỗi Lua sạch (xử lý được byte ẩn như \xE2\x81\x82)
local function escapeLuaString(str)
    local out = {'"'}
    for i = 1, #str do
        local b = string.byte(str, i)
        if b == 34 then
            table.insert(out, '\\"')
        elseif b == 92 then
            table.insert(out, '\\\\')
        elseif b == 10 then
            table.insert(out, '\\n')
        elseif b == 13 then
            table.insert(out, '\\r')
        elseif b < 32 or b >= 127 then
            table.insert(out, string.format("\\x%02X", b))
        else
            table.insert(out, string.char(b))
        end
    end
    table.insert(out, '"')
    return table.concat(out)
end

local function serialize(val, depth)
    depth = depth or 0
    local t = typeof(val)
    if t == "string" then
        return escapeLuaString(val)
    elseif t == "number" then
        if val % 1 == 0 then
            return tostring(val)
        end
        return string.format("%.2f", val)
    elseif t == "boolean" then
        return tostring(val)
    elseif t == "nil" then
        return "nil"
    elseif t == "Vector3" then
        return string.format("Vector3.new(%.1f, %.1f, %.1f)", val.X, val.Y, val.Z)
    elseif t == "Vector2" then
        return string.format("Vector2.new(%.1f, %.1f)", val.X, val.Y)
    elseif t == "CFrame" then
        local p = val.Position
        return string.format("CFrame.new(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
    elseif t == "Instance" then
        return val:GetFullName()
    elseif t == "table" then
        if depth >= 2 then
            return "{...}"
        end
        local parts = {}
        local count = 0
        for k, v in pairs(val) do
            count += 1
            if count > 12 then
                table.insert(parts, "...")
                break
            end
            local keyStr = (type(k) == "number") and "" or ("[" .. serialize(k, depth + 1) .. "] = ")
            table.insert(parts, keyStr .. serialize(v, depth + 1))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        return tostring(val)
    end
end

local function getCharPosStr()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "?" end
    local p = hrp.Position
    return string.format("(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
end

local function copyText(str, label)
    local clip = setclipboard or toclipboard
    if clip then
        clip(str)
        HintLabel.Text = "Đã copy: " .. (label or "dữ liệu vào bộ nhớ tạm")
        HintLabel.TextColor3 = Color3.fromRGB(115, 225, 150)
    else
        HintLabel.Text = "Executor không hỗ trợ copy tự động"
        HintLabel.TextColor3 = Color3.fromRGB(245, 110, 115)
    end
end

-- Thêm thẻ log vào giao diện
local entryOrder = 0
local function pushLog(tag, summary, fullCopyText, tagColor)
    if STATE.Paused then return end
    entryOrder += 1

    local timeStr = os.date("%H:%M:%S")
    local record = string.format("[%s] [%s] %s", timeStr, tag, fullCopyText)
    table.insert(logEntries, record)

    -- Xóa bớt log cũ nếu quá giới hạn để tránh lag điện thoại
    if #logEntries > STATE.MaxLogs then
        table.remove(logEntries, 1)
        local children = LogScroll:GetChildren()
        for _, child in ipairs(children) do
            if child:IsA("TextButton") then
                child:Destroy()
                break
            end
        end
    end

    local card = Instance.new("TextButton")
    card.LayoutOrder = entryOrder
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = Color3.fromRGB(21, 24, 32)
    card.AutoButtonColor = true
    card.Text = ""
    card.Parent = LogScroll
    addCorner(card, 6)

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 5)
    pad.PaddingBottom = UDim.new(0, 5)
    pad.PaddingLeft = UDim.new(0, 7)
    pad.PaddingRight = UDim.new(0, 7)
    pad.Parent = card

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, 0, 0, 0)
    txt.AutomaticSize = Enum.AutomaticSize.Y
    txt.BackgroundTransparency = 1
    txt.RichText = true
    txt.Font = Enum.Font.Code
    txt.TextSize = 10
    txt.TextWrapped = true
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.TextColor3 = Color3.fromRGB(215, 222, 235)

    local hex = string.format("#%02X%02X%02X",
        math.floor(tagColor.R * 255),
        math.floor(tagColor.G * 255),
        math.floor(tagColor.B * 255)
    )
    local safeSummary = summary:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
    txt.Text = string.format('<font color="%s"><b>[%s %s]</b></font> %s', hex, timeStr, tag, safeSummary)
    txt.Parent = card

    card.MouseButton1Click:Connect(function()
        copyText(fullCopyText, tag)
    end)

    task.defer(function()
        LogScroll.CanvasPosition = Vector2.new(0, math.huge)
    end)
end

-- 1. THEO DÕI HOẠT ĐỘNG NGƯỜI CHƠI (UI Clicks, Touch, Prompts)
local hookedButtons = setmetatable({}, {__mode = "k"})

local function hookGuiButton(btn)
    if hookedButtons[btn] or btn:IsDescendantOf(ScreenGui) then return end
    hookedButtons[btn] = true

    btn.Activated:Connect(function()
        if not STATE.LogUI or STATE.Paused then return end
        local label = ""
        if btn:IsA("TextButton") and btn.Text ~= "" then
            label = ' ("' .. btn.Text:gsub("\n", " ") .. '")'
        else
            local subText = btn:FindFirstChildWhichIsA("TextLabel", true)
            if subText and subText.Text ~= "" then
                label = ' ("' .. subText.Text:gsub("\n", " ") .. '")'
            end
        end

        local path = btn:GetFullName():gsub("^Players%.[^%.]+%.PlayerGui%.", "PlayerGui.")
        local pos = getCharPosStr()
        local summary = string.format("Bấm nút: %s%s | Đứng tại %s", btn.Name, label, pos)
        local copyData = string.format("-- UI Click: %s%s\n-- Path: %s\n-- PlayerPos: %s", btn.Name, label, path, pos)
        pushLog("UI", summary, copyData, Color3.fromRGB(250, 195, 85))
    end)
end

for _, obj in ipairs(PlayerGui:GetDescendants()) do
    if obj:IsA("GuiButton") then
        hookGuiButton(obj)
    end
end
PlayerGui.DescendantAdded:Connect(function(obj)
    if obj:IsA("GuiButton") then
        hookGuiButton(obj)
    end
end)

-- Theo dõi tương tác ProximityPrompt & ClickDetector
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
    if player ~= LocalPlayer or not STATE.LogWorld or STATE.Paused then return end
    local objName = prompt.Parent and prompt.Parent.Name or prompt.Name
    local pos = getCharPosStr()
    local summary = string.format("Tương tác Prompt: %s (%s) tại %s", objName, prompt.ActionText, pos)
    pushLog("WORLD", summary, summary, Color3.fromRGB(185, 135, 255))
end)

-- 2. THEO DÕI REMOTE (GIỐNG COBALT)
local function isSpamPacket(remote, args)
    if not STATE.FilterSpam then return false end
    -- Lọc gói ping/heartbeat 16-byte gửi định kỳ của MultiboxFramework
    if #args == 1 and type(args[1]) == "table" and #args[1] == 2 and type(args[1][2]) == "string" and #args[1][2] == 16 then
        return true
    end
    if #args == 2 and type(args[2]) == "string" and #args[2] == 16 then
        return true
    end
    -- Lọc remote gửi quá nhanh (> 5 lần/giây cùng 1 remote)
    local now = os.clock()
    local last = remoteCallTimes[remote]
    remoteCallTimes[remote] = now
    if last and (now - last) < 0.15 then
        return true
    end
    return false
end

if hookmetamethod and getnamecallmethod then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if STATE.LogOut and not STATE.Paused and (method == "FireServer" or method == "InvokeServer") then
            if typeof(self) == "Instance" and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction") or self:IsA("UnreliableRemoteEvent")) then
                local args = {...}
                if not isSpamPacket(self, args) then
                    local argStrings = {}
                    for _, v in ipairs(args) do
                        table.insert(argStrings, serialize(v, 0))
                    end
                    local joinedArgs = table.concat(argStrings, ", ")
                    local path = self:GetFullName()
                    local sourceTag = checkcaller() and "SCRIPT" or "OUT"
                    local summary = string.format("%s:%s(%s)", self.Name, method, joinedArgs)
                    local codeSnippet = string.format("game.%s:%s(%s)", path, method, joinedArgs)
                    task.spawn(pushLog, sourceTag, summary, codeSnippet, Color3.fromRGB(95, 185, 255))
                end
            end
        end
        return oldNamecall(self, ...)
    end)
end

-- Lắng nghe dữ liệu Server gửi về (Incoming)
local hookedIncoming = setmetatable({}, {__mode = "k"})
local function hookIncomingRemote(obj)
    if hookedIncoming[obj] or not obj:IsA("RemoteEvent") then return end
    hookedIncoming[obj] = true
    obj.OnClientEvent:Connect(function(...)
        if not STATE.LogIn or STATE.Paused then return end
        local args = {...}
        if isSpamPacket(obj, args) then return end
        local argStrings = {}
        for _, v in ipairs(args) do
            table.insert(argStrings, serialize(v, 0))
        end
        local joined = table.concat(argStrings, ", ")
        local summary = string.format("%s.OnClientEvent(%s)", obj.Name, joined)
        pushLog("IN", summary, summary, Color3.fromRGB(115, 220, 145))
    end)
end

for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
    if obj:IsA("RemoteEvent") then
        hookIncomingRemote(obj)
    end
end
ReplicatedStorage.DescendantAdded:Connect(function(obj)
    if obj:IsA("RemoteEvent") then
        hookIncomingRemote(obj)
    end
end)

-- Sự kiện các nút điều khiển
PauseBtn.MouseButton1Click:Connect(function()
    STATE.Paused = not STATE.Paused
    PauseBtn.Text = STATE.Paused and "Đã dừng" or "Đang ghi"
    PauseBtn.BackgroundColor3 = STATE.Paused and Color3.fromRGB(185, 130, 40) or Color3.fromRGB(38, 135, 88)
end)

CopyAllBtn.MouseButton1Click:Connect(function()
    if #logEntries == 0 then
        HintLabel.Text = "Chưa có log nào để copy"
        return
    end
    copyText(table.concat(logEntries, "\n"), #logEntries .. " dòng log")
end)

ClearBtn.MouseButton1Click:Connect(function()
    logEntries = {}
    for _, child in ipairs(LogScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    HintLabel.Text = "Đã xóa sạch nhật ký"
end)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    MinBtn.Text = minimized and "+" or "-"
    TweenService:Create(MainFrame, TweenInfo.new(0.2), {
        Size = minimized and UDim2.new(0, 310, 0, 34) or UDim2.new(0, 310, 0, FULL_H)
    }):Play()
end)

CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
end)

pushLog("SYS", "Sẵn sàng! Hãy thao tác trong game để ghi lại UI & Remote.", "-- Ready", Color3.fromRGB(115, 220, 145))
