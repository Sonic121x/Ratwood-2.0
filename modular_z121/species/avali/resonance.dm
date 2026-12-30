/datum/action/avali_resonance
	name = "族群共鸣"
	desc = "向同层七格内清醒的阿瓦利传递心声。无视墙壁，敌对的同族也能听见。"
	button_icon = 'modular_z121/species/avali/icons/effects.dmi'
	button_icon_state = "resonate"
	var/composing = FALSE
	var/next_send = 0

/datum/action/avali_resonance/proc/awake(mob/living/carbon/human/H)
	return istype(H) && !QDELETED(H) && H.client && H.stat == CONSCIOUS && !H.avali_stasis && !H.IsUnconscious() && !H.IsSleeping() && !HAS_TRAIT(H, TRAIT_DEATHCOMA) && istype(H.dna?.species, /datum/species/avali)

/datum/action/avali_resonance/Trigger(trigger_flags)
	if(!..() || composing || world.time < next_send)
		return FALSE
	var/mob/living/carbon/human/H = owner
	if(!awake(H) || z121_sling_blocks_ability(H))
		return FALSE
	var/client/sender = H.client
	composing = TRUE
	var/message = tgui_input_text(H, "附近的同族都会听见，包括敌人。", name, max_length = MAX_MESSAGE_LEN, encode = FALSE, timeout = 1 MINUTES)
	composing = FALSE
	if(QDELETED(src) || H != owner || !awake(H) || sender != H.client || world.time < next_send || z121_sling_blocks_ability(H))
		return FALSE
	message = z121_mindlink_text(message)
	if(!length(message) || !H.can_speak_basic(message))
		return FALSE
	if(z121_mindlink_blocked(message))
		to_chat(H, span_warning("心声中含有禁用词，无法传出。"))
		return FALSE
	var/turf/origin = get_turf(H)
	if(!origin)
		return FALSE
	next_send = world.time + 1 SECONDS
	H.log_talk(message, LOG_SAY, tag = "族群共鸣")
	var/words = html_encode(message)
	var/speaker = html_encode(H.get_visible_name())
	to_chat(H, span_notice("【族群共鸣】我传出心声「[words]」"))
	for(var/mob/living/carbon/human/other in GLOB.player_list)
		if(other == H || !awake(other))
			continue
		var/turf/destination = get_turf(other)
		if(destination && destination.z == origin.z && get_dist(origin, destination) <= 7)
			to_chat(other, span_notice("【族群共鸣】[speaker]的心声「[words]」"))
	return TRUE
