class_name PerformanceMonitor
extends RefCounted
## Lightweight runtime stats for the HUD. Reads engine monitors only; no allocations
## beyond the returned dictionary. Use it to profile on device before adding features.


static func snapshot() -> Dictionary:
	return {
		"fps": int(Engine.get_frames_per_second()),
		"frame_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}
