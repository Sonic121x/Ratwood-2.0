// 账号在这一轮服务器运行期间共用纪录。只在正常结束单人回合时更新。
/datum/player_details
	var/fillet_keyboard_best = 0
	var/fillet_mouse_best = 0

/datum/fillet_match/proc/best_for(mob/user)
	var/datum/player_details/details = user.client?.player_details
	if(!details)
		return 0
	return mode == "keyboard" ? details.fillet_keyboard_best : details.fillet_mouse_best

/datum/fillet_match/proc/save_best(datum/fillet_seat/seat)
	var/datum/player_details/details = seat.player?.client?.player_details
	if(!details)
		return
	if(mode == "keyboard")
		details.fillet_keyboard_best = max(details.fillet_keyboard_best, seat.score)
	else
		details.fillet_mouse_best = max(details.fillet_mouse_best, seat.score)
