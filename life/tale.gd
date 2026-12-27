extends RefCounted
# Every word of the story, by a key: life/tale_tr.gd and life/papers_tr.gd hold the Turkish
# ones. Another language is files with the same keys and a line in TONGUES; no code changes.
# STORY_BIBLE.md is what all of it is written after.
const TONGUES:={"tr":[preload("res://life/tale_tr.gd"),preload("res://life/papers_tr.gd"),preload("res://life/people_tr.gd"),preload("res://life/eden_tr.gd"),preload("res://life/ends_tr.gd"),preload("res://life/once_tr.gd")]}
const FIRST:="tr"
static var tongue:=FIRST

# What stands under a key: a line, or a list. A tongue that lacks one falls back on the first.
static func get_(key:String)->Variant:
	for t in [tongue,FIRST]:
		for part in TONGUES[t]:if part.WORDS.has(key):return part.WORDS[key]
	push_error("No words for "+key)
	return ""

# A line, with what belongs into its gaps.
static func say(key:String,with:Array=[])->String:
	var out:String=get_(key)
	return out if with.is_empty() else out%with

# A page as [title, [paragraphs]].
static func page(key:String,with:Array=[])->Array:
	var out=get_(key)
	return [out[0],out.slice(1).map(func(t):return t%with if with.size()>0 and "%" in t else t)]

# --- Pages of others --------------------------------------------------------------------

static func letters()->int:
	return get_("letters").size()

# What an item with a page on it is called and says; the ones below zero belong to the story,
# the ones with a name to life/papers.gd: "doc.map", "town.spread.1.0", "place.port.2".
static func leaf(k,with:={})->Array:
	if k is String:
		var way=k.split(".")
		var at=get_(way[0]+"."+way[1])
		for i in range(2,way.size()):at=at[int(way[i])%at.size()]
		return [at[0].format(with),at[1].format(with)]
	return get_("reed.note") if k==-1 else (get_("reed.diary") if k==-2 else get_("letters")[posmod(k,letters())])
