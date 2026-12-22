# 朝圣城（Pilgrim）

本图移植自 [Azure Peak 贡献者的 Jagged Jaw](https://github.com/Azure-Peak/Azure-Peak/tree/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/_maps/map_files/jagged_jaw)，上游提交为 `799a487ce2f45bd926d322fe3bd39f6cde4a3fdb`。原始地图的 Git 对象为 `8079199cb679ec15065feb8253f4a1308874a3ef`。

地图保留 320 × 380 × 5 的原有地形和建筑布局。Ratwood 中文分支调整了职业设施、出生地标、区域归属、物件、机关与通道，使用五区任务规则。朝圣城沿用岩丘的其余职业配置，取消男爵、男爵家臣和先锋守卒，设城卫 8 席、城卫队长 1 席。冒险者从主图南岸进入。劳役营、地下城和共用地图沿用 Ratwood 配置。

地图注册名为 `jagged_jaw`，投票键为 `Pilgrim`。本地玩法适配位于 `modular_z121/maps/jagged_jaw/`。更新地图时保留本图的出入口配对、房间钥匙编号、王座厅的单向门及禁传送地毯。

## 梦者与深渊圣所

绘梦师 1 人、执墨者 4 人、海卫 2 人在开局和中途加入时都从深渊圣所出生。大教堂东侧的街门 `(172,90,3)` 通往地窖楼梯。街门、圣所内门和通往下水道的两道门共用绘梦师钥匙。东侧材料箱用宝库钥匙开启，西侧画布箱默认未锁，绘梦师可用首领钥匙上锁。

梦泉位于 `(175,94,2)`，北侧的聚能符文位于 `(175,96,2)`。祭台拉杆与梦泉共用 `dreampool` 机关编号。保留泉心的 3 × 3 格暗流和外围一圈青砖，仪式只计算距泉心两格的参与者和材料。

## 朝圣城专用附图

两张附图取自同一上游提交。仅朝圣城通过 `other_z` 加载，均单独分配地图层，避免按绝对坐标生成植被时偏移。

| 本地文件 | Azure Peak 来源及 Git 对象 | 适配内容 |
| --- | --- | --- |
| `wretch_coast.dmm` | [弃民海岸](https://github.com/Azure-Peak/Azure-Peak/blob/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/_maps/map_files/otherz/wretch_coast.dmm) · `9a19a51114f509c602df7f03697fb960b61a8c74` | 保留 132 × 128 × 3 的强盗营地、吸血鬼庄园和弃民据点。主图分别有 2、3、6 组往返通道。 |
| `pilgrim_lichlair.dmm` | [CentCom](https://github.com/Azure-Peak/Azure-Peak/blob/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/_maps/map_files/generic/CentCom.dmm) · `74c05ad81bce8768194ca0c89e35ccbf2632e369` | 提取 `lich_start` 及其子区域的 939 格，向东平移 6 格，外围以虚空填充。玩家巫妖通过独立的一组通道往返，主图巫妖首领仍在原王座厅。 |

原图装备、资源和工作设施按 Ratwood 职业适配。巫妖由出生配装发放大师法杖。弃民商店的维丝莉和旁边的铜面共用铜面货单与 50% 加价规则。黑市引航机位于店外空地，周围八格留给交货垫。酒馆大厅的大契约台账仅在地图坐标 `(157,148,3)` 单独设为图层 3，显示在石桌上方。

## 素材与署名

以下图标来自 Azure Peak 贡献者，版本与地图一致。使用 MapMerge2 提取所需状态，保留原始帧和时序，存放于 [朝圣城模块](../../../modular_z121/maps/jagged_jaw/)。

- [structure.dmi](https://github.com/Azure-Peak/Azure-Peak/blob/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/icons/roguetown/misc/structure.dmi) 的猫商人动画保存为 `vheslie.dmi`。
- [decoration.dmi](https://github.com/Azure-Peak/Azure-Peak/blob/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/icons/roguetown/misc/decoration.dmi) 的齐佐派、十神和阿斯特拉塔旗帜保存为 `outpost_banners.dmi`。
- [valuable.dmi](https://github.com/Azure-Peak/Azure-Peak/blob/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/icons/roguetown/items/valuable.dmi) 的图腾、天平和方尖碑保存为 `outpost_valuables.dmi`。

原作者与贡献记录见[上游地图历史](https://github.com/Azure-Peak/Azure-Peak/commits/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/_maps/map_files/jagged_jaw/jagged_jaw.dmm)。沿用[上游许可声明](https://github.com/Azure-Peak/Azure-Peak/blob/799a487ce2f45bd926d322fe3bd39f6cde4a3fdb/README.md#license)及 [Ratwood 许可声明](../../../README.md#license)。代码按各自适用的 GPL v3 或 AGPL v3 授权，未另行说明的素材依 [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) 署名并以相同方式共享。
