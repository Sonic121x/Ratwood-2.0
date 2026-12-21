// 召唤物在初始化时就有独立类型，即使尚未登记主人也不能被误认为挑战者。
/proc/z121_is_lich_minion(mob/living/unit)
	return istype(unit, /mob/living/simple_animal/z121_lich_echo) || istype(unit.ai_controller, /datum/ai_controller/simple_skeleton/z121_lich) || istype(unit, /mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal)

// 由玩家接管的替身、魔宠和契约召唤物也不能单独解除护盾。
/datum/z121_lich_controller/proc/is_summon(mob/living/unit)
	if(unit.summoner || HAS_TRAIT(unit, TRAIT_CONJURED_SUMMON) || z121_is_lich_minion(unit))
		return TRUE
	if(istype(unit, /mob/living/simple_animal/z121_stand) || istype(unit, /mob/living/simple_animal/pet/familiar) || istype(unit, /mob/living/carbon/human/species/skeleton/npc/summoned))
		return TRUE
	if(istype(unit, /mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser))
		var/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser/dryad = unit
		return !!dryad.owner_mob
	return FALSE

// 旧式召唤有的只记录姓名或阵营标签。仅当同层玩家中能唯一匹配时才认领。
/datum/z121_lich_controller/proc/player_owner(mob/living/unit)
	if(QDELETED(unit) || unit == boss || z121_is_lich_minion(unit))
		return null
	if((unit.key || unit.mind?.key) && !is_summon(unit))
		return null
	var/datum/component/conjured_minion/bond = unit.GetComponent(/datum/component/conjured_minion)
	var/mob/living/master = bond?.summoner_ref?.resolve()
	if(!master)
		if(istype(unit, /mob/living/carbon/human/species/skeleton/npc/summoned))
			var/mob/living/carbon/human/species/skeleton/npc/summoned/skeleton = unit
			master = skeleton.caster
		else if(istype(unit, /mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser))
			var/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser/dryad = unit
			master = dryad.owner_mob
		else if(istype(unit, /mob/living/simple_animal/pet/familiar))
			var/mob/living/simple_animal/pet/familiar/familiar = unit
			master = familiar.familiar_summoner
		else if(istype(unit, /mob/living/simple_animal/z121_stand))
			var/mob/living/simple_animal/z121_stand/stand = unit
			master = stand.stand_host
		else if(istype(unit, /mob/living/simple_animal))
			var/mob/living/simple_animal/animal = unit
			// 驯养也会设置 owner，只有反向记录了召唤契约的坐骑才属于召唤物。
			var/mob/living/carbon/human/rider = animal.owner
			if(istype(rider) && (rider.saddleborn_mount?.resolve() == unit || rider.spiderborn_mount?.resolve() == unit))
				master = rider
	if(master)
		return (isliving(master) && !QDELETED(master) && master != unit && master.client) ? master : null
	if(!unit.z || !z121_lich_has_owner_tag(unit))
		return null
	for(var/mob/living/player in SSmobs.clients_by_zlevel[unit.z])
		if(!player.client || !player.real_name || player == unit || is_summon(player))
			continue
		if(unit.summoner != player.real_name && !("[player.real_name]_faction" in unit.faction))
			continue
		if(master && master != player)
			return null
		master = player
	return master

/proc/z121_lich_has_owner_tag(mob/living/unit)
	if(unit.summoner)
		return TRUE
	for(var/tag in unit.faction)
		if(istext(tag) && copytext(tag, -8) == "_faction")
			return TRUE
	return FALSE

/datum/z121_lich_controller/proc/is_ally(mob/living/unit)
	if(QDELETED(unit))
		return FALSE
	if(unit == boss || z121_is_lich_minion(unit))
		return TRUE
	// 尸变沿用玩家原来的身体，仍可能保留 mind.key 和上次登录地址。
	// 只保护已起尸且由 NPC 接管的无主尸鬼，感染期、玩家接管和契约召唤不在此列。
	if(ishuman(unit) && !unit.client)
		var/mob/living/carbon/human/body = unit
		if(body.mode != NPC_AI_OFF && body.is_risen_deadite())
			return !is_summon(body) && !body.GetComponent(/datum/component/conjured_minion) && !player_owner(body)
	if(unit.key || unit.mind?.key || unit.lastKnownIP || z121_lich_has_owner_tag(unit) || unit.GetComponent(/datum/component/conjured_minion))
		return FALSE
	if(istype(unit, /mob/living/carbon/human/species/skeleton/npc))
		var/mob/living/carbon/human/species/skeleton/npc/sentry = unit
		return !sentry.last_mind?.key && !istype(sentry, /mob/living/carbon/human/species/skeleton/npc/summoned)
	if(istype(unit, /mob/living/simple_animal/hostile/rogue/skeleton))
		var/mob/living/simple_animal/hostile/rogue/skeleton/sentry = unit
		return !sentry.tame && !sentry.owner && !sentry.ai_controller?.blackboard[BB_BASIC_MOB_TAMED] && !sentry.ai_controller?.blackboard[BB_HOSTILE_FRIEND]
	return ("lich" in unit.faction) && !player_owner(unit)

// 只在双方同处本次王座厅时保护大巫妖与其亲自召来的护卫、分身。
// 不改写地图守卫的阵营、敌人列表或其他房间的战斗规则。
/proc/z121_lich_skeleton_truce(mob/living/sentry, mob/living/other)
	var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/royal = other
	if((!issimple(other) && !istype(royal)) || other.client || sentry.client)
		return FALSE
	var/datum/z121_lich_controller/encounter
	if(istype(royal))
		encounter = royal.lich_ref?.resolve()
	else if(istype(other, /mob/living/simple_animal/hostile/boss/lich))
		var/mob/living/simple_animal/hostile/boss/lich/lich = other
		encounter = lich.z121_lich
	else if(istype(other, /mob/living/simple_animal/z121_lich_echo))
		var/mob/living/simple_animal/z121_lich_echo/echo = other
		encounter = echo.lich_ref?.resolve()
	else if(istype(other?.ai_controller, /datum/ai_controller/simple_skeleton/z121_lich))
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = other.ai_controller
		encounter = guard_ai.lich_ref?.resolve()
	return !QDELETED(encounter) && encounter.in_arena(sentry) && encounter.in_arena(other) && encounter.is_ally(sentry)

// 玩家尸变后不会变成 /species/npc/deadite 子类型。初次搜敌和已有追击都要先于 enemies 列表过滤。
/mob/living/carbon/human/should_target(mob/living/L)
	if(z121_lich_skeleton_truce(src, L))
		return FALSE
	return ..()

/mob/living/carbon/human/retaliate(mob/living/L)
	if(z121_lich_skeleton_truce(src, L))
		return
	return ..()

// 旧追击指令仍可能进入近战。啃咬和持械攻击在这里分流，不能只拦 attack_hand。
/mob/living/carbon/human/monkey_attack(mob/living/L)
	if(z121_lich_skeleton_truce(src, L))
		return FALSE
	return ..()

// 普通野骷髅的索敌、反击列表和近战执行都通过此处检查阵营。
/mob/living/simple_animal/hostile/rogue/skeleton/faction_check_mob(mob/target, exact_match)
	if(!exact_match && z121_lich_skeleton_truce(src, target))
		return TRUE
	return ..()
