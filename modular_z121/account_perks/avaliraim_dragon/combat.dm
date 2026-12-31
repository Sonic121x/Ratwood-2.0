// 冷却随心智保留，不会因还原和再次化龙而刷新。
/datum/mind/var/tmp/z121_dragon_breath_ready = 0

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_can_target(atom/target, distance)
	if(!z121_dragon_can_act() || lying || !(mobility_flags & MOBILITY_USE) || next_move > world.time)
		return FALSE
	if(QDELETED(target) || src == target || (!isturf(target) && !isturf(target.loc)))
		return FALSE
	if(z != target.z || get_dist(src, target) > distance || !(target in view(distance, src)))
		return FALSE
	if(ismob(target))
		var/mob/living/victim = target
		if(!istype(victim) || victim.stat == DEAD)
			return FALSE
		if(HAS_TRAIT(src, TRAIT_PACIFISM))
			to_chat(src, span_warning("我不想伤害别人。"))
			return FALSE
	return TRUE

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_claw(mob/living/target as mob in oview(1))
	set name = "轻爪"
	set category = "RoleUnique.化龙"
	set desc = "用小爪子轻挠一个近身目标。"
	if(!istype(target) || !z121_dragon_can_target(target, 1) || !Adjacent(target))
		return
	face_atom(target)
	changeNext_move(8)
	do_attack_animation_simple(target, ATTACK_EFFECT_CLAW, FALSE)
	visible_message(span_warning("[src]挥爪挠了一下[target]！"), span_notice("我用小爪子挠了一下[target]。"))
	log_combat(src, target, "用幼龙的爪子轻挠了")
	var/armor_block = target.run_armor_check(BODY_ZONE_CHEST, "slash", damage = 4, no_debuff = TRUE)
	target.apply_damage(4, BRUTE, BODY_ZONE_CHEST, armor_block)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_breath(atom/target as mob|obj|turf in view(2))
	set name = "幼龙吐息"
	set category = "RoleUnique.化龙"
	set desc = "向两格内的目标吐出一小团火星。可以轻微灼伤对手，或点燃指定的蜡烛、火把和篝火。每三秒可用一次。"
	if(!z121_dragon_can_target(target, 2))
		return
	if(world.time < mind.z121_dragon_breath_ready)
		to_chat(src, span_notice("还得再喘口气。"))
		return
	if(isobj(target) && !z121_dragon_can_light(target))
		to_chat(src, span_warning("我只能点燃尚未燃起、有燃料的蜡烛、火把和篝火。"))
		return
	// 逐格检查途中障碍及斜角。只对选中的实体结算一次，沿途的地面和物品不会被引燃。
	var/list/path = get_line(src, target)
	for(var/i = 2; i <= length(path); i++)
		var/turf/tile = path[i]
		if(!tile.Adjacent(path[i - 1]) || tile.is_blocked_turf(exclude_mobs = TRUE, ignore_atoms = list(target)))
			to_chat(src, span_warning("有东西挡住了我的吐息。"))
			return
	mind.z121_dragon_breath_ready = world.time + 3 SECONDS
	face_atom(target)
	changeNext_move(8)
	var/obj/effect/temp_visual/z121_dragon_spark/fire = new(get_turf(target))
	fire.pixel_x += (x - target.x) * world.icon_size
	fire.pixel_y += (y - target.y) * world.icon_size
	animate(fire, pixel_x = initial(fire.pixel_x), pixel_y = initial(fire.pixel_y), time = 3)
	visible_message(span_notice("[src]鼓起腮帮，喷出了一小团火星。"), span_notice("我呼出一小团火星。"))
	if(isliving(target))
		var/mob/living/victim = target
		log_combat(src, victim, "用幼龙吐息灼烧了")
		to_chat(victim, span_warning("[src]的吐息烫到了我！"))
		var/armor_block = victim.run_armor_check(BODY_ZONE_CHEST, "fire", blade_dulling = BCLASS_BURN, damage = 3, no_debuff = TRUE)
		victim.apply_damage(3, BURN, BODY_ZONE_CHEST, armor_block)
	else if(isobj(target) && target.fire_act())
		visible_message(span_notice("[target]燃了起来。"))

// 只允许明确的灯具和普通营火。排除火刑架、容器内物品和任意可燃物。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_can_light(obj/target)
	var/list/campfires = list(
		/obj/machinery/light/rogue/campfire,
		/obj/machinery/light/rogue/campfire/densefire,
		/obj/machinery/light/rogue/campfire/longlived,
	)
	if(istype(target, /obj/item/candle))
		var/obj/item/candle/candle = target
		return !candle.lit && candle.wax > 0
	if(target.type == /obj/item/flashlight/flare/torch || istype(target, /obj/item/flashlight/flare/torch/metal))
		var/obj/item/flashlight/flare/torch/torch = target
		return !torch.on && torch.fuel > 0
	if(istype(target, /obj/machinery/light/rogue/torchholder))
		var/obj/machinery/light/rogue/torchholder/holder = target
		return !holder.on && holder.torchy?.fuel > 0
	if(istype(target, /obj/machinery/light/rogue/candle) || (target.type in campfires))
		var/obj/machinery/light/rogue/lamp = target
		return !lamp.on && (lamp.fueluse > 0 || initial(lamp.fueluse) == 0)
	return FALSE

// 仅借用火星的图像，原生 sparks 会加热地面并触发整格 spark_act()。
/obj/effect/temp_visual/z121_dragon_spark
	name = "小火星"
	icon = 'icons/effects/64x64.dmi'
	icon_state = "sparks"
	pixel_x = -16
	pixel_y = -16
	duration = 5
