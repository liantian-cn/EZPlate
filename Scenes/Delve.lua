local _, ns = ...
local delve = {
    id = "delve",
    label = "地下堡",
    Eligible = ns.IsHostileMob,
    colorSpecs = {
        { key = "boss", defaultHex = "DD88FE", label = "首领" },
        { key = "rare", defaultHex = "FF9900", label = "稀有及稀有精英" },
        { key = "elite", defaultHex = "C656FE", label = "精英" },
        { key = "caster", defaultHex = "AFFE24", label = "法系目标" },
        { key = "normal", defaultHex = "21A91E", label = "普通怪" },
        { key = "trivial", defaultHex = "7F7F80", label = "弱小怪物" },
        { key = "interruptible", defaultHex = "FEF412", label = "可打断施法" },
        { key = "locked", defaultHex = "9A9F9D", label = "不可打断施法" },
    },
}
table.insert(ns.scenes, delve)

function delve.Matches(info)
    return info.inDelve
end

function delve.HealthKey(unit)
    local class, level = UnitClassification(unit), UnitEffectiveLevel(unit)
    if class == "worldboss" or level == -1 then return "boss" end
    if class == "elite" and level == UnitEffectiveLevel("player") + 2 then return "boss" end
    if class == "rare" or class == "rareelite" then return "rare" end
    if class == "elite" then return "elite" end
    if class == "trivial" or class == "minus" then return "trivial" end
    -- 仅普通怪预判法系；精英实际施法时由施法条提示能否打断。
    if class == "normal" then
        return ns.IsCaster(unit) and "caster" or "normal"
    end
    return nil
end
