// 这两顶帽子的 MiddleClick 在父级返回后还会翻转 hides_ears 并写回 flags_inv。
// 按当前佩戴状态提前刷新到同一结果，返回旧值供调用方翻转，避免误藏冠羽。
/obj/item/clothing/head/roguetown/proc/toggle_avali_hat_ears(mob/user)
	var/was_hidden = !!(flags_inv & HIDEEARS)
	flags_inv = was_hidden ? NONE : HIDEEARS
	persist_inv_flags(HIDE_HEADTOP|SHOWHORNS)
	user.update_inv_head()
	to_chat(user, was_hidden ? span_info("我将四耳从[src]下面露出来。") : span_info("我将四耳藏在[src]下面。"))
	return was_hidden

/obj/item/clothing/head/roguetown/eaststrawhat/cycle_headtop(mob/user)
	if(!is_species(user, /datum/species/avali))
		return ..()
	hides_ears = toggle_avali_hat_ears(user)

/obj/item/clothing/head/roguetown/expmagichat/cycle_headtop(mob/user)
	if(!is_species(user, /datum/species/avali))
		return ..()
	hides_ears = toggle_avali_hat_ears(user)
