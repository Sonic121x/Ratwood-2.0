# 远航（Voyager）

选择常规地图投票中的「远航」开局。地图的内部名称为 `Voyage`，投票配置为 `map voyager`。岩丘仍是默认地图。要临时关闭投票，可只撤下 [maps.txt](../../../config/maps.txt) 中的远航 `votable`，已选定的下一局需另行处理。

## 从主船登岛

1. 到主船第四层的船舵，主图坐标为 `(62,52,4)`。船员均可在舵旁操作。选择海图上的岛或「驶往」设置航线，也可用八向按钮手动操舵。改向会退出自动航行，停船会清空目标。
2. 驶入距目标岛 30 个海图单位以内的范围后会尝试放艇。收到靠岸通知后，到主船第二层北舷的 `(56,64,2)` 乘艇。船体位置在整局中固定，海图坐标、岸景和接驳状态会随航程变化。
3. 在岛上沿南岸道路向北走可找到长梯。普通矿洞可逐层上下，遗迹长梯直达本岛的马西奥斯碎片。返程沿原路到南岸小艇。岛上开采、存放和探索的结果在离港后保留。
4. 舵手可在海图上清点人数。离港时若还有在线玩家滞留，系统会询问是否继续。人员变化会重新清点。取消时保留通道，确认后留岛者需等主船回来。船员可以直接再访同一座岛，条件是离港满 30 秒且曾距原岛至少 100 个海图单位。再次驶入 30 单位以内才可靠岸。

以上坐标均为源图内相对层号。服务器还会加载公共层，实际层号取自地标。

## 加载位置

| 文件 | 用途 |
| --- | --- |
| [主配置](../../../_maps/voyager.json) 和 [主图](../../../_maps/map_files/voyager/voyager.dmm) | 四层 200 × 200 地图，西南象限为主船，其余三个象限放岛。 |
| [附图一](../../../_maps/map_files/voyager/island_batch.json)、[附图二](../../../_maps/map_files/voyager/island_batch2.json) | 通过 `other_z` 各载入一次 [群岛底图](../../../_maps/map_files/voyager/islands.dmm)。每组独占四层，各有四个岛位，共计 11 个岛位。 |
| [地图子系统](../../../code/controllers/subsystem/mapping.dm) 和 [岛位登记](islands.dm) | 在主图与附图齐备后、原子批量初始化前读取地标。每个 100 × 100 象限四周各保留一格海雾，内部 98 × 98。以起点三维坐标构成岛屿标识。只有生成成功的岛才进入海图。 |
| [地形](terrain.dm)、[聚落](settlements.dm)、[岛屿模板](../../../_maps/templates/voyager_features/) | 平原、沙漠、冻原、血肉四种地貌。底下两层为矿洞或遗迹，第三层为岛面，第四层放高地和屋顶。第一座岛必带遗迹，其余各按 30% 概率抽取。远航跳过公共地下城，保留遗迹模板内的四向标记，供本地地下城生成器拼接。 |
| [船舵](navigation.dm) 和 [海图](chart.dm) | 主船共享航向、速度、目的地及离港记录。浏览器界面调用现有 BYOND 浏览器和消息接口。服务器复查操作者、指令版本和确认时的接驳状态。 |
| [接驳](berth.dm)、[艇身饰件](boat_trim.dm) 和 [小艇](../../../_maps/map_files/voyager/island_boat.dmm) | 仅停靠时载入 8 × 5 模板，投影取景靠近北舷。先检查岸线，再建双向连接。失败或离港时恢复本次更换的地块，清除本次放置的饰件、接驳点和投影。 |
| [职业](jobs.dm) 与 [职业对照](jobs.md) | 开局船长限一位，农人和矿工各 1,000 个名额，铁匠和守墓人不限。船长使用君主的内部键，禁用的骑士队长与其分开。 |
| [船体物件](ship_objects.dm)、[船上类型对照](ship_types.md)、[附图类型对照](island_types.md) | 保留原有工位与航点，采用本地开采、战利品、熔炼、锻造、储备、钥匙和邮件机制。水管与起锚绞盘作为陈设。 |

## 适配范围与检查

- 地形生成沿用原版的分层结构、地貌权重和模板，使用本地插值噪声、预留的南岸停靠区和中央道路。五档难度按权重抽取，每档取过一次后重置。海图坐标在两个轴的 ±750 范围内，岛心相距大于 60，避免停靠范围重叠。这些调整会改变原版的具体随机布局。
- 未引入另一套物品和职业框架。没有对应角色的禁用项、替代工位、分支限制与装备差异列在对照表中。地图不指定陆地威胁区域，依赖陆上据点的事件受限。海上货船沿用原图航点，和登岸小艇分开调度。
- [模块入口](../../_load.dm) 载入航海模块。[地图编译入口](../../../_maps/_basemap.dm) 在 `ALL_MAPS` 下各包含一次主图、底图和小艇，构建脚本在 `ALL_TEMPLATES` 下收集 22 个岛屿模板。平时由地图配置和模板加载器按需加载。
- [地图显示](../../Translation/interface/stat_panel.dm)、[地址显示](../../Translation/world/building_labels.dm) 与 [岛名及矿藏](../../Translation/world/voyager_display.dm) 保留逻辑键。远航的[婚配限制](../../../code/__HELPERS/lordmarriage.dm)、[登船通告](../../../code/modules/jobs/job_types/_job.dm)和[迟入名额](../../../code/modules/mob/dead/new_player/new_player.dm)只作用于本图或专属职业。
- 编译可核对 DM 与地图引用。开局生成时间、多玩家同舵、登岛拖带、洞内滞留警告、直接返航与跨岛资源保留仍需实机确认。

## 本次移植的静态核对

地图使用 TGM 列格式。主船与群岛底图每张均为 800 列，每列 200 格，分四层，共 160,000 格。接驳艇为 8 列，每列 5 格。若工具只报告列起点 `y = 1`，可依据 [地图读取器](../../../code/modules/mapping/reader.dm) 中 `gridSet.ycrd += length(gridLines) - 1` 和 mapmerge2 解析的实际列高核对。底图的四个标记位于第一层的 `(1,1)`、`(1,101)`、`(101,1)`、`(101,101)`，主图将第一个位置换成主船标记。

使用仓库构建脚本编译 `dm -DALL_MAPS -DALL_TEMPLATES`，加载了三份远航地图、22 份岛屿模板，结果为 0 错误、0 警告。随后使用 dm-mcp 重新解析并以普通配置编译 `roguetown.dme`，结果为 0 错误、0 警告。dreamchecker 报告 0 项诊断。未启动游戏服务器或执行测试流程。

## 来源与许可

本移植以 [Monkestation/Vanderlin 的固定版本](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc) 为准，提交为 `e10440c83f07d1f21f11790e4b8cc10937cd4ebc`。原始船体来自 quackjack 的 [Covus Cruiser](https://github.com/CausticCove/Caustic-Cove-Main/pull/103)，dwasint 在 [Vanderlin #3514](https://github.com/Monkestation/Vanderlin/pull/3514) 中为 Voyage 改编，Syndro101 在 [#4663](https://github.com/Monkestation/Vanderlin/pull/4663) 中重制。舵轮与海图资源可追溯至 dwasint 的[引入提交](https://github.com/Monkestation/Vanderlin/commit/c30236b61c5a605418839bc731ed0d94db35c0ea)。提交记录仅说明资源来源。

- [地图配置](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/voyager.json)、[船体、附图和职业表](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/map_files/voyager)、[航海子系统](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/code/controllers/subsystem/voyage.dm)、[舵轮与生成器](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/code/modules/mapping/voyage)。
- [洞口与遗迹](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/templates/voyager_features)、[12 份聚落房屋](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/templates/settlement_pieces)、[8 份 Kalypso 景观](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/kalypso)。本地模板保留文件名，调整为 Ratwood 类型和显示文本。
- [helm.dmi](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/icons/obj/helm.dmi)、[overmap.dmi](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/icons/obj/overmap.dmi)、[map.jpg](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/html/map.jpg) 与来自 [Vanderlin 图标目录](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/icons) 的[船体、设施和树木贴图](icons/)。船舱晾衣架使用的 `structure.dmi` 在本地改名为 `ship_structure.dmi`。
- [船舶背景音乐](sound/) 取自 [Vanderlin 的区域音频](https://github.com/Monkestation/Vanderlin/tree/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/sound/music/area)。上甲板和中甲板共用 `topdeckdrone.ogg`，贵族舱使用 `nobledeckdrone.ogg`，船牢使用 `shipbrig.ogg`。四处昼夜均通过 Ratwood 的 `AMB_BOAT` 循环播放船声。两段船声与原版音频数据一致，只有编码器备注不同。音乐和环境音分别受对应音量设置控制，停船时也可听到。
- 遵循 [Vanderlin 的许可说明](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/README.md#license) 与 [Ratwood 的许可说明](../../../README.md#license)。本次改编的现代代码遵循 GNU AGPL v3，未另行标示的美术资源遵循 [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)。
