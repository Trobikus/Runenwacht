class_name Quests
## Nebenquests und das Angebot des Händlers.

## Fortschritt je Quest: -1 nicht angenommen, 0 bis Ziel läuft, Ziel + 1 abgegeben.
const SIDE := [
	{"name": "Schleimplage", "kind": "slime", "goal": 8, "gold": 60, "xp": 80, "item": -1,
		"task": "Besiege Schleime", "text": "Die Schleime fressen unsere Vorräte. Acht weniger, und ich kann wieder schlafen."},
	{"name": "Unruhige Gräber", "kind": "skeleton", "goal": 5, "gold": 110, "xp": 130, "item": 1,
		"task": "Besiege Skelette", "text": "Auf dem Friedhof im Osten steht wieder auf, was liegen sollte. Schick fünf zurück."},
	{"name": "Truhen der Wacht", "kind": "chest", "goal": 3, "gold": 90, "xp": 100, "item": 1,
		"task": "Öffne alte Truhen", "text": "Die Wacht hat Truhen im Tal versteckt. Öffne drei, bevor es andere tun."},
]

const POTION_PRICE := 25
## Preis nach Seltenheit, beim Verkauf gibt es ein Viertel.
const PRICES := [40, 160, 500]
const STOCK: Array[String] = ["iron_sword", "apprentice_staff", "short_bow", "leather_cap", "crystal_staff",
		"hunter_bow", "war_axe", "iron_helm"]


static func price(id: String) -> int:
	return PRICES[Items.rarity_of(id)]


static func sell_price(id: String) -> int:
	return price(id) / 4
