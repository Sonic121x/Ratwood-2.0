/datum/mj_seat
	var/id
	var/status = "empty"
	var/account
	var/datum/weakref/body
	var/label = "空位"
	var/points = 25000
	var/wind = 28
	var/list/hand
	var/list/melds
	var/list/river
	var/list/waits
	var/riichi = 0
	var/ippatsu = FALSE
	var/missed = FALSE
	var/auto_win = FALSE
	var/auto_discard = FALSE
	var/no_calls = FALSE
	var/list/choices
	var/list/answer
	var/bank = 0
	var/asked_at = 0
	var/revision = 0

/datum/mj_seat/New(index)
	. = ..()
	id = index
	reset_hand(1, 0)

/datum/mj_seat/proc/reset_hand(dealer, reserve)
	hand = list()
	melds = list()
	river = list()
	waits = list()
	wind = 28 + (id - dealer + 4) % 4
	riichi = 0
	ippatsu = FALSE
	missed = FALSE
	bank = reserve
	clear_request()

/datum/mj_seat/proc/clear_request()
	choices = list()
	answer = null
	asked_at = 0
	revision++

/datum/mj_seat/proc/ask(list/options)
	choices = options
	asked_at = world.time
	revision++

/datum/mj_seat/proc/find_action(action_type)
	for(var/list/option as anything in choices)
		if(option["type"] == action_type)
			return option
	return null

/datum/mj_seat/proc/furiten()
	if(missed)
		return TRUE
	for(var/list/entry as anything in river)
		if(mj_kind(entry["tile"]) in waits)
			return TRUE
	return FALSE

/datum/mj_seat/proc/closed_hand()
	for(var/list/group as anything in melds)
		if(group["type"] != "ankan")
			return FALSE
	return TRUE

/datum/mj_seat/proc/tiles_in_melds()
	var/list/tiles = list()
	for(var/list/group as anything in melds)
		tiles += group["tiles"]
	return tiles

/datum/mj_seat/proc/held_kind(kind)
	var/list/tiles = list()
	for(var/tile in hand)
		if(mj_kind(tile) == kind)
			tiles += tile
	return tiles

/datum/mj_seat/proc/waits_for(list/concealed, list/extra_kan)
	var/list/kinds = mj_waits(concealed, melds.len + (extra_kan ? 1 : 0))
	if(!kinds.len || (!melds.len && !extra_kan))
		return kinds
	// 副露或暗杠也可能占用同种四枚。只看自持牌，不排除牌河中已打光的待牌。
	var/list/owned = concealed + tiles_in_melds()
	if(extra_kan)
		owned += extra_kan
	var/list/counts = mj_counts(owned)
	for(var/kind in kinds.Copy())
		if(counts[kind] == 4)
			kinds -= kind
	return kinds

/datum/mj_seat/proc/remember_waits()
	waits = waits_for(hand)
