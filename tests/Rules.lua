-- 模拟副本上下文、专精和单位接口，逐项检查优先级。
local ns, mob, secret = {}, {}, {}
local kind, difficulty, map, lfg, server = "party", 8, 1, 99, 5
local role, playerLevel = "DAMAGER", 88
EZPlateDB = {}
Enum = { PowerType = { Mana = 0 } }
function issecretvalue(value) return value == secret end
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
    assert(loadfile("Rules.lua"))("EZPlate", ns)
    ns.ResetContext()
end
local function check(expected)
    local key = ns.HealthKey("nameplate1")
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
assert(ns.Observe("nameplate1"))
mob.level = 90
loadRules()
check("large")
server = 6
ns.ResetContext()
check("elite")
kind, difficulty, lfg = "raid", 16, nil
ns.ResetContext()
check("large")
mob.level = 89
check("elite")
mob.boss = true
check("boss")
kind, difficulty = "scenario", 208
ns.ResetContext()
mob.level = 86
assert(ns.Observe("nameplate1"))
mob.level = 88
check("boss")
kind, difficulty = "none", 0
ns.ResetContext()
assert(not ns.Observe("nameplate1") and not EZPlateDB.instance)
check("elite")
kind = "arena"
ns.ResetContext()
assert(ns.pvp)
print("Rules OK")
