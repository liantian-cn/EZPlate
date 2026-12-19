-- 用原生框体替身检查入口事件、染色恢复和框体复用。
local events, registered, units, plates = {}, {}, {}, {}
local healthHook
function issecretvalue() return false end
function CreateFrame() return events end
function events:RegisterEvent(event) registered[event] = true end
function events:UnregisterEvent(event) registered[event] = nil end
function events:SetScript(_, callback) self.callback = callback end
local function fire(event, unit)
    assert(registered[event], event)
    events:callback(event, unit)
end

function hooksecurefunc(name, fn)
    assert(name == "CompactUnitFrame_UpdateHealthColor")
    healthHook = fn
end
function UnitIsPlayer(unit) return units[unit].player end
function UnitPlayerControlled(unit) return units[unit].controlled end
function UnitIsDead(unit) return units[unit].dead end
function UnitIsTapDenied(unit) return units[unit].denied end
function UnitCanAttack(_, unit) return not units[unit].friendly end
function UnitIsEnemy(_, unit) return not units[unit].friendly end
function UnitSelectionType(unit) return units[unit].neutral and 2 or 0 end
C_NamePlate = { GetNamePlateForUnit = function(unit) return plates[unit] end }

local ns, settings = {}, {}
local base, pvp, castUpdates = 90, false, 0
Settings = { VarType = { String = "string" } }
function Settings.RegisterVerticalLayoutCategory(name) return name end
function Settings.RegisterProxySetting(_, id, _, _, default, get, set)
    return { id = id, default = default, get = get, set = set }
end
function Settings.CreateColorSwatch(_, setting) settings[setting.id] = setting end
function Settings.RegisterAddOnCategory(name) assert(name == "EZPlate") end
function CreateColorFromHexString(argb)
    assert(#argb == 8)
    return { GetRGB = function() return argb:sub(3) end }
end
function ns.InitCast() end
function ns.RefreshCast() castUpdates = castUpdates + 1 end
function ns.ResetContext() base, ns.pvp = 90, pvp end
function ns.Observe(unit)
    if units[unit].level < base then
        base = units[unit].level
        return true
    end
end
function ns.HealthKey(unit)
    if units[unit].threat then return "threat" end
    return units[unit].level > base and "large" or "elite"
end

local function add(unit, level)
    local texture = { color = "native" }
    function texture:SetVertexColor(color) self.color = color end
    local bar = {}
    function bar:GetStatusBarTexture() return texture end
    function bar:GetStatusBarColor() return "native" end
    local frame = { unit = unit, healthBar = bar }
    function frame:IsForbidden() return false end
    units[unit] = { level = level }
    plates[unit] = { UnitFrame = frame, IsForbidden = frame.IsForbidden }
    fire("NAME_PLATE_UNIT_ADDED", unit)
    return texture, frame
end

EZPlateDB = { colors = { large = "bad", normal = "aabbcc" } }
assert(loadfile("Settings.lua"))("EZPlate", ns)
assert(loadfile("EZPlate.lua"))("EZPlate", ns)
fire("ADDON_LOADED", "Other")
fire("ADDON_LOADED", "EZPlate")
fire("PLAYER_ENTERING_WORLD")
local unit = "nameplate1"
local texture, frame = add(unit, 90)
assert(texture.color == "21A91E" and castUpdates > 0)
assert(settings.EZPLATE_COLOR_NORMAL.get() == "ffAABBCC")
for _, key in ipairs({"NORMAL", "ELITE", "LARGE", "BOSS", "CASTER", "THREAT", "INTERRUPTIBLE", "LOCKED"}) do
    assert(settings["EZPLATE_COLOR_" .. key])
end
add("nameplate2", 89)
assert(texture.color == "C656FE")
local large = settings.EZPLATE_COLOR_LARGE
large.set("00123456")
assert(texture.color == "123456" and EZPlateDB.colors.large == "123456")
large.set(large.default)
assert(texture.color == "C656FE")
units[unit].threat = true
fire("UNIT_THREAT_LIST_UPDATE", unit)
assert(texture.color == "FD373C")
units[unit].threat = false
healthHook(frame)
assert(texture.color == "C656FE")

for _, flag in ipairs({"player", "controlled", "dead", "denied", "friendly", "neutral"}) do
    units[unit][flag] = true
    fire("UNIT_FACTION", unit)
    assert(texture.color == "native", flag)
    units[unit][flag] = nil
    healthHook(frame)
    assert(texture.color == "C656FE", flag)
end
pvp = true
fire("PLAYER_ENTERING_WORLD")
assert(texture.color == "native")
pvp = false
fire("PLAYER_ENTERING_WORLD")
assert(texture.color == "C656FE")
fire("NAME_PLATE_UNIT_REMOVED", unit)
healthHook(frame)
assert(texture.color == "native")
print("Nameplate lifecycle OK")
