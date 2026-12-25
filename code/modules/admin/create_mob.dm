
/datum/admins/proc/create_mob(mob/user)
	var/static/create_mob_html
	if (!create_mob_html)
		var/mobjs = null
		mobjs = jointext(typesof(/mob), ";")
		create_mob_html = file2text('html/create_object.html')
		create_mob_html = admin_spawn_template(create_mob_html, "创建生物", /mob) // 自定义修改：为生物搜索补齐与路径一一对应的名称
		create_mob_html = replacetext(create_mob_html, "null /* object types */", "\"[mobjs]\"")

		var/taint_block = {"<input type="checkbox" name="taints_loot" value="1" checked> 污染战利品（穿戴装备只能卖出原价的 25%）<br><br>
<input type="submit" value="生成">"}
		create_mob_html = replacetext(create_mob_html, "<input type=\"submit\" value=\"生成\">", taint_block)

	user << browse(create_panel_helper(create_mob_html, user), "window=create_mob;size=550x500") // 自定义修改：创建面板向使用者发送名称拼音资源

/proc/randomize_human(mob/living/carbon/human/H, include_gender = FALSE)
	set waitfor = 0
	if(include_gender)
		H.set_gender(pick(MALE, FEMALE))
	H.real_name = random_unique_name(H.gender)
	H.name = H.real_name
	H.set_skin_tone(random_skin_tone())
	H.eye_color = random_eye_color()
	H.dna.blood_type = random_blood_type()

	H.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)

	H.set_bark(pick(GLOB.bark_random_list))
	H.vocal_pitch = BARK_PITCH_RAND(H.gender)
	H.vocal_pitch_range = BARK_VARIANCE_RAND
