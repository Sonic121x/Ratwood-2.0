// 按观察到的同格同类连续燃烧计数，视线中断不会创建新事件。
/datum/z121_ai_fight
	var/list/contact_fire_stats = list()
	var/turf/contact_fire_origin
	var/contact_fire_cornered = FALSE

/datum/z121_ai_fight/proc/observe_contact_fire(mask)
	if(mask & Z121_TRAP_CAMPFIRE)
		contact_fire_stats["普通营火"]++
	if(mask & Z121_TRAP_MAGIC_CAMPFIRE)
		contact_fire_stats["魔法营火"]++
	if(mask & Z121_TRAP_FIRE_FIXTURE)
		contact_fire_stats["其他火源"]++

/datum/z121_ai_fight/proc/record_contact_fire(action)
	contact_fire_stats[action]++
	dummy_record?.event("接触火源", action)

/datum/z121_ai_fight/proc/note_contact_fire_avoidance(turf/tile)
	var/datum/z121_trap_site/site = trap_sites[tile]
	if(!site || site.fire_avoided || !contact_fire_on(tile))
		return
	site.fire_avoided = TRUE
	record_contact_fire("主动避让")

// 只认脚下实际危险。外力移走、原地熄灭及恢复免疫均不算主动撤离。
/datum/z121_ai_fight/proc/sample_contact_fire()
	var/turf/here = contact_fire_on(fighter.loc) ? fighter.loc : null
	if(here == contact_fire_origin)
		return
	contact_fire_origin = here
	contact_fire_cornered = FALSE
	if(here)
		trap_escape_retry = 0
		record_contact_fire("身处火源")

/datum/z121_ai_fight/proc/record_trap_exit(turf/origin, turf/landing)
	if(other_trap_on(origin) && !other_trap_on(landing))
		recap_trap_exits++
	if(contact_fire_origin == origin && contact_fire_on(origin) && !contact_fire_on(landing))
		record_contact_fire("成功撤离")
		contact_fire_origin = null
		contact_fire_cornered = FALSE
