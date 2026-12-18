// 原生 playsound 只向有客户端的听者广播。每场只在挑战者身上监听一次，不重放音效。
/datum/z121_ai_fight/proc/watch_duel_sounds()
	if(uses_pawn_vision() && enemy == duel.target)
		RegisterSignal(enemy, COMSIG_Z121_DUEL_SOUND, PROC_REF(observe_duel_sound))

#undef COMSIG_Z121_DUEL_SOUND

/datum/z121_ai_fight/proc/observe_duel_sound(mob/living/carbon/human/source, soundin, sound_file, volume, max_distance, falloff_distance, falloff_exponent, min_volume, travel)
	SIGNAL_HANDLER
	if(QDELETED(src) || QDELETED(source) || QDELETED(fighter) || !uses_pawn_vision() || duel.ending || source != enemy || fighter.stat != CONSCIOUS)
		return
	// playsound 会在广播前解析衰减参数。拒绝未按该格式发送的本地音效和静音占位。
	if(!falloff_exponent || falloff_distance >= max_distance || soundin == 'sound/blank.ogg' || "[sound_file]" == "sound/blank.ogg")
		return
	var/turf/origin = source.loc
	var/turf/listener = fighter.loc
	if(!isturf(origin) || !isturf(listener) || origin == listener || origin.z != listener.z || get_dist(origin, listener) > max_distance)
		return
	// 断头者的听觉原点可能在别处，不能以身体所在格推算方位。
	if(isdullahan(fighter))
		var/datum/species/dullahan/species = fighter.dna.species
		if(species.headless)
			return
	if(!fighter.can_hear())
		return
	// 原生广播仅保留发声格，同格有多个可能的发声者时放弃归因。
	for(var/mob/living/other in origin)
		if(other != source)
			return
	var/reason = duel_sound_kind(source, soundin)
	if(!reason)
		return
	// 按副本位置重算同层传播。普通脚步和挥击原生可穿墙，受限音效需另查阻隔。
	if(travel && (abs(origin.x - listener.x) + abs(origin.y - listener.y) > 1))
		var/area/source_area = get_area(origin)
		var/muffle = occlusion_muffle_for(listener, origin, travel, max_distance, seal_openings = source_area?.soundproof)
		if(isnull(muffle))
			return
		if(muffle)
			volume *= (muffle == SOUND_MUFFLE_WALL) ? SOUND_MUFFLE_WALL_VOLUME_MULT : SOUND_MUFFLE_VOLUME_MULT
			falloff_exponent *= SOUND_MUFFLE_EXPONENT_MULT
	var/distance = get_dist_euclidean(listener, origin)
	var/received = volume - CALCULATE_SOUND_VOLUME_RATIO(volume, distance, max_distance, falloff_distance, falloff_exponent) * (volume - min(min_volume, volume))
	if(received > 0)
		notice_direction(source, reason)

// 只匹配原生已实际播放的音效，不读取目标瞄点，不把移动或起手信号当成声音。
/datum/z121_ai_fight/proc/duel_sound_kind(mob/living/carbon/human/source, soundin)
	if(soundin == "punchwoosh")
		return "挥击"
	for(var/obj/item/weapon in source.held_items)
		if(islist(weapon.swingsound) && (soundin in weapon.swingsound))
			return "挥击"
	if(HAS_TRAIT(source, TRAIT_SILENT_FOOTSTEPS))
		return
	var/datum/component/footstep/steps = source.GetComponent(/datum/component/footstep)
	if(steps?.last_sound && soundin == steps.last_sound)
		return "脚步"
	// 部分鞋子以真实鞋声替代静音占位脚步。仅接受本次移动时正在播放的对应音效。
	if(soundin == SFX_HEELS || soundin == SFX_WOOD_ARMOR || soundin == SFX_JINGLE_BELLS)
		var/datum/component/item_equipped_movement_rustle/shoe_sound = source.shoes?.GetComponent(/datum/component/item_equipped_movement_rustle)
		if(shoe_sound?.rustle_sounds == soundin && shoe_sound.last_move_tick == world.time && !shoe_sound.is_overridden)
			return "脚步"
