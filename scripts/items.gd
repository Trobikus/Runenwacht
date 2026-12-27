class_name Items
## Alle Gegenstände mit Werten und Voxel-Modell. Die Modelle sitzen in Figur-Koordinaten.

## Neue Plätze nur hinten anhängen, sonst passen alte Spielstände nicht mehr.
const SLOTS: Array[String] = ["weapon", "helmet", "armor", "amulet", "shield", "cape", "legs",
		"boots", "gloves", "bracers", "belt", "ring", "ring2"]
const SLOT_NAMES := {"weapon": "Waffe", "helmet": "Helm", "armor": "Rüstung", "amulet": "Amulett",
		"shield": "Schild", "cape": "Umhang", "legs": "Beine", "boots": "Stiefel",
		"gloves": "Handschuhe", "bracers": "Armschienen", "belt": "Gürtel", "ring": "Ring", "ring2": "Ring"}
## Diese Plätze bleiben nie leer.
const FIXED_SLOTS: Array[String] = ["weapon", "armor"]
const START_GEAR: Array[String] = ["rusty_sword", "hat", "robe", "", "", "", "", "", "", "", "", "", ""]
const BAG_SIZE := 20

const RARITY_NAMES: Array[String] = ["Gewöhnlich", "Selten", "Episch"]
const RARITY_COLORS: Array[Color] = [Color(0.82, 0.84, 0.86), Color(0.4, 0.65, 1.0), Color(0.82, 0.45, 1.0)]

const ALL := {
	"rusty_sword": {"name": "Rostiges Schwert", "slot": "weapon", "type": "sword", "rarity": 0, "range": 2.3, "cooldown": 0.45},
	"iron_sword": {"name": "Eisenschwert", "slot": "weapon", "type": "sword", "rarity": 0, "damage": 4, "range": 2.4, "cooldown": 0.45},
	"war_axe": {"name": "Kriegsaxt", "slot": "weapon", "type": "sword", "rarity": 1, "damage": 11, "range": 2.3, "cooldown": 0.62},
	"rune_blade": {"name": "Runenklinge", "slot": "weapon", "type": "sword", "rarity": 2, "damage": 10, "range": 2.8, "cooldown": 0.4},
	"golem_hammer": {"name": "Golemhammer", "slot": "weapon", "type": "sword", "rarity": 2, "damage": 22, "range": 2.6, "cooldown": 0.7},
	"apprentice_staff": {"name": "Lehrlingsstab", "slot": "weapon", "type": "staff", "rarity": 0, "cooldown": 0.6},
	"crystal_staff": {"name": "Kristallstab", "slot": "weapon", "type": "staff", "rarity": 1, "damage": 7, "mana": 20, "cooldown": 0.55},
	"arch_staff": {"name": "Erzmagierstab", "slot": "weapon", "type": "staff", "rarity": 2, "damage": 13, "mana": 40, "cooldown": 0.5},
	"short_bow": {"name": "Kurzbogen", "slot": "weapon", "type": "bow", "rarity": 0, "cooldown": 0.55},
	"hunter_bow": {"name": "Jagdbogen", "slot": "weapon", "type": "bow", "rarity": 1, "damage": 6, "cooldown": 0.5},
	"elven_bow": {"name": "Elfenbogen", "slot": "weapon", "type": "bow", "rarity": 2, "damage": 12, "cooldown": 0.4},
	"hat": {"name": "Abenteurerhut", "slot": "helmet", "rarity": 0},
	"leather_cap": {"name": "Lederkappe", "slot": "helmet", "rarity": 0, "hp": 10},
	"iron_helm": {"name": "Eisenhelm", "slot": "helmet", "rarity": 1, "hp": 20, "defense": 6},
	"crown": {"name": "Runenkrone", "slot": "helmet", "rarity": 2, "hp": 20, "mana": 30},
	"robe": {"name": "Reisegewand", "slot": "armor", "rarity": 0},
	"leather_vest": {"name": "Lederwams", "slot": "armor", "rarity": 0, "hp": 15, "defense": 6},
	"chain_mail": {"name": "Kettenhemd", "slot": "armor", "rarity": 1, "hp": 25, "defense": 14},
	"rune_armor": {"name": "Runenrüstung", "slot": "armor", "rarity": 2, "hp": 45, "defense": 22},
	"bone_amulet": {"name": "Knochenamulett", "slot": "amulet", "rarity": 0, "damage": 2},
	"mana_stone": {"name": "Manastein", "slot": "amulet", "rarity": 1, "mana": 40},
	"golem_heart": {"name": "Golemherz", "slot": "amulet", "rarity": 2, "hp": 30, "damage": 5},
	"wood_shield": {"name": "Holzschild", "slot": "shield", "rarity": 0, "defense": 5},
	"iron_shield": {"name": "Eisenschild", "slot": "shield", "rarity": 1, "hp": 10, "defense": 10},
	"rune_shield": {"name": "Runenschild", "slot": "shield", "rarity": 2, "hp": 20, "defense": 15},
	"travel_cape": {"name": "Reiseumhang", "slot": "cape", "rarity": 0, "hp": 6},
	"red_cape": {"name": "Roter Umhang", "slot": "cape", "rarity": 1, "hp": 14, "defense": 3},
	"star_cape": {"name": "Sternenumhang", "slot": "cape", "rarity": 2, "hp": 15, "mana": 30},
	"leather_pants": {"name": "Lederhose", "slot": "legs", "rarity": 0, "defense": 3},
	"iron_greaves": {"name": "Eisenbeinlinge", "slot": "legs", "rarity": 1, "hp": 10, "defense": 6},
	"rune_greaves": {"name": "Runenbeinlinge", "slot": "legs", "rarity": 2, "hp": 20, "defense": 9},
	"leather_boots": {"name": "Lederstiefel", "slot": "boots", "rarity": 0, "defense": 2},
	"iron_boots": {"name": "Eisenstiefel", "slot": "boots", "rarity": 1, "hp": 8, "defense": 4},
	"wind_boots": {"name": "Windstiefel", "slot": "boots", "rarity": 2, "defense": 4, "speed": 1},
	"leather_gloves": {"name": "Lederhandschuhe", "slot": "gloves", "rarity": 0, "damage": 1},
	"iron_gauntlets": {"name": "Panzerhandschuhe", "slot": "gloves", "rarity": 1, "damage": 3, "defense": 3},
	"leather_bracers": {"name": "Lederarmschienen", "slot": "bracers", "rarity": 0, "defense": 2},
	"rune_bracers": {"name": "Runenarmschienen", "slot": "bracers", "rarity": 2, "damage": 4, "defense": 4},
	"rope_belt": {"name": "Strickgürtel", "slot": "belt", "rarity": 0, "hp": 8},
	"champion_belt": {"name": "Heldengürtel", "slot": "belt", "rarity": 1, "hp": 20, "damage": 2},
	"copper_ring": {"name": "Kupferring", "slot": "ring", "rarity": 0, "damage": 1},
	"silver_ring": {"name": "Silberring", "slot": "ring", "rarity": 1, "mana": 20},
	"ruby_ring": {"name": "Rubinring", "slot": "ring", "rarity": 2, "damage": 4, "hp": 15},
}

## Was zufällig fallen kann, nach Seltenheit. Der Golemhammer kommt nur vom Boss.
const POOLS := [
	["iron_sword", "apprentice_staff", "short_bow", "leather_cap", "leather_vest", "bone_amulet", "wood_shield", "travel_cape",
			"leather_pants", "leather_boots", "leather_gloves", "leather_bracers", "rope_belt", "copper_ring"],
	["war_axe", "crystal_staff", "hunter_bow", "iron_helm", "chain_mail", "mana_stone", "iron_shield", "red_cape", "iron_greaves",
			"iron_boots", "iron_gauntlets", "champion_belt", "silver_ring"],
	["rune_blade", "arch_staff", "elven_bow", "crown", "rune_armor", "golem_heart", "rune_shield", "star_cape", "rune_greaves",
			"wind_boots", "rune_bracers", "ruby_ring"],
]


static func exists(id: String) -> bool:
	return ALL.has(id)


static func get_name_of(id: String) -> String:
	return ALL[id].name


static func slot_of(id: String) -> String:
	return ALL[id].slot


static func rarity_of(id: String) -> int:
	return ALL[id].rarity


static func stat(id: String, key: String) -> float:
	return float(ALL[id].get(key, 0)) if ALL.has(id) else 0.0


static func random_of(rarity: int) -> String:
	return POOLS[rarity].pick_random()


static func describe(id: String) -> String:
	var parts := PackedStringArray()
	for entry: Array in [["damage", "+%d Schaden"], ["hp", "+%d Leben"], ["mana", "+%d Mana"], ["defense", "%d%% Schutz"], ["speed", "+%d Tempo"]]:
		if ALL[id].has(entry[0]):
			parts.append(entry[1] % ALL[id][entry[0]])
	if ALL[id].has("type"):
		parts.insert(0, {"sword": "Nahkampf", "staff": "Zauberstab", "bow": "Bogen"}[ALL[id].type])
	if ALL[id].has("cooldown"):
		var cooldown: float = ALL[id].cooldown
		parts.append("schnell" if cooldown < 0.45 else ("langsam" if cooldown > 0.55 else "normal schnell"))
	return ", ".join(parts) if not parts.is_empty() else "keine Boni"


## Die Figur ohne alles, was man an- und ablegen kann.
static func build_body(parent: Node3D) -> void:
	var skin := Color(0.95, 0.76, 0.6)
	var body := Vox.new(0.1)
	for x: float in [-0.15, 0.15]:
		body.box(Vector3(x, 0.15, 0), Vector3(0.2, 0.3, 0.2), Color(0.25, 0.18, 0.14))
		body.box(Vector3(x * 2.3, 0.45, 0), Vector3(0.1, 0.1, 0.2), skin)
	body.box(Vector3(0, 1.25, 0), Vector3(0.6, 0.5, 0.6), skin)
	for x: float in [-0.15, 0.15]:
		body.box(Vector3(x, 1.25, -0.25), Vector3(0.1, 0.1, 0.1), Color(0.12, 0.1, 0.12))
	body.box(Vector3(0, 1.5, 0.05), Vector3(0.6, 0.1, 0.5), Color(0.4, 0.25, 0.12))
	body.place(parent)


## Baut das Modell eines Gegenstands unter "parent". Waffen liegen entlang -Z.
static func build(parent: Node3D, id: String, color: Color, second_hand := false) -> void:
	match slot_of(id):
		"weapon":
			_weapon(parent, id)
		"helmet":
			_helmet(parent, id, color)
		"armor":
			_armor(parent, id, color)
		"amulet":
			_amulet(parent, id)
		"shield":
			_shield(parent, id)
		"cape":
			_cape(parent, id)
		"ring":
			_ring(parent, id, second_hand)
		_:
			_limbs(parent, id)


## Mitte und Größe aller Würfel unter einem Knoten.
static func bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for child in node.get_children():
		if child is MeshInstance3D:
			var box: AABB = child.transform * child.mesh.get_aabb()
			result = box if first else result.merge(box)
			first = false
	return result


static func _shield(parent: Node3D, id: String) -> void:
	var vox := Vox.new(0.08)
	var face: Color = {"wood_shield": Color(0.55, 0.37, 0.2), "iron_shield": Color(0.62, 0.66, 0.74),
			"rune_shield": Color(0.3, 0.24, 0.52)}[id]
	var rim: Color = {"wood_shield": Color(0.4, 0.42, 0.46), "iron_shield": Color(0.8, 0.2, 0.2),
			"rune_shield": Color(0.95, 0.75, 0.25)}[id]
	vox.box(Vector3(-0.44, 0.72, -0.2), Vector3(0.48, 0.48, 0.08), rim)
	vox.box(Vector3(-0.44, 0.4, -0.2), Vector3(0.32, 0.16, 0.08), rim)
	vox.box(Vector3(-0.44, 0.72, -0.24), Vector3(0.32, 0.32, 0.08), face)
	vox.box(Vector3(-0.44, 0.72, -0.32), Vector3(0.16, 0.16, 0.08), rim.lightened(0.2))
	vox.place(parent)


static func _cape(parent: Node3D, id: String) -> void:
	var cloth: Color = {"travel_cape": Color(0.35, 0.42, 0.28), "red_cape": Color(0.72, 0.14, 0.16),
			"star_cape": Color(0.16, 0.16, 0.42)}[id]
	Vox.new(0.1).box(Vector3(0, 0.65, 0.3), Vector3(0.6, 0.7, 0.1), cloth) \
			.box(Vector3(0, 0.25, 0.4), Vector3(0.8, 0.3, 0.1), cloth.darkened(0.12)) \
			.box(Vector3(0, 1.05, 0.3), Vector3(0.8, 0.1, 0.1), Color(0.9, 0.72, 0.3)).place(parent)
	if id == "star_cape":
		var stars := Vox.new(0.05, 1.5)
		for at: Array in [[-0.2, 0.75], [0.15, 0.6], [-0.05, 0.4], [0.25, 0.3], [-0.3, 0.25]]:
			stars.box(Vector3(at[0], at[1], 0.47 if at[1] < 0.3 else 0.37), Vector3(0.05, 0.05, 0.05), Color(1, 0.95, 0.6))
		stars.place(parent)


## Beine, Stiefel, Handschuhe, Armschienen und Gürtel: etwas dicker als das, was darunter liegt.
static func _limbs(parent: Node3D, id: String) -> void:
	var colors := {
		"leather_pants": Color(0.45, 0.29, 0.17), "iron_greaves": Color(0.62, 0.66, 0.74),
		"rune_greaves": Color(0.34, 0.27, 0.56), "leather_boots": Color(0.36, 0.22, 0.12),
		"iron_boots": Color(0.55, 0.59, 0.66), "wind_boots": Color(0.45, 0.85, 0.8),
		"leather_gloves": Color(0.42, 0.26, 0.15), "iron_gauntlets": Color(0.66, 0.7, 0.77),
		"leather_bracers": Color(0.5, 0.33, 0.19), "rune_bracers": Color(0.42, 0.3, 0.68),
		"rope_belt": Color(0.78, 0.66, 0.42), "champion_belt": Color(0.85, 0.62, 0.2),
	}
	var color: Color = colors[id]
	var vox := Vox.new(0.05)
	var slot := slot_of(id)
	if slot == "belt":
		vox.box(Vector3(0, 0.55, 0), Vector3(0.6, 0.1, 0.5), color)
		vox.box(Vector3(0, 0.55, -0.275), Vector3(0.15, 0.15, 0.05), color.lightened(0.35))
	else:
		for side: float in [-1.0, 1.0]:
			match slot:
				"legs":
					vox.box(Vector3(side * 0.175, 0.25, 0), Vector3(0.25, 0.2, 0.3), color)
				"boots":
					vox.box(Vector3(side * 0.175, 0.075, -0.05), Vector3(0.25, 0.15, 0.35), color)
				"gloves":
					vox.box(Vector3(side * 0.375, 0.45, 0), Vector3(0.15, 0.15, 0.3), color)
				"bracers":
					vox.box(Vector3(side * 0.375, 0.6, 0), Vector3(0.15, 0.15, 0.3), color)
	vox.place(parent)


static func _ring(parent: Node3D, id: String, second_hand: bool) -> void:
	var gem: Color = {"copper_ring": Color(0.85, 0.5, 0.3), "silver_ring": Color(0.9, 0.95, 1.0),
			"ruby_ring": Color(1.0, 0.2, 0.25)}[id]
	var x := -0.4 if second_hand else 0.4
	Vox.new(0.05, 1.5).box(Vector3(x, 0.45, -0.175), Vector3(0.1, 0.05, 0.05), gem).place(parent)


static func _weapon(parent: Node3D, id: String) -> void:
	var wood := Color(0.45, 0.3, 0.18)
	var gold := Color(0.85, 0.65, 0.25)
	var grip := Vox.new(0.08)
	match id:
		"rusty_sword", "iron_sword":
			var steel := Color(0.62, 0.45, 0.32) if id == "rusty_sword" else Color(0.82, 0.88, 0.95)
			var length := 0.88 if id == "rusty_sword" else 1.04
			Vox.new(0.08).box(Vector3(0, 0, -0.28 - length / 2.0), Vector3(0.08, 0.08, length), steel).place(parent)
			grip.box(Vector3(0, 0, -0.24), Vector3(0.4, 0.08, 0.08), wood if id == "rusty_sword" else gold)
			grip.box(Vector3(0, 0, -0.08), Vector3(0.08, 0.08, 0.24), wood)
		"war_axe":
			grip.box(Vector3(0, 0, -0.48), Vector3(0.08, 0.08, 1.04), wood)
			grip.box(Vector3(0.2, 0, -0.88), Vector3(0.32, 0.08, 0.4), Color(0.7, 0.74, 0.8))
			grip.box(Vector3(0.4, 0, -0.88), Vector3(0.08, 0.08, 0.56), Color(0.9, 0.93, 0.97))
			grip.box(Vector3(-0.12, 0, -0.88), Vector3(0.16, 0.08, 0.24), Color(0.7, 0.74, 0.8))
		"rune_blade":
			var blade := Vox.new(0.08, 1.5)
			blade.box(Vector3(0, 0, -0.96), Vector3(0.16, 0.08, 1.2), Color(0.45, 0.85, 1.0))
			blade.box(Vector3(0, 0, -1.6), Vector3(0.08, 0.08, 0.16), Color(0.85, 0.97, 1.0))
			blade.place(parent)
			grip.box(Vector3(0, 0, -0.32), Vector3(0.48, 0.08, 0.08), Color(0.5, 0.35, 0.75))
			grip.box(Vector3(0, 0, -0.12), Vector3(0.08, 0.08, 0.32), Color(0.3, 0.2, 0.45))
		"golem_hammer":
			var stone := Color(0.46, 0.48, 0.55)
			grip.box(Vector3(0, 0, -0.48), Vector3(0.08, 0.08, 1.04), wood.darkened(0.3))
			grip.box(Vector3(0, 0, -1.12), Vector3(0.64, 0.4, 0.4), stone)
			Vox.new(0.08, 1.5).box(Vector3(0, 0.24, -1.12), Vector3(0.16, 0.08, 0.16), Color(0.35, 0.85, 1.0)).place(parent)
		"apprentice_staff", "crystal_staff", "arch_staff":
			grip.box(Vector3(0, 0, -0.4), Vector3(0.08, 0.08, 1.2), wood if id != "arch_staff" else Color(0.3, 0.2, 0.42))
			var gem: Color = {"apprentice_staff": Color(0.6, 0.9, 0.5), "crystal_staff": Color(0.4, 0.7, 1.0),
					"arch_staff": Color(1.0, 0.45, 0.9)}[id]
			Vox.new(0.08, 1.5).box(Vector3(0, 0, -1.12), Vector3(0.24, 0.24, 0.24), gem).place(parent)
			if id != "apprentice_staff":
				for x: float in [-0.2, 0.2]:
					grip.box(Vector3(x, 0, -1.04), Vector3(0.08, 0.08, 0.24), gold)
		"short_bow", "hunter_bow", "elven_bow":
			var limb: Color = {"short_bow": wood, "hunter_bow": Color(0.6, 0.22, 0.14), "elven_bow": Color(0.85, 0.85, 0.6)}[id]
			grip.box(Vector3(0.24, 0, -0.1), Vector3(0.08, 0.08, 0.32), limb.darkened(0.3))
			for side: float in [-1.0, 1.0]:
				grip.box(Vector3(0.16, 0, -0.1 + side * 0.32), Vector3(0.08, 0.08, 0.32), limb)
				grip.box(Vector3(0.08, 0, -0.1 + side * 0.52), Vector3(0.08, 0.08, 0.16), gold if id == "elven_bow" else limb)
			grip.box(Vector3(0, 0, -0.1), Vector3(0.04, 0.04, 1.12), Color(0.92, 0.92, 0.88))
	grip.place(parent)


static func _helmet(parent: Node3D, id: String, color: Color) -> void:
	var vox := Vox.new(0.1)
	match id:
		"hat":
			vox.box(Vector3(0, 1.55, 0), Vector3(0.8, 0.1, 0.8), color.darkened(0.3))
			vox.box(Vector3(0, 1.7, 0), Vector3(0.6, 0.2, 0.6), color.darkened(0.2))
			vox.box(Vector3(0, 1.9, 0.1), Vector3(0.4, 0.2, 0.4), color.darkened(0.2))
			vox.box(Vector3(0.1, 2.05, 0.2), Vector3(0.2, 0.1, 0.2), color.darkened(0.2))
		"leather_cap":
			var leather := Color(0.55, 0.36, 0.2)
			vox.box(Vector3(0, 1.55, 0), Vector3(0.6, 0.1, 0.6), leather.darkened(0.2))
			vox.box(Vector3(0, 1.65, 0), Vector3(0.4, 0.1, 0.4), leather)
			for x: float in [-0.35, 0.35]:
				vox.box(Vector3(x, 1.3, 0), Vector3(0.1, 0.4, 0.4), leather)
		"iron_helm":
			var iron := Color(0.66, 0.7, 0.77)
			vox.box(Vector3(0, 1.6, 0), Vector3(0.8, 0.2, 0.8), iron)
			vox.box(Vector3(0, 1.75, 0), Vector3(0.6, 0.1, 0.6), iron)
			vox.box(Vector3(0, 1.3, 0.35), Vector3(0.8, 0.4, 0.1), iron.darkened(0.15))
			for x: float in [-0.35, 0.35]:
				vox.box(Vector3(x, 1.3, 0), Vector3(0.1, 0.4, 0.6), iron.darkened(0.1))
			vox.box(Vector3(0, 1.4, -0.35), Vector3(0.1, 0.3, 0.1), iron)
			vox.box(Vector3(0, 1.95, 0.05), Vector3(0.1, 0.3, 0.5), Color(0.8, 0.2, 0.2))
		"crown":
			var gold := Color(0.98, 0.78, 0.25)
			for x: float in [-0.25, 0.25]:
				vox.box(Vector3(x, 1.55, 0), Vector3(0.1, 0.1, 0.6), gold)
				vox.box(Vector3(0, 1.55, x), Vector3(0.6, 0.1, 0.1), gold)
				for z: float in [-0.25, 0.25]:
					vox.box(Vector3(x, 1.7, z), Vector3(0.1, 0.2, 0.1), gold)
			Vox.new(0.1, 1.5).box(Vector3(0, 1.65, -0.3), Vector3(0.2, 0.2, 0.1), Color(0.75, 0.4, 1.0)).place(parent)
	vox.place(parent)


static func _armor(parent: Node3D, id: String, color: Color) -> void:
	var vox := Vox.new(0.1)
	var main := color
	match id:
		"leather_vest":
			main = Color(0.55, 0.36, 0.2)
		"chain_mail":
			main = Color(0.6, 0.64, 0.7)
		"rune_armor":
			main = Color(0.3, 0.24, 0.5)
	var sleeve := color.darkened(0.15) if id in ["robe", "leather_vest"] else main.darkened(0.15)
	vox.box(Vector3(0, 0.65, 0), Vector3(0.6, 0.7, 0.4), main)
	# Der Gürtel behält die Spielerfarbe, damit man sich im Koop auseinanderhält.
	vox.box(Vector3(0, 0.55, 0), Vector3(0.6, 0.1, 0.4), color.darkened(0.45) if id == "robe" else color)
	for x: float in [-0.35, 0.35]:
		vox.box(Vector3(x, 0.7, 0), Vector3(0.1, 0.4, 0.2), sleeve)
	match id:
		"leather_vest":
			vox.box(Vector3(0, 0.8, -0.2), Vector3(0.2, 0.4, 0.1), color)
		"chain_mail":
			for x: float in [-0.4, 0.4]:
				vox.box(Vector3(x, 0.95, 0), Vector3(0.2, 0.2, 0.4), main.lightened(0.15))
			vox.box(Vector3(0, 0.35, 0), Vector3(0.6, 0.1, 0.4), main.darkened(0.2))
		"rune_armor":
			var gold := Color(0.95, 0.75, 0.25)
			for x: float in [-0.45, 0.45]:
				vox.box(Vector3(x, 1.0, 0), Vector3(0.3, 0.2, 0.5), gold)
				vox.box(Vector3(x * 1.1, 1.15, 0), Vector3(0.1, 0.2, 0.2), gold)
			vox.box(Vector3(0, 0.6, 0.3), Vector3(0.6, 0.8, 0.1), color.darkened(0.1))
			Vox.new(0.1, 1.5).box(Vector3(0, 0.75, -0.21), Vector3(0.2, 0.2, 0.06), Color(0.4, 0.9, 1.0)).place(parent)
	vox.place(parent)


static func _amulet(parent: Node3D, id: String) -> void:
	var gems := {"bone_amulet": Color(0.95, 0.93, 0.82), "mana_stone": Color(0.3, 0.6, 1.0), "golem_heart": Color(1.0, 0.3, 0.25)}
	Vox.new(0.08).box(Vector3(0, 0.96, -0.24), Vector3(0.32, 0.08, 0.08), Color(0.9, 0.7, 0.3)).place(parent)
	Vox.new(0.08, 1.5).box(Vector3(0, 0.84, -0.26), Vector3(0.16, 0.16, 0.08), gems[id]).place(parent)
