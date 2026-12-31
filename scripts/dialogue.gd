class_name Dialogue
extends YarnDialoguePresenter

## What people say, read out of Yarn Spinner scripts (`data/dialogos/`).
##
## Words are the one kind of content that is better written as a script than
## as a column: a line wants to be read beside the line before it, by somebody
## who is not reading GDScript. So a villager's moments - meeting you, telling
## you about their trade, thanking you, showing you their bench and their heap -
## are Yarn nodes, `<Name>_<Moment>`, and this node is the presenter that hears
## them. It shows nothing itself: it gathers every line of a node into the
## pages `Speech` already knows how to show (`lines`), so the balloon, the font
## and the pictograms are the game's, and Yarn only decides the words.
##
## A line's pictograms are its `#signos:` tag, `Bubble.GLYPHS` names with
## commas; a key is `{tecla("gather")}`, Yarn's own interpolation calling
## `KeyPad.keyed`, because `{gather}` on its own would be read as a variable.
## Everybody's words are here; `has` is for a moment not everybody has, like
## a heap to show in a room that keeps nothing.
##
## Some nodes are a **pool** (`POOLS`): one of their lines is said, picked at
## random - a hello in passing, a word about the rain. Those, the pairs' chats
## (`Corrillo_<A>_<B>_<n>`, the two names in alphabetical order, or
## `Corrillo_<n>` for anybody, spoken by `A` and `B`) and the tales round the
## fire (`Fuego_<n>`) are read once when the game starts (`kept`), because they
## are said by people going about their day, who cannot wait for a reading. A
## line spoken by `Yo` is his own, said over his head (`turns`).

## The Yarn project: every `.yarn` beside it.
const PROJECT := "res://data/dialogos/aldea.yarnproject"

## A `Folk.KINDS` column, as the moment a node is named after.
const MOMENTS := {&"meets": "Conoce", &"tells": "Cuenta", &"thanks": "Gracias",
	&"bench": "Banco", &"heap": "Monton", &"hails": "Saludo", &"chats": "Charla",
	&"rain": "Lluvia", &"fireside": "Fuego", &"hungry": "Hambre"}
## The moments that are a pool of lines, one said at a time.
const POOLS := [&"hails", &"chats", &"rain", &"fireside", &"hungry"]
## Who says the lines that are his own, in a node with more than one speaker.
const ME := "Yo"
## The two speakers of a chat written for any pair: whoever starts it, and the
## other one.
const FIRST := "A"
const SECOND := "B"

## The tag a line's pictograms are written in.
const SIGNS := "signos:"

var _runner := YarnDialogueRunner.new()
## The lines of the node being read: `[speaker, page]`.
var _pages: Array = []
## Node -> its lines, for the nodes said by people going about their day.
var _kept := {}


func _ready() -> void:
	_runner.yarn_project = load(PROJECT)
	_runner.presenters = [self]
	add_child(_runner)
	_runner.add_function("tecla", _key)
	_keep_all.call_deferred()


## The node for what `who` says at `moment`.
static func node_of(who: int, moment: StringName) -> String:
	return "%s_%s" % [Folk.KINDS[who]["name"], MOMENTS[moment]]


## The `n`th chapter of somebody's story (`Recuerdo1`, from one), told you a
## day at a time.
static func chapter(who: int, n: int) -> String:
	return "%s_Recuerdo%d" % [Folk.KINDS[who]["name"], n]


## The `n`th chat written for these two.
static func pair_chat(a: int, b: int, n: int) -> String:
	var names := [Folk.KINDS[a]["name"], Folk.KINDS[b]["name"]]
	names.sort()
	return "Corrillo_%s_%s_%d" % [names[0], names[1], n]


## The `n`th chat written for any two.
static func any_chat(n: int) -> String:
	return "Corrillo_%d" % n


## The `n`th tale told round the fire at dusk.
static func tale(n: int) -> String:
	return "Fuego_%d" % n


## Every node of a numbered series that is written, from one until the first
## that is not: `series(tale)`.
func series(name: Callable) -> Array[String]:
	var found: Array[String] = []
	var n := 1
	while has(name.call(n)):
		found.append(name.call(n))
		n += 1
	return found


## Whether a node is written.
func has(node: String) -> bool:
	return _runner.has_yarn_node(node)


## Every line of a node, a page each: its words first, then its pictograms.
## One reading at a time: a second waits for the first to finish.
func lines(node: String) -> Array:
	return (await turns(node)).map(func(turn: Array) -> Array: return turn[1])


## Every line of a node with who says it, `[speaker, page]`.
func turns(node: String) -> Array:
	while _runner.is_running():
		await get_tree().process_frame
	_pages = []
	await _runner.run_dialogue(node)
	return _pages


## A node read when the game started, `[speaker, page]` a line; empty if it is
## not written, or not read yet.
func kept(node: String) -> Array:
	return _kept.get(node, [])


## One line of a pool, picked at random; empty if there is none.
func pick(node: String) -> Array:
	var pool := kept(node)
	return [] if pool.is_empty() else pool.pick_random()[1]


## The lines of a node grouped by turns, `[speaker, pages]`: what one says
## before the other answers.
static func by_turns(lines: Array) -> Array:
	var turns := []
	for line: Array in lines:
		if turns.is_empty() or turns[-1][0] != line[0]:
			turns.append([line[0], []])
		turns[-1][1].append(line[1])
	return turns


## Reads every pool, chat and tale once, so people can say them without
## waiting.
func _keep_all() -> void:
	var nodes: Array[String] = []
	for who: int in Folk.KINDS:
		for moment: StringName in POOLS:
			if has(node_of(who, moment)):
				nodes.append(node_of(who, moment))
		for other: int in Folk.KINDS:
			if other > who:
				nodes += series(func(n: int) -> String: return pair_chat(who, other, n))
	nodes += series(any_chat)
	nodes += series(tale)
	for node in nodes:
		_kept[node] = await turns(node)


func run_line(line: YarnLine, _token: YarnCancellationToken = null) -> void:
	var page: Array = [line.text_without_character_name]
	for tag in line.metadata:
		if tag.begins_with(SIGNS):
			page += Array(tag.trim_prefix(SIGNS).split(",")).map(
				func(sign: String) -> StringName: return StringName(sign))
	_pages.append([line.character_name, page])


## `{tecla("gather")}`: the key the action is on, as `KeyPad` writes it.
static func _key(action: String) -> String:
	return KeyPad.keyed("{%s}" % action)
