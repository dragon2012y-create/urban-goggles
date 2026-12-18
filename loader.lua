local USER = "dragon2012y-create"
local REPO = "urban-goggles"
local BRANCH = "main"
local BASE = "https://raw.githubusercontent.com/" .. USER .. "/" .. REPO .. "/" .. BRANCH .. "/"

local function fetch(name)
    local ok, body = pcall(function()
        return game:HttpGet(BASE .. name .. "?t=" .. os.time())
    end)
    return ok and type(body) == "string" and body or nil
end

-- 1) เช็คสถานะเปิด/ปิดจากระยะไกล
local status = fetch("status.txt")
if status and status:find("DISABLED") then
    print("[DragonHub] ปิดใช้งานจากระยะไกล")
    if getgenv().DragonHubCleanup then pcall(getgenv().DragonHubCleanup) end
    return
end

-- 2) เช็คเวอร์ชัน อัปเดตอัตโนมัติ
local remoteVer = fetch("version.txt")
remoteVer = remoteVer and remoteVer:gsub("%s+", "") or nil
local localVer = getgenv().DragonHubVersion

if (not localVer) or (remoteVer and remoteVer ~= localVer) then
    local src = fetch("main.lua")
    if src and #src > 500 then
        getgenv().DragonHubVersion = remoteVer or tostring(os.time())
        loadstring(src, "@DragonHubMain")()
    end
end

-- 3) รันตัวเองใหม่หลังวาปข้ามเกม
local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
if q then
    pcall(function()
        q('loadstring(game:HttpGet("' .. BASE .. 'loader.lua?t=' .. os.time() .. '"))()')
    end)
end
