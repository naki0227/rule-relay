class_name ReplayTime
extends RefCounted
## 旧配置とソロ・協力の記録を混ぜない。地図には記録を出したときの人数も添える。


static func clock(seconds: float) -> String:
	var ticks := roundi(seconds * 100)
	return "%d:%02d.%02d" % [ticks / 6000, ticks / 100 % 60, ticks % 100]


static func best(progress: PlayerProgress, stage: String, layout: String = "") -> String:
	var record := progress.record(stage, PlayerProgress.AXIS_FASTEST, layout)
	var seconds := float(record.get("value", INF))
	if not is_finite(seconds) or seconds < 0:
		return ""
	return "%s（%d人）" % [clock(seconds), record["party_size"]]
