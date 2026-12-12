#define STAR_ICON 'modular_z121/spells/arcane/star_creation/stars.dmi'
#define STAR_CIRCLE 'modular_z121/spells/arcane/star_creation/astrolabe.dmi'
#define STAR_AMBIENCE 'modular_z121/spells/arcane/star_creation/sound/sanctuary.ogg'
#define STAR_GATE_SOUND 'modular_z121/spells/arcane/star_creation/sound/threshold.ogg'

GLOBAL_DATUM(star_rite, /datum/star_rite)
GLOBAL_VAR_INIT(star_retry_time, 0)
GLOBAL_VAR(created_star_name)

#include "circle.dm"
#include "ceremony.dm"
#include "spectacle.dm"
#include "broadcast.dm"
#include "orrery.dm"
#include "laws.dm"
#include "rewind.dm"
#include "sanctuary.dm"

#undef STAR_GATE_SOUND
#undef STAR_AMBIENCE
#undef STAR_CIRCLE
#undef STAR_ICON
