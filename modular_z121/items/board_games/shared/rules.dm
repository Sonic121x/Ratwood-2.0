// 交叉点从左上角起按行编号，从 1 开始。正数是先手，负数是后手。
// 棋种只负责棋盘与裁判，席位、时间和回退到哪一手由对局管理。
/datum/bg_rules
	var/width
	var/height
	var/list/cells
	var/winner = 0
	var/reason = ""
	var/notice = ""
	var/notation = ""
	var/scoring = FALSE
	var/list/dead = list()
	var/list/suggested = list()
	var/list/score
	var/komi = 3.75

/datum/bg_rules/Destroy()
	reset_ai()
	return ..()

// 成功返回 null，失败返回原因且不改变局面。
/datum/bg_rules/proc/play(side, origin, target)
	return "棋盘尚未准备好。"

/datum/bg_rules/proc/legal(side)
	return list()

/datum/bg_rules/proc/undo()
	return

// 分批计算期间返回 null，选好后返回起点和终点，围棋以 0 表示停一手。
/datum/bg_rules/proc/ai_step(side)
	return null

/datum/bg_rules/proc/reset_ai()
	return

/datum/bg_rules/proc/toggle_dead(target)
	return FALSE

/datum/bg_rules/proc/finish_score()
	return

/datum/bg_rules/proc/resume_play()
	return
