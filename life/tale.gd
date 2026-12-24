extends RefCounted
# Every word of the story, by a key: life/tale_tr.gd holds the Turkish ones. Another
# language is one more file with the same keys and a line in TONGUES; no code changes.
# STORY_BIBLE.md is what all of it is written after.
const TONGUES:={"tr":preload("res://life/tale_tr.gd")}
const FIRST:="tr"
static var tongue:=FIRST

# What stands under a key: a line, or a list. A tongue that lacks one falls back on the first.
static func get_(key:String)->Variant:
	var own=TONGUES[tongue].WORDS
	return own[key] if own.has(key) else TONGUES[FIRST].WORDS[key]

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

# What an item with a page on it is called and says; the ones below zero belong to the story.
static func leaf(k:int)->Array:
	return get_("reed.note") if k==-1 else (get_("reed.diary") if k==-2 else get_("letters")[posmod(k,letters())])
