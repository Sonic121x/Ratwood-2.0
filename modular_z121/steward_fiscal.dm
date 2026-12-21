/obj/structure/roguemachine/steward/proc/choose_fiscal_subject(mob/user, prompt, list/candidates)
	var/list/choices = SStreasury.fiscal_choices(candidates)
	var/label = input(user, prompt, src) as null|anything in choices
	return label ? choices[label] : null

/obj/structure/roguemachine/steward/proc/fiscal_account_labels(list/candidates)
	var/list/choices = SStreasury.fiscal_choices(candidates)
	var/list/labels = list()
	for(var/label in choices)
		labels[choices[label]] = html_encode(label)
	return labels

/datum/controller/subsystem/treasury/proc/unregister_forgiven_loan(mob/living/carbon/human/debtor, datum/loan/forgiven)
	if(forgiven.defaulted)
		REMOVE_TRAIT(debtor, forgiven.get_faction_debtor_trait(), TRAIT_GENERIC)
	loans -= forgiven
