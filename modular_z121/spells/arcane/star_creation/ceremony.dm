/// world.time 是仪式、音轨及应答的共同起点。物品移动、玩家离位立即锁定失败，避免同一刻换料。
/datum/star_rite
	var/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/circle
	var/turf/center
	var/star_name
	var/list/chapters
	var/list/participants
	var/list/minds = list()
	var/list/effects = list()
	var/datum/star_broadcast/show
	var/started
	var/chapter = 0
	var/answer_slot = 0
	var/answered = FALSE
	var/finished = FALSE
	var/forged = FALSE
	var/broken = FALSE
	var/step_timer
	var/last_pulse = -1
	var/static/list/order = list(1, 3, 2)
	var/static/list/deadlines = list(30 SECONDS, 60 SECONDS, 84 SECONDS)
	var/static/list/titles = list("窃取地火", "铸造天穹", "凡人登天")

/datum/star_rite/proc/begin(obj/effect/decal/cleanable/roguerune/arcyne/star_creation/origin, chosen_name, list/piles)
	circle = origin
	center = circle.loc
	star_name = chosen_name
	participants = circle.casters.Copy()
	for(var/mob/living/person as anything in participants)
		minds += person.mind
	chapters = piles
	for(var/list/pile as anything in chapters)
		for(var/obj/item/piece as anything in pile)
			RegisterSignal(piece, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(interrupt))
	RegisterSignal(circle, COMSIG_MOVABLE_MOVED, PROC_REF(interrupt))
	started = world.time
	show = new
	show.start(center)
	log_game("[key_name(participants[2])]在[AREACOORD(center)]主持造星「[star_name]」，协助者为[key_name(participants[1])]和[key_name(participants[3])]。")
	advance()
	step_timer = addtimer(CALLBACK(src, PROC_REF(tick)), 2, TIMER_LOOP | TIMER_STOPPABLE)
	tick()

/datum/star_rite/proc/intact()
	if(broken || QDELETED(circle) || circle.loc != center || GLOB.star_rite != src)
		return FALSE
	for(var/i in 1 to 3)
		var/mob/living/person = participants[i]
		if(!circle.eligible(person, i) || person.mind != minds[i] || circle.casters[i] != person)
			return FALSE
	for(var/list/pile as anything in chapters)
		for(var/obj/item/piece as anything in pile)
			if(QDELETED(piece) || piece.loc != pile[piece])
				return FALSE
	return TRUE

/datum/star_rite/proc/interrupt()
	SIGNAL_HANDLER
	if(finished || broken)
		return
	broken = TRUE
	// 物品或施法者可能仍在处理移动信号，离开信号栈后才结算伤害。
	addtimer(CALLBACK(src, PROC_REF(fail)), 0)

/datum/star_rite/proc/advance()
	chapter++
	var/list/pile = chapters[chapter]
	for(var/obj/item/piece as anything in pile)
		UnregisterSignal(piece, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	for(var/obj/item/piece as anything in pile)
		qdel(piece)
	pile.Cut()
	answer_slot = order[chapter]
	answered = FALSE
	center.visible_message(span_notice("第[chapter]章 · [titles[chapter]]。祭品融入阵纹，[circle.roles[answer_slot]]须在本章最后十秒应答。"))
	show.phase(chapter)
	stage_art()

/datum/star_rite/proc/tick()
	var/elapsed = world.time - started
	if(finished)
		if(elapsed >= 90 SECONDS)
			qdel(src)
		else
			show.sync(elapsed)
		return
	if(!intact())
		fail()
		return
	var/deadline = deadlines[chapter]
	if(elapsed >= deadline)
		if(!answered || !circle.valid_site() || GLOB.created_star_name)
			fail()
			return
		if(chapter == 3)
			complete()
			return
		advance()
		deadline = deadlines[chapter]
	if(elapsed >= deadline - 10 SECONDS && !answered)
		var/obj/effect/star_seal/seal = circle.seals[answer_slot]
		if(seal.color != "#ffd25a")
			seal.color = "#ffd25a"
			animate(seal, transform = matrix().Scale(1.4), time = 4, loop = -1)
			animate(transform = matrix(), time = 4)
			to_chat(participants[answer_slot], span_userdanger("轮到我了！十秒内空手触碰正北一格的金色应星印！"))
			playsound(seal, 'modular_z121/spells/arcane/star_creation/sound/ascend.ogg', 36, FALSE)
	if(round(elapsed / 5) != last_pulse)
		last_pulse = round(elapsed / 5)
		pulse(elapsed)
		show.sync(elapsed)

/datum/star_rite/proc/respond(mob/living/user, slot)
	if(finished || broken || user != participants[slot] || !intact())
		return
	var/remaining = deadlines[chapter] - (world.time - started)
	if(slot != answer_slot || remaining > 10 SECONDS || remaining <= 0 || answered)
		to_chat(user, span_notice("保持阵位，等我的印记亮起金光。"))
		return
	answered = TRUE
	var/obj/effect/star_seal/seal = circle.seals[slot]
	animate(seal)
	seal.transform = matrix()
	seal.color = "#f7ffff"
	var/static/list/verses = list("地火听令，汇于此间！", "以凡人之名，群星之列，当有我等一席！", "以此星骨，承载长夜！")
	user.say(verses[slot])
	new /obj/effect/temp_visual/star_fx(seal.loc, "burst", 10, "#ffed91", 2)

/datum/star_rite/proc/complete()
	finished = TRUE
	GLOB.created_star_name = star_name
	var/list/names = list()
	for(var/mob/living/person as anything in participants)
		names += html_encode(person.name)
	var/creators = jointext(names, "、")
	var/obj/item/celestial_orrery/relic = new(center, src, creators)
	log_game("「[star_name]」升起，天穹仪在[AREACOORD(center)]诞生。")
	finale(relic)
	show.triumph(star_name, creators)
	// 完成后玩家已可自由离位，余韵期间不再受擦阵或角色状态影响。
	circle.rite = null
	QDEL_NULL(circle)

/datum/star_rite/proc/fail()
	if(finished || QDELETED(src))
		return
	finished = TRUE
	GLOB.star_retry_time = world.time + 3 MINUTES
	var/burn = list(25, 45, 70)[chapter]
	var/down = list(2, 4, 6)[chapter]
	log_game("造星大阵在[AREACOORD(center)]崩毁（第[chapter]章）。")
	show.collapse()
	show = null
	new /obj/effect/temp_visual/star_fx(center, "darkstar", 9, "#ed7055", 5)
	for(var/turf/tile in range(3, center))
		new /obj/effect/temp_visual/star_fx(tile, "burst", 8, "#ff774c", 1.3)
	for(var/mob/living/victim in range(3, center))
		if(victim.stat == DEAD || (victim.status_flags & GODMODE) || victim.anti_magic_check())
			continue
		victim.apply_damage(burn, BURN)
		if(!QDELETED(victim))
			victim.Knockdown(down SECONDS)
	qdel(src)

/datum/star_rite/Destroy()
	if(step_timer)
		deltimer(step_timer)
	if(GLOB.star_rite == src)
		GLOB.star_rite = null
	if(!QDELETED(circle))
		circle.rite = null
		qdel(circle)
	QDEL_NULL(show)
	QDEL_LIST(effects)
	circle = null
	participants = null
	chapters = null
	minds = null
	center = null
	return ..()
