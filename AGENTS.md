# EZPlate

## 显示与场景

- 只给暴雪原生姓名板的血条、施法条填充纹理染色。不要照搬 Platynator 隐藏 `UnitFrame`、自建血条的做法，也不要为追求纯色替换原生材质。退出场景、单位失去资格或框体回收时须恢复原色。
- 正式服与 Forever 共用一套 API。`.opencode/opencode.jsonc` 的 `wow-ui-source` 是 12.2.0 参考镜像，不是 `EZPlate.toc` 的目标版本清单。
- 副本内难度 208 或 `C_DelvesUI.HasActiveDelve()` 命中即地下堡（含巢穴），即使类型为 `party` 也不能进入五人本规则。两者均排除灰名和中立怪。户外要求 `zone` 和 `kind` 都是 `none`。场景专属事件用 `scene.events`，不要与核心事件重名。
- `EZPlate.toc` 决定加载顺序。新场景在 `Core/Rules.lua` 后、`Core/Settings.lua` 前加入，同时更新 `tests/Nameplates.lua` 的 `files`。按 `Scenes/Dungeon.lua` 注册到 `ns.scenes`：先匹配者生效，注册顺序也是原生设置父页的分组顺序。
- `scene.id` 是存档键。账号配色存于 `EZPlateDB.scenes[scene.id].colors`，不继承旧 `EZPlateDB.colors`。`HealthKey` 返回 `nil` 恢复原色，其他键须列入 `colorSpecs`。仅同时配置 `interruptible`、`locked` 才染施法条。

## 易回归的规则

- 户外：灰名 → 世界首领 → 稀有精英 → 稀有 → 精英 → 任务 → 原色。稀有两档同色但独立保存。任务只看本人未完成的 Tooltip 数字进度；任务日志更新、换区和姓名板回收须清缓存。
- 地下堡不染仇恨。`-1`、`worldboss`、有效等级恰好 +2 的 `elite` 为首领；不分 +1 大怪。`rare` 和 `rareelite` 共用稀有色，仅 `normal` 预判法系。施法条沿用五人本判断，配色独立。
- 团本按副本类型 `raid` 匹配，不能用 `IsInRaid()` 判断场景。骷髅、`worldboss`、可读的 `UnitIsBossMob` 判首领，其他精英 ≥ +2 为大怪。单刷关闭仇恨；组队时首领也参与。仅其他坦克职责或 `MAINTANK` 仇恨为 3 时免除坦克失仇恨告警，恢复分类色，仍保留 1/2 过渡色。
- 五人本血条优先级：仇恨色 → 首领 → 大怪 → 法系 → 其他精英 → 普通。双方都用 `UnitEffectiveLevel`，精英相对玩家恰好 +1 为大怪、+2 为首领；`-1` 或 `worldboss` 也算首领。不要恢复最低精英 `UnitLevel` 缓存：曾把基准压到 45，导致 91 级精英染绿。
- `UnitThreatSituation` 的 `0` 与 `nil` 不等价。坦克 `0` 即告警，即使怪物无目标；仅 `nil` 时检查是否在战斗中且目标属于己方。非坦克 `3` 告警，所有职责 `1/2` 用过渡色。安全或仇恨值受限时回到怪物分类色。
- 法力或可读的 `PALADIN` 只用于预判法系。施法条看本次 `notInterruptible`（施法第 8、引导第 7 返回值），不看玩家打断 CD。秘密布尔值直接交给 `SetVertexColorFromBoolean`，不能用 Lua 判断真假；`true` 对应不可打断。

## 本机验证（仓库根目录，PowerShell）

```powershell
D:\luacheck\luacheck.exe --no-cache --config D:\luacheck\.luacheckrc Core Scenes --globals EZPlateDB --read-globals NamePlateCastingBarMixin issecretvalue C_SpecializationInfo.GetSpecialization C_SpecializationInfo.GetSpecializationInfo UnitHasPowerType C_DelvesUI.HasActiveDelve C_Secrets.ShouldUnitIdentityBeSecret CreateSettingsListSectionHeaderInitializer

$lua = Get-ChildItem "$env:LOCALAPPDATA\npm-cache\_npx\*\node_modules\fengari-node-cli\src\lua-cli.js" | Select-Object -First 1 -ExpandProperty FullName
foreach ($file in 'tests/Rules.lua','tests/Cast.lua','tests/Nameplates.lua') {
    $out = & C:\node\node.exe $lua $file
    if ($LASTEXITCODE -or !$out -or $out -notmatch 'OK$') { throw $file }
    $out
}
```

- 单测可在设置 `$lua` 后运行 `& C:\node\node.exe $lua tests/Rules.lua`。各脚本会替换 WoW 全局函数，须分进程运行。Fengari 是 Lua 5.3 模拟环境，不能代替游戏内 `/reload` 验证原生钩子、秘密值与实际色差。
