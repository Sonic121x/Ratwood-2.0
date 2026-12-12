// 在同一片战场上共享声画。山门回忆与剑契私语只传给剑主。
/datum/qingyun_covenant/proc/field_message(message, cue, tremor = FALSE, channel = 0)
	if(!center)
		return
	for(var/mob/living/witness in range(9, center))
		if(!witness.client || !in_arena(witness))
			continue
		if(message)
			to_chat(witness, message)
		if(cue)
			witness.playsound_local(null, cue, 60, FALSE, channel = channel)
		if(tremor)
			shake_camera(witness, 3, 0.35)

// 每次邀战只保留下一幕的回调。离场即撤销，不能靠折返继续上次的计时。
/datum/qingyun_prologue
	var/datum/qingyun_covenant/contract
	var/mob/living/carbon/human/swordmaster
	var/obj/effect/landmark/quest_spawner/landmark
	var/turf/landing
	var/list/visuals = list()
	var/bell_channel
	var/next_beat

/datum/qingyun_prologue/proc/begin(datum/qingyun_covenant/bond, mob/living/carbon/human/user, turf/spawn_tile)
	contract = bond
	swordmaster = user
	landmark = bond.site
	landing = spawn_tile
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	RegisterSignal(user, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_MOB_MIND_TRANSFERRED_INTO), PROC_REF(cancel))
	RegisterSignal(landmark, list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED), PROC_REF(cancel))
	if(contract.met_calamity)
		contract.field_message(span_danger("[user]再度拔剑。云层里传来一声低吼，那道巨影又回来了。"), 'sound/vo/mobs/vdragon/drgn.ogg')
		contract.whisper("encounter", TRUE)
		reveal_shadow(2 SECONDS)
		next_beat = addtimer(CALLBACK(src, PROC_REF(beat), 4), 2 SECONDS, TIMER_STOPPABLE)
		return
	bell_channel = SSsounds.random_available_channel()
	contract.field_message(span_boldannounce("铛——"), 'sound/misc/bellold.ogg', channel = bell_channel)
	to_chat(user, span_notice("你怔了一下。这荒郊野岭的，哪里来的钟声？<br>直到掌中的青云剑又颤了一下，你才想起来。青云山上，每日晨课之前，师伯总要敲两下钟。"))
	visuals += new /obj/effect/temp_visual/qingyun_aura(user, 0, FALSE)
	next_beat = addtimer(CALLBACK(src, PROC_REF(beat), 1), 2 SECONDS, TIMER_STOPPABLE)

/datum/qingyun_prologue/Destroy()
	if(next_beat)
		deltimer(next_beat)
	if(contract?.prologue == src)
		contract.prologue = null
		contract.working = FALSE
	QDEL_LIST(visuals)
	swordmaster = null
	contract = null
	landmark = null
	landing = null
	return ..()

/datum/qingyun_prologue/proc/on_move()
	SIGNAL_HANDLER
	if(!contract.in_arena(swordmaster))
		cancel()

/datum/qingyun_prologue/proc/cancel()
	SIGNAL_HANDLER
	if(!QDELETED(swordmaster) && swordmaster.mind == contract.master && swordmaster.stat != DEAD)
		to_chat(swordmaster, span_notice("云影散去，剑鸣渐歇。材料仍在剑中，可回到地标重新邀战。"))
	qdel(src)

/datum/qingyun_prologue/proc/reveal_shadow(delay)
	visuals += new /obj/effect/temp_visual/qingyun_descent(landing, delay)
	visuals += new /obj/effect/temp_visual/revenant/cracks(landing)
	visuals += new /obj/effect/temp_visual/thunderstrike_actual(landing)

/datum/qingyun_prologue/proc/beat(phase)
	next_beat = null
	if(QDELETED(src))
		return
	if(QDELETED(contract) || contract.prologue != src || !QDELETED(contract.foe))
		qdel(src)
		return
	if(QDELETED(swordmaster) || swordmaster.stat == DEAD || swordmaster.mind != contract.master || contract.master.current != swordmaster || !contract.in_arena(swordmaster) || contract.site != landmark || !contract.has_trial_site() || !contract.in_arena(landing))
		cancel()
		return
	var/delay = 2 SECONDS
	switch(phase)
		if(1)
			contract.field_message(span_notice("第二声钟响了。"), 'sound/misc/bellold.ogg', channel = bell_channel)
			delay = 0.5 SECONDS
		if(2)
			// 用同一声道的惊雷截断第二声钟。
			contract.field_message(span_danger("只响了半截。<br>远处的云层被一只巨爪撕开，漆黑的鳞片间，仍嵌着半柄锈迹斑斑的断剑。"), 'sound/weather/rain/thunder_3.ogg', channel = bell_channel)
			to_chat(swordmaster, span_notice("这么多年过去了。它甚至没有把那柄剑拔下来。"))
			reveal_shadow(3.5 SECONDS)
			delay = 1.5 SECONDS
		if(3)
			contract.whisper("encounter", TRUE)
		if(4)
			arrive()
			return
	next_beat = addtimer(CALLBACK(src, PROC_REF(beat), phase + 1), delay, TIMER_STOPPABLE)

/datum/qingyun_prologue/proc/arrive()
	// 演出期间有人走到影子下方时，就近另寻空地。
	if(landing.is_blocked_turf())
		var/list/choices = list()
		for(var/turf/open/floor/tile in view(2, landing))
			if(contract.in_arena(tile) && !tile.is_blocked_turf())
				choices += tile
		if(!length(choices))
			cancel()
			return
		landing = pick(choices)
	contract.field_message(span_danger("巨兽轰然落地，震得碎石四散。"), 'sound/vo/mobs/vdragon/drgnroar.ogg', TRUE)
	for(var/turf/open/floor/tile in range(1, landing))
		if(contract.in_arena(tile))
			new /obj/effect/temp_visual/small_smoke/halfsecond(tile)
	if(!contract.met_calamity)
		swordmaster.playsound_local(null, 'sound/foley/equip/swordlarge1.ogg', 50, FALSE)
		to_chat(swordmaster, span_notice("你听见青云剑发出一声清越的长鸣。<br><b>青云宗，当代剑主。<br>今日，问剑。</b>"))
	contract.field_message(span_colossus("噬云 · 灭宗之兽"))
	contract.engage_foe(swordmaster, new /mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun(landing))
	qdel(src)

/obj/effect/temp_visual/qingyun_descent
	name = "遮天龙影"
	icon = 'modular/icons/mob/96x96/ratwood_dragon.dmi'
	icon_state = "shadow"
	randomdir = FALSE
	pixel_x = -32
	layer = BELOW_MOB_LAYER
	alpha = 65

/obj/effect/temp_visual/qingyun_descent/Initialize(mapload, delay)
	duration = delay
	. = ..()
	transform = matrix().Scale(0.3)
	animate(src, alpha = 230, transform = matrix().Scale(1.3), time = duration)

// 时间由噬云的出招调度器推进，退场时无需另行撤销阶段回调。
/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/proc/rage_scene(step)
	var/datum/qingyun_covenant/bond = duel?.contract
	if(bond?.foe != src || stat == DEAD || !bond.in_arena(src))
		return
	switch(step)
		if(0)
			bond.field_message(span_danger("咔嚓。<br>那柄嵌在鳞片间的断剑，终于折了。"), 'sound/items/pickbreak.ogg')
		if(1)
			var/mob/living/user = bond.master.current
			if(!QDELETED(user) && user.mind == bond.master && user.stat != DEAD && bond.in_arena(user))
				to_chat(user, span_notice("<b>青云</b>「……那是师父的剑。」"))
		if(2)
			bond.field_message(span_userdanger("噬云仰首长啸。漆黑的血沿着鳞甲淌下，落在地上，竟烧出一缕缕紫色的火。"), 'sound/vo/mobs/vdragon/drgnroar.ogg', TRUE)
			for(var/turf/open/floor/tile in orange(1, src))
				if(bond.in_arena(tile))
					new /obj/effect/temp_visual/fire/qingyun(tile)
		if(3)
			bond.field_message(span_colossus("灭宗之兽 · 噬云陷入狂怒！"))

/obj/effect/temp_visual/fire/qingyun
	color = list(0.6, 0.1, 1, 0.3, 0.2, 0, 0.1, 0.4, 0)
	light_color = "#a04be6"
	duration = 2 SECONDS
