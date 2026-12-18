local U="dragon2012y-create"
local R="urban-goggles"
local B="https://raw.githubusercontent.com/"
  ..U.."/"..R.."/main/"

local function f(n)
  local o,b=pcall(function()
    return game:HttpGet(B..n.."?t="..os.time())
  end)
  return o and type(b)=="string" and b or ""
end

if getgenv().DragonHubCleanup then
  pcall(getgenv().DragonHubCleanup)
end

if f("status.txt"):find("DISABLED") then
  print("[DragonHub] ปิดแล้ว")
  return
end

local v=f("version.txt"):gsub("%s+","")
local old=getgenv().DragonHubVersion

if not old or (v~="" and v~=old) then
  local s=f("main.lua")
  if #s>500 then
    s=s..[[

getgenv().DragonHubCleanup=function()
  for _,c in ipairs(connections) do
    pcall(function() c:Disconnect() end)
  end
  local fns={SpeedRestore,FlyRestore,
    NoclipRestore,EffectsRestore,
    ESPRestore,GunESPRestore,
    SpectateRestore,WarpFlingRestore,
    WarpFlingSheriffRestore,
    ManualShootRestore}
  for _,fn in ipairs(fns) do
    if fn then pcall(fn) end
  end
  local p=(gethui and gethui()) or CoreGui
  local names={GUI_NAME,"DragonShootBtn"}
  for _,n in ipairs(names) do
    local g=p:FindFirstChild(n)
    if g then g:Destroy() end
  end
end
]]
    getgenv().DragonHubVersion=
      v~="" and v or tostring(os.time())
    loadstring(s,"@DragonHub")()
  end
end

task.spawn(function()
  while true do
    task.wait(30)
    if f("status.txt"):find("DISABLED") then
      if getgenv().DragonHubCleanup then
        pcall(getgenv().DragonHubCleanup)
      end
      return
    end
  end
end)

local q=queue_on_teleport
  or queueonteleport
  or (syn and syn.queue_on_teleport)
if q then
  pcall(function()
    q('loadstring(game:HttpGet("'..B
      ..'loader.lua?t='..os.time()..'"))()')
  end)
end
