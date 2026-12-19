local _, ns = ...
local base, raid, instance

function ns.ResetContext()
    local _, kind, difficulty, _, _, _, _, map, _, lfg, _, server = GetInstanceInfo()
    ns.pvp = kind == "arena" or kind == "pvp"
    raid = kind == "raid"
    base = UnitEffectiveLevel("player")
    instance = nil
    if kind == "party" or difficulty == 208 then
        if difficulty ~= 208 and lfg and lfg > 0 then
            base = GetMaxLevelForExpansionLevel(GetMaximumExpansionLevel())
        end
        -- 同副本重载时保留下调后的基准；切换地图、难度或实例则重新观察。
        local last = EZPlateDB.instance
        if type(last) == "table" and last.map == map and last.difficulty == difficulty
            and last.server == server and last.lfg == lfg
            and type(last.level) == "number" and last.level > 0 then
            base = math.min(base, last.level)
        end
        instance = { map = map, difficulty = difficulty, server = server, lfg = lfg, level = base }
    end
    EZPlateDB.instance = instance
end

local function isElite(class)
    return class == "elite" or class == "rareelite"
end

function ns.Observe(unit)
    if not instance or not isElite(UnitClassification(unit)) then return false end
    local level = UnitLevel(unit)
    if level > 0 and level < base then
        base = level
        instance.level = level
        return true
    end
    return false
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

local function warning(unit)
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

local function caster(unit)
    local mana
    if UnitHasPowerType then
        mana = known(UnitHasPowerType(unit, Enum.PowerType.Mana))
    else
        mana = known(UnitPowerType(unit)) == Enum.PowerType.Mana
    end
    return mana or known(UnitClassBase(unit)) == "PALADIN"
end

function ns.HealthKey(unit)
    if warning(unit) then return "threat" end
    local level, class = UnitEffectiveLevel(unit), UnitClassification(unit)
    local elite = isElite(class)
    if level == -1 or class == "worldboss" then return "boss" end
    if raid then
        if UnitIsBossMob(unit) then return "boss" end
        if elite and level >= base + 2 then return "large" end
    elseif elite then
        if level == base + 2 then return "boss" end
        if level == base + 1 then return "large" end
    end
    if caster(unit) then return "caster" end
    return elite and "elite" or "normal"
end
