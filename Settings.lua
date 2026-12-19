local addonName, ns = ...

-- 颜色设置项：顺序即原生设置页中的显示顺序，默认值为 6 位 RGB HEX。
local COLOR_SPECS = {
    { key = "normal", defaultHex = "7F7F80", label = "普通怪" },
    { key = "elite", defaultHex = "21A91E", label = "普通精英（中怪）" },
    { key = "large", defaultHex = "C656FE", label = "大怪" },
    { key = "boss", defaultHex = "DD88FE", label = "首领" },
    { key = "caster", defaultHex = "AFFE24", label = "法系目标" },
    { key = "threat", defaultHex = "FD373C", label = "仇恨告警（抢仇恨或坦克失仇恨）" },
    { key = "interruptible", defaultHex = "FEF412", label = "可打断施法" },
    { key = "locked", defaultHex = "9A9F9D", label = "不可打断施法" },
}

ns.colors = {}
local settings = _G.Settings

local function registerColor(category, spec, saved)
    local key = spec.key
    local hex = saved[key]
    if type(hex) ~= "string" or not hex:match("^%x%x%x%x%x%x$") then
        hex = spec.defaultHex
    end
    saved[key] = hex:upper()
    ns.colors[key] = CreateColorFromHexString("ff" .. saved[key])

    -- 原生色块读写 AARRGGBB；插件只保存 RGB，不修改姓名板透明度。
    local setting = settings.RegisterProxySetting(
        category,
        "EZPLATE_COLOR_" .. string.upper(key),
        settings.VarType.String,
        spec.label,
        "ff" .. spec.defaultHex,
        function() return "ff" .. saved[key] end,
        function(value)
            saved[key] = value:sub(3):upper()
            ns.colors[key] = CreateColorFromHexString("ff" .. saved[key])
            ns.RefreshAll()
        end
    )
    settings.CreateColorSwatch(category, setting, "点击选择颜色，取消会恢复修改前的颜色。")
end

function ns.InitSettings()
    local db = _G.EZPlateDB
    if type(db.colors) ~= "table" then
        db.colors = {}
    end
    local category = settings.RegisterVerticalLayoutCategory(addonName)
    for _, spec in ipairs(COLOR_SPECS) do
        registerColor(category, spec, db.colors)
    end
    settings.RegisterAddOnCategory(category)
end
