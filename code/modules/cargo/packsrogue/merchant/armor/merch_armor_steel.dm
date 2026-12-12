// Steel Armor
// Iron Ingot is 20 each.
// Each Steel Ingot is 35 each, 40 minimum price.
// Cured Leather is 5 each.
// For Steel Armor, we applies a base 1.25x multiplier AFTER ingot price to account for labor.
// Then round up to nearest 5.

/datum/supply_pack/rogue/armor_steel
	group = "护甲（钢）" // English: Armor (Steel)
	crate_name = "商会货箱"
	crate_type = /obj/structure/closet/crate/chest/merchant

// Steel Armor Section. Massive selection here so I am not going to include everything
/datum/supply_pack/rogue/armor_steel/haubergeon_steel
	name = "锁子短甲"
	cost = 50 // 1 Ingots
	contains = list(/obj/item/clothing/suit/roguetown/armor/chainmail)

/datum/supply_pack/rogue/armor_steel/hauberk_steel
	name = "锁子甲"
	cost = 90 // 2 Ingots
	contains = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk)

/datum/supply_pack/rogue/armor_steel/halfplate
	name = "钢制半身板甲"
	cost = 130 // 3 Ingots, 1 Cured Leather
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate)

/datum/supply_pack/rogue/armor_steel/halfplate_fluted
	name = "沟槽半身板甲"
	cost = 155 // 3 Ingots, 1 Iron, 1 Cured Leather
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/fluted)

/datum/supply_pack/rogue/armor_steel/fullplate
	name = "板甲"
	cost = 350 // 4 Steel, 1 Cured Leather - x2 cuz it is the best armor
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/full)

/datum/supply_pack/rogue/armor_steel/fullplate_fluted
	name = "沟槽板甲"
	cost = 380 // 4 Steel, 1 Iron, 1 Cured Leather - x2 cuz it is the best armor
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/full/fluted)

/datum/supply_pack/rogue/armor_steel/coatplates
	name = "板片外衣"
	cost = 95 // 2 Steel
	contains = list(/obj/item/clothing/suit/roguetown/armor/brigandine/coatplates)

/datum/supply_pack/rogue/armor_steel/cuirass_steel
	name = "钢胸甲"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/half)

/datum/supply_pack/rogue/armor_steel/scalemail
	name = "鳞甲"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/scale)

/datum/supply_pack/rogue/armor_steel/brigandine
	name = "板甲衣"
	cost = 100 // 2 Steel, 2 Cloth
	contains = list(/obj/item/clothing/suit/roguetown/armor/brigandine)

/datum/supply_pack/rogue/armor_steel/brigandine_light
	name = "轻型板甲衣"
	cost = 55 //1 Steel, 1 Leather
	contains = list(/obj/item/clothing/suit/roguetown/armor/brigandine/light)

/datum/supply_pack/rogue/armor_steel/chaincoif_steel
	name = "锁链护头巾"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/neck/roguetown/chaincoif)

/datum/supply_pack/rogue/armor_steel/chaincoif_steel_full
	name = "全覆式锁链护头巾"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/neck/roguetown/chaincoif/full)

/datum/supply_pack/rogue/armor_steel/chainmantle
	name = "锁链披肩"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/neck/roguetown/chaincoif/chainmantle)

/datum/supply_pack/rogue/armor_steel/chaingloves_steel
	name = "锁链护手"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/gloves/roguetown/chain)

/datum/supply_pack/rogue/armor_steel/plategloves
	name = "板甲护手"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/gloves/roguetown/plate)

/datum/supply_pack/rogue/armor_steel/chausses_brigandine
	name = "板条腿铠"
	cost = 60 //1 Steel, 2 Leather
	contains = list(/obj/item/clothing/under/roguetown/splintlegs)

/datum/supply_pack/rogue/armor_steel/chainleg_steel
	name = "钢制锁甲腿铠"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/under/roguetown/chainlegs)

/datum/supply_pack/rogue/armor_steel/chainhose_steel
	name = "钢制锁甲长袜裤"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/under/roguetown/chainlegs/hose)

/datum/supply_pack/rogue/armor_steel/platelegs
	name = "钢制板甲腿铠"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/under/roguetown/platelegs)
	
/datum/supply_pack/rogue/armor_steel/chainkilt
	name = "钢制锁甲裙铠"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/under/roguetown/chainlegs/kilt)

/datum/supply_pack/rogue/armor_steel/rearbraces
	name = "板条护臂"
	cost = 55 // 1 Steel, 1 Leather
	contains = list(/obj/item/clothing/wrists/roguetown/splintarms)

/datum/supply_pack/rogue/armor_steel/jackchains
	name = "护臂链条"
	cost = 50 // 1 steel
	contains = list(/obj/item/clothing/wrists/roguetown/bracers/jackchain)

/datum/supply_pack/rogue/armor_steel/bracers_plate
	name = "臂甲"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/wrists/roguetown/bracers)

/datum/supply_pack/rogue/armor_steel/bracers_chain
	name = "锁链袖套"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/wrists/roguetown/bracers/chain)

/datum/supply_pack/rogue/armor_steel/helmet_nasal
	name = "头盔，简易头盔"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet)

/datum/supply_pack/rogue/armor_steel/helmet_skullcap
	name = "头盔，钢制骷髅帽"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/skullcap/steel)

/datum/supply_pack/rogue/armor_steel/helmet_winged
	name = "头盔，翼饰帽"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/winged)

/datum/supply_pack/rogue/armor_steel/helmet_kettle
	name = "头盔，锅盔"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/kettle)

/datum/supply_pack/rogue/armor_steel/helmet_sallet
	name = "头盔，萨雷特盔"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/sallet)

/datum/supply_pack/rogue/armor_steel/helmet_sallet_visor
	name = "头盔，带面罩萨勒盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/sallet/visored)

/datum/supply_pack/rogue/armor_steel/helmet_bucket
	name = "头盔，桶盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/bucket)

/datum/supply_pack/rogue/armor_steel/helmet_barbute
	name = "巴尔布特盔"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/barbute)

/datum/supply_pack/rogue/armor_steel/helmet_barbute_visor
	name = "面甲巴尔布特盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/barbute/visor)

/datum/supply_pack/rogue/armor_steel/helmet_barbute_great
	name = "重型巴尔布特盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/barbute/great)

/datum/supply_pack/rogue/armor_steel/helmet_pigface
	name = "头盔，猪面盆盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/bascinet/pigface)

/datum/supply_pack/rogue/armor_steel/helmet_hounskull
	name = "头盔，犬首盆盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull)

/datum/supply_pack/rogue/armor_steel/helmet_volfplate
	name = "头盔，沃尔夫面甲头盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/volfplate)

/datum/supply_pack/rogue/armor_steel/helmet_bascinet
	name = "头盔，盆盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/bascinet)

/datum/supply_pack/rogue/armor_steel/helmet_etruscan_bascinet
	name = "头盔，伊特鲁斯卡盆盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/bascinet/etruscan)

/datum/supply_pack/rogue/armor_steel/helmet_knight
	name = "头盔，骑士头盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/knight)

/datum/supply_pack/rogue/armor_steel/helmet_armet
	name = "头盔，阿米特盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/knight/armet)

/datum/supply_pack/rogue/armor_steel/helmet_knight_armetgreatplume
	name = "巨羽饰闭盔"
	cost = 95
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/knight/greatplume)

/datum/supply_pack/rogue/armor_steel/helmet_savoyard
	name = "头盔，钢萨伏依盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/guard)

/datum/supply_pack/rogue/armor_steel/helmet_barred
	name = "头盔，栅栏头盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/sheriff)

/datum/supply_pack/rogue/armor_steel/helmet_beak
	name = "头盔，鸟喙头盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/beakhelm)

/datum/supply_pack/rogue/armor_steel/elvenbarbute
	name = "精灵巴尔布特盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/elvenbarbute)

/datum/supply_pack/rogue/armor_steel/elvenbarbutewinged
	name = "翼饰精灵巴尔布特盔"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged)

/datum/supply_pack/rogue/armor_steel/helmet_aventailbascinet
	name = "护颈帘盆盔"
	cost = 90 
	contains = list(/obj/item/clothing/head/roguetown/helmet/bascinet/aventail)

/datum/supply_pack/rogue/armor_steel/helmet_heavyaventailbascinet
	name = "护颈帘犬面盔"
	cost = 140
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/aventail)

/datum/supply_pack/rogue/armor_steel/helmet_frogmouth
	name = "蛙嘴盔"
	cost = 140
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/frogmouth)

/datum/supply_pack/rogue/armor_steel/helmet_frogmouth
	name = "巨羽饰蛙嘴盔"
	cost = 145//you will pay extra for drip
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/frogmouth/greatplume)

/datum/supply_pack/rogue/armor_steel/bevor
	name = "护颚"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/neck/roguetown/bevor)

/datum/supply_pack/rogue/armor_steel/gorget_steel
	name = "钢护喉"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/neck/roguetown/gorget/steel)

/datum/supply_pack/rogue/armor_steel/aventail_steel
	name = "锁甲护颈帘"
	cost = 90 // 2 Steel
	contains = list(/obj/item/clothing/neck/roguetown/gorget/aventail)

/datum/supply_pack/rogue/armor_steel/boots_steel
	name = "板甲靴"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/shoes/roguetown/boots/armor)

/datum/supply_pack/rogue/armor_steel/mailleboots_steel
	name = "链甲靴"
	cost = 50
	contains = list(/obj/item/clothing/shoes/roguetown/boots/maille)

/datum/supply_pack/rogue/armor_steel/mask_steel
	name = "钢面具"
	cost = 50 // 1 Steel
	contains = list(/obj/item/clothing/mask/rogue/facemask/steel)

/datum/supply_pack/rogue/armor_steel/steel/belt
	name = "腰带"
	cost = 50 // 1 Steel
	contains = list(/obj/item/storage/belt/rogue/leather/steel)

/datum/supply_pack/rogue/armor_steel/steel/belt
	name = "挂甲片腰带"
	cost = 50 // 1 Steel
	contains = list(/obj/item/storage/belt/rogue/leather/steel/tasset)
