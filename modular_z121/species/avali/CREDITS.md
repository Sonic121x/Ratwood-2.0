# 阿瓦利（Avali）

## 设计参考

SS14 Starlight 项目及贡献者的 [种族设定](https://github.com/ss14Starlight/space-station-14/blob/00d64fb0e591dca08beae9612570c16cf94fb947/Resources/Prototypes/_Starlight/Species/avali.yml)、[生理机制](https://github.com/ss14Starlight/space-station-14/blob/00d64fb0e591dca08beae9612570c16cf94fb947/Resources/Prototypes/_Starlight/Entities/Mobs/Species/avali.yml)、[器官与发声](https://github.com/ss14Starlight/space-station-14/blob/00d64fb0e591dca08beae9612570c16cf94fb947/Resources/Prototypes/_Starlight/Body/Organs/avali.yml)、[动作](https://github.com/ss14Starlight/space-station-14/blob/00d64fb0e591dca08beae9612570c16cf94fb947/Resources/Prototypes/_Starlight/Actions/avali.yml)、[体表花纹和饰品](https://github.com/ss14Starlight/space-station-14/blob/00d64fb0e591dca08beae9612570c16cf94fb947/Resources/Prototypes/_Starlight/Entities/Mobs/Customization/Marking/avali.yml)与[冠羽](https://github.com/ss14Starlight/space-station-14/blob/00d64fb0e591dca08beae9612570c16cf94fb947/Resources/Prototypes/_Starlight/Entities/Mobs/Customization/Marking/avali_hair.yml)。
玩法设计参考上述链接所指的提交 `00d64fb0e591dca08beae9612570c16cf94fb947`。本模块按 Ratwood 的分肢、意图、伤口和职业系统重新实现玩法。

## 身体和捏人贴图

贴图取自用户提供的 SS14 Starlight 源码包 `space-station-14-starlight-dev.zip`。ZIP 注释记录的资源版本为 [13bd46ce3dd14a3c26dafe566e2343205c552a1d](https://github.com/ss14Starlight/space-station-14/tree/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs)。
下表的相对路径以 `Resources/Textures/_Starlight/Mobs/` 为起点。每个链接指向对应图集的 `meta.json`。八份图集均注明 [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)，转换和改编后的贴图沿用该许可。

| 原始图集 | 用途 | 原作者与修改者 |
| --- | --- | --- |
| [Species/Avali/parts.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Species/Avali/parts.rsi/meta.json) | 身体、分肢和翼手 | MozarteanChaos 绘制，Zeyria 修改，AegisShieldDev 制作额外版本 |
| [Customization/Avali/avali_parts.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_parts.rsi/meta.json) | 四耳和尾羽 | MozarteanChaos 绘制，Zeyria 修改，AegisShieldDev 制作额外版本 |
| [Customization/Avali/avali_crests.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_crests.rsi/meta.json) | 冠羽 | MozarteanChaos 绘制，Zeyria 修改 |
| [Customization/Avali/avali_eyes.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_eyes.rsi/meta.json) | 左右眼花纹 | Huaqas 绘制 |
| [Customization/Avali/avali_jewelry.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_jewelry.rsi/meta.json) | 耳环和尾饰 | AegisShieldDev 绘制 |
| [Customization/Avali/avali_stripes_one.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_stripes_one.rsi/meta.json) | 条纹 | MozarteanChaos 绘制，Zeyria 修改 |
| [Customization/Avali/avali_trim_one.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_trim_one.rsi/meta.json) | 第一组镶边花纹 | MozarteanChaos 绘制，Zeyria 修改 |
| [Customization/Avali/avali_trim_two.rsi](https://github.com/ss14Starlight/space-station-14/blob/13bd46ce3dd14a3c26dafe566e2343205c552a1d/Resources/Textures/_Starlight/Mobs/Customization/Avali/avali_trim_two.rsi/meta.json) | 第二组镶边花纹 | MozarteanChaos 绘制，Zeyria 修改 |

表中使用原始署名里的 GitHub 用户名。原作者同时列出的 Discord 账号为 MozarteanChaos 的 `mozarteanchaos`（213813868282118144）、Zeyria 的 `zeyria`（232964236186353664）和 AegisShieldDev 的 `aegis_shield`（230542392300666881）。

OpenAI Codex 将原始 PNG 图层转换为 BYOND DMI，按 Ratwood 的分肢和染色方式拆分、组合并对齐各方向的图层，适配动作帧、骨化和义肢。伤痕与绷带沿用 Ratwood 现有的普通体型图层。

## 装备穿戴图

以下两份四向图集由 OpenAI Codex 根据 Ratwood 项目贡献者的原装备贴图和上述阿瓦利分肢轮廓制作，沿用 [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)。原装备取自本仓库提交 `54f9e81947e9edefe5d9bb1d4b7b7f5ef3a8e645`。

- `icons/footwear.dmi` 参考 [鞋靴和踝饰](../../../icons/roguetown/clothing/onmob/feet.dmi)及[精致凉鞋](../../../modular_rmh/icons/clothing/valentyi/onmob/toga_sandals.dmi)的款式和配色，按前后错开的双足重绘，并分别提供单腿状态。
- `icons/outerwear.dmi` 从 [裤装](../../../icons/roguetown/clothing/onmob/pants.dmi)、[裤管](../../../icons/roguetown/clothing/onmob/helpers/sleeves_pants.dmi)、[护甲和长袍](../../../icons/roguetown/clothing/onmob/armor.dmi)、[衬衣](../../../icons/roguetown/clothing/onmob/shirts.dmi)及[腰带](../../../icons/roguetown/clothing/onmob/belts.dmi)取色和延伸衣缘，用于覆盖侧腰、裤腿及袍摆的空隙。

## 本地制作的资源

- 特效图集 `icons/effects.dmi` 由 OpenAI Codex 为本模块绘制和编排。
- 声音由 OpenAI Sound 为本模块生成。Codex 使用 FFmpeg 分切、调音并转为单声道 Vorbis。日常短鸣使用 `speech.ogg`。八个主动表情分别使用 `chirp.ogg`、`hiss.ogg`、`purr.ogg`、`growl.ogg`、`trill.ogg`、`scree.ogg`、`call.ogg` 和 `squawk.ogg`。低吼和呼噜取材于同一段喉音，分别调音。

本模块沿用[仓库许可说明](../../../README.md)。新增代码采用 AGPL v3，新增本地美术和音效按 [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) 提供。
