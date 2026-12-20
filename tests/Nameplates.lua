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
local kind, headers, delayed, difficulty = "none", {}, nil, 1
C_Timer = { After = function(_, fn) delayed = fn end }
function IsInInstance() return kind ~= "none", kind end
function GetInstanceInfo() return "", kind, difficulty end
local playerLevel = 90
function UnitLevel() return 45 end
function UnitEffectiveLevel(unit) return unit == "player" and playerLevel or units[unit].level end
function UnitClassification(unit) return units[unit].class or "elite" end
function UnitGUID() return "my-guid" end
function UnitName() return "自己" end
local queries = 0
C_Secrets = { ShouldUnitIdentityBeSecret = function(unit) return units[unit].secret end }
C_TooltipInfo = { GetUnit = function(unit)
    queries = queries + 1
    return { lines = units[unit].lines or {} }
end }
function UnitThreatSituation(_, unit) return units[unit].threat end
function UnitClassBase() return "WARRIOR" end
function UnitHasPowerType() return false end
function UnitCastingInfo() return "spell", nil, nil, nil, nil, nil, nil, false end
NamePlateCastingBarMixin = {}
C_SpecializationInfo = { GetSpecialization = function() return nil end }
Enum = { PowerType = { Mana = 0 } }
Enum.TooltipDataLineType = { QuestTitle = 1, QuestPlayer = 2, QuestObjective = 3 }
local title = "|cFFFF9900EZ|r || 姓名板"
C_AddOns = { GetAddOnMetadata = function(addon, key)
    assert(addon == "EZPlate" and key == "Title")
    return title
end }
Settings = { VarType = { String = "string" } }
function CreateSettingsListSectionHeaderInitializer(label) return label end
function Settings.RegisterVerticalLayoutCategory(name)
    return name, { AddInitializer = function(_, label) table.insert(headers, label) end }
end
function Settings.RegisterProxySetting(_, id, _, _, default, get, set)
    return { id = id, default = default, get = get, set = set }
end
function Settings.CreateColorSwatch(_, setting) settings[setting.id] = setting end
function Settings.RegisterAddOnCategory(name) assert(name == (title or "EZPlate")) end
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
local files = {"Core/Rules.lua", "Scenes/Dungeon.lua", "Scenes/Delve.lua", "Scenes/Raid.lua", "Scenes/World.lua",
    "Core/Settings.lua", "Core/Cast.lua", "Core/Nameplates.lua"}
for _, file in ipairs(files) do
    assert(loadfile(file))("EZPlate", ns)
end
fire("ADDON_LOADED", "Other")
EZPlateDB.scenes = { world = { questColorVersion = 2, colors = { quest = "00B2C6" } } }
fire("ADDON_LOADED", "EZPlate")
assert(settings.EZPLATE_WORLD_COLOR_QUEST.get() == "ff00E5FF")
assert(EZPlateDB.scenes.world.questColorVersion == nil)
local world = ns.scenes[4]
local cyan = { questColorUpdated = true, colors = { quest = "00FFFF" } }
world.MigrateColors(cyan)
assert(cyan.colors.quest == nil)
cyan.colors.quest = "00FFFF"
world.MigrateColors(cyan)
assert(cyan.colors.quest == "00FFFF")
local custom = { questColorVersion = 2, colors = { quest = "123456" } }
world.MigrateColors(custom)
assert(custom.colors.quest == "123456")
custom.colors.quest = "00B2C6"
world.MigrateColors(custom)
assert(custom.colors.quest == "00B2C6")
fire("PLAYER_ENTERING_WORLD")
local unit = "nameplate1"
local texture, frame = add(unit, 91)
assert(texture.color == "C656FE" and frame.castBar.color == "native")
assert(table.concat(headers, ",") == "五人本,地下堡,团本,户外" and settings.EZPLATE_DUNGEON_COLOR_NORMAL.get() == "ff7F7F80")
assert(EZPlateDB.colors.normal == "aabbcc")
for _, key in ipairs({"NORMAL", "ELITE", "LARGE", "BOSS", "CASTER", "THREAT", "TRANSITION", "INTERRUPTIBLE", "LOCKED"}) do
    assert(settings["EZPLATE_DUNGEON_COLOR_" .. key])
end
kind = "party"
delayed()
assert(not registered.QUEST_LOG_UPDATE and not registered.UNIT_HEALTH)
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
local count, otherRole, otherThreat = 0, "TANK", 3
function UnitAffectingCombat() return false end
function GetNumGroupMembers() return count end
function IsInRaid() return true end
function UnitIsUnit(token) return token == "raid1" end
function UnitGroupRolesAssigned() return otherRole end
function GetPartyAssignment() return false end
function UnitThreatSituation(token, target)
    if token == "raid2" then return otherThreat end
    return units[target].threat
end
C_SpecializationInfo.GetSpecialization = function() return 1 end
C_SpecializationInfo.GetSpecializationInfo = function() return nil, nil, nil, nil, "TANK" end
kind = "raid"
fire("PLAYER_ENTERING_WORLD")
assert(texture.color == "21A91E" and boss.color == "C656FE")
settings.EZPLATE_RAID_COLOR_ELITE.set("ff234567")
settings.EZPLATE_RAID_COLOR_INTERRUPTIBLE.set("ff112233")
assert(texture.color == "234567" and frame.castBar.color == "112233")
assert(EZPlateDB.scenes.raid.colors.elite == "234567" and EZPlateDB.scenes.dungeon.colors.elite == "21A91E")
count = 2
fire("GROUP_ROSTER_UPDATE")
assert(texture.color == "234567")
otherThreat = 0
fire("UNIT_THREAT_LIST_UPDATE", unit)
assert(texture.color == "FD373C")
otherThreat = 3
fire("UNIT_THREAT_LIST_UPDATE", unit)
assert(texture.color == "234567")
otherRole = "DAMAGER"
fire("ROLE_CHANGED_INFORM")
assert(texture.color == "FD373C")
count = 0
fire("GROUP_ROSTER_UPDATE")
assert(texture.color == "234567")
C_SpecializationInfo.GetSpecialization = function() return nil end
for _, other in ipairs({"scenario", "interior", "neighbourhood", "arena", "pvp"}) do
    kind = other
    fire("PLAYER_ENTERING_WORLD")
    assert(not registered.ROLE_CHANGED_INFORM and not registered.PLAYER_ROLES_ASSIGNED)
    assert(texture.color == "native" and frame.castBar.color == "native")
end
large.set("ff987654")
assert(texture.color == "native")
kind = "party"
fire("PLAYER_ENTERING_WORLD")
assert(texture.color == "987654" and frame.castBar.color == "FEF412")
kind, difficulty = "scenario", 208
fire("PLAYER_ENTERING_WORLD")
assert(ns.activeScene.id == "delve" and texture.color == "C656FE" and boss.color == "DD88FE")
units[unit].threat = 3
fire("UNIT_THREAT_SITUATION_UPDATE", unit)
assert(texture.color == "C656FE")
settings.EZPLATE_DELVE_COLOR_ELITE.set("ffabcdef")
settings.EZPLATE_DELVE_COLOR_INTERRUPTIBLE.set("ff112233")
assert(texture.color == "ABCDEF" and frame.castBar.color == "112233")
assert(EZPlateDB.scenes.delve.colors.elite == "ABCDEF" and EZPlateDB.scenes.dungeon.colors.elite == "21A91E")
for _, flag in ipairs({"neutral", "denied"}) do
    units[unit][flag] = true
    fire("UNIT_FACTION", unit)
    assert(texture.color == "native" and frame.castBar.color == "native")
    units[unit][flag] = nil
    fire("UNIT_FACTION", unit)
    assert(texture.color == "ABCDEF" and frame.castBar.color == "112233")
end
difficulty = 1
kind = "none"
fire("PLAYER_ENTERING_WORLD")
local mob = units[unit]
assert(texture.color == "C656FE" and frame.castBar.color == "native")
mob.lines = { { type = 3, leftText = "收集狼皮：3/10" } }
for class, color in pairs({worldboss = "DD88FE", rareelite = "FF9900", rare = "FF9900", elite = "C656FE"}) do
    mob.class = class
    fire("UNIT_CLASSIFICATION_CHANGED", unit)
    assert(texture.color == color and queries == 0)
    mob.denied = true
    fire("UNIT_HEALTH", unit)
    assert(texture.color == "7F7F80")
    mob.denied = nil
end
settings.EZPLATE_WORLD_COLOR_RARE.set("ffabcdef")
assert(EZPlateDB.scenes.world.colors.rare == "ABCDEF" and EZPlateDB.scenes.world.colors.rareElite == "FF9900")
assert(EZPlateDB.scenes.dungeon.colors.large == "987654")
mob.class, mob.neutral = "normal", true
fire("UNIT_FACTION", unit)
assert(texture.color == "00E5FF")
fire("UNIT_HEALTH", unit)
assert(queries == 1)
mob.lines = {{type = 3, leftText = "10/10"}, {type = 3, leftText = "100%"},
    {type = 2, leftText = "自己", guid = "other"}, {type = 3, leftText = "0/1"}}
fire("QUEST_LOG_UPDATE")
assert(texture.color == "native")
healthHook(frame)
assert(queries == 2)
table.insert(mob.lines, {type = 1})
table.insert(mob.lines, {type = 3, leftText = "进度：45%"})
fire("QUEST_LOG_UPDATE")
assert(texture.color == "00E5FF")
mob.secret = true
fire("QUEST_LOG_UPDATE")
assert(texture.color == "native" and queries == 3)
mob.secret = nil
mob.lines = {{type = 2, guid = "my-guid"}, {type = 3, leftText = "0/1"}}
healthHook(frame)
assert(texture.color == "00E5FF")
for _, flag in ipairs({"player", "controlled", "dead", "friendly"}) do
    mob[flag] = true
    fire("UNIT_FLAGS", unit)
    assert(texture.color == "native")
    mob[flag] = nil
    healthHook(frame)
    assert(texture.color == "00E5FF")
end
fire("NAME_PLATE_UNIT_REMOVED", unit)
healthHook(frame)
assert(texture.color == "native" and frame.castBar.color == "native")
mob.lines = {}
fire("NAME_PLATE_UNIT_ADDED", unit)
assert(texture.color == "native")
title = nil
ns.InitSettings()
print("Nameplate lifecycle OK")
