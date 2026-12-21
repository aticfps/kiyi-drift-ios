extends RefCounted
# Real frame times while driving or walking, shown on the pause screen. The first full
# minute is kept beside the latest one: on a phone the difference is the heat.
const BIN:=.25
const BINS:=480
var first={}
var last={}
var bins=PackedInt32Array()
var count:=0
var total:=0.
var longest:=0.
var minutes:=0
var stamp:=-1

func _init():
	bins.resize(BINS)

# Time spent in menus is not a frame.
func pause():
	stamp=-1

func frame(now:=Time.get_ticks_usec()):
	if stamp>=0:add((now-stamp)/1000.)
	stamp=now

func add(ms:float):
	bins[clampi(int(ms/BIN),0,BINS-1)]+=1
	count+=1
	total+=ms
	longest=maxf(longest,ms)
	if total<60000.:return
	last=summary()
	if first.is_empty():first=last
	minutes+=1
	bins.fill(0)
	count=0
	total=0.
	longest=0.

# Upper edge of the bin that holds the given share of frames.
func share(q:float)->float:
	var left=ceili(count*q)
	for i in BINS:
		left-=bins[i]
		if left<=0:return minf((i+1)*BIN,longest)
	return longest

func summary()->Dictionary:
	if count==0:return {}
	return {"fps":count*1000./total,"median":share(.5),"p95":share(.95),"p99":share(.99),"max":longest}

func text(s:Dictionary)->String:
	return ("%.0f FPS   p95 %.1f   p99 %.1f   en uzun %.0f ms" % [s.fps,s.p95,s.p99,s.max]).replace(".",",")

func lines()->Array:
	if last.is_empty():
		var s=summary()
		return ["Ölçüm için bir dakika sür"] if s.is_empty() else ["Şu ana dek   "+text(s)]
	return ["İlk dakika   "+text(first),"%d. dakika   " % minutes+text(last)]
