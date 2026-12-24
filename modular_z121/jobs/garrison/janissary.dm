/obj/item/rogueweapon/scabbard/sheath/guard_dagger/kukri
	blade_type = /obj/item/rogueweapon/huntingknife/idagger/steel/kukri

/datum/outfit/job/roguetown/manorguard/specialist/proc/equip_desert_uniform(trained)
	cloak = /obj/item/clothing/cloak/citywatch/janissary
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/zyb
	shoes = /obj/item/clothing/shoes/roguetown/shalal/reinforced
	if(!armor) // Magus
		head = /obj/item/clothing/head/roguetown/roguehood/shalal/hijab/zyb
		neck = /obj/item/clothing/neck/roguetown/chaincoif/full
		pants = /obj/item/clothing/under/roguetown/trou/leather/pontifex/zyb
		return

	head = /obj/item/clothing/head/roguetown/helmet/janissaryhelm
	neck = /obj/item/clothing/neck/roguetown/chaincoif/chainmantle
	if(trained)
		armor = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/janissary
		pants = /obj/item/clothing/under/roguetown/chainlegs/kilt
	else
		armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/zyb
		pants = /obj/item/clothing/under/roguetown/chainlegs/skirt

/datum/advclass/janissary/vanguard_elite
	parent_type = /datum/advclass/manorguard/vanguard_elite
	name = "耶尼切里破阵卫"
	tutorial = "军旗向前，你便得第一个踏进缺口。你武艺精湛，却是个拙师。从双手剑、钢制长柄斧、长柄战斧和巨型钉头锤中选一门练至大师，或立下戒武誓约，以大师级摔跤和徒手应敌。"
	category_tags = list(CTAG_JANISSARY)
	outfit = /datum/outfit/job/roguetown/janissary/vanguard_elite

/datum/outfit/job/roguetown/janissary/vanguard_elite
	parent_type = /datum/outfit/job/roguetown/manorguard/specialist/vanguard_elite
	desert_uniform = TRUE

/datum/advclass/janissary/field_priest
	parent_type = /datum/advclass/manorguard/field_priest
	name = "耶尼切里随军司祭"
	tutorial = "圣战士持盾护卫伤员，通一阶神术。僧侣身披巨颚兽鳞甲大衣，精于医术、仪式与二阶神术。"
	category_tags = list(CTAG_JANISSARY)
	outfit = /datum/outfit/job/roguetown/janissary/field_priest

/datum/outfit/job/roguetown/janissary/field_priest
	parent_type = /datum/outfit/job/roguetown/manorguard/specialist/field_priest
	desert_uniform = TRUE
	shield_type = /obj/item/rogueweapon/shield/iron/zybantine

/datum/advclass/janissary/warmage
	parent_type = /datum/advclass/manorguard/warmage
	name = "耶尼切里军阵术士"
	category_tags = list(CTAG_JANISSARY)
	outfit = /datum/outfit/job/roguetown/janissary/warmage
	age_mod = null // 耶尼切里职业年龄限制不含老年，避免展示/挂载无法触发的年龄加成。

/datum/outfit/job/roguetown/janissary/warmage
	parent_type = /datum/outfit/job/roguetown/manorguard/specialist/warmage
	desert_uniform = TRUE

/datum/advclass/janissary/sapper
	parent_type = /datum/advclass/manorguard/sapper
	name = "耶尼切里营造兵"
	category_tags = list(CTAG_JANISSARY)
	outfit = /datum/outfit/job/roguetown/janissary/sapper

/datum/outfit/job/roguetown/janissary/sapper
	parent_type = /datum/outfit/job/roguetown/manorguard/specialist/sapper
	desert_uniform = TRUE
