/obj/item/clothing/under/roguetown/chainlegs
	name = "钢制锁甲腿铠"
	desc = "由环环相扣的钢环编成的一条锁甲裤。"
	gender = PLURAL
	icon_state = "chain_legs"
	item_state = "chain_legs"
	sleeved = 'icons/roguetown/clothing/onmob/helpers/sleeves_pants.dmi'
	sewrepair = FALSE
	armor = ARMOR_MAILLE
	blocksound = CHAINHIT
	max_integrity = ARMOR_INT_LEG_STEEL_CHAIN
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/steel
	r_sleeve_status = SLEEVE_NOMOD
	l_sleeve_status = SLEEVE_NOMOD
	resistance_flags = FIRE_PROOF
	armor_class = ARMOR_CLASS_MEDIUM
	dropshrink = null

/obj/item/clothing/under/roguetown/chainlegs/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/item_equipped_movement_rustle)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)

/obj/item/clothing/under/roguetown/splintlegs
	name = "板条腿铠"
	desc = "由拼甲与板条甲构成的腿铠，在保护双腿的同时几乎不影响自由活动。"
	icon_state = "splintlegs"
	item_state = "splintlegs"
	max_integrity = ARMOR_INT_LEG_BRIGANDINE
	armor = ARMOR_BRIGANDINE
	blocksound = SOFTHIT
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/iron
	r_sleeve_status = SLEEVE_NOMOD
	l_sleeve_status = SLEEVE_NOMOD
	armor_class = ARMOR_CLASS_LIGHT//Steel version of splint leggings
	w_class = WEIGHT_CLASS_NORMAL
	resistance_flags = FIRE_PROOF
	sewrepair = FALSE
	smeltresult = /obj/item/ingot/steel
	dropshrink = 0.9

/obj/item/clothing/under/roguetown/splintlegs/kneelpad
	name = "钢制护膝"
	desc = "一副小巧的板甲护膝，兼顾防护与活动自如。"
	icon_state = "platekneelpad"
	item_state = "platekneelpad"
	body_parts_covered = LEGS

/obj/item/clothing/under/roguetown/splintlegs/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/item_equipped_movement_rustle, SFX_PLATE_STEP)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)

/obj/item/clothing/under/roguetown/splintlegs/iron
	name = "拼铁护腿"
	desc = "一条背衬铁条的皮裤，在保持轻便的同时提供更强防护。"
	icon_state = "ironsplintlegs"
	item_state = "ironsplintlegs"
	max_integrity = ARMOR_INT_LEG_IRON_CHAIN
	armor = ARMOR_LEATHER
	blocksound = SOFTHIT
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/iron
	r_sleeve_status = SLEEVE_NOMOD
	l_sleeve_status = SLEEVE_NOMOD
	armor_class = ARMOR_CLASS_LIGHT//splint leggings
	w_class = WEIGHT_CLASS_NORMAL
	resistance_flags = FIRE_PROOF
	sewrepair = FALSE
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/under/roguetown/chainlegs/iron
	name = "铁制锁甲腿铠"
	icon_state = "ichain_legs"
	desc = "由环环相扣的铁环编成的一条锁甲裤。"
	max_integrity = ARMOR_INT_LEG_IRON_CHAIN
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/under/roguetown/chainlegs/iron/hose
	name = "铁制锁甲长袜裤"
	icon_state = "ichainhose"
	desc = "一双铁环相扣编成的锁甲长袜裤，内衬薄垫，穿着舒适。与贴身短裤搭配可护住下身，\
	脚上的锁甲袜正适合配轻便的靴子。想穿得更有贵族气派，\
	还可以在外面套一双布制长袜裤。"
	body_parts_covered = LEGS|FEET
	flags_inv = null

/obj/item/clothing/under/roguetown/chainlegs/hose
	name = "钢制锁甲长袜裤"
	icon_state = "chainhose"
	desc = "一双钢环相扣编成的锁甲长袜裤，内衬薄垫，穿着舒适。与贴身短裤搭配可护住下身，\
	脚上的锁甲袜正适合配量脚打造的足甲。想穿得更有贵族气派，\
	还可以在外面套一双布制长袜裤。"
	body_parts_covered = LEGS|FEET
	flags_inv = null

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable
	name = "覆布铁制锁甲长袜裤"
	icon_state = "iupchainhose"
	item_state = "iupchainhose"
	desc = "一双铁环相扣编成的锁甲长袜裤，内衬薄垫，穿着舒适。与贴身短裤搭配可护住下身，\
	脚上的锁甲袜正适合配轻便的靴子。锁甲外又缚了一双布制长袜裤，\
	让穿戴者能搭配出自己的风格。"
	detail_tag = "_detail"
	altdetail_tag = "_detailalt"
	color = null
	detail_color = CLOTHING_WHITE
	altdetail_color = CLOTHING_WHITE

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/update_icon()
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

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/ducal/Initialize(mapload)
	. = ..()
	if(GLOB.lordprimary)
		lordcolor(GLOB.lordprimary, GLOB.lordsecondary)
	GLOB.lordcolor += src

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/ducal/lordcolor(primary, secondary)
	apply_hose_heraldry(primary, secondary)

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/ducal/Destroy()
	GLOB.lordcolor -= src
	return ..()

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/barony/Initialize(mapload)
	. = ..()
	if(GLOB.baronprimary)
		baronycolor(GLOB.baronprimary, GLOB.baronsecondary)
	GLOB.baronycolor += src

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/barony/baronycolor(primary, secondary)
	apply_hose_heraldry(primary, secondary)

/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable/barony/Destroy()
	GLOB.baronycolor -= src
	return ..()

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable
	name = "覆布钢制锁甲长袜裤"
	icon_state = "upchainhose"
	item_state = "upchainhose"
	desc = "一双钢环相扣编成的锁甲长袜裤，内衬薄垫，穿着舒适。与贴身短裤搭配可护住下身，\
	脚上的锁甲袜正适合配量脚打造的足甲。锁甲外又缚了一双布制长袜裤，\
	让穿戴者能搭配出自己的风格。"
	detail_tag = "_detail"
	altdetail_tag = "_detailalt"
	color = null
	detail_color = CLOTHING_WHITE
	altdetail_color = CLOTHING_WHITE

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/update_icon()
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

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/ducal/Initialize(mapload)
	. = ..()
	if(GLOB.lordprimary)
		lordcolor(GLOB.lordprimary, GLOB.lordsecondary)
	GLOB.lordcolor += src

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/ducal/lordcolor(primary, secondary)
	apply_hose_heraldry(primary, secondary)

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/ducal/Destroy()
	GLOB.lordcolor -= src
	return ..()

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/barony/Initialize(mapload)
	. = ..()
	if(GLOB.baronprimary)
		baronycolor(GLOB.baronprimary, GLOB.baronsecondary)
	GLOB.baronycolor += src

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/barony/baronycolor(primary, secondary)
	apply_hose_heraldry(primary, secondary)

/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable/barony/Destroy()
	GLOB.baronycolor -= src
	return ..()

/obj/item/clothing/under/roguetown/chainlegs/proc/apply_hose_heraldry(primary, secondary)
	detail_color = primary
	altdetail_color = secondary
	update_icon()
	if(ismob(loc))
		var/mob/wearer = loc
		wearer.update_inv_pants()

///////// CRAFTING DATUMS FOR CHAIN / CLOTH HOSE COMBINATIONS /////////

/datum/crafting_recipe/roguetown/survival/steelandclothhose
	name = "覆布钢制锁甲长袜裤（外套布制长袜裤）"
	result = list(/obj/item/clothing/under/roguetown/chainlegs/hose/dyeable)
	reqs = list(/obj/item/clothing/under/roguetown/tights/hose = 1,
				/obj/item/clothing/under/roguetown/chainlegs/hose = 1)
	craftdiff = 0 //Straight-forward. Note that this is a copy of Draganfrukt's helmet-and-hat combination system, which also has the slight caveat..
	req_table = TRUE //..of resetting the durability of both items, when crafted and uncrafted. This check helps to reduce a lot of potential cheese, but should be tweaked later.

/datum/crafting_recipe/roguetown/survival/ironandclothhose
	name = "覆布铁制锁甲长袜裤（外套布制长袜裤）"
	result = list(/obj/item/clothing/under/roguetown/chainlegs/iron/hose/dyeable)
	reqs = list(/obj/item/clothing/under/roguetown/tights/hose = 1,
				/obj/item/clothing/under/roguetown/chainlegs/iron/hose = 1)
	craftdiff = 0
	req_table = TRUE

//


/obj/item/clothing/under/roguetown/chainlegs/skirt
	name = "钢制锁甲裙"
	desc = "一件及膝锁甲裙，能保护大腿免受斩击，却不会拖慢步伐。"
	icon_state = "chain_skirt"
	item_state = "chain_skirt"
	body_parts_covered = LEGS
	armor_class = ARMOR_CLASS_LIGHT

/obj/item/clothing/under/roguetown/chainlegs/skirt/bronze
	name = "青铜锁甲裙"
	desc = "由数百枚小青铜环编成的及膝锁甲裙，能保护大腿免受斩击，却不会拖慢步伐。"
	icon_state = "chain_skirt"
	item_state = "chain_skirt"
	color = "#f9d690"
	blocksound = CHAINHIT
	smeltresult = /obj/item/ingot/bronze
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_LEG_BRONZE

/obj/item/clothing/under/roguetown/chainlegs/kilt
	name = "钢制锁甲裙铠"
	desc = "环环相扣的金属圆环一路垂落至脚踝。"
	icon_state = "chainkilt"
	item_state = "chainkilt"
	sleevetype = "chainkilt"
	sleeved = 'icons/roguetown/clothing/onmob/helpers/sleeves_pants.dmi'
	alternate_worn_layer = (SHIRT_LAYER)
	dropshrink = 0.8

/obj/item/clothing/under/roguetown/chainlegs/kilt/ancient
	name = "远古锁甲裙铠"
	desc = "抛光的吉尔布兰兹环片以丝带相连，组成腰间护衣。这些不死军团士兵曾为维斯林而行军，后来又追随齐佐；而如今，他们彻底听命于唤醒他们之人的心意。"
	icon_state = "achainkilt"
	sleevetype = "achainkilt"
	smeltresult = /obj/item/ingot/aaslag
	anvilrepair = /datum/skill/craft/armorsmithing
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/under/roguetown/chainlegs/kilt/ancient/decrepit
	name = "残破锁甲裙铠"
	desc = "破旧的青铜圆环以腐朽皮带相连，形成垂挂于腰间的护片。锁甲随着每一步发出叮当声，仿佛唱着昔日军团行军者所钟爱的节律圣歌。"
	max_integrity = ARMOR_INT_LEG_DECREPIT_CHAIN
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/under/roguetown/chainlegs/kilt/bronze
	name = "青铜链甲裙"
	desc = "环环相扣的青铜锁环，一直垂到脚踝。"
	icon_state = "bchainkilt"
	item_state = "bchainkilt"
	sleevetype = "bchainkilt"
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_LEG_BRONZE + 25//275, slight big extra cause medium
	sleeved = 'icons/roguetown/clothing/onmob/helpers/sleeves_pants.dmi'
	alternate_worn_layer = (SHIRT_LAYER)
	smeltresult = /obj/item/ingot/bronze

/obj/item/clothing/under/roguetown/chainlegs/iron/kilt
	name = "铁制锁甲裙铠"
	desc = "环环相扣的金属圆环一路垂落至脚踝。"
	icon_state = "ichainkilt"
	item_state = "ichainkilt"
	sleevetype = "ichainkilt"
	sleeved = 'icons/roguetown/clothing/onmob/helpers/sleeves_pants.dmi'
	alternate_worn_layer = (SHIRT_LAYER)
	dropshrink = 0.8

/obj/item/clothing/under/roguetown/chainlegs/captain
	name = "队长腿铠"
	desc = "以钢板制成的腿甲，对钝击和投射物有额外防护。这一套是专门为队长量身打造的。"
	icon_state = "capplateleg"
	item_state = "capplateleg"
	armor = ARMOR_PLATE // Unique armor, uniquely good value coverage.
	max_integrity = ARMOR_INT_LEG_STEEL_PLATE // Integrity of plate chausses.
	armor_class = ARMOR_CLASS_HEAVY
	icon = 'icons/roguetown/clothing/special/captain.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/captain.dmi'
	dropshrink = 0.8

/obj/item/clothing/under/roguetown/chainlegs/grenzelhoft
	name = "格伦泽尔霍夫特绗缝裤（叠穿钢制锁甲腿铠）"
	desc = "鲜艳的格伦泽尔霍夫特绗缝裤外套着一副锁甲腿铠，由一枚枚钢环相扣而成。"
	icon_state = "grenzelchain_legs"
	item_state = "grenzelchain_legs"
	icon = 'icons/roguetown/clothing/pants.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/pants.dmi'
	detail_tag = "_detail"
	altdetail_tag = "_detailalt"
	detail_color = "#1d1d22"
	altdetail_color = "#FFFFFF"
	max_integrity = ARMOR_INT_LEG_STEEL_CHAIN + 10

/obj/item/clothing/under/roguetown/chainlegs/grenzelhoft/update_icon_state()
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
