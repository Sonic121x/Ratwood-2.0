// 到期后保留绝对时间，只有完整重置才再次允许触发永生锁血。
/datum/z121_lich_controller
	var/lock_until = 0
	var/lock_warned = FALSE
	var/first_judgment_due = 0
	var/weak_until = 0
	var/mutable_appearance/immortal_ward
	var/obj/effect/spell_rune_under/immortal_rune
	var/mutable_appearance/bone_ward
	var/bone_capacity = 0
	var/bone_until = 0
	var/next_bone_ward = 0
	var/list/incoming_hits = list()
	var/silver_source = FALSE

/datum/z121_lich_controller/proc/locked()
	return world.time < lock_until

/datum/z121_lich_controller/proc/weakened()
	if(world.time < weak_until)
		return TRUE
	// 解锁与末轮结算可能在同一拍。先于本体行动的幻身也不能在这个间隙补血。
	return istype(pending, /datum/z121_lich_cast/judgment) && pending.wave == pending.waves && world.time >= pending.due

/datum/z121_lich_controller/proc/fits_before_judgment(duration)
	return !first_judgment_due || world.time + duration <= first_judgment_due

/datum/z121_lich_controller/proc/start_immortality()
	if(lock_until)
		return
	phase = 4
	lock_until = world.time + immortal_duration
	first_judgment_due = lock_until - judgment_duration
	incoming_hits.Cut()
	remove_bone_ward(FALSE)
	immortal_ward = mutable_appearance('icons/effects/effects.dmi', "m_shield")
	immortal_ward.color = "#ffda64"
	boss.add_overlay(immortal_ward)
	immortal_rune = new(null, boss, GLOW_COLOR_ZIZO)
	boss.vis_contents += immortal_rune
	animate(immortal_rune, transform = turn(matrix(), 120), time = 1 SECONDS, loop = -1)
	animate(transform = turn(matrix(), 240), time = 1 SECONDS)
	animate(transform = matrix(), time = 1 SECONDS)
	// 精确唤醒独立于 SSfastprocess 的轮询间隔。回调只检查当前遭遇的截止时间。
	addtimer(CALLBACK(src, PROC_REF(process)), first_judgment_due - world.time, TIMER_DELETE_ME)
	addtimer(CALLBACK(src, PROC_REF(update_defenses)), immortal_duration - 5 SECONDS, TIMER_DELETE_ME)
	addtimer(CALLBACK(src, PROC_REF(update_defenses)), immortal_duration, TIMER_DELETE_ME)

/datum/z121_lich_controller/proc/remove_immortal_ward()
	if(immortal_ward)
		boss.cut_overlay(immortal_ward)
		immortal_ward = null
	QDEL_NULL(immortal_rune)

/datum/z121_lich_controller/proc/update_defenses()
	if(bone_ward && world.time >= bone_until)
		remove_bone_ward(TRUE)
	if(!immortal_ward)
		return
	if(!locked())
		remove_immortal_ward()
		var/turf/tile = get_turf(boss)
		track_effect(new /obj/effect/temp_visual/zizo_crack/z121_lich(tile))
		track_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(tile))
		playsound(tile, 'sound/magic/antimagic.ogg', 75, TRUE)
		announce(span_boldwarning("永生法阵破碎！大巫妖再次可以受到伤害！"))
	else if(!lock_warned && world.time >= lock_until - 5 SECONDS)
		lock_warned = TRUE
		announce(span_boldwarning("大巫妖周身的不朽法阵开始崩裂，永生之力即将消散！"))

/datum/z121_lich_controller/proc/reset_defenses()
	remove_immortal_ward()
	remove_bone_ward(FALSE)
	lock_until = 0
	lock_warned = FALSE
	first_judgment_due = 0
	weak_until = 0
	next_bone_ward = 0
	silver_source = FALSE
	incoming_hits.Cut()

/datum/z121_lich_controller/proc/remove_bone_ward(shatter)
	bone_capacity = 0
	bone_until = 0
	if(!bone_ward)
		return
	boss.cut_overlay(bone_ward)
	bone_ward = null
	if(shatter)
		track_effect(new /obj/effect/temp_visual/zizo_crack/z121_lich(get_turf(boss)))
		boss.visible_message(span_warning("大巫妖周身的骸骨壁垒碎裂了！"))

/datum/z121_lich_controller/proc/absorb_bones(amount)
	if(!bone_ward || world.time >= bone_until)
		return amount
	var/cost = silver_source ? 2 : 1
	var/absorbed = min(amount, bone_capacity / cost)
	bone_capacity -= absorbed * cost
	if(bone_capacity <= 0)
		remove_bone_ward(TRUE)
	return amount - absorbed

// 按受击时刻合并同拍的多段伤害。使用防御结算后、分身分摊前的来袭量，触发的这一击不被吸收。
/datum/z121_lich_controller/proc/charge_bones(amount)
	if(locked() || weakened() || world.time < next_bone_ward || amount <= 0)
		return
	var/key = "[world.time]"
	incoming_hits[key] += amount
	var/total = 0
	for(var/stamp in incoming_hits.Copy())
		if(text2num(stamp) < world.time - 3 SECONDS)
			incoming_hits -= stamp
		else
			total += incoming_hits[stamp]
	if(total < 240)
		return
	incoming_hits.Cut()
	bone_capacity = 350
	bone_until = world.time + 6 SECONDS
	next_bone_ward = world.time + 22 SECONDS
	bone_ward = mutable_appearance('icons/effects/effects.dmi', "m_shield")
	bone_ward.color = "#eae1cb"
	boss.add_overlay(bone_ward)
	track_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(get_turf(boss)))
	announce(span_warning("骸骨壁垒！白银能更快击碎大巫妖的骨盾！"))

// 银弹有独立弹型。可回收投射物优先使用实际弹药，其次读取弹药类型的初始材质。
/proc/z121_lich_silver_projectile(obj/projectile/shot)
	if(istype(shot, /obj/projectile/bullet/firearm/lead/silver) || shot.dropped?.is_silver)
		return TRUE
	var/obj/item/ammo = shot.ammo_type
	return ispath(ammo, /obj/item) && initial(ammo.is_silver)
