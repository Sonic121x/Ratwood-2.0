/obj/item/construct_skill_core/proc/can_continue_installation(mob/living/user, mob/living/carbon/human/target) // 自定义修改：安装者须仍能操作手中的拓展器并触及构装体，兼容自行安装
	if(QDELETED(user) || QDELETED(target) || !target.construct || user.incapacitated() || user.get_active_held_item() != src)
		return FALSE
	return user == target || user.CanReach(target)
