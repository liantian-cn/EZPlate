local _, ns = ...
local raid = {
    id = "raid",
    label = "团本",
    Eligible = ns.IsHostileMob,
    colorSpecs = ns.groupColorSpecs,
}
table.insert(ns.scenes, raid)

function raid.Matches(info)
    return info.inInstance and info.kind == "raid" and not info.inDelve
end

local grouped = false
local tanks = {}

function raid.UpdateRoster()
    local count = GetNumGroupMembers()
    grouped = count > 1
    tanks = {}
    if not grouped then return end

    -- 单刷和小队进团本时不能假定存在 raidN 单位。
    local inRaid = IsInRaid()
    local prefix = inRaid and "raid" or "party"
    local last = inRaid and count or count - 1
    for i = 1, last do
        local member = prefix .. i
        if not UnitIsUnit(member, "player") and
            (UnitGroupRolesAssigned(member) == "TANK" or GetPartyAssignment("MAINTANK", member)) then
            tanks[#tanks + 1] = member
        end
    end
end

local function refreshRoles()
    raid.UpdateRoster()
    ns.RefreshAll()
end

raid.events = {
    PLAYER_ROLES_ASSIGNED = refreshRoles,
    ROLE_CHANGED_INFORM = refreshRoles,
}

local function otherTankHasAggro(unit)
    -- 只缓存名单，换坦时实时查询仇恨；不能根据怪物临时点名推断。
    for _, tank in ipairs(tanks) do
        local threat = UnitThreatSituation(tank, unit)
        if not issecretvalue(threat) and threat == 3 then return true end
    end
    return false
end

function raid.HealthKey(unit)
    if grouped then
        local threat = ns.ThreatColorKey(unit, otherTankHasAggro)
        if threat then return threat end
    end

    local class, level = UnitClassification(unit), UnitEffectiveLevel(unit)
    if class == "worldboss" or level == -1 then return "boss" end
    if UnitIsBossMob then
        local boss = UnitIsBossMob(unit)
        if not issecretvalue(boss) and boss then return "boss" end
    end
    local elite = ns.IsElite(class)
    if elite and level >= UnitEffectiveLevel("player") + 2 then return "large" end
    if ns.IsCaster(unit) then return "caster" end
    return elite and "elite" or "normal"
end
