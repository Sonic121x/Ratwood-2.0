// 每次返回独立的槽位表，调用方可继续添加手持装备，再统一将类型路径转成配置文本。
/proc/z121_dummy_armor_loadout(route, tier)
	if(!(route in list("light", "medium", "heavy")) || !(tier in list("novice", "skilled", "elite", "legendary")))
		return list()
	var/list/gear = list()
	if(tier == "novice")
		gear["[SLOT_WEAR_MASK]"] = /obj/item/clothing/mask/rogue/facemask/padded
		gear["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/coif
		if(route == "light")
			gear["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/armor/leather/vest
		else
			gear["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/shirt/undershirt/vagrant
			gear["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/leather
		gear["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/trou/leather
		gear["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/leather
		return gear

	// 轻甲流派的击剑手敏捷排斥锁链护头巾和板甲护喉。沿用独立颈槽，不替换头盔。
	var/legendary = tier == "legendary"
	switch(route)
		if("light")
			gear["[SLOT_WEAR_MASK]"] = /obj/item/clothing/mask/rogue/facemask/leather
			gear["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/leather
		if("medium")
			gear["[SLOT_WEAR_MASK]"] = legendary ? /obj/item/clothing/mask/rogue/facemask/steel/maille : /obj/item/clothing/mask/rogue/facemask/maille
			gear["[SLOT_NECK]"] = legendary ? /obj/item/clothing/neck/roguetown/chaincoif : /obj/item/clothing/neck/roguetown/chaincoif/iron
		if("heavy")
			gear["[SLOT_WEAR_MASK]"] = legendary ? /obj/item/clothing/mask/rogue/facemask/steel : /obj/item/clothing/mask/rogue/facemask
			if(tier == "skilled")
				gear["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/chaincoif/iron
			else
				gear["[SLOT_NECK]"] = legendary ? /obj/item/clothing/neck/roguetown/gorget/steel : /obj/item/clothing/neck/roguetown/chaincoif

	if(tier == "skilled")
		gear["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/armor/gambeson/light
		gear["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/trou/leather
		gear["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
		gear["[SLOT_GLOVES]"] = /obj/item/clothing/gloves/roguetown/leather
		gear["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers/leather
		if(route == "light")
			gear["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/leather
			gear["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/leather
		else
			gear["[SLOT_ARMOR]"] = route == "medium" ? /obj/item/clothing/suit/roguetown/armor/chainmail : /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk
			gear["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/skullcap
		return gear

	switch(route)
		if("light")
			// 铆钉皮甲会触发击剑手敏捷的排斥过滤，硬化皮甲可正常穿戴。
			gear["[SLOT_SHIRT]"] = legendary ? /obj/item/clothing/suit/roguetown/armor/gambeson : /obj/item/clothing/suit/roguetown/armor/gambeson/light
			gear["[SLOT_ARMOR]"] = legendary ? /obj/item/clothing/suit/roguetown/armor/leather/heavy : /obj/item/clothing/suit/roguetown/armor/leather/hide
			gear["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/heavy_leather_pants
			gear["[SLOT_HEAD]"] = legendary ? /obj/item/clothing/head/roguetown/helmet/leather/advanced : /obj/item/clothing/head/roguetown/helmet/leather
			gear["[SLOT_GLOVES]"] = /obj/item/clothing/gloves/roguetown/leather
			gear["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
			gear["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
		if("medium")
			gear["[SLOT_SHIRT]"] = legendary ? /obj/item/clothing/suit/roguetown/armor/gambeson : /obj/item/clothing/suit/roguetown/armor/gambeson/light
			gear["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk
			gear["[SLOT_PANTS]"] = legendary ? /obj/item/clothing/under/roguetown/chainlegs : /obj/item/clothing/under/roguetown/chainlegs/iron
			gear["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/skullcap
			gear["[SLOT_GLOVES]"] = legendary ? /obj/item/clothing/gloves/roguetown/chain : /obj/item/clothing/gloves/roguetown/leather
			gear["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers/chain
			gear["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
		if("heavy")
			gear["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk
			gear["[SLOT_ARMOR]"] = legendary ? /obj/item/clothing/suit/roguetown/armor/plate/full/fluted : /obj/item/clothing/suit/roguetown/armor/plate
			gear["[SLOT_PANTS]"] = legendary ? /obj/item/clothing/under/roguetown/platelegs : /obj/item/clothing/under/roguetown/chainlegs
			gear["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/heavy/sheriff
			gear["[SLOT_GLOVES]"] = legendary ? /obj/item/clothing/gloves/roguetown/plate : /obj/item/clothing/gloves/roguetown/chain
			gear["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers
			gear["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/armor
	return gear
