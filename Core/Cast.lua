local _, ns = ...
local tinted = {}

local function restore(bar)
    if bar and tinted[bar] and not bar:IsForbidden() then
        local texture = bar:GetStatusBarTexture()
        if texture then texture:SetVertexColor(bar:GetStatusBarColor()) end
        tinted[bar] = nil
    end
end

local function refresh(bar)
    local colors = ns.activeScene and ns.activeScene.colors
    if not colors or not colors.interruptible or not colors.locked then return restore(bar) end
    if not bar or bar:IsForbidden() then return end
    local texture = bar:GetStatusBarTexture()
    if not texture then return end
    local locked
    if ns.Eligible(bar.unit) then
        if bar.channeling then
            locked = select(7, UnitChannelInfo(bar.unit))
        elseif bar.casting then
            locked = select(8, UnitCastingInfo(bar.unit))
        end
    end
    -- 秘密布尔值交给原生纹理接口处理，不在 Lua 中判断其真假。
    if issecretvalue(locked) or locked ~= nil then
        texture:SetVertexColorFromBoolean(locked, colors.locked, colors.interruptible)
        tinted[bar] = true
    else
        restore(bar)
    end
end

function ns.RestoreCast(frame)
    restore((frame.CastBarsContainer or frame).castBar)
end

function ns.RefreshCast(frame)
    local container = frame.CastBarsContainer or frame
    refresh(container.castBar)
end

function ns.InitCast()
    -- 原生事件处理完成后，施法和引导标记才与当前技能一致。
    hooksecurefunc(NamePlateCastingBarMixin, "OnEvent", refresh)
    hooksecurefunc(NamePlateCastingBarMixin, "FinishSpell", refresh)
end
