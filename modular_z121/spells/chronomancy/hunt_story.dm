/proc/chrono_story(n, ending = FALSE)
	var/static/list/hunt_stories
	if(!hunt_stories)
		var/raw = file2text('modular_z121/spells/chronomancy/hunt_story.json')
		if(raw)
			hunt_stories = json_decode(raw)
	if(!islist(hunt_stories) || n < 1 || n > length(hunt_stories))
		return ""
	var/list/entry = hunt_stories[n]
	if(!islist(entry))
		return ""
	return ending ? entry["ending"] : entry["intro"]
