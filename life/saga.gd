extends RefCounted
# How far the great story has come for this person: what he has heard, and kept. A life from
# before there was a story has heard nothing. Nothing here gives him a task or a mark on
# the map. The words are in life/tale_tr.gd under "cast.<id>".
const Tale=preload("res://life/tale.gd")
# Each broadcast: MHz it comes on.
const CASTS:={"first":4.625,"second":4.625}

var life
# Kept broadcasts in the order heard: {"id","time"}. fresh: how many of them are unread.
var kept:=[]
var fresh:=0

func setup(to):life=to

func clear():
	kept=[]
	fresh=0

func pack()->Dictionary:
	return {"kept":kept,"fresh":fresh}

func unpack(from:Dictionary):
	clear()
	kept=from.get("kept",[]).filter(func(k):return CASTS.has(k.get("id","")))
	fresh=clampi(from.get("fresh",0),0,kept.size())

func heard(id:String)->bool:
	return kept.any(func(k):return k.id==id)

func keep(id:String):
	if heard(id):return
	kept.append({"id":id,"time":snappedf(life.time,.001)})
	fresh+=1

# [heading, line, line, ...]
static func words(id:String)->Array:
	return Tale.get_("cast."+id)

# "Yaz 3. gün, 22:41"
func when(t:float)->String:
	var c=life.game.climate
	var m=roundi(fposmod(t,1.)*1440.)%1440
	return "%s %d. gün, %02d:%02d"%[c.SEASONS[c.season_of(t)],int(fmod(fposmod(t,32.),8.))+1,m/60,m%60]

# --- To be read again ---------------------------------------------------------------------

# [{"head","sub","text"}], oldest first.
func entries()->Array:
	var out=[]
	for k in kept:
		var w=words(k.id)
		out.append({"head":w[0],"sub":"%s  ·  %s MHz"%[when(k.time),("%.3f"%CASTS[k.id]).replace(".",",")],"text":w.slice(1)})
	return out
