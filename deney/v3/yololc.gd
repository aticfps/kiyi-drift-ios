extends SceneTree
# Kilometres of road between places, by what they are made of, in several worlds.
const L=preload("res://world/land.gd")
const G=preload("res://world/genesis.gd")
func _init():
	var code=int(OS.get_environment("TOHUM"))
	if code!=0:G.use(code)
	var km={};var n=0;var lone=0;var towns=0;var cityless=0;var cities=0
	var ways={}
	for i in range(-7,7):
		for j in range(-7,7):
			var a=L.node(i,j)
			if not a.is_empty() and a.size>0:
				towns+=1
				var c=L.trunks_of(i,j).size()+L.incoming(i,j).size()
				if c==0:lone+=1
			for e in L.trunks_of(i,j):
				var s=0.
				for k in e.pts.size()-1:s+=e.pts[k].distance_to(e.pts[k+1])
				km[e.kind]=km.get(e.kind,0.)+s/1000.;n+=1
	var fast=0.
	for w in L.ways().near(Rect2(-7700,-7700,15400,15400)):
		if typeof(w)==TYPE_DICTIONARY and w.has("length"):fast+=w.length/1000.
	print("OUT tohum ",code," yol ",n," km ",km," (GRAVEL=",L.GRAVEL," DIRT=",L.DIRT," PAVING=",L.PAVING,") otoyol km ",snappedf(fast,.1)," yerlesim ",towns," baglantisiz ",lone)
	quit()
