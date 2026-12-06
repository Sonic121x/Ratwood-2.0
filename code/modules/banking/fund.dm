/datum/fund
	var/name
	var/account_id // 自定义修改：流水使用账户在本回合的唯一编号
	var/balance = 0
	var/currency = CURRENCY_MAMMON
	var/datum/weakref/owner_ref
	var/created_at
	var/tax_debt = 0
	var/list/pending_micro = list()
	var/wages_suspended = FALSE

/datum/fund/New(fund_name, mob/living/fund_owner, starting_balance = 0, fund_currency = CURRENCY_MAMMON)
	. = ..()
	var/static/last_account_id = 0
	account_id = ++last_account_id // 自定义修改：每个个人或机构账户只在创建时分配编号
	name = fund_name
	if(fund_owner)
		owner_ref = WEAKREF(fund_owner)
	balance = starting_balance
	currency = fund_currency
	created_at = world.time

/datum/fund/proc/get_owner()
	return owner_ref?.resolve()

/datum/fund/proc/get_transaction_name()
	var/mob/living/owner = get_owner()
	return owner?.real_name || name // 自定义修改：记账时取持有人当时的真名，机构使用基金名

/datum/fund/church
/datum/fund/merchant
/datum/fund/bathhouse
/datum/fund/innkeeper
