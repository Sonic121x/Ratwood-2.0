/obj/item/rogueweapon/thresher
	force = 10
	force_wielded = 15
	possible_item_intents = list(MACE_STRIKE)
	gripped_intents = list(/datum/intent/flailthresh,MACE_STRIKE)
	name = "连枷"
	desc = "农夫用来拍打脱粒的工具。"
	icon_state = "flail"
	icon = 'icons/roguetown/weapons/tools.dmi'
	item_state = "mace_greyscale"
	lefthand_file = 'icons/mob/inhands/weapons/melee_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/melee_righthand.dmi'
	sharpness = IS_BLUNT
	//dropshrink = 0.8
	slot_flags = ITEM_SLOT_BACK
	wlength = WLENGTH_NORMAL
	gripsprite = TRUE
	drop_sound = 'sound/foley/dropsound/wooden_drop.ogg'
	smeltresult = /obj/item/ingot/iron
	is_tool = TRUE

/datum/intent/flailthresh
	name = "脱粒"
	icon_state = "inthresh"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	misscost = 0
	no_attack = TRUE

/obj/item/rogueweapon/thresher/examine(mob/user)
	. = ..()
	. += span_notice("使用敲击意图砸碎农产品，可以取出种子。对谷秆使用脱粒意图，可以打下谷粒。")

/obj/item/rogueweapon/thresher/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen") return list("shrink" = 0.7,"sx" = -9,"sy" = 0,"nx" = 10,"ny" = 1,"wx" = -5,"wy" = 0,"ex" = 2,"ey" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -15,"sturn" = 12,"wturn" = 0,"eturn" = 354,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded") return list("shrink" = 0.8,"sx" = 4,"sy" = -8,"nx" = -3,"ny" = -9,"wx" = -2,"wy" = -6,"ex" = 7,"ey" = -7,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = -6,"wturn" = 7,"eturn" = -21,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt") return list("shrink" = 0.7,"sx" = 5,"sy" = 2,"nx" = -1,"ny" = 2,"wx" = 0,"wy" = 4,"ex" = 1,"ey" = 3,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/thresher/afterattack(obj/target, mob/user, proximity)
	if(user.used_intent.type == /datum/intent/flailthresh)
		if(isturf(target.loc))
			var/turf/T = target.loc
			var/found = FALSE
			for(var/obj/item/natural/chaff/C in T)
				found = TRUE
				C.thresh()
			if(found)
				playsound(loc,"plantcross", 100, FALSE)
				playsound(loc,"smashlimb", 50, FALSE)
				user.visible_message(span_notice("[user]正在给谷秆脱粒！"), \
									span_notice("我正在给谷秆脱粒。"))
			return
	..()

/obj/item/rogueweapon/thresher/decrepit
	name = "残破连枷"
	desc = "一把锻造青铜制成的连枷，来自小麦丰收、人类尚未背负沉重罪孽的年代。"
	force = 5
	force_wielded = 7
	icon_state = "athresh"
	smeltresult = /obj/item/ingot/aaslag
	color = "#bb9696"
	sellprice = 15

/obj/item/rogueweapon/thresher/blacksteel
	name = "黑钢连枷"
	desc = "只有缺了趁手的工具，苦差事才真是苦差事。"
	force = 20
	force_wielded = 25
	icon_state = "blacksteelthresh"
	smeltresult = /obj/item/ingot/blacksteel
	max_integrity = 500

/obj/item/rogueweapon/sickle
	force = 10
	possible_item_intents = list(DAGGER_CUT)
	name = "镰刀"
	desc = "锈蚀的刀刃，磨损的握柄，辛劳的象征。"
	icon_state = "sickle"
	icon = 'icons/roguetown/weapons/tools.dmi'
	item_state = "crysknife"
	lefthand_file = 'icons/mob/inhands/weapons/swords_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/swords_righthand.dmi'
	sharpness = IS_SHARP
	//dropshrink = 0.8
	wlength = WLENGTH_SHORT
	slot_flags = ITEM_SLOT_HIP
	max_blade_int = 300
	smeltresult = /obj/item/ingot/iron
	grid_height = 64
	grid_width = 32
	is_tool = TRUE

/obj/item/rogueweapon/sickle/examine(mob/user)
	. = ..()
	. += span_notice("对植物使用即可立即收获。用它砍药草会将其变成纤维。")

/obj/item/rogueweapon/sickle/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen") return list("shrink" = 0.6,"sx" = -9,"sy" = 1,"nx" = 12,"ny" = 1,"wx" = -5,"wy" = 1,"ex" = 4,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt") return list("shrink" = 0.5,"sx" = -2,"sy" = -3,"nx" = 3,"ny" = -3,"wx" = -2,"wy" = -3,"ex" = 3,"ey" = -2,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/sickle/decrepit
	name = "残破镰刀"
	desc = "她的想法很简单：如同将麦粒与糠秕分离，唯有摆脱生命施加于灵魂的桎梏，才能获得神性。她是对的——然而，她的飞升依旧出了可怕的差错。"
	icon_state = "asickle"
	color = "#bb9696"
	sellprice = 15
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/sickle/copper
	name = "铜镰刀"
	icon_state = "csickle"
	smeltresult = /obj/item/ingot/copper

/obj/item/rogueweapon/sickle/blacksteel
	name = "黑钢镰刀"
	desc = "一天的农活，眨眼间就能干完。他们为什么不多造些这种东西？"
	force = 20
	icon_state = "blacksteelsickle"
	smeltresult = /obj/item/ingot/blacksteel
	max_integrity = 450
	max_blade_int = 450

/obj/item/rogueweapon/hoe
	force = 10
	force_wielded = 15
	possible_item_intents = list(TILL_INTENT, /datum/intent/pick)
	gripped_intents = list(TILL_INTENT, /datum/intent/pick, SPEAR_BASH)
	name = "锄头"
	desc = "用于翻耕土壤的工具，沾满泥土，磨损严重。"
	icon_state = "hoe"
	slot_flags = ITEM_SLOT_BACK
	icon = 'icons/roguetown/weapons/tools.dmi'
	item_state = "pitchfork"
	lefthand_file = 'icons/mob/inhands/weapons/polearms_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/polearms_righthand.dmi'
	sharpness = IS_BLUNT
	//dropshrink = 0.8
	wlength = WLENGTH_NORMAL
	drop_sound = 'sound/foley/dropsound/wooden_drop.ogg'
	smeltresult = /obj/item/ingot/iron
	hoe_damage = null
	is_tool = TRUE

/obj/item/rogueweapon/hoe/decrepit
	name = "残破锄头"
	desc = "食物滋养生命；没有生命，一切便不复存在。至少，祂的子民希望你如此相信。"
	icon_state = "ahoe"
	smeltresult = /obj/item/ingot/aaslag
	color = "#bb9696"
	sellprice = 15

/obj/item/rogueweapon/hoe/copper
	name = "铜锄头"
	icon_state = "choe"
	smeltresult = /obj/item/ingot/copper

/obj/item/rogueweapon/hoe/blacksteel
	force = 20
	force_wielded = 25
	name = "黑钢锄头"
	desc = "把如此贵重的合金浪费在一把脏锄头上？真是暴殄天物！不过，它翻起土来倒像匕首切黄油一样轻松。"
	icon_state = "blacksteelhoe"
	smeltresult = /obj/item/ingot/blacksteel
	max_integrity = 500

/obj/item/rogueweapon/hoe/stone
	force = 7
	force_wielded = 12
	name = "石锄"
	desc = "用石头制成的简易锄头，很容易损坏。"
	icon_state = "stonehoe"
	//dropshrink = 0.8
	smeltresult = null
	max_integrity = 100
	hoe_damage = 10

/obj/item/rogueweapon/hoe/examine(mob/user)
	. = ..()
	. += span_notice("使用翻耕意图可以开垦新的种植地块。对已经种有植物的地块使用它，无论选择哪种意图，都可以清除杂草。")

/obj/item/rogueweapon/hoe/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.7,
"sx" = -11,
"sy" = 1,
"nx" = 12,
"ny" = 0,
"wx" = -7,
"wy" = -0,
"ex" = 6,
"ey" = 3,
"northabove" = 0,
"southabove" = 1,
"eastabove" = 1,
"westabove" = 0,
"nturn" = -15,
"sturn" = 12,
"wturn" = 0,
"eturn" = 354,
"nflip" = 0,
"sflip" = 8,
"wflip" = 8,
"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.8,
"sx" = 4,
"sy" = -6,
"nx" = -8,
"ny" = -6,
"wx" = 2,
"wy" = -6,
"ex" = 5,
"ey" = -3,
"northabove" = 0,
"southabove" = 1,
"eastabove" = 1,
"westabove" = 1,
"nturn" = -40,
"sturn" = 40,
"wturn" = 60,
"eturn" = 25,
"nflip" = 8,
"sflip" = 0,
"wflip" = 0,
"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/attack_turf(turf/target_turf, mob/living/user)
	if(user.used_intent.type == /datum/intent/till)
		user.changeNext_move(CLICK_CD_INTENTCAP)
		if(istype(target_turf, /turf/open/floor/rogue/snow) || istype(target_turf, /turf/open/floor/rogue/snowrough) || istype(target_turf, /turf/open/floor/rogue/snowpatchy))
			playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			if (do_after(user, get_hoe_tilling_time(user), target = src))
				apply_farming_fatigue(user, 10)
				if(hoe_damage)
					to_chat(user,span_warning("[src]磨损了。"))
					src.take_damage(hoe_damage, BRUTE, "blunt")
				target_turf.ChangeTurf(/turf/open/floor/rogue/grasscold, flags = CHANGETURF_INHERIT_AIR)
				playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			return
		if(istype(target_turf, /turf/open/floor/rogue/grass) || istype(target_turf, /turf/open/floor/rogue/grassred) || istype(target_turf, /turf/open/floor/rogue/grassyel) || istype(target_turf, /turf/open/floor/rogue/grasscold) || istype(target_turf, /turf/open/floor/rogue/grasspurple) || istype(target_turf, /turf/open/floor/rogue/grassgrey))
			playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			if (do_after(user, get_hoe_tilling_time(user), target = src))
				apply_farming_fatigue(user, 10)
				if(hoe_damage)
					to_chat(user,span_warning("[src]磨损了。"))
					src.take_damage(hoe_damage, BRUTE, "blunt")
				target_turf.ChangeTurf(/turf/open/floor/rogue/dirt, flags = CHANGETURF_INHERIT_AIR)
				playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			return
		if(istype(target_turf, /turf/open/floor/rogue/desert_grass))
			playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			if (do_after(user, get_hoe_tilling_time(user), target = src))
				apply_farming_fatigue(user, 10)
				if(hoe_damage)
					to_chat(user,span_warning("[src]磨损了。"))
					src.take_damage(hoe_damage, BRUTE, "blunt")
				target_turf.ChangeTurf(/turf/open/floor/rogue/dirt/desert, flags = CHANGETURF_INHERIT_AIR)
				playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			return
		if(istype(target_turf, /turf/open/floor/rogue/dirt))
			if(locate(/obj/structure/irrigation_channel) in target_turf)
				to_chat(user, span_warning("这里有灌溉渠，我没法翻耕。"))
				return
			playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
			if(do_after(user, get_hoe_tilling_time(user), target = src))
				playsound(target_turf,'sound/items/dig_shovel.ogg', 100, TRUE)
				var/obj/structure/soil/soil = get_soil_on_turf(target_turf)
				if(soil)
					soil.user_till_soil(user)
					if(hoe_damage)
						to_chat(user,span_warning("[src]磨损了。"))
						src.take_damage(hoe_damage, BRUTE, "blunt")
				else
					apply_farming_fatigue(user, 10)
					if(hoe_damage)
						to_chat(user,span_warning("[src]磨损了。"))
						src.take_damage(hoe_damage, BRUTE, "blunt")
					new /obj/structure/soil(target_turf)
			return
	. = ..()

/datum/intent/reap
	name = "收割"
	desc = "收割你前方 3x2 区域内的所有成熟植物。战斗中毫无用处。"
	icon_state = "inreap"
	chargetime = 0
	noaa = TRUE
	no_attack = TRUE
	dodgeable_intent = FALSE
	misscost = 0

/datum/intent/till
	name = "翻耕"
	icon_state = "inhoe"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	misscost = 0

/*
//make this attack_turf instead
/obj/item/rogueweapon/hoe/afterattack(obj/target, mob/user, proximity)
	if((!proximity) || (!wielded))
		return ..()

	if(istype(target, /turf/open/floor/rogue/dirt))
		var/obj/machinery/crop/R = locate() in target
		if(R)
			to_chat(user,span_warning("There's already a mound here."))
			return
		if(prob(10)) //ROGTODO make this farming skill based maybe a stat too
			user.visible_message(span_notice("[user] tills the soil!"), \
								span_notice("I till the soil."))
			new /obj/machinery/crop(target)
		else
			to_chat(user,span_warning("I till the soil."))
		return
	..()
*/
/obj/item/rogueweapon/pitchfork

	force = 10
	force_wielded = 15
	possible_item_intents = list(SPEAR_BASH)
	gripped_intents = list(SPEAR_BASH,SPEAR_THRUST,DUMP_INTENT)
	name = "草叉"
	desc = "结实的长柄装着铁叉齿，是农活中不可或缺的工具。"
	icon_state = "pitchfork"
	icon = 'icons/roguetown/weapons/tools.dmi'
	item_state = "pitchfork"
	lefthand_file = 'icons/mob/inhands/weapons/polearms_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/polearms_righthand.dmi'
	sharpness = IS_BLUNT
	associated_skill = /datum/skill/combat/polearms
	//dropshrink = 0.8
	wlength = WLENGTH_GREAT
	var/list/forked = list()
	slot_flags = ITEM_SLOT_BACK
	drop_sound = 'sound/foley/dropsound/wooden_drop.ogg'
	smeltresult = /obj/item/ingot/iron
	is_tool = TRUE

/obj/item/rogueweapon/pitchfork/examine(mob/user)
	. = ..()
	. += span_notice("右键点击可以翻动箱中的堆肥。双手握持时，使用挑起意图可以一次挑起大量谷秆（最多19份）。")

/obj/item/rogueweapon/pitchfork/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen") return list("shrink" = 0.7,"sx" = -9,"sy" = 2,"nx" = 10,"ny" = 2,"wx" = -6,"wy" = 1,"ex" = 3,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -15,"sturn" = 12,"wturn" = 0,"eturn" = 354,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded") return list("shrink" = 0.8,"sx" = 7,"sy" = -3,"nx" = -6,"ny" = -2,"wx" = -3,"wy" = -2,"ex" = 7,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 39,"wturn" = -35,"eturn" = 27,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onback") return list("shrink" = 0.7,"sx" = 1,"sy" = 3,"nx" = -1,"ny" = 3,"wx" = 4,"wy" = 3,"ex" = -3,"ey" = 3,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 8,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/pitchfork/decrepit
	name = "残破草叉"
	desc = "不要责怪凡人畏惧她的门徒，也不要责怪他们用草叉与火把将门徒赶出村庄。时候到了，他们也会领悟齐佐的恩赐。"
	icon_state = "apitchfork"
	smeltresult = /obj/item/ingot/aaslag
	color = "#bb9696"
	sellprice = 15

/obj/item/rogueweapon/pitchfork/copper
	name = "铜草叉"
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	icon_state = "cpitchfork"
	smeltresult = /obj/item/ingot/copper

/obj/item/rogueweapon/pitchfork/blacksteel
	force = 20
	force_wielded = 25
	name = "黑钢草叉"
	desc = "你要么是整个普赛多尼亚最富有的农民，要么就是最穷的贵族。"
	icon_state = "blacksteelpitchfork"
	smeltresult = /obj/item/ingot/blacksteel
	max_integrity = 500

/datum/intent/pforkdump
	name = "挑起"
	icon_state = "inscoop"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	misscost = 0
	no_attack = TRUE

/obj/item/rogueweapon/pitchfork/afterattack(obj/target, mob/user, proximity)
	if((!proximity) || (!wielded))
		return ..()
	testing("fuck")
	if(isopenturf(target))
		if(forked.len)
			for(var/obj/item/I in forked)
				I.forceMove(target)
				forked -= I
			to_chat(user, span_warning("我把谷秆倒了下来。"))
		update_icon()
		return
	..()

/obj/item/rogueweapon/pitchfork/ungrip(mob/living/carbon/user, show_message = TRUE)
	if(forked.len)
		var/turf/T = get_turf(user)
		for(var/obj/item/I in forked)
			I.forceMove(T)
			forked -= I
		update_icon()
	..()

/obj/item/rogueweapon/pitchfork/update_icon()
	if(forked.len)
		icon_state = "[initial(icon_state)]stuff"
	else
		icon_state = initial(icon_state)
	..()
