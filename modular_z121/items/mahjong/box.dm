/obj/item/mahjong_box
	name = "麻将盒"
	desc = "沉甸甸的木盒里码着一百三十六张麻将牌。"
	icon = 'modular_z121/items/mahjong/mahjong.dmi'
	icon_state = "box"
	w_class = WEIGHT_CLASS_NORMAL
	grid_width = 96
	grid_height = 64

/obj/item/mahjong_box/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("手持或放下后右键展开麻将桌，空手点击入座或旁观。")

/obj/item/mahjong_box/attack_right(mob/user, params)
	if(!isliving(user) || !user.canUseTopic(src, be_close = TRUE))
		return FALSE
	var/turf/spot = get_turf(src)
	if(!spot || (!isturf(loc) && !user.is_holding(src)))
		return FALSE
	if(user.is_holding(src))
		var/turf/ahead = get_step(user, user.dir)
		if(ahead && !ahead.density && (ahead in view(1, user)))
			spot = ahead
	if(table_game_at(spot))
		to_chat(user, span_warning("这里已经摆了桌游。"))
		return TRUE
	if(user.is_holding(src) && !user.dropItemToGround(src))
		return FALSE
	var/obj/structure/mahjong_table/board = new(spot)
	forceMove(board)
	user.visible_message(span_notice("[user]打开麻将盒，摆好了牌桌。"), span_notice("我摆好了麻将桌。"))
	board.ui_interact(user)
	return TRUE

/obj/structure/mahjong_table
	name = "麻将桌"
	desc = "桌沿嵌着黄铜，绿毡上整齐地排着四面牌山。"
	anchored = TRUE
	density = FALSE
	layer = OBJ_LAYER
	icon = 'modular_z121/items/mahjong/mahjong.dmi'
	icon_state = "table"
	var/datum/mj_game/game

/obj/structure/mahjong_table/Initialize(mapload)
	. = ..()
	game = new(src)

/obj/structure/mahjong_table/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(game)
	return ..()

/obj/structure/mahjong_table/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("空手点击入座或旁观。离开两格以外会交由电脑代打，最后一名牌手离开时散场。空桌可右键收起。")

/obj/structure/mahjong_table/attack_hand(mob/user)
	ui_interact(user)
	return TRUE

/obj/structure/mahjong_table/attack_ghost(mob/dead/observer/user)
	if(!game?.can_watch(user))
		return ..()
	ui_interact(user)
	return TRUE

/obj/structure/mahjong_table/attack_right(mob/user, params)
	if(!isliving(user) || !user.canUseTopic(src, be_close = TRUE))
		return FALSE
	if(game.has_human() || game.stage != "lobby")
		to_chat(user, span_warning("请等牌手全部离席再收起麻将桌。"))
		return TRUE
	var/obj/item/mahjong_box/box = locate() in src
	if(box)
		box.forceMove(get_turf(src))
	else
		box = new(get_turf(src))
	user.put_in_hands(box)
	user.visible_message(span_notice("[user]收起了麻将桌。"), span_notice("我把麻将收回了盒中。"))
	qdel(src)
	return TRUE
