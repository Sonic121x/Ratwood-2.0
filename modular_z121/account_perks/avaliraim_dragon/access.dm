// 权限属于当前客户端，不随角色名、管理员状态或身体转移。
/mob/living/carbon/human/proc/z121_is_dragon_account()
	return client?.ckey == "avaliraim" && client.mob == src && !hyde_session?.participant(client.ckey)

/mob/living/carbon/human/proc/z121_sync_dragon_access()
	var/mob/living/carbon/human/species/wildshape/avaliraim_dragon/dragon = src
	var/authorized = z121_is_dragon_account()
	if(!authorized && !istype(dragon) && !(/mob/living/carbon/human/proc/z121_toggle_dragon in verbs) && !(/mob/living/carbon/human/proc/z121_edit_dragon in verbs))
		return
	var/list/entry_verbs = list(
		/mob/living/carbon/human/proc/z121_toggle_dragon,
		/mob/living/carbon/human/proc/z121_edit_dragon,
	)
	if(!authorized)
		remove_verb(src, entry_verbs)
		if(istype(dragon))
			dragon.z121_sync_dragon_actions()
		return
	for(var/command in entry_verbs)
		if(!(command in verbs))
			add_verb(src, command)
	if(istype(dragon))
		dragon.z121_apply_dragon_style()
		dragon.z121_sync_dragon_actions()

/mob/living/carbon/human/proc/z121_edit_dragon()
	set name = "小龙外观"
	set category = "RoleUnique.化龙"
	set desc = "试穿配色、编辑花纹或切换账号共用的幼龙外观。"
	if(usr == src && z121_is_dragon_account())
		z121_open_dragon_editor()

/mob/living/carbon/human/var/tmp/z121_dragon_changing = FALSE

/mob/living/carbon/human/proc/z121_toggle_dragon()
	set name = "化龙"
	set category = "RoleUnique.化龙"
	set desc = "化身为西方幼龙，再次使用恢复原形。"
	if(usr != src || !z121_is_dragon_account() || z121_dragon_changing || !mind || mind.current != src || stat == DEAD)
		return
	if(istype(src, /mob/living/carbon/human/species/wildshape/avaliraim_dragon))
		wildshape_untransform()
		return
	if(is_shapeshift_shell() || stored_mob || get_shapeshift_holder() || hyde_session)
		to_chat(src, span_warning("请先回到自己的原身，再尝试化龙。"))
		return
	if(!isturf(loc) || buckled || has_buckled_mobs() || z121_sling_blocks_ability(src, FALSE))
		to_chat(src, span_warning("我需要先腾出变形的空间。"))
		return
	z121_dragon_changing = TRUE
	visible_message(span_notice("[src]的身影逐渐缩小，一对膜翼从背后舒展开来。"))
	wildshape_transformation(/mob/living/carbon/human/species/wildshape/avaliraim_dragon)
	z121_dragon_changing = FALSE
