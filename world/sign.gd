extends RefCounted
# Shop and public signs: a coloured board with blocky ivory letters, three by five.
# Faces are part of the damage mesh of whatever building carries them.
const IVORY=Color("e7dfcd")
const SIGNS={"FIRIN":"9b5526","KAFE":"385747","ECZANE":"ae3030","MARKET":"2f6077","OTO":"ae3d2c","LASTIK":"35557a","SERVIS":"41484d",
	"OKUL":"8a3a2c","SAGLIK":"2e6e9e","POLIS":"2d3f5c","BELEDIYE":"5a4632","ITFAIYE":"a8291f","KÜTÜPHANE":"6b3a2e","AKARYAKIT":"2f6b3a",
	"BAKKAL":"3d6b45","BERBER":"7a3550","BANKA":"1f3f6b","SANAYI":"3a4a5a","GIYIM":"6a3f63","TEKNIK":"2b5f73","HIRDAVAT":"6b5a2c","DURAK":"1f4f8f","GAR":"7a3a2c","OTEL":"8c3b3b","OTOGAR":"2f4a6b","HAVALİMANI":"2f5f86","KOĞUŞ":"4b5138","KARARGAH":"4b5138","GÜMRÜK":"2f4a6b",
	"İŞ MERKEZİ":"2b3b48","PLAZA":"2b3b48","SİGORTA":"35557a","HOLDİNG":"4a3f36","KULE":"2b3b48","AVM":"8c3b3b","OTOPARK":"1f4f8f","ADLİYE":"5a4632","TİYATRO":"6a2f35","SİNEMA":"6a3f63","HASTANE":"2e6e9e","ÜNİVERSİTE":"6b3a2e","POSTANE":"2f4a6b","MÜZE":"6b3a2e","SPOR SALONU":"2f6077","DEPO":"6b5a2c","REVİR":"2e6e9e","OYUN SALONU":"5a3f7a","KORKU TÜNELİ":"7a2430","SÜRÜNGENLER":"4f5a3a","VETERİNER":"2e6e9e","LOKANTA":"8c3b3b","KULÜP":"2f6077","BÜFE":"3a5f46","ERZAK":"3d6b45"}
# Five rows of three bits per letter. Faces are part of the damage mesh.
const FONT={"A":[2,5,7,5,5],"C":[7,4,4,4,7],"E":[7,4,6,4,7],"F":[7,4,6,4,4],
	"I":[7,2,2,2,7],"K":[5,5,6,5,5],"L":[4,4,4,4,7],"M":[5,7,7,5,5],
	"N":[5,7,7,7,5],"O":[7,5,5,5,7],"R":[6,5,6,5,5],"S":[7,4,7,1,7],
	"T":[7,2,2,2,2],"V":[5,5,5,5,2],"Z":[7,1,2,4,7],"U":[5,5,5,5,7],"P":[6,5,6,4,4],
	"B":[6,5,6,5,6],"D":[6,5,5,5,6],"Y":[5,5,2,2,2],"G":[7,4,5,5,7],"H":[5,5,7,5,5],
	"J":[1,1,1,5,7],"W":[5,5,7,7,5],"X":[5,5,2,5,5]," ":[0,0,0,0,0],"-":[0,0,7,0,0],".":[0,0,0,0,2],",":[0,0,0,2,4],
	"0":[7,5,5,5,7],"1":[2,6,2,2,7],"2":[7,1,7,4,7],"3":[7,1,3,1,7],"4":[5,5,7,1,1],
	"5":[7,4,7,1,7],"6":[7,4,7,5,7],"7":[7,1,1,2,2],"8":[7,5,7,5,7],"9":[7,5,7,1,7],"<":[1,2,4,2,1],">":[4,2,1,2,4]}
# Turkish letters: the base glyph and a mark above or below it.
const MARKS={"Ç":["C","under"],"Ş":["S","under"],"Ö":["O","dots"],"Ü":["U","dots"],"Ğ":["G","bar"],"İ":["I","dot"]}

static func panel(b,x,y,z,w,h,col):
	var a=Vector3(x-w*.5,y-h*.5,z)
	b.quad(a,a+Vector3.RIGHT*w,a+Vector3.RIGHT*w+Vector3.UP*h,a+Vector3.UP*h,col)

static func board(b,x,y,z,label,size:=1.,col:=Color(0,0,0,0)):
	var scale=.092*size
	if col.a==0.:col=Color(SIGNS[label])
	panel(b,x,y,z,maxf(3.82*size,(label.length()*4+3)*scale),.81*size,col)
	text(b,x,y,z+.025,label,scale,IVORY)

# Blocky text centred on (x, y), facing +Z.
static func text(b,x,y,z,label:String,scale:float,col:Color):
	for k in label.length():
		var ch=label[k]
		var mark=""
		if MARKS.has(ch):
			mark=MARKS[ch][1]
			ch=MARKS[ch][0]
		var glyph=FONT.get(ch,FONT[" "])
		var left=(k*4-(label.length()*4-1)*.5)*scale
		for j in 5:
			var run=-1
			for i in 4:
				var lit=i<3 and (glyph[j]&(4>>i))!=0
				if lit and run<0:run=i
				if not lit and run>=0:
					var sx=left+(i+run)*.5*scale
					panel(b,x+sx,y+(2-j)*scale,z,(i-run)*scale,scale*1.01,col)
					run=-1
		match mark:
			"under":panel(b,x+left+1.5*scale,y-3.1*scale,z,scale*.7,scale*.7,col)
			"dots":
				panel(b,x+left+.5*scale,y+3.1*scale,z,scale*.7,scale*.7,col)
				panel(b,x+left+2.5*scale,y+3.1*scale,z,scale*.7,scale*.7,col)
			"bar":panel(b,x+left+1.5*scale,y+3.1*scale,z,scale*2.4,scale*.5,col)
			"dot":panel(b,x+left+1.5*scale,y+3.1*scale,z,scale*.7,scale*.7,col)
