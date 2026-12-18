// 骰局监听玩家删除信号。骰袋被销毁时一并删除对局，让 datum 清除所有玩家监听。
/obj/item/storage/pill_bottle/dice/bakers_dozen/Destroy()
	QDEL_NULL(active_game)
	return ..()

/obj/item/storage/pill_bottle/dice/dice_poker/Destroy()
	QDEL_NULL(active_game)
	return ..()

/obj/item/storage/pill_bottle/dice/dice_war/Destroy()
	QDEL_NULL(active_game)
	return ..()

/obj/item/storage/pill_bottle/dice/dwarven/Destroy()
	QDEL_NULL(active_game)
	return ..()

/obj/item/storage/pill_bottle/dice/farkle/Destroy()
	QDEL_NULL(active_game)
	return ..()

/obj/item/storage/pill_bottle/dice/liars_dice/Destroy()
	QDEL_NULL(active_game)
	return ..()

/obj/item/storage/pill_bottle/dice/threes_away/Destroy()
	QDEL_NULL(active_game)
	return ..()

// 等待动画或输入期间，骰袋和当前玩家都可能已被删除。
/datum/farkle_game/proc/roll_is_current(mob/living/active, expected_turn_token)
	return !QDELETED(src) && !QDELETED(game_bag) && !QDELETED(active) && expected_turn_token == turn_token && current_player == active
