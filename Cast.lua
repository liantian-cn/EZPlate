local _, ns = ...
local tinted = {}

local function refresh(bar)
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
        texture:SetVertexColorFromBoolean(locked, ns.colors.locked, ns.colors.interruptible)
        tinted[bar] = true
    elseif tinted[bar] then
        texture:SetVertexColor(bar:GetStatusBarColor())
        tinted[bar] = nil
    end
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
