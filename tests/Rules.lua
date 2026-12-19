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
kind, difficulty = "raid", 16
assert(not ns.SelectScene() and not EZPlateDB.dungeonInstance)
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
print("Rules OK")
