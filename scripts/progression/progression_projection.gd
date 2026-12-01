class_name ProgressionProjection
extends RefCounted

# Transient presentation values. Resource definitions are borrowed read-only;
# stats, stacks, bonuses, options and recipient lists are detached copies.
static func choice_identity(run, kind: StringName) -> Dictionary:
	var promotion = kind == &"promotion"
	var options: Array = []
	if promotion:
		var member = PromotionService.actor_for(run, run.choices.promotion_hero)
		if member != null: options = member.definition.base_profession.promotion_ids.duplicate()
	else: options = run.choices.offer.duplicate()
	return {"run": run, "generation": run.generation, "kind": kind, "offer_id": run.choices.promotion_id if promotion else run.choices.offer_id, "member_id": run.choices.promotion_hero if promotion else "", "token": run.choices.promotion_token if promotion else run.choices.pause_token, "options": options}

static func valid_options(options: Array, catalog: Dictionary, count: int) -> bool:
	if options.size() != count: return false
	var seen = {}
	for id in options:
		if not (id is String or id is StringName) or not catalog.has(StringName(id)) or seen.has(StringName(id)): return false
		seen[StringName(id)] = true
	return true

static func current(identity: Dictionary, run) -> bool:
	if identity.is_empty() or not is_instance_valid(run) or run.phase != "active": return false
	if identity.run != run or identity.generation != run.generation: return false
	var latest = choice_identity(run, identity.kind)
	if latest != identity or identity.token < 0 or not run.pause.tokens.has(identity.token): return false
	return valid_options(identity.options, run.catalog.professions if identity.kind == &"promotion" else run.catalog.all_level_offers(), 2 if identity.kind == &"promotion" else 3)

static func member_snapshot(run, actor) -> Dictionary:
	return {"actor_id": actor.actor_id, "hero_id": String(actor.definition.id), "name": actor.definition.display_name, "definition": actor.definition, "profession": actor.profession, "base_profession": actor.definition.base_profession, "weapon_mode": actor.profession.weapon.mode, "passive": actor.passive, "companion": actor.is_companion, "living": run.party.has(actor) and not actor.health.dead, "level": run.progression.level, "hp": actor.health.current, "maximum": actor.health.maximum, "stats": actor.stats.duplicate(true), "baseline": actor.starting_stats.duplicate(true), "stacks": run.progression.stacks.duplicate(true), "bonuses": actor.contract_bonuses.duplicate(true)}

static func party_snapshots(run) -> Array:
	var members: Array = []
	for actor in run.party: members.append(member_snapshot(run, actor))
	return members

static func number(value: float) -> String:
	if absf(value) >= 1000000:
		var exponent = floori(log(absf(value)) / log(10.0))
		return "%.2fe%d" % [value / pow(10.0, exponent), exponent]
	return str(snappedf(value, 0.01)).trim_suffix(".0")

static func upgrade_view(run, id: StringName) -> Dictionary:
	if run.catalog.active_skills.has(id):
		return active_skill_view(run, id)
	var definition: UpgradeDefinition = run.catalog.upgrades[id]
	var rank: int = run.progression.stacks.get(id, 0)
	var capped = definition.max_stacks > 0 and rank >= definition.max_stacks
	var next_rank = rank if capped else rank + 1
	var members: Array = []
	var recipients: Array = []
	var names: PackedStringArray = []
	for snapshot in party_snapshots(run):
		var applicable: bool = snapshot.living and definition.effects.any(func(effect): return not snapshot.companion or effect.target_scope != "hero")
		var hypothetical: Dictionary = snapshot.stacks.duplicate(true)
		hypothetical[id] = next_rank
		var after: StatBlock = UpgradeEffects.calculate(snapshot.baseline, hypothetical, run.catalog.upgrades, snapshot.companion, snapshot.bonuses) if snapshot.living and not capped else snapshot.stats.duplicate(true)
		var hp: float = snapshot.hp
		var conditions: PackedStringArray = []
		var primary: PackedStringArray = []
		var reason = "Downed / not a recipient" if not snapshot.living else ("Leader-only effect" if not applicable else "")
		if applicable and not capped:
			# Live apply derives capacity once, then executes each heal in configured order.
			for effect in definition.effects:
				if snapshot.companion and effect.target_scope == "hero": continue
				if effect.kind == &"heal_added": hp = minf(after.max_health, hp + maxf(0.0, (after.max_health - snapshot.maximum) * effect.amount))
				if effect.kind == &"heal": hp = minf(after.max_health, hp + maxf(0.0, after.max_health * effect.amount))
		var stat_names = {&"damage": "STAT DMG", &"max_health": "MAX HP", &"frequency": "RATE /s", &"speed": "SPEED px/s", &"reach": "REACH px", &"defense": "DEF", &"pickup_radius": "PICKUP px", &"knockback": "KNOCKBACK"}
		var shown = {}
		for effect in definition.effects:
			if snapshot.companion and effect.target_scope == "hero": continue
			match effect.kind:
				&"percent", &"flat":
					if not shown.has(effect.stat_category):
						primary.append("%s %s > %s" % [stat_names.get(effect.stat_category, String(effect.stat_category)), number(snapshot.stats.get(effect.stat_category)), number(after.get(effect.stat_category))])
						shown[effect.stat_category] = true
					conditions.append("+%s%% of starting %s; bonuses add." % [number(effect.amount * 100), String(effect.stat_category)] if effect.kind == &"percent" else "+%s %s per rank." % [number(effect.amount), String(effect.stat_category)])
				&"heal", &"heal_added":
					if not shown.has(&"hp"):
						primary.append("HP %s > %s" % [number(snapshot.hp), number(hp)])
						shown[&"hp"] = true
					conditions.append("Recover %s%% of %s; clamps to capacity, no revival." % [number(effect.amount * 100), "added capacity" if effect.kind == &"heal_added" else "new maximum HP"])
				&"echo":
					var melee = snapshot.weapon_mode == &"arc"
					primary.append("%s %d > %d" % ["Extra arcs" if melee else "Extra shots", rank * int(effect.amount), next_rank * int(effect.amount)])
					conditions.append("Delayed arc: %s%% hit damage, %ss per follow-up." % [number(effect.secondary_scale * 100), number(effect.followup_ticks / 60.0)] if melee else "Extra shot: same direction and current weapon behavior.")
				&"burn":
					primary.append("Burn %s > ON" % ("ON" if rank > 0 else "OFF"))
					conditions.append("Burn %s%% of hit damage over %ss; ticks every %ss. Refreshes, never stacks." % [number(effect.amount * 100), number(effect.duration_ticks / 60.0), number(effect.period_ticks / 60.0)])
				&"frost":
					primary.append("Slow %s > %s%%" % [number(effect.amount * 100) if rank > 0 else "0", number(effect.amount * 100)])
					conditions.append("Slow %s%% for %ss; refresh only. Resistant enemies ignore slow." % [number(effect.amount * 100), number(effect.duration_ticks / 60.0)])
		if definition.effects.any(func(effect): return effect.stat_category == &"damage"):
			conditions.append("STAT DMG is character damage; hit/passive/companion scaling is separate.")
		if not applicable: primary = PackedStringArray([reason, "See affected members"])
		elif capped: primary = PackedStringArray(["AT CAP / unchanged"])
		if applicable:
			recipients.append(snapshot.actor_id)
			names.append(snapshot.name)
		members.append({"actor_id": snapshot.actor_id, "name": snapshot.name, "applicable": applicable, "reason": reason, "before": snapshot.stats, "after": after, "hp_before": snapshot.hp, "hp_after": hp, "lines": primary, "conditions": conditions})
	var primary: PackedStringArray = members[0].lines.slice(0, 3) if not members.is_empty() else PackedStringArray(["No deployed recipients"])
	var role = "GROWTH"
	if definition.effects.any(func(effect): return effect.kind in [&"heal", &"heal_added"]): role = "RECOVERY"
	elif definition.effects[0].kind == &"echo": role = "FOLLOW-UP"
	elif definition.effects[0].kind in [&"burn", &"frost"]: role = "CONTROL"
	return {"upgrade_id": id, "icon": id, "role": role, "rank": rank, "next_rank": next_rank, "limit": "AT CAP" if capped else ("CAP %d" % definition.max_stacks if definition.max_stacks > 0 else "REPEATABLE"), "recipients": recipients, "recipient_names": names, "primary_lines": primary, "members": members}

static func active_skill_view(run, id: StringName) -> Dictionary:
	var def: ActiveSkillDefinition = run.catalog.active_skills[id]
	var rank: int = int(run.progression.stacks.get(id, 0))
	var capped: bool = rank >= def.max_rank
	var next_rank: int = rank if capped else rank + 1
	var members: Array = []
	var recipients: Array = []
	var names: PackedStringArray = []
	for snapshot in party_snapshots(run):
		var applicable: bool = snapshot.living and not snapshot.companion
		var reason: String = "Downed / not a recipient" if not snapshot.living else ("Leader active skill" if snapshot.companion else "")
		var primary: PackedStringArray = []
		var conditions: PackedStringArray = [def.description]
		if capped:
			primary.append("AT CAP / MASTERY")
		elif rank == 0:
			if def.behavior_kind == &"nova":
				primary.append("RADIUS %spx" % number(def.radius_for(1)))
			else:
				primary.append("%s %d" % [def.count_label, def.count_for(1)])
			primary.append("DMG %s%%" % number(def.damage_scale_for(1) * 100.0))
			if def.behavior_kind != &"orbit":
				primary.append("CD %ss" % number(def.cooldown_for(1) / 60.0))
			else:
				primary.append("RADIUS %spx" % number(def.radius_for(1)))
		elif next_rank == def.max_rank:
			primary.append("R5: %s" % def.mastery_title)
			primary.append("DMG %s > %s%%" % [number(def.damage_scale_for(rank) * 100.0), number(def.damage_scale_for(next_rank) * 100.0)])
			if def.count_for(next_rank) != def.count_for(rank):
				primary.append("%s %d > %d" % [def.count_label, def.count_for(rank), def.count_for(next_rank)])
			else:
				primary.append("RADIUS %s > %s" % [number(def.radius_for(rank)), number(def.radius_for(next_rank))])
		else:
			if def.count_for(next_rank) != def.count_for(rank):
				primary.append("%s %d > %d" % [def.count_label, def.count_for(rank), def.count_for(next_rank)])
			primary.append("DMG %s > %s%%" % [number(def.damage_scale_for(rank) * 100.0), number(def.damage_scale_for(next_rank) * 100.0)])
			if def.behavior_kind != &"orbit" and def.cooldown_for(next_rank) != def.cooldown_for(rank):
				primary.append("CD %s > %ss" % [number(def.cooldown_for(rank) / 60.0), number(def.cooldown_for(next_rank) / 60.0)])
			elif primary.size() < 3:
				primary.append("RADIUS %s > %s" % [number(def.radius_for(rank)), number(def.radius_for(next_rank))])
		conditions.append("Rank 5 Mastery (%s): %s" % [def.mastery_title, def.mastery_description])
		conditions.append("Synergy: scales with Might, Quick Hands, Reach, Ember Touch, Frost Mark & Astral Wheel.")
		if not applicable:
			primary = PackedStringArray([reason, "See leader"])
		else:
			recipients.append(snapshot.actor_id)
			names.append(snapshot.name)
		members.append({"actor_id": snapshot.actor_id, "name": snapshot.name, "applicable": applicable, "reason": reason, "before": snapshot.stats, "after": snapshot.stats.duplicate(true), "hp_before": snapshot.hp, "hp_after": snapshot.hp, "lines": primary, "conditions": conditions})
	var top_primary: PackedStringArray = members[0].lines.slice(0, 3) if not members.is_empty() else PackedStringArray(["No deployed recipients"])
	var role: String = "MASTERY R5" if next_rank == def.max_rank and not capped else ("NEW SKILL" if rank == 0 else "SKILL RANK")
	var slots_used: int = run.progression.equipped_skills.size()
	var limit_text: String = "AT CAP" if capped else ("SLOT %d/%d · CAP 5" % [mini(slots_used + (1 if rank == 0 else 0), RunProgression.MAX_ACTIVE_SKILLS), RunProgression.MAX_ACTIVE_SKILLS])
	return {"upgrade_id": id, "icon": id, "role": role, "rank": rank, "next_rank": next_rank, "limit": limit_text, "recipients": recipients, "recipient_names": names, "primary_lines": top_primary, "members": members, "is_active_skill": true}
