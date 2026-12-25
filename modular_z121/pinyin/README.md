# 搜索用拼音数据

`readings.json` 来源于 [Unicode 17.0.0 的 Unihan.zip](https://www.unicode.org/Public/17.0.0/ucd/Unihan.zip) 中的 `Unihan_Readings.txt`。版权与许可见 [UNICODE-LICENSE.txt](UNICODE-LICENSE.txt)。

每个键是一组以空格分隔的无声调拼音，值是共享这组读音的汉字。更新时按码点合并 `kMandarin`、`kTGHZ2013`、`kXHC1983` 和 `kHanyuPinyin` 的读音，去掉字典位置前缀，按空格和逗号拆分。用 NFD 分解声调，把 u 加分音符转为 v，再删除组合音标。每字的拼音去重排序，再按相同读音集合分组。

`phrases.json` 用于游戏词组定音。每个汉字对应一个小写无声调音节，用空格分开，ü 写作 v。匹配从左到右，优先使用当前位置最长的词组。只把独立的显示名称传给拼音搜索，原始值、正文和路径保留原有处理方式。

## 资源与缓存

TGUI、状态栏和旧网页共用 DM 注册的 `z121_pinyin.js`。TGUI 通过 `index.ts` 调用当前窗口的匹配函数，主包不再内嵌词库。`matcher.js` 必须兼容旧浏览器。使用 BYOND 传输时，同一连接按文件名和哈希跳过重复发送。重连时项目会排除 JavaScript 预加载记录，资源可能重新发送。使用 Webroot 时由浏览器和资源服务器的缓存策略决定。

不同窗口各自维护内存索引。首次拼音匹配时才展开字表，创建面板会提前分批准备当前目录，每批最多 128 个名称。每个窗口最多缓存 16,384 个名称，未准备好的名称仍可立即搜索。

服务端开局统一排序商品，分批建立商品、分类、管理员物品目录和贤者之石可造物品的静态名称索引。动态名称按两组各 2,048 项轮换。筛选前调用一次 `z121_pinyin_query(原始关键词)`，再将结果传给 `z121_pinyin_find(名称, 已处理的关键词)`。命中时返回与 `findtext` 一致的字节位置，未命中返回 0。

两种售货机各自只保留最近一次搜索的总数和限额内的商品引用。关键词、可见分类、公开限制、数量上限或目录版本改变时重新筛选。价格、税费和玩家状态沿用实时计算。替换目录、增减商品及通过 VV 编辑相关字段会使目录缓存失效。今后若代码原地替换同数量的商品或修改名称、分类、公开限制，须调用 `SSmerchant.z121_invalidate_catalog()`。

## 搜索入口清单

按执行筛选的位置接入。相同名称可以共享拼音缓存，选择结果继续绑定各自的原值、引用或路径。下表记录代码接入范围，不能代替游戏内验证。

### TGUI 和本地前端

| 界面或组件 | 拼音匹配字段 | 保留的行为 |
| --- | --- | --- |
| `ListInputModal`、`CheckboxInput` | 选项显示名 | 原始值、取消和重名项不变。复选说明只查原文，单选隐藏搜索框时可用首字母定位。 |
| `Anvil`、`Carving`、`MiaCraft`、`BlueprintPlanner`、`Autosmither` | 配方、雕刻、蓝图名称和自动锻造的分类显示名 | 维持材料、分类、可制作条件和原始分类键。 |
| `LoadoutMenu`、`ChimericTechWeb`、`Commissioner/BrowseTab`、`Peddler`、`Purity` | 装备、研究节点、委托、货物组和物品名称 | 沿用各自的资格、识字和可见性限制。 |
| `EncyclopediaSidebar`、`PrintingPressArchive` | 条目名、独立材料或标题索引、书名、作者名 | 分隔的索引逐项匹配，书名和作者各用自己的查询。 |
| `NocEye`、`SpellLibrary` | 配方、材料及法术名 | 咒句、效果说明沿用原文搜索。 |
| `IntegratedCommands`、`GroupMindlink`、`Orbit`、`VampireRiftGate` | 指令、角色名、职业与分组、区域名 | 原命令、账号、引用和传送目标不变。 |
| `HydeAppearance`、`mahjong/VoicePicker` | 外观选项、语音角色名 | 维持原选项编号和语音名称的间隔符处理。 |
| `GoldenFinger`、`AIPractice`、`MonsterNest`、`AntagonistWorkshop` 及 `CatalogPicker` | 各自的角色、技能、属性、槽位、能力和目录名称 | 保留标识符及说明原文匹配。分页物品由服务器处理。 |
| `game_panel/Catalog`、`ReagentSpawner`、`ControllerOverview/SubsystemViews` | 创建目录、试剂、容器、别名和子系统名 | 保留路径优先、仅路径模式、试剂名称归一化和原有排序。 |
| `JobWhitelist/Access`、`JobWhitelist/Editors`、`EconomicPanel` | 职业、分类、权限组、在线角色和账本账户名 | 账号、提示、交易原因只查原文。经济面板的批量筛选交给服务器。 |

### 旧网页

| 入口 | 拼音匹配字段 | 保留的行为 |
| --- | --- | --- |
| `html/statbrowser.js` | 指令及表情显示名称 | 原命令、收藏和搜索框显示条件不变。 |
| `books/cookbook.dm` | 食典条目标题 | 做法和夹在正文中的原料只查原文。 |
| `html/create_object.html` | 物品、生物、地块和快速创建的名称 | 按路径搜索时不追加拼音。 |
| `player_panel.dm`、`dummy_records_panel.dm`、`permissionedit.dm` 和 `html/search.js` | 玩家名、真名、曾用名、职业、职级和权限名 | 账户标识只查原文。 |

### DM 服务端

| 入口 | 拼音匹配字段 | 保留的行为 |
| --- | --- | --- |
| `_goldface.dm`、`bathmaster.dm` | 商品、分类名 | 按名称排序的目录先检查可见范围，再匹配和统计，最多返回 30 项。 |
| `admin/antagonist/config.dm`、`items/void_cube_ui.dm` | 共用物品目录名、魔方当前记录名 | 匹配后再分页，目录每页 40 项、魔方每页 20 项。 |
| `items/philosophers_stone.dm` | 可造物品名 | 沿用原有相关度排序和 50 项上限。 |
| `verbs/debug.dm` | 职业选择器的中文职业及移民标题 | 关键词由原生窗口收集，原始职业键仍可查。仅查装备类型路径的快捷换装分支维持路径匹配。 |
| `treasury_snapshot.dm`、`Translation/world/treasury.dm` | 财政名单姓名、转入和转出账户及机构名 | 批量操作重新使用已应用条件，账号后缀和交易原因只查原文。 |

未改动 BYOND 原生列表的内置筛选、聊天高亮、任意变量值全文搜索和仅查路径或 ID 的入口。没有为原本无搜索框的下拉框新增界面。
