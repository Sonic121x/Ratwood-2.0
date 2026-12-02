// 实际属性包含显示值与溢出缓冲；回收直接结算总量，避免旧缓冲再次放大变化。
/proc/z121_stat_fields(stat)
	switch(stat)
		if(STATKEY_STR)
			return list("STASTR", "BUFSTR")
		if(STATKEY_PER)
			return list("STAPER", "BUFPER")
		if(STATKEY_INT)
			return list("STAINT", "BUFINT")
		if(STATKEY_CON)
			return list("STACON", "BUFCON")
		if(STATKEY_WIL)
			return list("STAWIL", "BUFEND")
		if(STATKEY_SPD)
			return list("STASPD", "BUFSPE")
		if(STATKEY_LCK)
			return list("STALUC", "BUFLUC")

/proc/z121_stat_total(mob/living/holder, stat)
	var/list/fields = z121_stat_fields(stat)
	return fields ? holder.vars[fields[1]] + holder.vars[fields[2]] : 0

/proc/z121_stat_delta(mob/living/holder, stat, amount)
	var/list/fields = z121_stat_fields(stat)
	if(!fields || !amount)
		return
	var/total = holder.vars[fields[1]] + holder.vars[fields[2]] + amount
	holder.vars[fields[1]] = clamp(total, 1, 20)
	holder.vars[fields[2]] = total - holder.vars[fields[1]]
	if(stat == STATKEY_PER)
		holder.see_override = initial(holder.see_invisible) + (holder.STAPER / 3.25)
		holder.update_sight()
		holder.update_fov_angles()
	if(stat == STATKEY_SPD)
		holder.update_move_intent_slowdown()

// 已有溢出时只改变一次总量。零值撤销和已有来源仍交给原过程处理。
/mob/living/change_stat(stat, amt, index)
	if(amt && (!index || !statindex[index]))
		var/list/fields = z121_stat_fields(stat)
		if(fields && vars[fields[2]])
			if(index)
				statindex[index] = list("stat" = stat, "amt" = amt)
			z121_stat_delta(src, stat, amt)
			return
	return ..()

// 帽子的原卸装过程保留提示；用零值撤销穿戴时登记的那一笔智力。
/obj/item/clothing/head/roguetown/wizhat/gen/wise/dropped(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/wearer = user
		if(wearer.head == src)
			wearer.change_stat(STATKEY_INT, 0, "wisehat")

