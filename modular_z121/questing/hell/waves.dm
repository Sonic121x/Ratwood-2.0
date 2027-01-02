/datum/quest/kill/z121_hell
	var/hell_phase = Z121_HELL_WAIT
	var/current_wave = 0
	var/wave_size = 0
	var/wave_kills = 0
	var/rest_timer_id
	var/reveal_timer_id
	var/list/pending_pods = list()

// 编队和最低赏金共用同一份兵种表，按整组扩充，保证每四人恰有一个点化名额。
/datum/quest/kill/z121_hell/proc/hell_squad(wave_number)
	var/highwayman = /mob/living/carbon/human/species/human/northern/highwayman/ambush
	var/raider = /mob/living/carbon/human/species/human/northern/searaider/ambush
	var/deserter = /mob/living/carbon/human/species/human/northern/bog_deserters/ambush
	var/veteran = /mob/living/carbon/human/species/human/northern/bog_deserters/better_gear/ambush
	switch(wave_number)
		if(1)
			return list(highwayman, highwayman, highwayman, raider)
		if(2)
			return list(highwayman, raider, raider, deserter)
		if(3)
			return list(raider, deserter, deserter, veteran)

/datum/quest/kill/z121_hell/proc/hell_check_arrival()
	if(QDELETED(src) || complete || failed || !materialized || QDELETED(quest_scroll) || quest_scroll.assigned_quest != src)
		return
	var/obj/effect/landmark/quest_spawner/landmark = hell_landmark()
	if(!landmark)
		fail_hell("卷上的路标已褪去，贼众再无踪迹。")
		return
	if(hell_phase != Z121_HELL_WAIT)
		return
	var/mob/living/signer = quest_receiver_reference?.resolve()
	if(!istype(signer) || !signer.client || signer.stat == DEAD || get_atom_on_turf(quest_scroll, /mob/living) != signer)
		return
	var/turf/center = get_turf(landmark)
	var/turf/position = get_turf(signer)
	if(!position || position.z != center.z || get_dist(position, center) > Z121_HELL_RANGE)
		return

	// 签约者已验证。其他玩家不论是否同队，均以此刻所在位置为准。
	var/players = 1
	for(var/mob/living/nearby in GLOB.player_list)
		if(nearby == signer || !nearby.client || nearby.stat == DEAD)
			continue
		var/turf/other_position = get_turf(nearby)
		if(other_position && other_position.z == center.z && get_dist(other_position, center) <= Z121_HELL_RANGE)
			players++
			if(players >= 5)
				break
	var/groups = players <= 2 ? 1 : (players <= 4 ? 2 : 3)
	hell_phase = Z121_HELL_SPAWNING
	current_wave = progress_current + 1
	wave_size = groups * 4
	wave_kills = 0
	INVOKE_ASYNC(src, PROC_REF(prepare_hell_wave), landmark, groups)

// 首次预警时开始计时，后续预警、休整和等待持卷人均共用此计时器。
/datum/quest/kill/z121_hell/on_first_pop()
	if(hunt_timer_id || current_wave != 1 || hell_phase != Z121_HELL_REVEAL)
		return
	hunt_timer_id = addtimer(CALLBACK(src, PROC_REF(on_hunt_timeout)), Z121_HELL_LIMIT, TIMER_STOPPABLE)
	hunt_warn_2m_id = addtimer(CALLBACK(src, PROC_REF(warn_hunt_time_left), "两分钟"), Z121_HELL_LIMIT - (2 MINUTES), TIMER_STOPPABLE)
	hunt_warn_30s_id = addtimer(CALLBACK(src, PROC_REF(warn_hunt_time_left), "三十秒"), Z121_HELL_LIMIT - (30 SECONDS), TIMER_STOPPABLE)
	announce_to_bearer("<b>卷轴在你手中微微发烫。</b>贼众已近，须在 [Z121_HELL_LIMIT / (1 MINUTES)] 分钟内歼尽三拨来敌。即便离开此地，契约也不宽限。")

/datum/quest/kill/z121_hell/proc/hell_target_died(wave_number)
	if(complete || failed || current_wave != wave_number || hell_phase != Z121_HELL_COMBAT)
		return
	wave_kills++
	if(wave_kills < wave_size)
		return
	progress_current = current_wave
	tracked_atoms.Cut()
	if(current_wave == Z121_HELL_WAVES)
		hell_phase = Z121_HELL_FINISHED
		mark_complete()
		announce_to_bearer("<b>最后一名劫掠者倒下了，卷轴也随之沉寂。</b>凭此卷到大契约台账领赏，取回押金。卷上记下的赏金共 [reward_amount] 枚玛门币，尚未扣税。")
		return
	hell_phase = Z121_HELL_REST
	rest_timer_id = addtimer(CALLBACK(src, PROC_REF(end_hell_rest), current_wave), Z121_HELL_BREAK, TIMER_STOPPABLE)
	announce_to_bearer("第 [current_wave] 拨贼众已伏诛。且莫收刀，只有 [Z121_HELL_BREAK / (1 SECONDS)] 秒可供喘息。携卷守在令状所指之地 [Z121_HELL_RANGE] 步之内，准备迎敌。")

/datum/quest/kill/z121_hell/proc/end_hell_rest(wave_number)
	if(hell_phase != Z121_HELL_REST || wave_number != current_wave || failed || complete)
		return
	rest_timer_id = null
	hell_phase = Z121_HELL_WAIT
	hell_check_arrival()
	if(hell_phase == Z121_HELL_WAIT)
		announce_to_bearer("卷轴催促道：“速携我返回令状所指之地 [Z121_HELL_RANGE] 步之内，莫让余党逃了！”")

/datum/quest/kill/z121_hell/on_hunt_timeout()
	hunt_timer_id = null
	fail_hell("半个钟头已过，余下的劫掠者已逃之夭夭。")

/datum/quest/kill/z121_hell/proc/fail_hell(reason)
	if(QDELETED(src) || complete || failed)
		return
	failed = TRUE
	hell_phase = Z121_HELL_FINISHED
	announce_to_bearer("[reason]<b>卷轴碎裂，此契作废。</b>押金依约退还。")
	// 未完成的卷轴在销毁时自行处理退款和任务删除。主动放弃由台账先解绑。
	if(!QDELETED(quest_scroll) && quest_scroll.assigned_quest == src)
		qdel(quest_scroll)
	else
		qdel(src)

/datum/quest/kill/z121_hell/Destroy()
	hell_phase = Z121_HELL_FINISHED
	if(rest_timer_id)
		deltimer(rest_timer_id)
	if(reveal_timer_id)
		deltimer(reveal_timer_id)
	z121_clear_pilots()
	QDEL_LIST(pending_pods)
	// 不调用通用狩猎的强制离体逻辑，保留接管过的身体和正常死亡的尸体。
	for(var/datum/weakref/body_ref as anything in tracked_atoms)
		var/mob/living/body = body_ref.resolve()
		if(body && body.stat != DEAD && !body.z121_has_player_history())
			qdel(body)
	return ..()
