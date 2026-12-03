class_name ExplosionStatusEffect
extends Resource

enum Placement {
	CENTER,
	BLAST_FOOTPRINT
}

@export var effect_id: StringName
@export var placement: Placement = Placement.CENTER
