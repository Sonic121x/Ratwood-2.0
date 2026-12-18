# 远航主船的类型对照与交互

上游基线为 [Monkestation/Vanderlin 的 voyager.dmm](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/map_files/voyager/voyager.dmm)。本地对应 [主图](../../../_maps/map_files/voyager/voyager.dmm)、[专用地形和物件](ship_objects.dm) 及 [岗位配置](jobs.dm)。下文中的坐标均取自这张主图，顺序为 `(x, y, z)`，未计入附图装载后的层号偏移。

原图尺寸为 200 × 200 × 4，包含 605 种类型。其中 196 种沿用原路径，391 种改用下方列出的本地路径，另有 18 种门锁辅助物件写入了门和箱子的属性。相同的目标类型可以对应多个来源。地标、门锁和物件的数量据地图文本统计，不代表已经运行过游戏。

## 航海和开局

- `/obj/effect/landmark/ship_marker` 位于 `(1, 1, 1)`，主船舵轮 `/obj/structure/ship_wheel` 位于 `(62, 52, 4)`。接驳点 `/obj/effect/landmark/boat_transfer/ship_side` 位于 `(56, 64, 2)`。[航行](navigation.dm) 与 [接驳](berth.dm) 分别使用这些标记。起锚绞盘是船上陈设，靠泊与离港统一在舵轮操作。绞盘不参与本地闸门配对。
- 同层另外三个象限在 `(1, 101, 1)`、`(101, 1, 1)`、`(101, 101, 1)` 保留 `/obj/effect/landmark/terrain_generation_marker`，交由 [岛屿生成](islands.dm) 处理。露空格使用本地 `/turf/open/transparent/openspace`。跨越露空格的跳板保留上下通行阻挡，避免踩上跳板时直接坠落。
- `villager` 的 22 个原始位置转为 `voyager/crew`，`outsider` 的 3 个位置转为 `voyager/arrival`。前者用于普通船员及缺少专用地标的岗位，后者包括冒险者、朝圣者与移民。矿工、铁匠、殡葬岗位分别使用 2、1、2 个专用位置。岗位名额和限制由 `/datum/map_adjustment/template/voyager` 控制，地标数量不决定人数上限。
- 原 `backup_join` 改为 `latejoin`，位于 `(29, 52, 4)`。相邻空地 `(30, 52, 4)` 增补本地 `/obj/effect/landmark/start/new_player`。原有 `observer_start` 与船长的 `start/lord` 保留。

## 船上设施

| 功能 | 适配与核对位置 |
| --- | --- |
| 照明 | 走 Ratwood 的 `/obj/machinery/light/rogue` 和 `_base_roguelight.dm` 的开局点火逻辑。蜡烛保留左右偏移、蓝焰和弱光类型。金属火把按方向对应本地支架，东向为 `/l`，西向为 `/r`。普通壁炉与大壁炉分别采用 `campfire/fireplace` 和其 `inn` 子类。 |
| 冶炼与锻造 | 二层 `(36, 58)` 有大熔炉，`(38, 59)`、`(39, 59)` 有石炉。铁砧在 `(41, 59)`，锻炉在 `(42, 59)`。铁锤和火钳分放在铁砧与 `(44, 58)`，另有一把火钳位于 `(29, 51)`。本地石炉按 `smeltresult` 直接出锭，无需原版铸锭模。原模具位置改放本地甲片模具供浇铸。 |
| 商贸和储备 | 原 `stockpile` 的 4 处取货界面对应 `roguemachine/withdraw`，原 `submission` 的 1 个交货口对应 `roguemachine/stockpile`。货郎机、铁匠铺和药铺使用本地库存和货币。 |
| 货船 | 保留 142 个 `/obj/structure/industrial_lift/tram` 格和 8 个航点。起点 `(91, 38, 2)` 有 `cargo_map_enter` 与平台，供 `setup_cargo_boat()` 识别。经 `point_1`、`cargo_pre_enter` 到 `cargo_stop`，再经 `cargo_exit`、`cargo_map_exit`、`cargo_return_1`、`cargo_return_2` 回到起点。货船由 `SSmerchant` 调度，独立于登岛接驳艇。 |
| 邮件 | 保留 7 台邮件设备和 1 件 `mastermail`。地址键 `Merchant`、`Throne`、`Smithy`、`Inn`、`Inquisition`、`Hand`、`Captain` 保持原值。目录通过 [建筑显示映射](../../Translation/world/building_labels.dm) 显示中文，船长等特有称谓限定在 `Voyage`。 |
| 卷轴与纸条 | 保留 `(67, 43, 3)` 的两份卷轴、`(70, 53, 3)` 的一份卷轴和 `(34, 56, 2)` 的四份供述状。原地图只有位置偏移，没有另写纸条正文。卷轴开合和供述状签署沿用 `code/modules/paperwork/rogue.dm`。火炮的 `fuse/parchment` 属于引信，使用本地 `cannon_fuse/parchment`。 |

## 门锁与钥匙

`/obj/effect/mapping_helpers/access/keyset/` 下的 17 种标记转成同格门或箱子的 `keylock` 和 `lockid`。额外的 `/obj/effect/mapping_helpers/access/locker` 对应初始 `locked = 1`。锁具与 `/obj/item/roguekey` 共用 Ratwood 的锁号表，保留原有机关的 `redstone_id`。门上文字只用于显示，钥匙按锁号匹配。

| 原 keyset 后缀 | 本地 lockid |
| --- | --- |
| `church/general` | `church` |
| `church/inquisition` | `inquisition` |
| `church/priest` | `priest` |
| `manor/atarms` | `garrison` |
| `manor/dungeon` | `dungeon` |
| `manor/general` | `manor` |
| `manor/hand` | `hand` |
| `manor/lord` | `lord` |
| `manor/mage` | `mage` |
| `manor/steward` | `steward` |
| `manor/vault` | `vault` |
| `town/clinic` | `physician` |
| `town/inn` | `tavern` |
| `town/smith` | `crafterguild` |
| `town/sweeper` | `servant` |
| `town/tailor` | `tailor` |
| `town/tower` | `tower` |

普通客舱沿用 `roomi`、`roomii`、`roomiii`。豪华客舱的 `luxroomi` 改为本地 `fancyi`。专用客房货郎机仅出售这四把钥匙，普通客舱每把 20，豪华客舱 60，由酒馆钥匙管理。

## 保留的差异

- 船上用 Ratwood 的锻造、炼金、染色和贸易系统。原精华设备改放研钵、奥术锻炉、配方书等，本地没有对应的精华管网与研究流程。原储备区地标改为可通行的储物箱，区域内的箱子不自动关联全船库存。
- 水管与排水口保留位置和美术，仅作陈设。晾衣架使用本地置物架交互。部分衣物、书架书目、灯具材质和地板色调采用本地近似物件。
- 货船原有 `fake` 格用 `alpha = 0` 和 `obj_flags = 0` 表达透明、可坠落的船体空隙。原版水面浸没机制没有单独移植。货船多格平台合并、动态靠泊、实际出生和各岗位钥匙的可用性仍需在游戏中验证。

## 路径有变化的类型

下表按原路径分组。未改路径的类型、额外增补的出生点及前述门锁辅助标记不再列出。

### `/area`

| Vanderlin | Ratwood |
| --- | --- |
| `/area/indoors/town/church` | `/area/rogue/indoors/town/church` |
| `/area/indoors/town/church/chapel` | `/area/rogue/indoors/town/church/chapel` |
| `/area/indoors/town/church/inquisition` | `/area/rogue/indoors/town/church/voyager_inquisition` |
| `/area/indoors/town/vault` | `/area/rogue/indoors/town/vault` |
| `/area/indoors/town/warehouse` | `/area/rogue/indoors/town/warehouse` |
| `/area/outdoors/beach` | `/area/rogue/outdoors/beach/voyager` |
| `/area/ship/middeck` | `/area/rogue/indoors/town/voyager` |
| `/area/ship/nobledeck` | `/area/rogue/indoors/town/manor/voyager` |
| `/area/ship/shipbrig` | `/area/rogue/indoors/town/cell/voyager` |
| `/area/ship/topdeck` | `/area/rogue/outdoors/town/voyager` |

### `/turf`

| Vanderlin | Ratwood |
| --- | --- |
| `/turf/closed/basic` | `/turf/closed/voyager_base` |
| `/turf/closed/wall/mineral/pipe` | `/turf/closed/wall/mineral/rogue/pipe` |
| `/turf/closed/wall/mineral/tent` | `/turf/closed/wall/mineral/rogue/tent` |
| `/turf/closed/wall/mineral/wooddark` | `/turf/closed/wall/mineral/rogue/wooddark` |
| `/turf/closed/wall/mineral/wooddark/horizontal` | `/turf/closed/wall/mineral/rogue/wooddark/horizontal` |
| `/turf/closed/wall/mineral/wooddark/vertical` | `/turf/closed/wall/mineral/rogue/wooddark/vertical` |
| `/turf/closed/wall/mineral/wooddark/window` | `/turf/closed/wall/mineral/rogue/wooddark/window` |
| `/turf/open/floor/blocks` | `/turf/open/floor/rogue/blocks` |
| `/turf/open/floor/blocks/newstone/alt` | `/turf/open/floor/rogue/blocks/newstone/alt` |
| `/turf/open/floor/carpet/lord/center` | `/turf/open/floor/rogue/carpet/lord/center` |
| `/turf/open/floor/carpet/lord/left` | `/turf/open/floor/rogue/carpet/lord/left` |
| `/turf/open/floor/carpet/lord/right` | `/turf/open/floor/rogue/carpet/lord/right` |
| `/turf/open/floor/church` | `/turf/open/floor/rogue/church` |
| `/turf/open/floor/church/purple` | `/turf/open/floor/rogue/church/voyager_purple` |
| `/turf/open/floor/churchbrick` | `/turf/open/floor/rogue/churchbrick` |
| `/turf/open/floor/churchmarble` | `/turf/open/floor/rogue/churchmarble` |
| `/turf/open/floor/churchrough` | `/turf/open/floor/rogue/churchrough` |
| `/turf/open/floor/churchrough/purple` | `/turf/open/floor/rogue/churchrough/voyager_purple` |
| `/turf/open/floor/cobble` | `/turf/open/floor/rogue/cobble` |
| `/turf/open/floor/concrete` | `/turf/open/floor/rogue/concrete` |
| `/turf/open/floor/hay` | `/turf/open/floor/rogue/hay` |
| `/turf/open/floor/herringbone` | `/turf/open/floor/rogue/herringbone` |
| `/turf/open/floor/hexstone` | `/turf/open/floor/rogue/hexstone` |
| `/turf/open/floor/metal` | `/turf/open/floor/rogue/metal` |
| `/turf/open/floor/metal/alt` | `/turf/open/floor/rogue/metal/voyager_alt` |
| `/turf/open/floor/metal/barograte` | `/turf/open/floor/rogue/metal/barograte` |
| `/turf/open/floor/rooftop/green` | `/turf/open/floor/rogue/rooftop/green` |
| `/turf/open/floor/ruinedwood/chevron` | `/turf/open/floor/rogue/ruinedwood/chevron` |
| `/turf/open/floor/ruinedwood/darker` | `/turf/open/floor/rogue/ruinedwood/voyager_darker` |
| `/turf/open/floor/ruinedwood/spiral` | `/turf/open/floor/rogue/ruinedwood/spiral` |
| `/turf/open/floor/ruinedwood/two` | `/turf/open/floor/rogue/ruinedwood/voyager_two` |
| `/turf/open/floor/tile` | `/turf/open/floor/rogue/tile` |
| `/turf/open/floor/tile/checker` | `/turf/open/floor/rogue/tile/checker` |
| `/turf/open/floor/tile/diamond/purple` | `/turf/open/floor/rogue/tile/voyager_diamond` |
| `/turf/open/floor/tile/masonic` | `/turf/open/floor/rogue/tile/masonic` |
| `/turf/open/floor/twig` | `/turf/open/floor/rogue/twig` |
| `/turf/open/floor/wood` | `/turf/open/floor/rogue/wood` |
| `/turf/open/floor/woodturned` | `/turf/open/floor/rogue/woodturned` |
| `/turf/open/openspace` | `/turf/open/transparent/openspace` |
| `/turf/open/water/clean` | `/turf/open/water/cleanshallow` |
| `/turf/open/water/ocean/abyss` | `/turf/open/water/ocean/deep` |

### `/obj/effect`

| Vanderlin | Ratwood |
| --- | --- |
| `/obj/effect/decal/borderfall` | `/obj/effect/decal/voyager_edge` |
| `/obj/effect/landmark/backup_join` | `/obj/effect/landmark/latejoin` |
| `/obj/effect/landmark/start/artificer` | `/obj/effect/landmark/start/voyager/blacksmith` |
| `/obj/effect/landmark/start/clinicapprentice` | `/obj/effect/landmark/start/apothecary` |
| `/obj/effect/landmark/start/feldsher` | `/obj/effect/landmark/start/apothecary` |
| `/obj/effect/landmark/start/innkeep` | `/obj/effect/landmark/start/barkeeper` |
| `/obj/effect/landmark/start/innkeep_son` | `/obj/effect/landmark/start/knavewench` |
| `/obj/effect/landmark/start/late/mercenary` | `/obj/effect/landmark/start/mercenarylate` |
| `/obj/effect/landmark/start/late/orphan` | `/obj/effect/landmark/start/orphanlate` |
| `/obj/effect/landmark/start/outsider` | `/obj/effect/landmark/start/voyager/arrival` |
| `/obj/effect/landmark/start/prisoner` | `/obj/effect/landmark/start/prisonerr` |
| `/obj/effect/landmark/start/sweeper` | `/obj/effect/landmark/start/vagrant` |
| `/obj/effect/landmark/start/tombwarden` | `/obj/effect/landmark/start/voyager/undertaker` |
| `/obj/effect/landmark/start/villager` | `/obj/effect/landmark/start/voyager/crew` |
| `/obj/effect/landmark/start/woodsman` | `/obj/effect/landmark/start/voyager/miner` |
| `/obj/effect/spawner/map_spawner/loot/potion_ingredient` | `/obj/effect/spawner/lootdrop/potion_ingredient` |
| `/obj/effect/spawner/map_spawner/loot/potion_ingredient/herb` | `/obj/effect/spawner/lootdrop/potion_ingredient/herb` |

### `/obj/machinery`

| Vanderlin | Ratwood |
| --- | --- |
| `/obj/machinery/essence/combiner` | `/obj/item/reagent_containers/glass/mortar` |
| `/obj/machinery/essence/enchantment_altar` | `/obj/machinery/light/rogue/forge/arcane` |
| `/obj/machinery/essence/infuser` | `/obj/item/recipe_book/magic` |
| `/obj/machinery/essence/research_matrix` | `/obj/machinery/artificer_table` |
| `/obj/machinery/essence/reservoir` | `/obj/item/reagent_containers/glass/bucket` |
| `/obj/machinery/essence/splitter` | `/obj/item/recipe_book/alchemy` |
| `/obj/machinery/light/fueled/cauldron` | `/obj/machinery/light/rogue/cauldron` |
| `/obj/machinery/light/fueled/firebowl` | `/obj/machinery/light/rogue/firebowl` |
| `/obj/machinery/light/fueled/firebowl/church` | `/obj/machinery/light/rogue/firebowl/church` |
| `/obj/machinery/light/fueled/firebowl/standing` | `/obj/machinery/light/rogue/firebowl/standing` |
| `/obj/machinery/light/fueled/forge` | `/obj/machinery/light/rogue/forge` |
| `/obj/machinery/light/fueled/hearth` | `/obj/machinery/light/rogue/hearth` |
| `/obj/machinery/light/fueled/lanternpost` | `/obj/machinery/light/rogue/lanternpost` |
| `/obj/machinery/light/fueled/lanternpost/fixed` | `/obj/machinery/light/rogue/lanternpost` |
| `/obj/machinery/light/fueled/oven/east` | `/obj/machinery/light/rogue/oven/east` |
| `/obj/machinery/light/fueled/smelter` | `/obj/machinery/light/rogue/smelter` |
| `/obj/machinery/light/fueled/smelter/great` | `/obj/machinery/light/rogue/smelter/great` |
| `/obj/machinery/light/fueled/torchholder/metal_torch/east` | `/obj/machinery/light/rogue/torchholder/l` |
| `/obj/machinery/light/fueled/torchholder/metal_torch/west` | `/obj/machinery/light/rogue/torchholder/r` |
| `/obj/machinery/light/fueled/torchholder/r` | `/obj/machinery/light/rogue/torchholder/r` |
| `/obj/machinery/light/fueled/wallfire` | `/obj/machinery/light/rogue/campfire/fireplace` |
| `/obj/machinery/light/fueled/wallfire/big_fireplace` | `/obj/machinery/light/rogue/campfire/fireplace/inn` |
| `/obj/machinery/light/fueled/wallfire/candle` | `/obj/machinery/light/rogue/candle` |
| `/obj/machinery/light/fueled/wallfire/candle/blue` | `/obj/machinery/light/rogue/candle/blue` |
| `/obj/machinery/light/fueled/wallfire/candle/blue/l` | `/obj/machinery/light/rogue/candle/blue/l` |
| `/obj/machinery/light/fueled/wallfire/candle/blue/r` | `/obj/machinery/light/rogue/candle/blue/r` |
| `/obj/machinery/light/fueled/wallfire/candle/l` | `/obj/machinery/light/rogue/candle/l` |
| `/obj/machinery/light/fueled/wallfire/candle/r` | `/obj/machinery/light/rogue/candle/r` |
| `/obj/machinery/light/fueled/wallfire/candle/weak` | `/obj/machinery/light/rogue/candle/weak` |
| `/obj/machinery/light/fueled/wallfire/candle/weak/l` | `/obj/machinery/light/rogue/candle/weak/l` |
| `/obj/machinery/light/fueled/wallfire/candle/weak/r` | `/obj/machinery/light/rogue/candle/weak/r` |

### `/obj/structure`

| Vanderlin | Ratwood |
| --- | --- |
| `/obj/structure/barricade/wooden` | `/obj/structure/barricade/rogue` |
| `/obj/structure/bed/hay` | `/obj/structure/bed/rogue/inn/hay` |
| `/obj/structure/bed/inn` | `/obj/structure/bed/rogue/inn` |
| `/obj/structure/bed/inn/double` | `/obj/structure/bed/rogue/inn/double` |
| `/obj/structure/bed/mediocre` | `/obj/structure/bed/rogue/inn` |
| `/obj/structure/bed/shit` | `/obj/structure/bed/rogue/shit` |
| `/obj/structure/bed/wool` | `/obj/structure/bed/rogue/inn/wool` |
| `/obj/structure/bed/wool/double` | `/obj/structure/bed/rogue/inn/double` |
| `/obj/structure/bookcase/random/legends` | `/obj/structure/bookcase/random` |
| `/obj/structure/bookcase/random/myths` | `/obj/structure/bookcase/random` |
| `/obj/structure/carpet/blue` | `/obj/structure/carpet/navy` |
| `/obj/structure/carpet/green` | `/obj/structure/carpet/voyager_green` |
| `/obj/structure/carpet/purple` | `/obj/structure/carpet/voyager_purple` |
| `/obj/structure/carpet/red` | `/obj/structure/carpet/voyager_red` |
| `/obj/structure/chair/bench/couch/left` | `/obj/structure/chair/bench/couch` |
| `/obj/structure/chair/bench/couch/left/lord_primary` | `/obj/structure/chair/bench/ultimacouch` |
| `/obj/structure/chair/bench/couch/left/lord_secondary` | `/obj/structure/chair/bench/couchamagenta` |
| `/obj/structure/chair/bench/couch/lord_secondary` | `/obj/structure/chair/bench/couchamagenta` |
| `/obj/structure/chair/bench/couch/right` | `/obj/structure/chair/bench/couch/r` |
| `/obj/structure/chair/bench/couch/right/lord_primary` | `/obj/structure/chair/bench/ultimacouch/r` |
| `/obj/structure/chair/bench/couch/right/lord_secondary` | `/obj/structure/chair/bench/couchamagenta/r` |
| `/obj/structure/chair/pew` | `/obj/structure/chair/bench/church/mid` |
| `/obj/structure/chair/pew/left` | `/obj/structure/chair/bench/church` |
| `/obj/structure/chair/pew/right` | `/obj/structure/chair/bench/church/r` |
| `/obj/structure/chair/wood` | `/obj/structure/chair/wood/rogue` |
| `/obj/structure/chair/wood/alt/chair_noble/purple` | `/obj/structure/chair/wood/rogue/chair4` |
| `/obj/structure/chair/wood/alt/fancy` | `/obj/structure/chair/wood/rogue/fancy` |
| `/obj/structure/closet/crate/crafted_closet` | `/obj/structure/closet/crate/roguecloset` |
| `/obj/structure/closet/crate/crafted_closet/inn` | `/obj/structure/closet/crate/roguecloset/inn` |
| `/obj/structure/closet/crate/crafted_closet/lord` | `/obj/structure/closet/crate/roguecloset/lord` |
| `/obj/structure/curtain/bounty/dir` | `/obj/structure/curtain/directional` |
| `/obj/structure/door` | `/obj/structure/mineral_door/wood` |
| `/obj/structure/door/fancy` | `/obj/structure/mineral_door/wood/fancywood` |
| `/obj/structure/door/iron` | `/obj/structure/mineral_door/wood/donjon` |
| `/obj/structure/door/iron/bars` | `/obj/structure/mineral_door/bars` |
| `/obj/structure/door/stone` | `/obj/structure/mineral_door/wood/donjon/stone` |
| `/obj/structure/door/swing` | `/obj/structure/mineral_door/swing_door` |
| `/obj/structure/door/viewport` | `/obj/structure/mineral_door/wood/window` |
| `/obj/structure/door/violet` | `/obj/structure/mineral_door/wood/violet` |
| `/obj/structure/door/weak/bolt` | `/obj/structure/mineral_door/wood/deadbolt` |
| `/obj/structure/door/window` | `/obj/structure/mineral_door/wood/window` |
| `/obj/structure/dryclothes` | `/obj/structure/voyager_clothesline` |
| `/obj/structure/dye_bin` | `/obj/machinery/gear_painter` |
| `/obj/structure/dye_bin/luxury` | `/obj/machinery/gear_painter` |
| `/obj/structure/fake_machine/atm` | `/obj/structure/roguemachine/atm` |
| `/obj/structure/fake_machine/drugmachine` | `/obj/structure/roguemachine/drugmachine` |
| `/obj/structure/fake_machine/mail` | `/obj/structure/roguemachine/mail` |
| `/obj/structure/fake_machine/mail/l` | `/obj/structure/roguemachine/mail/l` |
| `/obj/structure/fake_machine/merchantvend` | `/obj/structure/roguemachine/goldface` |
| `/obj/structure/fake_machine/steward` | `/obj/structure/roguemachine/steward` |
| `/obj/structure/fake_machine/stockpile` | `/obj/structure/roguemachine/withdraw` |
| `/obj/structure/fake_machine/submission` | `/obj/structure/roguemachine/stockpile` |
| `/obj/structure/fake_machine/titan` | `/obj/structure/roguemachine/titan` |
| `/obj/structure/fake_machine/vendor/apothecary` | `/obj/structure/roguemachine/goldface/public/apothecary` |
| `/obj/structure/fake_machine/vendor/blacksmith` | `/obj/structure/roguemachine/goldface/public/smith` |
| `/obj/structure/fake_machine/vendor/merchant` | `/obj/structure/roguemachine/vendor/merchant` |
| `/obj/structure/fake_machine/vendor/voyage` | `/obj/structure/roguemachine/vendor/voyager` |
| `/obj/structure/fluff/globe` | `/obj/structure/globe` |
| `/obj/structure/fluff/millstone` | `/obj/item/millstone` |
| `/obj/structure/fluff/psycross/psydon/metal` | `/obj/structure/fluff/psycross/psycrucifix/silver` |
| `/obj/structure/fluff/statue/astrata/bling` | `/obj/structure/fluff/statue/astrata/gold` |
| `/obj/structure/fluff/walldeco/bath/wallpipes` | `/obj/structure/voyager_pipe` |
| `/obj/structure/fluff/walldeco/feldshersign` | `/obj/structure/fluff/walldeco/med` |
| `/obj/structure/fluff/walldeco/gear` | `/obj/structure/fluff/clock` |
| `/obj/structure/fluff/walldeco/painting/crown` | `/obj/structure/fluff/walldeco/rpainting/crown` |
| `/obj/structure/fluff/walldeco/sign/apothecarysign/left` | `/obj/structure/fluff/walldeco/med2` |
| `/obj/structure/fluff/walldeco/sign/weaponsmithsign/left` | `/obj/structure/fluff/iconsign/smithsign` |
| `/obj/structure/grindwheel` | `/obj/structure/fluff/grindwheel` |
| `/obj/structure/pillory/church` | `/obj/structure/pillory` |
| `/obj/structure/plank` | `/obj/structure/voyager_plank` |
| `/obj/structure/rack` | `/obj/structure/rack/rogue` |
| `/obj/structure/rack/shelf` | `/obj/structure/rack/rogue/shelf` |
| `/obj/structure/rack/shelf/big` | `/obj/structure/rack/rogue/shelf/big` |
| `/obj/structure/rack/shelf/biggest` | `/obj/structure/rack/rogue/shelf/biggest` |
| `/obj/structure/rack/shelf/notdense` | `/obj/structure/rack/rogue/shelf/notdense` |
| `/obj/structure/roguetent/preopen` | `/obj/structure/roguetent/voyager` |
| `/obj/structure/stairs/stone/church` | `/obj/structure/stairs/stone` |
| `/obj/structure/stockpile_storage` | `/obj/structure/closet/crate/chest/neu` |
| `/obj/structure/stockpile_storage/food` | `/obj/structure/closet/crate/chest/neu` |
| `/obj/structure/stockpile_storage/metal` | `/obj/structure/closet/crate/chest/neu_iron` |
| `/obj/structure/table/map` | `/obj/structure/table/wood/map` |
| `/obj/structure/table/wood/plain_alt` | `/obj/structure/table/wood/poor/alt` |
| `/obj/structure/table/wood/reinf_long` | `/obj/structure/table/wood/long_table` |
| `/obj/structure/table/wood/reinforced_alt` | `/obj/structure/table/wood/fancy` |
| `/obj/structure/throne` | `/obj/structure/roguethrone` |
| `/obj/structure/trophy/deer` | `/obj/structure/rogue/trophy/deer` |
| `/obj/structure/water_pipe` | `/obj/structure/voyager_pipe` |
| `/obj/structure/water_vent` | `/obj/structure/voyager_pipe/vent` |
| `/obj/structure/winch` | `/obj/structure/voyager_anchor` |
| `/obj/structure/window` | `/obj/structure/roguewindow` |
| `/obj/structure/window/openclose/reinforced` | `/obj/structure/roguewindow/openclose/reinforced` |
| `/obj/structure/window/stained/yellow` | `/obj/structure/roguewindow/stained/yellow` |

### `/obj/item`

| Vanderlin | Ratwood |
| --- | --- |
| `/obj/item/alch/herb/rosa` | `/obj/item/alch/rosa` |
| `/obj/item/ammo_casing/caseless/cball` | `/obj/item/cannonball` |
| `/obj/item/bedsheet/cloth` | `/obj/item/bedsheet/rogue/cloth` |
| `/obj/item/bedsheet/double_pelt` | `/obj/item/bedsheet/rogue/double_pelt` |
| `/obj/item/bedsheet/fabric` | `/obj/item/bedsheet/rogue/fabric` |
| `/obj/item/bedsheet/fabric_double` | `/obj/item/bedsheet/rogue/fabric_double` |
| `/obj/item/bedsheet/pelt` | `/obj/item/bedsheet/rogue/pelt` |
| `/obj/item/bedsheet/wool` | `/obj/item/bedsheet/rogue/wool` |
| `/obj/item/bin/water` | `/obj/item/roguebin/water` |
| `/obj/item/bin/water/gross` | `/obj/item/roguebin/water/gross` |
| `/obj/item/book/bibble` | `/obj/item/book/rogue/bibble` |
| `/obj/item/book/bibble/psy` | `/obj/item/book/rogue/bibble/psy` |
| `/obj/item/book/bookofpriests` | `/obj/item/book/rogue/bookofpriests` |
| `/obj/item/book/nitebeast` | `/obj/item/book/rogue/nitebeast` |
| `/obj/item/book/noc` | `/obj/item/book/rogue/noc` |
| `/obj/item/book/robber` | `/obj/item/book/rogue/robber` |
| `/obj/item/book/tales1` | `/obj/item/book/rogue/tales1` |
| `/obj/item/book/tales3` | `/obj/item/book/rogue/tales3` |
| `/obj/item/book/xylix` | `/obj/item/book/rogue/secret/xylix` |
| `/obj/item/candle/yellow/lit/infinite/strong` | `/obj/item/candle/yellow/lit` |
| `/obj/item/clothing/armor/basiceast/crafteast` | `/obj/item/clothing/suit/roguetown/armor/basiceast/crafteast` |
| `/obj/item/clothing/armor/chainmail/iron` | `/obj/item/clothing/suit/roguetown/armor/chainmail/iron` |
| `/obj/item/clothing/armor/cuirass` | `/obj/item/clothing/suit/roguetown/armor/plate/cuirass` |
| `/obj/item/clothing/armor/cuirass/fluted` | `/obj/item/clothing/suit/roguetown/armor/plate/cuirass/fluted` |
| `/obj/item/clothing/armor/cuirass/iron` | `/obj/item/clothing/suit/roguetown/armor/plate/cuirass` |
| `/obj/item/clothing/armor/gambeson/arming` | `/obj/item/clothing/suit/roguetown/armor/gambeson` |
| `/obj/item/clothing/armor/gambeson/heavy` | `/obj/item/clothing/suit/roguetown/armor/gambeson/heavy` |
| `/obj/item/clothing/armor/gambeson/steward` | `/obj/item/clothing/suit/roguetown/armor/gambeson/lord/councillor` |
| `/obj/item/clothing/armor/leather/jacket/sea` | `/obj/item/clothing/suit/roguetown/armor/leather/jacket` |
| `/obj/item/clothing/cloak/raincloak/colored/mortus` | `/obj/item/clothing/cloak/raincloak/mortus` |
| `/obj/item/clothing/cloak/raincloak/colored/purple` | `/obj/item/clothing/cloak/raincloak/purple` |
| `/obj/item/clothing/face/exoticsilkmask` | `/obj/item/clothing/mask/rogue/exoticsilkmask` |
| `/obj/item/clothing/face/eyepatch/fake` | `/obj/item/clothing/mask/rogue/eyepatch/fake` |
| `/obj/item/clothing/face/phys` | `/obj/item/clothing/mask/rogue/physician/phys` |
| `/obj/item/clothing/face/spectacles` | `/obj/item/clothing/mask/rogue/spectacles` |
| `/obj/item/clothing/face/spectacles/golden` | `/obj/item/clothing/mask/rogue/spectacles/golden` |
| `/obj/item/clothing/face/spectacles/inqglasses` | `/obj/item/clothing/mask/rogue/spectacles` |
| `/obj/item/clothing/face/spectacles/sglasses` | `/obj/item/clothing/mask/rogue/spectacles/sglasses` |
| `/obj/item/clothing/gloves/chain` | `/obj/item/clothing/gloves/roguetown/chain` |
| `/obj/item/clothing/gloves/chain/iron` | `/obj/item/clothing/gloves/roguetown/chain/iron` |
| `/obj/item/clothing/gloves/leather` | `/obj/item/clothing/gloves/roguetown/leather` |
| `/obj/item/clothing/gloves/leather/phys` | `/obj/item/clothing/gloves/roguetown/leather/black` |
| `/obj/item/clothing/head/chaperon` | `/obj/item/clothing/head/roguetown/chaperon` |
| `/obj/item/clothing/head/courtierhat` | `/obj/item/clothing/head/roguetown/fancyhat` |
| `/obj/item/clothing/head/fancyhat` | `/obj/item/clothing/head/roguetown/fancyhat` |
| `/obj/item/clothing/head/flowercrown/rosa` | `/obj/item/flowercrown/rosa` |
| `/obj/item/clothing/head/hatfur` | `/obj/item/clothing/head/roguetown/hatfur` |
| `/obj/item/clothing/head/headband` | `/obj/item/clothing/head/roguetown/headband` |
| `/obj/item/clothing/head/helmet/leather/tricorn` | `/obj/item/clothing/head/roguetown/helmet/tricorn` |
| `/obj/item/clothing/head/inqarticles/blackbag/civilian` | `/obj/item/clothing/head/inqarticles/blackbag` |
| `/obj/item/clothing/head/roguehood/phys` | `/obj/item/clothing/head/roguetown/roguehood/phys` |
| `/obj/item/clothing/head/stewardtophat` | `/obj/item/clothing/head/roguetown/stewardtophat` |
| `/obj/item/clothing/head/wizhat` | `/obj/item/clothing/head/roguetown/wizhat` |
| `/obj/item/clothing/head/wizhat/witch` | `/obj/item/clothing/head/roguetown/wizhat` |
| `/obj/item/clothing/neck/coif` | `/obj/item/clothing/neck/roguetown/coif` |
| `/obj/item/clothing/neck/gorget` | `/obj/item/clothing/neck/roguetown/gorget` |
| `/obj/item/clothing/neck/opalamulet` | `/obj/item/clothing/neck/roguetown/carved/opalamulet` |
| `/obj/item/clothing/neck/phys` | `/obj/item/clothing/neck/roguetown/gorget` |
| `/obj/item/clothing/pants/chainlegs` | `/obj/item/clothing/under/roguetown/chainlegs` |
| `/obj/item/clothing/pants/chainlegs/iron` | `/obj/item/clothing/under/roguetown/chainlegs/iron` |
| `/obj/item/clothing/pants/skirt/colored/random` | `/obj/item/clothing/under/roguetown/skirt/random` |
| `/obj/item/clothing/pants/tights/colored/black` | `/obj/item/clothing/under/roguetown/tights/black` |
| `/obj/item/clothing/pants/trou/leather` | `/obj/item/clothing/under/roguetown/trou/leather` |
| `/obj/item/clothing/pants/trou/leather/splint` | `/obj/item/clothing/under/roguetown/trou/leather` |
| `/obj/item/clothing/pants/trou/leathertights` | `/obj/item/clothing/under/roguetown/trou/leathertights` |
| `/obj/item/clothing/pants/trou/shadowpants` | `/obj/item/clothing/under/roguetown/trou/shadowpants` |
| `/obj/item/clothing/shirt/dress/silkdress/weddingdress` | `/obj/item/clothing/suit/roguetown/shirt/dress/silkdress/weddingdress` |
| `/obj/item/clothing/shirt/dress/stewarddress` | `/obj/item/clothing/suit/roguetown/shirt/dress/steward` |
| `/obj/item/clothing/shirt/ornate/dress` | `/obj/item/clothing/suit/roguetown/shirt/dress/silkdress` |
| `/obj/item/clothing/shirt/ornate/tunic` | `/obj/item/clothing/suit/roguetown/shirt/tunic` |
| `/obj/item/clothing/shirt/rags` | `/obj/item/clothing/suit/roguetown/shirt/rags` |
| `/obj/item/clothing/shirt/robe/newmage/adept` | `/obj/item/clothing/suit/roguetown/shirt/robe/mageblue` |
| `/obj/item/clothing/shirt/robe/newmage/sorcerer` | `/obj/item/clothing/suit/roguetown/shirt/robe/wizard` |
| `/obj/item/clothing/shirt/robe/newmage/warlock` | `/obj/item/clothing/suit/roguetown/shirt/robe/magered` |
| `/obj/item/clothing/shirt/robe/phys` | `/obj/item/clothing/suit/roguetown/shirt/robe/phys` |
| `/obj/item/clothing/shirt/undershirt` | `/obj/item/clothing/suit/roguetown/shirt/undershirt` |
| `/obj/item/clothing/shirt/undershirt/colored/black` | `/obj/item/clothing/suit/roguetown/shirt/undershirt/black` |
| `/obj/item/clothing/shirt/undershirt/eastshirt2` | `/obj/item/clothing/suit/roguetown/shirt/undershirt/eastshirt2` |
| `/obj/item/clothing/shirt/undershirt/fancy` | `/obj/item/clothing/suit/roguetown/shirt/undershirt/lord` |
| `/obj/item/clothing/shirt/undershirt/lowcut` | `/obj/item/clothing/suit/roguetown/shirt/undershirt/lowcut` |
| `/obj/item/clothing/shoes/boots/armor/inhumen/matthios/lord` | `/obj/item/clothing/shoes/roguetown/boots/armor/matthios` |
| `/obj/item/clothing/shoes/boots/armor/light` | `/obj/item/clothing/shoes/roguetown/boots/armor/iron` |
| `/obj/item/clothing/shoes/boots/darkboots` | `/obj/item/clothing/shoes/roguetown/boots/leather` |
| `/obj/item/clothing/shoes/boots/leather` | `/obj/item/clothing/shoes/roguetown/boots/leather` |
| `/obj/item/clothing/shoes/nobleboot` | `/obj/item/clothing/shoes/roguetown/boots/nobleboot` |
| `/obj/item/clothing/shoes/nobleboot/duelboots` | `/obj/item/clothing/shoes/roguetown/boots/grenzelhoft/freifechter` |
| `/obj/item/clothing/shoes/nobleboot/thighboots` | `/obj/item/clothing/shoes/roguetown/boots/hand/thigh` |
| `/obj/item/clothing/shoes/ridingboots` | `/obj/item/clothing/shoes/roguetown/ridingboots` |
| `/obj/item/clothing/shoes/sandals` | `/obj/item/clothing/shoes/roguetown/sandals` |
| `/obj/item/clothing/wrists/bracers/iron` | `/obj/item/clothing/wrists/roguetown/bracers/iron` |
| `/obj/item/clothing/wrists/bracers/leather` | `/obj/item/clothing/wrists/roguetown/bracers/leather` |
| `/obj/item/coin/copper/pile` | `/obj/item/roguecoin/copper/pile` |
| `/obj/item/coin/gold/pile` | `/obj/item/roguecoin/gold/pile` |
| `/obj/item/coin/silver/pile` | `/obj/item/roguecoin/silver/pile` |
| `/obj/item/essence_connector` | `/obj/item/pestle` |
| `/obj/item/essence_vial` | `/obj/item/reagent_containers/glass/bottle` |
| `/obj/item/fake_machine/mastermail` | `/obj/item/roguemachine/mastermail` |
| `/obj/item/fuse/parchment` | `/obj/item/cannon_fuse/parchment` |
| `/obj/item/gem` | `/obj/item/roguegem/random` |
| `/obj/item/gem/amethyst` | `/obj/item/roguegem/amethyst` |
| `/obj/item/gem/blue` | `/obj/item/roguegem/blue` |
| `/obj/item/gem/diamond` | `/obj/item/roguegem/diamond` |
| `/obj/item/instrument/accord` | `/obj/item/rogue/instrument/accord` |
| `/obj/item/instrument/drum` | `/obj/item/rogue/instrument/drum` |
| `/obj/item/instrument/flute` | `/obj/item/rogue/instrument/flute` |
| `/obj/item/instrument/guitar` | `/obj/item/rogue/instrument/guitar` |
| `/obj/item/instrument/harp` | `/obj/item/rogue/instrument/harp` |
| `/obj/item/instrument/lute` | `/obj/item/rogue/instrument/lute` |
| `/obj/item/key/artificer` | `/obj/item/roguekey/crafterguild` |
| `/obj/item/key/atarms` | `/obj/item/roguekey/garrison` |
| `/obj/item/key/blacksmith` | `/obj/item/roguekey/crafterguild` |
| `/obj/item/key/church` | `/obj/item/roguekey/church` |
| `/obj/item/key/clinic` | `/obj/item/roguekey/physician` |
| `/obj/item/key/courtphys` | `/obj/item/roguekey/courtphysician` |
| `/obj/item/key/dungeon` | `/obj/item/roguekey/dungeon` |
| `/obj/item/key/garrison` | `/obj/item/roguekey/garrison` |
| `/obj/item/key/gatehouse` | `/obj/item/roguekey/walls` |
| `/obj/item/key/graveyard` | `/obj/item/roguekey/graveyard` |
| `/obj/item/key/lord` | `/obj/item/roguekey/lord` |
| `/obj/item/key/mage` | `/obj/item/roguekey/mage` |
| `/obj/item/key/manor` | `/obj/item/roguekey/manor` |
| `/obj/item/key/mercenary` | `/obj/item/roguekey/mercenary` |
| `/obj/item/key/merchant` | `/obj/item/roguekey/merchant` |
| `/obj/item/key/soilson` | `/obj/item/roguekey/farm` |
| `/obj/item/key/steward` | `/obj/item/roguekey/steward` |
| `/obj/item/key/sweeper` | `/obj/item/roguekey/servant` |
| `/obj/item/key/tailor` | `/obj/item/roguekey/tailor` |
| `/obj/item/key/tavern` | `/obj/item/roguekey/tavern` |
| `/obj/item/key/tower` | `/obj/item/roguekey/tower` |
| `/obj/item/key/vault` | `/obj/item/roguekey/vault` |
| `/obj/item/mould/ingot` | `/obj/item/mold/plate` |
| `/obj/item/natural/bundle/cloth/full` | `/obj/item/natural/bundle/cloth` |
| `/obj/item/natural/fur/cabbit` | `/obj/item/natural/fur` |
| `/obj/item/ore/coal` | `/obj/item/rogueore/coal` |
| `/obj/item/ore/copper` | `/obj/item/rogueore/copper` |
| `/obj/item/ore/iron` | `/obj/item/rogueore/iron` |
| `/obj/item/ore/tin` | `/obj/item/rogueore/tin` |
| `/obj/item/plate` | `/obj/item/cooking/platter` |
| `/obj/item/plate/pewter` | `/obj/item/cooking/platter/pewter` |
| `/obj/item/reagent_containers/food/snacks/bread` | `/obj/item/reagent_containers/food/snacks/rogue/bread` |
| `/obj/item/reagent_containers/food/snacks/cooked/coppiette` | `/obj/item/reagent_containers/food/snacks/rogue/meat/coppiette` |
| `/obj/item/reagent_containers/food/snacks/cooked/frybird` | `/obj/item/reagent_containers/food/snacks/rogue/meat/poultry/baked` |
| `/obj/item/reagent_containers/food/snacks/cooked/sausage` | `/obj/item/reagent_containers/food/snacks/rogue/meat/sausage/cooked` |
| `/obj/item/reagent_containers/food/snacks/hardtack` | `/obj/item/reagent_containers/food/snacks/rogue/breadslice/toast` |
| `/obj/item/reagent_containers/food/snacks/meat/poultry` | `/obj/item/reagent_containers/food/snacks/rogue/meat/poultry` |
| `/obj/item/reagent_containers/food/snacks/meat/poultry/cutlet` | `/obj/item/reagent_containers/food/snacks/rogue/meat/poultry/cutlet` |
| `/obj/item/reagent_containers/food/snacks/meat/salami` | `/obj/item/reagent_containers/food/snacks/rogue/meat/salami` |
| `/obj/item/reagent_containers/food/snacks/meat/steak` | `/obj/item/reagent_containers/food/snacks/rogue/meat/steak` |
| `/obj/item/reagent_containers/food/snacks/produce/dry_westleach` | `/obj/item/reagent_containers/food/snacks/grown/rogue/pipeweeddry` |
| `/obj/item/reagent_containers/food/snacks/produce/fruit/tangerine` | `/obj/item/reagent_containers/food/snacks/grown/fruit/tangerine` |
| `/obj/item/reagent_containers/food/snacks/produce/grain/oat` | `/obj/item/reagent_containers/food/snacks/grown/oat` |
| `/obj/item/reagent_containers/food/snacks/produce/grain/wheat` | `/obj/item/reagent_containers/food/snacks/grown/wheat` |
| `/obj/item/reagent_containers/food/snacks/produce/swampweed_dried` | `/obj/item/reagent_containers/food/snacks/grown/rogue/swampweeddry` |
| `/obj/item/reagent_containers/food/snacks/produce/vegetable/cabbage` | `/obj/item/reagent_containers/food/snacks/grown/cabbage` |
| `/obj/item/reagent_containers/food/snacks/produce/vegetable/onion` | `/obj/item/reagent_containers/food/snacks/grown/onion` |
| `/obj/item/reagent_containers/food/snacks/produce/vegetable/potato` | `/obj/item/reagent_containers/food/snacks/grown/potato` |
| `/obj/item/reagent_containers/glass/bottle/healthpot` | `/obj/item/reagent_containers/glass/bottle/rogue/healthpot` |
| `/obj/item/reagent_containers/glass/bottle/redwine` | `/obj/item/reagent_containers/glass/bottle/rogue/redwine` |
| `/obj/item/reagent_containers/glass/bottle/vial` | `/obj/item/reagent_containers/glass/bottle` |
| `/obj/item/reagent_containers/glass/bottle/water` | `/obj/item/reagent_containers/glass/bottle/rogue/water` |
| `/obj/item/reagent_containers/glass/bottle/wine` | `/obj/item/reagent_containers/glass/bottle/rogue/wine` |
| `/obj/item/reagent_containers/glass/bottle/wine/sourwine` | `/obj/item/reagent_containers/glass/bottle/rogue/wine/sourwine` |
| `/obj/item/reagent_containers/glass/bowl/pewter` | `/obj/item/reagent_containers/glass/bowl/tin` |
| `/obj/item/reagent_containers/glass/bucket/wooden` | `/obj/item/reagent_containers/glass/bucket` |
| `/obj/item/reagent_containers/powder/blastpowder` | `/obj/item/powderflask` |
| `/obj/item/repair_kit/cloth/empty` | `/obj/item/repair_kit/bad` |
| `/obj/item/repair_kit/metal/empty` | `/obj/item/repair_kit/metal/bad` |
| `/obj/item/scrying/orb` | `/obj/item/scrying` |
| `/obj/item/servant_bell/lord` | `/obj/item/handheld_bell` |
| `/obj/item/statue/gold` | `/obj/item/roguecoin/gold` |
| `/obj/item/statue/silver/obelisk` | `/obj/item/carvedgem/porcelain/obelisk` |
| `/obj/item/storage/backpack/backpack` | `/obj/item/storage/backpack/rogue/backpack` |
| `/obj/item/storage/backpack/satchel` | `/obj/item/storage/backpack/rogue/satchel` |
| `/obj/item/storage/backpack/satchel/surgbag` | `/obj/item/storage/belt/rogue/surgery_bag/full` |
| `/obj/item/storage/belt/leather` | `/obj/item/storage/belt/rogue/leather` |
| `/obj/item/storage/belt/leather/black` | `/obj/item/storage/belt/rogue/leather/black` |
| `/obj/item/storage/belt/pouch/coins/mid` | `/obj/item/storage/belt/rogue/pouch/coins/mid` |
| `/obj/item/storage/belt/pouch/coins/poor` | `/obj/item/storage/belt/rogue/pouch/coins/poor` |
| `/obj/item/storage/crucible/random` | `/obj/item/reagent_containers/glass/crucible` |
| `/obj/item/storage/messkit` | `/obj/item/storage/gadget/messkit` |
| `/obj/item/storage/sack` | `/obj/item/storage/roguebag` |
| `/obj/item/weapon/axe/iron` | `/obj/item/rogueweapon/stoneaxe/woodcut` |
| `/obj/item/weapon/hammer` | `/obj/item/rogueweapon/hammer/iron` |
| `/obj/item/weapon/hammer/iron` | `/obj/item/rogueweapon/hammer/iron` |
| `/obj/item/weapon/knife/cleaver` | `/obj/item/rogueweapon/huntingknife/cleaver` |
| `/obj/item/weapon/knife/scissors` | `/obj/item/rogueweapon/huntingknife/scissors` |
| `/obj/item/weapon/mace/spiked` | `/obj/item/rogueweapon/mace/spiked` |
| `/obj/item/weapon/mace/woodclub` | `/obj/item/rogueweapon/mace/woodclub` |
| `/obj/item/weapon/mace/woodclub/train_sword` | `/obj/item/rogueweapon/sword/long/training` |
| `/obj/item/weapon/polearm/spear` | `/obj/item/rogueweapon/spear` |
| `/obj/item/weapon/polearm/woodstaff/aries` | `/obj/item/rogueweapon/woodstaff/aries` |
| `/obj/item/weapon/polearm/woodstaff/quarterstaff` | `/obj/item/rogueweapon/woodstaff/quarterstaff` |
| `/obj/item/weapon/scabbard/sword` | `/obj/item/rogueweapon/scabbard/sword` |
| `/obj/item/weapon/shield/tower/buckleriron` | `/obj/item/rogueweapon/shield/buckler` |
| `/obj/item/weapon/sword/long/exe/cloth` | `/obj/item/rogueweapon/sword/long/exe/cloth` |
| `/obj/item/weapon/sword/sabre/cutlass` | `/obj/item/rogueweapon/sword/cutlass` |
| `/obj/item/weapon/sword/scimitar/messer` | `/obj/item/rogueweapon/sword/short/messer` |
| `/obj/item/weapon/thresher/military` | `/obj/item/rogueweapon/flail/militia` |
| `/obj/item/weapon/tongs` | `/obj/item/rogueweapon/tongs` |
| `/obj/item/weapon/whip/repenta` | `/obj/item/rogueweapon/whip` |
