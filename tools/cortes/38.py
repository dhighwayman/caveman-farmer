# 38 - Diálogos en Yarn: las palabras de Urko salen de su script de Yarn
# Spinner (`data/dialogos/urko.yarn`) en vez de de su fila de `Folk.KINDS`.

CUTS = {
    "scripts/dialogue.gd": [gone()],
    "data/dialogos/aldea.yarnproject": [gone()],
    "data/dialogos/urko.yarn": [gone()],
    "scenes/main.tscn": [node("Dialogue"), ext("17_dialogue")],
    "scripts/folk.gd": [
        cut('''		"focus": &"herramientas", "roam": 3,
''', '''		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y esa pila es para tu madera. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
'''),
        cut('''## themselves the first time, over the tool they have come to teach. Somebody
## whose words are written in Yarn (`Dialogue`, `data/dialogos/`) has none of
## these columns: Urko, so far.
''', '''## themselves the first time, over the tool they have come to teach.
'''),
        drop("func column"),
        cut('''## What a teacher says when you first talk to them: who they are (`meets`, its
## pages) over the tool, and then what it is made of making it. The bill is the
## tool's own row, so the words, the pictures and the price cannot disagree.
static func asking(who: int, meets: Array) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	var pages := meets.duplicate()
	pages[-1] = pages[-1] + [tool]
	return pages + [[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)]
		+ Speech.signs(costs) + [&"arrow", tool]]
''', '''## What a teacher says when you first talk to them: who they are over the tool,
## and then what it is made of making it. The bill is the tool's own row, so
## the words, the pictures and the price cannot disagree.
static func asking(who: int) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	return [[KINDS[who]["meets"], tool],
		[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)] + Speech.signs(costs) + [&"arrow", tool]]


## What they are about, in words and pictures.
static func telling(who: int) -> Array:
	return [KeyPad.keyed(KINDS[who]["tells"])] + KINDS[who]["says"]
'''),
    ],
    "scripts/main.gd": [
        cut('''## What people say, out of their Yarn scripts.
@onready var _dialogue: Dialogue = $Dialogue
'''),
        drop("func _words", "func _speak"),
        cut('''	if not row.has("teaches") or state >= Folk.TAUGHT:
		_speak(person, &"tells")''', '''	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([Folk.telling(who)])'''),
        cut('''		var meets := await _words(who, &"meets")
		if is_instance_valid(person):
			person.say(Folk.asking(who, meets))''', '''		person.say(Folk.asking(who))'''),
        cut('''	await _speak(person, &"meets", [&"house", &"arrow", &"plot"])
	if not is_instance_valid(person):
		return
	await person.finished_speaking''', '''	person.say([[Folk.KINDS[who]["meets"], &"house", &"arrow", &"plot"]])
	await person.finished_speaking'''),
        cut('''	if cell == Errand.NOWHERE:
		_speak(person, &"tells")''', '''	if cell == Errand.NOWHERE:
		person.say([Folk.telling(who)])'''),
        cut('''	await _speak(person, &"thanks")
	if not is_instance_valid(person):
		return
	await person.finished_speaking''', '''	person.say([[Folk.KINDS[who]["thanks"]] + Folk.KINDS[who]["says"]])
	await person.finished_speaking'''),
        cut('''	await _speak(host, &"bench", [makes])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
''', '''	host.say([[KeyPad.keyed(row["bench"]), makes]])
'''),
        cut('''	if not row.has("heap") and not _dialogue.has(Dialogue.node_of(who, &"heap")):''',
            '''	if not row.has("heap"):'''),
        cut('''	await _speak(host, &"heap", signs + [&"arrow", &"store"])
	if not _indoors or _inside_of != building or not is_instance_valid(host):
		return
''', '''	host.say([[KeyPad.keyed(row["heap"])] + signs + [&"arrow", &"store"]])
'''),
    ],
}
