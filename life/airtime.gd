extends RefCounted
# When every line of a broadcast begins, and when it is over, in seconds. Written by the tool
# that speaks them, together with art/cast_*.ogg.
const LINES:={
	"official":[0.5, 6.52, 10.76, 15.91, 17.51, 19.31],
	"gates":[0.5, 4.23, 8.33, 12.46, 15.81, 20.24],
	"routes":[0.5, 4.52, 8.15, 12.47, 16.69],
	"plant":[0.5, 4.94, 8.54, 13.15, 17.92, 21.61],
	"last":[0.5, 4.68, 10.25, 15.06, 19.97, 21.94],
	"tower":[0.5, 3.42, 6.61, 9.93, 13.16, 15.18],
	"rail":[0.5, 4.92, 9.02, 13.14, 17.55],
	"ship":[0.5, 4.79, 9.37, 12.79, 15.52, 19.53],
	"post":[0.5, 4.1, 6.89, 10.38, 11.68],
	"list":[0.5, 5.5, 10.91, 16.28, 20.26],
	"cellar":[0.5, 5.18, 10.2, 15.25, 21.77, 24.29],
	"school":[0.5, 6.31, 9.56, 14.53, 18.36],
	"walt":[0.5, 3.94, 10.82, 14.85, 18.05],
	"june":[0.5, 4.63, 10.39, 14.42, 17.62],
	"arthur":[0.5, 5.68, 11.52, 15.45, 20.38],
	"iris":[0.5, 6.97, 11.15, 14.29],
	"mara":[0.5, 4.42, 8.57, 14.07, 18.12, 22.06],
	"voss":[0.5, 4.63, 9.84, 16.57, 20.75, 27.39],
	"numbers":[0.5, 2.81, 4.56, 6.6, 8.51, 10.72],
	"weather":[0.5, 3.07, 5.06, 6.92, 9.32],
	"reed":[0.5, 4.5, 7.08, 10.94, 14.17],
	"mara2":[0.5, 5.47, 11.18, 16.15, 20.4],
	"voss2":[0.5, 7.28, 12.62, 19.33, 26.53],
	"open":[0.5, 7.18, 12.28, 17.22, 21.63],
	"short":[0.5, 5.21, 11.03, 16.7, 20.39],
	"net":[0.5, 4.9, 8.9, 13.59, 18.43],
	"files":[0.5, 6.3, 12.33, 18.29, 23.53],
	"answer":[0.5, 5.41, 10.65, 16.64],
	"farewell":[0.5, 5.49, 9.95, 15.05, 18.37],
}
const EARLY:=["first","second"]

static func has(id:String)->bool:return LINES.has(id) or id in EARLY
# Read when it is spoken, and let go when nobody listens any more.
static func tape(id:String)->AudioStream:return load("res://art/cast_%s.ogg"%id)
