// Azure-Peak/Azure-Peak 799a487c，朝圣城的专用锁号。门和钥匙初始化时依靠同一 lockid 生成锁芯编号。
/obj/item/roguekey/pilgrim/university_secure
	name = "大学高级区域钥匙"
	desc = "可开启苍蓝之地大学的实验室、图书馆和仪式塔。"
	icon_state = "greenkey"
	lockid = "university_secure"

/obj/item/roguekey/pilgrim/seneschal
	name = "首席管家住处钥匙"
	desc = "可开启朝圣堡内首席管家的私人住处。"
	lockid = "seneschal"

/obj/item/roguekey/pilgrim/veteran
	name = "老兵之家钥匙"
	desc = "可开启老兵之家的大门、卧室和阳台门。"
	lockid = "veteran"

/obj/item/roguekey/pilgrim/absolver
	name = "赦罪师寝室钥匙"
	desc = "可开启审判所内赦罪师的寝室。"
	lockid = "Absolvers"

// 先扩充本实例的钥匙清单，再由原生钥匙环创建并收纳物品，保留印章等原有内容。
/obj/item/storage/keyring/servant/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/seneschal)
	return ..()

/obj/item/storage/keyring/guardcastle/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/veteran)
	return ..()

/obj/item/storage/keyring/mage/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/university_secure)
	return ..()

/obj/item/storage/keyring/mageapprentice/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/university_secure)
	return ..()

/obj/item/storage/keyring/archivist/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/university_secure)
	return ..()

/obj/item/storage/keyring/priest/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/keeper)
	return ..()

/obj/item/storage/keyring/churchie/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/druid)
	return ..()

// 审判官和赦罪师共用审判所通道，各自持有自己的寝室钥匙。
/obj/item/storage/keyring/puritan/pilgrim
	keys = list(/obj/item/roguekey/inquisition, /obj/item/roguekey/pilgrim/absolver)

/obj/item/storage/keyring/baronretainer/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/gate)
	return ..()

/obj/item/storage/keyring/rockhillslaver/pilgrim/Initialize(mapload)
	keys = keys | list(/obj/item/roguekey/pilgrim/gate)
	return ..()

// 子职业的 pre_equip 会重建背包，且此时角色的 advjob 尚未赋值。按配装类型处理，
// 只替换已经列出的物品，避免给职业选择前的基础配装额外发一套钥匙。
/datum/outfit/proc/apply_pilgrim_keys()
	return

/datum/outfit/job/roguetown/proc/replace_pilgrim_key(original, replacement)
	if(beltl == original)
		beltl = replacement
	if(beltr == original)
		beltr = replacement
	var/index = backpack_contents?.Find(original)
	if(!index)
		return
	// 背包既有按顺序列出的物品，也有按类型指定数量的物品。保留原位置和数量。
	var/count = backpack_contents[original]
	backpack_contents = backpack_contents.Copy()
	backpack_contents[index] = replacement
	if(isnum(count))
		backpack_contents[replacement] = count

/datum/outfit/job/roguetown/vanguard/archer/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/roguekey/walls, /obj/item/storage/keyring/guard)

/datum/outfit/job/roguetown/seneschal/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/servant, /obj/item/storage/keyring/servant/pilgrim)

/datum/outfit/job/roguetown/vet/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/guardcastle, /obj/item/storage/keyring/guardcastle/pilgrim)

/datum/outfit/job/roguetown/magician/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/mage, /obj/item/storage/keyring/mage/pilgrim)

/datum/outfit/job/roguetown/wapprentice/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/mageapprentice, /obj/item/storage/keyring/mageapprentice/pilgrim)

/datum/outfit/job/roguetown/archivist/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/archivist, /obj/item/storage/keyring/archivist/pilgrim)

/datum/outfit/job/roguetown/priest/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/priest, /obj/item/storage/keyring/priest/pilgrim)

/datum/outfit/job/roguetown/martyr/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/priest, /obj/item/storage/keyring/priest/pilgrim)

/datum/outfit/job/roguetown/druid/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/churchie, /obj/item/storage/keyring/churchie/pilgrim)

/datum/outfit/job/roguetown/absolver/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/puritan, /obj/item/storage/keyring/puritan/pilgrim)

/datum/outfit/job/roguetown/baron/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/baronretainer, /obj/item/storage/keyring/baronretainer/pilgrim)

/datum/outfit/job/roguetown/baron_retainer/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/baronretainer, /obj/item/storage/keyring/baronretainer/pilgrim)

/datum/outfit/job/roguetown/slaver/apply_pilgrim_keys()
	replace_pilgrim_key(/obj/item/storage/keyring/rockhillslaver, /obj/item/storage/keyring/rockhillslaver/pilgrim)
