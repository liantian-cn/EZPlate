local _, ns = ...
-- 注册顺序也是设置页分组顺序。没有匹配场景时只显示暴雪原色。
ns.scenes = {}

function ns.SelectScene()
    local _, zone = IsInInstance()
    local _, kind, difficulty = GetInstanceInfo()
    local inInstance = zone ~= "none" and zone ~= "neighbourhood" and zone ~= "interior"
    -- 五人本和地下堡共用一次判定，避免地下堡被 party 类型抢先匹配。
    local inDelve = inInstance and (difficulty == 208
        or (C_DelvesUI and C_DelvesUI.HasActiveDelve and C_DelvesUI.HasActiveDelve()))
    local info = { zone = zone, kind = kind, difficulty = difficulty, inInstance = inInstance, inDelve = inDelve }
    for _, scene in ipairs(ns.scenes) do
        if scene.Matches(info) then
            ns.activeScene = scene
            return scene
        end
    end
    ns.activeScene = nil
end

function ns.IsHostileMob(unit)
    return not UnitIsTapDenied(unit) and UnitIsEnemy("player", unit) and UnitSelectionType(unit) ~= 2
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

function ns.ThreatColorKey(unit)
    local threat = UnitThreatSituation("player", unit)
    if issecretvalue(threat) then return nil end
    -- 仇恨过渡色对所有职责通用，稳定后再按职责判断是否告警。
    if threat == 1 or threat == 2 then return "transition" end
    local spec = C_SpecializationInfo.GetSpecialization()
    local role = spec and select(5, C_SpecializationInfo.GetSpecializationInfo(spec))
    if role == "TANK" then
        if threat == 0 or (threat == nil and targetsGroup(unit)) then return "threat" end
    elseif threat == 3 then
        return "threat"
    end
    return nil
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
