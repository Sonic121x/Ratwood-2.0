// 到期后保留绝对时间，只有完整重置才再次允许触发永生锁血。
/datum/z121_lich_controller
	var/lock_until = 0
	var/lock_warned = FALSE
	var/first_judgment_due = 0
	var/mutable_appearance/immortal_ward
	var/mutable_appearance/bone_ward
	var/bone_layers = 0
	var/bone_until = 0
	var/next_bone_ward = 0
	var/list/incoming_hits = list()
	var/silver_source = FALSE

// 参战记录在离场、断线、死亡和重置时销毁，拒近不会遗留玩家引用。
/datum/z121_lich_participant
	var/next_rejection = 0

/datum/z121_lich_controller/proc/accelerate_defenses()
	next_bone_ward = accelerate_deadline(next_bone_ward)
	for(var/mob/living/player as anything in participants)
		var/datum/z121_lich_participant/entry = participants[player]
		entry.next_rejection = accelerate_deadline(entry.next_rejection)

/datum/z121_lich_controller/proc/react_to_melee(mob/living/player)
	if(!battle_open() || !valid_player(player))
		return
	note_melee_hit(player)
	var/datum/z121_lich_participant/entry = participants[player]
	if(!entry || world.time < entry.next_rejection)
		return
	entry.next_rejection = world.time + attack_delay(3 SECONDS)
	to_chat(player, span_warning("拒近！一只骨掌从大巫妖身侧探出，猛地向我推来！"))
	var/obj/effect/z121_lich_fx/palm = lich_fx(get_turf(player), "reject", 32, 4)
	palm.setDir(get_dir(boss, player))
	push_away(player, get_turf(boss))

/datum/z121_lich_controller/proc/locked()
	return world.time < lock_until

/datum/z121_lich_controller/proc/fits_before_judgment(duration)
	return !first_judgment_due || world.time + duration <= first_judgment_due

/datum/z121_lich_controller/proc/start_immortality()
	if(lock_until)
		return
	phase = 4
	record_final_phase()
	lock_final_reinforcements()
	lock_until = world.time + immortal_duration
	first_judgment_due = lock_until - judgment_duration
	incoming_hits.Cut()
	remove_bone_ward(FALSE)
	immortal_ward = z121_lich_overlay("immortal", FALSE)
	boss.add_overlay(immortal_ward)
	// 精确唤醒独立于 SSfastprocess 的轮询间隔。回调只检查当前遭遇的截止时间。
	addtimer(CALLBACK(src, PROC_REF(process)), first_judgment_due - world.time, TIMER_DELETE_ME)
	addtimer(CALLBACK(src, PROC_REF(update_defenses)), immortal_duration - 5 SECONDS, TIMER_DELETE_ME)
	addtimer(CALLBACK(src, PROC_REF(update_defenses)), immortal_duration, TIMER_DELETE_ME)

/datum/z121_lich_controller/proc/remove_immortal_ward()
	if(immortal_ward)
		boss.cut_overlay(immortal_ward)
		immortal_ward = null

/datum/z121_lich_controller/proc/update_defenses()
	if(bone_ward && world.time >= bone_until)
		remove_bone_ward(TRUE)
	if(!immortal_ward)
		return
	if(!locked())
		remove_immortal_ward()
		var/turf/tile = get_turf(boss)
		lich_fx(tile, "shatter", 64, 6, FALSE)
		playsound(tile, 'sound/magic/antimagic.ogg', 75, TRUE)
		announce(span_boldwarning("永生法阵破碎！大巫妖再次可以受到伤害！"))
	else if(!lock_warned && world.time >= lock_until - 5 SECONDS)
		lock_warned = TRUE
		boss.cut_overlay(immortal_ward)
		immortal_ward = z121_lich_overlay("cracking", FALSE)
		boss.add_overlay(immortal_ward)
		announce(span_boldwarning("大巫妖周身的不朽法阵开始崩裂，永生之力即将消散！"))

/datum/z121_lich_controller/proc/reset_defenses()
	remove_immortal_ward()
	remove_bone_ward(FALSE)
	lock_until = 0
	lock_warned = FALSE
	first_judgment_due = 0
	next_bone_ward = 0
	silver_source = FALSE
	incoming_hits.Cut()

// 贴图从左上开始，左右交替向下叠放。碎片只从实际消耗的肋骨处飞出。
/datum/z121_lich_controller/proc/break_bones(remaining)
	for(var/i in remaining + 1 to bone_layers)
		var/obj/effect/z121_lich_fx/piece = lich_fx(get_turf(boss), "fragments", 32, 4)
		if(piece)
			piece.pixel_x = i % 2 ? -20 : 20
			piece.pixel_y = 11 - round((i - 1) / 2) * 12
	bone_layers = remaining

/datum/z121_lich_controller/proc/remove_bone_ward(shatter)
	if(shatter && bone_layers)
		break_bones(0)
	else
		bone_layers = 0
	bone_until = 0
	if(!bone_ward)
		return
	boss.cut_overlay(bone_ward)
	bone_ward = null
	if(shatter)
		boss.visible_message(span_warning("大巫妖周身的骸骨壁垒碎裂了！"))

/datum/z121_lich_controller/proc/absorb_bones(amount)
	if(amount <= 0 || !bone_ward || world.time >= bone_until)
		return amount
	// 每笔正伤独立消耗层数。即使仅剩一层，白银攻击也会被完整吸收。
	var/remaining = bone_layers - (silver_source ? 2 : 1)
	if(remaining <= 0)
		remove_bone_ward(TRUE)
	else
		break_bones(remaining)
		refresh_bone_ward()
	return 0

/datum/z121_lich_controller/proc/refresh_bone_ward()
	if(bone_ward)
		boss.cut_overlay(bone_ward)
	bone_ward = z121_lich_overlay("shield[bone_layers]", raging)
	boss.add_overlay(bone_ward)

// 按受击时刻合并同拍的多段伤害。使用防御结算后、分身分摊前的来袭量，触发的这一击不被吸收。
/datum/z121_lich_controller/proc/charge_bones(amount)
	if(locked() || world.time < next_bone_ward || amount <= 0)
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
	bone_layers = 6
	bone_until = world.time + 6 SECONDS
	next_bone_ward = world.time + attack_delay(20 SECONDS)
	refresh_bone_ward()
	announce(span_warning("骸骨壁垒！六层骨盾护住了大巫妖，白银一击能击碎两层！"))

// 银弹有独立弹型。可回收投射物优先使用实际弹药，其次读取弹药类型的初始材质。
/proc/z121_lich_silver_projectile(obj/projectile/shot)
	if(istype(shot, /obj/projectile/bullet/firearm/lead/silver) || shot.dropped?.is_silver)
		return TRUE
	var/obj/item/ammo = shot.ammo_type
	return ispath(ammo, /obj/item) && initial(ammo.is_silver)
