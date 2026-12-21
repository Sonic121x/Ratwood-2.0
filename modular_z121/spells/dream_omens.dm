/datum/dream_omens_handler/var/list/death_tolls = list()

/datum/dream_omens_handler/proc/register_death_omens()
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(on_mob_death))

/datum/dream_omens_handler/proc/on_mob_death(datum/source, mob/victim, gibbed)
	SIGNAL_HANDLER
	if(ishuman(victim) && (victim.client || victim.mind?.key))
		handle_death(victim)
	if(!SSticker.HasRoundStarted())
		return
	// 本分支未登记原版坚守之梦的击杀统计。只在梦境中汇总已知类别，不改动全局回合数据。
	var/static/list/categories = list(
		/mob/living/carbon/human/species/human/northern/highwayman = "STATS_KILLED_HIGHWAYMEN",
		/mob/living/carbon/human/species/human/northern/bog_deserters = "STATS_KILLED_BOGMEN",
		/mob/living/carbon/human/species/elf/dark/drowraider = "STATS_KILLED_DROWS",
		/mob/living/carbon/human/species/npc/deadite = "STATS_KILLED_DEADITES",
		/mob/living/carbon/human/species/goblin/npc = "STATS_KILLED_GOBLINS",
		/mob/living/carbon/human/species/orc/npc = "STATS_KILLED_ORCS",
		/mob/living/simple_animal/hostile/retaliate/rogue/orc = "STATS_KILLED_ORCS",
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal = "STATS_KILLED_INFERNALS",
		/mob/living/simple_animal/hostile/retaliate/rogue/elemental = "STATS_KILLED_ELEMENTALS",
		/mob/living/simple_animal/hostile/retaliate/rogue/fae = "STATS_KILLED_FAE",
		/mob/living/simple_animal/hostile/retaliate/rogue/troll = "STATS_KILLED_TROLLMINOTAUR",
		/mob/living/simple_animal/hostile/retaliate/rogue/minotaur = "STATS_KILLED_TROLLMINOTAUR",
		/mob/living/simple_animal/hostile/retaliate/rogue/dragon = "STATS_KILLED_DRAKKYN",
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = "STATS_KILLED_LESSER_BEASTS",
		/mob/living/simple_animal/hostile/retaliate/rogue/fox = "STATS_KILLED_LESSER_BEASTS",
		/mob/living/simple_animal/hostile/retaliate/rogue/boar = "STATS_KILLED_GREATER_BEASTS",
		/mob/living/simple_animal/hostile/retaliate/rogue/fogbeast = "STATS_KILLED_GREATER_BEASTS",
		/mob/living/simple_animal/hostile/retaliate/rogue/cow = "STATS_KILLED_LIVESTOCK",
		/mob/living/simple_animal/hostile/retaliate/rogue/bull = "STATS_KILLED_LIVESTOCK",
		/mob/living/simple_animal/hostile/retaliate/rogue/chicken = "STATS_KILLED_LIVESTOCK",
		/mob/living/simple_animal/hostile/retaliate/rogue/goat = "STATS_KILLED_LIVESTOCK",
		/mob/living/simple_animal/hostile/retaliate/rogue/goatmale = "STATS_KILLED_LIVESTOCK",
		/mob/living/simple_animal/hostile/retaliate/rogue/swine = "STATS_KILLED_LIVESTOCK",
	)
	for(var/mob_type in categories)
		if(istype(victim, mob_type))
			death_tolls[categories[mob_type]] += 1
			break

/datum/dream_omens_handler/proc/get_death_toll(id)
	return isnull(GLOB.azure_round_stats[id]) ? death_tolls[id] : GLOB.azure_round_stats[id]

// 只在水中处理确实造成缺氧时留下溺水预兆，排除尸体、屏息和水下呼吸。
/mob/living/carbon/human/handle_inwater(turf/onturf, extinguish = TRUE, force_drown = FALSE)
	if(stat == DEAD || !(client || mind?.key))
		return ..()
	var/previous_oxy_loss = getOxyLoss()
	. = ..()
	if(!QDELETED(src) && getOxyLoss() > previous_oxy_loss)
		GLOB.dream_omens_handler.handle_drown(src)
