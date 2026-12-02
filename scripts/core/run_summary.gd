class_name RunSummary
extends RefCounted

static func freeze(run, outcome: String) -> Dictionary:
	var participants = [String(run.snapshot.hero_id)]
	for member in run.snapshot.members.slice(1): participants.append(member.id)
	var rescue = run.rescue.result()
	var successes = 0
	for result in run.rescue_results + [rescue]:
		if result.state == "succeeded" and result.owned_at_start: successes += 1
	rescue["repeat_successes"] = successes
	var astral_spins: int = run.astral_wheel.spins_completed if run.astral_wheel != null else 0
	var astral_limits: int = run.astral_wheel.limits_triggered if run.astral_wheel != null else 0
	var astral_relics: Array = run.astral_wheel.relics.duplicate() if run.astral_wheel != null else []
	var equipped_skills: Array = []
	for sid in run.progression.equipped_skills:
		equipped_skills.append({"id": String(sid), "rank": run.progression.skill_rank(sid)})
	var telemetry_snap: Dictionary = run.telemetry.snapshot() if run.telemetry != null else {}
	var profession_id: String = String(run.hero.profession.id) if (run.hero != null and run.hero.profession != null) else ""
	var dashes: int = run.dash.total_dashes if run.dash != null else 0
	return {"outcome": outcome, "hero": run.snapshot.hero_id, "hero_name": run.hero.definition.display_name, "profession_id": profession_id, "seed": run.snapshot.seed_value, "ticks": run.clock.tick, "time": run.clock.display_time(), "level": run.progression.level, "kills": run.kills, "upgrades": run.progression.stacks.duplicate(true), "equipped_skills": equipped_skills, "dashes": dashes, "telemetry": telemetry_snap, "trace": run.trace.snapshot(), "participants": participants, "rescue": rescue, "corruption": run.corruption.value, "chapter": "coast", "astral_spins": astral_spins, "astral_limits": astral_limits, "astral_relics": astral_relics}
