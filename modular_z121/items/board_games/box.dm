/obj/item/board_game_box
	name = "棋盒"
	desc = "扣上搭扣，便能连棋盘和棋子一起带走。"
	icon = 'modular_z121/items/board_games/boards.dmi'
	icon_state = "xiangqi_box"
	w_class = WEIGHT_CLASS_NORMAL
	grid_width = 96
	grid_height = 64
	var/table_type = /obj/structure/board_game_table/xiangqi

/obj/item/board_game_box/xiangqi
	name = "象棋盒"
	desc = "铜扣木盒里收着三十二枚刻字棋子，盒盖展开便是楚河汉界。"

/obj/item/board_game_box/go
	name = "围棋盒"
	desc = "木盒里分装着黑白两色棋子，夹层里还藏着一块折叠棋盘。"
	icon_state = "go_box"
	table_type = /obj/structure/board_game_table/go

/obj/item/board_game_box/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("手持或放在地上时右键展开，空手点击棋盘即可入座或旁观。")

/// 各种桌游盒共用展开位置检查，避免因放置顺序不同而叠桌。
/proc/table_game_at(turf/spot)
	return (locate(/obj/structure/board_game_table) in spot) || (locate(/obj/structure/mahjong_table) in spot) || (locate(/obj/structure/chessboard) in spot) || (locate(/obj/structure/five_finger_fillet_table) in spot)

/obj/item/board_game_box/attack_right(mob/user, params)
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
	var/obj/structure/board_game_table/board = new table_type(spot)
	forceMove(board)
	user.visible_message(span_notice("[user]打开了[name]，摆好[board.name]。"), span_notice("我摆好了[board.name]。"))
	board.ui_interact(user)
	return TRUE

/obj/structure/board_game_table
	name = "棋盘"
	icon = 'modular_z121/items/board_games/boards.dmi'
	icon_state = "xiangqi_board"
	anchored = TRUE
	density = FALSE
	layer = OBJ_LAYER
	var/game_kind = "xiangqi"
	var/datum/bg_match/game

/obj/structure/board_game_table/xiangqi
	name = "象棋盘"
	desc = "深浅两色的棋子隔河相对，等待棋手落座。"

/obj/structure/board_game_table/go
	name = "围棋盘"
	desc = "棋盘上纵横交错，边上放着两罐黑白棋子。"
	icon_state = "go_board"
	game_kind = "go"

/obj/structure/board_game_table/Initialize(mapload)
	. = ..()
	game = new(src)

/obj/structure/board_game_table/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(game)
	return ..()

/obj/structure/board_game_table/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("空手点击入座或旁观。关窗仍保留座位，离开两格以外或看不见棋盘算离席。最后一名真人棋手离席后清桌，空桌可右键收起。")

/obj/structure/board_game_table/attack_hand(mob/user)
	ui_interact(user)
	return TRUE

/obj/structure/board_game_table/attack_ghost(mob/dead/observer/user)
	if(!near_board(user))
		return ..()
	ui_interact(user)
	return TRUE

/obj/structure/board_game_table/attack_right(mob/user, params)
	if(!isliving(user) || !user.canUseTopic(src, be_close = TRUE))
		return FALSE
	if(game.stage != "lobby" || game.human_count())
		to_chat(user, span_warning("等双方都离席再收起棋盘。"))
		return TRUE
	var/obj/item/board_game_box/box = locate() in src
	if(!box)
		return FALSE
	box.forceMove(get_turf(src))
	user.put_in_hands(box)
	user.visible_message(span_notice("[user]收起了[name]。"), span_notice("我把棋子和棋盘收回了盒中。"))
	qdel(src)
	return TRUE
