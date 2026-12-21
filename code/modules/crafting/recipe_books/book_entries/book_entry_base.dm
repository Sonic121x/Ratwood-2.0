/datum/book_entry
	abstract_type = /datum/book_entry
	var/name = "通用信息"
	var/category = "知识"

/// Returns the entry's text as HTML, under the Encyclopedia's own title. Some entries describe live game state for the reader.
/datum/book_entry/proc/inner_book_html(mob/user)
