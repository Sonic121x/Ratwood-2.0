// 仅加入「发声效果」列表，不替换角色已选的音色或语音包。
/datum/bark/avali
	name = "阿瓦利短鸣"
	id = "avali"
	soundpath = 'modular_z121/species/avali/sound/speech.ogg'

// 仅在五个共用叫声和三个专属叫声上选择音效。取音时复查消音条件，
// 不重复调用会计入防刷次数的 can_speak_basic()。
/datum/emote/living/proc/avali_noise_sound(mob/living/carbon/human/H)
	if(!istype(H) || !H.has_avali_voice())
		return
	if(H.stat != CONSCIOUS || H.avali_stasis || H.IsSleeping() || H.IsUnconscious() || HAS_TRAIT(H, TRAIT_DEATHCOMA))
		return
	if(H.silent || HAS_TRAIT(H, TRAIT_EMOTEMUTE) || !H.can_speak_vocal() || !is_emote_muffled(H))
		return
	return avali_sound

/datum/emote/living/chirp/get_sound(mob/living/user)
	return is_species(user, /datum/species/avali) ? avali_noise_sound(user) : ..()

/datum/emote/living/hiss/get_sound(mob/living/user)
	return is_species(user, /datum/species/avali) ? avali_noise_sound(user) : ..()

/datum/emote/living/purr/get_sound(mob/living/user)
	return is_species(user, /datum/species/avali) ? avali_noise_sound(user) : ..()

/datum/emote/living/growl/get_sound(mob/living/user)
	return is_species(user, /datum/species/avali) ? avali_noise_sound(user) : ..()

/datum/emote/living/trill/get_sound(mob/living/user)
	return is_species(user, /datum/species/avali) ? avali_noise_sound(user) : ..()

/datum/emote/living/avali_voice/get_sound(mob/living/user)
	return avali_noise_sound(user)
