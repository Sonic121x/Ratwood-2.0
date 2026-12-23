// 只描述踩踏风险。相同地格可叠加不同机关，藤蔓另有一格触发范围。
#define Z121_TRAP_RUNE (1<<0)
#define Z121_TRAP_BLOOD (1<<1)
#define Z121_TRAP_BEAR (1<<2)
#define Z121_TRAP_PLATE (1<<3)
#define Z121_TRAP_FAE (1<<4)
#define Z121_TRAP_SPIKE (1<<5)
#define Z121_TRAP_WIRE (1<<6)
#define Z121_TRAP_MINE (1<<7)
#define Z121_TRAP_ICE (1<<8)
#define Z121_TRAP_THORN (1<<9)
#define Z121_TRAP_VINE (1<<10)
#define Z121_TRAP_VINE_DORMANT (1<<11)
#define Z121_TRAP_MANEATER (1<<12)
#define Z121_TRAP_MANEATER_RUN (1<<13)
#define Z121_TRAP_CAMPFIRE (1<<14)
#define Z121_TRAP_MAGIC_CAMPFIRE (1<<15)
#define Z121_TRAP_FIRE_FIXTURE (1<<16)
#define Z121_TRAP_INK_CLOG (1<<17)
#define Z121_TRAP_INK_SPIKE (1<<18)
#define Z121_TRAP_INK (Z121_TRAP_INK_CLOG | Z121_TRAP_INK_SPIKE)
#define Z121_TRAP_CONTACT_FIRE (Z121_TRAP_CAMPFIRE | Z121_TRAP_MAGIC_CAMPFIRE | Z121_TRAP_FIRE_FIXTURE)

// 扫描先查类型表再核对火源。墨迹的效果还与踩入者有关，留给 z121_trap_kind 判断。
/proc/z121_trap_candidate(obj/hazard)
	var/static/list/kinds
	if(!kinds)
		var/list/families = list(
			/obj/machinery/light/rogue = Z121_TRAP_FIRE_FIXTURE,
			/obj/structure/rune_ward/stun = Z121_TRAP_RUNE,
			/obj/structure/rune_ward/fire = Z121_TRAP_RUNE,
			/obj/structure/rune_ward/chill = Z121_TRAP_RUNE,
			/obj/structure/rune_ward/damage = Z121_TRAP_RUNE,
			/obj/structure/rune_ward/zizo = Z121_TRAP_BLOOD,
			/obj/item/restraints/legcuffs/beartrap = Z121_TRAP_BEAR,
			/obj/structure/trap/stun = Z121_TRAP_PLATE,
			/obj/structure/trap/fire = Z121_TRAP_PLATE,
			/obj/structure/trap/chill = Z121_TRAP_PLATE,
			/obj/structure/trap/damage = Z121_TRAP_PLATE,
			/obj/structure/trap/saw_blades = Z121_TRAP_PLATE,
			/obj/structure/trap/bomb = Z121_TRAP_PLATE,
			/obj/structure/trap/flame = Z121_TRAP_PLATE,
			/obj/structure/trap/shock = Z121_TRAP_PLATE,
			/obj/structure/trap/wall_projectile = Z121_TRAP_PLATE,
			/obj/structure/trap/rock_fall = Z121_TRAP_PLATE,
			/obj/structure/trap/water = Z121_TRAP_PLATE,
			/obj/structure/trap/curse = Z121_TRAP_PLATE,
			/obj/structure/trap/bogtrap = Z121_TRAP_PLATE,
			/obj/fae_trickery_trap = Z121_TRAP_FAE,
			/obj/structure/spike_pit = Z121_TRAP_SPIKE,
			/obj/item/tripwire = Z121_TRAP_WIRE,
			/obj/effect/mine/explosive = Z121_TRAP_MINE,
			/obj/effect/mine/stun = Z121_TRAP_MINE,
			/obj/effect/mine/kickmine = Z121_TRAP_MINE,
			/obj/effect/verglas = Z121_TRAP_ICE,
			/obj/effect/ink_trail = Z121_TRAP_INK,
			/obj/structure/flora/roguegrass/thorn_bush = Z121_TRAP_THORN,
			/obj/structure/flora/grass/tangler/real = Z121_TRAP_VINE,
			/obj/structure/flora/roguegrass/maneater/real = Z121_TRAP_MANEATER)
		kinds = list()
		for(var/family in families)
			for(var/path in typesof(family))
				kinds[path] = families[family]
	var/kind = kinds[hazard.type]
	if(kind != Z121_TRAP_FIRE_FIXTURE)
		return kind
	// 原生 Crossed 只在踩入时点燃。烤炉覆写为空，壁炉和烛火等由 crossfire 排除。
	// 不缓存开关状态，制作、雨水、踢熄和重新点火都可以改变同一个实例。
	var/obj/machinery/light/rogue/source = hazard
	if(!source.on || !source.crossfire || istype(source, /obj/machinery/light/rogue/oven))
		return 0
	if(istype(source, /obj/machinery/light/rogue/campfire/create_campfire))
		return Z121_TRAP_MAGIC_CAMPFIRE
	if(istype(source, /obj/machinery/light/rogue/campfire))
		return Z121_TRAP_CAMPFIRE
	return kind

// 显形只解除距离要求，视线、光照和隐形等级仍由调用者检查。
/proc/z121_trap_hidden(obj/hazard, mob/living/carbon/human/observer)
	switch(z121_trap_candidate(hazard))
		if(Z121_TRAP_PLATE)
			var/obj/structure/trap/bogtrap/snare = hazard
			if(istype(snare) && observer.client && snare.personal_reveal_images?[observer.client])
				return FALSE
			return hazard.alpha < 200 // 原生 flare 显形时为 200，重新布设后降为 35。
		if(Z121_TRAP_BLOOD, Z121_TRAP_BEAR, Z121_TRAP_FAE, Z121_TRAP_WIRE)
			return hazard.alpha < 255
		if(Z121_TRAP_VINE)
			// 初始外观为下划线版本，休眠后使用连字符版本。
			return hazard.icon_state == "tangler_hidden" || hazard.icon_state == "tangler-hidden"
		if(Z121_TRAP_MANEATER)
			return hazard.icon_state == "maneater-hidden"
	return FALSE

// 状态效果和临时法术也能赋予反魔或轻步，不能依赖它们规划路线。
/proc/z121_trap_stable_trait(mob/living/carbon/human/walker, trait)
	var/list/sources = walker.status_traits?[trait]
	if(!length(sources))
		return FALSE
	if(z121_practice_permanent(sources))
		return TRUE
	var/static/list/other_sources = list(SPECIES_TRAIT, TRAUMA_TRAIT, "z121_practice",
		"[/datum/antagonist/maniac]", "[/datum/special_trait/lightstep]", "[/datum/magic_item/superior/featherstep]")
	for(var/source in sources)
		if(source in other_sources)
			return TRUE
	return FALSE

// 临时飞行可能因受击、出手或耐力耗尽而中止，不能用来规划穿过机关的路线。
/proc/z121_trap_above_ground(mob/living/carbon/human/walker, modes = FLYING|FLOATING)
	if(!(walker?.movement_type & modes))
		return FALSE
	return !walker.has_status_effect(/datum/status_effect/buff/fly) && !walker.has_status_effect(/datum/status_effect/debuff/harpy_flight) && !walker.has_status_effect(/datum/status_effect/debuff/harpy_passenger)

// 只读原生触发条件。不能调用 Crossed、examine 或反魔判定，不能把临时冷却当成已解除。
// 生成前 walker 为空，不借用观察者的通行权限。跑步和潜行风险交给实际步法决定。
/proc/z121_trap_kind(obj/hazard, mob/living/carbon/human/walker)
	if(QDELETED(hazard) || !isturf(hazard.loc))
		return 0
	var/kind = z121_trap_candidate(hazard)
	switch(kind)
		if(Z121_TRAP_INK)
			// 墨之祝福直接改变原物件的外观和效果。每次看见时按当前颜色重判。
			var/obj/effect/ink_trail/ink = hazard
			switch(ink.z121_paint_mode())
				if("尖刺")
					return Z121_TRAP_INK_SPIKE
				if("普通")
					if(!walker || !ink.z121_ink_attuned(walker))
						return Z121_TRAP_INK_CLOG
			return 0
		if(Z121_TRAP_RUNE, Z121_TRAP_BLOOD)
			var/obj/structure/rune_ward/ward = hazard
			if(kind == Z121_TRAP_BLOOD)
				var/obj/structure/rune_ward/zizo/sigil = ward
				if(sigil.charges <= 0)
					return 0
			if(walker)
				if(ward.owner_ref?.resolve() == walker || ward.is_ally(walker))
					return 0
				var/datum/action/cooldown/spell/touch/rune_ward/spell = ward.spell_ref?.resolve()
				if(spell && (walker.real_name in spell.allowed_names))
					return 0
				// 反魔信号早于飞行与特性豁免，可能消耗护盾或触发其他效果。
				if(ward.checks_antimagic)
					if(walker.comp_lookup?[COMSIG_MOB_RECEIVE_MAGIC])
						return kind
					if(z121_trap_stable_trait(walker, TRAIT_ANTIMAGIC))
						return 0
				if(z121_trap_above_ground(walker))
					return 0
		if(Z121_TRAP_PLATE)
			var/obj/structure/trap/plate = hazard
			if(!plate.armed || plate.charges <= 0 || plate.type == /obj/structure/trap/bogtrap)
				return 0
			if(istype(plate, /obj/structure/trap/wall_projectile))
				var/obj/structure/trap/wall_projectile/launcher = plate
				if(!launcher.home_wall || !ispath(launcher.fired, /obj/projectile))
					return 0
			if(walker)
				var/obj/structure/trap/bogtrap/snare = plate
				if(istype(snare) && snare.is_trap_exception(walker))
					return 0
				if(is_type_in_typecache(walker, plate.ignore_typecache) || (walker.mind in plate.immune_minds))
					return 0
				if(plate.activate_for_typecache && !is_type_in_typecache(walker, plate.activate_for_typecache))
					return 0
				if(plate.checks_antimagic)
					if(walker.comp_lookup?[COMSIG_MOB_RECEIVE_MAGIC])
						return kind
					if(z121_trap_stable_trait(walker, TRAIT_ANTIMAGIC))
						return 0
				if(!plate.lightstep_resistant && z121_trap_stable_trait(walker, TRAIT_LIGHT_STEP))
					return 0
		if(Z121_TRAP_BEAR)
			var/obj/item/restraints/legcuffs/beartrap/jaws = hazard
			if(!jaws.armed || z121_trap_above_ground(walker))
				return 0
			var/obj/vehicle/vehicle = walker?.buckled
			if(istype(vehicle) && !vehicle.are_legs_exposed)
				return 0
		if(Z121_TRAP_FAE)
			var/obj/fae_trickery_trap/fae = hazard
			if(!fae.owner || fae.owner == walker || walker?.is_clanmate(fae.owner))
				return 0
		if(Z121_TRAP_SPIKE)
			if(z121_trap_above_ground(walker))
				return 0
		if(Z121_TRAP_WIRE)
			var/obj/item/tripwire/wire = hazard
			if(QDELETED(wire.payload))
				return 0
		if(Z121_TRAP_MINE)
			var/obj/effect/mine/mine = hazard
			if(mine.triggered || z121_trap_above_ground(walker, FLYING))
				return 0
			if(istype(mine, /obj/effect/mine/kickmine) && walker && !walker.client)
				return 0
		if(Z121_TRAP_ICE)
			if(z121_trap_above_ground(walker, FLYING))
				return 0
		if(Z121_TRAP_THORN)
			// 原生先缠足再检查刺伤免疫。
			if(walker && walker.mob_size <= MOB_SIZE_SMALL)
				return 0
		if(Z121_TRAP_VINE)
			var/obj/structure/flora/grass/tangler/real/vine = hazard
			if(vine.obj_broken || (walker && ("plants" in walker.faction)))
				return 0
			if(!vine.aggroed)
				return Z121_TRAP_VINE_DORMANT
		if(Z121_TRAP_MANEATER)
			var/obj/structure/flora/roguegrass/maneater/real/plant = hazard
			if(plant.obj_broken || (walker && plant.planter == walker))
				return 0
			if(walker && !walker.ambushable && !walker.reagents?.has_reagent(/datum/reagent/monster_repel_potion))
				return 0
			if(walker && HAS_TRAIT(walker, TRAIT_LOCAL_KNOWLEDGE))
				return Z121_TRAP_MANEATER_RUN
	return kind || 0
