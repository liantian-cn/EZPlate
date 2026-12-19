local _, ns = ...
local world = {
    id = "world",
    label = "户外",
    colorSpecs = {
        { key = "tapped", defaultHex = "7F7F80", label = "灰名（无击杀归属）" },
        { key = "boss", defaultHex = "DD88FE", label = "世界首领" },
        { key = "rareElite", defaultHex = "FF9900", label = "稀有精英" },
        { key = "rare", defaultHex = "FF9900", label = "稀有" },
        { key = "elite", defaultHex = "C656FE", label = "精英" },
        { key = "quest", defaultHex = "00E5FF", label = "任务怪" },
    },
}
table.insert(ns.scenes, world)

function world.MigrateColors(config)
    -- 只重置两个试色版本保存的默认值，清除标记后不再迁移。
    if config.questColorVersion == 2 and config.colors.quest == "00B2C6" then
        config.colors.quest = nil
    elseif config.questColorUpdated and config.colors.quest == "00FFFF" then
        config.colors.quest = nil
    end
    config.questColorUpdated = nil
    config.questColorVersion = nil
end

function world.Matches(info)
    return info.zone == "none" and info.kind == "none"
end

local questCache = {}
function world.ClearCache(unit)
    if unit then
        questCache[unit] = nil
    else
        questCache = {}
    end
end

local function unfinished(text)
    if issecretvalue(text) or not text then return false end
    local current, total = text:match("(%d+)%s*/%s*(%d+)")
    if current and tonumber(current) < tonumber(total) then return true end
    local percent = text:match("(%d+)%s*%%")
    return percent ~= nil and tonumber(percent) < 100
end

local function hasObjective(lines)
    local types = Enum.TooltipDataLineType
    local mine = true
    for _, line in ipairs(lines) do
        if line.type == types.QuestTitle then
            mine = true
        elseif line.type == types.QuestPlayer then
            -- 有玩家分组时只看自己的进度，优先用 GUID 区分跨服同名玩家。
            if not issecretvalue(line.guid) and line.guid then
                mine = line.guid == UnitGUID("player")
            else
                mine = not issecretvalue(line.leftText) and line.leftText == UnitName("player")
            end
        elseif mine and line.type == types.QuestObjective and unfinished(line.leftText) then
            return true
        end
    end
    return false
end

local function isQuestTarget(unit)
    if C_Secrets.ShouldUnitIdentityBeSecret(unit) then return false end
    if questCache[unit] == nil then
        local info = C_TooltipInfo.GetUnit(unit)
        if not info or not info.lines then return false end
        questCache[unit] = hasObjective(info.lines)
    end
    return questCache[unit]
end

local classes = { worldboss = "boss", rareelite = "rareElite", rare = "rare", elite = "elite" }
function world.HealthKey(unit)
    if UnitIsTapDenied(unit) then return "tapped" end
    local key = classes[UnitClassification(unit)]
    if key then return key end
    if isQuestTarget(unit) then return "quest" end
    return nil
end

world.events = {
    QUEST_LOG_UPDATE = function()
        world.ClearCache()
        ns.RefreshAll()
    end,
    UNIT_HEALTH = function(unit)
        ns.RefreshHealth(unit)
    end,
}
