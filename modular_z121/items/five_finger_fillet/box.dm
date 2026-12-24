/obj/item/five_finger_fillet_box
	name = "快刀戳指缝游戏盒"
	desc = "一把细刃小刀扣在木盒里，盒盖上布满了浅浅的刀尖印。"
	icon = 'modular_z121/items/five_finger_fillet/five_finger_fillet.dmi'
	icon_state = "box"
	w_class = WEIGHT_CLASS_NORMAL
	grid_width = 96
	grid_height = 64

/obj/item/five_finger_fillet_box/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("手持或放在地上时右键展开。盒内自带小刀，失误可能刺伤左手。")

/obj/item/five_finger_fillet_box/attack_right(mob/user, params)
	if(!isliving(user) || !user.canUseTopic(src, be_close = TRUE))
		return FALSE
	var/held = user.is_holding(src)
	var/turf/spot = get_turf(src)
	if(!spot || (!held && !isturf(loc)))
		return FALSE
	if(held)
		var/turf/ahead = get_step(user, user.dir)
		if(ahead && !ahead.density && (ahead in view(1, user)))
			spot = ahead
	if(table_game_at(spot))
		to_chat(user, span_warning("这里已经摆了桌游。"))
		return TRUE
	if(held && !user.dropItemToGround(src))
		return FALSE
	var/obj/structure/five_finger_fillet_table/board = new(spot)
	forceMove(board)
	user.visible_message(span_notice("[user]打开了[name]，摆好小刀。"), span_notice("我摆好了快刀桌。"))
	board.ui_interact(user)
	return TRUE

/obj/structure/five_finger_fillet_table
	name = "快刀戳指缝"
	desc = "一把小刀搁在带有手印的木板旁。"
	icon = 'modular_z121/items/five_finger_fillet/five_finger_fillet.dmi'
	icon_state = "table"
	anchored = TRUE
	density = FALSE
	layer = OBJ_LAYER
	var/datum/fillet_match/game

/obj/structure/five_finger_fillet_table/Initialize(mapload)
	. = ..()
	game = new(src)

/obj/structure/five_finger_fillet_table/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(game)
	return ..()

/obj/structure/five_finger_fillet_table/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("空手点击入座或旁观。每人限时 12 秒，失误可能刺伤左手并停手 2 秒。关窗不会暂停，离开两格以外或看不见桌子就会离席。空桌可右键收起。")

/obj/structure/five_finger_fillet_table/attack_hand(mob/user)
	ui_interact(user)
	return TRUE

/obj/structure/five_finger_fillet_table/attack_ghost(mob/dead/observer/user)
	if(!near_table(user))
		return ..()
	ui_interact(user)
	return TRUE

/obj/structure/five_finger_fillet_table/attack_right(mob/user, params)
	if(!isliving(user) || !user.canUseTopic(src, be_close = TRUE))
		return FALSE
	if(game.host_present() || game.stage != "lobby")
		to_chat(user, span_warning("请等玩家全部离席再收起快刀桌。"))
		return TRUE
	var/obj/item/five_finger_fillet_box/box = locate() in src
	if(!box)
		return FALSE
	box.forceMove(get_turf(src))
	user.put_in_hands(box)
	user.visible_message(span_notice("[user]收起了快刀桌。"), span_notice("我把小刀和木板收回了盒中。"))
	qdel(src)
	return TRUE
