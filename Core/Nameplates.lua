local addonName, ns = ...
local events = CreateFrame("Frame")
local plates = {}
local tinted = {}

function ns.Eligible(unit)
    return ns.activeScene ~= nil and unit and unit:match("^nameplate%d+$")
        and not UnitIsPlayer(unit) and not UnitPlayerControlled(unit)
        and not UnitIsDead(unit) and not UnitIsTapDenied(unit)
        and UnitCanAttack("player", unit) and UnitIsEnemy("player", unit)
        and UnitSelectionType(unit) ~= 2
end

-- 只染填充纹理，保留暴雪记录的状态条颜色，方便框体复用时恢复。
local function restore(bar)
    if bar and tinted[bar] then
        tinted[bar] = nil
        local texture = bar:GetStatusBarTexture()
        if texture then texture:SetVertexColor(bar:GetStatusBarColor()) end
    end
end

local function paintHealth(frame)
    if frame:IsForbidden() then return end
    local unit = frame.unit
    if issecretvalue(unit) or not unit or plates[unit] ~= frame then return end
    local bar = frame.healthBar
    if not bar or not bar:GetStatusBarTexture() then return end

    if ns.Eligible(unit) then
        local scene = ns.activeScene
        local color = scene.colors[scene.HealthKey(unit)]
        bar:GetStatusBarTexture():SetVertexColor(color:GetRGB())
        tinted[bar] = true
    else
        restore(bar)
    end
end

function ns.RefreshAll()
    for unit, frame in pairs(plates) do
        if not frame:IsForbidden() and frame.unit == unit then
            paintHealth(frame)
            ns.RefreshCast(frame)
        end
    end
end

local function updateContext()
    local scene = ns.SelectScene()
    -- 先确定整批姓名板的基准，再统一着色，避免受遍历顺序影响。
    if scene and scene.Observe then
        for unit in pairs(plates) do
            if ns.Eligible(unit) then scene.Observe(unit) end
        end
    end
    ns.RefreshAll()
end

local function onUnitChanged(unit)
    local frame = plates[unit]
    if not frame or frame:IsForbidden() or frame.unit ~= unit then return end
    local scene = ns.activeScene
    if scene and scene.Observe and ns.Eligible(unit) and scene.Observe(unit) then
        ns.RefreshAll()
    else
        paintHealth(frame)
        ns.RefreshCast(frame)
    end
end

local function onEvent(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        local plate = C_NamePlate.GetNamePlateForUnit(unit, false)
        if plate and not plate:IsForbidden() then
            plates[unit] = plate.UnitFrame
            onUnitChanged(unit)
        end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local frame = plates[unit]
        if frame and not frame:IsForbidden() then
            restore(frame.healthBar)
            ns.RestoreCast(frame)
        end
        plates[unit] = nil
    elseif event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE"
        or event == "UNIT_TARGET" then
        if plates[unit] then paintHealth(plates[unit]) end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA"
        or event == "PLAYER_DIFFICULTY_CHANGED"
        or event == "PLAYER_LEVEL_UP" or event == "INSTANCE_GROUP_SIZE_CHANGED"
        or (event == "UNIT_LEVEL" and unit == "player") then
        updateContext()
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
            -- 过图时副本信息可能稍晚才就绪。
            C_Timer.After(0.25, updateContext)
        end
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "PLAYER_REGEN_ENABLED"
        or event == "PLAYER_REGEN_DISABLED" or event == "GROUP_ROSTER_UPDATE" then
        ns.RefreshAll()
    else
        onUnitChanged(unit)
    end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    if type(EZPlateDB) ~= "table" then EZPlateDB = {} end
    ns.InitSettings()
    ns.InitCast()
    hooksecurefunc("CompactUnitFrame_UpdateHealthColor", paintHealth)
    self:SetScript("OnEvent", onEvent)
    for _, event in ipairs({
        "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
        "UNIT_LEVEL", "UNIT_CLASSIFICATION_CHANGED", "UNIT_FACTION", "UNIT_FLAGS",
        "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_TARGET",
        "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "INSTANCE_GROUP_SIZE_CHANGED",
        "PLAYER_LEVEL_UP", "PLAYER_DIFFICULTY_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "GROUP_ROSTER_UPDATE",
        "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    }) do
        self:RegisterEvent(event)
    end
end)
