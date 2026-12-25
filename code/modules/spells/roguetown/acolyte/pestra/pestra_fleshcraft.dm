/obj/effect/proc_holder/spell/invoked/fleshcraft
	name = "血肉塑形"
	desc = "通过操纵现有血肉，暂时重塑所选目标的外貌特征——任何凭空塑出的血肉都会在一周结束时自行脱落。\n\
	此术最初是佩斯特拉的新进信徒用来制造人造人器官以供解剖研习的手段，后来一些头脑活络的佩斯特拉信徒从中发掘出了临时义体与容貌修饰的用途。" //The code here is so messy that I cannot fathomably arrange an actual in-game timer for the fleshcrafting to wear off. 
	overlay_state = "fleshcraft"
	overlay_icon = 'icons/mob/actions/pestramiracles.dmi'
	action_icon = 'icons/mob/actions/pestramiracles.dmi'
	action_icon_state = "fleshcraft"
	clothes_req = FALSE
	releasedrain = 10
	chargedrain = 0
	chargetime = 0
	range = 1
	warnie = "sydwarning"
	movement_interrupt = FALSE
	sound = 'sound/gore/flesh_eat_03.ogg'
	spell_tier = 1
	invocations = list("血肉啊，铭记我赐予你的形态……")
	invocation_type = "whisper"
	associated_skill = /datum/skill/magic/holy
	devotion_cost = 25
	recharge_time = 20 SECONDS
	req_items = list(/obj/item/clothing/neck/roguetown/psicross)
	miracle = TRUE
	cost = 3
	cast_without_targets = FALSE

/obj/effect/proc_holder/spell/invoked/fleshcraft/cast(list/targets, mob/user)
	if(!ishuman(user))
		return FALSE

	var/mob/living/carbon/human/caster = user

	if(!targets || !length(targets))
		to_chat(caster, span_warning("你需要选择要重塑的血肉。"))
		return FALSE

	if(!ishuman(targets[1]))
		to_chat(caster, span_warning("你需要人形生物的活体血肉才能进行重塑。"))
		return FALSE
	
	var/mob/living/carbon/human/target = targets[1]

	if(istype(target.dna?.species,  /datum/species/gnoll) || istype(target.dna?.species, /datum/species/werewolf))
		to_chat(caster, span_warning("疯神对这副血肉的掌控无法打破；只要我停止塑形，一切改变就会立刻复原。"))
		return FALSE

	if(get_dist(caster, target) > 1)
		to_chat(caster, span_warning("对方离得太远了。"))
		return FALSE

	return perform_fleshcraft_transform(target, caster)

/proc/perform_fleshcraft_transform(mob/living/carbon/human/target, mob/living/carbon/human/caster)
	if(!target || !caster)
		return FALSE

	if(QDELETED(target) || QDELETED(caster))
		return FALSE

	if(!ishuman(target) || !ishuman(caster))
		return FALSE

	if(get_dist(caster, target) > 1)
		to_chat(caster, span_warning("对方离得太远了。"))
		return FALSE

	var/list/choices = get_fleshcraft_transform_choices()
	var/chosen = input(caster, "要改变什么？", "血肉塑形") as null|anything in choices

	if(!chosen || z121_sling_blocks_ability(caster)) // 自定义修改：选择塑形方式时被绑则中止施法
		to_chat(caster, span_warning("你停止了血肉塑形。"))
		return FALSE

	if(QDELETED(target) || QDELETED(caster))
		return FALSE

	if(get_dist(caster, target) > 1)
		to_chat(caster, span_warning("对方离得太远了。"))
		return FALSE

	if(target == caster)
		caster.visible_message(span_notice("[caster]的血肉开始软化、移位。"), span_notice("你开始重塑自己的血肉……"))
	else
		caster.visible_message(span_notice("[caster]开始重塑[target]的血肉。"), span_notice("你开始重塑[target]的血肉……"))
		to_chat(target, span_notice("你的血肉开始在皮肤下蠕动——你明白这种改变并非长久之计。"))

	if(!do_after(caster, 10 SECONDS, target = target))
		to_chat(caster, span_warning("你的血肉塑形被打断了。"))
		if(!QDELETED(target) && target != caster)
			to_chat(target, span_warning("血肉塑形失败了。"))
		return FALSE

	if(QDELETED(target) || QDELETED(caster))
		return FALSE

	if(get_dist(caster, target) > 1)
		to_chat(caster, span_warning("[target]走得太远了。"))
		to_chat(target, span_warning("你走得太远，血肉塑形失败了。"))
		return FALSE

	return perform_fleshcraft_transform_choice(target, caster, chosen)

/proc/get_fleshcraft_transform_choices()
	return list(
		"重置外观",
		"发型",
		"胡须造型",
		"装饰",
		"面部细节",
		"头冠",
		"角",
		"角的颜色",
		"耳朵",
		"耳朵主色",
		"耳朵副色",
		"尾巴",
		"尾巴主色",
		"尾巴副色",
		"尾部特征",
		"尾部特征颜色",
		"翅膀",
		"翅膀主色",
		"翅膀副色",
		"颈褶",
		"颈褶颜色",
		"触角",
		"触角颜色",
		"口鼻",
		"口鼻颜色",
		"头部特征",
		"头部特征颜色",
		"颈部特征",
		"颈部特征颜色",
		"背部特征",
		"背部特征颜色",
		"外貌描述",
		"发色",
		"胡须颜色",
		"眼睛颜色",
		"肤色",
		"异种体色",
		"第二异种体色",
		"第三异种体色",
		"天然渐变",
		"天然渐变颜色",
		"染色渐变",
		"染色渐变颜色",
		"阴茎",
		"阴茎主色",
		"阴茎副色",
		"睾丸",
		"睾丸颜色",
		"乳房",
		"乳房颜色",
		"阴道",
		"阴道颜色",
		"乳房大小",
		"阴茎大小",
		"睾丸大小"
	)

/proc/perform_fleshcraft_transform_choice(mob/living/carbon/human/H, mob/living/carbon/human/chooser, chosen)
	if(!H || !chooser || !chosen)
		return FALSE

	if(QDELETED(H) || QDELETED(chooser))
		return FALSE

	if(!ishuman(H) || !ishuman(chooser))
		return FALSE

	var/should_update = FALSE

	switch(chosen)
		if("重置外观")
			should_update = fleshcraft_reset_appearance(H, chooser)

		if("发型")
			should_update = fleshcraft_change_head_hair(H, chooser)

		if("发色")
			should_update = fleshcraft_change_head_hair_color(H, chooser)

		if("胡须造型")
			should_update = fleshcraft_change_facial_hair(H, chooser)

		if("胡须颜色")
			should_update = fleshcraft_change_facial_hair_color(H, chooser)

		if("眼睛颜色")
			should_update = fleshcraft_change_eye_color(H, chooser)

		if("肤色")
			should_update = fleshcraft_change_simple_color_feature(H, chooser, "skin_tone", "选择肤色", "肤色")

		if("异种体色")
			should_update = fleshcraft_change_dna_color_feature(H, chooser, "mcolor", "选择异种体色", "异种体色")

		if("第二异种体色")
			should_update = fleshcraft_change_dna_color_feature(H, chooser, "mcolor2", "选择第二异种体色", "第二异种体色")

		if("第三异种体色")
			should_update = fleshcraft_change_dna_color_feature(H, chooser, "mcolor3", "选择第三异种体色", "第三异种体色")

		if("天然渐变")
			should_update = fleshcraft_change_hair_gradient(H, chooser, TRUE)

		if("天然渐变颜色")
			should_update = fleshcraft_change_hair_gradient_color(H, chooser, TRUE)

		if("染色渐变")
			should_update = fleshcraft_change_hair_gradient(H, chooser, FALSE)

		if("染色渐变颜色")
			should_update = fleshcraft_change_hair_gradient_color(H, chooser, FALSE)

		if("装饰")
			should_update = fleshcraft_change_head_feature(H, chooser, /datum/customizer_choice/bodypart_feature/accessory, /datum/bodypart_feature/accessory, /datum/sprite_accessory/accessory, "选择装饰", "装饰造型")

		if("面部细节")
			should_update = fleshcraft_change_head_feature(H, chooser, /datum/customizer_choice/bodypart_feature/face_detail, /datum/bodypart_feature/face_detail, /datum/sprite_accessory/face_detail, "选择面部细节", "面部细节")

		if("头冠")
			should_update = fleshcraft_change_head_feature(H, chooser, /datum/customizer_choice/bodypart_feature/crest, /datum/bodypart_feature/crest, /datum/sprite_accessory/crests, "选择头冠", "头冠造型")

		if("外貌描述")
			should_update = fleshcraft_change_descriptor(H, chooser)

		if("角")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_HORNS, /obj/item/organ/horns, /datum/sprite_accessory/horns, "选择角", "角部定制")

		if("角的颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_HORNS, "选择角的颜色", "角的颜色", 1)

		if("耳朵")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_EARS, /obj/item/organ/ears, /datum/sprite_accessory/ears, "选择耳朵", "耳部定制")

		if("耳朵主色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_EARS, "选择耳朵主色", "耳朵主色", 1, "ears_color")

		if("耳朵副色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_EARS, "选择耳朵副色", "耳朵副色", 2, "ears_color2")

		if("尾巴")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_TAIL, /obj/item/organ/tail/anthro, /datum/sprite_accessory/tail, "选择尾巴", "尾部定制")

		if("尾巴主色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_TAIL, "选择尾巴主色", "尾巴主色", 1, "tail_color")

		if("尾巴副色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_TAIL, "选择尾巴副色", "尾巴副色", 2, "tail_color2")

		if("尾部特征")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_TAIL_FEATURE, /obj/item/organ/tail_feature, /datum/sprite_accessory/tail_feature, "选择尾部特征", "尾部特征定制")

		if("尾部特征颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_TAIL_FEATURE, "选择尾部特征颜色", "尾部特征颜色", 1)

		if("翅膀")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_WINGS, /obj/item/organ/wings, /datum/sprite_accessory/wings, "选择翅膀", "翅膀定制")

		if("翅膀主色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_WINGS, "选择翅膀主色", "翅膀主色", 1)

		if("翅膀副色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_WINGS, "选择翅膀副色", "翅膀副色", 2)

		if("颈褶")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_FRILLS, /obj/item/organ/frills, /datum/sprite_accessory/frills, "选择颈褶", "颈褶定制")

		if("颈褶颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_FRILLS, "选择颈褶颜色", "颈褶颜色", 1)

		if("触角")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_ANTENNAS, /obj/item/organ/antennas, /datum/sprite_accessory/antenna, "选择触角", "触角定制")

		if("触角颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_ANTENNAS, "选择触角颜色", "触角颜色", 1)

		if("口鼻")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_SNOUT, /obj/item/organ/snout, /datum/sprite_accessory/snout, "选择口鼻", "口鼻定制")

		if("口鼻颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_SNOUT, "选择口鼻颜色", "口鼻颜色", 1)

		if("头部特征")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_HEAD_FEATURE, /obj/item/organ/head_feature, /datum/sprite_accessory/head_feature, "选择头部特征", "头部特征定制")

		if("头部特征颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_HEAD_FEATURE, "选择头部特征颜色", "头部特征颜色", 1)

		if("颈部特征")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_NECK_FEATURE, /obj/item/organ/neck_feature, /datum/sprite_accessory/neck_feature, "选择颈部特征", "颈部特征定制")

		if("颈部特征颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_NECK_FEATURE, "选择颈部特征颜色", "颈部特征颜色", 1)

		if("背部特征")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_BACK_FEATURE, /obj/item/organ/back_feature, /datum/sprite_accessory/back_feature, "选择背部特征", "背部特征定制")

		if("背部特征颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_BACK_FEATURE, "选择背部特征颜色", "背部特征颜色", 1)

		if("阴茎")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_PENIS, /obj/item/organ/penis, /datum/sprite_accessory/penis, "选择阴茎类型", "阴茎定制")

		if("阴茎主色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_PENIS, "选择阴茎主色", "阴茎主色", 1)

		if("阴茎副色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_PENIS, "选择阴茎副色", "阴茎副色", 2)

		if("penis size")
			should_update = fleshcraft_change_size(H, chooser, ORGAN_SLOT_PENIS, "选择阴茎大小", "阴茎大小", "penis_size", GLOB.named_penis_sizes)

		if("睾丸")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_TESTICLES, /obj/item/organ/testicles, /datum/sprite_accessory/testicles, "选择睾丸类型", "睾丸定制")

		if("睾丸颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_TESTICLES, "选择睾丸颜色", "睾丸颜色", 1)

		if("睾丸大小")
			should_update = fleshcraft_change_size(H, chooser, ORGAN_SLOT_TESTICLES, "选择睾丸大小", "睾丸大小", "ball_size", list("小" = 1, "中" = 2, "大" = 3))

		if("乳房")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_BREASTS, /obj/item/organ/breasts, /datum/sprite_accessory/breasts, "选择乳房类型", "乳房定制")

		if("乳房颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_BREASTS, "选择乳房颜色", "乳房颜色", 1)

		if("乳房大小")
			should_update = fleshcraft_change_size(H, chooser, ORGAN_SLOT_BREASTS, "选择乳房大小", "乳房大小", "breast_size", list("平坦" = 0, "微隆" = 1, "小巧" = 2, "适中" = 3, "丰满" = 4, "丰盈" = 5, "沉甸" = 6, "硕大" = 7, "庞大" = 8, "夸张" = 9))

		if("阴道")
			should_update = fleshcraft_change_accessory_organ(H, chooser, ORGAN_SLOT_VAGINA, /obj/item/organ/vagina, /datum/sprite_accessory/vagina, "选择阴道类型", "阴道定制")

		if("阴道颜色")
			should_update = fleshcraft_change_organ_color(H, chooser, ORGAN_SLOT_VAGINA, "选择阴道颜色", "阴道颜色", 1)

	if(should_update)
		H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
		return TRUE

	return FALSE

/proc/fleshcraft_reset_appearance(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	if(!H.client || !H.client.prefs)
		to_chat(chooser, span_warning("对方没有保存角色偏好设置。"))
		return FALSE

	var/confirm = alert(chooser, "要将[H]的外貌重置为角色偏好设置中的样子吗？这会重新应用身体特征、颜色和外貌描述，但不会改变姓名、技能或能力。", "重置外貌", "是", "否")
	if(confirm != "是" || z121_sling_blocks_ability(chooser)) // 自定义修改：重置外观前复核施法者是否被绑
		return FALSE

	if(!H.client || !H.client.prefs)
		return FALSE

	var/original_name = H.real_name
	var/original_age = H.age

	if(!H.client.prefs.copy_to(H, icon_updates = FALSE, roundstart_checks = FALSE, character_setup = TRUE, preserve_vices = TRUE)) // 自定义修改：血肉塑形重置外观时保留受术者的恶习及其进度
		to_chat(chooser, span_warning("保存的外观与当前身体状况不兼容，无法重置。"))
		return FALSE

	H.real_name = original_name
	H.name = original_name
	H.dna.real_name = original_name
	if(H.mind)
		H.mind.name = original_name
	H.age = original_age

	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)

	to_chat(H, span_notice("你的身体已重置为角色偏好设置中的样子。"))
	if(H != chooser)
		to_chat(chooser, span_notice("[H]的外貌已重置。"))
	return TRUE

/proc/fleshcraft_change_head_hair(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	var/datum/customizer_choice/bodypart_feature/hair/head/humanoid/hair_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/head/humanoid)
	var/list/valid_hairstyles = list()
	for(var/hair_type in hair_choice.sprite_accessories)
		var/datum/sprite_accessory/hair/head/hair = new hair_type()
		valid_hairstyles[hair.name] = hair_type

	var/new_style = input(chooser, "为[H]选择发型", "发型设计") as null|anything in valid_hairstyles
	if(!new_style || z121_sling_blocks_ability(chooser)) // 自定义修改：发型确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	var/datum/bodypart_feature/hair/head/current_hair = null
	for(var/datum/bodypart_feature/hair/head/hair_feature in head.bodypart_features)
		current_hair = hair_feature
		break

	if(!current_hair)
		return FALSE

	var/datum/customizer_entry/hair/hair_entry = new()
	hair_entry.hair_color = current_hair.hair_color

	if(istype(current_hair, /datum/bodypart_feature/hair/head))
		hair_entry.natural_gradient = current_hair.natural_gradient
		hair_entry.natural_color = current_hair.natural_color
		if(hasvar(current_hair, "hair_dye_gradient"))
			hair_entry.dye_gradient = current_hair.hair_dye_gradient
		if(hasvar(current_hair, "hair_dye_color"))
			hair_entry.dye_color = current_hair.hair_dye_color

	var/datum/bodypart_feature/hair/head/new_hair = new()
	new_hair.set_accessory_type(valid_hairstyles[new_style], hair_entry.hair_color, H)
	hair_choice.customize_feature(new_hair, H, null, hair_entry)

	head.remove_bodypart_feature(current_hair)
	head.add_bodypart_feature(new_hair)
	return TRUE

/proc/fleshcraft_change_head_hair_color(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	var/new_hair_color = color_pick_sanitized(chooser, "为[H]选择发色", "发色", H.hair_color)
	if(!new_hair_color || z121_sling_blocks_ability(chooser)) // 自定义修改：发色确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	var/datum/customizer_choice/bodypart_feature/hair/head/humanoid/hair_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/head/humanoid)
	var/datum/customizer_entry/hair/hair_entry = new()
	hair_entry.hair_color = sanitize_hexcolor(new_hair_color, 6, TRUE)

	var/datum/bodypart_feature/hair/head/current_hair = null
	for(var/datum/bodypart_feature/hair/head/hair_feature in head.bodypart_features)
		current_hair = hair_feature
		break

	if(!current_hair)
		return FALSE

	var/datum/bodypart_feature/hair/head/new_hair = new()
	new_hair.set_accessory_type(current_hair.accessory_type, null, H)
	hair_choice.customize_feature(new_hair, H, null, hair_entry)

	H.hair_color = hair_entry.hair_color
	H.dna.update_ui_block(DNA_HAIR_COLOR_BLOCK)

	head.remove_bodypart_feature(current_hair)
	head.add_bodypart_feature(new_hair)

	H.dna.species.handle_body(H)
	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE

/proc/fleshcraft_change_facial_hair(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	var/datum/customizer_choice/bodypart_feature/hair/facial/humanoid/facial_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/facial/humanoid)
	var/list/valid_facial_hairstyles = list()
	for(var/facial_type in facial_choice.sprite_accessories)
		var/datum/sprite_accessory/hair/facial/facial = new facial_type()
		valid_facial_hairstyles[facial.name] = facial_type

	var/new_style = input(chooser, "为[H]选择胡须样式", "胡须造型") as null|anything in valid_facial_hairstyles
	if(!new_style || z121_sling_blocks_ability(chooser)) // 自定义修改：胡须确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	var/datum/bodypart_feature/hair/facial/current_facial = null
	for(var/datum/bodypart_feature/hair/facial/facial_feature in head.bodypart_features)
		current_facial = facial_feature
		break

	if(!current_facial)
		return FALSE

	var/datum/customizer_entry/hair/facial/facial_entry = new()
	facial_entry.hair_color = current_facial.hair_color

	var/datum/bodypart_feature/hair/facial/new_facial = new()
	new_facial.set_accessory_type(valid_facial_hairstyles[new_style], facial_entry.hair_color, H)
	facial_choice.customize_feature(new_facial, H, null, facial_entry)

	head.remove_bodypart_feature(current_facial)
	head.add_bodypart_feature(new_facial)
	return TRUE

/proc/fleshcraft_change_facial_hair_color(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	var/new_facial_hair_color = color_pick_sanitized(chooser, "为[H]选择胡须颜色", "胡须颜色", H.facial_hair_color)
	if(!new_facial_hair_color || z121_sling_blocks_ability(chooser)) // 自定义修改：胡须颜色确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	var/datum/customizer_choice/bodypart_feature/hair/facial/humanoid/facial_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/facial/humanoid)
	var/datum/customizer_entry/hair/facial/facial_entry = new()

	var/datum/bodypart_feature/hair/facial/current_facial = null
	for(var/datum/bodypart_feature/hair/facial/facial_feature in head.bodypart_features)
		current_facial = facial_feature
		break

	if(!current_facial)
		return FALSE

	facial_entry.hair_color = sanitize_hexcolor(new_facial_hair_color, 6, TRUE)
	facial_entry.accessory_type = current_facial.accessory_type

	var/datum/bodypart_feature/hair/facial/new_facial = new()
	new_facial.set_accessory_type(current_facial.accessory_type, null, H)
	facial_choice.customize_feature(new_facial, H, null, facial_entry)

	H.facial_hair_color = facial_entry.hair_color
	H.dna.update_ui_block(DNA_FACIAL_HAIR_COLOR_BLOCK)
	head.remove_bodypart_feature(current_facial)
	head.add_bodypart_feature(new_facial)
	return TRUE

/proc/fleshcraft_change_eye_color(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	var/new_eye_color = color_pick_sanitized(chooser, "为[H]选择眼睛颜色", "眼睛颜色", H.eye_color)
	if(!new_eye_color || z121_sling_blocks_ability(chooser)) // 自定义修改：眼睛颜色确认后复核施法者是否被绑
		return FALSE

	new_eye_color = sanitize_hexcolor(new_eye_color, 6, TRUE)
	var/obj/item/organ/eyes/eyes = H.getorganslot(ORGAN_SLOT_EYES)
	if(eyes)
		eyes.Remove(H)
		eyes.eye_color = new_eye_color
		eyes.Insert(H, TRUE, FALSE)
	H.eye_color = new_eye_color
	H.dna.features["eye_color"] = new_eye_color
	H.dna.update_ui_block(DNA_EYE_COLOR_BLOCK)
	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE

/proc/fleshcraft_change_simple_color_feature(mob/living/carbon/human/H, mob/living/carbon/human/chooser, var_name, prompt, title)
	var/current_color = H.vars[var_name]
	var/new_color = color_pick_sanitized(chooser, "为[H][prompt]", title, current_color)
	if(!new_color || z121_sling_blocks_ability(chooser)) // 自定义修改：外观颜色确认后复核施法者是否被绑
		return FALSE

	H.vars[var_name] = new_color
	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE

/proc/fleshcraft_change_dna_color_feature(mob/living/carbon/human/H, mob/living/carbon/human/chooser, feature_key, prompt, title)
	var/current_color = H.dna.features[feature_key] || "#FFFFFF"
	var/new_color = color_pick_sanitized(chooser, "为[H][prompt]", title, current_color)
	if(!new_color || z121_sling_blocks_ability(chooser)) // 自定义修改：特征颜色确认后复核施法者是否被绑
		return FALSE

	H.dna.features[feature_key] = new_color
	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE

/proc/fleshcraft_change_hair_gradient(mob/living/carbon/human/H, mob/living/carbon/human/chooser, natural = TRUE)
	var/datum/customizer_choice/bodypart_feature/hair/head/humanoid/hair_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/head/humanoid)
	var/list/valid_gradients = list()
	for(var/gradient_type in GLOB.hair_gradients)
		add_hair_gradient_option(valid_gradients, gradient_type)

	var/new_style = input(chooser, "为[H]选择[natural ? "天然" : "染色"]渐变", "头发渐变") as null|anything in valid_gradients
	if(!new_style || z121_sling_blocks_ability(chooser)) // 自定义修改：渐变样式确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	var/datum/bodypart_feature/hair/head/current_hair = null
	for(var/datum/bodypart_feature/hair/head/hair_feature in head.bodypart_features)
		current_hair = hair_feature
		break

	if(!current_hair)
		return FALSE

	var/datum/customizer_entry/hair/hair_entry = new()
	hair_entry.hair_color = current_hair.hair_color
	hair_entry.natural_gradient = current_hair.natural_gradient
	hair_entry.natural_color = current_hair.natural_color
	hair_entry.dye_gradient = current_hair.hair_dye_gradient
	hair_entry.dye_color = current_hair.hair_dye_color
	hair_entry.accessory_type = current_hair.accessory_type

	if(natural)
		hair_entry.natural_gradient = valid_gradients[new_style]
	else
		hair_entry.dye_gradient = valid_gradients[new_style]

	var/datum/bodypart_feature/hair/head/new_hair = new()
	new_hair.set_accessory_type(current_hair.accessory_type, null, H)
	hair_choice.customize_feature(new_hair, H, null, hair_entry)

	head.remove_bodypart_feature(current_hair)
	head.add_bodypart_feature(new_hair)
	return TRUE

/proc/fleshcraft_change_hair_gradient_color(mob/living/carbon/human/H, mob/living/carbon/human/chooser, natural = TRUE)
	var/new_gradient_color = color_pick_sanitized(chooser, "为[H]选择[natural ? "天然" : "染色"]渐变的颜色", "[natural ? "天然" : "染色"]渐变颜色", H.hair_color)
	if(!new_gradient_color || z121_sling_blocks_ability(chooser)) // 自定义修改：渐变颜色确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	var/datum/customizer_choice/bodypart_feature/hair/head/humanoid/hair_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/head/humanoid)
	var/datum/customizer_entry/hair/hair_entry = new()

	var/datum/bodypart_feature/hair/head/current_hair = null
	for(var/datum/bodypart_feature/hair/head/hair_feature in head.bodypart_features)
		current_hair = hair_feature
		break

	if(!current_hair)
		return FALSE

	hair_entry.hair_color = current_hair.hair_color
	hair_entry.natural_gradient = current_hair.natural_gradient
	hair_entry.natural_color = current_hair.natural_color
	hair_entry.dye_gradient = current_hair.hair_dye_gradient
	hair_entry.dye_color = current_hair.hair_dye_color
	hair_entry.accessory_type = current_hair.accessory_type

	if(natural)
		hair_entry.natural_color = sanitize_hexcolor(new_gradient_color, 6, TRUE)
	else
		hair_entry.dye_color = sanitize_hexcolor(new_gradient_color, 6, TRUE)

	var/datum/bodypart_feature/hair/head/new_hair = new()
	new_hair.set_accessory_type(current_hair.accessory_type, null, H)
	hair_choice.customize_feature(new_hair, H, null, hair_entry)

	head.remove_bodypart_feature(current_hair)
	head.add_bodypart_feature(new_hair)
	return TRUE

/proc/fleshcraft_change_head_feature(mob/living/carbon/human/H, mob/living/carbon/human/chooser, customizer_choice_path, feature_path, accessory_root, prompt, title)
	var/datum/customizer_choice/bodypart_feature/feature_choice = CUSTOMIZER_CHOICE(customizer_choice_path)
	var/list/valid_features = list("none")
	for(var/accessory_type in feature_choice.sprite_accessories)
		var/datum/sprite_accessory/A = new accessory_type()
		valid_features[A.name] = accessory_type

	var/new_style = input(chooser, "为[H][prompt]", title) as null|anything in valid_features
	if(!new_style || z121_sling_blocks_ability(chooser)) // 自定义修改：头部特征确认后复核施法者是否被绑
		return FALSE

	var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
	if(!head || !head.bodypart_features)
		return FALSE

	for(var/datum/bodypart_feature/old_feature in head.bodypart_features)
		if(istype(old_feature, feature_path))
			head.remove_bodypart_feature(old_feature)
			break

	if(new_style != "none")
		var/datum/bodypart_feature/new_feature = new feature_path()
		new_feature.set_accessory_type(valid_features[new_style], H.hair_color, H)
		head.add_bodypart_feature(new_feature)

	return TRUE

/proc/fleshcraft_change_descriptor(mob/living/carbon/human/H, mob/living/carbon/human/chooser)
	var/list/descriptor_categories = list()
	for(var/choice_type in typesof(/datum/descriptor_choice))
		if(is_abstract(choice_type))
			continue
		var/datum/descriptor_choice/choice = DESCRIPTOR_CHOICE(choice_type)
		descriptor_categories[choice.name] = choice_type

	var/chosen_category = input(chooser, "要修改[H]的哪类外貌描述？", "外貌描述类别") as null|anything in descriptor_categories
	if(!chosen_category)
		return FALSE

	var/datum/descriptor_choice/chosen_choice = DESCRIPTOR_CHOICE(descriptor_categories[chosen_category])
	if(!chosen_choice)
		return FALSE

	var/list/descriptor_options = list()
	for(var/desc_type in chosen_choice.descriptors)
		var/datum/mob_descriptor/desc = MOB_DESCRIPTOR(desc_type)
		descriptor_options[desc.name] = desc_type

	var/chosen_descriptor_name = input(chooser, "选择[H]的[chosen_category]", "选择[chosen_category]") as null|anything in descriptor_options
	if(!chosen_descriptor_name || z121_sling_blocks_ability(chooser)) // 自定义修改：描述确认后复核施法者是否被绑
		return FALSE

	var/new_descriptor_type = descriptor_options[chosen_descriptor_name]
	var/datum/mob_descriptor/new_desc = MOB_DESCRIPTOR(new_descriptor_type)
	if(H.mob_descriptors)
		for(var/old_desc_type in H.mob_descriptors)
			var/datum/mob_descriptor/old_desc = MOB_DESCRIPTOR(old_desc_type)
			if(old_desc.slot == new_desc.slot)
				H.remove_mob_descriptor(old_desc_type)
				break

	H.add_mob_descriptor(new_descriptor_type)
	to_chat(H, span_notice("你的[chosen_category]已变为[chosen_descriptor_name]。"))
	if(H != chooser)
		to_chat(chooser, span_notice("[H]的[chosen_category]已变为[chosen_descriptor_name]。"))
	return TRUE

/proc/fleshcraft_change_accessory_organ(mob/living/carbon/human/H, mob/living/carbon/human/chooser, organ_slot, organ_path, accessory_root, prompt, title)
	var/list/valid_types = list("none")
	for(var/accessory_path in subtypesof(accessory_root))
		var/datum/sprite_accessory/A = new accessory_path()
		valid_types[A.name] = accessory_path

	var/new_style = input(chooser, "为[H][prompt]", title) as null|anything in valid_types
	if(!new_style || z121_sling_blocks_ability(chooser)) // 自定义修改：器官样式确认后复核施法者是否被绑
		return FALSE

	if(new_style == "none")
		var/obj/item/organ/O = H.getorganslot(organ_slot)
		if(O)
			O.Remove(H)
			qdel(O)
			H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
			return TRUE
		return FALSE

	var/obj/item/organ/O = H.getorganslot(organ_slot)
	var/new_accessory_type = valid_types[new_style]
	var/replace_tail = FALSE
	if(organ_slot == ORGAN_SLOT_TAIL)
		var/wants_tail_maw = new_accessory_type == /datum/sprite_accessory/tail/manticore
		if(wants_tail_maw)
			organ_path = /obj/item/organ/tail/manticore
		replace_tail = wants_tail_maw != istype(O, /obj/item/organ/tail/manticore)
	if(!O || replace_tail)
		O = new organ_path()
		O.Insert(H, TRUE, FALSE)

	O.accessory_type = new_accessory_type
	O.build_colors_for_accessory(null)
	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE

/proc/fleshcraft_change_organ_color(mob/living/carbon/human/H, mob/living/carbon/human/chooser, organ_slot, prompt, title, color_index = 1, dna_feature_key = null)
	var/obj/item/organ/O = H.getorganslot(organ_slot)
	if(!O)
		to_chat(chooser, span_warning("[H]没有该器官。"))
		return FALSE

	var/list/current_colors = list()
	if(O.accessory_colors)
		current_colors = color_string_to_list(O.accessory_colors)

	var/fallback = H.dna.features["mcolor"] || H.skin_tone || "#FFFFFF"
	while(length(current_colors) < color_index)
		current_colors += fallback

	var/new_color = color_pick_sanitized(chooser, "为[H][prompt]", title, current_colors[color_index])
	if(!new_color || z121_sling_blocks_ability(chooser)) // 自定义修改：器官颜色确认后复核施法者是否被绑
		return FALSE

	O.Remove(H)
	current_colors[color_index] = sanitize_hexcolor(new_color, 6, TRUE)
	O.accessory_colors = color_list_to_string(current_colors)
	O.Insert(H, TRUE, FALSE)

	if(dna_feature_key)
		H.dna.features[dna_feature_key] = current_colors[color_index]

	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE

/proc/fleshcraft_change_size(mob/living/carbon/human/H, mob/living/carbon/human/chooser, organ_slot, prompt, title, var_name, list/size_map)
	var/obj/item/organ/O = H.getorganslot(organ_slot)
	if(!O)
		to_chat(chooser, span_warning("[H]没有该器官。"))
		return FALSE

	var/new_size = input(chooser, "为[H][prompt]", title) as null|anything in size_map
	if(!new_size || z121_sling_blocks_ability(chooser)) // 自定义修改：尺寸确认后复核施法者是否被绑
		return FALSE

	O.vars[var_name] = size_map[new_size]
	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	return TRUE
