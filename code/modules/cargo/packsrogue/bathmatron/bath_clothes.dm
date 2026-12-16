// If clothing appears on a bathmaiden. Then it should be sold here. 
/datum/supply_pack/rogue/bath_clothes
	group = "异域服饰" // English: Exotic Apparel
	crate_name = "浴场主的货箱"
	crate_type = /obj/structure/closet/crate/chest/merchant

/datum/supply_pack/rogue/bath_clothes/exoticsilkbra
	name = "异域丝绸胸衣"
	cost = 30
	contains = list(/obj/item/clothing/suit/roguetown/shirt/exoticsilkbra)

/datum/supply_pack/rogue/bath_clothes/anklets
	name = "金质踝饰"
	cost = 30
	contains = list(/obj/item/clothing/shoes/roguetown/anklets)

/datum/supply_pack/rogue/bath_clothes/exoticsilkbelt
	name = "异域丝绸腰带"
	cost = 30
	contains = list(/obj/item/storage/belt/rogue/leather/exoticsilkbelt)

/datum/supply_pack/rogue/bath_clothes/exoticsilkmask
	name = "异域丝绸面纱"
	cost = 30
	contains = list(/obj/item/clothing/mask/rogue/exoticsilkmask)

/datum/supply_pack/rogue/bath_clothes/silkstockings
	name = "丝绸长袜"
	cost = 20
	contains = list(/obj/item/legwears/silk/white)

/datum/supply_pack/rogue/bath_clothes/kneestockings
	name = "及膝长袜"
	cost = 15
	contains = list(/obj/item/legwears/knee_high/white)

/datum/supply_pack/rogue/bath_clothes/thighstockings
	name = "过膝长袜"
	cost = 15
	contains = list(/obj/item/legwears/thigh_high/white)

/datum/supply_pack/rogue/bath_clothes/fishnetstockings
	name = "网袜"
	cost = 10
	contains = list(/obj/item/legwears/fishnet/white)

/datum/supply_pack/rogue/bath_clothes/stockings_normal
	name = "内穿长袜"
	cost = 10
	contains = list(/obj/item/legwears/white)

/datum/supply_pack/rogue/bath_clothes/briefs
	name = "短裤"
	cost = 10
	contains = list(/obj/item/undies)

/datum/supply_pack/rogue/bath_clothes/bikini
	name = "比基尼"
	cost = 10
	contains = list(/obj/item/undies/bikini)

/datum/supply_pack/rogue/bath_clothes/panties
	name = "内裤"
	cost = 10
	contains = list(/obj/item/undies/panties)

/datum/supply_pack/rogue/bath_clothes/leotard
	name = "紧身衣"
	cost = 10
	contains = list(/obj/item/undies/leotard)

/datum/supply_pack/rogue/bath_clothes/athletic_leotard
	name = "运动紧身衣"
	cost = 10
	contains = list(/obj/item/undies/athletic_leotard)

/datum/supply_pack/rogue/bath_clothes/braies
	name = "亚麻衬裤"
	cost = 10
	contains = list(/obj/item/undies/braies)

/datum/supply_pack/rogue/bath_clothes/collar
	name = "皮革颈圈"
	cost = 10
	contains = list(/obj/item/clothing/neck/roguetown/collar/leather)

/datum/supply_pack/rogue/bath_clothes/catbell_collar
	name = "猫铃颈圈"
	cost = 15
	contains = list(/obj/item/clothing/neck/roguetown/collar/catbell)

/datum/supply_pack/rogue/bath_clothes/cowbell_collar
	name = "牛铃颈圈"
	cost = 15
	contains = list(/obj/item/clothing/neck/roguetown/collar/cowbell)

/datum/supply_pack/rogue/bath_clothes/spikedcollar
	name = "弗雷卡勒"
	cost = 40
	contains = list(/obj/item/clothing/neck/roguetown/gorget/forlorncollar)

/datum/supply_pack/rogue/bath_clothes/loincloth
	name = "兜裆布"
	cost = 10
	contains = list(/obj/item/clothing/under/roguetown/loincloth)

/datum/supply_pack/rogue/bath_clothes/corset
	name = "束身衣"
	cost = 15
	contains = list(/obj/item/clothing/suit/roguetown/armor/corset)

/datum/supply_pack/rogue/bath_clothes/silkydress
	name = "柔缎长裙"
	cost = 25
	contains = list(/obj/item/clothing/suit/roguetown/shirt/dress/silkydress)

// Just a recolored cloth belt lol
/datum/supply_pack/rogue/bath_clothes/belt
	name = "女士布腰带"
	cost = 10
	contains = list(/obj/item/storage/belt/rogue/leather/cloth/lady)

/datum/supply_pack/rogue/bath_clothes/corslet
	name = "皮胸衣"
	cost = 25
	contains = list(/obj/item/clothing/suit/roguetown/armor/leather/bikini)

/datum/supply_pack/rogue/bath_clothes/corslet/studded
	name = "铆钉皮胸衣"
	cost = 35
	contains = list(/obj/item/clothing/suit/roguetown/armor/leather/studded/bikini)

/datum/supply_pack/rogue/bath_clothes/corslet/hide
	name = "兽皮胸衣"
	cost = 25
	contains = list(/obj/item/clothing/suit/roguetown/armor/leather/hide/bikini)

/datum/supply_pack/rogue/bath_clothes/corslet/chain
	name = "锁子甲胸衣"
	cost = 40
	contains = list(/obj/item/clothing/suit/roguetown/armor/chainmail/bikini)

/datum/supply_pack/rogue/bath_clothes/corslet/platehalf
	name = "半身板甲胸衣"
	cost = 60
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/bikini)

/datum/supply_pack/rogue/bath_clothes/corslet/plate
	name = "全板甲胸衣"
	cost = 80
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/full/bikini)

/datum/supply_pack/rogue/bath_clothes/horsey
	name = "嚼具、遮眼具与马铠（全套）"
	cost = 80
	contains = list(/obj/effect/spawner/structure/horsey_set)

/obj/effect/spawner/structure/horsey_set
	name = "马术套组生成器"
	spawn_list = list(
		/obj/item/clothing/gloves/roguetown/leather/horsey,
		/obj/item/clothing/head/roguetown/horsey,
		/obj/item/clothing/shoes/roguetown/boots/horsey,
		/obj/item/clothing/mask/rogue/horsey,
		/obj/item/clothing/suit/roguetown/armor/leather/studded/bikini/horsey
	)
