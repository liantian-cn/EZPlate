local addonName, ns = ...

local settings = _G.Settings

local function registerColor(category, scene, spec, saved)
    local key = spec.key
    local hex = saved[key]
    if type(hex) ~= "string" or not hex:match("^%x%x%x%x%x%x$") then
        hex = spec.defaultHex
    end
    saved[key] = hex:upper()
    scene.colors[key] = CreateColorFromHexString("ff" .. saved[key])

    -- 原生色块读写 AARRGGBB；插件只保存 RGB，不修改姓名板透明度。
    local setting = settings.RegisterProxySetting(
        category,
        ("EZPLATE_" .. scene.id .. "_COLOR_" .. key):upper(),
        settings.VarType.String,
        spec.label,
        "ff" .. spec.defaultHex,
        function() return "ff" .. saved[key] end,
        function(value)
            saved[key] = value:sub(3):upper()
            scene.colors[key] = CreateColorFromHexString("ff" .. saved[key])
            if ns.activeScene == scene then ns.RefreshAll() end
        end
    )
    settings.CreateColorSwatch(category, setting, "点击选择颜色，取消会恢复修改前的颜色。")
end

function ns.InitSettings()
    local db = _G.EZPlateDB
    if type(db.scenes) ~= "table" then db.scenes = {} end
    local title = C_AddOns.GetAddOnMetadata(addonName, "Title")
    if not title or title == "" then title = addonName end
    local category, layout = settings.RegisterVerticalLayoutCategory(title)
    for _, scene in ipairs(ns.scenes) do
        -- 新场景不继承旧版全局配色；旧数据保留以便回退。
        local config = db.scenes[scene.id]
        if type(config) ~= "table" then
            config = {}
            db.scenes[scene.id] = config
        end
        if type(config.colors) ~= "table" then config.colors = {} end
        if scene.MigrateColors then scene.MigrateColors(config) end
        scene.colors = {}
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(scene.label))
        for _, spec in ipairs(scene.colorSpecs) do
            registerColor(category, scene, spec, config.colors)
        end
    end
    settings.RegisterAddOnCategory(category)
end
