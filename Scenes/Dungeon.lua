local _, ns = ...
local dungeon = {
    id = "dungeon",
    label = "五人本",
    colorSpecs = {
        { key = "normal", defaultHex = "7F7F80", label = "普通怪" },
        { key = "elite", defaultHex = "21A91E", label = "普通精英（中怪）" },
        { key = "large", defaultHex = "C656FE", label = "大怪" },
        { key = "boss", defaultHex = "DD88FE", label = "首领" },
        { key = "caster", defaultHex = "AFFE24", label = "法系目标" },
        { key = "threat", defaultHex = "FD373C", label = "仇恨告警（抢仇恨或坦克失仇恨）" },
        { key = "interruptible", defaultHex = "FEF412", label = "可打断施法" },
        { key = "locked", defaultHex = "9A9F9D", label = "不可打断施法" },
    },
}
table.insert(ns.scenes, dungeon)

function dungeon.Matches(info)
    return info.zone ~= "none" and info.zone ~= "neighbourhood" and info.zone ~= "interior"
        and info.kind == "party" and info.difficulty ~= 208
        and not (C_DelvesUI and C_DelvesUI.HasActiveDelve and C_DelvesUI.HasActiveDelve())
end

local instance

function dungeon.UpdateContext(info)
    local level = UnitEffectiveLevel("player")
    if info.lfg and info.lfg > 0 then
        level = GetMaxLevelForExpansionLevel(GetMaximumExpansionLevel())
    end
    -- 等级缓存独立于账号配色，仅在重载同一副本时沿用。
    local last = EZPlateDB.dungeonInstance
    if type(last) == "table" and last.map == info.map and last.difficulty == info.difficulty
        and last.server == info.server and last.lfg == info.lfg
        and type(last.level) == "number" and last.level > 0 then
        level = math.min(level, last.level)
    end
    instance = { map = info.map, difficulty = info.difficulty, server = info.server, lfg = info.lfg, level = level }
    EZPlateDB.dungeonInstance = instance
end

function dungeon.Leave()
    instance = nil
    EZPlateDB.dungeonInstance = nil
end

function dungeon.Observe(unit)
    if not ns.IsElite(UnitClassification(unit)) then return false end
    local level = UnitLevel(unit)
    if level > 0 and level < instance.level then
        instance.level = level
        return true
    end
    return false
end

function dungeon.HealthKey(unit)
    if ns.ThreatWarning(unit) then return "threat" end
    local level, class = UnitEffectiveLevel(unit), UnitClassification(unit)
    local elite = ns.IsElite(class)
    if level == -1 or class == "worldboss" then return "boss" end
    if elite and level == instance.level + 2 then return "boss" end
    if elite and level == instance.level + 1 then return "large" end
    if ns.IsCaster(unit) then return "caster" end
    return elite and "elite" or "normal"
end
