--==================================================
-- LIQUID GLASS UI  |  UI อย่างเดียว (ยังไม่มีฟังก์ชันจริง)
--  - รันแล้ว UI จะยังไม่ขึ้น
--  - มือถือ: แตะ 3 นิ้วพร้อมกัน 2 ครั้ง เพื่อเปิด/ปิด (ใช้ได้ตอนกำลังเดินด้วย)
--  - คอม: กด RightControl เพื่อเปิด/ปิด
--  - ลากหน้าต่างได้ที่แถบด้านบน (ตรงชื่อ / พื้นที่ว่างข้างบน)
--==================================================

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ชื่อที่โชว์มุมซ้ายบน (แก้ได้)
local HUB_TITLE = "DRAGON\nHUB V1.0"

local GUI_NAME = "LiquidGlassUI"

--------------------------------------------------
-- ลบของเก่าที่อาจรันค้างอยู่
--------------------------------------------------
local parentGui = (gethui and gethui()) or CoreGui
pcall(function()
    for _, n in ipairs({ GUI_NAME, GUI_NAME .. "_Cursor", GUI_NAME .. "_Key", "DragonHubUI", "DragonHubUI_Cursor" }) do
        local old = parentGui:FindFirstChild(n)
        if old then old:Destroy() end
    end
end)
if getgenv and getgenv().LiquidGlassCleanup then
    pcall(getgenv().LiquidGlassCleanup)
end
if getgenv and getgenv().DragonHubCleanup then
    pcall(getgenv().DragonHubCleanup)
end

local connections = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

--------------------------------------------------
-- สี / ขนาด
--------------------------------------------------
local C = {
    Glass  = Color3.fromRGB(16, 16, 16),
    Side   = Color3.fromRGB(6, 6, 6),
    Card   = Color3.fromRGB(44, 44, 44),
    Text   = Color3.fromRGB(245, 245, 245),
    Sub    = Color3.fromRGB(158, 158, 158),
    Accent = Color3.fromRGB(176, 176, 176),
    Green  = Color3.fromRGB(240, 240, 240),
    Off    = Color3.fromRGB(62, 62, 62),
}
local W, H = 806, 532
local SIDEBAR_W = 178
local WHITE = Color3.new(1, 1, 1)

local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    for _, ch in ipairs(children or {}) do ch.Parent = o end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

-- เส้นขอบกระจก (สว่างมุมซ้ายบน จางไปทางอื่น)
local function glassStroke(parent, alpha)
    alpha = alpha or 0.55
    local st = new("UIStroke", {
        Color = WHITE, Thickness = 1, Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, alpha),
            NumberSequenceKeypoint.new(0.5, 0.92),
            NumberSequenceKeypoint.new(1, math.min(alpha + 0.2, 0.97)),
        }),
        Parent = st,
    })
    return st
end

local function label(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, Font = font or Enum.Font.GothamMedium,
        TextSize = size, TextColor3 = color or C.Text,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, Parent = parent,
    })
end

local function button(parent, x, y, w, h)
    return new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Parent = parent,
    })
end

-- เอฟเฟกต์ตอนกด: ยุบลงนิด ๆ แล้วเด้งกลับนุ่ม ๆ
local function pressFx(b, amt)
    amt = amt or 0.94
    local sc = new("UIScale", { Parent = b })
    local down
    connect(b.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            down = i
            TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Scale = amt }):Play()
        end
    end)
    connect(UserInputService.InputEnded, function(i)
        if down and (i == down or i.UserInputType == Enum.UserInputType.MouseButton1) then
            down = nil
            TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }):Play()
        end
    end)
end

local function glassCard(parent, x, y, w, h, r)
    local f = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = C.Card, BackgroundTransparency = 0.55,
        BorderSizePixel = 0, Parent = parent,
    }, { corner(r or 14) })
    glassStroke(f, 0.6)
    return f
end

--------------------------------------------------
-- ScreenGui + หน้าต่างหลัก
--------------------------------------------------
local ScreenGui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, ScreenGui) end
ScreenGui.Parent = parentGui

local Main = new("CanvasGroup", {
    Name = "Main", Size = UDim2.fromOffset(W, H),
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C.Glass, BackgroundTransparency = 0.12, GroupTransparency = 1,
    BorderSizePixel = 0, ClipsDescendants = true,
    Active = true,                         -- กลืนการสัมผัสทั้งหน้าต่าง: แตะ/ลาก UI แล้วหน้าเกม (กล้อง/จอยเดิน) ไม่ขยับตาม
    Visible = false,                       -- รันแล้วยังไม่ขึ้น
    Parent = ScreenGui,
}, { corner(22) })
glassStroke(Main, 0.4)

-- แสงสะท้อนบนกระจก
new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    Parent = Main,
}, {
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.92),
            NumberSequenceKeypoint.new(0.45, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }),
})

-- ปรับขนาดให้พอดีจอ (มือถือ)
local Scale = new("UIScale", { Parent = Main })
local baseScale, popScale, userScale = 1, 1, 1
local function applyScale() Scale.Scale = baseScale * popScale * userScale end
local function setUserScale(v) userScale = v applyScale() end
local KeyState = { Unlocked = false }   -- ใส่คีย์ถูกแล้วถึงจะเปิด UI หลักได้
local UIState = { Locked = false }      -- ล็อก UI = ห้ามลากหน้าต่าง
local SelfMove = { Run = false, Fly = false }   -- ตอนวิ่งเร็ว/บิน ให้กันโปรดีดไม่ไปรีเซ็ตความเร็ว
local FlyRestore = function() end
local NoclipRestore = function() end
local ZoomRestore = function() end
local EffectsRestore = function() end
local SpeedRestore = function() end       -- คืนความเร็วเดิมตอนปิดสคริปต์
local AFRestore = function() end         -- คืนค่าการชนของผู้เล่นอื่น (ตั้งค่าตอนสร้างระบบกันโปรดีด)
-- ตำแหน่งนำหน้าเป้าหมายที่กำลังเดิน/กระโดด: เราไม่รู้ว่าบนเครื่องเขาตอนนี้เขาอยู่ไกลจากที่เห็นเท่าไหร่
-- เลยกวาดช่วงเวลานำหน้า (ตั้งแต่เกือบ 0 ถึง ~2 เท่าของปิง) วนไปมาทุกเฟรม ให้ครอบคลุมตำแหน่งจริงของเขา
function DragonLead(tr, n)
    local rtt = 0.12
    pcall(function()
        rtt = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() / 1000
    end)
    rtt = math.clamp(rtt, 0.03, 0.35)
    local v = tr.AssemblyLinearVelocity
    v = Vector3.new(v.X, math.clamp(v.Y, -70, 70), v.Z)
    local phase = ((n or 0) % 7) / 6            -- 0..1 วนซ้ำ
    local t = 0.02 + phase * (rtt * 2 + 0.12)
    return v * t
end
-- ข้อความดีบักบนจอ (มุมซ้ายบน) ไว้ดูว่าตอนดีดเกิดอะไรขึ้น
local DbgLabel
function DragonDebug(txt)
    pcall(function()
        if not (DbgLabel and DbgLabel.Parent) then
            DbgLabel = Instance.new("TextLabel")
            DbgLabel.BackgroundColor3 = Color3.new(0, 0, 0)
            DbgLabel.BackgroundTransparency = 0.35
            DbgLabel.TextColor3 = Color3.fromRGB(255, 255, 120)
            DbgLabel.Font = Enum.Font.Code
            DbgLabel.TextSize = 14
            DbgLabel.TextXAlignment = Enum.TextXAlignment.Left
            DbgLabel.Position = UDim2.fromOffset(8, 60)
            DbgLabel.Size = UDim2.fromOffset(330, 92)
            DbgLabel.ZIndex = 50
            DbgLabel.Parent = ScreenGui
        end
        DbgLabel.Text = txt
    end)
end
local function updateScale()
    local vp = workspace.CurrentCamera.ViewportSize
    baseScale = math.clamp(math.min((vp.X - 30) / W, (vp.Y - 30) / H), 0.4, 1.3)
    applyScale()
end
updateScale()
-- ตัวช่วยให้ tween สเกลตอนเปิด/ปิดได้
local popV = new("NumberValue", { Value = 1, Parent = ScreenGui })
connect(popV.Changed, function(v) popScale = v applyScale() end)
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateScale)

-- พื้นที่สำหรับลาก (ด้านบน)
local DragBar = new("Frame", {
    Size = UDim2.fromOffset(W, 92), BackgroundTransparency = 1, Parent = Main,
})

--------------------------------------------------
-- รูปพื้นหลัง (โหลดจากลิงก์)
-- ปรับความชัด/ปิดได้ในการ์ด "Background" ที่หน้า Home
--------------------------------------------------
-- รูปพื้นหลังโหลดจากลิงก์นี้ (ไม่ได้ฝังรูปไว้ในสคริปต์แล้ว)
local BG_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-guacamole/refs/heads/main/7555c3dcb7a6b6a79ae225faf9b39d25.jpg"
-- ถ้ามีรูปที่อัปโหลดบน Roblox อยู่แล้ว ใส่ "rbxassetid://เลขไอดี" ตรงนี้ (จะใช้แทนลิงก์)
local BG_ASSET_ID = ""
local BG_FILE = "dragonhub_bg_boy.jpg"

-- ดึงไฟล์จากลิงก์ (ลองหลายวิธี เผื่อ executor ไม่เหมือนกัน)
local function downloadImage(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 1000 then return body end

    local req = (syn and syn.request) or http_request or request
        or (http and http.request) or (fluxus and fluxus.request)
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and res and res.Body and #res.Body > 1000 then return res.Body end
    end
    return nil
end

local function loadBgAsset()
    if BG_ASSET_ID ~= "" then return BG_ASSET_ID end
    local getAsset = getcustomasset or getsynasset
    if not (writefile and getAsset) then return nil end   -- executor ไม่รองรับ

    -- เคยโหลดไว้แล้วก็ใช้ไฟล์เดิม (เปิดครั้งต่อไปไวขึ้น ไม่ต้องโหลดซ้ำ)
    local cached = false
    if isfile then
        local okc, has = pcall(isfile, BG_FILE)
        cached = okc and has == true
    end
    if not cached then
        local body = downloadImage(BG_URL)
        if not body then return nil end
        local okw = pcall(writefile, BG_FILE, body)
        if not okw then return nil end
    end

    local ok, res = pcall(getAsset, BG_FILE)
    return ok and res or nil
end

local BG = { Enabled = true, Opacity = 0.6, Ready = false, Listeners = {} }
-- ให้หลายที่ (โลโก้ / วงกลมหน้าใส่คีย์) ใช้รูปเดียวกันได้ ถ้ารูปมาแล้วจะเรียกทันที
function BG.Subscribe(fn)
    if BG.Asset then fn(BG.Asset) end
    table.insert(BG.Listeners, fn)
end

local BgImg = new("ImageLabel", {
    Name = "Background", Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Visible = false,
    -- รูปพื้นขาว เลยหรี่สีลงให้ตัวหนังสืออ่านง่าย
    ImageColor3 = Color3.fromRGB(95, 95, 95), Parent = Main,
})

function BG.Apply()
    BgImg.Visible = BG.Enabled and BG.Ready
    BgImg.ImageTransparency = 1 - BG.Opacity
end

task.spawn(function()
    local asset = loadBgAsset()
    if asset then
        BgImg.Image = asset
        BG.Ready = true
        BG.Asset = asset
        for _, fn in ipairs(BG.Listeners) do pcall(fn, asset) end   -- ให้โลโก้/วงกลมใช้รูปเดียวกัน
    end
    BG.Apply()
end)

--------------------------------------------------
-- แถบซ้าย
--------------------------------------------------
local Sidebar = new("Frame", {
    Size = UDim2.fromOffset(SIDEBAR_W, H), BackgroundColor3 = C.Side,
    BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = Main,
})
new("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
})
-- รูปโลโก้ค่าย (สี่เหลี่ยมมุมโค้ง) โหลดจากลิงก์เดียวกับพื้นหลัง
local LogoImg = new("ImageLabel", {
    Name = "Logo", Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(14, 22),
    BackgroundColor3 = Color3.fromRGB(14, 14, 14), BorderSizePixel = 0,
    ScaleType = Enum.ScaleType.Crop, Image = "", Parent = Sidebar,
}, { corner(10) })
new("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = 1, Parent = LogoImg })
BG.Subscribe(function(a) LogoImg.Image = a end)

-- ชื่อ ย่อให้พอดีกับพื้นที่ข้างโลโก้
local TitleLb = label(Sidebar, HUB_TITLE, 68, 24, 110, 42, 24, C.Text, Enum.Font.GothamBold)
TitleLb.TextScaled = true
new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 8, Parent = TitleLb })

-- จุด แดง / เหลือง / เขียว มุมล่างซ้าย (ตกแต่งอย่างเดียว)
for i, col in ipairs({
    Color3.fromRGB(255, 95, 87),    -- แดง
    Color3.fromRGB(254, 188, 46),   -- เหลือง
    Color3.fromRGB(40, 200, 64),    -- เขียว
}) do
    new("Frame", {
        Name = "Dot" .. i, Size = UDim2.fromOffset(14, 14),
        Position = UDim2.fromOffset(20 + (i - 1) * 22, H - 32),
        BackgroundColor3 = col, BorderSizePixel = 0, Parent = Sidebar,
    }, { corner(7) })
end

local NAV = {
    { key = "home",     name = "หน้าหลัก",   icon = "🏠" },
    { key = "settings", name = "การตั้งค่า", icon = "⚙️" },
}
local navItems = {}

--------------------------------------------------
-- ส่วนหัวด้านขวา: ปุ่มหน้าต่าง
--------------------------------------------------
-- เปิด/ปิดแบบนุ่ม ๆ: เฟด + ไถลขึ้นเล็กน้อย
local shown = false
local animating, restPos = false, nil
local openTweens = {}
local function cancelTweens()
    for _, t in ipairs(openTweens) do t:Cancel() end
    openTweens = {}
end
local function setShown(v)
    if v == shown then return end
    shown = v
    -- ถ้ากดสลับรัว ๆ ระหว่างแอนิเมชันยังเล่นอยู่ ให้ใช้ตำแหน่งหยุดเดิม (กันตำแหน่งเลื่อนหนี)
    local target
    if animating then
        target = restPos
    else
        target = Main.Position
        restPos = target
    end
    cancelTweens()
    animating = true
    if v then
        -- เปิดทันที ไม่มีแอนิเมชัน (ไวที่สุด)
        Main.Visible = true
        Main.Position = target
        Main.GroupTransparency = 0
        popV.Value = 1
        animating = false
    else
        local ti = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        local t1 = TweenService:Create(Main, ti, {
            GroupTransparency = 1, Position = target + UDim2.fromOffset(0, 50) })
        local t2 = TweenService:Create(popV, ti, { Value = 0.92 })
        openTweens = { t1, t2 }
        t1.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed and not shown then
                Main.Visible = false
                Main.Position = target
                popV.Value = 1
                animating = false
            end
        end)
        t1:Play() t2:Play()
    end
end
local function hide() setShown(false) end

local function winBtn(txt, cx, onClick)
    local b = new("TextButton", {
        Text = txt, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = C.Sub,
        BackgroundTransparency = 1, AutoButtonColor = false,
        Position = UDim2.fromOffset(cx - 14, 8), Size = UDim2.fromOffset(28, 24), Parent = Main,
    })
    if onClick then connect(b.MouseButton1Click, onClick) end
    pressFx(b, 0.85)
    return b
end
winBtn("×", 785, hide)

--------------------------------------------------
-- ชิ้นส่วนที่ใช้ซ้ำ: สวิตช์ / สไลเดอร์
--------------------------------------------------
-- แถบสีรุ้ง (ใช้กับสไลเดอร์เลือกสี)
local RAINBOW = (function()
    local k = {}
    for i = 0, 6 do
        table.insert(k, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
    end
    return ColorSequence.new(k)
end)()

--------------------------------------------------
-- บันทึกฟังก์ชัน: จำสวิตช์/สไลเดอร์ที่ตั้งไว้ แล้วคืนค่าให้ตอนรันสคริปต์ใหม่
--   เก็บเป็นไฟล์ DragonHub_settings.json (ต้องใช้ executor ที่มี writefile/readfile)
--   คืนค่าหลังใส่คีย์ผ่านแล้วเท่านั้น (ฟังก์ชันจะไม่ทำงานก่อนปลดล็อกคีย์)
--------------------------------------------------
local HttpService = game:GetService("HttpService")
local SAVE_FILE = "DragonHub_settings.json"
local Persist = {
    Enabled = true,          -- สวิตช์หลัก "บันทึกฟังชั่น"
    Data = {},               -- ค่าที่อ่านมาจากไฟล์
    Toggles = {}, Sliders = {}, Used = {},
    Restoring = false,
    Ready = false,           -- true หลังคืนค่าเสร็จ (กันเขียนทับไฟล์เดิมด้วยค่าเริ่มต้นก่อนคืนค่า)
    CanSave = (writefile ~= nil),
}
do
    if readfile and isfile then
        local ok, raw = pcall(function()
            if isfile(SAVE_FILE) then return readfile(SAVE_FILE) end
        end)
        if ok and type(raw) == "string" then
            local ok2, d = pcall(function() return HttpService:JSONDecode(raw) end)
            if ok2 and type(d) == "table" then Persist.Data = d end
        end
    end
    if Persist.Data.__enabled == false then Persist.Enabled = false end
end

-- ทำชื่อกุญแจจาก "หัวข้อการ์ด + ข้อความแถวนั้น" จะได้ตรงเดิมทุกครั้งที่รัน
function Persist.KeyFor(parent, x, y, kind)
    local title, best, bestDy, bestCx
    for _, c in ipairs(parent:GetChildren()) do
        if c:IsA("TextLabel") then
            if not title then title = c.Text end
            local cx = c.Position.X.Offset
            local cy = c.Position.Y.Offset + c.Size.Y.Offset / 2
            if kind == "t" then
                local dy = math.abs(cy - (y + 11))
                if cx < x and dy <= 18 and (not bestDy or dy < bestDy) then best, bestDy = c.Text, dy end
            else
                local dy = y - cy                               -- ป้ายชื่ออยู่เหนือสไลเดอร์
                if dy >= 4 and dy <= 52 and cx < x then
                    if not best or dy < bestDy - 1 or (math.abs(dy - bestDy) <= 1 and cx < bestCx) then
                        best, bestDy, bestCx = c.Text, dy, cx
                    end
                end
            end
        end
    end
    local key = kind .. "|" .. (title or "") .. "|" .. (best or "")
    if not title and not best then key = key .. "@" .. x .. "," .. y end
    Persist.Used[key] = (Persist.Used[key] or 0) + 1
    if Persist.Used[key] > 1 then key = key .. "#" .. Persist.Used[key] end
    return key
end

local saveQueued = false
function Persist.Save()
    if Persist.Restoring or not Persist.Ready or not Persist.CanSave or saveQueued then return end
    saveQueued = true
    task.delay(0.4, function()              -- รวมการเปลี่ยนหลายครั้งให้เขียนไฟล์ทีเดียว
        saveQueued = false
        local out = { __enabled = Persist.Enabled }
        if Persist.Enabled then
            for k, t in pairs(Persist.Toggles) do out[k] = t.Get() end
            for k, sl in pairs(Persist.Sliders) do out[k] = sl.val end
        end
        pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(out)) end)
    end)
end

function Persist.Clear()
    Persist.Data = {}
    if not Persist.CanSave then return end
    pcall(function()
        if delfile and isfile and isfile(SAVE_FILE) then delfile(SAVE_FILE)
        else writefile(SAVE_FILE, HttpService:JSONEncode({ __enabled = Persist.Enabled })) end
    end)
end

-- คืนค่าที่บันทึกไว้ (เรียกหลังใส่คีย์ผ่าน)
function Persist.Restore()
    if not Persist.Enabled then
        Persist.Ready = true
        return
    end
    Persist.Restoring = true
    for k, sl in pairs(Persist.Sliders) do          -- สไลเดอร์ก่อน แล้วค่อยสวิตช์
        local v = Persist.Data[k]
        if type(v) == "number" then pcall(sl.set, v) end
    end
    for k, t in pairs(Persist.Toggles) do
        local v = Persist.Data[k]
        if type(v) == "boolean" and v ~= t.Get() then pcall(t.Set, v) end
    end
    Persist.Restoring = false
    Persist.Ready = true
end

local function makeToggle(parent, x, y, default, cb, onColor, noPersist)
    local onC = onColor or Color3.fromRGB(46, 204, 113)    -- สีตอนเปิด: เขียวทุกสวิตช์
    local t = new("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(40, 22),
        BackgroundColor3 = default and onC or C.Off, Parent = parent,
    }, { corner(11) })
    local k = new("Frame", {
        Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, BackgroundColor3 = WHITE,
        Position = default and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3), Parent = t,
    }, { corner(8) })
    -- พื้นที่กดใหญ่กว่าตัวสวิต (โปร่งใส) แตะใกล้ๆ ก็ติด
    local hit = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 28, 1, 18), Position = UDim2.fromOffset(-14, -9),
        ZIndex = 5, Parent = t,
    })
    local tsc = new("UIScale", { Parent = t })
    connect(hit.MouseButton1Down, function()
        TweenService:Create(tsc, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.92 }):Play()
    end)
    local function tRelease()
        TweenService:Create(tsc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Scale = 1 }):Play()
    end
    connect(hit.MouseButton1Up, tRelease)
    connect(hit.MouseLeave, tRelease)
    local v = default
    local reg
    local function set(nv)
        v = nv
        local ti = TweenInfo.new(0.15)
        TweenService:Create(t, ti, { BackgroundColor3 = v and onC or C.Off }):Play()
        TweenService:Create(k, ti, {
            Position = v and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
        }):Play()
        if cb then cb(v) end
        if reg and not Persist.Restoring then Persist.Save() end
    end
    connect(hit.MouseButton1Click, function() set(not v) end)
    if not noPersist then
        reg = { Get = function() return v end, Set = set }
        Persist.Toggles[Persist.KeyFor(parent, x, y, "t")] = reg
    end
    return { Button = t, Set = set, Get = function() return v end }
end

local function makeSlider(parent, x, y, w, init, onChange, rainbowBar)
    local track = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 6),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = parent,
    }, { corner(3) })
    local fill = new("Frame", {
        Size = UDim2.fromScale(init, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, {
        corner(3),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 120, 120), Color3.fromRGB(240, 240, 240)) }),
    })
    if rainbowBar then
        track.BackgroundTransparency = 0
        track.Size = UDim2.fromOffset(w, 8)
        new("UIGradient", { Color = RAINBOW, Parent = track })
        fill.Visible = false
    end
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(init, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, { corner(8) })
    local hit = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 16, 0, 28),
        Position = UDim2.fromOffset(-8, -11), Parent = track,
    })
    local active, gx, gw, scrollFrame
    local sreg
    local function setA(a)
        a = math.clamp(a, 0, 1)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        if onChange then onChange(a) end
        if sreg then
            sreg.val = a
            if not Persist.Restoring then Persist.Save() end
        end
    end
    if not rainbowBar then               -- สไลเดอร์สีรุ้งไม่บันทึก (สีเคอร์เซอร์เลือกจากช่องสี)
        sreg = { val = init, set = setA }
        Persist.Sliders[Persist.KeyFor(parent, x, y, "s")] = sreg
    end
    local function fromX(px)
        local x0 = gx or track.AbsolutePosition.X
        local w0 = gw or track.AbsoluteSize.X
        setA((px - x0) / w0)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        active = i
        gx, gw = track.AbsolutePosition.X, track.AbsoluteSize.X
        -- ลากสไลเดอร์อยู่ ห้ามหน้าเลื่อนขึ้นลงตาม
        scrollFrame = track:FindFirstAncestorWhichIsA("ScrollingFrame")
        if scrollFrame then scrollFrame.ScrollingEnabled = false end
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputChanged, function(i)
        if not active then return end
        if active.UserInputType == Enum.UserInputType.Touch then
            if i ~= active then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputEnded, function(i)
        if active and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then
            active = nil
            gx, gw = nil, nil
            if scrollFrame then scrollFrame.ScrollingEnabled = true scrollFrame = nil end
        end
    end)
    return setA
end

--------------------------------------------------
-- หน้าต่าง ๆ (Pages)
--------------------------------------------------
local pages = {}
for _, item in ipairs(NAV) do
    pages[item.key] = new("CanvasGroup", {
        Name = item.key, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
        Visible = false, Parent = Main,
    })
end

---------- Home ----------
do
    local p = pages.home
    local tabNames = { "ผู้เล่น", "มอง", "วาป", "นายอำเภอ", "นักฆ่า", "เสก" }
    local tabX     = { 214, 322, 428, 525, 640, 740 }
    local tabHalf  = { 28, 28, 28, 44, 28, 20 }       -- ครึ่งความกว้างเส้นใต้แท็บ (แท็บนายอำเภอยาวกว่า)
    local tabLabels = {}
    local tabPages = {}              -- เนื้อหาของแต่ละแท็บ (ตอนนี้มีแท็บ "ผู้เล่น")
    local TAB_OFF = Color3.fromRGB(215, 215, 215)   -- แท็บที่ไม่ได้เลือก (สว่างขึ้นให้อ่านง่าย)
    local underline = new("Frame", {
        Position = UDim2.fromOffset(tabX[1] - tabHalf[1], 130), Size = UDim2.fromOffset(tabHalf[1] * 2, 3),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = p,
    }, { corner(1) })
    for i, name in ipairs(tabNames) do
        local b = button(p, tabX[i] - 55, 102, 110, 28)
        pressFx(b, 0.92)
        local lb = label(b, name, 0, 0, 110, 28, 20, i == 1 and WHITE or TAB_OFF,
            Enum.Font.GothamBold, Enum.TextXAlignment.Center)
        lb.TextStrokeColor3, lb.TextStrokeTransparency = Color3.new(0, 0, 0), 0.55   -- ขอบดำบางๆ ให้เด่นบนรูป
        tabLabels[i] = lb
        connect(b.MouseButton1Click, function()
            for j, l in ipairs(tabLabels) do
                l.TextColor3 = (j == i) and WHITE or TAB_OFF
            end
            for j, pg in pairs(tabPages) do pg.Visible = (j == i) end
            TweenService:Create(underline, TweenInfo.new(0.18), {
                Position = UDim2.fromOffset(tabX[i] - tabHalf[i], 130),
                Size = UDim2.fromOffset(tabHalf[i] * 2, 3),
            }):Play()
        end)
    end
    ---------- แท็บ เสก ----------
    -- แท็บเสก: ติดเอฟเฟกต์/สกิลภาพที่ดาบเรา "เฉพาะฝั่งเรา" (คนอื่นไม่เห็น)
    tabPages[6] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local tp = tabPages[6]
        local GREEN = Color3.fromRGB(46, 204, 113)

        local fcard = glassCard(tp, 204, 148, 574, 336, 14)
        label(fcard, "สกิล / เอฟเฟกต์ติดดาบ", 16, 10, 400, 28, 16, C.Text, Enum.Font.GothamBold)
        local status = label(fcard, "กดเลือกเอฟเฟกต์ แล้วจะติดที่ดาบของคุณ (เห็นเฉพาะฝั่งเรา)", 16, 40, 540, 20,
            12, C.Sub, Enum.Font.Gotham)

        -- ดาบของเรา = tool ชื่อ "Knife" (ทั้งที่ถืออยู่หรืออยู่ในกระเป๋า)
        -- ถ้าไม่มี (ไม่ได้เป็นนักฆ่า) ใช้อาวุธที่ถืออยู่แทน
        local function swordTool()
            local ch = LocalPlayer.Character
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            local t = (ch and ch:FindFirstChild("Knife")) or (bp and bp:FindFirstChild("Knife"))
            if t and t:IsA("Tool") then return t end
            local held = ch and ch:FindFirstChildOfClass("Tool")
            if held then return held end
        end

        local function longAxis(h)
            local sz = h.Size
            local axis = (sz.X >= sz.Y and sz.X >= sz.Z) and Vector3.xAxis
                or (sz.Y >= sz.Z and Vector3.yAxis or Vector3.zAxis)
            return axis, math.max(sz.X, sz.Y, sz.Z) / 2
        end
        local function fire(c1, c2)
            return function(h)
                return { new("Fire", { Color = c1, SecondaryColor = c2, Size = 2, Heat = 0, Parent = h }) }
            end
        end
        local function emitter(h, props)
            props.Parent = h
            return new("ParticleEmitter", props)
        end

        -- id, ชื่อบนปุ่ม, ตัวสร้างเอฟเฟกต์ (คืน list ของ Instance ที่สร้าง)
        local EFFECTS = {
            { "fo", "ไฟส้ม",     fire(Color3.fromRGB(255, 120, 0),  Color3.fromRGB(255, 210, 60)) },
            { "fb", "ไฟน้ำเงิน", fire(Color3.fromRGB(0, 110, 255),  Color3.fromRGB(0, 220, 255)) },
            { "fp", "ไฟชมพู",    fire(Color3.fromRGB(255, 80, 190), Color3.fromRGB(255, 170, 230)) },
            { "fg", "ไฟเขียว",   fire(Color3.fromRGB(50, 220, 90),  Color3.fromRGB(190, 255, 120)) },
            { "sp", "ประกาย", function(h)
                return { new("Sparkles", { SparkleColor = Color3.fromRGB(255, 240, 150), Parent = h }) }
            end },
            { "sm", "ควัน", function(h)
                return { new("Smoke", { Color = Color3.fromRGB(90, 90, 90), Opacity = 0.25, Size = 1, RiseVelocity = 1, Parent = h }) }
            end },
            { "rb", "สายรุ้ง", function(h)
                return { emitter(h, {
                    Rate = 45, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(2, 4), LightEmission = 1,
                    Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }),
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
                        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 50)),
                        ColorSequenceKeypoint.new(0.66, Color3.fromRGB(60, 220, 120)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 120, 255)),
                    }),
                }) }
            end },
            { "el", "ไฟฟ้า", function(h)
                return { emitter(h, {
                    Rate = 80, Lifetime = NumberRange.new(0.12, 0.3), Speed = NumberRange.new(8, 16),
                    SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
                    Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
                    Color = ColorSequence.new(Color3.fromRGB(200, 240, 255), Color3.fromRGB(70, 130, 255)),
                }), new("PointLight", { Color = Color3.fromRGB(120, 180, 255), Range = 10, Brightness = 3, Parent = h }) }
            end },
            { "ic", "น้ำแข็ง", function(h)
                return { emitter(h, {
                    Rate = 35, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1, 3),
                    Acceleration = Vector3.new(0, -3, 0), LightEmission = 0.6,
                    Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }),
                    Color = ColorSequence.new(Color3.fromRGB(235, 250, 255), Color3.fromRGB(120, 210, 255)),
                }) }
            end },
            { "au", "ออร่าม่วง", function(h)
                return { emitter(h, {
                    Rate = 30, Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1, 2), LightEmission = 1,
                    Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
                    Color = ColorSequence.new(Color3.fromRGB(190, 90, 255), Color3.fromRGB(110, 40, 200)),
                }), new("PointLight", { Color = Color3.fromRGB(170, 80, 255), Range = 12, Brightness = 2.5, Parent = h }) }
            end },
            { "bl", "เลือดหยด", function(h)
                return { emitter(h, {
                    Rate = 15, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.5, 1.5),
                    Acceleration = Vector3.new(0, -25, 0), SpreadAngle = Vector2.new(25, 25),
                    Size = NumberSequence.new(0.25), Color = ColorSequence.new(Color3.fromRGB(190, 15, 15)),
                }) }
            end },
            { "tr", "รอยฟัน", function(h)
                local axis, half = longAxis(h)
                local a0 = new("Attachment", { Position = axis * half, Parent = h })
                local a1 = new("Attachment", { Position = -axis * half, Parent = h })
                local tr = new("Trail", {
                    Attachment0 = a0, Attachment1 = a1, Lifetime = 0.4, LightEmission = 1,
                    Color = ColorSequence.new(Color3.fromRGB(90, 210, 255), Color3.fromRGB(190, 90, 255)),
                    Transparency = NumberSequence.new(0.1, 1), Parent = h,
                })
                return { a0, a1, tr }
            end },
            { "hl", "เรืองแสง", function(h)
                return { new("Highlight", {
                    Adornee = h, FillColor = Color3.fromRGB(255, 255, 255), FillTransparency = 0.6,
                    OutlineColor = Color3.fromRGB(120, 220, 255), DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                    Parent = h,
                }) }
            end },
            { "dk", "ไฟดำแดง",   fire(Color3.fromRGB(200, 0, 20), Color3.fromRGB(20, 0, 0)) },
            { "st", "ดาวทอง", function(h)
                return { emitter(h, {
                    Texture = "rbxasset://textures/particles/sparkles_main.dds",
                    Rate = 20, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(1, 3),
                    SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-180, 180), LightEmission = 1,
                    Size = NumberSequence.new(0.7, 0), Color = ColorSequence.new(Color3.fromRGB(255, 215, 60)),
                }) }
            end },
            { "gx", "กาแล็กซี", function(h)
                return { emitter(h, {
                    Texture = "rbxasset://textures/particles/sparkles_main.dds",
                    Rate = 55, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(0.3, 1.5),
                    SpreadAngle = Vector2.new(180, 180), LightEmission = 1, Size = NumberSequence.new(0.45, 0),
                    Color = ColorSequence.new(Color3.fromRGB(90, 120, 255), Color3.fromRGB(230, 80, 255)),
                }) }
            end },
            { "bb", "ฟองสบู่", function(h)
                return { emitter(h, {
                    Texture = "rbxasset://textures/particles/smoke_main.dds",
                    Rate = 12, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0.5, 1.5),
                    Acceleration = Vector3.new(0, 3, 0), LightEmission = 0.8, Size = NumberSequence.new(0.35),
                    Transparency = NumberSequence.new(0.3, 1), Color = ColorSequence.new(Color3.fromRGB(180, 240, 255)),
                }) }
            end },
            { "rt", "หางสายรุ้ง", function(h)
                local axis, half = longAxis(h)
                local a0 = new("Attachment", { Position = axis * half, Parent = h })
                local a1 = new("Attachment", { Position = -axis * half, Parent = h })
                local keys = {}
                for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 0.8, 1))) end
                local tr = new("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.8, LightEmission = 1,
                    Color = ColorSequence.new(keys), Transparency = NumberSequence.new(0.1, 1), Parent = h })
                return { a0, a1, tr }
            end },
            { "wv", "คลื่นฟัน", function(h)
                -- ตัวคลื่นจะออกตอนฟัน อันนี้เป็นตัวบอกว่าเปิดอยู่
                return { new("Folder", { Parent = h }) }
            end },
        }

        local Active = {}            -- id -> true เมื่อเปิดเอฟเฟกต์นั้นไว้
        local Buttons = {}

        local function fxName(id) return "DragonFX_" .. id end
        local function removeFX(handle, id)
            for _, d in ipairs(handle:GetChildren()) do
                if d.Name == fxName(id) then d:Destroy() end
            end
        end
        -- ดาบโชว์ที่สะพายอยู่บนตัว (คนละชิ้นกับ Tool ที่ถือ)
        local function displayKnife()
            local ch = LocalPlayer.Character
            local ref = ch and ch:FindFirstChild("DisplayRefKnife")
            local obj = ref and ref:IsA("ObjectValue") and ref.Value
            if not obj then return end
            if obj:IsA("BasePart") then return obj end
            return obj:FindFirstChildWhichIsA("BasePart", true)
        end

        -- ทำให้ดาบตรงกับรายการที่เปิดไว้ (ติดที่ขาด/ถอดที่ปิด) เรียกซ้ำได้ ไม่ติดซ้อน
        local function sync()
            local tool = swordTool()
            local targets = {}
            local held = tool and tool:FindFirstChild("Handle")
            if held then table.insert(targets, held) end
            local back = displayKnife()
            if back then table.insert(targets, back) end

            local n = 0
            for _, fx in ipairs(EFFECTS) do
                if Active[fx[1]] then n += 1 end
                for _, part in ipairs(targets) do
                    local present = part:FindFirstChild(fxName(fx[1])) ~= nil
                    if Active[fx[1]] then
                        if not present then
                            for _, inst in ipairs(fx[3](part)) do inst.Name = fxName(fx[1]) end
                        end
                    elseif present then
                        removeFX(part, fx[1])
                    end
                end
            end
            local handle = targets[1]
            local any = next(Active) ~= nil
            if handle then
                status.Text = any and ("ติดที่ " .. (held and tool.Name or "ดาบที่สะพาย") .. " แล้ว " .. n .. " เอฟเฟกต์") or ("ดาบของคุณ: " .. (held and tool.Name or "ดาบที่สะพาย") .. " (ยังไม่ได้เลือกเอฟเฟกต์)")
            else
                status.Text = any and "ยังไม่มีดาบ จะติดให้อัตโนมัติเมื่อได้ดาบ/หยิบอาวุธ" or "ยังไม่มีดาบ (เป็นนักฆ่าตอนเริ่มรอบถึงจะมีดาบ)"
            end
        end
        EffectsRestore = function()
            Active = {}
            pcall(sync)
        end

        local function refreshButtons()
            for id, b in pairs(Buttons) do
                b.BackgroundColor3 = Active[id] and GREEN or Color3.new(0, 0, 0)
                b.BackgroundTransparency = Active[id] and 0.35 or 0.5
            end
        end
        local function effectButton(x, y, w, txt, onClick, color)
            local b = new("TextButton", {
                Text = txt, AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 14,
                TextColor3 = C.Text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 32),
                BackgroundColor3 = color or Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
                BorderSizePixel = 0, Parent = fcard,
            }, { corner(10) })
            pressFx(b, 0.96)
            b.MouseButton1Click:Connect(onClick)
            return b
        end

        for i, fx in ipairs(EFFECTS) do
            local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
            local id = fx[1]
            Buttons[id] = effectButton(16 + col * 184, 66 + row * 38, 174, fx[2], function()
                Active[id] = not Active[id] or nil
                refreshButtons()
                sync()
            end)
        end
        effectButton(16 + (#EFFECTS % 3) * 184, 66 + math.floor(#EFFECTS / 3) * 38, 174, "ล้างทั้งหมด", function()
            Active = {}
            refreshButtons()
            sync()
        end, Color3.fromRGB(120, 30, 30))

        -- คลื่นฟัน: ออกตอนฟันมีด (เห็นเฉพาะฝั่งเรา)
        do
            local lastWave = 0
            local function wave()
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                if not (Active.wv and root) or os.clock() - lastWave < 0.5 then return end
                lastWave = os.clock()
                local model = new("Model", { Name = "DragonWave", Parent = workspace })
                local parts = {}
                for i = -5, 5 do
                    local q = new("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false,
                        Material = Enum.Material.Neon, Color = Color3.fromRGB(110, 210, 255), Transparency = 0.15,
                        Size = Vector3.new(0.7, 0.45 * (1 - math.abs(i) / 7), 0.25), Parent = model })
                    local a = math.rad(i * 11)
                    parts[q] = CFrame.new(math.sin(a) * 3.5, 0, -math.cos(a) * 3.5) * CFrame.Angles(0, -a, 0)
                end
                local start, t = root.CFrame, 0
                local conn
                conn = connect(RunService.Heartbeat, function(dt)
                    t += dt
                    if t > 0.5 then
                        conn:Disconnect()
                        model:Destroy()
                        return
                    end
                    for q, offset in pairs(parts) do
                        q.CFrame = start * CFrame.new(0, 0, -t * 50) * offset
                        q.Transparency = 0.15 + t * 1.7
                    end
                end)
            end
            local hooked = setmetatable({}, { __mode = "k" })
            connect(RunService.Heartbeat, function()
                local tool = swordTool()
                if tool and tool.Name == "Knife" and not hooked[tool] then
                    hooked[tool] = true
                    connect(tool.Activated, wave)
                end
            end)
        end

        -- เช็คทุก 0.4 วิ: เผื่อรอบใหม่ได้ดาบเล่มใหม่ ต้องติดเอฟเฟกต์ให้ใหม่
        local facc = 0
        connect(RunService.Heartbeat, function(dt)
            facc += dt
            if facc < 0.4 then return end
            facc = 0
            pcall(sync)
        end)
        sync()

    end

    ---------- แท็บ ผู้เล่น ----------
    tabPages[1] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = true, Parent = p,
    })
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 204, 152, 280, 150, 14)
        label(card, "วิ่งเร็ว", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดวิ่งเร็ว", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        label(card, "ความเร็ว (พิมพ์ตัวเลขได้ไม่จำกัด)", 16, 82, 250, 18, 11, C.Sub, Enum.Font.Gotham)
        local boxFrame = new("Frame", {
            Position = UDim2.fromOffset(16, 104), Size = UDim2.fromOffset(248, 32),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
            BorderSizePixel = 0, Parent = card,
        }, { corner(9) })
        local boxStroke = new("UIStroke", {
            Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = boxFrame,
        })
        local speedBox = new("TextBox", {
            Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0),
            BackgroundTransparency = 1, Text = "50", PlaceholderText = "ใส่ตัวเลขความเร็ว",
            PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
            TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false, Parent = boxFrame,
        })

        local Speed = { Enabled = false, Value = 50, Original = nil }

        local function getHum()
            local ch = LocalPlayer.Character
            return ch and ch:FindFirstChildOfClass("Humanoid")
        end

        local function restore()
            local hum = getHum()
            if hum and Speed.Original then hum.WalkSpeed = Speed.Original end
            Speed.Original = nil
        end
        SpeedRestore = restore

        -- อ่านตัวเลขจากช่อง (รับทศนิยมได้ ไม่มีเพดาน)
        local function applyBox()
            local n = tonumber(speedBox.Text)
            if n and n == n and n ~= math.huge and n ~= -math.huge and n >= 0 then
                Speed.Value = n
                boxStroke.Color = Color3.fromRGB(110, 112, 120)
            else
                speedBox.Text = tostring(Speed.Value)     -- พิมพ์ผิด คืนค่าเดิม
                boxStroke.Color = Color3.fromRGB(255, 80, 80)
                task.delay(0.8, function() boxStroke.Color = Color3.fromRGB(110, 112, 120) end)
            end
        end
        connect(speedBox.FocusLost, applyBox)

        makeToggle(card, 224, 49, false, function(v)
            applyBox()
            Speed.Enabled = v
            SelfMove.Run = v
            if v then
                local hum = getHum()
                if hum and not Speed.Original then Speed.Original = hum.WalkSpeed end
            else
                restore()
            end
        end)

        -- ย้ำค่าความเร็วทุกเฟรม กันเกมรีเซ็ตกลับ
        connect(RunService.Heartbeat, function()
            if not Speed.Enabled then return end
            local hum = getHum()
            if not hum then return end
            if not Speed.Original and hum.WalkSpeed ~= Speed.Value then
                Speed.Original = hum.WalkSpeed
            end
            if hum.WalkSpeed ~= Speed.Value then hum.WalkSpeed = Speed.Value end
        end)

        -- ตายแล้วเกิดใหม่ ให้จำค่าเดิมของตัวละครใหม่
        connect(LocalPlayer.CharacterAdded, function() Speed.Original = nil end)
    end

    ---------- การ์ด บิน ----------
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 498, 152, 280, 176, 14)
        label(card, "บิน", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดบิน", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "ความเร็วบิน (พิมพ์ตัวเลขได้ไม่จำกัด)", 16, 82, 250, 18, 11, C.Sub, Enum.Font.Gotham)

        local boxFrame = new("Frame", {
            Position = UDim2.fromOffset(16, 104), Size = UDim2.fromOffset(248, 32),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
            BorderSizePixel = 0, Parent = card,
        }, { corner(9) })
        local boxStroke = new("UIStroke", {
            Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = boxFrame,
        })
        local flyBox = new("TextBox", {
            Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0),
            BackgroundTransparency = 1, Text = "50", PlaceholderText = "ใส่ตัวเลขความเร็วบิน",
            PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
            TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false, Parent = boxFrame,
        })
        label(card, "คอม: Space ขึ้น / Ctrl ลง   มือถือ: ปุ่มกระโดดขึ้น", 16, 144, 250, 18, 11,
            C.Sub, Enum.Font.Gotham)
        label(card, "เดินไปทางที่กล้องมอง = บินไปทางนั้น", 16, 160, 250, 14, 10, C.Sub, Enum.Font.Gotham)

        local Fly = { Enabled = false, Value = 50, BV = nil, BG = nil }

        local function getChar()
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            return hum, root
        end

        local function cleanParts()
            if Fly.BV then pcall(function() Fly.BV:Destroy() end) Fly.BV = nil end
            if Fly.BG then pcall(function() Fly.BG:Destroy() end) Fly.BG = nil end
        end

        local function stopFly()
            cleanParts()
            local hum, root = getChar()
            if hum then hum.PlatformStand = false end
            if root then root.AssemblyLinearVelocity = Vector3.zero end
        end
        FlyRestore = stopFly

        local function applyBox()
            local n = tonumber(flyBox.Text)
            if n and n == n and n ~= math.huge and n ~= -math.huge and n >= 0 then
                Fly.Value = n
                boxStroke.Color = Color3.fromRGB(110, 112, 120)
            else
                flyBox.Text = tostring(Fly.Value)
                boxStroke.Color = Color3.fromRGB(255, 80, 80)
                task.delay(0.8, function() boxStroke.Color = Color3.fromRGB(110, 112, 120) end)
            end
        end
        connect(flyBox.FocusLost, applyBox)

        makeToggle(card, 224, 49, false, function(v)
            applyBox()
            Fly.Enabled = v
            SelfMove.Fly = v
            if not v then stopFly() end
        end)

        connect(RunService.Heartbeat, function()
            if not Fly.Enabled then return end
            local hum, root = getChar()
            if not (hum and root) or hum.Health <= 0 then return end

            -- สร้างตัวขับเคลื่อน (สร้างใหม่เองถ้าตายแล้วเกิดใหม่)
            if not (Fly.BV and Fly.BV.Parent == root) then
                cleanParts()
                Fly.BV = new("BodyVelocity", {
                    MaxForce = Vector3.new(math.huge, math.huge, math.huge),
                    Velocity = Vector3.zero, Parent = root,
                })
                Fly.BG = new("BodyGyro", {
                    MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 1e5, D = 1e3,
                    CFrame = root.CFrame, Parent = root,
                })
            end
            hum.PlatformStand = true

            local cam = workspace.CurrentCamera
            local look = cam.CFrame.LookVector
            local flatMag = Vector3.new(look.X, 0, look.Z).Magnitude
            local flatLook = flatMag > 0.001 and Vector3.new(look.X, 0, look.Z) / flatMag or Vector3.zero

            local md = hum.MoveDirection                       -- ทิศที่จอย/WASD ดันไป (แนวราบ)
            local vel = Vector3.zero
            if md.Magnitude > 0.01 then
                local fwd = md:Dot(flatLook)                   -- ดันไปข้างหน้ามากแค่ไหน
                local pitch = look.Y / math.max(flatMag, 0.05) -- เงย/ก้มกล้อง
                local dir = md + Vector3.new(0, fwd * pitch, 0)
                if dir.Magnitude > 0 then
                    vel = dir.Unit * Fly.Value * math.min(md.Magnitude, 1)
                end
            end

            local up = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then up += 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then up -= 1 end
            vel += Vector3.new(0, up * Fly.Value, 0)

            Fly.BV.Velocity = vel
            if flatMag > 0.001 then
                Fly.BG.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook)
            end
        end)

        connect(LocalPlayer.CharacterAdded, function() Fly.BV, Fly.BG = nil, nil end)
    end

    ---------- การ์ด เดินทะลุ ----------
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 204, 316, 280, 98, 14)
        label(card, "เดินทะลุ", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดเดินทะลุ", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "เดินทะลุกำแพง/วัตถุได้ (ถ้าจะลอยให้เปิดบินคู่กัน)", 16, 68, 256, 18, 11,
            C.Sub, Enum.Font.Gotham)

        local NC = { Enabled = false }
        local changed = setmetatable({}, { __mode = "k" })   -- ชิ้นส่วนที่เราปิดการชนไว้

        local function restore()
            for part in pairs(changed) do
                if part.Parent then part.CanCollide = true end
                changed[part] = nil
            end
        end
        NoclipRestore = restore

        makeToggle(card, 224, 41, false, function(v)
            NC.Enabled = v
            if not v then restore() end
        end)

        -- ปิดการชนของตัวละครเราทุกเฟรม (ก่อนฟิสิกส์คำนวณ) เกมเปิดกลับมาก็ปิดซ้ำ
        connect(RunService.Stepped, function()
            if not NC.Enabled then return end
            local ch = LocalPlayer.Character
            if not ch then return end
            for _, part in ipairs(ch:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    changed[part] = true
                    part.CanCollide = false
                end
            end
        end)
    end

    ---------- การ์ด กระโดดไม่จำกัด ----------
    do
        local tp = tabPages[1]
        local card = glassCard(tp, 498, 342, 280, 98, 14)
        label(card, "กระโดดไม่จำกัด", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดกระโดดไม่จำกัด", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "กดกระโดดซ้ำกลางอากาศได้เรื่อยๆ", 16, 68, 256, 18, 11, C.Sub, Enum.Font.Gotham)

        local IJ = { Enabled = false }
        makeToggle(card, 224, 41, false, function(v) IJ.Enabled = v end)

        connect(UserInputService.JumpRequest, function()
            if not IJ.Enabled then return end
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
    end

    ---------- แท็บ มอง ----------
    tabPages[2] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local tp = tabPages[2]
        local card = glassCard(tp, 204, 152, 280, 130, 14)
        label(card, "มองบทบาท", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(card, "เปิดมองบทบาท", 16, 48, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
        label(card, "แดง = นักฆ่า", 16, 76, 120, 16, 11, Color3.fromRGB(255, 70, 70), Enum.Font.GothamBold)
        label(card, "น้ำเงิน = นายอำเภอ", 100, 76, 160, 16, 11, Color3.fromRGB(70, 130, 255), Enum.Font.GothamBold)
        label(card, "เขียว = ผู้รอดชีวิต", 16, 96, 200, 16, 11, Color3.fromRGB(70, 255, 110), Enum.Font.GothamBold)

        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local COL = {
            Murderer = Color3.fromRGB(255, 40, 40),
            Sheriff  = Color3.fromRGB(40, 110, 255),
            Innocent = Color3.fromRGB(40, 255, 90),
        }

        local ESP = { Enabled = false, Roles = {}, Hl = {} }  -- Roles[ชื่อผู้เล่น] = "Murderer"/"Sheriff"/"Innocent"

        -- อ่านบทบาทจากข้อมูลที่เกมส่งมา (Gameplay.PlayerDataChanged)
        local function readData(data)
            if type(data) ~= "table" then return end
            for name, info in pairs(data) do
                if type(info) == "table" and type(name) == "string" then
                    if info.Dead then
                        ESP.Roles[name] = nil
                    elseif info.Role == "Murderer" or info.Role == "Sheriff" or info.Role == "Hero" then
                        ESP.Roles[name] = (info.Role == "Murderer") and "Murderer" or "Sheriff"
                    elseif info.Role then
                        ESP.Roles[name] = "Innocent"
                    end
                end
            end
        end
        task.spawn(function()
            local ok, gp = pcall(function()
                return ReplicatedStorage:WaitForChild("Remotes", 10):WaitForChild("Gameplay", 10)
            end)
            if not ok or not gp then return end
            local ev = gp:FindFirstChild("PlayerDataChanged")
            if ev then connect(ev.OnClientEvent, readData) end
            local fn = gp:FindFirstChild("GetCurrentPlayerData")
            if fn then pcall(function() readData(fn:InvokeServer()) end) end
        end)

        -- สำรอง: ดูจากอาวุธที่ถือ (Knife = นักฆ่า, Gun = นายอำเภอ)
        local function toolRole(plr)
            local function scan(c)
                if not c then return nil end
                if c:FindFirstChild("Knife") then return "Murderer" end
                if c:FindFirstChild("Gun") then return "Sheriff" end
            end
            return scan(plr.Character) or scan(plr:FindFirstChildOfClass("Backpack"))
        end

        local function clearHl(plr)
            local h = ESP.Hl[plr]
            if h then pcall(function() h:Destroy() end) end
            ESP.Hl[plr] = nil
        end

        local function clearAll()
            for plr in pairs(ESP.Hl) do clearHl(plr) end
        end
        ESPRestore = clearAll

        -- ให้แท็บ วาป เรียกใช้ดูบทบาท
        RoleLookup = function(plr)
            return toolRole(plr) or ESP.Roles[plr.Name]
        end

        local acc = 0
        connect(RunService.Heartbeat, function(dt)
            acc += dt
            if acc < 0.2 then return end
            acc = 0
            if not ESP.Enabled then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local ch = plr.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local role = ESP.Roles[plr.Name]
                    local byTool = toolRole(plr)
                    if byTool then role = byTool end   -- อาวุธที่ถืออยู่ชัวร์สุด
                    if ch and hum and hum.Health > 0 and role then
                        local h = ESP.Hl[plr]
                        if not h or h.Parent ~= ch then
                            clearHl(plr)
                            h = Instance.new("Highlight")
                            h.Name = "DragonESP"
                            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            h.FillTransparency = 0.5
                            h.OutlineTransparency = 0
                            h.Adornee = ch
                            h.Parent = ch
                            ESP.Hl[plr] = h
                        end
                        h.FillColor = COL[role]
                        h.OutlineColor = COL[role]
                    else
                        clearHl(plr)
                    end
                end
            end
        end)

        connect(Players.PlayerRemoving, function(plr)
            clearHl(plr)
            ESP.Roles[plr.Name] = nil
        end)

        makeToggle(card, 224, 49, false, function(v)
            ESP.Enabled = v
            if not v then clearAll() end
        end)

        ---------- การ์ด มองปืน ----------
        local gcard = glassCard(tp, 204, 296, 280, 84, 14)
        label(gcard, "มองปืน", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(gcard, "เปิดมองปืน", 16, 46, 200, 24, 14, C.Text, Enum.Font.GothamMedium)

        local PINK = Color3.fromRGB(255, 105, 180)
        local GunESP = { Enabled = false, Hl = nil, Anchor = nil, Beam = nil, Drop = nil }
        local function clearGun()
            if GunESP.Hl then pcall(function() GunESP.Hl:Destroy() end) end
            if GunESP.Anchor then pcall(function() GunESP.Anchor:Destroy() end) end
            GunESP.Hl, GunESP.Anchor, GunESP.Beam, GunESP.Drop = nil, nil, nil, nil
        end
        GunESPRestore = clearGun

        local SKY_HEIGHT = 600   -- ความสูงของเส้นจากฟ้า (studs)

        local gacc = 0
        connect(RunService.Heartbeat, function(dt)
            gacc += dt
            if gacc < 0.4 then return end
            gacc = 0
            if not GunESP.Enabled then return end
            -- ปืนที่ตกพื้นในเกมชื่อ GunDrop
            local drop = workspace:FindFirstChild("GunDrop", true)
            if drop and drop.Parent then
                local pos = drop:IsA("BasePart") and drop.Position or drop:GetPivot().Position
                if not (GunESP.Hl and GunESP.Hl.Parent and GunESP.Drop == drop
                        and GunESP.Anchor and GunESP.Anchor.Parent) then
                    clearGun()
                    local h = Instance.new("Highlight")
                    h.Name = "DragonGunESP"
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    h.FillColor = PINK
                    h.OutlineColor = PINK
                    h.FillTransparency = 0.3
                    h.OutlineTransparency = 0
                    h.Adornee = drop
                    h.Parent = drop
                    GunESP.Hl = h
                    GunESP.Drop = drop

                    -- เส้นสีชมพูลงมาจากฟ้า ชี้ที่ปืน (มองทะลุกำแพงได้)
                    local a = Instance.new("Part")
                    a.Name = "DragonGunBeam"
                    a.Anchored = true
                    a.CanCollide = false
                    a.CanQuery = false
                    a.CanTouch = false
                    a.Transparency = 1
                    a.Size = Vector3.new(1, 1, 1)
                    a.Parent = workspace
                    local b = Instance.new("BoxHandleAdornment")
                    b.Name = "SkyLine"
                    b.Adornee = a
                    b.AlwaysOnTop = true
                    b.ZIndex = 10
                    b.Color3 = PINK
                    b.Transparency = 0.15
                    b.Size = Vector3.new(0.6, SKY_HEIGHT, 0.6)
                    b.CFrame = CFrame.new(0, SKY_HEIGHT / 2, 0)   -- ยื่นขึ้นฟ้าจากจุดปืน
                    b.Parent = a
                    GunESP.Anchor = a
                    GunESP.Beam = b
                end
                GunESP.Anchor.CFrame = CFrame.new(pos)
            else
                clearGun()
            end
        end)

        makeToggle(gcard, 224, 47, false, function(v)
            GunESP.Enabled = v
            if not v then clearGun() end
        end)

        ---------- ฝั่งขวา: เลือกผู้เล่น (รูปตัวละคร) -> มอง / วาปไปหา ----------
        new("Frame", {
            Position = UDim2.fromOffset(490, 152), Size = UDim2.fromOffset(1, 364),
            BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = tp,
        })
        local pcard = glassCard(tp, 498, 152, 280, 348, 14)
        label(pcard, "เลือกผู้เล่น", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)

        local Pick = { Sel = nil, Cells = {}, Spec = nil }

        local grid = new("ScrollingFrame", {
            Position = UDim2.fromOffset(10, 40), Size = UDim2.fromOffset(260, 170),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            ScrollBarImageColor3 = WHITE, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pcard,
        }, {
            new("UIGridLayout", {
                CellSize = UDim2.fromOffset(60, 78), CellPadding = UDim2.fromOffset(4, 4),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        })

        local selLabel = label(pcard, "ยังไม่ได้เลือก", 16, 216, 248, 20, 13, C.Sub, Enum.Font.GothamMedium)

        local function refreshSel()
            for plr, c in pairs(Pick.Cells) do
                c.stroke.Color = WHITE
                c.stroke.Transparency = (plr == Pick.Sel) and 0 or 1
            end
            selLabel.Text = Pick.Sel and Pick.Sel.DisplayName or "ยังไม่ได้เลือก"
            selLabel.TextColor3 = Pick.Sel and C.Text or C.Sub
        end

        local function rebuildPick()
            for _, c in ipairs(grid:GetChildren()) do
                if c:IsA("TextButton") then c:Destroy() end
            end
            Pick.Cells = {}
            local plrs = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then table.insert(plrs, plr) end
            end
            table.sort(plrs, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
            if Pick.Sel and not table.find(plrs, Pick.Sel) then Pick.Sel = nil end
            for i, plr in ipairs(plrs) do
                local cell = new("TextButton", {
                    Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
                    BorderSizePixel = 0, LayoutOrder = i, Parent = grid,
                })
                local img = new("ImageLabel", {
                    Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(52, 52),
                    BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
                    Image = "rbxthumb://type=AvatarHeadShot&id=" .. plr.UserId .. "&w=150&h=150",
                    BorderSizePixel = 0, Parent = cell,
                }, { corner(26) })
                local stroke = new("UIStroke", { Thickness = 2, Transparency = 1, Color = WHITE, Parent = img })
                new("TextLabel", {
                    Text = plr.DisplayName, Position = UDim2.fromOffset(0, 55), Size = UDim2.fromOffset(60, 18),
                    BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 10,
                    TextColor3 = C.Text, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell,
                })
                Pick.Cells[plr] = { stroke = stroke }
                cell.MouseButton1Click:Connect(function()
                    Pick.Sel = plr
                    if Pick.Spec then Pick.Spec = plr end      -- กำลังมองอยู่ -> เปลี่ยนไปมองคนใหม่เลย
                    refreshSel()
                end)
            end
            refreshSel()
        end
        rebuildPick()
        connect(Players.PlayerAdded, function() task.defer(rebuildPick) end)
        connect(Players.PlayerRemoving, function() task.defer(rebuildPick) end)

        local function flashCard(c)
            local old = c.BackgroundColor3
            c.BackgroundColor3 = Color3.fromRGB(120, 30, 30)
            task.delay(0.3, function() if c.Parent then c.BackgroundColor3 = old end end)
        end

        -- ปุ่ม มอง / หยุดมอง
        local specCard = glassCard(pcard, 16, 246, 120, 40, 12)
        local specLabel = label(specCard, "มอง", 0, 0, 120, 40, 15, C.Text, Enum.Font.GothamBold,
            Enum.TextXAlignment.Center)
        local specBtn = button(specCard, 0, 0, 120, 40)
        pressFx(specBtn, 0.96)

        local function stopSpec()
            Pick.Spec = nil
            specLabel.Text = "มอง"
            local cam = workspace.CurrentCamera
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if cam and hum then cam.CameraSubject = hum end
        end
        SpectateRestore = stopSpec

        connect(specBtn.MouseButton1Click, function()
            if Pick.Spec then
                stopSpec()
            elseif Pick.Sel then
                Pick.Spec = Pick.Sel
                specLabel.Text = "หยุดมอง"
            else
                flashCard(specCard)
            end
        end)

        -- คอยตั้งกล้องไปที่คนที่มองอยู่ (เกมรีเซ็ตกล้องก็ตั้งกลับ / ตายเกิดใหม่ก็ตามไปที่ตัวใหม่)
        connect(RunService.RenderStepped, function()
            local plr = Pick.Spec
            if not plr then return end
            if plr.Parent ~= Players then stopSpec() return end
            local ch = plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local cam = workspace.CurrentCamera
            if hum and cam and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
        end)

        -- ปุ่ม วาปไปหา
        local tpCard = glassCard(pcard, 144, 246, 120, 40, 12)
        label(tpCard, "วาปไปหา", 0, 0, 120, 40, 15, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
        local tpBtn = button(tpCard, 0, 0, 120, 40)
        pressFx(tpBtn, 0.96)
        connect(tpBtn.MouseButton1Click, function()
            local plr = Pick.Sel
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local tch = plr and plr.Character
            local tr = tch and tch:FindFirstChild("HumanoidRootPart")
            if root and tr then
                root.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
                root.AssemblyLinearVelocity = Vector3.zero
            else
                flashCard(tpCard)
            end
        end)

        -- ปุ่ม ดีดผู้เล่น: วาปไปชนคนที่เลือก ดีดครั้งเดียวแล้วกลับที่เดิม
        local flingCard = glassCard(pcard, 16, 294, 248, 40, 12)
        local flingLabel = label(flingCard, "ดีดผู้เล่น", 0, 0, 248, 40, 15, Color3.fromRGB(255, 90, 90),
            Enum.Font.GothamBold, Enum.TextXAlignment.Center)
        local flingBtn = button(flingCard, 0, 0, 248, 40)
        pressFx(flingBtn, 0.96)
        do
            local F = { Conns = {}, Home = nil, Start = nil, StartPos = nil, Saved = {}, Target = nil, Running = false }
            local function setHeavy(ch, on)
                if on then
                    for _, d in ipairs(ch:GetDescendants()) do
                        if d:IsA("BasePart") and F.Saved[d] == nil then
                            F.Saved[d] = d.CustomPhysicalProperties or false
                            d.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0, 1, 100)
                        end
                    end
                else
                    for d, v in pairs(F.Saved) do
                        if d.Parent then d.CustomPhysicalProperties = v or nil end
                        F.Saved[d] = nil
                    end
                end
            end
            local function stop()
                for _, c in ipairs(F.Conns) do c:Disconnect() end
                F.Conns = {}
                DragonFlingActive = false
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if ch then setHeavy(ch, false) end
                if hum then hum.PlatformStand = false end
                if root then
                    root.AssemblyAngularVelocity = Vector3.zero
                    root.AssemblyLinearVelocity = Vector3.zero
                    if F.Home then root.CFrame = F.Home end
                end
                F.Home, F.Start, F.StartPos, F.Target, F.Running = nil, nil, nil, nil, false
                flingLabel.Text = "ดีดผู้เล่น"
            end
            WarpFlingPlayerRestore = stop

            local tick = 0
            local function step()
                if not F.Running then return end
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local plr = F.Target
                local tch = plr and plr.Parent == Players and plr.Character
                local tr = tch and tch:FindFirstChild("HumanoidRootPart")
                if not (root and hum) or hum.Health <= 0 or not tr then stop() return end
                local now = os.clock()
                if not F.Start then
                    F.Home, F.Start, F.StartPos = root.CFrame, now, tr.Position
                    setHeavy(ch, true)
                    DragonFlingActive = true
                    pcall(AFRestore)
                end
                if (tr.Position - F.StartPos).Magnitude > 50 or now - F.Start > 3 then
                    local _mv = (tr.Position - F.StartPos).Magnitude
                    DragonDebug(string.format("จบ: %s\nเป้าขยับไป %.1f studs ใน %.2fs\nความเร็วเป้า %.1f", _mv > 50 and "ดีดสำเร็จ" or "หมดเวลา ไม่ลอย", _mv, now - F.Start, tr.AssemblyLinearVelocity.Magnitude))
                    stop()
                    return
                end
                tick += 1
                if tick % 3 == 0 then
                    local _T = os.clock() - F.Start
                    DragonDebug(string.format("ดีด: t=%.2fs\nระยะห่างเรา-เป้า=%.1f\nความเร็วเป้า=%.1f (Y %.1f)\nเป้าขยับจากจุดเริ่ม=%.1f / 50",
                        _T, (root.Position - tr.Position).Magnitude, tr.AssemblyLinearVelocity.Magnitude,
                        tr.AssemblyLinearVelocity.Y, (tr.Position - F.StartPos).Magnitude))
                end
                hum.PlatformStand = true
                local a = tick * 1.9
                root.CFrame = (tr.CFrame + DragonLead(tr, tick)) * CFrame.new(math.sin(a) * 1.5, math.cos(a * 0.7) * 1.2, math.cos(a) * 1.5)
                root.AssemblyAngularVelocity = Vector3.new(0, 1e5, 0)
                root.AssemblyLinearVelocity = Vector3.zero
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("BasePart") then d.CanCollide = true end
                end
                for _, d in ipairs(tch:GetChildren()) do
                    if d:IsA("BasePart") then d.CanCollide = true end
                end
            end

            connect(flingBtn.MouseButton1Click, function()
                if F.Running then return end
                local plr = Pick.Sel
                if not (plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")) then
                    flashCard(flingCard)
                    return
                end
                F.Target, F.Running, F.Start = plr, true, nil
                flingLabel.Text = "กำลังดีด..."
                table.insert(F.Conns, connect(RunService.Stepped, step))
                table.insert(F.Conns, connect(RunService.Heartbeat, step))
                table.insert(F.Conns, connect(RunService.RenderStepped, step))
            end)
        end
    end


    ---------- แท็บ วาป ----------
    tabPages[3] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local tp = tabPages[3]

        local function tpTo(plr)
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local tch = plr and plr.Character
            local tr = tch and tch:FindFirstChild("HumanoidRootPart")
            if root and tr then
                root.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
                root.AssemblyLinearVelocity = Vector3.zero
                return true
            end
            return false
        end

        local function flash(card, ok)
            local old = card.BackgroundColor3
            card.BackgroundColor3 = ok and Color3.fromRGB(90, 90, 90) or Color3.fromRGB(120, 30, 30)
            task.delay(0.3, function()
                if card.Parent then card.BackgroundColor3 = old end
            end)
        end

        local function findRole(role)
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and RoleLookup and RoleLookup(plr) == role then
                        return plr
                    end
                end
            end
        end

        local function topButton(y, text, color, role)
            local card = glassCard(tp, 204, y, 270, 40, 12)
            label(card, text, 0, 0, 270, 40, 15, color, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
            local b = button(card, 0, 0, 270, 40)
            pressFx(b, 0.96)
            connect(b.MouseButton1Click, function()
                flash(card, tpTo(findRole(role)))
            end)
        end
        topButton(148, "วาปไปนักฆ่า", Color3.fromRGB(255, 80, 80), "Murderer")
        topButton(196, "วาปไปนายอำเภอ", Color3.fromRGB(90, 140, 255), "Sheriff")

        ---------- ดีดนักฆ่า: ชนครั้งเดียวลอยเลย แล้วกลับที่เดิมและปิดสวิตช์เอง ----------
        do
            local ONC = Color3.fromRGB(235, 60, 60)
            local card = glassCard(tp, 498, 148, 280, 40, 12)
            label(card, "ดีดนักฆ่า", 16, 0, 200, 40, 14, C.Text, Enum.Font.GothamMedium)
            local Fling = { Conn = nil, Home = nil, Start = nil, StartPos = nil, Saved = {} }
            local tog

            local function setHeavy(ch, on)
                if on then
                    for _, d in ipairs(ch:GetDescendants()) do
                        if d:IsA("BasePart") and Fling.Saved[d] == nil then
                            Fling.Saved[d] = d.CustomPhysicalProperties or false
                            d.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0, 1, 100)
                        end
                    end
                else
                    for d, v in pairs(Fling.Saved) do
                        if d.Parent then d.CustomPhysicalProperties = v or nil end
                        Fling.Saved[d] = nil
                    end
                end
            end
            local function goHome()
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if ch then setHeavy(ch, false) end
                if hum then hum.PlatformStand = false end
                if root then
                    root.AssemblyAngularVelocity = Vector3.zero
                    root.AssemblyLinearVelocity = Vector3.zero
                    if Fling.Home then root.CFrame = Fling.Home end
                end
            end
            local function stop()
                if Fling.Conn then Fling.Conn:Disconnect() Fling.Conn = nil end
                if Fling.Conn2 then Fling.Conn2:Disconnect() Fling.Conn2 = nil end
                if Fling.Conn3 then Fling.Conn3:Disconnect() Fling.Conn3 = nil end
                DragonFlingActive = false
                goHome()
                Fling.Home, Fling.Start, Fling.StartPos = nil, nil, nil
            end
            WarpFlingRestore = stop

            local function findTarget()
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then
                        local th = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                        if th and th.Health > 0 and RoleLookup and RoleLookup(plr) == "Murderer" then
                            return plr.Character:FindFirstChild("HumanoidRootPart")
                        end
                    end
                end
            end

            local tick = 0
            local function finish()
                stop()
                if tog and tog.Get() then tog.Set(false) end
            end
            local function step()
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if not (root and hum) or hum.Health <= 0 then return end
                local tr = findTarget()
                if not tr then return end
                local now = os.clock()
                if not Fling.Start then
                    Fling.Home, Fling.Start, Fling.StartPos = root.CFrame, now, tr.Position
                    setHeavy(ch, true)
                    DragonFlingActive = true          -- พักกันโปรดีดชั่วคราว ไม่งั้นมันปิดการชนกับเป้าหมาย
                    pcall(AFRestore)
                end
                -- ลอยไปไกลแล้ว หรือครบเวลา -> จบ กลับที่เดิม ปิดสวิตช์ (ครั้งเดียว)
                if (tr.Position - Fling.StartPos).Magnitude > 50 or now - Fling.Start > 3 then
                    local _mv = (tr.Position - Fling.StartPos).Magnitude
                    DragonDebug(string.format("จบ: %s\nเป้าขยับไป %.1f studs ใน %.2fs\nความเร็วเป้า %.1f", _mv > 50 and "ดีดสำเร็จ" or "หมดเวลา ไม่ลอย", _mv, now - Fling.Start, tr.AssemblyLinearVelocity.Magnitude))
                    finish()
                    return
                end
                tick += 1
                if tick % 3 == 0 then
                    local _T = os.clock() - Fling.Start
                    DragonDebug(string.format("ดีด: t=%.2fs\nระยะห่างเรา-เป้า=%.1f\nความเร็วเป้า=%.1f (Y %.1f)\nเป้าขยับจากจุดเริ่ม=%.1f / 50",
                        _T, (root.Position - tr.Position).Magnitude, tr.AssemblyLinearVelocity.Magnitude,
                        tr.AssemblyLinearVelocity.Y, (tr.Position - Fling.StartPos).Magnitude))
                end
                hum.PlatformStand = true
                -- แกว่งตัวเราทะลุตัวเป้าหมายไปมา + หมุนแรง (ไม่ใส่ความเร็วพุ่ง ไม่งั้นตัวเราจะลอยเอง)
                local a = tick * 1.9
                root.CFrame = (tr.CFrame + DragonLead(tr, tick)) * CFrame.new(math.sin(a) * 1.5, math.cos(a * 0.7) * 1.2, math.cos(a) * 1.5)
                root.AssemblyAngularVelocity = Vector3.new(0, 1e5, 0)
                root.AssemblyLinearVelocity = Vector3.zero
                -- ให้ชนติดแน่ๆ: เปิดการชนของทั้งตัวเราและตัวเป้าหมายทุกเฟรม + ปลุกฟิสิกส์ไม่ให้หลับ
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("BasePart") then d.CanCollide = true end
                end
                local tch = tr.Parent
                if tch then
                    for _, d in ipairs(tch:GetChildren()) do
                        if d:IsA("BasePart") then d.CanCollide = true end
                    end
                end
            end

            tog = makeToggle(card, 224, 9, false, function(v)
                if v then
                    if Fling.Conn then return end
                    Fling.Start = nil
                    -- ก่อนฟิสิกส์ของเฟรม: วาปเข้าชนทันที
                    Fling.Conn = connect(RunService.Stepped, step)
                    Fling.Conn2 = connect(RunService.Heartbeat, step)
                    Fling.Conn3 = connect(RunService.RenderStepped, step)
                else
                    stop()
                end
            end, ONC)
        end

        ---------- ดีดนายอำเภอ: ชนครั้งเดียวลอยเลย แล้วกลับที่เดิมและปิดสวิตช์เอง ----------
        do
            local ONC = Color3.fromRGB(60, 130, 255)
            local card = glassCard(tp, 498, 196, 280, 40, 12)
            label(card, "ดีดนายอำเภอ", 16, 0, 200, 40, 14, C.Text, Enum.Font.GothamMedium)
            local Fling = { Conn = nil, Home = nil, Start = nil, StartPos = nil, Saved = {} }
            local tog

            local function setHeavy(ch, on)
                if on then
                    for _, d in ipairs(ch:GetDescendants()) do
                        if d:IsA("BasePart") and Fling.Saved[d] == nil then
                            Fling.Saved[d] = d.CustomPhysicalProperties or false
                            d.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0, 1, 100)
                        end
                    end
                else
                    for d, v in pairs(Fling.Saved) do
                        if d.Parent then d.CustomPhysicalProperties = v or nil end
                        Fling.Saved[d] = nil
                    end
                end
            end
            local function goHome()
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if ch then setHeavy(ch, false) end
                if hum then hum.PlatformStand = false end
                if root then
                    root.AssemblyAngularVelocity = Vector3.zero
                    root.AssemblyLinearVelocity = Vector3.zero
                    if Fling.Home then root.CFrame = Fling.Home end
                end
            end
            local function stop()
                if Fling.Conn then Fling.Conn:Disconnect() Fling.Conn = nil end
                if Fling.Conn2 then Fling.Conn2:Disconnect() Fling.Conn2 = nil end
                if Fling.Conn3 then Fling.Conn3:Disconnect() Fling.Conn3 = nil end
                DragonFlingActive = false
                goHome()
                Fling.Home, Fling.Start, Fling.StartPos = nil, nil, nil
            end
            WarpFlingSheriffRestore = stop

            local function findTarget()
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then
                        local th = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                        if th and th.Health > 0 and RoleLookup and RoleLookup(plr) == "Sheriff" then
                            return plr.Character:FindFirstChild("HumanoidRootPart")
                        end
                    end
                end
            end

            local tick = 0
            local function finish()
                stop()
                if tog and tog.Get() then tog.Set(false) end
            end
            local function step()
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if not (root and hum) or hum.Health <= 0 then return end
                local tr = findTarget()
                if not tr then return end
                local now = os.clock()
                if not Fling.Start then
                    Fling.Home, Fling.Start, Fling.StartPos = root.CFrame, now, tr.Position
                    setHeavy(ch, true)
                    DragonFlingActive = true          -- พักกันโปรดีดชั่วคราว ไม่งั้นมันปิดการชนกับเป้าหมาย
                    pcall(AFRestore)
                end
                -- ลอยไปไกลแล้ว หรือครบเวลา -> จบ กลับที่เดิม ปิดสวิตช์ (ครั้งเดียว)
                if (tr.Position - Fling.StartPos).Magnitude > 50 or now - Fling.Start > 3 then
                    local _mv = (tr.Position - Fling.StartPos).Magnitude
                    DragonDebug(string.format("จบ: %s\nเป้าขยับไป %.1f studs ใน %.2fs\nความเร็วเป้า %.1f", _mv > 50 and "ดีดสำเร็จ" or "หมดเวลา ไม่ลอย", _mv, now - Fling.Start, tr.AssemblyLinearVelocity.Magnitude))
                    finish()
                    return
                end
                tick += 1
                if tick % 3 == 0 then
                    local _T = os.clock() - Fling.Start
                    DragonDebug(string.format("ดีด: t=%.2fs\nระยะห่างเรา-เป้า=%.1f\nความเร็วเป้า=%.1f (Y %.1f)\nเป้าขยับจากจุดเริ่ม=%.1f / 50",
                        _T, (root.Position - tr.Position).Magnitude, tr.AssemblyLinearVelocity.Magnitude,
                        tr.AssemblyLinearVelocity.Y, (tr.Position - Fling.StartPos).Magnitude))
                end
                hum.PlatformStand = true
                -- แกว่งตัวเราทะลุตัวเป้าหมายไปมา + หมุนแรง (ไม่ใส่ความเร็วพุ่ง ไม่งั้นตัวเราจะลอยเอง)
                local a = tick * 1.9
                root.CFrame = (tr.CFrame + DragonLead(tr, tick)) * CFrame.new(math.sin(a) * 1.5, math.cos(a * 0.7) * 1.2, math.cos(a) * 1.5)
                root.AssemblyAngularVelocity = Vector3.new(0, 1e5, 0)
                root.AssemblyLinearVelocity = Vector3.zero
                -- ให้ชนติดแน่ๆ: เปิดการชนของทั้งตัวเราและตัวเป้าหมายทุกเฟรม + ปลุกฟิสิกส์ไม่ให้หลับ
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("BasePart") then d.CanCollide = true end
                end
                local tch = tr.Parent
                if tch then
                    for _, d in ipairs(tch:GetChildren()) do
                        if d:IsA("BasePart") then d.CanCollide = true end
                    end
                end
            end

            tog = makeToggle(card, 224, 9, false, function(v)
                if v then
                    if Fling.Conn then return end
                    Fling.Start = nil
                    -- ก่อนฟิสิกส์ของเฟรม: วาปเข้าชนทันที
                    Fling.Conn = connect(RunService.Stepped, step)
                    Fling.Conn2 = connect(RunService.Heartbeat, step)
                    Fling.Conn3 = connect(RunService.RenderStepped, step)
                else
                    stop()
                end
            end, ONC)
        end

        -- เส้นแบ่งกลาง
        new("Frame", {
            Position = UDim2.fromOffset(486, 148), Size = UDim2.fromOffset(1, 368),
            BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = tp,
        })

        -- รายชื่อผู้เล่น: กดแถวเพื่อวาปไปหา
        local list = new("ScrollingFrame", {
            Position = UDim2.fromOffset(204, 244), Size = UDim2.fromOffset(270, 272),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            ScrollBarImageColor3 = WHITE, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = tp,
        }, {
            new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
        })

        local function rebuild()
            for _, c in ipairs(list:GetChildren()) do
                if c:IsA("TextButton") then c:Destroy() end
            end
            local plrs = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then table.insert(plrs, plr) end
            end
            table.sort(plrs, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
            for i, plr in ipairs(plrs) do
                local row = new("TextButton", {
                    Text = "", AutoButtonColor = false, Size = UDim2.new(1, -8, 0, 40),
                    BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
                    BorderSizePixel = 0, LayoutOrder = i, Parent = list,
                }, { corner(8) })
                label(row, plr.DisplayName, 14, 0, 190, 40, 15, C.Text, Enum.Font.GothamMedium)
                new("TextLabel", {
                    Text = "👆", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                    Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, TextSize = 20,
                    TextColor3 = C.Text, Font = Enum.Font.GothamMedium, Parent = row,
                })
                row.MouseButton1Click:Connect(function()
                    local ok = tpTo(plr)
                    row.BackgroundTransparency = 0.2
                    if not ok then row.BackgroundColor3 = Color3.fromRGB(120, 30, 30) end
                    task.delay(0.25, function()
                        if row.Parent then
                            row.BackgroundTransparency = 0.5
                            row.BackgroundColor3 = Color3.new(0, 0, 0)
                        end
                    end)
                end)
            end
        end
        rebuild()
        connect(Players.PlayerAdded, function() task.defer(rebuild) end)
        connect(Players.PlayerRemoving, function() task.defer(rebuild) end)

    end

    ---------- แท็บ นายอำเภอ ----------
    tabPages[4] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local tp = tabPages[4]

        ---------- การ์ด วาปเก็บปืนอัตโนมัติ ----------
        -- เปิดไว้ พอนายอำเภอตายแล้วปืนตก (GunDrop) จะวาปไปเก็บทันที
        local acard = glassCard(tp, 204, 148, 280, 84, 14)
        label(acard, "วาปเก็บปืน", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(acard, "เก็บปืนทันทีที่นายอำเภอตาย", 16, 46, 205, 24, 13, C.Text, Enum.Font.GothamMedium)

        local AutoGun = { Enabled = false, Busy = false, Cool = 0 }
        local fti = (getgenv and getgenv().firetouchinterest)
            or (typeof(firetouchinterest) == "function" and firetouchinterest) or nil

        local function hasTool(name)
            local ch = LocalPlayer.Character
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            return (ch and ch:FindFirstChild(name)) or (bp and bp:FindFirstChild(name)) or nil
        end

        local function dropPart(drop)
            if drop:IsA("BasePart") then return drop end
            return drop:FindFirstChildWhichIsA("BasePart", true)
        end

        local function grabGun(drop)
            if AutoGun.Busy or not AutoGun.Enabled then return end
            if os.clock() < AutoGun.Cool then return end
            AutoGun.Busy = true
            task.spawn(function()
                local t0 = os.clock()
                while AutoGun.Enabled and drop.Parent and os.clock() - t0 < 3 do
                    local ch = LocalPlayer.Character
                    local root = ch and ch:FindFirstChild("HumanoidRootPart")
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local part = dropPart(drop)
                    -- ตายแล้ว / เป็นนักฆ่า (เก็บปืนไม่ได้) / มีปืนอยู่แล้ว -> ไม่ต้องทำ
                    if not (root and hum and part) or hum.Health <= 0
                        or hasTool("Knife") or hasTool("Gun") then
                        break
                    end
                    root.CFrame = part.CFrame
                    root.AssemblyLinearVelocity = Vector3.zero
                    if fti then
                        pcall(function()
                            fti(root, part, 0)
                            fti(root, part, 1)
                        end)
                    end
                    RunService.Heartbeat:Wait()
                end
                -- ถ้าเก็บไม่สำเร็จ พัก 1 วิก่อนลองใหม่ จะได้ไม่วาปรัว ๆ
                if drop.Parent then AutoGun.Cool = os.clock() + 1 end
                AutoGun.Busy = false
            end)
        end

        -- ทันทีที่ GunDrop โผล่ในแมพ (ไวสุด)
        connect(workspace.DescendantAdded, function(d)
            if AutoGun.Enabled and d.Name == "GunDrop" then
                task.defer(grabGun, d)
            end
        end)

        -- สำรอง: เช็คทุก 0.1 วิ เผื่อปืนตกอยู่ก่อนเปิดสวิตช์
        local aacc = 0
        connect(RunService.Heartbeat, function(dt)
            if not AutoGun.Enabled or AutoGun.Busy then return end
            aacc += dt
            if aacc < 0.1 then return end
            aacc = 0
            local drop = workspace:FindFirstChild("GunDrop", true)
            if drop then grabGun(drop) end
        end)

        makeToggle(acard, 224, 47, false, function(v)
            AutoGun.Enabled = v
        end)

        ---------- การ์ด ยิงนักฆ่าอัตโนมัติ ----------
        -- ต้องมีปืนอยู่ในตัว: วาปไปข้างหลังนักฆ่า -> ยิงนัดเดียวที่กลางตัว -> วาปกลับที่เดิม
        local scard = glassCard(tp, 204, 244, 280, 84, 14)
        label(scard, "ยิงนักฆ่า", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(scard, "วาปไปข้างหลังแล้วยิงอัตโนมัติ", 16, 46, 205, 24, 13, C.Text, Enum.Font.GothamMedium)

        local AutoShoot = { Enabled = false, Busy = false, Cool = 0, Home = nil }

        local function findMurderer()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local ch = plr.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 and RoleLookup and RoleLookup(plr) == "Murderer" then
                        return hrp
                    end
                end
            end
        end

        -- ค่าปิง (วิ) ใช้คำนวณว่านักฆ่าจะเคลื่อนไปถึงไหนตอนกระสุนถึงเซิร์ฟเวอร์
        local Stats = game:GetService("Stats")
        local function pingSec()
            local ok, v = pcall(function()
                return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            return (ok and v) and v / 1000 or 0.1
        end

        -- ระยะที่ลองยืนห่างนักฆ่า (ไกลก่อน ถ้ามีกำแพงขวางค่อยขยับเข้ามา)
        -- ยิ่งไกลยิ่งปลอดภัยจากมีด แต่ต้องเห็นกันชัด ๆ
        local SHOOT_DISTS = { 22, 14, 9 }
        local HRP_H = 3            -- ความสูงของ HumanoidRootPart จากพื้นตอนยืน

        local function floorBelow(pos, rp)
            local r = workspace:Raycast(pos + Vector3.new(0, 5, 0), Vector3.new(0, -80, 0), rp)
            return r and r.Position
        end

        -- เลือกจุดยืนบนพื้นรอบ "จุดบนพื้นใต้ตัวนักฆ่า" (ไม่ใช้ตำแหน่งกลางอากาศตอนเขากระโดด)
        local function pickSpot(target, mdir, rp)
            local tpos = target.Position
            local fl = floorBelow(tpos, rp)
            local mpos = Vector3.new(tpos.X, (fl and fl.Y or tpos.Y - HRP_H) + HRP_H, tpos.Z)
            local right = mdir:Cross(Vector3.yAxis)
            right = right.Magnitude > 0.01 and right.Unit or Vector3.xAxis
            local cands = { -mdir, (-mdir + right).Unit, (-mdir - right).Unit, right, -right, mdir }
            for _, dist in ipairs(SHOOT_DISTS) do
                for _, d in ipairs(cands) do
                    local xz = mpos + d * dist
                    local f = floorBelow(xz, rp)
                    if f then
                        local spot = Vector3.new(xz.X, f.Y + HRP_H, xz.Z)
                        if not workspace:Raycast(spot, mpos - spot, rp) then
                            return spot, mpos
                        end
                    end
                end
            end
        end

        -- ทำนายว่าตอนกระสุนถึงเซิร์ฟเวอร์ นักฆ่าจะอยู่ตรงไหน
        -- แนวราบ: ตามความเร็ว  แนวดิ่ง: ถ้าลอยอยู่ใช้สมการกระโดด (แรงโน้มถ่วง) แล้วไม่ให้ต่ำกว่าพื้น
        local function predictAim(target, mh, vel, lead, rp)
            local pos = target.Position
            local px, pz = pos.X + vel.X * lead, pos.Z + vel.Z * lead
            local py = pos.Y
            if mh.FloorMaterial == Enum.Material.Air then
                py = pos.Y + vel.Y * lead - 0.5 * workspace.Gravity * lead * lead
            end
            local fl = floorBelow(Vector3.new(px, math.max(pos.Y, py), pz), rp)
            if fl then py = math.max(py, fl.Y + HRP_H) end
            return Vector3.new(px, py, pz)
        end

        local FLEE_DISTS = { 110, 80, 55 }   -- ระยะที่วาปหนีเมื่อยิงพลาด

        -- หาจุดบนพื้นไกล ๆ จากนักฆ่าเพื่อหนี (ลองหลายทิศ ไกลสุดก่อน)
        local function fleeSpot(from, rp)
            local base = math.random() * math.pi * 2
            for _, dist in ipairs(FLEE_DISTS) do
                for i = 0, 7 do
                    local a = base + i * math.pi / 4
                    local xz = from + Vector3.new(math.cos(a), 0, math.sin(a)) * dist
                    local f = floorBelow(xz, rp)
                    if f then return Vector3.new(xz.X, f.Y + HRP_H, xz.Z) end
                end
            end
        end

        -- กลับจุดเดิมที่ยืนก่อนเริ่มยิง
        local function returnHome(root)
            if AutoShoot.Home then
                root.CFrame = AutoShoot.Home
                root.AssemblyLinearVelocity = Vector3.zero
                AutoShoot.Home = nil
            end
        end

        -- คืนค่า "hit" = นักฆ่าตาย / "miss" = ยิงแล้วไม่ตาย (หนีไปแล้ว) / "skip" = ยังไม่ได้ยิง
        local function shootOnce()
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum) or hum.Health <= 0 then AutoShoot.Home = nil return "skip" end
            local gun = hasTool("Gun")
            local target = findMurderer()
            if not (gun and target) then returnHome(root) return "skip" end
            local mch = target.Parent
            local mh = mch and mch:FindFirstChildOfClass("Humanoid")
            if not mh then return "skip" end

            -- หยิบปืนขึ้นมือถ้ายังอยู่ในกระเป๋า
            if gun.Parent ~= ch then
                hum:EquipTool(gun)
                local t0 = os.clock()
                while gun.Parent ~= ch and os.clock() - t0 < 0.5 do
                    RunService.Heartbeat:Wait()
                end
                if gun.Parent ~= ch then return "skip" end
            end
            local shoot = gun:FindFirstChild("Shoot")
            if not shoot then return "skip" end

            -- จำจุดเดิมไว้ครั้งแรกครั้งเดียว (ยิงพลาดแล้ววนยิงใหม่ก็ยังกลับจุดเดิมได้)
            local home = AutoShoot.Home or root.CFrame
            AutoShoot.Home = home
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            rp.FilterDescendantsInstances = { ch, mch }

            local function alive()
                return AutoShoot.Enabled and target.Parent and mh.Health > 0 and hum.Health > 0
            end

            local fired, moved = false, false
            repeat
                if not alive() then break end

                -- 1) วาปครั้งเดียวไปยืนบนพื้นห่างนักฆ่า แล้วยืนนิ่ง
                local v0 = target.AssemblyLinearVelocity
                local mdir = Vector3.new(v0.X, 0, v0.Z)
                if mdir.Magnitude < 1 then
                    mdir = Vector3.new(target.CFrame.LookVector.X, 0, target.CFrame.LookVector.Z)
                end
                mdir = mdir.Magnitude > 0.01 and mdir.Unit or Vector3.zAxis
                local spot, mpos = pickSpot(target, mdir, rp)
                if not spot then break end
                root.CFrame = CFrame.lookAt(spot, Vector3.new(mpos.X, spot.Y, mpos.Z))
                root.AssemblyLinearVelocity = Vector3.zero
                moved = true

                -- 2) รอให้ตำแหน่งใหม่ของเราไปถึงเซิร์ฟเวอร์ (ไม่ขยับตัว) พร้อมวัดความเร็วนักฆ่าเอง
                local ping = pingSec()
                local settle = math.clamp(ping * 1.5 + 0.12, 0.2, 0.6)
                local lastPos, lastT = target.Position, os.clock()
                local vel = Vector3.zero
                local velOld, tOld, accel = Vector3.zero, os.clock(), 0
                local function sample()
                    local now = os.clock()
                    local dt = now - lastT
                    if dt > 0 then
                        local inst = (target.Position - lastPos) / dt
                        vel = vel:Lerp(inst, 0.5)           -- เฉลี่ยให้นิ่งขึ้น
                        lastPos, lastT = target.Position, now
                    end
                    -- วัดว่านักฆ่าเปลี่ยนทิศ/ความเร็วอยู่ไหม (ทุก ~0.12 วิ)
                    if now - tOld >= 0.12 then
                        accel = (vel - velOld).Magnitude
                        velOld, tOld = vel, now
                    end
                end
                local t0 = os.clock()
                while os.clock() - t0 < settle and alive() do
                    root.AssemblyLinearVelocity = Vector3.zero
                    RunService.Heartbeat:Wait()
                    sample()
                end

                -- 3) รอจังหวะที่ยิงง่ายสุด: ความเร็วนิ่ง (ไม่หักเลี้ยว) และอยู่บนพื้น/ใกล้จุดสูงสุดของการกระโดด
                --    รอได้ไม่เกิน 1.2 วิ ถ้าหมดเวลาก็ยิงเลย
                local lead = math.clamp(ping + 0.1, 0.1, 0.35)
                local tw = os.clock()
                while alive() and os.clock() - tw < 1.2 do
                    root.AssemblyLinearVelocity = Vector3.zero
                    sample()
                    local airborne = mh.FloorMaterial == Enum.Material.Air
                    local late = os.clock() - tw > 0.9
                    local steady = accel < 12
                    local ready = late or (steady and ((not airborne) or math.abs(vel.Y) < 22))
                    if ready then
                        -- ถ้านักฆ่ายืนนิ่งจริง ๆ ไม่ต้องเผื่อล่วงหน้า (กันค่าสั่นเล็ก ๆ)
                        local v = vel
                        if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then v = Vector3.new(0, v.Y, 0) end
                        local aim = predictAim(target, mh, v, lead, rp)
                        local att = root:FindFirstChild("GunRaycastAttachment")
                        local origin = att and att.WorldCFrame
                        if origin and not workspace:Raycast(origin.Position, aim - origin.Position, rp) then
                            -- รูปแบบเดียวกับที่ตัวปืนส่งเอง: (จุดกำเนิดกระสุน, จุดเป้า)
                            shoot:FireServer(origin, CFrame.new(aim))
                            fired = true
                            print(string.format(
                                "[Dragon] ยิงนักฆ่า ระยะ %.1f ปิง %.0fms ลอย=%s vy=%.0f",
                                (origin.Position - aim).Magnitude, ping * 1000, tostring(airborne), vel.Y))
                            break
                        end
                    end
                    RunService.Heartbeat:Wait()
                end
            until true

            if fired then
                -- ยืนนิ่งรอผล (ต้องอยู่จนเซิร์ฟเวอร์ประมวลกระสุนเสร็จ ไม่งั้นนับว่ายิงจากที่ผิด)
                local window = pingSec() + 0.5
                local t1 = os.clock()
                local dead = false
                while os.clock() - t1 < window do
                    root.AssemblyLinearVelocity = Vector3.zero
                    if not target.Parent or mh.Health <= 0 then dead = true break end
                    RunService.Heartbeat:Wait()
                end
                if dead then
                    returnHome(root)                 -- ยิงโดน -> กลับจุดเดิม
                    return "hit"
                end
            end

            -- ยิงพลาด (หรือยืนยิงไม่ได้) -> วาปหนีไปไกล ๆ แล้วค่อยวนกลับมายิงใหม่
            if moved and hum.Health > 0 then
                local far = fleeSpot(target.Position, rp)
                if far then
                    root.CFrame = CFrame.new(far)
                    root.AssemblyLinearVelocity = Vector3.zero
                end
                return "miss"
            end
            return "skip"
        end

        LocalPlayer.CharacterAdded:Connect(function() AutoShoot.Home = nil end)

        local sacc = 0
        connect(RunService.Heartbeat, function(dt)
            if not AutoShoot.Enabled or AutoShoot.Busy then return end
            sacc += dt
            if sacc < 0.15 or os.clock() < AutoShoot.Cool then return end
            sacc = 0
            AutoShoot.Busy = true
            task.spawn(function()
                local ok, res = pcall(shootOnce)
                -- ยิงพลาดแล้วหนี: รอให้ห่างสักพักก่อนวาปกลับมายิงใหม่ / ยังไม่ได้ยิงให้เช็กใหม่เร็ว ๆ
                local cd = 0.3
                if ok and res == "hit" then cd = 1.0 elseif ok and res == "miss" then cd = 2.5 end
                AutoShoot.Cool = os.clock() + cd
                AutoShoot.Busy = false
            end)
        end)

        makeToggle(scard, 224, 47, false, function(v)
            AutoShoot.Enabled = v
            if not v then
                local ch = LocalPlayer.Character
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                if root then returnHome(root) else AutoShoot.Home = nil end
            end
        end)

        ---------- การ์ด ยิงนักฆ่าด้วยตัวเอง: ติ๊กแล้วมีปุ่มวงกลมแดงบนจอ กดเมื่อไหร่ก็ยิงนักฆ่าตอนนั้น ----------
        local mcard = glassCard(tp, 204, 340, 280, 168, 14)
        label(mcard, "ยิงนักฆ่าด้วยตัวเอง", 16, 12, 230, 24, 16, C.Text, Enum.Font.GothamBold)
        label(mcard, "ติ๊กแล้วมีปุ่มยิงบนจอ", 16, 46, 205, 24, 13, C.Text, Enum.Font.GothamMedium)

        local Manual = { On = false, Cool = 0, Btn = nil, Locked = false, Win = false }
        local Hist, HistTarget = {}, nil

        local function manualShoot()
            if os.clock() < Manual.Cool then return end
            Manual.Cool = os.clock() + 0.45
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum) or hum.Health <= 0 then return end
            local gun = hasTool("Gun")
            local target = findMurderer()
            if not (gun and target) then return end
            local mch = target.Parent
            local mh = mch and mch:FindFirstChildOfClass("Humanoid")
            if not mh then return end
            if gun.Parent ~= ch then
                hum:EquipTool(gun)
                local t0 = os.clock()
                while gun.Parent ~= ch and os.clock() - t0 < 0.5 do RunService.Heartbeat:Wait() end
                if gun.Parent ~= ch then return end
            end
            local shoot = gun:FindFirstChild("Shoot")
            if not shoot then return end
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            rp.FilterDescendantsInstances = { ch, mch }
            -- ความเร็วจริงจากตำแหน่งที่เก็บย้อนหลัง ~0.2 วิ (ความเร็วที่เกมให้ของคนอื่นไม่ค่อยเชื่อถือได้)
            local v = target.AssemblyLinearVelocity
            if HistTarget == target and #Hist >= 2 then
                local nowT = os.clock()
                local old = Hist[1]
                for _, h in ipairs(Hist) do
                    if nowT - h[1] <= 0.12 then old = h break end   -- หน้าต่างสั้น ตามการเลี้ยว/กระโดดทัน
                end
                local last = Hist[#Hist]
                local dt = last[1] - old[1]
                if dt > 0.04 then v = (last[2] - old[2]) / dt end
            end
            if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then v = Vector3.new(0, v.Y, 0) end
            local ping = pingSec()
            local lead = math.clamp(ping + 0.08, 0.1, 0.4)
            local aim = predictAim(target, mh, v, lead, rp)
            local att = root:FindFirstChild("GunRaycastAttachment")
            local origin = att and att.WorldCFrame or root.CFrame
            -- ตอนเรากำลังวิ่ง เซิร์ฟเวอร์เห็นเราช้ากว่าบนจอ: ถอยจุดกำเนิดกระสุนกลับไปที่ที่เซิร์ฟเวอร์เห็นเรา
            -- (ไม่งั้นกระสุนที่เซิร์ฟเวอร์คำนวณจะออกจากจุดที่เราเลยไปแล้ว หรือถูกมองว่ายิงจากที่ผิด)
            local rv = root.AssemblyLinearVelocity
            origin = origin - Vector3.new(rv.X, 0, rv.Z) * (ping * 0.9)
            -- ถ้ากลางตัวมีของบัง ลองเล็งหัว/ลำตัวส่วนอื่นที่มองเห็น
            if workspace:Raycast(origin.Position, aim - origin.Position, rp) then
                for _, nm in ipairs({ "Head", "UpperTorso", "Torso", "LowerTorso" }) do
                    local part = mch:FindFirstChild(nm)
                    if part then
                        local alt = aim + (part.Position - target.Position)
                        if not workspace:Raycast(origin.Position, alt - origin.Position, rp) then
                            aim = alt
                            break
                        end
                    end
                end
            end
            -- ยิงแพ้ชนะ: วาปกระสุนไปที่กลางอกนักฆ่า จุดยิงอยู่ชิดอกเขาแค่ 1 stud กระสุนเลยไม่ต้องผ่านอะไรและไม่มีเวลาบิน
            local wallInfo = ""
            if Manual.Win then
                local chest = mch:FindFirstChild("UpperTorso") or mch:FindFirstChild("Torso") or target
                aim = aim + (chest.Position - target.Position)     -- เล็งนำหน้าเหมือนเดิม แต่ย้ายจุดเล็งมาที่กลางอก
                local dir = aim - origin.Position
                dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.zAxis
                origin = CFrame.lookAt(aim - dir * 1.0, aim)
                wallInfo = "\nยิงแพ้ชนะ: กระสุนวาปเข้ากลางอก"
            end
            shoot:FireServer(origin, CFrame.new(aim))
            DragonDebug(string.format("ยิงเอง: ระยะ %.1f\nปิง %.0fms lead %.2fs\nเป้า v=%.1f | เรา v=%.1f",
                (origin.Position - aim).Magnitude, ping * 1000, lead,
                Vector3.new(v.X, 0, v.Z).Magnitude, Vector3.new(rv.X, 0, rv.Z).Magnitude) .. wallInfo)
        end

        local function makeManualButton()
            local b = new("Frame", {
                Name = "DragonShootBtn", Position = UDim2.new(1, -150, 0.5, 40), Size = UDim2.fromOffset(68, 68),
                BackgroundColor3 = Color3.fromRGB(225, 40, 40), BorderSizePixel = 0, ZIndex = 60, Parent = ScreenGui,
            }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
            -- ปืนน้ำเล็ก ๆ สีเขียว วาดด้วยกล่อง
            local function box(x, y, w, h)
                new("Frame", {
                    Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
                    BackgroundColor3 = Color3.fromRGB(70, 200, 80), BorderSizePixel = 0, ZIndex = 61, Parent = b,
                })
            end
            box(16, 24, 32, 10)   -- ลำกล้อง
            box(16, 32, 12, 8)    -- ตัวปืน
            box(20, 38, 8, 14)    -- ด้าม
            local btn = new("TextButton", {
                Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 65, Parent = b,
            })
            -- กดสั้น = ยิง / กดค้างแล้วลาก = ย้ายปุ่ม
            local dragging, moved, startPos, startInput
            connect(btn.InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, moved = true, false
                    startPos, startInput = b.Position, input.Position
                end
            end)
            connect(UserInputService.InputChanged, function(input)
                if not dragging then return end
                if input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch then
                    local d = input.Position - startInput
                    if d.Magnitude > 8 then moved = true end
                    if moved and not Manual.Locked then
                        b.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                            startPos.Y.Scale, startPos.Y.Offset + d.Y)
                    end
                end
            end)
            connect(UserInputService.InputEnded, function(input)
                if not dragging then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                    if not moved or Manual.Locked then task.spawn(function() pcall(manualShoot) end) end
                end
            end)
            return b
        end

        local function setManual(v)
            Manual.On = v
            if v then
                if not (Manual.Btn and Manual.Btn.Parent) then Manual.Btn = makeManualButton() end
                Manual.Btn.Visible = true
            elseif Manual.Btn then
                Manual.Btn.Visible = false
            end
        end
        ManualShootRestore = function()
            if Manual.Btn then Manual.Btn:Destroy() Manual.Btn = nil end
        end

        -- เก็บตำแหน่งนักฆ่าย้อนหลังไว้คำนวณความเร็ว (ใช้ตอนกดยิง)
        connect(RunService.Heartbeat, function()
            local t = findMurderer()
            if t ~= HistTarget then Hist, HistTarget = {}, t end
            if not t then return end
            local nowT = os.clock()
            table.insert(Hist, { nowT, t.Position })
            while #Hist > 2 and nowT - Hist[1][1] > 0.5 do table.remove(Hist, 1) end
        end)

        -- ช่องติ๊ก
        local box = new("Frame", {
            Position = UDim2.fromOffset(234, 46), Size = UDim2.fromOffset(28, 28),
            BackgroundColor3 = Color3.fromRGB(40, 40, 44), BorderSizePixel = 0, Parent = mcard,
        }, { corner(8), new("UIStroke", { Color = Color3.fromRGB(190, 190, 190), Thickness = 1.5 }) })
        local tick = label(box, "✓", 0, 0, 28, 28, 20, Color3.new(1, 1, 1), Enum.Font.GothamBold,
            Enum.TextXAlignment.Center)
        tick.Visible = false
        local boxBtn = button(box, 0, 0, 28, 28)
        connect(boxBtn.MouseButton1Click, function()
            local v = not Manual.On
            tick.Visible = v
            box.BackgroundColor3 = v and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(40, 40, 44)
            setManual(v)
        end)

        -- ช่องติ๊ก ล็อกปุ่ม: ติ๊ก = ลากปุ่มไม่ได้ (กดยิงได้อย่างเดียว) / เอาติ๊กออก = ลากย้ายได้
        label(mcard, "ล็อกตำแหน่งปุ่ม", 16, 88, 205, 24, 13, C.Text, Enum.Font.GothamMedium)
        local lbox = new("Frame", {
            Position = UDim2.fromOffset(234, 86), Size = UDim2.fromOffset(28, 28),
            BackgroundColor3 = Color3.fromRGB(40, 40, 44), BorderSizePixel = 0, Parent = mcard,
        }, { corner(8), new("UIStroke", { Color = Color3.fromRGB(190, 190, 190), Thickness = 1.5 }) })
        local ltick = label(lbox, "✓", 0, 0, 28, 28, 20, Color3.new(1, 1, 1), Enum.Font.GothamBold,
            Enum.TextXAlignment.Center)
        ltick.Visible = false
        local lbtn = button(lbox, 0, 0, 28, 28)
        connect(lbtn.MouseButton1Click, function()
            Manual.Locked = not Manual.Locked
            ltick.Visible = Manual.Locked
            lbox.BackgroundColor3 = Manual.Locked and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(40, 40, 44)
        end)

        -- ช่องติ๊ก ยิงแพ้ชนะ: กดยิงแล้วกระสุนวาปไปที่กลางอกนักฆ่า
        label(mcard, "ยิงแพ้ชนะ", 16, 128, 205, 24, 13, C.Text, Enum.Font.GothamMedium)
        local wbox = new("Frame", {
            Position = UDim2.fromOffset(234, 126), Size = UDim2.fromOffset(28, 28),
            BackgroundColor3 = Color3.fromRGB(40, 40, 44), BorderSizePixel = 0, Parent = mcard,
        }, { corner(8), new("UIStroke", { Color = Color3.fromRGB(190, 190, 190), Thickness = 1.5 }) })
        local wtick = label(wbox, "✓", 0, 0, 28, 28, 20, Color3.new(1, 1, 1), Enum.Font.GothamBold,
            Enum.TextXAlignment.Center)
        wtick.Visible = false
        local wbtn = button(wbox, 0, 0, 28, 28)
        connect(wbtn.MouseButton1Click, function()
            Manual.Win = not Manual.Win
            wtick.Visible = Manual.Win
            wbox.BackgroundColor3 = Manual.Win and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(40, 40, 44)
        end)
    end

    ---------- แท็บ นักฆ่า ----------
    tabPages[5] = new("Frame", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1, Visible = false, Parent = p,
    })
    do
        local tp = tabPages[5]

        ---------- การ์ด ฆ่าทุกคน ----------
        -- ต้องมีมีดในตัว (เป็นนักฆ่า): วาปไปติดหลังผู้รอดทีละคน แล้วฟันอัตโนมัติจนครบ
        -- หมายเหตุ: ดึงตัวผู้เล่นคนอื่นมารวมที่หน้าเราไม่ได้ (ตำแหน่งตัวละครคนอื่นเซิร์ฟเวอร์เป็นคนคุม)
        -- เลยใช้วิธีให้ "เรา" วาปไปหาแต่ละคนแทน
        local kcard = glassCard(tp, 204, 148, 280, 84, 14)
        label(kcard, "ฆ่าทุกคน", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
        label(kcard, "วาปไปฟันผู้รอดทีละคนอัตโนมัติ", 16, 46, 205, 24, 13, C.Text, Enum.Font.GothamMedium)

        local KillAll = { Enabled = false, Busy = false, Home = nil }
        local STAB_GAP = 0.85      -- ระยะห่างระหว่างการฟันแต่ละครั้ง (วิ) ตามที่มีดในเกมกำหนด

        local function getKnife()
            local ch = LocalPlayer.Character
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            return (ch and ch:FindFirstChild("Knife")) or (bp and bp:FindFirstChild("Knife")) or nil
        end

        local function aliveTargets()
            local list = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local ch = plr.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 and not ch:FindFirstChildOfClass("ForceField") then
                        table.insert(list, plr)
                    end
                end
            end
            return list
        end

        -- ฟันคนเดียวจนตาย (หรือหมดเวลา 2.5 วิ)
        local function killOne(root, hum, knife, victim, isOn)
            isOn = isOn or function() return KillAll.Enabled end
            local ev = knife:FindFirstChild("Events")
            local stab = ev and ev:FindFirstChild("KnifeStabbed")
            local touch = ev and ev:FindFirstChild("HandleTouched")
            local vch = victim.Character
            local vh = vch and vch:FindFirstChildOfClass("Humanoid")
            local vr = vch and vch:FindFirstChild("HumanoidRootPart")
            if not (stab and touch and vh and vr) then return end

            local t0, lastStab, iter = os.clock(), -math.huge, 0
            while isOn() and vh.Health > 0 and vr.Parent and hum.Health > 0
                and os.clock() - t0 < 2.5 do
                iter += 1
                -- ติดหลังเป้าหมาย หันหน้าเข้าหา
                local pos = vr.Position - vr.CFrame.LookVector * 2.5
                root.CFrame = CFrame.lookAt(pos, vr.Position)
                root.AssemblyLinearVelocity = Vector3.zero
                if iter >= 2 then           -- รอ 1 เฟรมให้ตำแหน่งเราไปถึงเซิร์ฟเวอร์ก่อน
                    if os.clock() - lastStab >= STAB_GAP then
                        lastStab = os.clock()
                        stab:FireServer()
                    end
                    -- มีดโดนตัวเป้าหมายระหว่างที่กำลังฟัน (เหมือนที่เกมส่งตอน Handle.Touched)
                    if os.clock() - lastStab < 0.8 then
                        touch:FireServer(vr)
                    end
                end
                RunService.Heartbeat:Wait()
            end
        end

        local function sweep()
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local knife = getKnife()
            if not (root and hum and knife) or hum.Health <= 0 then
                KillAll.Home = nil
                return
            end
            local targets = aliveTargets()
            if #targets == 0 then
                -- ฆ่าครบแล้ว กลับที่เดิม
                if KillAll.Home then
                    root.CFrame = KillAll.Home
                    root.AssemblyLinearVelocity = Vector3.zero
                    KillAll.Home = nil
                end
                return
            end
            KillAll.Home = KillAll.Home or root.CFrame
            if knife.Parent ~= ch then
                hum:EquipTool(knife)
                local t0 = os.clock()
                while knife.Parent ~= ch and os.clock() - t0 < 0.5 do
                    RunService.Heartbeat:Wait()
                end
                if knife.Parent ~= ch then return end
            end
            for _, plr in ipairs(targets) do
                if not KillAll.Enabled then break end
                killOne(root, hum, knife, plr)
            end
        end

        local kacc = 0
        connect(RunService.Heartbeat, function(dt)
            if not KillAll.Enabled or KillAll.Busy then return end
            kacc += dt
            if kacc < 0.2 then return end
            kacc = 0
            KillAll.Busy = true
            task.spawn(function()
                pcall(sweep)
                KillAll.Busy = false
            end)
        end)

        makeToggle(kcard, 224, 47, false, function(v)
            KillAll.Enabled = v
            if not v then KillAll.Home = nil end
        end)

        ---------- การ์ด ฆ่าผู้เล่นที่อยู่คนเดียว ----------
        -- หาผู้รอดที่อยู่ไกลจากคนอื่น (หรือเหลือคนเดียว) วาปไปฟัน แล้ววาปกลับที่เดิมทุกครั้ง
        local lcard = glassCard(tp, 204, 244, 280, 84, 14)
        label(lcard, "ฆ่าผู้เล่นที่อยู่คนเดียว", 16, 12, 250, 24, 16, C.Text, Enum.Font.GothamBold)
        label(lcard, "วาปไปฟันคนที่อยู่ไกลเพื่อน แล้วกลับที่เดิม", 16, 46, 205, 24, 13, C.Text, Enum.Font.GothamMedium)

        local Loner = { Enabled = false, Busy = false, Skip = {} }
        local LONER_DIST = 35      -- ห่างจากผู้รอดคนอื่นเกินกี่ studs ถึงนับว่า "อยู่คนเดียว"

        -- เลือกคนที่โดดเดี่ยวที่สุด (ไกลจากคนอื่นมากสุด)
        local function pickLoner()
            local alive = aliveTargets()
            local best, bestD
            for _, plr in ipairs(alive) do
                local skipUntil = Loner.Skip[plr]
                if not (skipUntil and os.clock() < skipUntil) then
                    local pos = plr.Character.HumanoidRootPart.Position
                    local nearest = math.huge          -- เหลือคนเดียว = โดดเดี่ยวเต็มที่
                    for _, o in ipairs(alive) do
                        if o ~= plr then
                            local d = (o.Character.HumanoidRootPart.Position - pos).Magnitude
                            if d < nearest then nearest = d end
                        end
                    end
                    if nearest >= LONER_DIST and (not bestD or nearest > bestD) then
                        best, bestD = plr, nearest
                    end
                end
            end
            return best
        end

        local function lonerSweep()
            if KillAll.Enabled then return end          -- โหมดฆ่าทุกคนทำงานอยู่ ไม่ให้ตีกัน
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local knife = getKnife()
            if not (root and hum and knife) or hum.Health <= 0 then return end
            local victim = pickLoner()
            if not victim then return end

            if knife.Parent ~= ch then
                hum:EquipTool(knife)
                local t0 = os.clock()
                while knife.Parent ~= ch and os.clock() - t0 < 0.5 do
                    RunService.Heartbeat:Wait()
                end
                if knife.Parent ~= ch then return end
            end

            local home = root.CFrame
            killOne(root, hum, knife, victim, function() return Loner.Enabled end)
            task.wait(0.1)
            root.CFrame = home                           -- กลับที่เดิม
            root.AssemblyLinearVelocity = Vector3.zero

            -- ถ้าฟันแล้วยังไม่ตาย พักคนนี้ 5 วิ ไม่วนวาปซ้ำ ๆ
            local vh = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
            if vh and vh.Health > 0 then Loner.Skip[victim] = os.clock() + 5 end
        end

        local lacc = 0
        connect(RunService.Heartbeat, function(dt)
            if not Loner.Enabled or Loner.Busy then return end
            lacc += dt
            if lacc < 0.3 then return end
            lacc = 0
            Loner.Busy = true
            task.spawn(function()
                pcall(lonerSweep)
                Loner.Busy = false
            end)
        end)

        -- สวิตช์สีเขียวตอนเปิด
        makeToggle(lcard, 224, 47, false, function(v)
            Loner.Enabled = v
        end, Color3.fromRGB(46, 204, 113))

        ---------- การ์ด ฆ่านายอำเภอ ----------
        -- เปิดสวิตช์: วาปไปติดหลังนายอำเภอ ฟันจนตาย แล้ววาปกลับที่เดิม (ทำซ้ำเมื่อมีนายอำเภอคนใหม่)
        local scard2 = glassCard(tp, 204, 342, 280, 84, 14)
        label(scard2, "ฆ่านายอำเภอ", 16, 12, 220, 24, 16, C.Text, Enum.Font.GothamBold)
        label(scard2, "วาปไปฟันนายอำเภอ แล้วกลับที่เดิม", 16, 46, 205, 24, 13, C.Text, Enum.Font.GothamMedium)

        local KillSheriff = { Enabled = false, Busy = false, Cool = 0 }

        local function findSheriff()
            for _, plr in ipairs(aliveTargets()) do
                if RoleLookup and RoleLookup(plr) == "Sheriff" then return plr end
            end
        end

        local function killSheriff()
            -- ถ้าโหมดอัตโนมัติอื่นกำลังวาปอยู่ ไม่ให้ตีกัน
            if KillAll.Enabled or Loner.Enabled then return false end
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local knife = getKnife()
            if not (root and hum and knife) or hum.Health <= 0 then return false end
            local victim = findSheriff()
            if not victim then return false end

            if knife.Parent ~= ch then
                hum:EquipTool(knife)
                local t0 = os.clock()
                while knife.Parent ~= ch and os.clock() - t0 < 0.5 do
                    RunService.Heartbeat:Wait()
                end
                if knife.Parent ~= ch then return false end
            end

            local home = root.CFrame
            killOne(root, hum, knife, victim, function() return KillSheriff.Enabled end)
            task.wait(0.1)
            root.CFrame = home                         -- กลับที่เดิม
            root.AssemblyLinearVelocity = Vector3.zero

            local vh = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
            return (not vh) or vh.Health <= 0
        end

        local ksacc = 0
        connect(RunService.Heartbeat, function(dt)
            if not KillSheriff.Enabled or KillSheriff.Busy then return end
            ksacc += dt
            if ksacc < 0.2 or os.clock() < KillSheriff.Cool then return end
            ksacc = 0
            KillSheriff.Busy = true
            task.spawn(function()
                local ok, res = pcall(killSheriff)
                -- ฟันไม่สำเร็จ พัก 1.5 วิก่อนลองใหม่ จะได้ไม่วาปรัว ๆ
                KillSheriff.Cool = os.clock() + ((ok and res) and 0.5 or 1.5)
                KillSheriff.Busy = false
            end)
        end)

        makeToggle(scard2, 224, 47, false, function(v)
            KillSheriff.Enabled = v
        end)

        ---------- การ์ด ปามีดใส่ผู้เล่นด้วยตัวเอง: ติ๊กแล้วมีปุ่มวงกลมแดงบนจอ กดแล้วปามีดใส่ผู้เล่นที่เล็งอยู่ ----------
        -- ต้องมีมีดในตัว (เป็นนักฆ่า) ส่งคำสั่งปาแบบเดียวกับที่ตัวมีดส่งเอง: Events.KnifeThrown(ตำแหน่งมีด, จุดเป้า)
        -- มีดบินเป็นเส้นตรงด้วยความเร็วคงที่ เลยเล็งนำหน้าตามระยะ/ความเร็วเป้าหมาย
        local tcard = glassCard(tp, 204, 436, 280, 84, 14)
        label(tcard, "ปามีดใส่ผู้เล่นด้วยตัวเอง", 16, 10, 250, 24, 15, C.Text, Enum.Font.GothamBold)

        local Throw = { On = false, Locked = false, Win = false, Cool = 0, Btn = nil }
        local Stats = game:GetService("Stats")
        local function pingSec()
            local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            return (ok and v) and v / 1000 or 0.1
        end

        -- เก็บตำแหน่งผู้เล่นทุกคนย้อนหลัง ~0.5 วิ ไว้คำนวณความเร็ว (ความเร็วที่เกมให้ของคนอื่นไม่ค่อยตรง)
        local THist = {}
        connect(RunService.Heartbeat, function()
            if not Throw.On then return end
            local nowT = os.clock()
            for _, plr in ipairs(Players:GetPlayers()) do
                local hrp = plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local h = THist[plr]
                    if not h then h = {} THist[plr] = h end
                    table.insert(h, { nowT, hrp.Position })
                    while #h > 2 and nowT - h[1][1] > 0.5 do table.remove(h, 1) end
                end
            end
        end)
        local function velOf(plr, hrp)
            local v = hrp.AssemblyLinearVelocity
            local h = THist[plr]
            if h and #h >= 2 then
                local nowT = os.clock()
                local old = h[1]
                for _, e in ipairs(h) do
                    if nowT - e[1] <= 0.22 then old = e break end
                end
                local last = h[#h]
                local dt = last[1] - old[1]
                if dt > 0.05 then v = (last[2] - old[2]) / dt end
            end
            return Vector3.new(v.X, math.clamp(v.Y, -60, 60), v.Z)
        end

        -- เลือกเป้า: คนที่อยู่ใกล้แนวกล้อง (กลางจอ) มากสุดและไม่มีของบัง ถ้าไม่มีเลยเอาคนที่ใกล้สุด
        local function pickTarget(origin, rp)
            local cam = workspace.CurrentCamera
            local look = cam and cam.CFrame.LookVector or Vector3.zAxis
            local best, bestScore
            local near, nearD
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local ch = plr.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 and not ch:FindFirstChildOfClass("ForceField") then
                        local d = (hrp.Position - origin).Magnitude
                        if not nearD or d < nearD then near, nearD = plr, d end
                        local dir = (hrp.Position - origin).Unit
                        local ang = math.acos(math.clamp(look:Dot(dir), -1, 1))
                        rp.FilterDescendantsInstances = { LocalPlayer.Character, ch }
                        local blocked = workspace:Raycast(origin, hrp.Position - origin, rp)
                        if not blocked and (not bestScore or ang < bestScore) and ang < 1.2 then
                            best, bestScore = plr, ang
                        end
                    end
                end
            end
            return best or near
        end

        local function throwKnife()
            if os.clock() < Throw.Cool then return end
            Throw.Cool = os.clock() + 0.5
            local ch = LocalPlayer.Character
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum) or hum.Health <= 0 then return end
            local knife = getKnife()
            if not knife then return end
            -- หยิบมีดขึ้นมือถ้ายังอยู่ในกระเป๋า
            if knife.Parent ~= ch then
                hum:EquipTool(knife)
                local t0 = os.clock()
                while knife.Parent ~= ch and os.clock() - t0 < 0.5 do RunService.Heartbeat:Wait() end
                if knife.Parent ~= ch then return end
            end
            local handle = knife:FindFirstChild("Handle")
            local events = knife:FindFirstChild("Events")
            local thrown = events and events:FindFirstChild("KnifeThrown")
            if not (handle and thrown) then return end

            local ping = pingSec()
            local rv = root.AssemblyLinearVelocity
            local originCF = handle.CFrame - Vector3.new(rv.X, 0, rv.Z) * (ping * 0.9)
            local originPos = originCF.Position
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            local plr = pickTarget(originPos, rp)
            if Throw.Win then
                -- วาปมีดตาย: เอาผู้รอดชีวิตที่อยู่ใกล้ตัวเรามากที่สุด
                local nearest, nd
                for _, p in ipairs(Players:GetPlayers()) do
                    local c = p ~= LocalPlayer and p.Character
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    if h and r and h.Health > 0 and not c:FindFirstChildOfClass("ForceField") then
                        local d = (r.Position - originPos).Magnitude
                        if not nd or d < nd then nearest, nd = p, d end
                    end
                end
                plr = nearest or plr
            end
            local tch = plr and plr.Character
            local thrp = tch and tch:FindFirstChild("HumanoidRootPart")
            if not thrp then return end

            -- ความเร็วมีดตอนบิน (ค่าจากเกม ถ้าอ่านไม่ได้ใช้ 96)
            local speed = tonumber(knife:GetAttribute("ThrowSpeed"))
            if not speed or speed < 20 then speed = 96 end
            local v = velOf(plr, thrp)
            if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then v = Vector3.new(0, v.Y, 0) end
            -- วนหาจุดที่มีดกับเป้าหมายไปเจอกัน: เวลาบิน = ระยะ / ความเร็ว (+ปิง เพราะเซิร์ฟเวอร์เริ่มนับตอนได้รับคำสั่ง)
            local aim = thrp.Position
            for _ = 1, 4 do
                local t = (aim - originPos).Magnitude / speed + ping + 0.04
                aim = thrp.Position + v * t
            end
            -- วาปมีดตาย: มีดวาปไปเกิดที่กลางอกผู้รอดชีวิต (จุดเกิดห่างอก 1 stud) มีดนัดเดียวตาย
            local wallInfo = ""
            if Throw.Win then
                local chest = tch:FindFirstChild("UpperTorso") or tch:FindFirstChild("Torso") or thrp
                local base = thrp.Position + v * (1 / speed + ping + 0.04)    -- ระยะสั้นมาก เวลาบินแทบไม่มี
                aim = base + (chest.Position - thrp.Position)
                local dir = aim - originPos
                dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.zAxis
                originPos = aim - dir * 1.0
                originCF = CFrame.lookAt(originPos, aim)
                wallInfo = "\nวาปมีดตาย: มีดวาปเข้ากลางอก"
            end
            DragonDebug(string.format("ปามีด -> %s\nระยะ %.1f ปิง %.0fms\nเป้า v=%.1f | เรา v=%.1f",
                plr.Name, (aim - originPos).Magnitude, ping * 1000,
                Vector3.new(v.X, 0, v.Z).Magnitude, Vector3.new(rv.X, 0, rv.Z).Magnitude) .. wallInfo)
            thrown:FireServer(originCF, CFrame.new(aim))
        end

        local function makeThrowButton()
            local b = new("Frame", {
                Name = "DragonKnifeBtn", Position = UDim2.new(1, -150, 0.5, -50), Size = UDim2.fromOffset(68, 68),
                BackgroundColor3 = Color3.fromRGB(225, 40, 40), BorderSizePixel = 0, ZIndex = 60, Parent = ScreenGui,
            }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
            -- มีดสีขาววาดด้วยกล่องเอียง
            new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 30), Size = UDim2.fromOffset(10, 34),
                Rotation = 45, BackgroundColor3 = Color3.fromRGB(240, 240, 240), BorderSizePixel = 0, ZIndex = 61, Parent = b,
            }, { corner(3) })
            new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 44), Size = UDim2.fromOffset(8, 16),
                Rotation = 45, BackgroundColor3 = Color3.fromRGB(70, 45, 30), BorderSizePixel = 0, ZIndex = 62, Parent = b,
            }, { corner(2) })
            local btn = new("TextButton", {
                Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 65, Parent = b,
            })
            local dragging, moved, startPos, startInput
            connect(btn.InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, moved = true, false
                    startPos, startInput = b.Position, input.Position
                end
            end)
            connect(UserInputService.InputChanged, function(input)
                if not dragging then return end
                if input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch then
                    local d = input.Position - startInput
                    if d.Magnitude > 8 then moved = true end
                    if moved and not Throw.Locked then
                        b.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                            startPos.Y.Scale, startPos.Y.Offset + d.Y)
                    end
                end
            end)
            connect(UserInputService.InputEnded, function(input)
                if not dragging then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                    if not moved or Throw.Locked then task.spawn(function() pcall(throwKnife) end) end
                end
            end)
            return b
        end
        ThrowKnifeRestore = function()
            if Throw.Btn then Throw.Btn:Destroy() Throw.Btn = nil end
        end

        local function tickBox(parent, x, y, onChange)
            local box = new("Frame", {
                Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = Color3.fromRGB(40, 40, 44), BorderSizePixel = 0, Parent = parent,
            }, { corner(8), new("UIStroke", { Color = Color3.fromRGB(190, 190, 190), Thickness = 1.5 }) })
            local mark = label(box, "✓", 0, 0, 28, 28, 20, Color3.new(1, 1, 1), Enum.Font.GothamBold,
                Enum.TextXAlignment.Center)
            mark.Visible = false
            local bb = button(box, 0, 0, 28, 28)
            local on = false
            connect(bb.MouseButton1Click, function()
                on = not on
                mark.Visible = on
                box.BackgroundColor3 = on and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(40, 40, 44)
                onChange(on)
            end)
        end
        -- ช่องที่ 1: แสดงปุ่ม / ช่องที่ 2: ล็อกตำแหน่งปุ่ม
        tickBox(tcard, 12, 44, function(v)
            Throw.On = v
            if v then
                if not (Throw.Btn and Throw.Btn.Parent) then Throw.Btn = makeThrowButton() end
                Throw.Btn.Visible = true
            elseif Throw.Btn then
                Throw.Btn.Visible = false
            end
        end)
        label(tcard, "แสดงปุ่ม", 44, 44, 52, 28, 13, C.Text, Enum.Font.GothamMedium)
        tickBox(tcard, 100, 44, function(v) Throw.Locked = v end)
        label(tcard, "ล็อกปุ่ม", 132, 44, 52, 28, 13, C.Text, Enum.Font.GothamMedium)
        -- ช่องที่ 3: วาปมีดตาย (มีดวาปเข้ากลางอกผู้รอดชีวิตที่ใกล้สุด)
        tickBox(tcard, 188, 44, function(v) Throw.Win = v end)
        label(tcard, "วาปมีดตาย", 220, 44, 58, 28, 12, C.Text, Enum.Font.GothamMedium)
    end


    new("Frame", {
        Position = UDim2.fromOffset(196, 135), Size = UDim2.fromOffset(582, 1),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = p,
    })
end

---------- การตั้งค่า ----------
local Cursor = {
    Enabled = false,                 -- รันแล้วปิดไว้ก่อน
    Color   = Color3.new(1, 1, 1),
    Rainbow = false,
    Speed   = 3,
    Size    = 26,                    -- ความสูงของเคอร์เซอร์ (px)
}

-- เคอร์เซอร์ที่เราวาดเอง (ลอยตามเมาส์) เป็นลูกศรคลาสสิก ขอบดำ ข้างในขาว
-- วาดจากแท่งสี่เหลี่ยมเล็ก ๆ ที่คำนวณจากรูปทรงลูกศร ไม่ต้องใช้รูป/ไฟล์ภายนอก
local CursorGui = new("ScreenGui", {
    Name = GUI_NAME .. "_Cursor", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 1000, Parent = parentGui,
})

local ARROW = {                       -- จุดมุมของลูกศร (ปลายแหลมอยู่ที่ 0,0)
    { 0, 0 }, { 0, 16 }, { 4, 12.5 }, { 7, 19 }, { 9.5, 18 }, { 6.5, 11.5 }, { 11.5, 11.5 },
}
local AW, AH, PAD = 12, 19, 2         -- กว้าง / สูง / ขอบเผื่อ (หน่วยของรูปทรง)
local BW, BH = AW + PAD * 2, AH + PAD * 2

-- หาช่วง x ที่รูปทรงลูกศรครอบคลุมที่ความสูง y
local function arrowSpans(y)
    local xs = {}
    for i = 1, #ARROW do
        local a, b = ARROW[i], ARROW[i % #ARROW + 1]
        if (a[2] <= y and b[2] > y) or (b[2] <= y and a[2] > y) then
            local t = (y - a[2]) / (b[2] - a[2])
            table.insert(xs, a[1] + t * (b[1] - a[1]))
        end
    end
    table.sort(xs)
    local out = {}
    for i = 1, #xs - 1, 2 do table.insert(out, { xs[i], xs[i + 1] }) end
    return out
end

-- ใช้ Frame ธรรมดา แล้วย้อมสีที่ชิ้นสีขาวข้างในโดยตรง (ไม่พึ่ง GroupColor3 ที่บาง executor ใช้ไม่ได้)
local CursorFill = {}
local CursorBox = new("Frame", {
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 10,
    AnchorPoint = Vector2.new(PAD / BW, PAD / BH),     -- ให้ปลายลูกศรตรงกับตำแหน่งเมาส์
    Size = UDim2.fromOffset(BW * 1.4, BH * 1.4), Parent = CursorGui,
})
do
    local ROWS, T = 40, 1.1
    local rowH = AH / ROWS
    local function rect(x, y, w, h, col, z)
        return new("Frame", {
            Position = UDim2.fromScale((x + PAD) / BW, (y + PAD) / BH),
            Size = UDim2.fromScale(w / BW, h / BH),
            BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z or 1, Parent = CursorBox,
        })
    end
    for r = 0, ROWS - 1 do              -- ชั้นขอบดำ (ขยายออกไปรอบด้าน)
        local y = (r + 0.5) * rowH
        for _, sp in ipairs(arrowSpans(y)) do
            rect(sp[1] - T, y - rowH / 2 - T, sp[2] - sp[1] + T * 2, rowH + T * 2, Color3.new(0, 0, 0), 1)
        end
    end
    for r = 0, ROWS - 1 do              -- ชั้นสีขาวข้างใน
        local y = (r + 0.5) * rowH
        for _, sp in ipairs(arrowSpans(y)) do
            table.insert(CursorFill, rect(sp[1], y - rowH / 2, sp[2] - sp[1], rowH * 1.08, Color3.new(1, 1, 1), 2))
        end
    end
end

do
    local p = pages.settings

    -- หน้าการตั้งค่าเลื่อนขึ้น-ลงได้ (ไม่ต้องขยายหน้าต่าง)
    -- การ์ดด้านล่างยังเรียก glassCard(p, x, y, ...) ด้วยพิกัดหน้าต่างเหมือนเดิม ตัวนี้แปลงให้เอง
    local SC_X, SC_Y = 178, 40
    local sp = new("ScrollingFrame", {
        Position = UDim2.fromOffset(SC_X, SC_Y), Size = UDim2.fromOffset(W - SC_X, H - SC_Y),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = Color3.fromRGB(210, 210, 215), ScrollBarImageTransparency = 0.35,
        ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, H),
        Parent = p,
    })
    local scBottom = 0
    local baseGlassCard = glassCard
    local function glassCard(_, x, y, w, h, r)
        scBottom = math.max(scBottom, y - SC_Y + h)
        return baseGlassCard(sp, x - SC_X, y - SC_Y, w, h, r)
    end

    ----- การ์ด Background (ย้ายมาจากหน้าหลัก) -----
    local bgCard = glassCard(p, 204, 54, 280, 136, 14)
    label(bgCard, "Background", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(bgCard, "Show image", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(bgCard, 224, 51, true, function(v)
        BG.Enabled = v
        BG.Apply()
    end)
    label(bgCard, "Opacity", 16, 88, 120, 20, 14, C.Text, Enum.Font.GothamMedium)
    local opLb = label(bgCard, "60%", 204, 88, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(bgCard, 16, 122, 248, BG.Opacity, function(a)
        BG.Opacity = a
        opLb.Text = math.floor(a * 100 + 0.5) .. "%"
        BG.Apply()
    end)

    ----- การ์ด UI: ปรับขนาด + ล็อก -----
    local uiCard = glassCard(p, 204, 198, 280, 140, 14)
    label(uiCard, "UI", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(uiCard, "UI size", 16, 50, 120, 20, 14, C.Text, Enum.Font.GothamMedium)
    local sizeLb = label(uiCard, "100%", 204, 50, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(uiCard, 16, 84, 248, 0.5, function(a)          -- 50% - 150%
        local v = 0.5 + a
        v = math.floor(v * 20 + 0.5) / 20                       -- ขยับทีละ 5%
        sizeLb.Text = math.floor(v * 100 + 0.5) .. "%"
        setUserScale(v)
    end)
    label(uiCard, "Lock UI (no dragging)", 16, 108, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(uiCard, 224, 109, false, function(v) UIState.Locked = v end)

    ----- การ์ดขยายมุมมอง: ซูมกล้องออกได้ไม่จำกัด -----
    -- เกมจำกัดระยะซูมออกไว้ที่ Player.CameraMaxZoomDistance (ปกติ 128) เราดันค่านี้ขึ้นสูงมาก
    -- ตัวควบคุมกล้องของ Roblox จะยอมให้ซูมไกลขึ้นเอง (ทั้งเลื่อนเมาส์และบีบนิ้วบนมือถือ)
    local zCard = glassCard(p, 204, 452, 280, 64, 14)
    label(zCard, "ขยายมุมมอง", 16, 8, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(zCard, "ซูมกล้องออกได้ไม่จำกัด", 16, 36, 200, 18, 12, C.Sub, Enum.Font.Gotham)

    local Zoom = { Enabled = false, OrigMax = nil }
    local ZOOM_UNLIMITED = 100000
    ZoomRestore = function()
        if Zoom.OrigMax then
            pcall(function() LocalPlayer.CameraMaxZoomDistance = Zoom.OrigMax end)
        end
        Zoom.OrigMax = nil
    end
    -- เผื่อเกม/ระบบตั้งค่ากลับ ย้ำค่าให้ทุกเฟรมตอนเปิดอยู่
    connect(RunService.RenderStepped, function()
        if Zoom.Enabled and LocalPlayer.CameraMaxZoomDistance ~= ZOOM_UNLIMITED then
            LocalPlayer.CameraMaxZoomDistance = ZOOM_UNLIMITED
        end
    end)
    makeToggle(zCard, 224, 21, false, function(v)
        Zoom.Enabled = v
        if v then
            if not Zoom.OrigMax then Zoom.OrigMax = LocalPlayer.CameraMaxZoomDistance end
            LocalPlayer.CameraMaxZoomDistance = ZOOM_UNLIMITED
        else
            ZoomRestore()
        end
    end)


    ----- การ์ดบันทึกฟังชั่น: จำฟังก์ชันที่เปิดไว้ รันใหม่เปิดให้เลย -----
    local svCard = glassCard(p, 204, 524, 280, 98, 14)
    label(svCard, "บันทึกฟังชั่น", 16, 10, 150, 24, 16, C.Text, Enum.Font.GothamBold)
    label(svCard, "เปิดบันทึกฟังก์ชัน", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    local svHint = label(svCard,
        Persist.CanSave and "จำฟังก์ชันที่เปิดไว้ รันใหม่เปิดให้เลย" or "executor นี้ไม่รองรับการบันทึกไฟล์",
        16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)
    makeToggle(svCard, 224, 41, Persist.Enabled, function(v)
        Persist.Enabled = v
        Persist.Save()               -- ปิด = เขียนว่าปิดบันทึก ไม่เก็บค่าอื่น / เปิด = เก็บค่าตอนนี้ทันที
    end, nil, true)
    local clearBtn = new("TextButton", {
        Text = "ล้างที่บันทึก", Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.Text,
        AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 0.88,
        BorderSizePixel = 0, Position = UDim2.fromOffset(170, 10), Size = UDim2.fromOffset(94, 24), Parent = svCard,
    }, { corner(12) })
    pressFx(clearBtn, 0.93)
    connect(clearBtn.MouseButton1Click, function()
        Persist.Clear()
        svHint.Text = "ล้างค่าที่บันทึกไว้แล้ว"
        task.delay(1.6, function()
            svHint.Text = Persist.CanSave and "จำฟังก์ชันที่เปิดไว้ รันใหม่เปิดให้เลย" or "executor นี้ไม่รองรับการบันทึกไฟล์"
        end)
    end)

    ----- การ์ดกันโปรดีด: กันคนอื่นดีด/หวี่ยงเราออกนอกแมพ -----
    local afCard = glassCard(p, 204, 346, 280, 98, 14)
    label(afCard, "กันโปรดีด", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(afCard, "เปิดกันโปรดีด", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(afCard, "กันโดนดีด/หวี่ยงออกนอกแมพ", 16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)

    -- วิธีทำงาน (ป้องกันตัวเองอย่างเดียว):
    --  1) ปิดการชนกับตัวละครของผู้เล่นคนอื่น (โปรดีดใช้การชนด้วยความเร็วสูงเป็นตัวดีดเรา)
    --  2) ถ้าตัวเราโดนความเร็ว/แรงหมุนผิดปกติ จะเคลียร์ความเร็วทิ้งทันที
    --  3) ถ้าโดนดีดไปไกลแล้ว จะดึงกลับไปจุดปลอดภัยล่าสุด
    local AF = { Enabled = true, FlingUntil = 0, LastSafe = nil }   -- เปิดตั้งแต่เริ่มรัน
    local changed = setmetatable({}, { __mode = "k" })   -- ชิ้นส่วนที่เราปิดการชนไว้

    local function restoreCollide()
        for part in pairs(changed) do
            if part.Parent then part.CanCollide = true end
            changed[part] = nil
        end
    end
    AFRestore = restoreCollide

    makeToggle(afCard, 224, 41, true, function(v)
        AF.Enabled = v
        if not v then
            restoreCollide()
            AF.LastSafe = nil
            AF.FlingUntil = 0
        end
    end)

    connect(RunService.Stepped, function()
        if not AF.Enabled or DragonFlingActive then return end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Character then
                for _, part in ipairs(pl.Character:GetChildren()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        changed[part] = true
                        part.CanCollide = false
                    end
                end
            end
        end
    end)

    connect(RunService.Heartbeat, function()
        if not AF.Enabled then return end
        if DragonFlingActive then AF.LastSafe = nil AF.FlingUntil = 0 return end
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (root and hum) or hum.Health <= 0 then
            AF.LastSafe = nil
            return
        end
        if hum.SeatPart then                    -- นั่งรถ/เก้าอี้อยู่ ไม่ยุ่ง
            AF.LastSafe = root.CFrame
            return
        end
        if SelfMove.Run or SelfMove.Fly then      -- เราวิ่งเร็ว/บินเอง ไม่ใช่โดนดีด
            AF.LastSafe = root.CFrame
            AF.FlingUntil = 0
            return
        end
        local v = root.AssemblyLinearVelocity
        local flat = Vector3.new(v.X, 0, v.Z).Magnitude
        local spin = root.AssemblyAngularVelocity.Magnitude
        local now = os.clock()
        if flat > 150 or math.abs(v.Y) > 500 or spin > 60 then
            AF.FlingUntil = now + 0.8
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        if now < AF.FlingUntil then
            if AF.LastSafe and (root.Position - AF.LastSafe.Position).Magnitude > 20 then
                root.CFrame = AF.LastSafe
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
        else
            AF.LastSafe = root.CFrame
        end
    end)
    connect(LocalPlayer.CharacterAdded, function() AF.LastSafe = nil end)

    ----- การ์ด AFK: กันหลุดออกจากเซิร์ฟ -----
    -- Roblox จะเตะคนที่ไม่ขยับ/ไม่กดอะไรประมาณ 20 นาที พอใกล้ถึงเวลาจะส่งสัญญาณ Idled ออกมา
    -- เราดักสัญญาณนั้นแล้วจำลองการคลิกหนึ่งครั้ง Roblox เลยนับเวลาใหม่ (ตัวละครไม่ได้ขยับจริง)
    local akCard = glassCard(p, 498, 426, 280, 98, 14)
    label(akCard, "AFK", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(akCard, "เปิดกันหลุดเซิร์ฟ", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(akCard, "ยืน AFK นาน ๆ ได้ ไม่โดนเตะออกเพราะไม่ขยับ", 16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)

    local AFK = { Enabled = true }    -- เปิดตั้งแต่เริ่มรัน
    makeToggle(akCard, 224, 41, true, function(v) AFK.Enabled = v end)

    connect(LocalPlayer.Idled, function()
        if not AFK.Enabled then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)

    ----- การ์ดเคอร์เซอร์เมาส์ -----
    local cc = glassCard(p, 498, 54, 280, 358, 14)
    label(cc, "Mouse Cursor", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(cc, "Enable cursor", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(cc, 224, 51, false, function(v) Cursor.Enabled = v end)

    -- แถว "Color" + วงกลมแสดงสีปัจจุบัน
    label(cc, "Color", 16, 88, 120, 22, 14, C.Text, Enum.Font.GothamMedium)
    local Preview = new("Frame", {
        Position = UDim2.fromOffset(242, 88), Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = Cursor.Color, BorderSizePixel = 0, Parent = cc,
    }, { corner(11) })
    new("UIStroke", { Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = Preview })

    -- ช่องสีสำเร็จรูป + สายรุ้ง
    local grid = new("Frame", {
        Position = UDim2.fromOffset(16, 120), Size = UDim2.fromOffset(248, 60),
        BackgroundTransparency = 1, Parent = cc,
    }, { new("UIGridLayout", {
        CellSize = UDim2.fromOffset(26, 26), CellPadding = UDim2.fromOffset(7, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }) })
    local PRESETS = {
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 60, 60),  Color3.fromRGB(255, 150, 40),
        Color3.fromRGB(255, 230, 50),  Color3.fromRGB(60, 220, 90),  Color3.fromRGB(50, 220, 230),
        Color3.fromRGB(60, 120, 255),  Color3.fromRGB(150, 80, 255), Color3.fromRGB(255, 90, 200),
        Color3.fromRGB(120, 120, 120), Color3.fromRGB(10, 10, 10),
    }
    local strokes = {}
    local function mark(sel)
        for b, st in pairs(strokes) do
            st.Color = (b == sel) and WHITE or Color3.fromRGB(90, 92, 100)
            st.Thickness = (b == sel) and 2 or 1
        end
    end
    local function swatch(col, isRainbow, order)
        local b = new("TextButton", {
            Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = order,
            BackgroundColor3 = isRainbow and WHITE or col, Parent = grid,
        }, { corner(13) })
        if isRainbow then new("UIGradient", { Color = RAINBOW, Rotation = 45, Parent = b }) end
        strokes[b] = new("UIStroke", { Color = Color3.fromRGB(90, 92, 100), Thickness = 1, Parent = b })
        pressFx(b, 0.9)
        connect(b.MouseButton1Click, function()
            Cursor.Rainbow = isRainbow
            if not isRainbow then Cursor.Color = col end
            mark(b)
        end)
        return b
    end
    local first
    for i, col in ipairs(PRESETS) do
        local b = swatch(col, false, i)
        if i == 1 then first = b end
    end
    swatch(nil, true, #PRESETS + 1)    -- ช่องสายรุ้ง (สีวิ่งเปลี่ยนเอง)
    mark(first)

    -- เลือกสีเองได้ทุกสีจากแถบสีรุ้ง
    label(cc, "Custom color", 16, 190, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local hueLb = label(cc, "0°", 204, 190, 60, 20, 13, C.Sub, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 222, 248, 0, function(a)
        Cursor.Rainbow = false
        Cursor.Color = Color3.fromHSV(a, 1, 1)
        hueLb.Text = math.floor(a * 360 + 0.5) .. "°"
        mark(nil)
    end, true)

    label(cc, "Rainbow speed", 16, 252, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local spLb = label(cc, tostring(Cursor.Speed), 204, 252, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 284, 248, (Cursor.Speed - 1) / 9, function(a)
        Cursor.Speed = 1 + math.floor(a * 9 + 0.5)
        spLb.Text = tostring(Cursor.Speed)
    end)

    label(cc, "Size", 16, 314, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local szLb = label(cc, Cursor.Size .. "px", 204, 314, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 346, 248, (Cursor.Size - 16) / 48, function(a)
        Cursor.Size = 16 + math.floor(a * 48 + 0.5)
        szLb.Text = Cursor.Size .. "px"
    end)

    local iconHidden = false   -- เราซ่อนเคอร์เซอร์ของเกมอยู่หรือไม่
    local lastCol
    local function tintCursor(col)
        if col == lastCol then return end
        lastCol = col
        for _, f in ipairs(CursorFill) do f.BackgroundColor3 = col end
    end
    connect(RunService.RenderStepped, function()
        local col = Cursor.Rainbow
            and Color3.fromHSV((os.clock() * Cursor.Speed * 0.1) % 1, 1, 1)
            or Cursor.Color
        Preview.BackgroundColor3 = col
        if not Cursor.Enabled then
            if CursorBox.Visible then CursorBox.Visible = false end
            if iconHidden then
                iconHidden = false
                UserInputService.MouseIconEnabled = true
            end
            return
        end
        iconHidden = true
        UserInputService.MouseIconEnabled = false
        -- UI ปิดอยู่ -> ซ่อนเคอร์เซอร์ทั้งของเราและของเกมไปด้วย (เปิด UI แล้วกลับมาเอง)
        if not (shown or Main.Visible) then
            if CursorBox.Visible then CursorBox.Visible = false end
            return
        end
        local pos = UserInputService:GetMouseLocation()
        local k = Cursor.Size / AH
        CursorBox.Visible = true
        CursorBox.Size = UDim2.fromOffset(BW * k, BH * k)
        CursorBox.Position = UDim2.fromOffset(pos.X, pos.Y)
        tintCursor(col)
    end)
    -- ปรับความยาวหน้าเลื่อนให้พอดีกับการ์ดล่างสุด
    sp.CanvasSize = UDim2.fromOffset(0, scBottom + 16)
end

--------------------------------------------------
-- เมนูซ้าย + สลับหน้า
--------------------------------------------------
local currentKey
local function navY(i) return 106 + (i - 1) * 41 end

-- แถบไฮไลต์ที่ไหลไปหาเมนูที่เลือก
local navHL = new("Frame", {
    Position = UDim2.fromOffset(12, navY(1)), Size = UDim2.fromOffset(154, 36),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
}, { corner(10) })
new("Frame", {
    Position = UDim2.fromOffset(2, 8), Size = UDim2.fromOffset(3, 20),
    BackgroundColor3 = Color3.fromRGB(245, 245, 245), BorderSizePixel = 0, Parent = navHL,
}, { corner(2) })

-- เปลี่ยนหน้าแบบ cross-fade: หน้าเก่าเฟดออกไว ๆ หน้าใหม่ไถลขึ้นมา
local pageTweens = {}
local function fadePage(pg, k, show)
    if pageTweens[k] then pageTweens[k]:Cancel() end
    if show then
        if not pg.Visible then
            pg.GroupTransparency = 1
            pg.Position = UDim2.fromOffset(0, 14)
            pg.Visible = true
        end
        local tw = TweenService:Create(pg, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
        pageTweens[k] = tw
        tw:Play()
    else
        if not pg.Visible then return end
        local tw = TweenService:Create(pg, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { GroupTransparency = 1, Position = UDim2.fromOffset(0, -6) })
        pageTweens[k] = tw
        tw.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed then pg.Visible = false end
        end)
        tw:Play()
    end
end

local function showPage(key, instant)
    local changed = (currentKey ~= key)
    currentKey = key
    local animate = (not instant) and Main.Visible and changed
    for k, pg in pairs(pages) do
        if animate then
            fadePage(pg, k, k == key)
        else
            if pageTweens[k] then pageTweens[k]:Cancel() end
            pg.Visible = (k == key)
            pg.GroupTransparency = 0
            pg.Position = UDim2.fromOffset(0, 0)
        end
    end
    for i, it in ipairs(navItems) do
        local on = (it.Key == key)
        TweenService:Create(it.Label, TweenInfo.new(0.2),
            { TextColor3 = on and WHITE or Color3.fromRGB(215, 215, 215) }):Play()
        if on then
            local pos = UDim2.fromOffset(12, navY(i))
            if animate then
                TweenService:Create(navHL, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { Position = pos }):Play()
            else
                navHL.Position = pos
            end
        end
    end
end

for i, item in ipairs(NAV) do
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.fromOffset(12, navY(i)), Size = UDim2.fromOffset(154, 36),
        Parent = Sidebar,
    }, { corner(10) })
    pressFx(b, 0.96)
    label(b, item.icon, 10, 0, 28, 36, 19, C.Text, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    local lb = label(b, item.name, 42, 0, 108, 36, 18, C.Text, Enum.Font.GothamBold)
    lb.TextStrokeColor3, lb.TextStrokeTransparency = Color3.new(0, 0, 0), 0.55
    navItems[i] = { Key = item.key, Button = b, Label = lb }
    connect(b.MouseButton1Click, function() showPage(item.key) end)
    connect(b.MouseEnter, function()
        if currentKey ~= item.key then
            TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.95 }):Play()
        end
    end)
    connect(b.MouseLeave, function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
    end)

end
showPage("home", true)

--------------------------------------------------
-- เปิด/ปิด UI
--------------------------------------------------
local function toggleUI()
    if not KeyState.Unlocked then return end
    setShown(not shown)
end

connect(UserInputService.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightControl then toggleUI() end
end)

--------------------------------------------------
-- หน้าใส่คีย์ (ต้องใส่คีย์ถูกก่อน ถึงจะเปิด UI หลักได้)
--   กด ENTER -> ตรวจคีย์ (แถบโหลดวิ่ง) -> ผ่านแล้วกด ENTER อีกครั้งเพื่อเข้าใช้งาน
--------------------------------------------------
local VALID_KEY = "DEMO-DRGN-5R9T-8Y2C"
local OPEN_AFTER_KEY = false     -- false = คีย์ผ่านแล้วยังไม่เปิดเมนูหลัก (ต้องแตะ 3 นิ้วเปิดเอง) / true = เปิดให้เลย

local KeyGui = new("ScreenGui", {
    Name = GUI_NAME .. "_Key", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1001,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, KeyGui) end
KeyGui.Parent = parentGui

do
    local KW, KH = 372, 304
    local BLUE   = Color3.fromRGB(240, 240, 240)   -- (ขาวแทนฟ้า)
    local NAVY   = Color3.fromRGB(8, 8, 8)
    local GREEN  = Color3.fromRGB(255, 255, 255)
    local RED    = Color3.fromRGB(205, 205, 205)
    local DIM    = Color3.fromRGB(128, 128, 128)
    local LINE   = Color3.fromRGB(88, 88, 88)
    local REST_POS = UDim2.new(0.5, 0, 0, 70)

    local card = new("CanvasGroup", {
        Name = "KeyCard", Active = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30),
        Size = UDim2.fromOffset(KW, KH), BackgroundColor3 = NAVY, BackgroundTransparency = 0.03,
        BorderSizePixel = 0, GroupTransparency = 1, Parent = KeyGui,
    }, { corner(18) })
    new("UIStroke", { Color = Color3.fromRGB(110, 110, 110), Transparency = 0.35, Thickness = 1.2, Parent = card })

    -- ย่อ/ขยายให้พอดีจอ
    local sc = new("UIScale", { Parent = card })
    local function fit()
        local vp = workspace.CurrentCamera.ViewportSize
        sc.Scale = math.clamp(math.min((vp.X - 24) / KW, (vp.Y - 90) / KH, 1.25), 0.5, 1.25)
    end
    fit()
    connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit)

    -- เส้นแสงสีฟ้าที่ขอบบนซ้าย
    new("Frame", {
        Size = UDim2.fromOffset(130, 2), BackgroundColor3 = BLUE, BorderSizePixel = 0, Parent = card,
    }, { new("UIGradient", { Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }) })

    -- มุมกรอบ 4 มุม
    local function bar(x, y, w, h)
        new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = card,
        })
    end
    bar(7, 7, 10, 1.5);              bar(7, 7, 1.5, 10)
    bar(KW - 17, 7, 10, 1.5);        bar(KW - 8.5, 7, 1.5, 10)
    bar(7, KH - 8.5, 10, 1.5);       bar(7, KH - 17, 1.5, 10)
    bar(KW - 17, KH - 8.5, 10, 1.5); bar(KW - 8.5, KH - 17, 1.5, 10)

    -- รูปโปรไฟล์ในวงกลม (แทนไอคอนกุญแจ) ใช้รูปเดียวกับโลโก้ที่โหลดจากลิงก์
    local badge = new("ImageLabel", {
        Name = "Badge", Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = Color3.fromRGB(20, 20, 20), BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Crop, Image = "", Parent = card,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })   -- วงกลมเต็ม
    local ring = new("UIStroke", {
        Color = BLUE, Thickness = 2, Transparency = 0.15,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = badge,
    })
    -- สำรอง: ถ้า executor โหลดรูปไม่ได้ จะโชว์ 🔒 แทนจนกว่ารูปจะมา
    local badgeFallback = label(badge, "🔒", 0, 0, 46, 46, 20, WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    BG.Subscribe(function(a)
        badge.Image = a
        badgeFallback.Visible = false
    end)

    -- หัวข้อ + เปอร์เซ็นต์
    local title  = label(card, "ENTER KEY", 74, 14, 200, 26, 19, BLUE, Enum.Font.GothamBold)
    local sub    = label(card, "KEY VERIFICATION", 74, 41, 200, 16, 11, WHITE, Enum.Font.GothamBold)
    local pct    = label(card, "0%", KW - 98, 12, 80, 28, 22, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    local pctSub = label(card, "LOCKED", KW - 98, 40, 80, 14, 9, DIM, Enum.Font.GothamBold, Enum.TextXAlignment.Right)

    -- แถบโหลด
    local track = new("Frame", {
        Position = UDim2.fromOffset(18, 82), Size = UDim2.fromOffset(KW - 36, 6),
        BackgroundColor3 = Color3.fromRGB(34, 34, 34), BorderSizePixel = 0, Parent = card,
    }, { corner(3) })
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, {
        corner(3),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(110, 110, 110), Color3.fromRGB(255, 255, 255)) }),
    })
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0, Parent = track,
    }, { corner(6) })
    local status = label(card, "รอใส่คีย์...", 18, 94, KW - 36, 14, 9, DIM, Enum.Font.Gotham)

    -- ข้อความกลาง
    local msg1 = label(card, "กรุณาใส่คีย์เพื่อปลดล็อก", 0, 118, KW, 22, 15, WHITE, Enum.Font.GothamBold,
        Enum.TextXAlignment.Center)
    local msg2 = label(card, "", 0, 143, KW, 18, 12, DIM, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
    msg2.RichText = true
    msg2.Text = 'ใส่คีย์ให้ถูกต้อง แล้วกด <font color="#ffffff"><b>ENTER</b></font>'

    -- ช่องใส่คีย์
    local boxFrame = new("Frame", {
        Position = UDim2.fromOffset(18, 172), Size = UDim2.fromOffset(KW - 36, 44),
        BackgroundColor3 = Color3.fromRGB(14, 14, 14), BorderSizePixel = 0, Parent = card,
    }, { corner(14) })
    local boxStroke = new("UIStroke", { Color = LINE, Thickness = 1.5, Parent = boxFrame })
    local box = new("TextBox", {
        Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Text = "", PlaceholderText = "XXXX-XXXX-XXXX-XXXX", PlaceholderColor3 = Color3.fromRGB(95, 95, 95),
        TextColor3 = WHITE, Font = Enum.Font.Code, TextSize = 17, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Center, Parent = boxFrame,
    })
    local err = label(card, "", 0, 220, KW, 16, 12, RED, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)

    -- ปุ่ม ENTER
    local btn = new("TextButton", {
        Position = UDim2.fromOffset(18, 244), Size = UDim2.fromOffset(KW - 36, 44),
        BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, BorderSizePixel = 0, Parent = card,
    }, {
        corner(22),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(205, 205, 205), Color3.fromRGB(255, 255, 255)) }),
    })
    local btnLb = label(btn, "ENTER", 0, 0, KW - 36, 44, 16, Color3.fromRGB(10, 10, 10), Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    pressFx(btn, 0.97)

    -- พิมพ์แล้วแปลงเป็นตัวพิมพ์ใหญ่อัตโนมัติ
    connect(box:GetPropertyChangedSignal("Text"), function()
        local t = box.Text
        local u = t:upper()
        if t ~= u then box.Text = u end
    end)

    -- ความคืบหน้า (0-100)
    local prog = new("NumberValue", { Value = 0, Parent = KeyGui })
    connect(prog.Changed, function(v)
        fill.Size = UDim2.fromScale(v / 100, 1)
        knob.Position = UDim2.fromScale(v / 100, 0.5)
        pct.Text = math.floor(v + 0.5) .. "%"
    end)

    local function norm(str) return ((str:gsub("[%s%-]", "")):upper()) end

    local function shake()
        task.spawn(function()
            for _, dx in ipairs({ -10, 10, -7, 7, -3, 3, 0 }) do
                TweenService:Create(card, TweenInfo.new(0.04), { Position = REST_POS + UDim2.fromOffset(dx, 0) }):Play()
                task.wait(0.045)
            end
        end)
    end

    local busy, done = false, false

    local function onVerified()
        busy, done = false, true
        title.Text, title.TextColor3 = "KEY ACCEPTED", GREEN
        sub.Text, pctSub.Text = "READY TO ENTER", "COMPLETE"
        status.Text = "ยืนยันคีย์สำเร็จ"
        msg1.Text = "ปลดล็อกสำเร็จ"
        msg2.Text = 'กด <font color="#ffffff"><b>ENTER</b></font> เพื่อเข้าใช้งาน'
        boxStroke.Color = GREEN
        ring.Color = GREEN
        local bs = new("UIScale", { Parent = badge })   -- เด้งวงกลมนิดนึงตอนคีย์ผ่าน
        TweenService:Create(bs, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1.12 }):Play()
        task.delay(0.18, function()
            TweenService:Create(bs, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
        end)
        btnLb.Text = "ENTER"
        btn.BackgroundColor3 = WHITE
    end

    local function enterHub()
        KeyState.Unlocked = true
        Persist.Restore()            -- คืนฟังก์ชันที่เคยบันทึกไว้ (หลังปลดล็อกคีย์แล้วเท่านั้น)
        TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { GroupTransparency = 1, Position = REST_POS - UDim2.fromOffset(0, 24) }):Play()
        task.delay(0.3, function()
            pcall(function() KeyGui:Destroy() end)
        end)
        if OPEN_AFTER_KEY then setShown(true) end
    end

    local function submit()
        if busy then return end
        if done then enterHub() return end

        if norm(box.Text) ~= norm(VALID_KEY) then
            err.Text = box.Text == "" and "กรุณาใส่คีย์ก่อน" or "คีย์ไม่ถูกต้อง ลองใหม่อีกครั้ง"
            boxStroke.Color = RED
            shake()
            task.delay(1.2, function()
                if not done then boxStroke.Color = LINE end
            end)
            return
        end

        busy = true
        err.Text = ""
        box:ReleaseFocus()
        box.TextEditable = false
        title.Text = "VERIFYING..."
        sub.Text, pctSub.Text = "CHECKING KEY", "LOADING"
        status.Text = "กำลังตรวจสอบคีย์..."
        btn.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
        task.spawn(function()
            local n = 0
            while busy do
                n = n % 3 + 1
                btnLb.Text = "กำลังตรวจสอบ" .. string.rep(".", n)
                task.wait(0.3)
            end
        end)
        prog.Value = 0
        local tw = TweenService:Create(prog, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            { Value = 100 })
        tw.Completed:Connect(function() onVerified() end)
        tw:Play()
    end

    connect(btn.MouseButton1Click, submit)
    connect(box.FocusLost, function(enterPressed) if enterPressed then submit() end end)

    -- เลื่อนลงมาปรากฏ
    TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { GroupTransparency = 0, Position = REST_POS }):Play()
end

--------------------------------------------------
-- ลากหน้าต่าง
--------------------------------------------------
do
    local dragging, dragInput, startPos, startMouse, dragTarget

    local function clampPos(x, y)
        local vp = ScreenGui.AbsoluteSize
        local sz = Main.AbsoluteSize
        x = math.clamp(x, sz.X / 2, math.max(sz.X / 2, vp.X - sz.X / 2))
        y = math.clamp(y, sz.Y / 2, math.max(sz.Y / 2, vp.Y - sz.Y / 2))
        return x, y
    end

    connect(DragBar.InputBegan, function(i)
        if dragging or UIState.Locked then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, dragInput = true, i
        startPos = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
    end)

    connect(UserInputService.InputChanged, function(i)
        if not dragging then return end
        if dragInput.UserInputType == Enum.UserInputType.Touch then
            if i ~= dragInput then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        local x, y = clampPos(startPos.X + d.X, startPos.Y + d.Y)
        dragTarget = Vector2.new(x, y)      -- ไม่ตั้งตำแหน่งตรง ๆ ให้ค่อย ๆ ไหลตามเอา
    end)

    connect(UserInputService.InputEnded, function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
        end
    end)

    -- ไหลตามนิ้วแบบนุ่ม (ยิ่งใกล้เป้าหมายยิ่งช้าลง)
    connect(RunService.RenderStepped, function(dt)
        if not dragTarget then return end
        local cur = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        local d = dragTarget - cur
        if not dragging and d.Magnitude < 0.5 then
            Main.Position = UDim2.fromOffset(dragTarget.X, dragTarget.Y)
            dragTarget = nil
            return
        end
        local a = 1 - math.exp(-dt * 22)
        local n = cur + d * a
        Main.Position = UDim2.fromOffset(n.X, n.Y)
    end)
end

--------------------------------------------------
-- แตะ 3 นิ้ว "พร้อมกัน" 2 ครั้ง เพื่อเปิด/ปิด (มือถือ)
--   ใช้ได้ตอนกำลังเดินอยู่ (นิ้วที่ค้างบนจอยเดินจะไม่ถูกนับ)
--   นับเฉพาะ "กลุ่มนิ้วที่ลงจอพร้อมกัน" ครบ 3 นิ้วพอดี แล้วยกออกเร็ว ๆ
--------------------------------------------------
do
    local REQUIRED_FINGERS = 3
    local REQUIRED_TAPS    = 2
    local SIMUL_WINDOW     = 0.35  -- 3 นิ้วต้องลงจอห่างกันไม่เกินกี่วินาที
    local MAX_HOLD         = 0.6   -- แตะแล้วยกออกภายในกี่วินาที
    local TAP_GAP          = 1.0   -- แตะครั้งที่ 2 ต้องตามมาภายในกี่วินาที

    local touchGroup = {}          -- นิ้ว -> กลุ่มที่มันอยู่
    local groups = {}              -- กลุ่มที่ยังเปิดรับนิ้วใหม่ / ยังมีนิ้วค้าง
    local tapCount, lastTap = 0, 0

    local function finishGroup(g)
        for i, x in ipairs(groups) do
            if x == g then table.remove(groups, i) break end
        end
        -- กดค้างนาน หรือนิ้วเกิน 3 = ไม่ใช่การแตะ -> ยกเลิกการนับครั้งที่ลงไว้ (เฉพาะถ้ายังเป็นครั้งล่าสุด)
        local now = os.clock()
        if g.counted and not g.fired and g.stamp == lastTap
            and (g.n ~= REQUIRED_FINGERS or (now - g.start) > MAX_HOLD) then
            tapCount = 0
        end
    end

    local function release(input)
        local g = touchGroup[input]
        if not g then return end
        touchGroup[input] = nil
        g.alive -= 1
        if g.alive <= 0 then finishGroup(g) end
    end

    connect(UserInputService.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        local now = os.clock()

        -- เก็บกวาดนิ้วที่จบไปแล้วแต่ไม่ได้ยิงอีเวนต์ (กันค้าง)
        for t in pairs(touchGroup) do
            if t.UserInputState == Enum.UserInputState.End
                or t.UserInputState == Enum.UserInputState.Cancel then
                release(t)
            end
        end

        -- หากลุ่มที่ยังอยู่ในช่วง "ลงจอพร้อมกัน" ถ้าไม่มีก็เริ่มกลุ่มใหม่
        local g
        for _, x in ipairs(groups) do
            if now - x.start <= SIMUL_WINDOW then g = x break end
        end
        if not g then
            g = { start = now, n = 0, alive = 0 }
            table.insert(groups, g)
        end
        g.n += 1
        g.alive += 1
        touchGroup[input] = g

        -- นิ้วที่ 3 แตะลง = นับ 1 แตะทันที (ไม่รอยกนิ้ว) ครั้งที่ 2 -> สลับ UI เลยทันที
        if g.n == REQUIRED_FINGERS and not g.counted then
            g.counted = true
            if now - lastTap > TAP_GAP then tapCount = 0 end
            lastTap = now
            g.stamp = now
            tapCount += 1
            if tapCount >= REQUIRED_TAPS then
                tapCount = 0
                g.fired = true
                toggleUI()
            end
        elseif g.n > REQUIRED_FINGERS and g.counted and not g.fired then
            tapCount = 0   -- เกิน 3 นิ้ว ไม่ใช่ท่านี้
        end
    end)

    connect(UserInputService.InputEnded, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        release(input)
    end)
end

--------------------------------------------------
-- เก็บกวาดเมื่อรันซ้ำ
--------------------------------------------------
local function cleanup()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
    pcall(function() CursorGui:Destroy() end)
    pcall(function() KeyGui:Destroy() end)
    pcall(AFRestore)
    pcall(SpeedRestore)
    pcall(FlyRestore)
    pcall(NoclipRestore)
    pcall(ESPRestore)
    pcall(GunESPRestore)
    pcall(SpectateRestore)
    pcall(ZoomRestore)
    pcall(WarpFlingRestore)
    pcall(WarpFlingSheriffRestore)
    pcall(WarpFlingPlayerRestore)
    pcall(ManualShootRestore)
    pcall(ThrowKnifeRestore)
    pcall(EffectsRestore)
    UserInputService.MouseIconEnabled = true
end
if getgenv then getgenv().LiquidGlassCleanup = cleanup end

return { Window = Main, Pages = pages, Toggle = toggleUI, ShowPage = showPage }
