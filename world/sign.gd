extends RefCounted
# Shop and public signs: a coloured board with blocky ivory letters, three by five.
# Faces are part of the damage mesh of whatever building carries them.
const IVORY=Color("e7dfcd")
const SIGNS={"FIRIN":"9b5526","KAFE":"385747","ECZANE":"ae3030","MARKET":"2f6077","OTO":"ae3d2c","LASTIK":"35557a","SERVIS":"41484d",
	"OKUL":"8a3a2c","SAGLIK":"2e6e9e","POLIS":"2d3f5c","BELEDIYE":"5a4632","ITFAIYE":"a8291f","AKARYAKIT":"2f6b3a",
	"BAKKAL":"3d6b45","BERBER":"7a3550","BANKA":"1f3f6b","SANAYI":"3a4a5a"}
# Five rows of three bits per letter. Faces are part of the damage mesh.
const FONT={"A":[2,5,7,5,5],"C":[7,4,4,4,7],"E":[7,4,6,4,7],"F":[7,4,6,4,4],
	"I":[7,2,2,2,7],"K":[5,5,6,5,5],"L":[4,4,4,4,7],"M":[5,7,7,5,5],
	"N":[5,7,7,7,5],"O":[7,5,5,5,7],"R":[6,5,6,5,5],"S":[7,4,7,1,7],
	"T":[7,2,2,2,2],"V":[5,5,5,5,2],"Z":[7,1,2,4,7],"U":[5,5,5,5,7],"P":[6,5,6,4,4],
	"B":[6,5,6,5,6],"D":[6,5,5,5,6],"Y":[5,5,2,2,2],"G":[7,4,5,5,7],"H":[5,5,7,5,5]}

static func panel(b,x,y,z,w,h,col):
	var a=Vector3(x-w*.5,y-h*.5,z)
	b.quad(a,a+Vector3.RIGHT*w,a+Vector3.RIGHT*w+Vector3.UP*h,a+Vector3.UP*h,col)

static func board(b,x,y,z,label,size:=1.):
	var scale=.092*size
	panel(b,x,y,z,3.82*size,.81*size,Color(SIGNS[label]))
	for k in label.length():
		var glyph=FONT[label[k]]
		for j in 5:
			var run=-1
			for i in 4:
				var lit=i<3 and (glyph[j]&(4>>i))!=0
				if lit and run<0:run=i
				if not lit and run>=0:
					var sx=(k*4+(i+run)*.5-(label.length()*4-1)*.5)*scale
					panel(b,x+sx,y+(2-j)*scale,z+.025,(i-run)*scale,scale*1.01,IVORY)
					run=-1
