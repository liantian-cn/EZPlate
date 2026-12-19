-- 模拟副本上下文、专精和单位接口，逐项检查优先级。
local ns, mob, secret = {}, {}, {}
local kind, difficulty = "party", 8
local role, playerLevel = "DAMAGER", 90
EZPlateDB = {}
Enum = { PowerType = { Mana = 0 } }
function issecretvalue(value) return value == secret end
function IsInInstance() return kind ~= "none", kind end
function GetInstanceInfo()
    return "", kind, difficulty, nil, nil, nil, nil, 1, nil, 99
end
function UnitEffectiveLevel(unit) return unit == "player" and playerLevel or mob.level end
function UnitClassification() return mob.class end
function UnitClassBase() return mob.job end
function UnitHasPowerType() return mob.mana end
function UnitPowerType() return mob.power end
function UnitThreatSituation() return mob.threat end
function UnitAffectingCombat() return mob.combat end
function UnitIsUnit(_, unit) return unit == mob.target end
function UnitPlayerOrPetInParty() return mob.target == "party" end
function UnitPlayerOrPetInRaid() return mob.target == "raid" end
function IsInRaid() return kind == "raid" end
C_SpecializationInfo = {
    GetSpecialization = function() return 1 end,
    GetSpecializationInfo = function() return nil, nil, nil, nil, role end,
}
local function loadRules()
    ns = {}
    assert(loadfile("Core/Rules.lua"))("EZPlate", ns)
    assert(loadfile("Scenes/Dungeon.lua"))("EZPlate", ns)
    assert(loadfile("Scenes/Delve.lua"))("EZPlate", ns)
    assert(loadfile("Scenes/Raid.lua"))("EZPlate", ns)
    assert(ns.SelectScene().id == "dungeon")
end
local function check(expected)
    local key = ns.activeScene.HealthKey("nameplate1")
    assert(key == expected, key .. " ~= " .. expected)
end
loadRules()
mob = { level = 90, class = "normal" }
check("normal")
mob.class = "elite"
check("elite")
mob.mana = true
check("caster")
mob.level = 91
check("large")
mob.level = 92
check("boss")
mob.threat = 3
check("threat")
role = "HEALER"
check("threat")
for _, spec in ipairs({"DAMAGER", "HEALER", "TANK"}) do
    role = spec
    for status = 1, 2 do
        mob.threat = status
        check("transition")
    end
end
role, mob.threat = "DAMAGER", 0
check("boss")
mob = { level = -1, class = "normal" }
check("boss")
mob = { level = 90, class = "normal", job = "PALADIN" }
check("caster")
mob.job, mob.threat = secret, secret
check("normal")
mob.mana = true
check("caster")
local hasPowerType = UnitHasPowerType
UnitHasPowerType, mob.power = nil, 0
check("caster")
mob.power = secret
check("normal")
UnitHasPowerType = hasPowerType

role = "TANK"
mob = { level = 89, class = "rareelite", threat = 0 }
check("threat")
mob.threat = 3
check("elite")
mob.threat, mob.combat, mob.target = nil, true, "other"
check("elite")
mob.target = "party"
check("threat")
mob.combat = false
check("elite")
playerLevel, mob.level = 45, 46
loadRules()
check("large")
mob.level = 47
check("boss")
mob.level = 45
check("elite")
assert(not EZPlateDB.dungeonInstance)
kind, difficulty = "party", 208
assert(ns.SelectScene().id == "delve")
playerLevel = 90
mob = { class = "elite", level = 90, mana = true, threat = 0 }
check("elite")
mob.level = 91
check("elite")
mob.level = 92
check("boss")
mob.level = 93
check("elite")
mob.level = 90
for class, expected in pairs({
    rare = "rare", rareelite = "rare", worldboss = "boss", minus = "trivial",
    trivial = "trivial", normal = "caster",
}) do
    mob.class = class
    check(expected)
end
mob.class, mob.mana, mob.job = "normal", false, "PALADIN"
check("caster")
mob.job = "WARRIOR"
check("normal")
mob.level = -1
check("boss")
kind = "scenario"
assert(ns.SelectScene().id == "delve")
difficulty = 1
assert(not ns.SelectScene())
C_DelvesUI = { HasActiveDelve = function() return true end }
assert(ns.SelectScene().id == "delve")
kind = "none"
assert(not ns.SelectScene())
kind = "party"
assert(ns.SelectScene().id == "delve")
C_DelvesUI = nil
mob = { class = "elite" }
playerLevel, mob.level = 90, 92
for _, id in ipairs({1, 2, 23, 8, 24}) do
    difficulty = id
    assert(ns.SelectScene().id == "dungeon")
    check("boss")
end
-- 团本单刷不染仇恨，首领判断优先于等级，+2 及以上精英均为大怪。
local count, inRaid = 0, false
function GetNumGroupMembers() return count end
function IsInRaid() return inRaid end
function UnitIsUnit(token, other)
    if token:match("target$") then return other == mob.target end
    return token == "raid1" and other == "player"
end
function UnitGroupRolesAssigned(token)
    if token == "raid1" or token == "raid2" or token == "party1" then return "TANK" end
    return "DAMAGER"
end
function GetPartyAssignment(mark, token)
    return (mark == "MAINTANK" and token == "raid3") or (mark == "MAINASSIST" and token == "raid4")
end
local aggro = { raid1 = 3, raid4 = 3, raidpet2 = 3 }
function UnitThreatSituation(token)
    if token == "player" then return mob.threat end
    return aggro[token]
end
kind, difficulty, role = "raid", 16, "DAMAGER"
assert(ns.SelectScene().id == "raid")
mob = { class = "elite", level = 91, threat = 3 }
check("elite")
mob.mana = true
check("caster")
mob.level = 92
check("large")
mob.class, mob.level = "rareelite", 93
check("large")
function UnitIsBossMob() return mob.boss end
mob.boss = secret
check("large")
mob.boss = true
check("boss")
mob = { class = "normal", level = 90, job = "PALADIN", threat = 2 }
check("caster")
mob.job = nil
check("normal")
mob.level = -1
check("boss")
mob = { class = "worldboss", level = 90, threat = 3 }
check("boss")
count, inRaid = 4, true
ns.activeScene.UpdateRoster()
check("threat")
role = "HEALER"
check("threat")
role = "TANK"
check("boss")
mob.threat = 0
check("threat")
aggro.raid2 = 3
check("boss")
for _, status in ipairs({1, 2}) do
    mob.threat = status
    check("transition")
end
mob.threat, mob.combat, mob.target = nil, true, "raid"
check("boss")
aggro.raid2 = 2
check("threat")
aggro.raid3 = 3
check("boss")
aggro.raid3, mob.target = nil, nil
check("boss")
mob.threat = secret
check("boss")
count, inRaid, mob.threat, aggro.party1 = 2, false, 0, 3
ns.activeScene.UpdateRoster()
check("boss")
aggro.party1 = 0
check("threat")
print("Rules OK")
