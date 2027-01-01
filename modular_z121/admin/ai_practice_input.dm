// 反馈跟随出手的身体。管理员发起对练的连接只负责管理场次，绝不替副本收发输入。
/mob/var/datum/z121_ai_fight/z121_combat_ai

/mob/proc/z121_melee_charge()
	if(z121_combat_ai?.duel || z121_combat_ai?.npc_pilot)
		return z121_combat_ai.charge_percent()
	return client?.chargedprog

/datum/z121_ai_fight
	var/datum/z121_practice_round/duel
	var/datum/z121_practice_charge/npc_charge
	var/npc_next_move = 0

/datum/z121_ai_fight/proc/has_control(require_awake = TRUE)
	if(QDELETED(fighter) || fighter.z121_combat_ai != src)
		return FALSE
	if(require_awake && (!pilot_can_act() || knockout_pending() || !z121_fight_enemy_awake(fighter) || !can_engage_enemy()))
		return FALSE
	if(duel)
		return duel.fight == src && duel.pawn == fighter && duel.target == enemy && duel.valid(require_awake = FALSE)
	if(npc_pilot)
		return npc_pilot.fight == src && npc_pilot.valid()
	return z121_can_pilot(player, fighter, in_fight = TRUE) && player.z121_fight == src

/datum/z121_ai_fight/proc/enemy_has_controls()
	return enemy.client || enemy.z121_combat_ai

// 仅为当前由战斗 AI 操作的身体选择佯攻状态，不授予心智或额外防守资格。
/mob/living/proc/z121_uses_mind_feint()
	if(mind)
		return TRUE
	var/datum/z121_ai_fight/session = z121_combat_ai
	return session && session.fighter == src && session.pilot_can_act() && session.has_control(require_awake = FALSE)

/datum/z121_ai_fight/proc/combat_view()
	return player ? player.view : world.view

/datum/z121_ai_fight/proc/sees(atom/subject)
	// 落点预测反复询问同一批地格。只复用本轮 view，角色和物品的可见性仍实时核对。
	if(isturf(subject) && turn_cache_valid())
		return !QDELETED(subject) && subject.z == fighter.z && subject.alpha && subject.invisibility <= fighter.see_invisible && !is_blind(fighter) && chase_tile_visible(subject, turn_view())
	return (!uses_pawn_vision() || pawn_cone_contains(subject)) && z121_visible_in_view(fighter, subject, combat_view())

/datum/z121_ai_fight/proc/movement_ready_at()
	return player ? player.move_delay : npc_next_move

// 本拍已经能走则立即提交。移动还在冷却时，下一次决策不能早于难度间隔和实际可执行的游戏刻。
/datum/z121_ai_fight/proc/melee_step_ready_at()
	var/ready = movement_ready_at()
	if(ready <= world.time)
		return world.time
	return world.time + CEILING(max(ready, dummy_level?.next_decision_at) - world.time, world.tick_lag)

// 每步后会重新面向最后目击点。规划沿用当轮接触状态，实际移动前按当前视野复核。
/datum/z121_ai_fight/proc/moving_facing_enemy(live = FALSE)
	return !is_searching() && last_seen_tile && last_seen_tile.z == fighter.z && (!live || can_observe_enemy())

/datum/z121_ai_fight/proc/turn_delay(turf/from, direction, live = FALSE)
	var/focused = moving_facing_enemy(live)
	if(!focused && !fighter.fixedeye && !fighter.tempfixeye)
		return 0
	var/facing = fighter.dir
	if(focused && from != fighter.loc && from != last_seen_tile)
		// 预测下一步时与 face_atom 一致，按较长轴转身，两轴等长取东西。
		var/axis = abs(last_seen_tile.x - from.x) < abs(last_seen_tile.y - from.y) ? (NORTH|SOUTH) : (EAST|WEST)
		facing = get_dir(from, last_seen_tile) & axis
	return facing == direction ? 0 : 0.2 SECONDS

/datum/z121_ai_fight/proc/move_actor(turf/origin, turf/destination)
	if(!z121_fight_enemy_awake(fighter))
		return
	var/direction = get_dir(origin, destination)
	if(player)
		if(!pilot_can_act())
			return
		return player.Move(destination, direction)
	if(!has_control(require_awake = FALSE) || world.time < npc_next_move || fighter.buckled || fighter.incapacitated())
		return
	var/penalty = turn_delay(origin, direction, TRUE)
	var/delay = fighter.cached_multiplicative_slowdown + penalty
	if(fighter.m_intent == MOVE_INTENT_RUN && (penalty || turn(fighter.dir, 180) == direction))
		fighter.toggle_rogmove_intent(MOVE_INTENT_WALK, TRUE)
	if(QDELETED(src) || fighter.loc != origin)
		return
	var/diagonal = ISDIAGONALDIR(direction)
	var/started_at = world.time
	var/glide_delay = diagonal ? delay * 2 : delay
	npc_next_move = started_at + max(world.tick_lag, glide_delay)
	fighter.set_glide_size(DELAY_TO_GLIDE_SIZE(glide_delay))
	// Move 可能临时朝向侧面或背后。移动信号和攻击回调只能沿移动前的视锥观察。
	if(uses_pawn_vision() && !is_searching())
		pawn_step_facing = fighter.dir
	fighter.Move(destination, direction)
	pawn_step_facing = null
	if(QDELETED(src))
		return
	if(diagonal && fighter.loc != destination)
		// 原生斜移可能只完成一个正交子步，按实际完成的步数校正冷却和滑动速度。
		npc_next_move = started_at + max(world.tick_lag, delay)
		fighter.set_glide_size(DELAY_TO_GLIDE_SIZE(delay))
	if(fighter.loc != origin && is_charging() && fighter.used_intent?.movement_interrupt)
		cancel_press()

/datum/z121_ai_fight/proc/is_charging()
	return player ? player.charging : (npc_charge && fighter?.atkswinging && fighter.used_intent == npc_charge.intent)

/datum/z121_ai_fight/proc/charge_started_at()
	return player ? player.charge_start_time : npc_charge?.started

/datum/z121_ai_fight/proc/charge_percent()
	return player ? player.chargedprog : npc_charge?.percent

/datum/z121_ai_fight/proc/press_attack(atom/target, button = LEFT_CLICK)
	if(knockout_pending())
		return
	if(target == enemy && (is_searching() || !can_observe_enemy()))
		return
	if(player)
		if(!pilot_can_act())
			return
		press_mouse_revision = player.z121_fight_watch.mouse_revision
		if(button == MIDDLE_CLICK)
			return player.handle_middle_click(target, "middle=1", list(MIDDLE_CLICK = TRUE))
		return player.handle_left_click(target, get_turf(target), SKIN_MAPWINDOW_MAP, "left=1", list(LEFT_CLICK = TRUE))
	if(!has_control() || !hand_ready() || !pressed_intent)
		return
	fighter.face_atom(target)
	fighter.atkswinging = button
	fighter.used_intent = pressed_intent
	if(!pressed_intent.get_chargetime() || target.blockscharging || fighter.in_throw_mode || !pressed_intent.can_charge(target))
		return
	pressed_intent.prewarning()
	pressed_intent.on_charge_start()
	if(QDELETED(src) || !pressed_intent || fighter.used_intent != pressed_intent || !fighter.atkswinging)
		return
	fighter.update_charging_movespeed(pressed_intent)
	npc_charge = new(fighter, pressed_intent)

// 满蓄后的维持费按鼠标子系统逐拍扣除。两次战斗决策间可能刚付过一次招架费。
/datum/z121_ai_fight/proc/drop_unsafe_charge(drain)
	if(drain <= 0 || releasing || !pressed_intent || pressed_intent != fighter?.used_intent || !pilot_can_act() || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	if(fighter.max_stamina - fighter.stamina - pilot_payment(drain) > last_defense_budget())
		return FALSE
	dummy_record?.event("取消蓄力", "维持后不足以安全防守一次")
	cancel_press(restore_posture = FALSE)
	return TRUE

// 只收回本会话按下且尚未松开的左键。手动接管和施法仍交给原生鼠标处理。
/client/update_to_mob(mob/living/L, seconds_per_tick)
	if(charging && doneset && z121_fight && z121_fight.fighter == L && L.atkswinging == LEFT_CLICK && !L.channeling_spell)
		if(z121_fight.press_mouse_revision == z121_fight_watch?.mouse_revision && L.used_intent && z121_fight.drop_unsafe_charge(L.used_intent.get_chargedrain(world.time - full_charge_time)))
			return FALSE
	return ..()

// 与玩家的鼠标蓄力使用同一处理频率。松键后的攻击前摇仍需读取最终进度。
/datum/z121_practice_charge
	var/mob/living/carbon/human/pawn
	var/datum/intent/intent
	var/started
	var/duration
	var/percent = 0
	var/full_charge_time

/datum/z121_practice_charge/New(mob/living/carbon/human/body, datum/intent/action)
	..()
	pawn = body
	intent = action
	started = world.time
	duration = max(1, action.get_chargetime())
	START_PROCESSING(SSmousecharge, src)

/datum/z121_practice_charge/process()
	if(QDELETED(pawn) || QDELETED(intent) || !pawn.atkswinging || pawn.used_intent != intent || pawn.z121_combat_ai?.npc_charge != src || pawn.z121_combat_ai.releasing)
		return PROCESS_KILL
	// 鼠标蓄力处理可能先于常规战斗轮次。失去视野后不再推进蓄力或继续扣耐力。
	if(!pawn.z121_combat_ai.validate())
		return PROCESS_KILL
	if(percent < 100)
		percent = min(100, 100 * (world.time - started) / duration)
		return
	// 原生 update_to_mob 先记下满蓄时刻，在下一次处理时才开始收取维持费。
	if(isnull(full_charge_time))
		full_charge_time = world.time
		return
	var/drain = intent.get_chargedrain(world.time - full_charge_time)
	if(pawn.z121_combat_ai.drop_unsafe_charge(drain))
		return PROCESS_KILL
	if(!pawn.stamina_add(drain))
		pawn.stop_attack()
		return PROCESS_KILL

/datum/z121_practice_charge/Destroy()
	STOP_PROCESSING(SSmousecharge, src)
	pawn = null
	intent = null
	return ..()
