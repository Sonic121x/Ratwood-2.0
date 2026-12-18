# 远航职业与出生点

本图用 `voyager.dmm` 选择 [职业调整](jobs.dm)，地图内部名称为 `Voyage`。对应的上游版本是 [Monkestation/Vanderlin 的 e10440c](https://github.com/Monkestation/Vanderlin/blob/e10440c83f07d1f21f11790e4b8cc10937cd4ebc/_maps/map_files/voyager/map_adjustment_voyager.dm)。下表中上游路径省略 `/datum/job/`，本地职业路径省略 `/datum/job/roguetown/`，地标省略 `/obj/effect/landmark/start/`。

## 选职与服装

名额顺序为开局、迟入总上限，两数不相加。`1000` 仍有上限，`-1` 表示不限人数。迟入仍须通过 Ratwood 的职业资格检查。角色偏好、迟入链接、封禁和出生点均使用内部键。

| 上游岗位 | 本地路径与内部键 | 显示称号 | 名额 | 开局地标 | 迟入入口 | 衣装与能力 |
| --- | --- | --- | --- | --- | --- | --- |
| `lord` | `lord` · `Grand Duke` | 船长，所有性别相同 | 1 / 0 | `lord` | 不开放 | 沿用四种君主分支的技能。穿丝绸外套、衬衫、半披风和皮靴，三角帽继承唯一王冠和传讯功能。预览使用普通三角帽。 |
| `farmer` | `farmer` · `Soilson` | 农人、农妇 | 1000 / 1000 | `farmer` | 船上通用迟入点 | 水手衫、水手裤、布帽和皮靴，保留农具、钥匙与农业技能。 |
| `miner` | `voyager/miner` · `Miner` | 矿工 | 1000 / 1000 | `voyager/miner`，原 `woodsman` | 同开局地标 | 水手衫、水手裤和皮靴，保留镐、矿袋、探矿与采矿技能。 |
| `blacksmith` | `voyager/blacksmith` · `Blacksmith` | 铁匠 | -1 / -1 | `voyager/blacksmith`，原 `artificer` | 同开局地标 | 继承铁匠围裙、手套、锤钳、原料和两次模具选择。另配船上铁匠铺的 `crafterguild` 钥匙。 |
| `undertaker` · `JOB_GRAVETENDER` | `voyager/undertaker` · `Mortician` | 守墓人 | -1 / -1 | `voyager/undertaker`，原 `tombwarden` | 同开局地标 | 信奉内克拉。使用本地兜帽、祭袍、圣徽、铲杖、香炉和丧葬工具，获神术、天界语及相应技能。 |

三个 `voyager/` 岗位仅在远航注册。矿工和铁匠各用一个只含原有对应分支的选职组，原分支从镇民和朝圣者的选单移出，解除分支的 20 人上限。行会铁匠和囚犯铁匠仍属于各自的职业。船长无法通过婚姻选项重新开放王配或求婚贵胄，也不再获得招募仆役、城卫和林地守卫的法术。

## 上游禁用的 34 项

下表中的岗位开局和迟入名额均为 0，不提供可用的职业出生点、迟入入口或服装。保留在原图上的地标不授予选职资格。标注为分支的条目从所属选单移除，其他分支保留。标注为缺席的岗位在本地没有独立对应项。

| 上游标识 | 本地路径或分支 | 内部键与中文称号 | 处理说明 |
| --- | --- | --- | --- |
| `orphan` | `orphan` | `Vagabond` 流浪者 | 原 `late/orphan` 保留为 `orphanlate`，正常选职关闭。 |
| `artificer` | `/datum/advclass/artificer`、`/datum/advclass/guildsman/engineer` | 巧匠、公会工程师 | 分支。行会工匠仍可选择行会铁匠。 |
| `carpenter` | `/datum/advclass/builder`、`/datum/advclass/prisoner_carpenter` | 工匠、囚犯木匠 | 分支。保留伐木工和其他囚犯分支。 |
| `tomb_warden` | 缺席 | 墓卫 | 与 `undertaker` 不同。保留守墓人与佩斯特拉的守护人。 |
| `matron` | 缺席 | 孤儿院院长 | 无独立岗位。 |
| `butler` | `butler` | `Seneschal` 首席管家 | 禁用。 |
| `grabber` | 缺席 | `JOB_STEVEDORE` 装卸工 | 上游另有 `shophand`，保留店伙计及其本地装备。 |
| `captain` | `captain` | `Knight Captain` 骑士队长 | 禁用。船长由君主担任。 |
| `consort` | `lady` | `Consort` 王配、王妃 | 禁用。婚姻回调同时受地图限制。 |
| `courtphys` | `physician` | `Head Physician` 首席医师 | 禁用。药剂师仍可使用诊所出生点。 |
| `hand` | `hand` | `Hand` 执政之手 | 禁用。 |
| `merchant` | `merchant` | `Merchant` 商人 | 禁用。 |
| `forestwarden` | `wardenmaster` | `Master Warden` 守林总长 | 禁用。 |
| `forestguard` | `warden` | `Warden` 守林人 | 禁用。 |
| `forestenforcer` | `baron_retainer` | `Retainer` 男爵家臣 | 以本地男爵的亲随替代上游守林总长副手。 |
| `forestpreacher` | 缺席 | 林地传教士 | 无独立岗位。 |
| `forestsupport` | `vanguard` | `Vanguard` 先锋守卒 | 以本地林地守备的新兵岗位替代。 |
| `gatemaster` | `watchcaptain` | `Watch Captain` 守望队长 | 对应城防指挥岗位。 |
| `royalknight` | `knight` | `Knight` 骑士、女骑士 | 禁用。 |
| `town_elder` | `veteran` | `Veteran` 老兵 | 以本地资深战士替代。 |
| `lieutenant` | `sergeant` | `Sergeant` 军士长、女军士长 | 对应驻军副职。 |
| `prince` | `prince` | `Prince` 王子、公主 | 禁用。 |
| `servant` | `servant` | `Servant` 仆役 | 禁用。 |
| `bapprentice` | `gapprentice` | `Guild Apprentice` 行会学徒 | 对应本地铁匠学徒。 |
| `bandit` | `bandit` | `Bandit` 自由民 | 同时阻止事件和混乱投票新增名额。 |
| `minor_noble` | `baron` | `Baron` 男爵、女男爵 | 以本地下城区贵族替代。 |
| `guardsman` | `guardsman` | `City Guard` 城卫 | 禁用。 |
| `courtagent` | `adventurer/courtagent` | `Court Agent` 宫廷密探 | 保留冒险者父职业。 |
| `archivist` | `archivist` | `Archivist` 档案官 | 禁用。 |
| `templar` | `templar` | `Templar` 圣堂武士 | 禁用。 |
| `inquisitor` | `puritan` | `Inquisitor` 审判官 | 禁用。 |
| `absolver` | `absolver` | `Absolver` 赦罪师 | 禁用。 |
| `adept` | 缺席 | 审判所见习生 | 无独立岗位。教会侍僧仍可选择。 |
| `orthodoxist` | `orthodoxist` | `Orthodoxist` 正教徒 | 禁用。 |

本地另关闭与船上设施无关的沙城及部族岗位，包括 `cataphract`、`headslave`、`janissary`、`janissarysergeant`、`azeb`、`azebagha`、`slavemaster`、`slave`、`dtchaplain`、`adventurer/courtslave`、`tribalchieftain`、`tribalshaman`、`tribalguard`、`tribalrabble` 和 `tribalvillager`。这些属于 Ratwood 地图差异，不计入上游 34 项。

## 船上入口与事件

| 上游入口 | 船上地标 | 使用方式 |
| --- | --- | --- |
| `villager` | `voyager/crew` | 镇民开局和迟入。载图后，缺少专用地标的本地开局岗位优先取已有迟入点，否则分配船员铺位。 |
| `outsider` | `voyager/arrival` | 冒险者、难民、朝圣者、移民、骷髅、弃民、豺狼人和刺客的入口。仅提供出生位置，不另开名额。 |
| `mercenary`、`late/mercenary` | `mercenary`、`mercenarylate` | 佣兵沿用本地分支和装备，船上未放置佣兵招募雕像。常住居民仍按本地优先规则进入酒馆或镇民区。 |
| `innkeep`、`innkeep_son` | `barkeeper`、`knavewench` | 酒馆老板和酒馆伙计。 |
| `clinicapprentice`、`feldsher` | `apothecary` | 对应本地药剂师。 |
| `prisoner`、`sweeper` | `prisonerr`、`vagrant` | 对应囚犯（城镇）与乞丐。 |
| `backup_join` | `/obj/effect/landmark/latejoin` | 无专用迟入入口时使用船上通用迟入点。 |

说书人和随机事件在本图停用 `solo/lich`、`solo/rebel`、`solo/vampires`、`solo/vampires_and_werewolves`、`solo/werewolf` 和 `solo/aspirants`。另关闭 `migrant_wave/lich`、`solo/bandits` 与 `migrant_wave/bandits`，防止使用缺失的据点或重开自由民。混乱投票排除新增自由民名额及强制触发上述事件的修正项。独立的 `solo/masquerade` 沿用 Ratwood 规则。此表描述正常选职与自动事件，管理员强制触发不在此范围内。
