// 越世者·齐佐骑士：沿用原版 deranged_knight/zizo 的真正任务子类。
// 只在本子类上挂接委托所需的容器、贡献与清理逻辑，不修改原版骑士。

/proc/chrono_zizo_record_hit(mob/living/owner, mob/living/user)
	if(!owner || !user)
		return
	if(istype(owner, /mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission))
		var/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/K = owner
		K.record_contribution(user)

/obj/item/bodypart/chest/chrono_zizo/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	chrono_zizo_record_hit(owner, user)
	return ..()

/obj/item/bodypart/head/chrono_zizo/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	chrono_zizo_record_hit(owner, user)
	return ..()

/obj/item/bodypart/l_arm/chrono_zizo/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	chrono_zizo_record_hit(owner, user)
	return ..()

/obj/item/bodypart/r_arm/chrono_zizo/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	chrono_zizo_record_hit(owner, user)
	return ..()

/obj/item/bodypart/l_leg/chrono_zizo/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	chrono_zizo_record_hit(owner, user)
	return ..()

/obj/item/bodypart/r_leg/chrono_zizo/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	chrono_zizo_record_hit(owner, user)
	return ..()

/obj/effect/decal/remains/human/chrono_zizo
	name = "越世者·齐佐骑士的残骸"
	desc = "阿凡泰因甲片与碎骨塌在一起，身首早已不全。只有那柄受诅的阿凡泰因长剑还留在残骸旁。"

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission
	name = "越世者·齐佐骑士"
	desc = "披着阿凡泰因重甲的齐佐骑士。他相信唯有重甲与结伴同行，才能护住跨越裂隙的教诲。"
	mode = NPC_AI_OFF
	bodyparts = list(
		/obj/item/bodypart/chest/chrono_zizo,
		/obj/item/bodypart/head/chrono_zizo,
		/obj/item/bodypart/l_arm/chrono_zizo,
		/obj/item/bodypart/r_arm/chrono_zizo,
		/obj/item/bodypart/l_leg/chrono_zizo,
		/obj/item/bodypart/r_leg/chrono_zizo
	)

	var/datum/chrono_case/hunt_owner
	var/mob/living/hunt_prey
	var/list/contributors = list()
	var/obj/item/rogueweapon/sword/long/zizo/bound_blade
	var/gear_ready = FALSE
	var/gear_retries = 0
	var/commission_started = FALSE
	var/death_pending = FALSE
	var/death_resolved = FALSE
	var/beheaded = FALSE
	var/setup_timer_id = 0
	var/death_timer_id = 0

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/relay_attackers)
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_was_attacked))
	var/obj/item/bodypart/head/head = get_bodypart(BODY_ZONE_HEAD)
	if(head)
		RegisterSignal(head, COMSIG_MOB_DISMEMBER, PROC_REF(handle_drop_limb), override = TRUE)
	addtimer(CALLBACK(src, PROC_REF(commission_after_creation)), 1 SECONDS)
	return .

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/Destroy()
	if(setup_timer_id)
		deltimer(setup_timer_id)
		setup_timer_id = 0
	if(death_timer_id)
		deltimer(death_timer_id)
		death_timer_id = 0
	UnregisterSignal(src, COMSIG_ATOM_WAS_ATTACKED)
	hunt_owner = null
	hunt_prey = null
	bound_blade = null
	contributors.Cut()
	return ..()

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/Life()
	if(!commission_started && !QDELETED(src) && isturf(loc) && hunt_owner && hunt_prey)
		begin_commission()
	return ..()

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/prepare_commission(datum/component/chronomancy/C)
	return TRUE

// 原版 after_creation 会经自己的 1 秒回调完成初始化；这里再晚一拍只做任务侧挂接。
/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/commission_after_creation()
	setup_timer_id = 0
	if(QDELETED(src))
		return
	name = "越世者·齐佐骑士"
	real_name = name
	capture_commission_blade()
	if(!gear_ready && gear_retries < 5)
		gear_retries++
		setup_timer_id = addtimer(CALLBACK(src, PROC_REF(commission_after_creation)), 1 SECONDS)

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/capture_commission_blade()
	if(bound_blade && !QDELETED(bound_blade))
		gear_ready = TRUE
		return bound_blade
	for(var/obj/item/I in get_equipped_items(TRUE) + held_items + contents)
		if(I.type == /obj/item/rogueweapon/sword/long/zizo)
			bound_blade = I
			gear_ready = TRUE
			return bound_blade
	return null

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/begin_commission()
	if(QDELETED(src) || stat == DEAD || commission_started || !isturf(loc))
		return
	if(!hunt_owner || !hunt_prey || QDELETED(hunt_prey))
		return
	commission_started = TRUE
	capture_commission_blade()
	add_enemy(hunt_prey)
	mode = NPC_AI_IDLE
	retaliate(hunt_prey)
	target = hunt_prey
	mode = NPC_AI_HUNT
	aggressive = TRUE
	wander = TRUE
	face_atom(hunt_prey)
	visible_message(span_danger("[src]缓缓抬起头，覆面重甲后传出声音：「把教诲带回过去……你们拦不住朝圣。」"))

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/should_target(mob/living/L)
	if(!L)
		return FALSE
	if(L == hunt_prey && !QDELETED(L) && L.stat == CONSCIOUS)
		return TRUE
	return ..()

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/on_was_attacked(datum/source, atom/attacker, damage)
	SIGNAL_HANDLER
	if(isliving(attacker))
		record_contribution(attacker)

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/is_valid_hunt_target(mob/living/L)
	if(!L || QDELETED(L) || L.stat == DEAD)
		return FALSE
	var/turf/T = get_turf(L)
	var/turf/my_turf = get_turf(src)
	return T && my_turf && T.z == my_turf.z && hunt_owner?.hunt_inside(L)

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/record_contribution(mob/living/attacker)
	if(!attacker || QDELETED(attacker) || attacker == src)
		return
	var/datum/chrono_case/case = hunt_owner
	if(!case || !case.side || QDELETED(case.owner))
		return
	var/datum/component/chronomancy/C = case.owner
	if(!C || QDELETED(C) || C.hunt_disabled || !C.assignment)
		return
	// 残影猎犬的参战记在持卷人名下，与普通监察委托一致。
	if(C.dogs && (attacker in C.dogs) && ishuman(C.parent))
		attacker = C.parent
	if(!is_valid_hunt_target(attacker))
		return
	if(!(attacker in case.hunt_participants))
		case.hunt_participants += attacker
	if(!(attacker in contributors))
		contributors += attacker

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/handle_drop_limb(obj/item/bodypart/bodypart, special)
	if(!istype(bodypart, /obj/item/bodypart/head))
		return
	beheaded = TRUE
	if(stat != DEAD)
		death(FALSE, TRUE)
	else
		schedule_commission_death()
	return COMPONENT_CANCEL_DISMEMBER

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/death(gibbed, nocutscene = FALSE)
	if(stat == DEAD)
		return
	. = ..()
	if(gibbed)
		schedule_commission_death()

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/dust(just_ash, drop_items, force)
	if(QDELETED(src))
		return
	if(stat != DEAD)
		death(TRUE)
	schedule_commission_death()
	return TRUE

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/schedule_commission_death()
	if(QDELETED(src) || death_resolved || death_pending)
		return
	death_pending = TRUE
	// 等 time_hit 在伤害结算后补记最后一击的贡献，再处理遗骸与长剑。
	death_timer_id = addtimer(CALLBACK(src, PROC_REF(finalize_commission_death)), 1)

/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/proc/finalize_commission_death()
	death_timer_id = 0
	if(QDELETED(src) || death_resolved)
		return
	death_resolved = TRUE
	death_pending = FALSE
	var/turf/T = get_turf(src)
	capture_commission_blade()
	var/obj/item/rogueweapon/sword/long/zizo/blade = bound_blade
	var/blade_saved = FALSE
	if(blade && !QDELETED(blade) && blade.loc == src)
		dropItemToGround(blade, force = TRUE, silent = FALSE)
		if(blade.loc == src)
			var/turf/fallback_turf = T || get_turf(src)
			if(fallback_turf)
				blade.forceMove(fallback_turf)
		blade_saved = blade.loc != src
	else if(blade && !QDELETED(blade))
		blade_saved = TRUE
	if(T)
		var/obj/effect/decal/remains/human/chrono_zizo/R = new(T)
		if(beheaded)
			R.name = "越世者·齐佐骑士的断头残骸"
			R.desc = "阿凡泰因甲片与无头骸骨塌落在地，断口早已被时流磨平。只有那柄受诅的阿凡泰因长剑还留在残骸旁。"
		T.visible_message(span_notice("[src]的重甲与血肉一同塌落成残骸。[blade_saved ? "那把受诅的阿凡泰因长剑仍留在原地。" : "其余装备也随之一并化作了残骸。"]"))
	var/datum/chrono_case/case = hunt_owner
	if(case)
		var/datum/component/chronomancy/C = case.owner
		if(C && !QDELETED(C))
			C.finish_assignment(src)
		if(case.knight == src)
			case.knight = null
	hunt_owner = null
	qdel(src)

/datum/chrono_contract/zizo
	id = "zizo"
	title = "逆世朝圣"
	rank = "困难"
	repeatable = TRUE
	knight_contract = TRUE
	enemy = /mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission
	brief = "监察院在数条相隔数百年的时间线上发现了相同的祭祀痕迹。齐佐的信徒已掌握穿行裂隙的方法，披着不属于这个时代的阿凡泰因重甲，要把那位亵渎者的教诲带往更遥远的过去。为首者正在追缉地标前等候朝圣的最后一段，那柄受诅的长剑从不离手。征召者，谨慎行事；若有必要，寻求当地人的协助。"
	ending = "越世者跪下时，裂隙那头传来许多时代的诵声。他身上的阿凡泰因甲片与骸骨一同塌成残骸，只有那柄受诅的阿凡泰因长剑留在原地。后来者在卷末补记：教诲已随裂隙带回过去，重甲护住了朝圣者，也提醒后来者——这条路从来不该独行。"
	gems = list(/obj/item/roguegem/blue, /obj/item/roguegem/violet, /obj/item/roguegem/green)
