//LIGHT ARMOR//
/obj/item/clothing/suit/roguetown/armor/chainmail
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT
	name = "锁子短甲"
	desc = "钢制锁子甲衫。箭矢和小匕首会直接穿过它的缝隙。"
	body_parts_covered = COVERAGE_ALL_BUT_HANDLEGS
	icon_state = "haubergeon"
	armor = ARMOR_MAILLE
	max_integrity = ARMOR_INT_CHEST_MEDIUM_STEEL
	blocksound = CHAINHIT
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	hit_sound = list('sound/items/hit_chainobj.ogg')
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/steel
	armor_class = ARMOR_CLASS_LIGHT //Experimental change; leave unlisted for now? Offers a weight-class advantage over the otherwise-superior hauberk. We'll see how it goes.
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/suit/roguetown/armor/chainmail/ComponentInitialize()
	. = ..()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/suit/roguetown/armor/chainmail/iron
	icon_state = "ihaubergeon"
	name = "铁制锁子短甲"
	desc = "由沉重铁环制成的锁甲背心。总比没有强。"
	max_integrity = ARMOR_INT_CHEST_MEDIUM_IRON
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/suit/roguetown/armor/chainmail/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/item_equipped_movement_rustle)

/obj/item/clothing/suit/roguetown/armor/chainmail/bronze
	icon_state = "bhaubergeon"
	name = "青铜锁子短甲"
	desc = "由数百个相互咬合的青铜环制成的锁甲衫。灵活防护的价值—— \
	 尤其在板甲问世之前的数个世纪里——使任何形式的锁子甲 \
	都成为相当昂贵的商品； 其价值甚至等同于自身重量的黄金。"
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_CHEST_MEDIUM_BRONZE
	smeltresult = /obj/item/ingot/bronze

/obj/item/clothing/suit/roguetown/armor/chainmail/ancient
	name = "远古锁子短甲"
	desc = "抛光的吉尔青铜环与丝绸交织成短式锁甲衣。百万人的死亡成就了齐佐的升格；若还需再有百万人赴死才能完成她的伟业，那便如此。"
	icon_state = "ancientchain"
	smeltresult = /obj/item/ingot/aaslag
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/suit/roguetown/armor/chainmail/ancient/decrepit
	name = "破败锁子短甲"
	desc = "磨损的青铜环与腐烂皮革交织成短式锁甲衣。环链间有一道裂口，皮革沾着黑色污渍，那是数个世纪前致命创伤留下的痕迹。"
	max_integrity = ARMOR_INT_CHEST_MEDIUM_DECREPIT
	color = "#bb9696"
	anvilrepair = null

//MEDIUM ARMOR//

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT
	name = "锁子甲"
	desc = "更长的钢制锁子甲，连腿部也能保护，不过依然挡不住箭矢。"
	body_parts_covered = COVERAGE_ALL_BUT_HANDFEET
	icon_state = "hauberk"
	item_state = "hauberk"
	armor = ARMOR_MAILLE
	smeltresult = /obj/item/ingot/steel
	armor_class = ARMOR_CLASS_MEDIUM
	smelt_bar_num = 2

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/iron
	name = "铁制锁子甲"
	desc = "更长的铁制锁子甲，连腿部也能保护，不过依然挡不住箭矢。"
	icon_state = "ihauberk"
	item_state = "ihauberk"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_CHEST_MEDIUM_IRON

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/bronze
	name = "青铜锁子甲"
	desc = "一件青铜锁甲衣，袖部覆盖双臂与双腿。在古时，这样的护身甲胄在各方面都被视 \
	为无可匹敌； 它轻得足以让训练有素的战士行动自如，却仍能挡下箭矢与刀剑。"
	icon_state = "bhauberk"
	item_state = "bhauberk"
	armor = ARMOR_BRONZE
	smeltresult = /obj/item/ingot/bronze
	max_integrity = ARMOR_INT_CHEST_MEDIUM_BRONZE

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/zizo
	name = "阿凡泰因锁甲袍"
	desc = "<font color='A50021'>而在基座之上，浮现出这样几行字：<i>「吾名齐佐，万后之后：」</i></font>"
	icon_state = "zizohauberk"
	item_state = "zizohauberk"
	armor = ARMOR_PLATE_BSTEEL
	armor_class = ARMOR_CLASS_MEDIUM
	max_integrity = ARMOR_INT_CHEST_MEDIUM_STEEL + 50
	chunkcolor = "#363030"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/zizo/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_CABAL, "护甲")

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/matthios
	name = "鎏金长链甲"
	desc = "闪闪发光的尽是黄金，唯有耀眼的星辰能打破旧模……"
	icon_state = "matthioshauberk"
	item_state = "matthioshauberk"
	armor = ARMOR_PLATE_BSTEEL
	armor_class = ARMOR_CLASS_MEDIUM
	max_integrity = ARMOR_INT_CHEST_MEDIUM_STEEL + 50
	chunkcolor = "#fff385"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/matthios/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_COMMIE, "护甲")
/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/graggar
	name = "凶暴长锁子甲"
	desc = "在凶星的怒火面前，殉道者的祝福不值一提。"
	icon_state = "graggarhauberk"
	item_state = "graggarhauberk"
	armor = ARMOR_PLATE_BSTEEL
	armor_class = ARMOR_CLASS_MEDIUM
	max_integrity = ARMOR_INT_CHEST_MEDIUM_STEEL + 50

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/graggar/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "护甲")

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/ancient
	name = "远古锁子甲"
	desc = "抛光的吉尔青铜环与丝绸交织成带袖锁甲衣。让无生者自腐朽中归来，将他们抬升至昔日不可企及的高度；那便是齐佐显现于世的意志。"
	icon_state = "ancienthauberk"
	smeltresult = /obj/item/ingot/aaslag
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/ancient/decrepit
	name = "破败锁子甲"
	desc = "磨损的青铜环与腐烂皮革交织成带袖锁甲衣。曾经是圣骑士的武装法衣，如今却成了齐佐不死军团枯槁的披幕。"
	max_integrity = ARMOR_INT_CHEST_MEDIUM_DECREPIT
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/ornate
	slot_flags = ITEM_SLOT_ARMOR
	armor_class = ARMOR_CLASS_HEAVY
	armor = ARMOR_PLATE
	name = "普赛顿锁子甲"
	desc = "精美的钢制胸甲，以受祝银饰出沟槽纹，穿在厚重锁子甲之上。虽然它面对箭矢与弩矢时略显无力，但这些层层相扣的防护极擅抵御非人利爪与战斧的打击。 </br>'..邪恶的知识，以及将普赛多尼亚的希望扛在肩上的重负..' </br>... </br>若再添一些受祝银并请铁匠协助，我就能把这件锁子甲改造成一套全身板甲。"
	icon_state = "ornatehauberk"
	item_state = "ornatehauberk"
	max_integrity = ARMOR_INT_CHEST_PLATE_PSYDON
	smeltresult = /obj/item/ingot/silverblessed
	is_silver = TRUE

/obj/item/clothing/suit/roguetown/armor/chainmail/bikini
	name = "锁子甲胸衣"	// corslet, from the old French 'cors' or bodice, with the diminutive 'let', used to describe lightweight military armor since 1500. Chosen here to replace 'bikini', an extreme anachronism.
	desc = "献给胆大者，以轻盈之姿换取锁甲的防护。"
	icon_state = "chainkini"
	item_state = "chainkini"
	allowed_sex = list(MALE, FEMALE)
	allowed_race = CLOTHED_RACES_TYPES
	body_parts_covered = COVERAGE_TORSO
	armor_class = ARMOR_CLASS_LIGHT //placed in the medium category to keep it with its parent obj

/obj/item/clothing/suit/roguetown/armor/chainmail/bikini/bronze
	name = "青铜锁子甲胸衣"
	desc = "一件由青铜环编成的锁子甲胸衣。"
	icon_state = "bchainkini"
	item_state = "bchainkini"
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_CHEST_MEDIUM_BRONZE
	smeltresult = /obj/item/ingot/bronze


/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy
	name = "板锁复合甲"
	desc = "钢制锁甲衬衣舒适地穿在配套胸甲之下。最好再搭配一件软垫武装衣，\
	以及一杯直接取自公爵私藏的美酒。"
	slot_flags = ITEM_SLOT_ARMOR
	icon_state = "cuirasshauberk"
	item_state = "cuirasshauberk"
	armor_class = ARMOR_CLASS_HEAVY // Prevents slot-stoackage by those who aren't already specialzed in wearing plate armor.
	max_integrity = ARMOR_INT_CHEST_PLATE_STEELLIGHT // To note, this is about 450 INT, or +150 over regular hauberk and -50 under regular plate.

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/iron/heavy
	name = "铁制板锁复合甲"
	desc = "铁制锁甲衬衣贴身穿在配套的胸甲下。最好再配一件绗缝护甲衣和一大杯冰镇麦酒。\
	当然，也可以像大多数征召兵和冒险者那样，凑合穿上昨晚那身破衣裳。"
	slot_flags = ITEM_SLOT_ARMOR
	icon_state = "icuirasshauberk"
	item_state = "icuirasshauberk"
	armor_class = ARMOR_CLASS_HEAVY
	max_integrity = ARMOR_INT_CHEST_PLATE_IRONLIGHT // Roughly 325 INT. +150 over regular hauberk, and -50 under regular plate.

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy/ancient/decrepit
	name = "破败板锁复合甲"
	desc = "磨损的青铜环与腐烂皮革编成带袖锁甲衬衣，别扭地\
	塞在配套胸甲之下。这便是那些胆敢进军对抗不死军团的人留下的最后遗物，无论那场远征\
	发生于数年前还是数百年前。"
	icon_state = "ancientcuirasshauberk"
	item_state = "ancientcuirasshauberk"
	max_integrity = ARMOR_INT_CHEST_PLATE_DECREPITLIGHT // 200 INT.

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy/ancient
	name = "远古板锁复合甲"
	desc = "抛光的吉尔青铜环与丝绸编成带袖锁甲衬衣，别扭地塞在\
	配套胸甲之下。它散发着腐朽与亡灵之间罕见的陌生气息——优雅。在未来的世界里，\
	祂的死亡骑士是否也会披上这样的甲胄？"
	icon_state = "ancientcuirasshauberk"
	item_state = "ancientcuirasshauberk"
	max_integrity = ARMOR_INT_CHEST_PLATE_STEELLIGHT

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/fluted
	slot_flags = ITEM_SLOT_ARMOR
	armor_class = ARMOR_CLASS_HEAVY
	armor = ARMOR_PLATE
	name = "棱纹板锁复合甲"
	desc = "一件饰有棱纹的精美钢制胸甲，穿在厚实锁子甲之上。虽然抵挡\
	箭矢和弩矢时略显不足，层层相扣的甲胄却能极好地抵御刀剑与斧头的劈击。"
	icon_state = "ornatehauberk"
	item_state = "ornatehauberk"
	max_integrity = ARMOR_INT_CHEST_PLATE_STEELLIGHT

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy/decorated
	name = "华饰板锁复合甲"
	desc = "钢制锁甲衬衣舒适地穿在华饰胸甲之下。最好再搭配一件金饰礼服衬衫，\
	以及一大杯在征服领地的岩石上冰镇的瓦尔莫拉蓝。"
	slot_flags = ITEM_SLOT_ARMOR
	icon_state = "gildedhauberk"
	item_state = "gildedhauberk"
	armor_class = ARMOR_CLASS_HEAVY
	max_integrity = ARMOR_INT_CHEST_PLATE_STEELLIGHT
	smeltresult = /obj/item/ingot/gold

///////// CRAFTING DATUMS FOR MAILLED CUIRASS /////////

/datum/crafting_recipe/roguetown/blacksmith/mailledhauberk
	name = "板锁复合甲（叠加钢制胸甲）"
	result = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy)
	reqs = list(/obj/item/clothing/suit/roguetown/armor/plate/half = 1,
				/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk = 1)
	craftdiff = 0 //Straight-forward. Note that this is a copy of Draganfrukt's helmet-and-hat combination system, which also has the slight caveat..
	req_table = TRUE //..of resetting the durability of both items, when crafted and uncrafted. This check helps to reduce a lot of potential cheese, but should be tweaked later.

/datum/crafting_recipe/roguetown/survival/ironmailledhauberk
	name = "铁制板锁复合甲（叠加铁胸甲）"
	result = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/iron/heavy)
	reqs = list(/obj/item/clothing/suit/roguetown/armor/plate/half/iron = 1,
				/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/iron = 1)
	craftdiff = 0
	req_table = TRUE

/datum/crafting_recipe/roguetown/survival/ancientmailledhauberk
	name = "远古板锁复合甲（叠加远古胸甲）"
	result = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy/ancient)
	reqs = list(/obj/item/clothing/suit/roguetown/armor/plate/half/ancient = 1,
				/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/ancient = 1)
	craftdiff = 0 //Note that its Decrepit-tier variant is intended to largely be used by mobs and not players; hence, the lack of a crafting recipe.
	req_table = TRUE //If someone wants to add that in post, hwoever, I don't mind. You can easily do so by copy-pasting the format, here.

/datum/crafting_recipe/roguetown/survival/flutedmailledhauberk
	name = "棱纹板锁复合甲（叠加棱纹胸甲）"
	result = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/fluted)
	reqs = list(/obj/item/clothing/suit/roguetown/armor/plate/half/fluted = 1,
				/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk = 1)
	craftdiff = 0 //Note that its Decrepit-tier variant is intended to largely be used by mobs and not players; hence, the lack of a crafting recipe.
	req_table = TRUE //If someone wants to add that in post, hwoever, I don't mind. You can easily do so by copy-pasting the format, here.

/datum/crafting_recipe/roguetown/survival/ornatemailledhauberk
	name = "普赛顿锁子甲（叠加普赛顿胸甲）"
	result = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/ornate)
	reqs = list(/obj/item/clothing/suit/roguetown/armor/plate/half/fluted/ornate = 1,
				/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk = 1)
	craftdiff = 0 //Note that its Decrepit-tier variant is intended to largely be used by mobs and not players; hence, the lack of a crafting recipe.
	req_table = TRUE //If someone wants to add that in post, hwoever, I don't mind. You can easily do so by copy-pasting the format, here.

/datum/crafting_recipe/roguetown/survival/decoratedmailledhauberk
	name = "华饰板锁复合甲（叠加华饰胸甲）"
	result = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/heavy/decorated)
	reqs = list(/obj/item/clothing/suit/roguetown/armor/plate/half/fluted/decorated = 1,
				/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk = 1)
	craftdiff = 0 //Note that its Decrepit-tier variant is intended to largely be used by mobs and not players; hence, the lack of a crafting recipe.
	req_table = TRUE //If someone wants to add that in post, hwoever, I don't mind. You can easily do so by copy-pasting the format, here.

///////// MAILLED GRENZEL CLOTHES /////////

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/grenzelhoft
	name = "格伦泽尔霍夫特长摆衬衣（叠穿锁子甲）"
	desc = "花饰鲜艳的格伦泽尔霍夫特绗缝长摆衬衣外罩着一领钢制锁子甲，既醒目又能护身。"
	icon_state = "grenzelhauberk"
	item_state = "grenzelhauberk"
	icon = 'icons/roguetown/clothing/armor.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/armor.dmi'
	sleeved = 'icons/roguetown/clothing/onmob/helpers/sleeves_armor.dmi'
	r_sleeve_status = SLEEVE_NORMAL
	l_sleeve_status = SLEEVE_NORMAL
	detail_tag = "_detail"
	altdetail_tag = "_detailalt"
	detail_color = "#1d1d22"
	altdetail_color = "#FFFFFF"
	max_integrity = ARMOR_INT_CHEST_MEDIUM_STEEL + 10

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/grenzelhoft/update_icon_state()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon(icon, "[icon_state][detail_tag]"))
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

	if(get_altdetail_tag())
		var/mutable_appearance/pic2 = mutable_appearance(icon(icon, "[icon_state][altdetail_tag]"))
		pic2.appearance_flags = RESET_COLOR
		if(get_altdetail_color())
			pic2.color = get_altdetail_color()
		add_overlay(pic2)
