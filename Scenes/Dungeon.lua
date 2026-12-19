local _, ns = ...
local dungeon = {
    id = "dungeon",
    label = "五人本",
    colorSpecs = ns.groupColorSpecs,
}
table.insert(ns.scenes, dungeon)

function dungeon.Matches(info)
    return info.inInstance and info.kind == "party" and not info.inDelve
end

dungeon.Eligible = ns.IsHostileMob

function dungeon.HealthKey(unit)
    local threatColor = ns.ThreatColorKey(unit)
    if threatColor then return threatColor end
    local level, class = UnitEffectiveLevel(unit), UnitClassification(unit)
    local elite = ns.IsElite(class)
    if level == -1 or class == "worldboss" then return "boss" end
    if elite then
        -- 缩放副本中双方都用有效等级，其他怪物的原始等级不参与分档。
        local difference = level - UnitEffectiveLevel("player")
        if difference == 2 then return "boss" end
        if difference == 1 then return "large" end
    end
    if ns.IsCaster(unit) then return "caster" end
    return elite and "elite" or "normal"
end
