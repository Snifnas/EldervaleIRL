extends RefCounted
# Local opt-in measurement. No account data, locations, credentials or save state.
const BUDGET=preload("res://frame_budget.gd")
const DURATION: float=30.0
const MAX_SAMPLES: int=30000
var rolling: Array=[]
var capture: Array=[]
var metrics: Array=[]
var last_tick: int=0
var started: int=0
var active: bool=false
var metadata: Dictionary={}
var last_metric_time: float=-1.0
var last_report: Dictionary={}
var notice: String="F7 · 30s local performance capture"

func start(context: Dictionary,now: int) -> void:
	capture.clear()
	metrics.clear()
	rolling.clear()
	metadata=context.duplicate(true)
	started=now
	last_tick=now
	last_metric_time=-1.0
	active=true
	notice="Recording performance · 30s"

func sample(now: int,context: Dictionary={}) -> bool:
	if last_tick<=0:
		last_tick=now
		return false
	var ms: float=float(now-last_tick)/1000.0
	last_tick=now
	if ms<=0.0 or not is_finite(ms): return false
	rolling.append(ms)
	if rolling.size()>240: rolling.pop_front()
	if not active: return false
	var elapsed: float=float(now-started)/1000000.0
	if capture.size()<MAX_SAMPLES: capture.append(ms)
	if elapsed-last_metric_time>=1.0:
		last_metric_time=elapsed
		var row: Dictionary=context.duplicate()
		row["seconds"]=elapsed
		metrics.append(row)
	notice="Recording performance · %ds left" % maxi(0,ceili(DURATION-elapsed))
	return elapsed>=DURATION or capture.size()>=MAX_SAMPLES

func finish(now: int,reason: String="completed",write_file: bool=true) -> Dictionary:
	if not active: return {}
	active=false
	var report: Dictionary={"schema":1,"duration_s":maxf(0.0,float(now-started)/1000000.0),"reason":reason,"settings":metadata.duplicate(true),"summary":BUDGET.summarize(capture),"samples_ms":capture.duplicate(),"metrics":metrics.duplicate(true)}
	last_report=report
	notice=("Capture complete" if reason=="completed" else "Capture stopped")+" · %.1f FPS · p95 %.1f ms" % [report["summary"]["fps"],report["summary"]["p95_ms"]]
	if write_file:
		var directory: String="user://performance"
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
			notice+=" · could not create report folder"
			return report
		var stamp: String=Time.get_datetime_string_from_system().replace(":","-")
		var path: String=directory+"/hd12-"+stamp+"-"+str(now)+".json"
		var file:=FileAccess.open(path,FileAccess.WRITE)
		if file==null: notice+=" · report write failed"
		else:
			file.store_string(JSON.stringify(report,"  "))
			file.close()
			notice+=" · saved in user://performance"
	return report

func rolling_summary() -> Dictionary:
	return BUDGET.summarize(rolling)
