/datum/quest/kill/z121_hell
	var/list/hell_pilot_refs = list()
	var/hell_pilot_wave = 0
	var/mob/living/carbon/human/hell_pilot_candidate

/datum/quest/kill/z121_hell/proc/z121_enlighten_wave(list/bodies)
	if(QDELETED(src) || complete || failed || hell_phase != Z121_HELL_REVEAL || current_wave <= hell_pilot_wave)
		return 0
	if(!(length(bodies) in list(4, 8, 12)))
		return 0
	// 只在本波落地时抽一次。无效候选由剩余同波成员递补，交战后不补员。
	z121_clear_pilots()
	hell_pilot_wave = current_wave
	var/quota = length(bodies) / 4
	for(var/mob/living/carbon/human/body in shuffle(bodies))
		hell_pilot_candidate = body
		var/datum/z121_npc_pilot/z121_hell/pilot = new(body, src, hell_pilot_wave)
		hell_pilot_candidate = null
		if(QDELETED(pilot))
			continue
		if(!pilot.grant_red_eyes(body))
			qdel(pilot)
			continue
		hell_pilot_refs += WEAKREF(pilot)
		if(length(hell_pilot_refs) == quota)
			return quota
	z121_clear_pilots()
	return 0

/datum/quest/kill/z121_hell/proc/z121_clear_pilots()
	hell_pilot_candidate = null
	// 委托销毁时自身的弱引用已无法 resolve，直接核对保存的引用对象。
	for(var/datum/weakref/pilot_ref as anything in hell_pilot_refs)
		var/datum/z121_npc_pilot/z121_hell/pilot = pilot_ref.resolve()
		if(pilot && pilot.hell_quest_ref == weak_reference)
			qdel(pilot)
	hell_pilot_refs.Cut()

/datum/z121_npc_pilot/z121_hell
	var/datum/weakref/hell_quest_ref
	var/wave_number
	var/red_eyes_trait

/datum/z121_npc_pilot/z121_hell/New(mob/living/carbon/human/body, datum/quest/kill/z121_hell/owner, wave)
	hell_quest_ref = WEAKREF(owner)
	wave_number = wave
	..(body, null)

/datum/z121_npc_pilot/z121_hell/assign_pilot(mob/living/carbon/human/body, client/admin)
	var/datum/quest/kill/z121_hell/owner = hell_quest_ref?.resolve()
	if(admin || !istype(owner) || owner.complete || owner.failed || owner.hell_phase != Z121_HELL_REVEAL)
		return FALSE
	if(owner.current_wave != wave_number || owner.hell_pilot_wave != wave_number || owner.hell_pilot_candidate != body)
		return FALSE
	if(!owner.is_wave_member(body) || !body.z121_can_enlighten())
		return FALSE
	assigned_by = "地狱委托"
	return TRUE

/datum/z121_npc_pilot/z121_hell/proc/grant_red_eyes(mob/living/carbon/human/body)
	if(QDELETED(body) || fighter != body || body.z121_npc_pilot != src)
		return FALSE
	var/datum/quirk/z121_red_eyes/red_eyes = GLOB.quirks[/datum/quirk/z121_red_eyes]
	if(!red_eyes?.name)
		return FALSE
	red_eyes_trait = red_eyes.name
	ADD_TRAIT(body, red_eyes_trait, REF(src))
	return HAS_TRAIT_FROM(body, red_eyes_trait, REF(src))

/datum/z121_npc_pilot/z121_hell/Destroy()
	if(red_eyes_trait && !QDELETED(fighter))
		REMOVE_TRAIT(fighter, red_eyes_trait, REF(src))
	return ..()
