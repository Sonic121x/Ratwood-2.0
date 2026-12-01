/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic
	var/list/kill_counts = list()
	var/list/prey_names = list()
	var/list/unlocked_aspects = list()
	var/list/aspect_slots = list(null, null)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/hunt_totals()
	var/list/totals = list()
	for(var/prey_type in kill_counts)
		var/root = z121_bow_prey_root(prey_type)
		if(root)
			totals[root] += kill_counts[prey_type]
	return totals

/datum/z121_bow_aspect/proc/member_counts(list/totals)
	var/list/counts = list()
	for(var/root in members)
		counts[members[root]] += totals[root] || 0
	return counts

/datum/z121_bow_aspect/proc/total_kills(list/totals)
	. = 0
	for(var/root in members)
		. += totals[root]

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/update_unlocks()
	var/list/totals = hunt_totals()
	for(var/datum/z121_bow_aspect/aspect as anything in z121_bow_aspects())
		if(aspect in unlocked_aspects)
			continue
		if(aspect.total_kills(totals) >= aspect.required_kills)
			unlocked_aspects += aspect
			if(authorized(hand_holder))
				to_chat(hand_holder, span_notice("[src]的弓背上浮起一道新纹路。已解锁「[aspect.display_name]」。"))

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/record_kill(mob/living/prey)
	kill_counts[prey.type]++
	if(!prey_names[prey.type])
		var/label = initial(prey.name)
		var/mob/living/carbon/human/human_type = /mob/living/carbon/human
		if(ishuman(prey) && label == initial(human_type.name))
			var/mob/living/carbon/human/npc = prey
			label = get_job_title_display(npc.job)
			if(!label || label == npc.job)
				label = npc.real_name
		var/display_name = get_species_display_name(label)
		if(ishuman(prey) && display_name == label && prey.real_name && length_char(prey.real_name) < length(prey.real_name) && length(label) == length_char(label))
			display_name = get_species_display_name(prey.real_name)
		prey_names[prey.type] = display_name
	update_unlocks()
	if(adjustment_panel)
		addtimer(CALLBACK(src, PROC_REF(refresh_panel)), 0, TIMER_UNIQUE)

/obj/projectile/bullet/z121_magic_arrow
	var/datum/weakref/source_bow
	var/datum/weakref/original_archer
	var/mob/living/impact_target
	var/hit_confirmed = FALSE
	var/damage_started = FALSE
	var/obj/item/bodypart/impact_limb
	var/list/wounds_before_hit

/obj/projectile/bullet/z121_magic_arrow/proc/prepare_hunt(obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow, mob/living/archer)
	source_bow = WEAKREF(bow)
	original_archer = WEAKREF(archer)
	configure_flight(archer)

/obj/projectile/bullet/z121_magic_arrow/proc/is_prey(mob/living/victim, mob/living/archer)
	if(QDELETED(archer) || QDELETED(victim) || victim == archer || victim.stat == DEAD || victim.key || victim.mind?.key || (locate(/obj/shapeshift_holder) in victim) || (victim.summoner && (victim.summoner == archer.name || victim.summoner == archer.real_name)))
		return FALSE
	// 召唤物可继承公共 neutral 阵营，优先使用实际召唤关系判断敌我。
	var/datum/component/conjured_minion/minion = victim.GetComponent(/datum/component/conjured_minion)
	var/mob/living/master = minion?.summoner_ref?.resolve()
	if(istype(victim, /mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser))
		var/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser/dryad = victim
		master = dryad.owner_mob || master
	if(istype(victim, /mob/living/carbon/human/species/skeleton/npc/summoned))
		var/mob/living/carbon/human/species/skeleton/npc/summoned/skeleton = victim
		master = skeleton.caster || master
	if(master == archer || ("[archer.real_name]_faction" in victim.faction) || (master && (allied_summoner(master, archer) || allied_summoner(victim, archer))))
		return FALSE
	if(ishuman(victim))
		var/mob/living/carbon/human/npc = victim
		if(npc.last_mind?.key || npc.stored_mob || ((archer.name in npc.friends) || (archer.real_name in npc.friends)))
			return FALSE
		if(istype(npc, /mob/living/carbon/human/species/wildshape/white_stag))
			return istype(npc.ai_controller, /datum/ai_controller/white_stag) && !npc.faction_check_mob(archer)
		if(npc.mode == NPC_AI_OFF)
			return FALSE
		if(master)
			return TRUE
		return !npc.faction_check_mob(archer) && (npc.aggressive || (archer in npc.enemies))
	if(!istype(victim, /mob/living/simple_animal/hostile))
		return FALSE
	var/mob/living/simple_animal/hostile/beast = victim
	var/static/list/livestock = typecacheof(list(
		/mob/living/simple_animal/hostile/retaliate/rogue/chicken,
		/mob/living/simple_animal/hostile/retaliate/rogue/cow,
		/mob/living/simple_animal/hostile/retaliate/rogue/bull,
		/mob/living/simple_animal/hostile/retaliate/rogue/goat,
		/mob/living/simple_animal/hostile/retaliate/rogue/goatmale,
		/mob/living/simple_animal/hostile/retaliate/rogue/trufflepig,
		/mob/living/simple_animal/hostile/retaliate/rogue/swine,
	))
	if(is_type_in_typecache(beast, livestock) || istype(beast, /mob/living/simple_animal/hostile/retaliate/rogue/white_stag_corpse) || beast.tame || (beast.owner && !master) || ((archer.name in beast.friends) || (archer.real_name in beast.friends)) || beast.GetComponent(/datum/component/precious_creature))
		return FALSE
	if(master)
		return TRUE
	if(beast.faction_check_mob(archer))
		return FALSE
	if(z121_bow_prey_root(beast.type))
		return TRUE
	if(istype(beast, /mob/living/simple_animal/hostile/retaliate))
		var/mob/living/simple_animal/hostile/retaliate/retaliator = beast
		if(retaliator.aggressive || retaliator.target == archer || (archer in retaliator.enemies))
			return TRUE
		var/datum/ai_controller/ai = retaliator.ai_controller
		if(!ai)
			return FALSE
		if(ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET] == archer || (archer in ai.blackboard[BB_BASIC_MOB_RETALIATE_LIST]))
			return TRUE
		// 泥沼爬蛛等由新 AI 主动搜敌，而旧 aggressive 字段仍为零。
		var/datum/targetting_datum/targetting = ai.blackboard[BB_TARGETTING_DATUM]
		return (locate(/datum/ai_planning_subtree/simple_find_target) in ai.planning_subtrees) && targetting?.can_attack(retaliator, archer)
	return TRUE

/obj/projectile/bullet/z121_magic_arrow/proc/allied_summoner(mob/living/master, mob/living/archer)
	if(master == archer || (archer.name in master.faction) || (archer.real_name in master.faction))
		return TRUE
	if(ishuman(master))
		var/mob/living/carbon/human/leader = master
		if((archer.name in leader.friends) || (archer.real_name in leader.friends))
			return TRUE
	if(ishuman(archer))
		var/mob/living/carbon/human/host = archer
		if((master.name in host.friends) || (master.real_name in host.friends))
			return TRUE
	// 玩家通用阵营 neutral 不能区分两个互相作战的召唤师。
	var/list/shared = master.faction & archer.faction
	shared -= "neutral"
	return length(shared) > 0

/obj/projectile/bullet/z121_magic_arrow/on_hit(atom/target, blocked = FALSE)
	. = ..()
	hit_confirmed = target == impact_target && damage > 0 && !nodamage && . != BULLET_ACT_BLOCK
	var/mob/living/archer = firer
	if(istype(archer) && archer.mind && isliving(target))
		var/mob/living/victim = target
		if(victim.stat != DEAD && can_train_combat_skill(archer, /datum/skill/combat/bows, SKILL_LEVEL_EXPERT))
			archer.mind.add_sleep_experience(/datum/skill/combat/bows, archer.STAINT * 4)

/obj/projectile/bullet/z121_magic_arrow/proc/on_prey_damage(mob/living/victim, amount, kind, zone)
	SIGNAL_HANDLER
	if(!hit_confirmed || amount <= 0 || kind != damage_type || damage_started)
		return
	damage_started = TRUE
	if(iscarbon(victim))
		// 此时已确定实际命中部位，尚未结算本箭的部位伤害和创伤。
		impact_limb = victim.get_bodypart(check_zone(zone))
		for(var/datum/wound/wound as anything in impact_limb?.wounds)
			LAZYSET(wounds_before_hit, wound, wound.whp)

/obj/projectile/bullet/z121_magic_arrow/proc/worsened_impact_wound()
	for(var/datum/wound/wound as anything in impact_limb?.wounds)
		if(!(wound in wounds_before_hit) || wound.whp > wounds_before_hit[wound])
			return TRUE
	return FALSE

/obj/projectile/bullet/z121_magic_arrow/proc/on_prey_death(mob/living/victim)
	SIGNAL_HANDLER
	if(damage_started && hit_confirmed && victim == impact_target && !impact_killed)
		impact_killed = TRUE
		if(eligible_prey)
			var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = source_bow?.resolve()
			bow?.record_kill(victim)

/obj/projectile/bullet/z121_magic_arrow/proc/end_impact()
	if(impact_target)
		UnregisterSignal(impact_target, list(COMSIG_MOB_APPLY_DAMGE, COMSIG_LIVING_DEATH))
		impact_target = null
	hit_confirmed = FALSE
	damage_started = FALSE
	eligible_prey = FALSE
	impact_killed = FALSE
	impact_limb = null
	wounds_before_hit = null

/obj/projectile/bullet/z121_magic_arrow/Destroy()
	end_impact()
	return ..()
