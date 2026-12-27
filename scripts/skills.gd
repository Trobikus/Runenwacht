class_name Skills
## Klassen, ihre Fähigkeiten und Talente.

const ORDER: Array[String] = ["warrior", "mage", "ranger"]
const MAX_RANK := 5

const CLASSES := {
	"warrior": {
		"name": "Krieger", "info": "Hält viel aus, kämpft vorne und schützt den Partner.",
		"weapon": "sword", "start": "rusty_sword", "hp": 30, "defense": 5,
		"skills": [
			{"id": "whirl", "name": "Wirbelschlag", "level": 1, "mana": 25, "cooldown": 4.0, "text": "Trifft alle Gegner um dich herum."},
			{"id": "charge", "name": "Sturmangriff", "level": 2, "mana": 20, "cooldown": 6.0, "text": "Stürmst nach vorn und betäubst, wen du triffst."},
			{"id": "guard", "name": "Schildwall", "level": 4, "mana": 35, "cooldown": 18.0, "text": "Du und nahe Gefährten erleiden 6 Sek. halben Schaden."},
			{"id": "quake", "name": "Erdspalter", "level": 6, "mana": 50, "cooldown": 14.0, "text": "Gewaltiger Schlag am Zielpunkt, betäubt."},
		],
		"talents": [
			{"name": "Stärke", "text": "+3 Schaden", "damage": 3},
			{"name": "Zähigkeit", "text": "+20 Leben", "hp": 20},
			{"name": "Abhärtung", "text": "+3% Schutz", "defense": 3},
			{"name": "Waffenmeister", "text": "+10% Fähigkeitsschaden", "power": 10},
		],
	},
	"mage": {
		"name": "Magier", "info": "Zaubert aus der Ferne und heilt den Partner.",
		"weapon": "staff", "start": "apprentice_staff", "hp": -10, "mana": 50,
		"skills": [
			{"id": "fireball", "name": "Feuerball", "level": 1, "mana": 20, "cooldown": 0.6, "text": "Feuerkugel in Blickrichtung."},
			{"id": "frost", "name": "Frostnova", "level": 2, "mana": 30, "cooldown": 8.0, "text": "Verletzt und verlangsamt alles um dich herum."},
			{"id": "heal", "name": "Heilendes Licht", "level": 4, "mana": 40, "cooldown": 10.0, "text": "Heilt dich und nahe Gefährten."},
			{"id": "meteor", "name": "Meteor", "level": 6, "mana": 60, "cooldown": 14.0, "text": "Schlägt kurz verzögert am Zielpunkt ein."},
		],
		"talents": [
			{"name": "Arkane Macht", "text": "+10% Fähigkeitsschaden", "power": 10},
			{"name": "Manaquelle", "text": "+20 Mana, mehr Regeneration", "mana": 20, "regen": 1.5},
			{"name": "Weisheit", "text": "+15% Heilung", "healing": 15},
			{"name": "Zähigkeit", "text": "+15 Leben", "hp": 15},
		],
	},
	"ranger": {
		"name": "Waldläufer", "info": "Schnell, schießt aus der Ferne.",
		"weapon": "bow", "start": "short_bow", "speed": 0.5,
		"skills": [
			{"id": "triple", "name": "Dreifachschuss", "level": 1, "mana": 20, "cooldown": 2.0, "text": "Drei Pfeile im Fächer."},
			{"id": "pierce", "name": "Durchschuss", "level": 2, "mana": 25, "cooldown": 5.0, "text": "Starker Pfeil, der durch Gegner hindurchgeht."},
			{"id": "herbs", "name": "Kräuterwickel", "level": 4, "mana": 35, "cooldown": 15.0, "text": "Kleine Heilung für dich und nahe Gefährten."},
			{"id": "rain", "name": "Pfeilregen", "level": 6, "mana": 50, "cooldown": 12.0, "text": "Mehrere Salven auf den Zielpunkt."},
		],
		"talents": [
			{"name": "Scharfschütze", "text": "+3 Schaden", "damage": 3},
			{"name": "Flinkheit", "text": "schneller laufen", "speed": 0.25},
			{"name": "Schnellfeuer", "text": "6% schnellere Angriffe", "haste": 6},
			{"name": "Zähigkeit", "text": "+18 Leben", "hp": 18},
		],
	},
}


static func exists(id: String) -> bool:
	return CLASSES.has(id)
