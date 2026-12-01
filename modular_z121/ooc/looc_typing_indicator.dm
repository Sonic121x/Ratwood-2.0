//鼠木修改 LOOC气泡
/mob/living
	/// The current LOOC input's appearance, also used to identify that input when it closes.
	var/mutable_appearance/looc_typing_indicator
	var/looc_typing_indicator_timerid

// Keep one visual bubble per mob and let the original IC entry points take priority.
/mob/living/display_typing_indicator()
	clear_looc_typing_indicator()
	return ..()

/mob/living/clear_typing_indicator()
	clear_looc_typing_indicator()
	return ..()

/mob/living/proc/display_looc_typing_indicator()
	if(!typing_indicator_enabled || stat != CONSCIOUS || typing_indicator_current || looc_typing_indicator)
		return null
	if(GLOB.say_disabled || !(client?.prefs?.chat_toggles & CHAT_OOC))
		return null

	var/mutable_appearance/indicator = generate_typing_indicator()
	indicator.icon = 'modular_z121/ooc/looc_typing_indicator.dmi'
	indicator.icon_state = "looc"
	looc_typing_indicator = indicator
	add_overlay(indicator)
	update_vision_cone()
	looc_typing_indicator_timerid = addtimer(CALLBACK(src, PROC_REF(clear_looc_typing_indicator), indicator), TYPING_INDICATOR_TIMEOUT, TIMER_STOPPABLE)
	return indicator

/mob/living/proc/clear_looc_typing_indicator(mutable_appearance/expected_indicator = looc_typing_indicator)
	if(!expected_indicator || looc_typing_indicator != expected_indicator)
		return
	looc_typing_indicator = null
	if(looc_typing_indicator_timerid)
		deltimer(looc_typing_indicator_timerid)
		looc_typing_indicator_timerid = null
	cut_overlay(expected_indicator)
	update_vision_cone()
//鼠木修改 LOOC气泡结束
