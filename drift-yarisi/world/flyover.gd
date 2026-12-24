extends RefCounted
# Oyundaki üst geçitlerin yerini tutar: pistte yerden yüksekte yol yoktur.
const L=preload("res://world/land.gd")
const STEP_UP:=.75
static func y(p:Vector2,_from:=0.)->float:return L.y(p)
static func xyz(p:Vector2,lift:=0.)->Vector3:return L.xyz(p,lift)
