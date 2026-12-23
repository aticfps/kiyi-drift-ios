extends RefCounted
# One thing at a time worked out beside the game: far places need roads and towns nobody has
# asked for yet, and that takes longer than a frame may.
# false: at once, for the tests, which run faster than the clock.
static var aside:=true
var key=null
var box:={}
var task:=-1

func idle()->bool:return key==null

func ask(k,f:Callable):
	key=k
	box={}
	if not aside:
		box.out=f.call()
		return
	var to=box
	task=WorkerThreadPool.add_task(func():to.out=f.call(),false,"errand")

# [key, what came of it] once it is done, else empty.
func take()->Array:
	if key==null or task>=0 and not WorkerThreadPool.is_task_completed(task):return []
	return end()

func end()->Array:
	if key==null:return []
	if task>=0:WorkerThreadPool.wait_for_task_completion(task)
	task=-1
	var out=[key,box.out]
	key=null
	return out
