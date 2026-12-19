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
        { key = "transition", defaultHex = "FF9900", label = "仇恨过渡（仇恨不稳定）" },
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

function dungeon.Eligible(unit)
    return not UnitIsTapDenied(unit) and UnitIsEnemy("player", unit) and UnitSelectionType(unit) ~= 2
end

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
