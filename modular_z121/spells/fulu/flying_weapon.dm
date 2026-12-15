#define FULU_WEAPON_RANGE 6
#define FULU_WEAPON_RISE_TIME (0.5 SECONDS)

/obj/projectile/on_hit(atom/target, blocked = FALSE)
	. = ..()
	if(isliving(firer) && isliving(target) && !nodamage && damage > 0)
		SEND_SIGNAL(firer, COMSIG_Z121_FULU_RANGED_HIT, target)

/datum/action/cooldown/spell/z121_fulu/ingot
	name = "元宝灵符"
	desc = "手执此符，可御使另一只手中或身旁地上的一把近战兵器。兵器环身盘旋三十秒，自动追击距你六格以内的交战者或敌对怪物，每两秒最多一击，同时只能御一兵。"
	button_icon_state = "ingot"
	edict = "元宝听令，遣将役兵。去！"
	var/obj/effect/z121_flying_weapon/flight
	var/list/opponents = list()

/datum/action/cooldown/spell/z121_fulu/ingot/Grant(mob/grant_to)
	var/already_granted = owner == grant_to
	. = ..()
	if(!isliving(owner) || already_granted)
		return
	var/mob/living/fighter = owner
	fighter.request_attack_relay()
	RegisterSignal(fighter, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_Z121_FULU_RANGED_HIT), PROC_REF(remember_opponent))
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_weapon_attack))
	RegisterSignal(fighter, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(on_unarmed_attack))

/datum/action/cooldown/spell/z121_fulu/ingot/Remove(mob/living/remove_from)
	if(isliving(owner))
		var/mob/living/fighter = owner
		UnregisterSignal(fighter, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_Z121_FULU_RANGED_HIT, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK))
		fighter.release_attack_relay()
	QDEL_NULL(flight)
	opponents.Cut()
	return ..()

/datum/action/cooldown/spell/z121_fulu/ingot/proc/remember_opponent(datum/source, mob/living/enemy)
	SIGNAL_HANDLER
	if(!isliving(enemy) || enemy == owner)
		return
	for(var/datum/weakref/ref as anything in opponents)
		if(opponents[ref] <= world.time || !ref.resolve())
			opponents -= ref
	opponents[WEAKREF(enemy)] = world.time + 15 SECONDS

/datum/action/cooldown/spell/z121_fulu/ingot/proc/on_weapon_attack(datum/source, mob/living/enemy, mob/living/user, obj/item/weapon)
	SIGNAL_HANDLER
	if(weapon?.force > 0)
		remember_opponent(source, enemy)

/datum/action/cooldown/spell/z121_fulu/ingot/proc/on_unarmed_attack(mob/living/fighter, atom/enemy)
	SIGNAL_HANDLER
	if(fighter.cmode && fighter.used_intent?.type != INTENT_HELP)
		remember_opponent(fighter, enemy)

/datum/action/cooldown/spell/z121_fulu/ingot/release(mob/living/carbon/human/user, atom/target)
	if(!QDELETED(flight))
		to_chat(user, span_warning("我已在御使一把兵器。"))
		return FALSE
	var/obj/item/rogueweapon/weapon = target
	if(target == user)
		weapon = user.get_inactive_held_item()
	if(!istype(weapon) || weapon.force <= 0 || weapon.anchored || weapon.throwing || weapon.is_embedded || (weapon.item_flags & DROPDEL) || !(user.is_holding(weapon) || (isturf(weapon.loc) && user.Adjacent(weapon))))
		to_chat(user, span_warning("须选手中或旁边地上的一把近战兵器。"))
		return FALSE
	flight = new(get_turf(user), user, weapon, src)
	return !QDELETED(flight)

/obj/effect/z121_flying_weapon
	name = "符箓御兵"
	density = FALSE
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE_UPPER
	var/mob/living/carbon/human/master
	var/obj/item/rogueweapon/armament
	var/datum/action/cooldown/spell/z121_fulu/ingot/formula
	var/mob/living/quarry
	var/next_attack = 0
	var/hovering = FALSE
	/// 每次离开盘旋轨道单独记一击，返航前关闭，观察者无需查询追踪对象。
	var/datum/z121_fight_wave/artifact/z121_attack_wave

/obj/effect/z121_flying_weapon/Initialize(mapload, mob/living/carbon/human/user, obj/item/rogueweapon/weapon, datum/action/cooldown/spell/z121_fulu/ingot/source)
	. = ..()
	if(!user || !weapon || !source)
		return INITIALIZE_HINT_QDEL
	var/turf/start = get_turf(weapon)
	if(!start || !isturf(loc))
		return INITIALIZE_HINT_QDEL
	pixel_x = (start.x - x) * world.icon_size + weapon.pixel_x
	pixel_y = (start.y - y) * world.icon_size + weapon.pixel_y
	if(user.is_holding(weapon))
		if(!user.transferItemToLoc(weapon, src))
			to_chat(user, span_warning("这把兵器离不开我的手。"))
			return INITIALIZE_HINT_QDEL
	else
		weapon.forceMove(src)
	if(QDELETED(weapon) || weapon.loc != src)
		return INITIALIZE_HINT_QDEL
	master = user
	armament = weapon
	formula = source
	var/mutable_appearance/weapon_image = new(weapon.appearance)
	weapon_image.plane = FLOAT_PLANE
	weapon_image.layer = FLOAT_LAYER
	weapon_image.pixel_x = 0
	weapon_image.pixel_y = 0
	weapon_image.filters += filter(type = "outline", size = 1, color = GLOW_COLOR_WARD)
	add_overlay(weapon_image)
	rise_into_orbit()
	RegisterSignal(user, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING), PROC_REF(end_flight))
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(follow_master))
	RegisterSignal(weapon, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED), PROC_REF(end_flight))
	START_PROCESSING(SSfastprocess, src)
	QDEL_IN(src, 30 SECONDS)

/obj/effect/z121_flying_weapon/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	z121_end_attack_wave()
	animate(src)
	if(formula?.flight == src)
		formula.flight = null
	if(master)
		UnregisterSignal(master, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED))
	if(armament)
		UnregisterSignal(armament, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED))
		if(!QDELETED(armament) && armament.loc == src)
			armament.forceMove(get_turf(master) || get_turf(src))
			if(!QDELETED(master))
				master.put_in_hands(armament)
	armament = null
	quarry = null
	formula = null
	master = null
	return ..()

/obj/effect/z121_flying_weapon/proc/end_flight()
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/z121_flying_weapon/proc/z121_end_attack_wave()
	z121_attack_wave?.close_flight()
	z121_attack_wave = null

/obj/effect/z121_flying_weapon/proc/follow_master()
	SIGNAL_HANDLER
	var/turf/home = get_turf(master)
	if(hovering && home && loc != home)
		glide_size = master.glide_size
		forceMove(home)

/obj/effect/z121_flying_weapon/proc/rise_into_orbit()
	hovering = TRUE
	glide_size = master.glide_size
	// 与万箭齐发相同，先从兵器所在处浮起，再沿宽 48、高 32 像素的椭圆运行。
	animate(src, pixel_x = 0, pixel_y = 28, time = FULU_WEAPON_RISE_TIME, easing = SINE_EASING)
	next_attack = max(next_attack, world.time + FULU_WEAPON_RISE_TIME)
	addtimer(CALLBACK(src, PROC_REF(animate_orbit)), FULU_WEAPON_RISE_TIME)

/obj/effect/z121_flying_weapon/proc/animate_orbit()
	if(QDELETED(src) || !hovering)
		return
	// 动画在客户端循环。施法者走动时只更新中心地格，盘旋动作不会从头播放。
	for(var/segment in 1 to 16)
		var/angle = 360 * segment / 16
		var/hover_x = round(sin(angle) * 24)
		var/hover_y = 12 + round(cos(angle) * 16)
		if(segment == 1)
			animate(src, pixel_x = hover_x, pixel_y = hover_y, time = 0.2 SECONDS, loop = -1)
		else
			animate(pixel_x = hover_x, pixel_y = hover_y, time = 0.2 SECONDS)

/obj/effect/z121_flying_weapon/proc/is_enemy(mob/living/candidate)
	return z121_flying_weapon_enemy(master, candidate, formula.opponents)

/proc/z121_flying_weapon_enemy(mob/living/master, mob/living/candidate, list/opponents)
	if(QDELETED(candidate) || candidate == master || candidate.stat == DEAD || (candidate.status_flags & GODMODE))
		return FALSE
	if(opponents[WEAKREF(candidate)] > world.time)
		return TRUE
	if(ishuman(candidate))
		var/mob/living/carbon/human/foe = candidate
		return !foe.ckey && foe.target == master
	var/mob/living/simple_animal/hostile/monster = candidate
	if(!istype(monster) || monster.client || !monster.CanAttack(master))
		return FALSE
	var/mob/living/simple_animal/hostile/retaliate/animal = monster
	if(istype(animal))
		return animal.aggressive || (master in animal.enemies) || animal.target == master || animal.ai_controller?.blackboard[BB_BASIC_MOB_CURRENT_TARGET] == master
	return TRUE

/obj/effect/z121_flying_weapon/proc/pick_enemy()
	var/best_distance = FULU_WEAPON_RANGE + 1
	var/mob/living/best
	for(var/mob/living/candidate in view(FULU_WEAPON_RANGE, master))
		var/distance = get_dist(master, candidate)
		if(distance >= best_distance || !is_enemy(candidate))
			continue
		if(telegraph_path_blocked(get_turf(master), get_turf(candidate)))
			continue
		best_distance = distance
		best = candidate
	return best

/obj/effect/z121_flying_weapon/process()
	if(QDELETED(master) || master.stat == DEAD || QDELETED(armament) || armament.loc != src)
		qdel(src)
		return
	var/turf/home = get_turf(master)
	if(!home)
		return
	if(hovering)
		if(loc != home)
			forceMove(home)
		if(world.time < next_attack)
			return
		quarry = pick_enemy()
		if(!quarry)
			return
		hovering = FALSE
		z121_attack_wave = new("元宝灵符", master, world.time)
		z121_attack_wave.z121_cover_rule = "orbit"
		next_attack = world.time + 2 SECONDS
		glide_size = DELAY_TO_GLIDE_SIZE(SSfastprocess.wait)
		animate(src, pixel_x = 0, pixel_y = 0, time = SSfastprocess.wait, easing = SINE_EASING)
	if(quarry && (!is_enemy(quarry) || !isturf(quarry.loc) || quarry.z != home.z || get_dist(master, quarry) > FULU_WEAPON_RANGE))
		quarry = null
	if(!quarry && z121_attack_wave)
		z121_end_attack_wave()
	var/turf/dest = quarry ? get_turf(quarry) : home
	if(loc != dest)
		var/turf/next = get_step_towards(src, dest)
		if(z != dest.z || !next || next.is_blocked_turf(exclude_mobs = TRUE, source_atom = src))
			quarry = null
			z121_end_attack_wave()
			forceMove(home)
			rise_into_orbit()
			return
		var/turf/previous = loc
		forceMove(next)
		z121_attack_wave?.observe_step(previous, src)
	if(quarry && loc == dest)
		next_attack = world.time + 2 SECONDS
		var/datum/intent/attack_style = length(armament.possible_item_intents) ? armament.possible_item_intents[1] : null
		var/blade_class = attack_style ? initial(attack_style.blade_class) : BCLASS_BLUNT
		var/datum/z121_fight_wave/wave = z121_attack_wave
		var/mob/living/victim = quarry
		var/watching = wave?.watch_spell_hit(victim)
		arcyne_strike(master, quarry, armament, armament.force_dynamic, BODY_ZONE_CHEST, blade_class, armament.armor_penetration, armament.name, skip_animation = TRUE, allow_shield_check = TRUE, damage_type = armament.damtype)
		if(watching)
			wave.UnregisterSignal(victim, COMSIG_ATOM_WAS_ATTACKED)
		z121_end_attack_wave()
		quarry = null
	if(!quarry && loc == home && !QDELETED(src))
		rise_into_orbit()

#undef FULU_WEAPON_RISE_TIME
#undef FULU_WEAPON_RANGE
