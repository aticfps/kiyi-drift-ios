extends RefCounted
# What the hands have learned. Every piece of work teaches by the hours that go into it,
# books show the beginning, and none of it is lost when he falls.
# id -> [name, what it is good for]
const WHAT:={
	"wood":["Odunculuk","Ağaç çabuk kesilir, balta az yıpranır"],
	"craft":["El işi","Alet çabuk biter ve uzun dayanır"],
	"build":["İnşaat","Yapı çabuk yükselir, fırtınaya dayanır"],
	"farm":["Çiftçilik","Toprak çok verir, işi çabuk biter"],
	"hunt":["Avcılık","Hayvan seni geç duyar, deri çabuk yüzülür"],
	"fish":["Balıkçılık","Balık çabuk vurur, misina zor kopar"],
	"cook":["Aşçılık","Yemek doyurur ve geç bozulur"],
	"motor":["Motorculuk","Parça çabuk sökülür, takılır"],
	"fight":["Dövüş","Vuruş ağırlaşır, nefes yeter"],
	"care":["İlk yardım","Yara temiz sarılır, çabuk kapanır"]}
# Hours of practice behind each step.
const STEPS:=[2.,5.,9.,15.,23.,33.,46.,62.,80.,100.]
# Which work teaches what.
const JOB:={"fell":"wood","limb":"wood","strip":"wood","grub":"wood","craft":"craft","drill":"craft","camp":"build","roof":"build","build":"build","mend":"build","daub":"build","raze":"build","quarry":"build","dig":"build",
	"mechanic":"motor","skin":"hunt","rack":"cook","till":"farm","sow":"farm","weed":"farm","water":"farm","reap":"farm","manure":"farm","grind":"cook","trough":"build","shear":"farm","milk":"farm","mow":"farm","service":"motor","relay":"motor","sew":"craft","hone":"craft","unmake":"craft"}
# Quick things, in hours of practice.
const DEED:={"roast":["cook",.3],"broth":["cook",.4],"tea":["cook",.1],"boil":["cook",.05],"salt":["cook",.3],"stew":["cook",.6],"bake":["cook",.6],
	"trap":["hunt",.3],"empty":["hunt",.3],"wash":["care",.4],"clean":["care",.5],"wrap":["care",.7],"dressing":["care",.2],"dose":["care",.2],"poultice":["care",.4],"oil":["care",.3],"splint":["care",.6],"charge":["craft",.3]}
# A book takes this long, and gives as much as this many hours would.
const PAGES:=4.
const LESSON:=6.
# Once read, practice counts for more.
const TAUGHT:=1.4

var life
# id -> hours
var hours={}
# Books that were read to the end, and how far the others are.
var read={}

func setup(to):life=to

func clear():
	hours={}
	read={}

func pack()->Dictionary:
	for k in hours:hours[k]=snappedf(hours[k],.0001)
	return {"hours":hours,"read":read}

func unpack(from:Dictionary):
	hours=from.get("hours",{})
	read=from.get("read",{})

static func step_of(h:float)->int:
	var n=0
	for s in STEPS:
		if h<s:break
		n+=1
	return n

func level(id:String)->int:
	return step_of(hours.get(id,0.))

# How far to the next one, 0..1.
func along(id:String)->float:
	var n=level(id)
	if n>=STEPS.size():return 1.
	var from=0. if n==0 else STEPS[n-1]
	return (hours.get(id,0.)-from)/(STEPS[n]-from)

# 0 for a beginner, 1 for a master.
func share(id:String)->float:
	return level(id)/float(STEPS.size())

# Work takes this much of its time: half in the end.
func ease(id:String)->float:
	return 1./(1.+share(id))

func practise(id:String,h:float):
	if h<=0.:return
	var before=level(id)
	hours[id]=hours.get(id,0.)+h*(TAUGHT if read.get(id,0.)>=PAGES else 1.)
	if level(id)>before:life.say("%s: %d. seviye"%[WHAT[id][0],level(id)],6.)

# An hour of a long job, as it goes.
func job(what:String,h:float):
	if JOB.has(what):practise(JOB[what],h)

func deed(what:String):
	if DEED.has(what):practise(DEED[what][0],DEED[what][1])

# --- Books ------------------------------------------------------------------------------

static func title(id:String)->String:
	return "%s kitabı"%WHAT[id][0]

static func book(r:RandomNumberGenerator)->Dictionary:
	var all=WHAT.keys()
	var id=all[r.randi_range(0,all.size()-1)]
	return {"id":"book","n":1,"about":id,"name":title(id)}

func finished(id:String)->bool:
	return read.get(id,0.)>=PAGES

# Reading for a while. True when it is through.
func leaf(id:String,h:float)->bool:
	if finished(id):return true
	var part=minf(h,PAGES-read.get(id,0.))
	read[id]=snappedf(read.get(id,0.)+part,.001)
	# A book shows a beginner much and a master nothing.
	var gain=LESSON*part/PAGES*(1.-smoothstep(3.,7.,float(level(id))))
	var before=level(id)
	hours[id]=hours.get(id,0.)+gain
	if level(id)>before:life.say("%s: %d. seviye"%[WHAT[id][0],level(id)],6.)
	return finished(id)
