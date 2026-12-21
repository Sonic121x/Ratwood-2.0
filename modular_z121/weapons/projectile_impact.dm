/obj/projectile/proc/play_living_hitsound(atom/source)
	playsound(source, pick(hitsound), vol_by_damage(), TRUE, -1)

// 普通弹丸同格命中即结束，特制魔箭可在伤害结算后选择继续飞行。
/obj/projectile/proc/resolve_impact(atom/target, pointblank = FALSE)
	var/result = target.bullet_act(src, def_zone)
	return pointblank ? BULLET_ACT_HIT : result

/obj/projectile/proc/continue_after_direct_hit(atom/direct_target)
	if(resolve_impact(direct_target, TRUE) != BULLET_ACT_FORCE_PIERCE)
		qdel(src)
		return FALSE
	permutated |= direct_target
	return TRUE
