
/obj/effect/proc_holder/spell/targeted/spiderconjur
	name = "结网术"
	range = 8
	overlay_state = "null"
	releasedrain = 5
	recharge_time = 30
	max_targets = 0
	cast_without_targets = TRUE
	sound = 'sound/magic/webspin.ogg'
	associated_skill = /datum/skill/magic/holy
	req_items = list(/obj/item/clothing/neck/roguetown/psicross)
	associated_skill = /datum/skill/magic/arcane

/obj/effect/proc_holder/spell/targeted/spiderconjur/cast(list/targets,mob/user = usr)
	. = ..()
	if(isopenturf(user.loc))
		var/turf/open/T = user.loc
		var/foundwall
		for(var/X in GLOB.cardinals)
			var/turf/TU = get_step(T, X)
			if(TU && isclosedturf(TU))
				foundwall = TRUE
				break
		if(foundwall)
			if(!locate(/obj/structure/spider/stickyweb) in T)
				new /obj/structure/spider/stickyweb(T)
		return TRUE
	return FALSE

/obj/effect/proc_holder/spell/self/spin_web
	name = "织蛛网"
	desc = "先织出薄网，再自动加固。在加固时移动或取消就会留下薄网。冷却从编织结束时开始；若只织到薄网便停止，冷却时间减半。"
	overlay_state = "webthin"
	recharge_time = 30 SECONDS
	antimagic_allowed = TRUE
	ignore_cockblock = TRUE
	sound = 'sound/misc/nutriment.ogg'
	action_icon = 'icons/mob/actions/arachnid_weaving.dmi'
	var/spin_time = 4 SECONDS
	var/stamina_cost = 30
	/// Refund half the next cooldown when only the new thin-web pass completed.
	var/halve_next_cooldown = FALSE

/obj/effect/proc_holder/spell/self/spin_web/proc/can_place(turf/T)
	if(!isfloorturf(T) || T.density || (locate(/obj/structure/bed/rogue/silk) in T))
		return FALSE
	var/web_count = 0
	for(var/obj/structure/spider/stickyweb/web in T)
		if(QDELETED(web))
			continue
		if(!istype(web, /obj/structure/spider/stickyweb/thin))
			return FALSE
		web_count++
	return web_count <= 1

/obj/effect/proc_holder/spell/self/spin_web/cast(mob/living/user)
	halve_next_cooldown = FALSE
	var/turf/web_turf = get_turf(user)
	if(user.loc != web_turf || !can_place(web_turf))
		to_chat(user, span_warning("我需要一块空地，或一张可以加固的薄网。"))
		revert_cast(user)
		return FALSE
	if(!HAS_TRAIT(user, TRAIT_INFINITE_STAMINA) && user.stamina + stamina_cost > user.max_stamina)
		to_chat(user, span_warning("我累得织不动网了。"))
		revert_cast(user)
		return FALSE
	var/obj/structure/spider/stickyweb/existing_web = locate() in web_turf
	var/passes = existing_web ? 1 : 2
	var/completed = 0
	// The legacy spell framework starts processing before cast(); hold this cooldown until we finish.
	STOP_PROCESSING(SSfastprocess, src)
	charge_counter = 0
	user.visible_message(span_notice("[user]开始吐丝织网。"))
	for(var/pass in 1 to passes)
		if(!HAS_TRAIT(user, TRAIT_INFINITE_STAMINA) && user.stamina + stamina_cost > user.max_stamina)
			to_chat(user, span_warning("我没有力气接着织了。"))
			break
		var/reinforcing = !isnull(existing_web)
		var/finished = do_after(user, spin_time, target = reinforcing ? existing_web : user, progress = TRUE)
		if(QDELETED(src))
			return FALSE
		if(!finished || !(src in user.mob_spell_list))
			break
		if((reinforcing && QDELETED(existing_web)) || user.loc != web_turf || (locate(/obj/structure/spider/stickyweb) in web_turf) != existing_web || !can_place(web_turf))
			break
		if(!HAS_TRAIT(user, TRAIT_INFINITE_STAMINA) && user.stamina + stamina_cost > user.max_stamina)
			to_chat(user, span_warning("我累得没法收尾了。"))
			break
		user.stamina_add(stamina_cost)
		var/created_type = reinforcing ? /obj/structure/spider/stickyweb/thick : /obj/structure/spider/stickyweb/thin
		var/obj/structure/spider/stickyweb/web = new created_type(web_turf)
		web.setDir(user.dir)
		if(reinforcing)
			qdel(existing_web)
			to_chat(user, span_notice("我把薄网织成了密实的厚网。"))
		existing_web = web
		completed++
		if(pass < passes)
			to_chat(user, span_notice("薄网织好了，我开始加固。现在移动或取消，就会留下一张薄网。"))
	if(!completed)
		revert_cast(user)
		return FALSE
	halve_next_cooldown = passes == 2 && completed == 1
	charge_counter = 0
	// A completed first pass is a successful cast even when reinforcement is interrupted.
	// perform() starts the normal recharge after this proc returns.
	return TRUE

/obj/effect/proc_holder/spell/self/spin_web/start_recharge()
	. = ..()
	if(halve_next_cooldown)
		charge_counter = recharge_time / 2
		halve_next_cooldown = FALSE

/obj/effect/proc_holder/spell/self/spin_silk_bed
	name = "织蛛丝床"
	action_icon = 'icons/mob/actions/arachnid_weaving.dmi'
	desc = "在地面或稳固的树枝上织出铺盖卷般柔软的丝质铺盖。再在此处织一次，就能添上头顶的丝帐，获得普通床铺的舒适。"
	antimagic_allowed = TRUE
	ignore_cockblock = TRUE
	sound = 'sound/misc/nutriment.ogg'
	overlay_state = "bed"
	recharge_time = 30 SECONDS
	var/spin_time = 8 SECONDS
	var/stamina_cost = 60

/obj/effect/proc_holder/spell/self/spin_silk_bed/proc/can_place(turf/T)
	if(!T?.can_support_silk_bed())
		return FALSE
	var/beds = 0
	var/webs = 0
	for(var/obj/O in T)
		if(QDELETED(O))
			continue
		if(istype(O, /obj/structure/bed/rogue/silk))
			var/obj/structure/bed/rogue/silk/bed = O
			if(bed.upgraded)
				return FALSE
			beds++
			if(beds > 1)
				return FALSE
		else if(istype(O, /obj/structure/spider/stickyweb))
			if(!istype(O, /obj/structure/spider/stickyweb/thin))
				return FALSE
			webs++
	return webs <= 1

/obj/effect/proc_holder/spell/self/spin_silk_bed/cast(mob/living/user)
	var/turf/T = get_turf(user)
	if(user.loc != T || !can_place(T))
		to_chat(user, span_warning("我需要一块地面，或一根没有密集蛛网、也没织完丝床的稳固树枝。"))
		revert_cast(user)
		return FALSE
	if(!HAS_TRAIT(user, TRAIT_INFINITE_STAMINA) && user.stamina + stamina_cost > user.max_stamina)
		to_chat(user, span_warning("我太累了，没法织床。"))
		revert_cast(user)
		return FALSE
	var/obj/structure/bed/rogue/silk/existing_bed = locate() in T
	user.visible_message(span_notice("[user]开始吐丝织床。"))
	var/finished = do_after(user, spin_time, target = user)
	if(QDELETED(src))
		return FALSE
	if(!finished)
		revert_cast(user)
		return FALSE
	if(user.loc != T || (locate(/obj/structure/bed/rogue/silk) in T) != existing_bed || !can_place(T))
		to_chat(user, span_warning("这里已经没有织床的空间了。"))
		revert_cast(user)
		return FALSE
	if(!HAS_TRAIT(user, TRAIT_INFINITE_STAMINA) && user.stamina + stamina_cost > user.max_stamina)
		to_chat(user, span_warning("我累得没法把床织完了。"))
		revert_cast(user)
		return FALSE
	user.stamina_add(stamina_cost)
	if(existing_bed)
		existing_bed.upgrade()
		to_chat(user, span_notice("我在床铺上方织起一顶丝帐。"))
	else
		new /obj/structure/bed/rogue/silk(T)
	return TRUE

/// Drow Merc mount summon spells, spider spells of a different kind.

/mob/living/carbon/human
	/// Kept separate from the Equestrian virtue's mount.
	var/datum/weakref/spiderborn_mount

/proc/is_spiderborn_mount_area(area/place)
	if(!place)
		return FALSE
	return place.outdoors \
		|| istype(place, /area/rogue/under/underdark) \
		|| istype(place, /area/rogue/under/underdarker)

/obj/effect/proc_holder/spell/self/call_spider_mount
	name = "召唤蛛骑"
	desc = "将你备好鞍具的蛛骑同伴召唤到身边。可在户外或幽暗地域使用。"
	school = "transmutation"
	overlay_state = "book1"
	chargedrain = 0
	chargetime = 0

/obj/effect/proc_holder/spell/self/call_spider_mount/cast(list/targets, mob/living/carbon/human/user)
	. = ..()
	if(!ishuman(user) || !HAS_TRAIT(user, TRAIT_SPIDERBORN))
		revert_cast(user)
		return FALSE

	if(user.spiderborn_mount)
		to_chat(user, span_warning("我已经召唤过我心爱的小家伙了。"))
		revert_cast(user)
		return FALSE

	if(!isturf(user.loc) || !is_spiderborn_mount_area(get_area(user)))
		to_chat(user, span_warning("我必须身处户外或幽暗地域，才能召唤我的蛛骑。"))
		revert_cast(user)
		return FALSE

	var/mob/living/simple_animal/hostile/retaliate/rogue/drider/spider = new /mob/living/simple_animal/hostile/retaliate/rogue/drider/tame/saddled(get_turf(user))
	spider.owner = user
	user.spiderborn_mount = WEAKREF(spider)

	user.AddSpell(new /obj/effect/proc_holder/spell/self/saddleborn/sendaway/spiderborn)
	user.AddSpell(new /obj/effect/proc_holder/spell/self/saddleborn/whistle/spiderborn)

	user.visible_message(
		span_notice("[user]尖啸一声，[spider]便窸窣爬到了他身侧。"),
		span_notice("我一声尖啸唤来蛛骑，它便窸窣爬到我身侧。")
	)
	playsound(user, 'sound/magic/saddleborn-call.ogg', 150, FALSE, 5)

	if(!user.buckled)
		spider.buckle_mob(user, TRUE)
		setup_saddleborn_mount_move_delay(user, spider)

	qdel(src)
	return TRUE

/obj/effect/proc_holder/spell/self/saddleborn/sendaway/spiderborn
	name = "蛛骑：遣返"
	desc = "在户外或幽暗地域时，将你的蛛骑遣走。"

/obj/effect/proc_holder/spell/self/saddleborn/sendaway/spiderborn/get_mount(mob/living/carbon/human/user)
	if(!ishuman(user) || !HAS_TRAIT(user, TRAIT_SPIDERBORN))
		return null
	return user.spiderborn_mount?.resolve()

/obj/effect/proc_holder/spell/self/saddleborn/whistle/spiderborn
	name = "蛛骑：召回"
	desc = "将你的蛛骑召到身边。与那些可怜的地表坐骑不同，高贵的蛛骑不为险恶地形或野兽之类的琐事所扰；它本身就是一方霸主。"

/obj/effect/proc_holder/spell/self/saddleborn/whistle/spiderborn/get_mount(mob/living/carbon/human/user)
	if(!ishuman(user) || !HAS_TRAIT(user, TRAIT_SPIDERBORN))
		return null
	return user.spiderborn_mount?.resolve()

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon
	name = "织救护茧"
	desc = "用蛛丝包住身旁的活人或自己，托住伤处。织茧需五秒，移动会打断。可用三次，每次用掉后独立计时，五分钟后恢复。茧内的人可以挣脱，旁人也可以剪开或打破丝茧。"
	action_icon = 'icons/roguetown/misc/rescue_cocoon.dmi'
	overlay_state = "intact"
	range = 1
	include_user = TRUE
	antimagic_allowed = TRUE
	ignore_cockblock = TRUE
	charge_type = "charges"
	recharge_time = 3
	/// Prevents another cast while the current wrapping action is in progress.
	var/weaving = FALSE
	/// Time needed to finish wrapping a stationary target.
	var/weave_time = 5 SECONDS
	/// Each successfully spent charge returns independently after this delay.
	var/charge_delay = 5 MINUTES

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/Initialize(mapload)
	. = ..()
	STOP_PROCESSING(SSfastprocess, src)
	update_icon()

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/cast_check(skipcharge, mob/user = usr)
	// cast_check uses its argument, not the spell's skipcharge field. Spend only after wrapping succeeds.
	. = ..(TRUE, user)
	// Parent cast_check also starts time-based recharging, even when charge reservation is skipped.
	STOP_PROCESSING(SSfastprocess, src)

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/charge_check(mob/user, silent = FALSE)
	if(!weaving && charge_counter > 0)
		return TRUE
	if(!silent)
		var/reason = weaving ? "你已经在织茧了。" : "你的蛛丝还没恢复到足够织茧的量。"
		to_chat(user, span_warning(reason))
	return FALSE

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/can_target(mob/living/target)
	return !QDELETED(target) && target.stat != DEAD && isturf(target.loc) && !target.buckled && !length(target.buckled_mobs)

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/proc/valid_weave(mob/living/user, mob/living/target)
	if(QDELETED(src) || QDELETED(user) || !is_species(user, /datum/species/arachnid) || user.incapacitated() || !isturf(user.loc))
		return FALSE
	return can_target(target) && user.Adjacent(target) && (src in user.mob_spell_list)

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/cast(list/targets, mob/living/user)
	var/mob/living/patient = length(targets) ? targets[1] : null
	if(!isliving(patient) || !charge_check(user) || !valid_weave(user, patient))
		return FALSE
	weaving = TRUE
	user.visible_message(span_notice("[user]吐出蛛丝，手法利落地在[patient == user ? "自己" : "[patient]"]身上一层层缠绕。"), ignored_mobs = list(patient))
	if(patient == user)
		to_chat(patient, span_notice("你将蛛丝绕在自己身上，小心地织出一只贴身的茧，托住身体。"))
	else if(patient.stat == CONSCIOUS)
		to_chat(patient, span_notice("[user]开始往你身上缠丝。每绕一圈，丝线就更贴紧一些。"))
	else
		to_chat(patient, span_notice("恍惚间，你感觉有柔软的东西裹住身体。它贴得很紧，却让人莫名安心。"))
	var/finished = do_after(user, weave_time, target = patient, extra_checks = CALLBACK(src, PROC_REF(valid_weave), user, patient))
	if(QDELETED(src))
		return FALSE
	weaving = FALSE
	if(!finished || !valid_weave(user, patient))
		if(!QDELETED(user))
			to_chat(user, span_notice("你还没来得及收紧，蛛丝就散开了。"))
		if(!QDELETED(patient))
			to_chat(patient, span_notice("丝茧还未成形，缠在你身上的丝就松开了。"))
		return FALSE
	var/obj/structure/spider/rescue_cocoon/cocoon = new(get_turf(patient))
	if(!cocoon.enclose(patient))
		qdel(cocoon)
		return FALSE
	charge_counter--
	addtimer(CALLBACK(src, PROC_REF(restore_charge)), charge_delay)
	cocoon.visible_message(span_notice("[user]收紧最后几缕丝，将[patient]裹入层层蛛丝织成的茧里。"), ignored_mobs = list(patient))
	if(patient == user)
		to_chat(patient, span_notice("茧织好了。你安顿下来，让亲手织的蛛丝托住身体。"))
	else if(patient.stat == CONSCIOUS)
		to_chat(patient, span_notice("[user]收好了丝。丝茧紧贴着你，随你的呼吸微微起伏。"))
	else
		to_chat(patient, span_notice("缠绕的感觉渐渐消失，只剩一股均匀的力道裹着全身。"))
	update_icon()
	return TRUE

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/revert_cast(mob/user = usr)
	// The framework can cancel targeting without a successful cast; no charge was reserved.
	user?.stop_attack()

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/after_cast(list/targets, mob/user = usr)
	. = ..()
	// Retain normal cast cleanup, but not its unconditional time-based recharge registration.
	STOP_PROCESSING(SSfastprocess, src)

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/start_recharge()
	// The base recharge loop treats recharge_time as elapsed time, not a charge capacity.
	// Successful casts already schedule their own independent return timer.
	STOP_PROCESSING(SSfastprocess, src)

/// Return one spent charge; datum destruction cancels any remaining return timers.
/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/proc/restore_charge()
	charge_counter = min(initial(recharge_time), charge_counter + 1)
	update_icon()

/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon/update_icon()
	if(!action)
		return
	action.name = "[name] ([charge_counter]/[initial(recharge_time)])"
	action.build_all_button_icons(force = TRUE)
