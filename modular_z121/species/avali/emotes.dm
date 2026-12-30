/mob/living/carbon/human/proc/has_avali_voice()
	if(!istype(dna?.species, /datum/species/avali))
		return FALSE
	var/obj/item/organ/tongue/avali/tongue = getorganslot(ORGAN_SLOT_TONGUE)
	return istype(tongue) && !(tongue.organ_flags & ORGAN_FAILING)

// 原版在登录、换舌头、换种族和切换隐藏设置时刷新菜单。先清理上次的专属动词，
// 再让原版按实际器官重建通用菜单，避免同名动词重复或遗留给下一个种族。
/mob/living/carbon/human/update_tongue_noise_verbs()
	var/static/list/avali_verbs = list(
		/mob/living/carbon/human/proc/avali_chirp,
		/mob/living/carbon/human/proc/avali_hiss,
		/mob/living/carbon/human/proc/avali_purr,
		/mob/living/carbon/human/proc/avali_growl,
		/mob/living/carbon/human/proc/avali_trill,
		/mob/living/carbon/human/proc/avali_scree,
		/mob/living/carbon/human/proc/avali_call,
		/mob/living/carbon/human/proc/avali_squawk,
	)
	if(/mob/living/carbon/human/proc/avali_chirp in verbs)
		remove_verb(src, avali_verbs)
	. = ..()
	if(!istype(dna?.species, /datum/species/avali))
		return
	var/static/list/shared_verbs = list(
		/mob/living/carbon/human/verb/emote_chirp,
		/mob/living/carbon/human/verb/emote_hiss,
		/mob/living/carbon/human/verb/emote_purr,
		/mob/living/carbon/human/verb/emote_growl,
		/mob/living/carbon/human/verb/emote_trill,
	)
	remove_verb(src, shared_verbs)
	if(!client?.prefs?.hide_unavailable_emotes || has_avali_voice())
		add_verb(src, avali_verbs)

// 原版 wing 在调用父级校验前就会切换姿势，且无翼时会回退到通用展翼。
// 在此统一检查菜单、文字指令与第三人称别名，保留其他种族的默认行为。
/datum/emote/living/carbon/human/wing/run_emote(mob/user, params, type_override, intentional)
	var/mob/living/carbon/human/H = user
	if(istype(H) && istype(H.dna?.species, /datum/species/avali))
		if(!can_run_emote(H, TRUE, intentional) || !H.dna.species.can_toggle_wings(H))
			return FALSE
	return ..()

/datum/emote/living
	/// 只为这八种叫声指定音效。其他表情继续使用角色的语音包。
	var/avali_sound

// 文字指令不会经过菜单的舌头检查。两种入口在此共用发声条件。
/datum/emote/living/can_run_emote(mob/user, status_check = TRUE, intentional = FALSE)
	. = ..()
	if(!. || !avali_sound)
		return
	var/mob/living/carbon/human/H = user
	if(!istype(H) || !istype(H.dna?.species, /datum/species/avali))
		return !istype(src, /datum/emote/living/avali_voice)
	if(!status_check)
		return H.has_avali_voice()
	if(!avali_noise_sound(H))
		return FALSE
	return H.can_speak_basic(key)

/datum/emote/living/chirp
	avali_sound = 'modular_z121/species/avali/sound/chirp.ogg'

/datum/emote/living/hiss
	avali_sound = 'modular_z121/species/avali/sound/hiss.ogg'

/datum/emote/living/purr
	avali_sound = 'modular_z121/species/avali/sound/purr.ogg'

/datum/emote/living/growl
	avali_sound = 'modular_z121/species/avali/sound/growl.ogg'

/datum/emote/living/trill
	avali_sound = 'modular_z121/species/avali/sound/trill.ogg'

/datum/emote/living/avali_voice
	emote_type = EMOTE_AUDIBLE | EMOTE_VISIBLE
	vary = TRUE
	show_runechat = FALSE
	anthro_noise = TRUE

/datum/emote/living/avali_voice/scree
	key = "scree"
	key_third_person = "screes!"
	message = "发出一声刺耳的尖啸！"
	avali_sound = 'modular_z121/species/avali/sound/scree.ogg'

/datum/emote/living/avali_voice/flock_call
	key = "call"
	key_third_person = "calls"
	message = "扬起头，发出悠长的呼唤。"
	avali_sound = 'modular_z121/species/avali/sound/call.ogg'

/datum/emote/living/avali_voice/squawk
	key = "squawk"
	key_third_person = "squawks!"
	message = "嘎地叫了一声！"
	avali_sound = 'modular_z121/species/avali/sound/squawk.ogg'

/mob/living/carbon/human/proc/avali_noise(noise_key)
	if(!has_avali_voice())
		show_tongue_noise_warning()
		return
	emote(noise_key, intentional = TRUE, anthro_noise = TRUE)

/mob/living/carbon/human/proc/avali_chirp()
	set name = "鸟啼"
	set category = "Emotes.Wildtongue"
	avali_noise("chirp")

/mob/living/carbon/human/proc/avali_hiss()
	set name = "嘶声"
	set category = "Emotes.Wildtongue"
	avali_noise("hiss")

/mob/living/carbon/human/proc/avali_purr()
	set name = "呼噜"
	set category = "Emotes.Wildtongue"
	avali_noise("purr")

/mob/living/carbon/human/proc/avali_growl()
	set name = "低吼"
	set category = "Emotes.Wildtongue"
	avali_noise("growl")

/mob/living/carbon/human/proc/avali_trill()
	set name = "颤鸣"
	set category = "Emotes.Wildtongue"
	avali_noise("trill")

/mob/living/carbon/human/proc/avali_scree()
	set name = "尖啸"
	set category = "Emotes.Wildtongue"
	avali_noise("scree")

/mob/living/carbon/human/proc/avali_call()
	set name = "呼唤"
	set category = "Emotes.Wildtongue"
	avali_noise("call")

/mob/living/carbon/human/proc/avali_squawk()
	set name = "嘎鸣"
	set category = "Emotes.Wildtongue"
	avali_noise("squawk")
