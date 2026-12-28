// 顺势劈直接遍历地格中的角色，战技则会命中容器中的听者。两者按各自的原生目标集复核。
// 即使有目标数上限也要检查整片区域，前面的人可能招架或闪避。
/datum/z121_ai_fight/proc/cleave_safe(datum/cleave_pattern/pattern, mob/living/victim, list/turfs, list/others, preview = FALSE)
	if((victim != enemy && (duel || !preview)) || (sustained_combat() && !area_enemy(victim)))
		return FALSE
	// 回气还击不接额外目标，避免每个闪避者另扣一次失误费用。击退后仍走同一复核。
	if(duel || opponent_count() <= 1 || (!dummy_level && rest_reply_active))
		return !pattern.count_cleave_targets(fighter, victim, turfs)
	for(var/turf/tile as anything in turfs)
		for(var/mob/living/other in tile)
			if(other == fighter || other == victim)
				continue
			if(!area_enemy(other))
				return FALSE
			if(others)
				others |= other
	return TRUE

// 主目标闪避时不会触发顺势劈，普通预算已含一次失误。副目标闪避不占命中名额，
// 即使横扫有命中上限，也要为其余每个可见敌人的闪避分别留耐。
/datum/z121_ai_fight/proc/cleave_extra_reserve(datum/intent/intent)
	if(!intent?.cleave || !intent.dodgeable_intent || !intent.misscost || duel || recovering_stamina || length(opponents) < 3)
		return 0
	if(is_searching() || !can_observe_enemy(turn_cache_valid() ? turn_view() : null) || get_dist(fighter, enemy) > intent.reach)
		return 0
	var/list/others = list()
	if(!cleave_safe(intent.cleave, enemy, intent.cleave.get_cleave_turfs(fighter, get_turf(enemy)), others))
		return 0
	return max(0, length(others) - 1) * estimated_stamina_cost(intent.misscost)

// 首击的击退或换位可能移动顺势劈的中心，不能沿用挥击前检查过的旧格。
// 只包住原生顺势劈调用，不自行执行攻击、招架、伤害或扣除耐力。
/obj/item/rogueweapon/execute_cleave(mob/living/user, turf/origin, mob/living/primary)
	var/datum/z121_ai_fight/session = user?.z121_combat_ai
	var/datum/cleave_pattern/pattern = user?.used_intent?.cleave
	if(!session?.releasing || !pattern || !primary)
		return ..()
	var/list/others = list()
	if(session.swing_interrupted || !session.cleave_safe(pattern, primary, pattern.get_cleave_turfs(user, origin), others))
		return
	if(!length(others))
		return ..()
	var/datum/z121_cleave_watch/watch = new(session, src, others)
	. = ..()
	qdel(watch)

// 人形走部位结算，动物通常直接应用武器效果。两种回执可能来自同一击。
/datum/z121_cleave_watch
	var/datum/z121_ai_fight/session
	var/list/remaining

/datum/z121_cleave_watch/New(datum/z121_ai_fight/owner, obj/item/weapon, list/others)
	..()
	session = owner
	remaining = others
	RegisterSignal(weapon, COMSIG_ITEM_ATTACK_ZONE, PROC_REF(struck_zone))
	RegisterSignal(weapon, COMSIG_ITEM_ATTACK_EFFECT_SELF, PROC_REF(struck_effect))

/datum/z121_cleave_watch/proc/struck_effect(obj/item/weapon, mob/living/user, obj/item/bodypart/part, datum/intent/intent, mob/living/victim)
	SIGNAL_HANDLER
	struck_zone(weapon, victim, user)

/datum/z121_cleave_watch/proc/struck_zone(obj/item/weapon, mob/living/victim, mob/living/user)
	SIGNAL_HANDLER
	if(QDELETED(session) || session.fighter != user || user.z121_combat_ai != session || !(victim in remaining))
		return
	remaining -= victim
	session.group_area_hit(victim, null)
	session.dummy_record?.area_hit(victim, null, weapon)

// 预选和实际结算共用同一个授权条件。落点有人乘坐载具时也须检查，不能只遍历 tile.contents。
/datum/z121_ai_fight/proc/special_tile_safe(turf/tile, list/others, list/preview)
	// 同一轮预选的不同瞄点经常覆盖同一格。实际结算不传缓存，重新检查进入该格的人。
	var/cached = preview?[tile]
	if(!isnull(cached))
		if(islist(cached))
			others |= cached
			return TRUE
		return cached
	var/list/known
	for(var/mob/living/other in get_hearers_in_view(0, tile))
		if(other == fighter || (!others && other.stat == DEAD))
			continue
		if(other == enemy)
			if(sustained_combat() && !area_enemy(other))
				return FALSE
			continue
		if(!others || !area_enemy(other))
			if(preview)
				preview[tile] = FALSE
			return FALSE
		others |= other
		if(preview)
			LAZYADD(known, other)
	if(preview)
		preview[tile] = known || TRUE
	return TRUE

// 每一波独立保存实际结算前允许命中的角色。击退可能早于伤害回执，不能用击退后的站位倒推命中。
/datum/z121_fight_wave
	var/list/area_victims
	var/list/pending_victims

/datum/z121_fight_wave/proc/record_area_impact(datum/z121_ai_fight/session, mob/living/victim)
	if(!area_victims || QDELETED(session) || pilot?.resolve() != session || pilot_vision_revision != session.vision_revision || caster?.resolve() != session.fighter)
		return
	var/datum/special_intent/special = session.started_special
	if(!special || special.z121_resolving_wave != src || special.z121_recap_started_at != cast_at || QDELETED(victim))
		return
	var/datum/weakref/recipient = WEAKREF(victim)
	if(!(recipient in area_victims))
		return
	area_victims -= recipient
	session.group_area_hit(victim, src)
	if(victim != session.enemy)
		if(session.player && session.unhit_cast == special)
			session.cast_secondary_hit = TRUE
			if(session.cast_strike_sequence)
				var/datum/z121_fight_watch/watch = session.feedback_watch()
				watch?.show_strike_result(session.cast_strike_sequence, "命中其他敌人")
		session.dummy_record?.area_hit(victim, special, special.iparent)

/datum/z121_fight_wave/proc/queue_recipient(mob/living/victim)
	var/datum/weakref/recipient = WEAKREF(victim)
	if(!pending_victims)
		pending_victims = list()
	if(recipient in pending_victims)
		return FALSE
	pending_victims += recipient
	return TRUE

/datum/z121_fight_wave/proc/take_recipient(mob/living/victim)
	if(QDELETED(victim) || !length(pending_victims))
		return FALSE
	var/datum/weakref/recipient = WEAKREF(victim)
	if(!(recipient in pending_victims))
		return FALSE
	pending_victims -= recipient
	return TRUE
