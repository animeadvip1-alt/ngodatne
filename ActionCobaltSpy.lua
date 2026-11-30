local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local STATE = {
    Logging = true,
    FilterSpam = true,
}

local recordedLogs = {}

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
    s.Color = color or Color3.fromRGB(48, 52, 62)
    s.Transparency = trans or 0.4
    s.Thickness = 1
    s.Parent = obj
    return s
end

-- Khung chính tối ưu cho điện thoại (296x420)
local FULL_HEIGHT = 420
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 296, 0, FULL_HEIGHT)
MainFrame.Position = UDim2.new(0.5, -148, 0.5, -math.floor(FULL_HEIGHT / 2))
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
Title.Text = "ActionCobaltSpy (Safe Hook)"
Title.TextColor3 = Color3.fromRGB(235, 238, 245)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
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

-- Hàng 1: Nút Bật/Tắt Ghi & Lọc Ping/Spam
local ToggleLogBtn = Instance.new("TextButton")
ToggleLogBtn.Size = UDim2.new(0.5, -3, 0, 32)
ToggleLogBtn.Position = UDim2.new(0, 0, 0, 0)
ToggleLogBtn.BackgroundColor3 = Color3.fromRGB(36, 138, 92)
ToggleLogBtn.Text = "● Đang Bắt Log"
ToggleLogBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleLogBtn.Font = Enum.Font.GothamBold
ToggleLogBtn.TextSize = 11
ToggleLogBtn.Parent = Body
addCorner(ToggleLogBtn, 7)

local FilterBtn = Instance.new("TextButton")
FilterBtn.Size = UDim2.new(0.5, -3, 0, 32)
FilterBtn.Position = UDim2.new(0.5, 3, 0, 0)
FilterBtn.BackgroundColor3 = Color3.fromRGB(35, 95, 180)
FilterBtn.Text = "Lọc Ping: BẬT"
FilterBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FilterBtn.Font = Enum.Font.GothamBold
FilterBtn.TextSize = 11
FilterBtn.Parent = Body
addCorner(FilterBtn, 7)

-- Hàng 2: Copy Toàn Bộ Log & Xóa Log
local CopyAllBtn = Instance.new("TextButton")
CopyAllBtn.Size = UDim2.new(0.65, -3, 0, 30)
CopyAllBtn.Position = UDim2.new(0, 0, 0, 38)
CopyAllBtn.BackgroundColor3 = Color3.fromRGB(40, 125, 235)
CopyAllBtn.Text = "Copy Toàn Bộ Log (0)"
CopyAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CopyAllBtn.Font = Enum.Font.GothamBold
CopyAllBtn.TextSize = 11
CopyAllBtn.Parent = Body
addCorner(CopyAllBtn, 7)

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.new(0.35, -3, 0, 30)
ClearBtn.Position = UDim2.new(0.65, 3, 0, 38)
ClearBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 66)
ClearBtn.Text = "Xóa Log"
ClearBtn.TextColor3 = Color3.fromRGB(220, 226, 238)
ClearBtn.Font = Enum.Font.GothamBold
ClearBtn.TextSize = 11
ClearBtn.Parent = Body
addCorner(ClearBtn, 7)

-- Khung hiển thị Log
local LogFrame = Instance.new("ScrollingFrame")
LogFrame.Size = UDim2.new(1, 0, 1, -76)
LogFrame.Position = UDim2.new(0, 0, 0, 76)
LogFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 21)
LogFrame.BorderSizePixel = 0
LogFrame.ScrollBarThickness = 3
LogFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
LogFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogFrame.Parent = Body
addCorner(LogFrame, 8)
addStroke(LogFrame)

local LogLayout = Instance.new("UIListLayout")
LogLayout.Padding = UDim.new(0, 5)
LogLayout.SortOrder = Enum.SortOrder.LayoutOrder
LogLayout.Parent = LogFrame

local LogPad = Instance.new("UIPadding")
LogPad.PaddingTop = UDim.new(0, 6)
LogPad.PaddingBottom = UDim.new(0, 6)
LogPad.PaddingLeft = UDim.new(0, 8)
LogPad.PaddingRight = UDim.new(0, 8)
LogPad.Parent = LogFrame

local logOrder = 0
local function updateCopyBtn()
    CopyAllBtn.Text = string.format("Copy Toàn Bộ Log (%d)", #recordedLogs)
end

local function appendLogEntry(rawText, color)
    table.insert(recordedLogs, rawText)
    updateCopyBtn()

    logOrder += 1
    local item = Instance.new("TextLabel")
    item.LayoutOrder = logOrder
    item.Size = UDim2.new(1, 0, 0, 0)
    item.AutomaticSize = Enum.AutomaticSize.Y
    item.BackgroundTransparency = 1
    item.Text = rawText
    item.TextColor3 = color or Color3.fromRGB(205, 212, 224)
    item.Font = Enum.Font.Code
    item.TextSize = 10
    item.TextWrapped = true
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Parent = LogFrame

    task.defer(function()
        LogFrame.CanvasPosition = Vector2.new(0, math.huge)
    end)
end

-- =========================================================================
-- HÀM SAO CHÉP SÂU & TUẦN TỰ HÓA DỮ LIỆU
-- =========================================================================
local function deepClone(val, depth)
    depth = depth or 0
    if depth > 6 then return "[MaxDepth]" end
    if type(val) ~= "table" then
        return val
    end
    local out = {}
    for k, v in pairs(val) do
        out[deepClone(k, depth + 1)] = deepClone(v, depth + 1)
    end
    return out
end

local function formatByteString(str)
    local res = str:gsub("[\0-\31\127-\255]", function(c)
        return string.format("\\x%02X", string.byte(c))
    end)
    return '"' .. res .. '"'
end

local function serializeValue(val, depth)
    depth = depth or 0
    if depth > 5 then return "{...}" end
    local t = typeof(val)
    if t == "string" then
        return formatByteString(val)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(val)
    elseif t == "Vector3" then
        return string.format("Vector3.new(%.2f, %.2f, %.2f)", val.X, val.Y, val.Z)
    elseif t == "CFrame" then
        local p = val.Position
        return string.format("CFrame.new(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z)
    elseif t == "Instance" then
        return string.format("Instance<%s>(%s)", val.ClassName, val:GetFullName())
    elseif t == "table" then
        local parts = {}
        local count = 0
        for k, v in pairs(val) do
            count += 1
            if count > 25 then
                table.insert(parts, "...")
                break
            end
            local keyStr = (type(k) == "number") and "" or ("[" .. serializeValue(k, depth + 1) .. "] = ")
            table.insert(parts, keyStr .. serializeValue(v, depth + 1))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        return tostring(val)
    end
end

local function isSpamPacket(remoteName, clonedArgs)
    if not STATE.FilterSpam then return false end
    local n = remoteName:lower()
    if n:find("mouse") or n:find("camera") or n:find("look") or n:find("ping") or n:find("analytics") then
        return true
    end
    local first = clonedArgs[1]
    if type(first) == "table" then
        local inner = (type(first[1]) == "table") and first[1] or first
        if type(inner) == "table" and #inner == 2 and type(inner[2]) == "string" and #inner[2] == 16 then
            return true
        end
    end
    return false
end

local function processCapturedCallAsync(remoteFullName, methodName, clonedArgs)
    if isSpamPacket(remoteFullName, clonedArgs) then return end

    local argStrings = {}
    for i = 1, #clonedArgs do
        table.insert(argStrings, serializeValue(clonedArgs[i]))
    end

    local line = string.format("[%s] %s:%s(%s)",
        os.date("%H:%M:%S"),
        remoteFullName,
        methodName,
        table.concat(argStrings, ", ")
    )
    local isDataRemote = remoteFullName:find("DataRemote") ~= nil
    appendLogEntry(line, isDataRemote and Color3.fromRGB(250, 200, 90) or Color3.fromRGB(135, 200, 255))
end

-- =========================================================================
-- HOOK Y HỆT TDMACROHUB_V3: CHỈ HOOK TRÊN DATAREMOTE & CÁC REMOTE CỤ THỂ
-- =========================================================================
local container = ReplicatedStorage:FindFirstChild("NetworkingContainer")
local DataRemote = (container and container:FindFirstChild("DataRemote"))
    or ReplicatedStorage:FindFirstChild("DataRemote", true)

local hookedRemotes = {}
local lastDedupeKey = ""
local lastDedupeTime = 0

local function onRemoteCalled(remoteObj, methodName, firstArg, ...)
    if not STATE.Logging then return end
    local fullName = remoteObj:GetFullName()
    local cloned = deepClone({firstArg, ...})

    local now = os.clock()
    local dedupeKey = fullName .. ":" .. methodName .. ":" .. tostring(#cloned)
    if dedupeKey == lastDedupeKey and (now - lastDedupeTime) < 0.03 then
        return
    end
    lastDedupeKey = dedupeKey
    lastDedupeTime = now

    task.spawn(processCapturedCallAsync, fullName, methodName, cloned)
end

-- Chỉ hook đúng các Remote trong NetworkingContainer / ReplicatedStorage (không hook Instance.new toàn cục gây vỡ raycast đặt unit)
local targetRemotes = {}
local searchRoot = container or ReplicatedStorage
for _, obj in ipairs(searchRoot:GetDescendants()) do
    if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
        targetRemotes[obj] = true
    end
end
if DataRemote then
    targetRemotes[DataRemote] = true
end

local hookOk = false

if hookmetamethod and getnamecallmethod then
    local ok = pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if targetRemotes[self] and (method == "FireServer" or method == "InvokeServer") then
                onRemoteCalled(self, method, ...)
            end
            return oldNamecall(self, ...)
        end)
    end)
    if ok then hookOk = true end
end

-- Bổ sung hookfunction riêng từng Remote mục tiêu giống hệt TDMacroHub_v3
if hookfunction then
    for remoteObj, _ in pairs(targetRemotes) do
        if not hookedRemotes[remoteObj] then
            hookedRemotes[remoteObj] = true
            if remoteObj:IsA("RemoteEvent") and remoteObj.FireServer then
                pcall(function()
                    local oldFire
                    oldFire = hookfunction(remoteObj.FireServer, function(self, ...)
                        if self == remoteObj then
                            onRemoteCalled(self, "FireServer", ...)
                        end
                        return oldFire(self, ...)
                    end)
                    hookOk = true
                end)
            elseif remoteObj:IsA("RemoteFunction") and remoteObj.InvokeServer then
                pcall(function()
                    local oldInvoke
                    oldInvoke = hookfunction(remoteObj.InvokeServer, function(self, ...)
                        if self == remoteObj then
                            onRemoteCalled(self, "InvokeServer", ...)
                        end
                        return oldInvoke(self, ...)
                    end)
                    hookOk = true
                end)
            end
        end
    end
end

-- =========================================================================
-- SỰ KIỆN NÚT BẤM UI
-- =========================================================================
ToggleLogBtn.MouseButton1Click:Connect(function()
    STATE.Logging = not STATE.Logging
    ToggleLogBtn.Text = STATE.Logging and "● Đang Bắt Log" or "⏸ Tạm Dừng Log"
    ToggleLogBtn.BackgroundColor3 = STATE.Logging and Color3.fromRGB(36, 138, 92) or Color3.fromRGB(165, 95, 40)
end)

FilterBtn.MouseButton1Click:Connect(function()
    STATE.FilterSpam = not STATE.FilterSpam
    FilterBtn.Text = STATE.FilterSpam and "Lọc Ping: BẬT" or "Lọc Ping: TẮT"
    FilterBtn.BackgroundColor3 = STATE.FilterSpam and Color3.fromRGB(35, 95, 180) or Color3.fromRGB(48, 52, 66)
end)

CopyAllBtn.MouseButton1Click:Connect(function()
    if #recordedLogs == 0 then return end
    local fullText = table.concat(recordedLogs, "\n")
    if setclipboard then
        setclipboard(fullText)
        CopyAllBtn.Text = "✓ Đã Copy!"
        task.delay(1.2, updateCopyBtn)
    end
end)

ClearBtn.MouseButton1Click:Connect(function()
    recordedLogs = {}
    updateCopyBtn()
    for _, child in ipairs(LogFrame:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
end)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    MinBtn.Text = minimized and "+" or "-"
    TweenService:Create(MainFrame, TweenInfo.new(0.2), {
        Size = minimized and UDim2.new(0, 296, 0, 36) or UDim2.new(0, 296, 0, FULL_HEIGHT)
    }):Play()
end)

CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
end)

appendLogEntry("ACS Safe Hook (v3 Engine) sẵn sàng! Hook: " .. (hookOk and "OK" or "Lỗi"), Color3.fromRGB(115, 220, 145))
