// 投射物首步可能已经撞上目标并销毁。首步碰撞和同格直击在 resolve_impact
// 确认发射，其余在原生 fire 返回时确认。请求开火、试算路径都不会触发。
/obj/projectile
	var/tmp/z121_volley_id
	var/tmp/z121_shield_stopped = FALSE

/obj/projectile/proc/z121_confirm_release()
	if(z121_volley_id || z121_serpent_cast || !z121_ranged_kind())
		return
	// 散射的各枚弹体在同拍依次 fire。只向附近会话公告一次，仍逐枚观测飞行。
	// 同拍索引只保存字符串，回执使用独立流水号，不持有射手或装备。
	var/static/next_volley = 0
	var/static/volley_tick
	var/static/list/volleys
	if(isnull(volley_tick) || volley_tick != world.time)
		volley_tick = world.time
		volleys = list()
	var/mob/living/shooter = firer
	if(!istype(shooter) || QDELETED(shooter))
		z121_volley_id = "v[++next_volley]"
		return
	var/key = "[REF(shooter)]|[fired_from ? REF(fired_from) : type]"
	z121_volley_id = volleys[key]
	if(z121_volley_id)
		return
	z121_volley_id = "v[++next_volley]"
	volleys[key] = z121_volley_id
	if(!alpha || suppressed || !isturf(shooter.loc))
		return
	for(var/mob/living/carbon/human/body in range(DEFAULT_MESSAGE_RANGE, shooter))
		if(body != shooter && body.z121_combat_ai && body.see_invisible >= invisibility)
			body.z121_combat_ai.ranged_release(shooter, src)

// 原生成功的盾牌格挡也会调用 on_hit 并返回 BULLET_ACT_HIT。只采信盾牌自己的回执。
/obj/item/rogueweapon/shield/hit_reaction(mob/living/carbon/human/owner, atom/movable/hitby, attack_text = "the projectile", final_block_chance = 0, damage = 0, attack_type = MELEE_ATTACK)
	. = ..()
	if(!. || attack_type != PROJECTILE_ATTACK || !owner?.z121_combat_ai)
		return
	var/obj/projectile/bolt = hitby
	if(istype(bolt) && bolt.z121_volley_id)
		bolt.z121_shield_stopped = TRUE
		owner.z121_combat_ai.ranged_impact(bolt, "盾牌格挡")

/obj/projectile/resolve_impact(atom/target, pointblank = FALSE)
	if(!z121_volley_id && (fired || pointblank))
		z121_confirm_release()
	if(!z121_volley_id || !ishuman(target))
		return ..()
	var/mob/living/carbon/human/victim = target
	var/datum/z121_ai_fight/session = victim.z121_combat_ai
	if(!session)
		return ..()
	z121_shield_stopped = FALSE
	var/generation = victim.z121_damage_generation
	. = ..()
	if(QDELETED(victim) || victim.z121_combat_ai != session || QDELETED(session))
		return
	// 只有本次碰撞确实进入一次本体伤害流程才确认直接命中。护甲吸收也属于命中。
	if(!z121_shield_stopped && !nodamage && damage > 0 && . == BULLET_ACT_HIT && victim.z121_damage_generation == generation + 1)
		var/obj/projectile/bullet/z121_magic_arrow/arrow = src
		session.ranged_impact(src, istype(arrow) && arrow.pierced ? "穿透受击" : "确认受击")

// 圣辉弩矢的范围结算在 on_hit 内同时施加两段伤害。直接伤害则在 on_hit 返回之后。
/obj/projectile/bullet/reusable/heavy_bolt/lux/on_hit(target)
	var/list/seen
	if(z121_volley_id)
		for(var/mob/living/carbon/human/body in range(1, target))
			if(body.z121_combat_ai)
				LAZYSET(seen, body.z121_combat_ai, body.z121_damage_generation)
	. = ..()
	for(var/datum/z121_ai_fight/session as anything in seen)
		if(QDELETED(session))
			continue
		var/mob/living/victim = session.fighter
		if(!QDELETED(victim) && victim.z121_combat_ai == session && victim.z121_damage_generation == seen[session] + 2)
			session.ranged_impact(src, "溅射受击")

// 熔岩团本身没有直接伤害，以新增的灼烧状态为依据，地火另走持续危险处理。
/obj/projectile/bullet/firearm/timesoldier_fire/on_hit(atom/target, blocked = FALSE)
	var/mob/living/body = isliving(target) ? target : null
	var/datum/z121_ai_fight/session = body?.z121_combat_ai
	var/burning = session && body.on_fire
	var/agony = session && body.has_status_effect(/datum/status_effect/debuff/timesoldier_scorcher_agony)
	. = ..()
	if(session && !QDELETED(body) && body.z121_combat_ai == session && ((!burning && body.on_fire) || (!agony && body.has_status_effect(/datum/status_effect/debuff/timesoldier_scorcher_agony))))
		session.ranged_impact(src, "确认受击")

// 只比较受击者自身已经发生的状态变化，不查询魔弓的特性、蓄力或追猎配置。
/obj/projectile/bullet/z121_magic_arrow/after_arrow_damage(mob/living/victim, turf/hit_tile, direction, zone, burning)
	var/datum/z121_ai_fight/session = victim?.z121_combat_ai
	if(!session)
		return ..()
	var/datum/status_effect/z121_arrow_frost/bow_slow/slow = victim.has_status_effect(/datum/status_effect/z121_arrow_frost/bow_slow)
	var/datum/status_effect/z121_bow_corrosion/acid = victim.has_status_effect(/datum/status_effect/z121_bow_corrosion)
	var/slow_end = slow?.duration
	var/acid_end = acid?.ends_at
	var/turf/from = get_turf(victim)
	. = ..()
	if(QDELETED(session) || QDELETED(victim) || victim.z121_combat_ai != session)
		return
	slow = victim.has_status_effect(/datum/status_effect/z121_arrow_frost/bow_slow)
	acid = victim.has_status_effect(/datum/status_effect/z121_bow_corrosion)
	if(slow && slow.duration > slow_end)
		session.ranged_impact(src, "附加·减速")
	if(acid && acid.ends_at > acid_end)
		session.ranged_impact(src, "附加·腐蚀")
	if(!burning && victim.on_fire)
		session.ranged_impact(src, "附加·点燃")
	if(from != get_turf(victim))
		session.ranged_impact(src, "附加·位移")
	session.queue_warning_scan()
