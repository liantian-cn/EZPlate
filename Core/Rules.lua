local _, ns = ...
-- 注册顺序也是设置页分组顺序。没有匹配场景时只显示暴雪原色。
ns.scenes = {}

function ns.SelectScene()
    local _, zone = IsInInstance()
    local _, kind, difficulty, _, _, _, _, map, _, lfg, _, server = GetInstanceInfo()
    local info = { zone = zone, kind = kind, difficulty = difficulty, map = map, lfg = lfg, server = server }
    local selected
    for _, scene in ipairs(ns.scenes) do
        if scene.Matches(info) then
            selected = scene
            break
        end
    end
    local previous = ns.activeScene
    if previous and previous ~= selected and previous.Leave then previous.Leave() end
    ns.activeScene = selected
    if selected and selected.UpdateContext then selected.UpdateContext(info) end
    return selected
end

local function known(value)
    return not issecretvalue(value) and value
end

local function targetsGroup(unit)
    if not UnitAffectingCombat(unit) then return false end
    local target = unit .. "target"
    return known(UnitIsUnit(target, "player")) or known(UnitIsUnit(target, "pet"))
        or known(UnitPlayerOrPetInParty(target))
        or (IsInRaid() and known(UnitPlayerOrPetInRaid(target)))
end

function ns.ThreatWarning(unit)
    local threat = UnitThreatSituation("player", unit)
    if issecretvalue(threat) or threat == 1 or threat == 2 then return false end
    local spec = C_SpecializationInfo.GetSpecialization()
    local role = spec and select(5, C_SpecializationInfo.GetSpecializationInfo(spec))
    if role == "TANK" then
        return threat == 0 or (threat == nil and targetsGroup(unit))
    else
        return threat == 3
    end
end

function ns.IsCaster(unit)
    local mana
    if UnitHasPowerType then
        mana = known(UnitHasPowerType(unit, Enum.PowerType.Mana))
    else
        mana = known(UnitPowerType(unit)) == Enum.PowerType.Mana
    end
    return mana or known(UnitClassBase(unit)) == "PALADIN"
end

function ns.IsElite(class)
    return class == "elite" or class == "rareelite"
end
