/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic
	name = "嗜血魔弓"
	desc = "弓背上生着两道凹痕。握紧弓柄，一缕淡蓝的光便沿着脉搏攀上弓弦。"
	// 弓身沿用守望者的黑角长弓，拉弦帧把箭尾和弦扣画在同一张 64 像素图上。
	icon = 'modular_z121/weapons/magic_bow.dmi'
	icon_state = "z121_magic_bow"
	heavy_bow = FALSE
	damfactor = 1
	accfactor = 1
	force = 10
	force_wielded = 10
	slot_flags = ITEM_SLOT_BACK | ITEM_SLOT_HIP
	possible_item_intents = list(/datum/intent/shoot/bow/z121_magic, /datum/intent/arc/bow/z121_magic, INTENT_GENERIC)
	mag_type = /obj/item/ammo_box/magazine/internal/shot/bow/z121_magic
	var/const/shot_cost = 15
	var/draw_fatigue_timer
	var/datum/weakref/draw_intent_ref
	var/mob/living/hand_holder
	var/datum/action/z121_magic_bow_adjust/adjustment

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/Initialize(mapload)
	gripped_intents = possible_item_intents
	. = ..()
	adjustment = new(src)
	last_magic_shot = world.time

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/Destroy()
	set_hand_holder(null)
	clear_magic_arrow()
	QDEL_NULL(adjustment)
	QDEL_NULL(void_anchor)
	return ..()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/examine(mob/user)
	. = ..()
	. += span_info("空出另一只手，点击活动手中的弓或使用「切换握法」即可双手持弓。魔弓宿主可以拉弦凝箭，每射出一支魔箭消耗 [shot_cost] 点精力。手持时使用「魔弓调整」查看猎杀记录、装配特性。")

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/update_icon()
	. = ..()
	if(chambered)
		cut_overlays()
		icon_state = "z121_magic_bow_drawn"
		var/mob/holder = loc
		if(ismob(holder))
			holder.update_inv_hands()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/getonmobprop(tag)
	if(tag == "wielded")
		return list("shrink" = 0.6, "sx" = 0, "sy" = -4, "nx" = 0, "ny" = 3, "wx" = -6, "wy" = 0, "ex" = 6, "ey" = 0, "nturn" = -45, "sturn" = 135, "wturn" = -135, "eturn" = 45, "northabove" = 0, "southabove" = 1, "eastabove" = 1, "westabove" = 1)
	return ..()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	// 单手携带时也可直接用空着的副手拉弦，此时采用同一瞄准姿势。
	if(tag == "gen" && chambered)
		return ..("wielded", getonmobprop("wielded"), behind, mirrored, used_index)
	return ..()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/authorized(mob/living/user)
	return !QDELETED(user) && loc == user && user.is_holding(src) && HAS_TRAIT(user, TRAIT_Z121_MAGIC_BOW_HOST)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/set_hand_holder(mob/living/new_holder)
	if(hand_holder == new_holder)
		return
	if(hand_holder)
		UnregisterSignal(hand_holder, list(COMSIG_ATOM_EXITED, SIGNAL_ADDTRAIT(TRAIT_Z121_MAGIC_BOW_HOST), SIGNAL_REMOVETRAIT(TRAIT_Z121_MAGIC_BOW_HOST)))
		revoke_access()
	hand_holder = new_holder
	if(hand_holder)
		RegisterSignal(hand_holder, COMSIG_ATOM_EXITED, PROC_REF(holder_exited))
		RegisterSignal(hand_holder, list(SIGNAL_ADDTRAIT(TRAIT_Z121_MAGIC_BOW_HOST), SIGNAL_REMOVETRAIT(TRAIT_Z121_MAGIC_BOW_HOST)), PROC_REF(sync_access))
		sync_access()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/holder_exited(mob/living/source, atom/movable/gone)
	SIGNAL_HANDLER
	if(gone == src)
		set_hand_holder(null)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/sync_access()
	SIGNAL_HANDLER
	if(authorized(hand_holder))
		adjustment.Grant(hand_holder)
		update_unlocks()
	else
		revoke_access()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/revoke_access()
	if(draw_fatigue_timer && hand_holder?.get_active_held_item() == src)
		hand_holder.stop_attack()
	clear_magic_arrow()
	close_panel()
	if(adjustment?.owner)
		adjustment.Remove(adjustment.owner)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	set_hand_holder(slot == ITEM_SLOT_HANDS && isliving(user) && user.is_holding(src) ? user : null)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/dropped(mob/user, silent = FALSE)
	set_hand_holder(null)
	return ..()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/attack_self(mob/living/user)
	if(!iscarbon(user) || user.incapacitated() || user.get_active_held_item() != src)
		return
	clear_magic_arrow()
	if(wielded)
		ungrip(user)
	else
		wield(user)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/rmb_self(mob/user)
	attack_self(user)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/pre_attack(atom/target, mob/living/user, params)
	if(istype(target, /obj/item/quiver))
		to_chat(user, span_warning("弓弦只能凝聚魔箭。"))
		return TRUE
	if(..())
		return TRUE
	if(user.used_intent.tranged && (isturf(target) || isturf(target.loc)))
		afterattack(target, user, target == user, params)
		return TRUE
	return FALSE

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/attackby(obj/item/item, mob/user, params)
	if(istype(item, /obj/item/ammo_casing) || istype(item, /obj/item/ammo_box) || istype(item, /obj/item/quiver))
		to_chat(user, span_warning("弓弦只能凝聚魔箭。"))
		return TRUE
	return ..()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/nock_magic_arrow(mob/living/user)
	if(!authorized(user) || user.get_active_held_item() != src)
		to_chat(user, span_warning("弓弦没有回应，只有魔弓宿主能拉开它。"))
		return FALSE
	if(user.energy < shot_cost)
		to_chat(user, span_warning("凝聚魔箭需要 [shot_cost] 点精力。"))
		return FALSE
	if(!chambered)
		chambered = new /obj/item/ammo_casing/caseless/rogue/arrow/magic(src)
		magazine.stored_ammo += chambered
		playsound(src, load_sound, 50, TRUE)
		update_icon()
	return TRUE

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/clear_magic_arrow()
	stop_draw_fatigue()
	if(!magazine || !chambered)
		return
	magazine.stored_ammo -= chambered
	QDEL_NULL(chambered)
	update_icon()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/process_chamber(empty_chamber = TRUE, from_firing = TRUE, chamber_next_round = TRUE)
	clear_magic_arrow()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/process_fire(atom/target, mob/living/user, message = TRUE, params = null, zone_override = "", bonus_spread = 0)
	if(!authorized(user) || !user.client || user.get_active_held_item() != src || !istype(chambered, /obj/item/ammo_casing/caseless/rogue/arrow/magic))
		return FALSE
	if(user.energy < shot_cost)
		to_chat(user, span_warning("我的精力不足 [shot_cost] 点，弦上的光散去了。"))
		clear_magic_arrow()
		return FALSE
	var/obj/projectile/bullet/z121_magic_arrow/arrow = chambered.BB
	if(!istype(arrow))
		return FALSE
	arrow.configure_drawn_shot(src, user)
	var/advance_blade = arrow.has_aspect(/datum/z121_bow_aspect/monster)
	var/advance_phase = arrow.has_aspect(/datum/z121_bow_aspect/primal)
	. = ..()
	if(!.)
		// 父类可能已经取出弹药并修正伤害，下一次拉弓重新凝箭。
		clear_magic_arrow()
		return
	last_magic_shot = world.time
	if(advance_blade)
		blade_cycle = (blade_cycle + 1) % 3
	if(advance_phase)
		primal_cycle = (primal_cycle + 1) % 3
	user.energy = max(0, user.energy - shot_cost)
	if(!user.energy && user.m_intent == MOVE_INTENT_RUN)
		user.toggle_rogmove_intent(MOVE_INTENT_WALK)
	user.update_energy_hud()

// 原版疲劳接口同时扣除能量；魔弓按原版满弓节奏单独结算耐力。
/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/start_draw_fatigue(datum/intent/draw_intent)
	stop_draw_fatigue()
	draw_intent_ref = WEAKREF(draw_intent)
	draw_origin = get_turf(hand_holder)
	if(draw_origin)
		RegisterSignal(draw_origin, COMSIG_ATOM_EXITED, PROC_REF(draw_tile_exited))
	draw_time_factor = (locate(/datum/z121_bow_aspect/beast) in aspect_slots) ? 0.85 : 1
	if(hand_holder)
		RegisterSignal(hand_holder, COMSIG_MOVABLE_MOVED, PROC_REF(drawer_moved))
	// 取消拉弓或力竭时会在回调内停止计时器，必须允许删除正在执行的循环。
	// 否则删除失败后编号仍被清空，遗留循环会在下次拉弓时叠加扣除耐力。
	draw_fatigue_timer = addtimer(CALLBACK(src, PROC_REF(process_draw_fatigue)), SSmousecharge.wait, TIMER_LOOP | TIMER_STOPPABLE | TIMER_DELETE_ME)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/stop_draw_fatigue()
	if(draw_fatigue_timer)
		deltimer(draw_fatigue_timer)
		draw_fatigue_timer = null
	if(draw_intent_ref && hand_holder)
		UnregisterSignal(hand_holder, COMSIG_MOVABLE_MOVED)
	clear_draw_origin()
	draw_time_factor = 1
	draw_intent_ref = null

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/process_draw_fatigue()
	var/datum/intent/draw_intent = draw_intent_ref?.resolve()
	var/mob/living/user = draw_intent?.mastermob
	if(QDELETED(user) || !user.client?.charging || user.used_intent != draw_intent || user.get_active_held_item() != src || !chambered)
		clear_magic_arrow()
		return
	// 与普通弓一致，只在蓄力完成后持续消耗耐力，未满弓时不收费。
	if(!user.client.doneset || HAS_TRAIT(user, TRAIT_INFINITE_STAMINA))
		return
	var/datum/intent/bow_template = istype(draw_intent, /datum/intent/arc/bow) ? /datum/intent/arc/bow : /datum/intent/shoot/bow
	var/added = initial(bow_template.chargedrain)
	if(HAS_TRAIT(user, TRAIT_FORTITUDE))
		added *= 0.7
	if(user.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX && added >= 1)
		added = round(added * 1.5, 1)
	var/previous_stamina = user.stamina
	user.stamina = CLAMP(user.stamina + added, 0, user.max_stamina)
	user.adjust_nutrition(-user.stamina_nutrition_mod(added))
	// 保留普通疲劳的阶段提示，实际力竭处理仍交给原版接口。
	if(ishuman(user) && user.mind)
		var/mob/living/carbon/human/human_user = user
		var/fatigue_text
		var/y_offset
		var/stamratio = user.stamina / user.max_stamina
		var/previous_ratio = previous_stamina / user.max_stamina
		if(stamratio >= 0.25 && previous_ratio < 0.25)
			fatigue_text = "<font color = '#a8af9b'>气喘吁吁</font>"
			y_offset = BALLOON_Y_OFFSET_TIER1
		if(stamratio >= 0.5 && previous_ratio < 0.5)
			fatigue_text = "<font color = '#d4d36c'>体力不支</font>"
			y_offset = BALLOON_Y_OFFSET_TIER2
		if(stamratio >= 0.75 && previous_ratio < 0.75)
			fatigue_text = "<font color = '#a8665a'>疲惫不堪</font>"
			y_offset = BALLOON_Y_OFFSET_TIER3
		if(fatigue_text)
			if(!HAS_TRAIT(human_user, TRAIT_DECEIVING_MEEKNESS))
				human_user.filtered_balloon_alert(TRAIT_COMBAT_AWARE, fatigue_text, 20, y_offset)
			else if(prob(10))
				human_user.filtered_balloon_alert(TRAIT_COMBAT_AWARE, "<i>累了……？</i>", 20, y_offset)
	// 传入零只刷新耐力界面、恢复延迟并处理力竭，不会扣除能量。
	if(!user.stamina_add(0))
		user.stop_attack()
		clear_magic_arrow()

/datum/intent/shoot/bow/z121_magic
	chargedrain = 0
	releasedrain = 0
	misscost = 0

/datum/intent/shoot/bow/z121_magic/get_chargetime()
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = masteritem
	return ..() * (istype(bow) ? bow.draw_time_factor : 1)

/datum/intent/shoot/bow/z121_magic/on_charge_start()
	. = ..()
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = masteritem
	if(istype(bow))
		bow.start_draw_fatigue(src)

/datum/intent/shoot/bow/z121_magic/can_charge(atom/clicked_object)
	if(!clicked_object)
		clicked_object = mastermob?.client?.tcompare
	if(clicked_object == masteritem || istype(clicked_object, /atom/movable/screen))
		return FALSE
	if(!..(clicked_object))
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = masteritem
	return istype(bow) && bow.nock_magic_arrow(mastermob)

/datum/intent/arc/bow/z121_magic
	chargedrain = 0
	releasedrain = 0
	misscost = 0

/datum/intent/arc/bow/z121_magic/get_chargetime()
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = masteritem
	return ..() * (istype(bow) ? bow.draw_time_factor : 1)

/datum/intent/arc/bow/z121_magic/on_charge_start()
	. = ..()
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = masteritem
	if(istype(bow))
		bow.start_draw_fatigue(src)

/datum/intent/arc/bow/z121_magic/can_charge(atom/clicked_object)
	if(!clicked_object)
		clicked_object = mastermob?.client?.tcompare
	if(clicked_object == masteritem || istype(clicked_object, /atom/movable/screen))
		return FALSE
	if(!..(clicked_object))
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = masteritem
	return istype(bow) && bow.nock_magic_arrow(mastermob)

// 禁止任何装填入口把实体弹药放进箭仓。凝箭由弓本身管理。
/obj/item/ammo_box/magazine/internal/shot/bow/z121_magic/give_round(obj/item/ammo_casing/round, replace_spent = 0)
	return FALSE

/obj/item/ammo_casing/caseless/rogue/arrow/magic
	name = "魔箭"
	desc = "一束淡蓝色的光凝成了箭的形状。"
	icon = 'modular_z121/weapons/magic_arrow.dmi'
	icon_state = "magic_arrow"
	projectile_type = /obj/projectile/bullet/z121_magic_arrow

/obj/item/ammo_casing/caseless/rogue/arrow/magic/Destroy()
	QDEL_NULL(BB)
	return ..()

/obj/item/ammo_casing/caseless/rogue/arrow/magic/ready_proj(atom/target, mob/living/user, quiet, zone_override = "", atom/fired_from)
	. = ..()
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = fired_from
	var/obj/projectile/bullet/z121_magic_arrow/arrow = BB
	if(istype(bow) && istype(arrow))
		arrow.prepare_hunt(bow, user)

// 使用不可回收的投射物，命中、格挡与射程终点均不会生成实体箭。
/obj/projectile/bullet/z121_magic_arrow
	name = "魔箭"
	icon = 'modular_z121/weapons/magic_arrow.dmi'
	icon_state = "magic_arrow_flight"
	embedchance = 0
	woundclass = BCLASS_PIERCE
	range = 15
	speed = 0.4
	hitsound = 'sound/combat/hits/hi_arrow2.ogg'
	hitsound_wall = null
	impact_effect_type = null

/obj/projectile/bullet/z121_magic_arrow/Initialize(mapload)
	. = ..()
	var/obj/projectile/iron = /obj/projectile/bullet/reusable/arrow/iron
	damage = initial(iron.damage)
	armor_penetration = initial(iron.armor_penetration)
	accuracy = initial(iron.accuracy)
	npc_simple_damage_mult = initial(iron.npc_simple_damage_mult)
