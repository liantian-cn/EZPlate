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
    if name == NamePlateCastingBarMixin then return end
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
local kind, header, delayed = "none"
C_Timer = { After = function(_, fn) delayed = fn end }
function IsInInstance() return kind ~= "none", kind end
function GetInstanceInfo() return "", kind, 1 end
local playerLevel = 90
function UnitLevel() return 45 end
function UnitEffectiveLevel(unit) return unit == "player" and playerLevel or units[unit].level end
function UnitClassification() return "elite" end
function UnitThreatSituation(_, unit) return units[unit].threat end
function UnitClassBase() return "WARRIOR" end
function UnitHasPowerType() return false end
function UnitCastingInfo() return "spell", nil, nil, nil, nil, nil, nil, false end
NamePlateCastingBarMixin = {}
C_SpecializationInfo = { GetSpecialization = function() return nil end }
Enum = { PowerType = { Mana = 0 } }
Settings = { VarType = { String = "string" } }
function CreateSettingsListSectionHeaderInitializer(label) return label end
function Settings.RegisterVerticalLayoutCategory(name)
    return name, { AddInitializer = function(_, label) assert(not header); header = label end }
end
function Settings.RegisterProxySetting(_, id, _, _, default, get, set)
    return { id = id, default = default, get = get, set = set }
end
function Settings.CreateColorSwatch(_, setting) settings[setting.id] = setting end
function Settings.RegisterAddOnCategory(name) assert(name == "EZPlate") end
function CreateColorFromHexString(argb)
    assert(#argb == 8)
    return { GetRGB = function() return argb:sub(3) end }
end

local function add(unit, level)
    local texture = { color = "native" }
    function texture:SetVertexColor(color) self.color = color end
    local bar = {}
    function bar:GetStatusBarTexture() return texture end
    function bar:GetStatusBarColor() return "native" end
    local frame = { unit = unit, healthBar = bar }
    function frame:IsForbidden() return false end
    local cast = { unit = unit, casting = true, color = "native", IsForbidden = frame.IsForbidden }
    function cast:GetStatusBarTexture() return self end
    function cast:SetVertexColorFromBoolean(flag, yes, no) self.color = (flag and yes or no):GetRGB() end
    cast.SetVertexColor, cast.GetStatusBarColor = texture.SetVertexColor, bar.GetStatusBarColor
    frame.castBar = cast
    units[unit] = { level = level }
    plates[unit] = { UnitFrame = frame, IsForbidden = frame.IsForbidden }
    fire("NAME_PLATE_UNIT_ADDED", unit)
    return texture, frame
end

EZPlateDB = { colors = { large = "bad", normal = "aabbcc" }, dungeonInstance = { difficulty = 1, level = 45 } }
local files = {"Core/Rules.lua", "Scenes/Dungeon.lua", "Core/Settings.lua", "Core/Cast.lua", "Core/Nameplates.lua"}
for _, file in ipairs(files) do
    assert(loadfile(file))("EZPlate", ns)
end
fire("ADDON_LOADED", "Other")
fire("ADDON_LOADED", "EZPlate")
fire("PLAYER_ENTERING_WORLD")
local unit = "nameplate1"
local texture, frame = add(unit, 91)
assert(texture.color == "native" and frame.castBar.color == "native")
assert(header == "五人本" and settings.EZPLATE_DUNGEON_COLOR_NORMAL.get() == "ff7F7F80")
assert(EZPlateDB.colors.normal == "aabbcc")
for _, key in ipairs({"NORMAL", "ELITE", "LARGE", "BOSS", "CASTER", "THREAT", "TRANSITION", "INTERRUPTIBLE", "LOCKED"}) do
    assert(settings["EZPLATE_DUNGEON_COLOR_" .. key])
end
kind = "party"
delayed()
assert(texture.color == "C656FE" and frame.castBar.color == "FEF412")
assert(EZPlateDB.dungeonInstance == nil)
add("nameplate2", 45)
local boss = add("nameplate3", 92)
assert(boss.color == "DD88FE" and texture.color == "C656FE")
playerLevel = 91
fire("PLAYER_LEVEL_CHANGED")
assert(texture.color == "21A91E" and boss.color == "C656FE")
playerLevel = 90
fire("UNIT_LEVEL", "player")
assert(texture.color == "C656FE" and boss.color == "DD88FE")
local large = settings.EZPLATE_DUNGEON_COLOR_LARGE
large.set("00123456")
assert(texture.color == "123456" and EZPlateDB.scenes.dungeon.colors.large == "123456")
assert(EZPlateDB.colors.large == "bad")
large.set(large.default)
assert(texture.color == "C656FE")
units[unit].threat = 1
fire("UNIT_THREAT_SITUATION_UPDATE", unit)
assert(texture.color == "FF9900")
local transition = settings.EZPLATE_DUNGEON_COLOR_TRANSITION
transition.set("ff123abc")
assert(texture.color == "123ABC" and EZPlateDB.scenes.dungeon.colors.transition == "123ABC")
transition.set(transition.default)
units[unit].threat = 3
fire("UNIT_THREAT_LIST_UPDATE", unit)
assert(texture.color == "FD373C")
units[unit].threat = 2
fire("UNIT_THREAT_LIST_UPDATE", unit)
assert(texture.color == "FF9900")
units[unit].threat = 0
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
for _, other in ipairs({"raid", "scenario", "none", "arena", "pvp"}) do
    kind = other
    fire("PLAYER_ENTERING_WORLD")
    assert(texture.color == "native" and frame.castBar.color == "native")
end
large.set("ff987654")
assert(texture.color == "native")
kind = "party"
fire("PLAYER_ENTERING_WORLD")
assert(texture.color == "987654" and frame.castBar.color == "FEF412")
fire("NAME_PLATE_UNIT_REMOVED", unit)
healthHook(frame)
assert(texture.color == "native" and frame.castBar.color == "native")
print("Nameplate lifecycle OK")
