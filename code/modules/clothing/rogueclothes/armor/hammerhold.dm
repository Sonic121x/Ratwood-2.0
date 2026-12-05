// LIGHT ARMORS

/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi/hammerhold
	name = "铁锤堡掠袭者头盔"
	desc = "这顶硬皮头盔饰有一副雕成人脸模样的兽骨，是空寂北境特有的式样。\
			伊斯卡恩人相信，这张脸能吓退沙场上手下败将的亡魂，\
			也能让内克拉与「驼鹿」麾下的幽灵不敢纠缠佩戴者。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdleatherhelm"
	item_state = "hammerholdleatherhelm"
	block2add = null
	body_parts_covered = HEAD|HAIR|EARS|EYES|NOSE
	worn_x_dimension = 32
	worn_y_dimension = 32
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800


/obj/item/clothing/suit/roguetown/armor/leather/heavy/hammerhold
	name = "铁锤堡掠袭者披肩"
	desc = "骨片与硬皮精制的披肩，轻便而结实，足以抵挡荒野中的袭击。\
			伊斯卡恩人喜欢在一侧肩头披上狼皮、缀上狼头骨，让猛兽一路相伴。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdleatherarmor"
	item_state = "hammerholdleatherarmor"
	armor = ARMOR_LEATHER
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/under/roguetown/trou/leather/hammerhold
	name = "铁锤堡毛皮裤"
	desc = "裤腿上缀有骨片的硬皮裤。\
			铁锤堡人采用这种设计，专为抵挡野兽的冲撞与利爪。"
	icon_state = "hammerholdleatherpants"
	item_state = "hammerholdleatherpants"
	armor = ARMOR_LEATHER
	max_integrity = ARMOR_INT_LEG_HARDLEATHER
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/angle/hammerhold
	name = "铁锤堡毛衬皮手套"
	desc = "夹层厚实的手套，既能抵御北地的严寒，也能护住双手免遭猛兽撕咬。"
	icon_state = "hammerholdleathergloves"
	item_state = "hammerholdleathergloves"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	color = "#ffffff"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/angle/hammerholdfur
	name = "铁锤堡毛衬骨手套"
	desc = "腕部与手背缀有骨片的硬皮手套，\
			既能挡住兽爪，也能挡住荆棘，\
			是采集者常戴的护具。"
	icon_state = "hammerholdfurgloves"
	item_state = "hammerholdfurgloves"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	unarmed_bonus = 6
	max_integrity = ARMOR_INT_SIDE_HARDLEATHER
	color = "#ffffff"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/angle/hammerholdfur/cleric
	name = "轻薄毛衬骨手套"
	desc = "这副薄皮手套只在腕部和手背缀了少量骨片，\
			勉强能挡一挡兽爪与荆棘，\
			常见于传教士手上。"
	max_integrity = ARMOR_INT_SIDE_LEATHER
	armor = ARMOR_LEATHER
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_HIP
	name = "驼鹿兜帽"
	desc = "这顶驼鹿皮兜帽比看上去坚韧得多，顶上有一对沉重的巨角。它是伊斯卡恩萨满第四场试炼的奖赏。萨满须在最终狩猎中独自猎杀一头咧嘴驼鹿，再用它的头颅制成兜帽。"
	body_parts_covered = HEAD|HAIR|EARS|NOSE
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/32x48/hammerhold.dmi'
	icon_state = "hammerholdfurhood"
	item_state = "hammerholdfurhood"
	bloody_icon = 'icons/effects/blood64.dmi'
	armor = ARMOR_LEATHER
	flags_inv = HIDEEARS|HIDEFACE
	worn_x_dimension = 32
	worn_y_dimension = 48
	sellprice = 10
	anvilrepair = null
	smeltresult = null
	sewrepair = TRUE
	blocksound = SOFTHIT
	max_integrity = ARMOR_INT_HELMET_HARDLEATHER
	salvage_result = /obj/item/natural/hide/cured
	var/on = FALSE
	var/lux_consumed = FALSE
	var/lux_color = LIGHT_COLOR_CYAN
	adjustable = CAN_CADJUST
	light_color = LIGHT_COLOR_ORANGE
	light_system = MOVABLE_LIGHT
	light_outer_range = 3
	light_power = 1
	toggle_icon_state = TRUE
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/equipped(mob/user, slot)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.remove_status_effect(/datum/status_effect/debuff/lost_shaman_hood)
		H.remove_stress(/datum/stressevent/shamanhoodlost)

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/dropped(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.merctype == 1) //Atgervi
			H.apply_status_effect(/datum/status_effect/debuff/lost_shaman_hood)
			H.add_stress(/datum/stressevent/shamanhoodlost)

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/Initialize(mapload)
	. = ..()
	set_light_on(FALSE)

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/MiddleClick(mob/user)
	if(.)
		return
	if(adjustable == CADJUSTED)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	toggle_helmet_light(user)
	to_chat(user, span_info("我[on ? "点亮" : "熄灭"]了[src]。"))

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/proc/toggle_helmet_light(mob/living/user)
	on = !on
	set_light_on(on)
	if(on)
		playsound(loc, 'sound/effects/hood_ignite.ogg', 100, TRUE)
		do_sparks(2, FALSE, user)
	else
		playsound(loc, 'sound/misc/toggle_lamp.ogg', 100)
	update_icon()

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/update_icon()
	if(adjustable == CADJUSTED)
		..()
		return
	if(on)
		icon_state = "hammerholdfurhood_lit[lux_consumed ? "3" : "2"]"
		item_state = "hammerholdfurhood_lit[lux_consumed ? "3" : "2"]"
	else
		icon_state = "hammerholdfurhood"
		item_state = "hammerholdfurhood"
	if(ishuman(loc))
		var/mob/living/carbon/human/H = loc
		H.update_inv_head()
	..()

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/reagent_containers/lux))
		if(adjustable == CADJUSTED)
			to_chat(user, span_warning("得先把兜帽戴起来才行！"))
			return
		if(lux_consumed)
			to_chat(user, span_warning("这顶兜帽已经注入过灵魂能量了。"))
			return
		to_chat(user, span_warning("我将灵魂能量注入兜帽！"))
		lux_consumed = TRUE
		set_light_range_power_color(6, 2, lux_color) //The light is doubled
		if(!on)
			toggle_helmet_light(user)
		else
			update_icon()
		qdel(I)
	. = ..()


/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/AdjustClothes(mob/user)
	if(loc == user)
		if(adjustable == CAN_CADJUST)
			playsound(src, 'sound/foley/equip/rummaging-03.ogg', 50, TRUE)
			if(on)
				toggle_helmet_light(user)
			if(toggle_icon_state)
				icon_state = "hammerholdfurhood_down"
				item_state = "hammerholdfurhood_down"
			adjustable = CADJUSTED
			flags_inv = null
			body_parts_covered = null
		else if(adjustable == CADJUSTED)
			playsound(src, 'sound/foley/equip/cloak (3).ogg', 50, TRUE)
			ResetAdjust(user)
		if(ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_neck()
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/ResetAdjust(mob/user)
	. = ..()
	if(on)
		set_light_on(FALSE)
	update_icon()


// MEDIUM ARMOR -- Iron reskins

/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi/hammerhold/ownel
	name = "铁锤堡欧内尔头盔"
	desc = "一顶护住头部与双眼的全覆面头盔，眼缝涂着耀眼的金漆。\
			铁锤堡人传说，这能让佩戴者的目光像猫头鹰一样锐利。"
	icon_state = "hammerholdhelm"
	item_state = "hammerholdhelm"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/suit/roguetown/armor/brigandine/hammerhold
	name = "瓦兰吉安拜林锁子甲"
	desc = "一件铁锤堡式的锁甲衫，外罩皮衣，\
			兼顾防护与行动灵活，深受私掠者青睐。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdchain"
	item_state = "hammerholdchain"
	smeltresult = /obj/item/ingot/iron
	armor = ARMOR_BRIGANDINE
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/chain/hammerhold
	name = "瓦兰吉安拜林手套"
	desc = "一副皮手套，腕部与手背覆有锁甲。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdchaingloves"
	item_state = "hammerholdchaingloves"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/under/roguetown/chainlegs/hammerhold
	name = "瓦兰吉安拜林锁甲裤"
	desc = "锁甲包覆的裤子配有皮质护裆，兼顾防护与舒适。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdchainpants"
	item_state = "hammerholdchainpants"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800


// HEAVY ARMOR -- ditto

/obj/item/clothing/head/roguetown/helmet/heavy/bucket/hammerhold
	name = "诺尔西角盔"
	desc = "铁锤堡恶名远扬的实铁角盔。\
		造型仿自传说中从空寂北境入侵的骑士，\
		粗犷而质朴，让人想起大雪尚未降临的年代。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/hammerhold.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	icon_state = "hammerholdplatehelm"
	item_state = "hammerholdplatehelm"
	emote_environment = 3
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/iron
	smelt_bar_num = 1
	worn_x_dimension = 64
	worn_y_dimension = 64
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/suit/roguetown/armor/plate/iron/hammerhold
	name = "诺尔西铁板甲"
	desc = "厚实的铁板甲配有腿裙与圆护片。\
			铁锤堡的北地人很少披挂板甲，但据说只要他们穿上，\
			对面整支军队都会因惧怕即将到来的劫掠而战栗。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdplate"
	item_state = "hammerholdplate"
	boobed = FALSE
	body_parts_covered = COVERAGE_ALL_BUT_HANDLEGS
	max_integrity = ARMOR_INT_CHEST_PLATE_STEEL
	smeltresult = /obj/item/ingot/iron
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/plate/iron/hammerhold
	name = "诺尔西铁臂铠"
	desc = "结实的铁臂铠，式样简单却护得严实。据说挨它一拳就能留下十几处淤青。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdplategloves"
	item_state = "hammerholdplategloves"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/under/roguetown/platelegs/iron/hammerhold
	name = "诺尔西铁护腿"
	desc = "铁护腿内衬皮革，穿着舒适，也能缓冲冲击。膝上的颅骨纹饰让人想起月亮。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdplatepants"
	item_state = "hammerholdplatepants"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/shoes/roguetown/boots/armor/iron/hammerhold
	name = "诺尔西铁靴"
	desc = "用皮绳系紧的厚铁靴，结实可靠。\
			铁锤堡传说中，一位战士鏖战了无数岁月，直到有位英雄一矛刺穿了他的脚。\
			自那以后，北地人就把双脚护得格外严实。"
	icon = 'icons/roguetown/clothing/special/hammerhold.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/hammerhold.dmi'
	icon_state = "hammerholdplateboots"
	item_state = "hammerholdplateboots"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800
