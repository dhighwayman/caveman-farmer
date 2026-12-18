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

## The Yarn project: every `.yarn` beside it.
const PROJECT := "res://data/dialogos/aldea.yarnproject"

## A `Folk.KINDS` column, as the moment a node is named after.
const MOMENTS := {&"meets": "Conoce", &"tells": "Cuenta", &"thanks": "Gracias",
	&"bench": "Banco", &"heap": "Monton"}

## The tag a line's pictograms are written in.
const SIGNS := "signos:"

var _runner := YarnDialogueRunner.new()
## The pages of the node being read.
var _pages: Array = []


func _ready() -> void:
	_runner.yarn_project = load(PROJECT)
	_runner.presenters = [self]
	add_child(_runner)
	_runner.add_function("tecla", _key)


## The node for what `who` says at `moment`.
static func node_of(who: int, moment: StringName) -> String:
	return "%s_%s" % [Folk.KINDS[who]["name"], MOMENTS[moment]]


## Whether a node is written.
func has(node: String) -> bool:
	return _runner.has_yarn_node(node)


## Every line of a node, a page each: its words first, then its pictograms.
## One reading at a time: a second waits for the first to finish.
func lines(node: String) -> Array:
	while _runner.is_running():
		await get_tree().process_frame
	_pages = []
	await _runner.run_dialogue(node)
	return _pages


func run_line(line: YarnLine, _token: YarnCancellationToken = null) -> void:
	var page: Array = [line.text_without_character_name]
	for tag in line.metadata:
		if tag.begins_with(SIGNS):
			page += Array(tag.trim_prefix(SIGNS).split(",")).map(
				func(sign: String) -> StringName: return StringName(sign))
	_pages.append(page)


## `{tecla("gather")}`: the key the action is on, as `KeyPad` writes it.
static func _key(action: String) -> String:
	return KeyPad.keyed("{%s}" % action)
