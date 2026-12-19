-- 暴雪姓名板施法条替身：覆盖旧版直挂和新版容器两种路径。
local unit = "nameplate1"
local cast, channel, eligible, hooks = nil, nil, true, {}
local ns = {
    Eligible = function(token) return eligible and token == unit end,
    activeScene = { colors = { interruptible = "yellow", locked = "grey" } },
}
NamePlateCastingBarMixin = {}
for _, method in ipairs({"OnEvent", "UpdateBarFillTexture", "FinishSpell"}) do
    NamePlateCastingBarMixin[method] = function() end
end
function hooksecurefunc(_, name, callback) hooks[name] = callback end
function UnitCastingInfo() return "cast", nil, nil, nil, nil, nil, nil, cast end
function UnitChannelInfo() return "channel", nil, nil, nil, nil, nil, channel end
function issecretvalue() return false end

local texture = {}
function texture:SetVertexColorFromBoolean(flag, yes, no)
    assert(flag ~= nil)
    self.color = flag and yes or no
end
function texture:SetVertexColor(color) self.color = color end
local bar = { unit = unit }
function bar:GetStatusBarTexture() return texture end
function bar:GetStatusBarColor() return "native", 1, 1, 1 end
function bar:IsForbidden() return false end
function bar:IsShown() return true end
local frame = { unit = unit, castBar = bar, IsForbidden = bar.IsForbidden }

assert(loadfile("Core/Cast.lua"))("EZPlate", ns)
ns.InitCast()
local function check(expected)
    ns.RefreshCast(frame)
    assert(texture.color == expected, tostring(texture.color) .. " ~= " .. expected)
end
bar.casting, cast = true, false
hooks.OnEvent(bar, "UNIT_SPELLCAST_START")
assert(texture.color == "yellow")
cast = true
check("grey")
cast = nil
check("native")
frame.castBar, frame.CastBarsContainer = nil, { castBar = bar }
bar.casting, bar.channeling, channel = nil, true, false
check("yellow")
eligible = false
check("native")
eligible, channel = true, true
check("grey")
bar.channeling, channel = nil, nil
hooks.FinishSpell(bar)
assert(texture.color == "native")
print("Cast colors OK")
