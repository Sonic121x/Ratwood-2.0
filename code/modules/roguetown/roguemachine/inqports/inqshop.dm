/datum/inqports/reliquary/
	category = 1 // Category for the HERMES. They are - "✤ SUPPLIES ✤", "✤ ARTICLES ✤", "✤ RELIQUARY ✤", "✤ WARDROBE ✤", "✤ EQUIPMENT ✤".

/datum/inqports/supplies/
	category = 2	// Category for the HERMES. They are - "✤ SUPPLIES ✤", "✤ ARTICLES ✤", "✤ RELIQUARY ✤", "✤ WARDROBE ✤", "✤ EQUIPMENT ✤".

/datum/inqports/articles/
	category = 3	// Category for the HERMES. They are - "✤ SUPPLIES ✤", "✤ ARTICLES ✤", "✤ RELIQUARY ✤", "✤ WARDROBE ✤", "✤ EQUIPMENT ✤".

/datum/inqports/equipment/
	category = 4 // Category for the HERMES. They are - "✤ SUPPLIES ✤", "✤ ARTICLES ✤", "✤ RELIQUARY ✤", "✤ WARDROBE ✤", "✤ EQUIPMENT ✤".

/datum/inqports/wardrobe/
	category = 5 // Category for the HERMES. They are - "✤ SUPPLIES ✤", "✤ ARTICLES ✤", "✤ RELIQUARY ✤", "✤ WARDROBE ✤", "✤ EQUIPMENT ✤".


/obj/structure/closet/crate/chest/inqcrate/supplies/
	name = "宗审补给箱"
	desc = "乳香木制的箱子，烙着普赛顿宗教裁判所的徽记。"

/obj/structure/closet/crate/chest/inqcrate/articles/
	name = "宗审物资箱"
	desc = "乳香木制的箱子，烙着普赛顿宗教裁判所的徽记。"

/obj/structure/closet/crate/chest/inqreliquary/relic/
	name = "圣物匣"
	desc = "一只饰纹繁复的乳香木箱，包银加固，烙着大主教的私人徽记。专用于收存圣物。"

/obj/structure/closet/crate/chest/inqcrate/equipment/
	name = "宗审装备箱"
	desc = "乳香木制的箱子，烙着普赛顿宗教裁判所的徽记。"

/obj/structure/closet/crate/chest/inqcrate/wardrobe/
	name = "宗审服装箱"
	desc = "乳香木制的箱子，烙着普赛顿宗教裁判所的徽记。"

/// ✤ RELIQUARY ✤ START HERE! WOW!

//No idea how to make this show up. Relocate 'relic'-type items here, when able.

/// ✤ SUPPLIES ✤ START HERE! WOW!

/datum/inqports/supplies/extrafunding
	name = "大主教的津贴——数百玛门"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/extrafunding
	marquescost = 16
	maximum = 3

/obj/item/roguecoin/silver/inqpile/Initialize(mapload)
	. = ..()
	set_quantity(20)

/obj/structure/closet/crate/chest/inqcrate/supplies/extrafunding/Initialize(mapload)
	. = ..()
	new /obj/item/roguecoin/silver/inqpile(src)
	new /obj/item/roguecoin/silver/inqpile(src)
	new /obj/item/roguecoin/silver/inqpile(src)
	new /obj/item/roguecoin/silver/inqpile(src)

/datum/inqports/supplies/bullion
	name = "大主教的银锭——祝圣银"
	item_type = /obj/structure/closet/crate/chest/inqreliquary/relic/bullion/
	marquescost = 16
	maximum = 5

/obj/structure/closet/crate/chest/inqreliquary/relic/bullion/Initialize(mapload)
	. = ..()
	new /obj/item/ingot/silverblessed/bullion(src)
	new /obj/item/ingot/silverblessed/bullion(src)
	new /obj/item/ingot/silverblessed/bullion(src)
	new /obj/item/ingot/silverblessed/bullion(src)
	new /obj/item/ingot/silverblessed/bullion(src)
	new /obj/item/ingot/silverblessed/bullion(src)

/datum/inqports/supplies/quicksilver
	name = "大主教的药膏——祛除血咒"
	item_type = /obj/item/quicksilver
	maximum = 1
	marquescost = 12

/datum/inqports/supplies/litany
	name = "大主教的连祷——为一件普赛顿武器赐福"
	item_type = /obj/item/inqarticles/litany
	maximum = 5
	marquescost = 6

/datum/inqports/supplies/silverblessedslingbullet
	name = "10 颗祝圣银制投石弹与投石索"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/silverblessedslingbullet
	marquescost = 5 //this shit hurts a surprising amount

/obj/structure/closet/crate/chest/inqcrate/supplies/silverblessedslingbullet/Initialize(mapload)
	. = ..()
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/ammo_casing/caseless/rogue/sling_bullet/silverblessed(src)
	new /obj/item/quiver/sling(src)
	new /obj/item/gun/ballistic/revolver/grenadelauncher/sling(src)


/datum/inqports/supplies/hound
	name = "猎犬装置"
	item_type = /obj/item/inqhound
	marquescost = 2

/datum/inqports/supplies/scanner
	name = "嗅探器"
	item_type = /obj/item/inqscanner
	marquescost = 2

/datum/inqports/supplies/psybuns
	name = "奥塔万面包坊特供箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/psybuns
	marquescost = 8

/obj/structure/closet/crate/chest/inqcrate/supplies/psybuns/Initialize(mapload)
	. = ..()
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun_jamtallowed(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/food/snacks/rogue/psycrossbun(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/blessedwater(src)

/datum/inqports/supplies/medical
	name = "缝合针与绷带卷（各 5 份）"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/medical
	marquescost = 3

/obj/item/natural/bundle/cloth/roll/Initialize(mapload)
	. = ..()
	icon_state = "clothroll2"
	amount = 10
	grid_width = 64

/obj/structure/closet/crate/chest/inqcrate/supplies/medical/Initialize(mapload)
	. = ..()
	new /obj/item/needle(src)
	new /obj/item/needle(src)
	new /obj/item/needle(src)
	new /obj/item/needle(src)
	new /obj/item/needle(src)
	new /obj/item/natural/bundle/cloth/bandage/full(src)
	new /obj/item/natural/bundle/cloth/bandage/full(src)
	new /obj/item/natural/bundle/cloth/bandage/full(src)
	new /obj/item/natural/bundle/cloth/bandage/full(src)
	new /obj/item/natural/bundle/cloth/bandage/full(src)

/datum/inqports/supplies/revivalpotion
	name = "圣伊欧拉的复生灵药"
	item_type = /obj/item/reagent_containers/glass/bottle/revival
	marquescost = 10

/datum/inqports/supplies/strongredbig
	name = "3 瓶强效生命药水"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/strongredbig
	marquescost = 6
	maximum = 3

/obj/structure/closet/crate/chest/inqcrate/supplies/strongredbig/Initialize(mapload)
	. = ..()
	new /obj/item/reagent_containers/glass/bottle/rogue/healthpotnew(src)
	new /obj/item/reagent_containers/glass/bottle/rogue/healthpotnew(src)
	new /obj/item/reagent_containers/glass/bottle/rogue/healthpotnew(src)

/datum/inqports/supplies/strongred
	name = "3 小瓶强效生命药水"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/strongred
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/supplies/strongred/Initialize(mapload)
	. = ..()
	new /obj/item/reagent_containers/glass/bottle/alchemical/healthpotnew(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/healthpotnew(src)
	new /obj/item/reagent_containers/glass/bottle/alchemical/healthpotnew(src)

/datum/inqports/supplies/lifeblood
	name = "3 瓶生命药水"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/lifeblood
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/supplies/lifeblood/Initialize(mapload)
	. = ..()
	new /obj/item/reagent_containers/glass/bottle/rogue/healthpot(src)
	new /obj/item/reagent_containers/glass/bottle/rogue/healthpot(src)
	new /obj/item/reagent_containers/glass/bottle/rogue/healthpot(src)

/datum/inqports/supplies/manna
	name = "3 瓶法力药水"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/manna
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/supplies/manna/Initialize(mapload)
	. = ..()
	new /obj/item/reagent_containers/glass/bottle/rogue/manapot(src)
	new /obj/item/reagent_containers/glass/bottle/rogue/manapot(src)
	new /obj/item/reagent_containers/glass/bottle/rogue/manapot(src)

/datum/inqports/supplies/flint
	name = "1 件取火工具"
	item_type = /obj/item/flint
	marquescost = 1

/datum/inqports/supplies/smokes
	name = "3 枚烟雾弹"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/smokes
	marquescost = 2

/obj/structure/closet/crate/chest/inqcrate/supplies/smokes/Initialize(mapload)
	. = ..()
	new /obj/item/bomb/smoke(src)
	new /obj/item/bomb/smoke(src)
	new /obj/item/bomb/smoke(src)

/datum/inqports/supplies/bottlebombs
	name = "3 枚瓶装炸弹"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/bottlebombs
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/supplies/tntstick/Initialize(mapload)
	. = ..()
	new /obj/item/tntstick(src)
	new /obj/item/tntstick(src)
	new /obj/item/tntstick(src)

/obj/structure/closet/crate/chest/inqcrate/supplies/bottlebombs/Initialize(mapload)
	. = ..()
	new /obj/item/bomb(src)
	new /obj/item/bomb(src)
	new /obj/item/bomb(src)

/datum/inqports/supplies/tnt
	name = "3 根爆粉棒"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/tnt
	marquescost = 4
	maximum = 3

/obj/structure/closet/crate/chest/inqcrate/supplies/tnt/Initialize(mapload)
	. = ..()
	new /obj/item/tntstick(src)
	new /obj/item/tntstick(src)
	new /obj/item/tntstick(src)

/datum/inqports/supplies/tntsatchel
	name = "1 包爆粉"
	item_type = /obj/item/satchel_bomb
	marquescost = 6
	maximum = 3

// ✤ ARTICLES ✤ RIGHT HERE! THAT'S RIGHT!

/datum/inqports/articles/crankbox
	name = "圣物——永护手摇乐匣"
	item_type = /obj/structure/closet/crate/chest/inqreliquary/relic/crankbox/
	marquescost = 16
	maximum = 1

/obj/structure/closet/crate/chest/inqreliquary/relic/crankbox/Initialize(mapload)
	. = ..()
	new /obj/item/psydonmusicbox(src)

/datum/inqports/articles/psymaul
	name = "圣物——永碎巨锤"
	item_type = /obj/structure/closet/crate/chest/inqreliquary/relic/psymaul/
	marquescost = 6 //its meant to be easy to aquire, even solo orthodoxists can get it. unique weapon/wall leveling tool, marq shop keeps it from being stolen until you get the thing.
	maximum = 1
	//it does 15% of max structure integ as damage, get siegebows if you want more leveling walls and faster.

//Intended to exist seperate to inquisitor.

/obj/structure/closet/crate/chest/inqreliquary/relic/psymaul/Initialize(mapload)
	. = ..()
	new /obj/item/rogueweapon/mace/maul/grand/psy(src)
	new /obj/item/rogueweapon/scabbard/gwstrap(src) //so you can lug it around

/datum/inqports/articles/bmirror
	name = "圣物——永鉴之镜"
	item_type = /obj/structure/closet/crate/chest/inqreliquary/relic/bmirror/
	marquescost = 8
	maximum = 8

/obj/structure/closet/crate/chest/inqreliquary/relic/bmirror/Initialize(mapload)
	. = ..()
	new /obj/item/inqarticles/bmirror(src)

/datum/inqports/articles/superbow
	name = "圣物——永裂攻城弩"
	item_type = /obj/structure/closet/crate/chest/inqreliquary/relic/superbow/
	marquescost = 16
	maximum = 1

/obj/structure/closet/crate/chest/inqreliquary/relic/superbow/Initialize(mapload)
	. = ..()
	new /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/heavy/relic/marque(src)
	new /obj/item/quiver/bolt/heavy/stake_silver(src)

/datum/inqports/articles/psyarmor
	name = "圣物——永御板甲"
	item_type = /obj/structure/closet/crate/chest/inqreliquary/relic/psyarmor/
	marquescost = 20 //I mean it's on-demand fullplate
	maximum = 1

/obj/structure/closet/crate/chest/inqreliquary/relic/psyarmor/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/head/roguetown/helmet/heavy/ordinatorhelm(src)
	new /obj/item/clothing/suit/roguetown/armor/plate/full/fluted/ornate/ordinator(src)
	new /obj/item/clothing/wrists/roguetown/bracers/psythorns(src)
	new /obj/item/clothing/head/roguetown/helmet/blacksteel/psychains(src)
	new /obj/item/clothing/shoes/roguetown/boots/otavan/inqboots(src)
	new /obj/item/clothing/gloves/roguetown/plate(src)
	new /obj/item/clothing/under/roguetown/platelegs(src)
	new /obj/item/clothing/suit/roguetown/armor/leather/studded/cuirbouilli(src)

/datum/inqports/articles/stampstuff
	name = "1 块红封蜡"
	item_type = /obj/item/reagent_containers/food/snacks/tallow/red
	marquescost = 2

/datum/inqports/articles/stamppot
	name = "1 口封蜡锅"
	item_type = /obj/item/inqarticles/tallowpot
	marquescost = 2

/datum/inqports/articles/blessedring
	name = "1 枚祝圣印戒"
	item_type = /obj/item/clothing/ring/signet/silver
	marquescost = 4

/datum/inqports/articles/indexers
	name = "3 台索引器"
	item_type = /obj/structure/closet/crate/chest/inqcrate/articles/indexers
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/articles/indexers/Initialize(mapload)
	. = ..()
	new /obj/item/inqarticles/indexer(src)
	new /obj/item/inqarticles/indexer(src)
	new /obj/item/inqarticles/indexer(src)

/datum/inqports/articles/accusations
	name = "3 份控罪状"
	item_type = /obj/structure/closet/crate/chest/inqcrate/articles/accusations
	marquescost = 6

/obj/structure/closet/crate/chest/inqcrate/articles/accusations/Initialize(mapload)
	. = ..()
	new /obj/item/paper/inqslip/accusation(src)
	new /obj/item/paper/inqslip/accusation(src)
	new /obj/item/paper/inqslip/accusation(src)

/datum/inqports/articles/confessions
	name = "3 份供述状"
	item_type = /obj/structure/closet/crate/chest/inqcrate/articles/confessions
	marquescost = 6

/obj/structure/closet/crate/chest/inqcrate/articles/confessions/Initialize(mapload)
	. = ..()
	new /obj/item/paper/inqslip/confession(src)
	new /obj/item/paper/inqslip/confession(src)
	new /obj/item/paper/inqslip/confession(src)

/datum/inqports/articles/indexaccused
	name = "索引器与控罪状（各 3 份）"
	item_type = /obj/structure/closet/crate/chest/inqcrate/articles/indexaccused
	marquescost = 6
	maximum = 3

/obj/structure/closet/crate/chest/inqcrate/articles/indexaccused/Initialize(mapload)
	. = ..()
	new /obj/item/inqarticles/indexer(src)
	new /obj/item/inqarticles/indexer(src)
	new /obj/item/inqarticles/indexer(src)
	new /obj/item/paper/inqslip/accusation(src)
	new /obj/item/paper/inqslip/accusation(src)
	new /obj/item/paper/inqslip/accusation(src)

// ✤ EQUIPMENT ✤ BELONGS HERE! JUST BELOW!

/datum/inqports/equipment/silvheavybolt
	name = "1 支银制重弩矢"
	item_type = /obj/item/ammo_casing/caseless/rogue/heavy_bolt/silver
	marquescost = 6

/datum/inqports/equipment/silverstake
	name = "1 根银尖桩矢"
	item_type = /obj/item/rogueweapon/huntingknife/idagger/silver/stake/preblessed
	maximum = 5
	marquescost = 8

/datum/inqports/supplies/blessedbolts
	name = "1 袋银尖裂矢"
	item_type = /obj/item/quiver/holybolts
	marquescost = 6

/datum/inqports/supplies/blessedbolts
	name = "1 袋燃烧弩矢"
	item_type = /obj/item/quiver/pyrobolts
	marquescost = 8

/datum/inqports/supplies/siegestake
	name = "1 袋攻城桩矢"
	item_type = /obj/item/quiver/bolt/heavy/stake
	marquescost = 8

/datum/inqports/supplies/siegestakesilver
	name = "1 袋银尖攻城桩矢"
	maximum = 3
	item_type = /obj/item/quiver/bolt/heavy/stake_silver
	marquescost = 12

/datum/inqports/equipment/nocshades
	name = "1 副诺克遮光镜"
	item_type = /obj/item/clothing/mask/rogue/spectacles/inq
	marquescost = 8

/datum/inqports/equipment/climbinggear
	name = "1 套攀爬装备"
	item_type = /obj/item/clothing/climbing_gear
	marquescost = 6

/datum/inqports/equipment/garrote
	name = "1 条绞喉索"
	item_type = /obj/item/inqarticles/garrote
	marquescost = 4

/datum/inqports/equipment/listener
	name = "1 台监听器"
	item_type = /obj/item/listeningdevice
	marquescost = 2

/datum/inqports/equipment/whisperer
	name = "1 台密语器"
	item_type = /obj/item/speakerinq
	marquescost = 2

/datum/inqports/equipment/inqcordage
	name = "3 卷审讯绳"
	item_type = /obj/structure/closet/crate/chest/inqcrate/equipment/inqcordage
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/equipment/inqcordage/Initialize(mapload)
	. = ..()
	new /obj/item/rope/inqarticles/inquirycord(src)
	new /obj/item/rope/inqarticles/inquirycord(src)
	new /obj/item/rope/inqarticles/inquirycord(src)

/datum/inqports/equipment/chains
	name = "3 段锁链"
	item_type = /obj/structure/closet/crate/chest/inqcrate/supplies/chains
	marquescost = 6

/obj/structure/closet/crate/chest/inqcrate/supplies/chains/Initialize(mapload)
	. = ..()
	new /obj/item/rope/chain(src)
	new /obj/item/rope/chain(src)
	new /obj/item/rope/chain(src)

/datum/inqports/equipment/blackbags
	name = "3 个黑头套"
	item_type = /obj/structure/closet/crate/chest/inqcrate/equipment/blackbags
	marquescost = 6

/obj/structure/closet/crate/chest/inqcrate/equipment/blackbags/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/head/inqarticles/blackbag(src)
	new /obj/item/clothing/head/inqarticles/blackbag(src)
	new /obj/item/clothing/head/inqarticles/blackbag(src)

/datum/inqports/equipment/psybles
	name = "3 册普赛顿正教典籍"
	item_type = /obj/structure/closet/crate/chest/inqcrate/articles/psybles
	marquescost = 3

/obj/structure/closet/crate/chest/inqcrate/articles/psybles/Initialize(mapload)
	. = ..()
	new /obj/item/book/rogue/bibble/psy(src)
	new /obj/item/book/rogue/bibble/psy(src)
	new /obj/item/book/rogue/bibble/psy(src)

/datum/inqports/equipment/inqscomm
	name = "1 枚审判所SCOM传讯印戒"
	item_type = /obj/item/clothing/ring/signet/silver/inqscomm
	marquescost = 6

/datum/inqports/equipment/runelock
	name = "符文锁手枪"
	item_type = /obj/structure/closet/crate/chest/inqcrate/equipment/runelock
	marquescost = 16
	maximum = 2
/obj/structure/closet/crate/chest/inqcrate/equipment/runelock/Initialize(mapload)
	. = ..()
	new /obj/item/quiver/twilight_bullet/runicbag(src)
	new /obj/item/gun/ballistic/revolver/rune/twilight_runelock/lesser(src)
	new /obj/item/storage/belt/rogue/leather/twilight_holsterbelt(src)

// ✤ WARDROBE ✤ STARTS HERE! YEP!

/obj/item/clothing/neck/roguetown/fencerguard/inq
	color = "#8b1414"
	detail_color = "#99b2b1"

/obj/item/clothing/suit/roguetown/armor/gambeson/heavy/otavan/inq
	color = "#8b1414"
	detail_color = "#99b2b1"

/datum/inqports/wardrobe/psycross
	name = "1 枚教十字"
	item_type = /obj/item/clothing/neck/roguetown/psicross
	marquescost = 2

/datum/inqports/wardrobe/psycrosssilver
	name = "1 枚银教十字"
	item_type = /obj/item/clothing/neck/roguetown/psicross/silver
	marquescost = 12

/datum/inqports/wardrobe/otavansatchel
	name = "1 个奥塔万挎包"
	item_type = /obj/item/storage/backpack/rogue/satchel/otavan
	marquescost = 3

/datum/inqports/wardrobe/otavansatchel/short
	name = "1 个奥塔万短挎包"
	item_type = /obj/item/storage/backpack/rogue/satchel/otavan/short
	marquescost = 4

/datum/inqports/wardrobe/satchelbelted
	name = "1 个系带挎包"
	item_type = /obj/item/storage/backpack/rogue/satchel/beltpack
	marquescost = 6

/datum/inqports/wardrobe/psysack
	name = "1 副普赛顿式面罩"
	item_type = /obj/item/clothing/mask/rogue/sack/psy
	marquescost = 3

/datum/inqports/wardrobe/strangemask
	name = "1 张告解官的古怪面具"
	item_type = /obj/item/clothing/mask/rogue/facemask/steel/confessor
	marquescost = 6

/datum/inqports/wardrobe/psydonthorns
	name = "1 件普赛顿荆棘腕甲"
	item_type = /obj/item/clothing/wrists/roguetown/bracers/psythorns
	marquescost = 12

/datum/inqports/wardrobe/psydonchains
	name = "1 件普赛顿式链饰盔圈"
	item_type = /obj/item/clothing/head/roguetown/helmet/blacksteel/psychains
	marquescost = 6

/datum/inqports/wardrobe/psydonhelms
	name = "普赛顿大盔套装箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/equipment/psydonhelms
	marquescost = 12
	maximum = 1

/obj/structure/closet/crate/chest/inqcrate/equipment/psydonhelms/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/head/roguetown/helmet/heavy/psydonbarbute(src)
	new /obj/item/clothing/head/roguetown/helmet/heavy/psysallet(src)
	new /obj/item/clothing/head/roguetown/helmet/heavy/psybucket(src)
	new /obj/item/clothing/head/roguetown/helmet/heavy/psydonhelm(src)
	new /obj/item/clothing/head/roguetown/helmet/heavy/volfplate/psydonic(src)
	new /obj/item/clothing/head/roguetown/helmet/heavy/absolver(src)

/datum/inqports/wardrobe/fencerset
	name = "奥塔万击剑师衬甲衣箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/fencerset
	marquescost = 12

/obj/structure/closet/crate/chest/inqcrate/wardrobe/fencerset/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/otavan/inq(src)
	new /obj/item/clothing/neck/roguetown/fencerguard/inq(src)
	new /obj/item/clothing/gloves/roguetown/otavan(src)
	new /obj/item/clothing/under/roguetown/heavy_leather_pants/otavan(src)
	new /obj/item/clothing/shoes/roguetown/boots/otavan(src)

/datum/inqports/wardrobe/fencersthree
	name = "奥塔万击剑师三件棉甲箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/fencersthree
	marquescost = 12

/obj/structure/closet/crate/chest/inqcrate/wardrobe/fencersthree/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/otavan/inq(src)
	new /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/otavan/inq(src)
	new /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/otavan/inq(src)

/datum/inqports/wardrobe/confessionalcombo
	name = "告解套装箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/confessionalcombo
	marquescost = 12

/obj/structure/closet/crate/chest/inqcrate/wardrobe/confessionalcombo/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/head/roguetown/roguehood/psydon/confessor(src)
	new /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/confessor(src)

/datum/inqports/wardrobe/inspectorcoat
	name = "宗审官换洗衣物箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/inspectorcoats
	marquescost = 12

/obj/structure/closet/crate/chest/inqcrate/wardrobe/inspectorcoats/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/head/roguetown/inqhat(src)
	new /obj/item/clothing/suit/roguetown/armor/plate/scale/inqcoat(src)
	new /obj/item/clothing/head/roguetown/inqhat(src)
	new /obj/item/clothing/suit/roguetown/armor/plate/scale/inqcoat(src)

/datum/inqports/wardrobe/inspector
	name = "宗审官私人衣箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/inspector
	marquescost = 12

/obj/structure/closet/crate/chest/inqcrate/wardrobe/inspector/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/head/roguetown/inqhat(src)
	new /obj/item/clothing/suit/roguetown/armor/plate/scale/inqcoat(src)
	new /obj/item/clothing/gloves/roguetown/otavan/inqgloves(src)
	new /obj/item/clothing/shoes/roguetown/boots/otavan/inqboots(src)

/datum/inqports/wardrobe/psydonianstandard
	name = "宗审仪仗套装箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/psydonian
	marquescost = 12

/obj/structure/closet/crate/chest/inqcrate/wardrobe/psydonian/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/under/roguetown/heavy_leather_pants/otavan(src)
	new /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/inq(src)
	new /obj/item/clothing/gloves/roguetown/otavan/psygloves(src)
	new /obj/item/clothing/shoes/roguetown/boots/psydonboots(src)

/datum/inqports/wardrobe/nobledressup
	name = "「贵胄的代价」礼服箱"
	item_type = /obj/structure/closet/crate/chest/inqcrate/wardrobe/nobledressup
	marquescost = 20

/obj/structure/closet/crate/chest/inqcrate/wardrobe/nobledressup/Initialize(mapload)
	. = ..()
	new /obj/item/clothing/cloak/lordcloak/ladycloak(src)
	new /obj/item/clothing/cloak/lordcloak(src)
	new /obj/item/clothing/suit/roguetown/shirt/tunic/noblecoat(src)
	new /obj/item/clothing/suit/roguetown/shirt/dress/royal(src)
	new /obj/item/clothing/wrists/roguetown/royalsleeves(src)
	new /obj/item/clothing/suit/roguetown/shirt/dress/royal/prince(src)
	new /obj/item/clothing/neck/roguetown/psicross/g(src)
	new /obj/item/clothing/neck/roguetown/psicross/g(src)
