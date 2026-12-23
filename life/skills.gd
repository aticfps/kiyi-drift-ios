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
	"care":["İlk yardım","Yara temiz sarılır, çabuk kapanır"],
	"sneak":["Gizlilik","Zombi ve hayvan seni geç fark eder"],
	"electro":["Elektronik","Cihaz çabuk biter, parça az yanar"]}
# Hours of practice behind each step.
const STEPS:=[2.,5.,9.,15.,23.,33.,46.,62.,80.,100.]
# Which work teaches what.
const JOB:={"gut":"electro","fell":"wood","limb":"wood","strip":"wood","grub":"wood","craft":"craft","drill":"craft","camp":"build","roof":"build","build":"build","mend":"build","daub":"build","quarry":"build","dig":"build",
	"mechanic":"motor","skin":"hunt","rack":"cook","till":"farm","sow":"farm","weed":"farm","water":"farm","reap":"farm","manure":"farm","grind":"cook","trough":"build","shear":"farm","milk":"farm","mow":"farm","service":"motor","relay":"motor","sew":"craft","hone":"craft","unmake":"craft","fixup":"craft","wreck":"craft"}
# Quick things, in hours of practice.
const DEED:={"roast":["cook",.3],"broth":["cook",.4],"tea":["cook",.1],"boil":["cook",.05],"salt":["cook",.3],"stew":["cook",.6],"bake":["cook",.6],
	"trap":["hunt",.3],"empty":["hunt",.3],"wash":["care",.4],"clean":["care",.5],"wrap":["care",.7],"dressing":["care",.2],"dose":["care",.2],"poultice":["care",.4],"oil":["care",.3],"splint":["care",.6],"fix":["build",.3],"nailup":["build",.15],"charge":["craft",.3]}
# A book takes this long, and gives as much as this many hours would.
const PAGES:=4.
const LESSON:=6.
# Once read, practice counts for more.
const TAUGHT:=1.4
# The first of a kind teaches this many hours more; the tenth of the same hardly anything.
const FIRST:=.3
# How each is learned, for whoever meets a lock.
const HOW:={"craft":"Farklı şeyler yap, kitap oku","build":"Barınak, masa, ocak, çit kur","cook":"Yemek pişir, kitap oku","care":"Yara sar, ilaç hazırla","motor":"Arabalardan parça sök","electro":"Kitabını oku, bozuk cihaz sök ve onar"}
const Recipes=preload("res://life/recipes.gd")
const Gadgets=preload("res://life/gadgets.gd")

var life
# How quickly this one learns; life/person.gd.
var eager:=1.
# id -> hours
var hours={}
# Books that were read to the end, and how far the others are.
var read={}
# Recipe -> how often it was made.
var made={}

func setup(to):life=to

func clear():
	hours={}
	read={}
	made={}

func pack()->Dictionary:
	for k in hours:hours[k]=snappedf(hours[k],.0001)
	return {"hours":hours,"read":read,"made":made}

func unpack(from:Dictionary):
	hours=from.get("hours",{})
	read=from.get("read",{})
	made=from.get("made",{})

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

# How far from nothing to step n, 0..1.
func towards(id:String,n:int)->float:
	return clampf(hours.get(id,0.)/STEPS[n-1],0.,1.)

# At least as good as this; for a life that was saved before there were locks.
func at_least(id:String,n:int):
	if id=="electro" and n>0:
		for k in range(1,Gadgets.volume_for(n)+1):read["electro%d"%k]=PAGES
		if n>=STEPS.size():for k in Gadgets.ISSUES.size():read["mag%d"%k]=1.
	if n>0:hours[id]=maxf(hours.get(id,0.),STEPS[n-1])

# 0 for a beginner, 1 for a master.
func share(id:String)->float:
	return level(id)/float(STEPS.size())

# Work takes this much of its time: half in the end.
func ease(id:String)->float:
	return 1./(1.+share(id))

func practise(id:String,h:float):
	if h<=0.:return
	var before=level(id)
	var sum=hours.get(id,0.)+h*(TAUGHT if read.get(id,0.)>=PAGES else 1.)*eager
	# Nobody finds out by himself how a circuit works.
	if id=="electro":
		var top=Gadgets.cap(self)
		if top<STEPS.size():sum=maxf(hours.get(id,0.),minf(sum,STEPS[top]-.01))
	hours[id]=sum
	if level(id)>before:life.learned(id,level(id))

func worth(recipe:String)->float:
	var n=made.get(recipe,0)
	return 1. if n<5 else (.5 if n<15 else .25)

func made_one(recipe:String):
	made[recipe]=made.get(recipe,0)+1
	if made[recipe]==1:practise(Recipes.skill(recipe),FIRST)

# The skill a job asks for and teaches, "" for none.
static func skill_of(what:String,arg=null)->String:
	return Recipes.skill(arg) if what=="craft" and arg!=null else JOB.get(what,"")

# An hour of a long job, as it goes.
func job(what:String,h:float,arg=null):
	if what=="craft" and arg!=null:practise(Recipes.skill(arg),h*worth(arg))
	elif JOB.has(what):practise(JOB[what],h)

func deed(what:String):
	if DEED.has(what):practise(DEED[what][0],DEED[what][1])

# --- Books ------------------------------------------------------------------------------

static func title(id:String)->String:
	if Gadgets.volume(id)>0:return Gadgets.book(Gadgets.volume(id)).name
	return "%s kitabı"%WHAT[id][0]

static func book(r:RandomNumberGenerator)->Dictionary:
	var all=WHAT.keys()
	all.erase("electro")
	var k=r.randi_range(0,all.size()+3)
	if k>=all.size():return Gadgets.book([1,1,2,3][k-all.size()])
	var id=all[k]
	return {"id":"book","n":1,"about":id,"name":title(id)}

func finished(id:String)->bool:
	return read.get(id,0.)>=pages_of(id)

static func pages_of(id:String)->float:
	return 1. if Gadgets.issue(id)>=0 else PAGES

# Reading for a while. True when it is through.
func leaf(id:String,h:float)->bool:
	if finished(id):return true
	var part=minf(h,pages_of(id)-read.get(id,0.))
	read[id]=snappedf(read.get(id,0.)+part,.001)
	if Gadgets.volume(id)>0 or Gadgets.issue(id)>=0:
		var k=Gadgets.volume(id)
		var top=STEPS[Gadgets.CAP[k]]-.01 if k>0 and Gadgets.CAP[k]<STEPS.size() else 1e4
		var was=level("electro")
		hours["electro"]=maxf(hours.get("electro",0.),minf(top,hours.get("electro",0.)+(Gadgets.TIP if k==0 else Gadgets.WORTH[k-1])*part/pages_of(id)))
		if level("electro")>was:life.learned("electro",level("electro"))
		return finished(id)
	# A book shows a beginner much and a master nothing.
	var gain=LESSON*part/PAGES*(1.-smoothstep(3.,7.,float(level(id))))
	var before=level(id)
	hours[id]=hours.get(id,0.)+gain
	if level(id)>before:life.learned(id,level(id))
	return finished(id)
