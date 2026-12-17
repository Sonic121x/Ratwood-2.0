// 旧法术进入 cast 前已扣除次数。只供在 cast 内弹窗、且取消分支本身不退还的法术调用。
/obj/effect/proc_holder/spell/proc/z121_sling_interrupt_cast(mob/user)
	if(!z121_sling_blocks_ability(user))
		return FALSE
	revert_cast(user)
	return TRUE

// 旧法术能直接注册点选光标，血爬还会跳过通用 perform。
/obj/effect/proc_holder/spell/add_ranged_ability(mob/living/user, msg, forced)
	if(z121_sling_blocks_ability(user))
		return FALSE
	return ..()

/obj/effect/proc_holder/spell/bloodcrawl/perform(obj/effect/decal/cleanable/target, recharge = TRUE, mob/living/user = usr)
	if(z121_sling_interrupt_cast(user))
		return FALSE
	return ..()

// 这些旧法术在 perform 内另起读条，此时原生 ranged_ability 可能早已清空。
// 只跟踪会自行引导的类型，避免瞬发法术和普通目标菜单占用读条标记。
/obj/effect/proc_holder/spell/proc/z121_tracks_sling_channel()
	var/static/list/channels = typecacheof(list(
		/obj/effect/proc_holder/spell/invoked/abscond,
		/obj/effect/proc_holder/spell/invoked/blood_heal,
		/obj/effect/proc_holder/spell/invoked/chokeslam,
		/obj/effect/proc_holder/spell/invoked/digclay,
		/obj/effect/proc_holder/spell/invoked/dropkick,
		/obj/effect/proc_holder/spell/invoked/extract_heart,
		/obj/effect/proc_holder/spell/invoked/fleshcraft,
		/obj/effect/proc_holder/spell/invoked/headbutt,
		/obj/effect/proc_holder/spell/invoked/heartweave,
		/obj/effect/proc_holder/spell/invoked/immolation,
		/obj/effect/proc_holder/spell/invoked/learn,
		/obj/effect/proc_holder/spell/invoked/massage,
		/obj/effect/proc_holder/spell/invoked/pomegranate,
		/obj/effect/proc_holder/spell/invoked/refocusstudies,
		/obj/effect/proc_holder/spell/invoked/sanctify_tree,
		/obj/effect/proc_holder/spell/invoked/shadowstep,
		/obj/effect/proc_holder/spell/invoked/stunner,
		/obj/effect/proc_holder/spell/invoked/teach,
		/obj/effect/proc_holder/spell/invoked/transform_tree,
		/obj/effect/proc_holder/spell/invoked/wound_closure,
		/obj/effect/proc_holder/spell/invoked/wound_heal,
		/obj/effect/proc_holder/spell/self/create_abyssoid,
		/obj/effect/proc_holder/spell/self/psydonluxextract,
		/obj/effect/proc_holder/spell/self/psydonpersist,
		/obj/effect/proc_holder/spell/self/psydonrespite,
		/obj/effect/proc_holder/spell/self/raise_skeleton,
		/obj/effect/proc_holder/spell/self/spin_silk_bed,
		/obj/effect/proc_holder/spell/self/spin_web,
		/obj/effect/proc_holder/spell/targeted/conjure_glowshroom,
		/obj/effect/proc_holder/spell/targeted/shapeshift/vampire,
		/obj/effect/proc_holder/spell/targeted/weave_rescue_cocoon,
	))
	return is_type_in_typecache(src, channels)
