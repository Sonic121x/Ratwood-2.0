#define CHOICE_RESTART "重启回合"
#define CHOICE_CONTINUE "继续游戏"
#define CHOICE_EITHER "都可以" // 自定义修改：表示玩家接受任一投票结果

/datum/vote/restart_vote
	name = "Restart"
	default_choices = list(
		CHOICE_RESTART,
		CHOICE_CONTINUE,
		CHOICE_EITHER, // 自定义修改：在重启投票中提供中立选项
	)
	default_message = "投票决定是否重启当前回合。 \
		选择“都可以”表示接受其他玩家的决定。如果无人选择重启或继续，本回合继续。仅在没有处于活动状态的管理员在线时生效。" // 自定义修改：说明中立票的作用

/// This proc checks to see if any admins are online for the purposes of this vote to see if it can pass. Returns TRUE if there are valid admins online (Has +SERVER and is not AFK), FALSE otherwise.
/datum/vote/restart_vote/proc/admins_present()
	for(var/client/online_admin as anything in GLOB.admins)
		if(online_admin.is_afk() || !check_rights_for(online_admin, R_SERVER))
			continue

		return TRUE

	return FALSE

/datum/vote/restart_vote/toggle_votable()
	CONFIG_SET(flag/allow_vote_restart, !CONFIG_GET(flag/allow_vote_restart))

/datum/vote/restart_vote/is_config_enabled()
	return CONFIG_GET(flag/allow_vote_restart)

/datum/vote/restart_vote/create_vote(mob/vote_creator)
	. = ..()
	if(!.)
		return
	if(!admins_present())
		return
	async_alert_about_admins(vote_creator)

/datum/vote/restart_vote/proc/async_alert_about_admins(mob/vote_creator)
	set waitfor = FALSE
	tgui_alert(vote_creator, "提醒：由于有处于活动状态的管理员在线， \
		无论本次投票结果如何，回合都不会自动重启。")

/datum/vote/restart_vote/get_vote_result(list/non_voters)
	if(!CONFIG_GET(flag/default_no_vote))
		choices[CHOICE_EITHER] += length(non_voters) // 自定义修改：将符合条件的未投票玩家计入“都可以”

	return ..()

/datum/vote/restart_vote/get_simple_winner() // 自定义修改：单独统计中立票，由明确选择重启或继续的玩家决定结果
	var/restart_votes = choices[CHOICE_RESTART]
	var/continue_votes = choices[CHOICE_CONTINUE]
	if(restart_votes > continue_votes)
		return list(CHOICE_RESTART)
	if(continue_votes > restart_votes)
		return list(CHOICE_CONTINUE)
	if(restart_votes)
		return list(CHOICE_RESTART, CHOICE_CONTINUE)
	return choices[CHOICE_EITHER] ? list(CHOICE_EITHER) : list()

/datum/vote/restart_vote/finalize_vote(winning_option)
	if(isnull(winning_option) || winning_option == CHOICE_EITHER || winning_option == CHOICE_CONTINUE) // 自定义修改：全员中立或无人投票时继续当前回合
		return

	if(winning_option == CHOICE_RESTART)
		if(admins_present())
			to_chat(world, span_boldannounce("提醒：有处于活动状态的管理员在线，重启投票不会自动重启服务器。"))
			message_admins("重启投票已通过，但有持有 +SERVER 权限的管理员正在值勤，因此已取消自动重启。你可以酌情手动重启服务器。")
			return

		// If there was a previous map vote, we revert the change.
		if(!isnull(SSmap_vote.next_map_config))
			log_game("The next map has been reset due to successful restart vote.")
			send_to_playing_players(span_boldannounce("由于重启投票通过，下一回合的地图已重置。"))
			SSmap_vote.revert_next_map()

		SSticker.force_ending = 1
		log_game("End round forced by successful restart vote.")
		return

	CRASH("[type] wasn't passed a valid winning choice. (Got: [winning_option || "null"])")

#undef CHOICE_RESTART
#undef CHOICE_CONTINUE
#undef CHOICE_EITHER // 自定义修改：将中立选项宏限定在本文件内
