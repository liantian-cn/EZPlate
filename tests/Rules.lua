-- 模拟副本上下文、专精和单位接口，逐项检查优先级。
local ns, mob, secret = {}, {}, {}
local kind, difficulty, map, lfg, server = "party", 8, 1, 99, 5
local role, playerLevel = "DAMAGER", 88
EZPlateDB = {}
Enum = { PowerType = { Mana = 0 } }
function issecretvalue(value) return value == secret end
function IsInInstance() return kind ~= "none", kind end
function GetInstanceInfo()
    return "", kind, difficulty, nil, nil, nil, nil, map, nil, lfg, nil, server
end
function GetMaximumExpansionLevel() return 12 end
function GetMaxLevelForExpansionLevel() return 90 end
function UnitEffectiveLevel(unit) return unit == "player" and playerLevel or mob.level end
function UnitLevel() return mob.level end
function UnitClassification() return mob.class end
function UnitIsBossMob() return mob.boss end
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
mob.threat = 2
check("boss")
mob = { level = -1, class = "normal" }
check("boss")
mob = { level = 90, class = "normal", job = "PALADIN" }
check("caster")
mob.job, mob.threat = secret, secret
check("normal")
mob.mana = true
check("caster")
UnitHasPowerType, mob.power = nil, 0
check("caster")
mob.power = secret
check("normal")

role = "TANK"
mob = { level = 89, class = "rareelite", threat = 0 }
check("threat")
for status = 1, 3 do
    mob.threat = status
    check("elite")
end
mob.threat, mob.combat, mob.target = nil, true, "other"
check("elite")
mob.target = "party"
check("threat")
mob.combat = false
check("elite")
assert(ns.activeScene.Observe("nameplate1"))
mob.level = 90
loadRules()
check("large")
server = 6
ns.SelectScene()
check("elite")
kind, difficulty, lfg = "raid", 16, nil
assert(not ns.SelectScene() and not EZPlateDB.dungeonInstance)
kind, difficulty = "party", 208
assert(not ns.SelectScene())
difficulty = 1
C_DelvesUI = { HasActiveDelve = function() return true end }
assert(not ns.SelectScene())
C_DelvesUI = nil
for _, id in ipairs({1, 2, 23, 8, 24}) do
    difficulty = id
    assert(ns.SelectScene().id == "dungeon")
    check("boss")
end
print("Rules OK")
