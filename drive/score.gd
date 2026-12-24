extends Node
# Music. It is not always there: a piece plays, and then the weather is alone for a while.
const PIECES:={"menu":preload("res://art/music_menu.ogg"),"opening":preload("res://art/music_opening.ogg"),"signal":preload("res://art/music_signal.ogg"),"eden":preload("res://art/music_eden.ogg"),
	"dawn":preload("res://art/music_dawn.ogg"),"truth":preload("res://art/music_truth.ogg"),"road":preload("res://art/music_road.ogg")}
const LOUD:={"menu":.5,"opening":.86,"signal":.62,"eden":.55,"dawn":.8,"truth":.8,"road":.8}
# Silence after a piece that comes back, in seconds.
const REST:={"menu":38.}
var wanted:=true
var piece:=""
var out:AudioStreamPlayer
var level:=0.
var goal:=0.
var pause:=0.
var live:=false

func _ready():
	live=DisplayServer.get_name()!="headless"
	out=AudioStreamPlayer.new()
	add_child(out)
	out.finished.connect(ended)

func ended():
	if REST.has(piece):pause=REST[piece]
	else:piece=""

# "" lets what plays die away.
func play(what:String,at_once:=false):
	if what=="":
		goal=0.
		return
	goal=1.
	if what==piece:return
	piece=what
	level=1. if at_once else 0.
	pause=0.
	out.stop()
	out.stream=PIECES[what]
	out.volume_db=-80.
	if live:out.play()

func tick(dt:float):
	if piece=="":return
	level=move_toward(level,goal if wanted else 0.,dt*(.45 if goal>level else .7))
	if goal<=0. and level<=0.:
		out.stop()
		piece=""
		return
	out.volume_db=linear_to_db(maxf(.0001,level*LOUD[piece]))
	if not out.playing and pause>0.:
		pause-=dt
		if pause<=0. and live:out.play()

# Where in the piece the ear is, for what has to keep step with it.
func where()->float:
	return out.get_playback_position() if out.playing else -1.
