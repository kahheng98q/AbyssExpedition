class_name ProfileData
extends RefCounted

const SCHEMA = 4
const GAME = "m4.1"
const CONTENT = "m4.0"
const MAX_INTEGER = 9007199254740991
const STARTERS = ["aren", "lia", "milo"]
const BONUS_STARTERS = ["neris"]
const BASES = {"aren": "swordsman", "lia": "archer", "milo": "mage", "sera": "mage", "brann": "swordsman", "nyra": "archer", "neris": "archer"}
const PASSIVES = {"aren": "resolute", "lia": "fleet_step", "milo": "arcane_pulse", "sera": "guiding_light", "brann": "bastion", "nyra": "far_sight", "neris": "tide_stride"}
const BRANCHES = {"swordmaster": "swordsman", "abyss_swordsman": "swordsman", "sharpshooter": "archer", "star_hunter": "archer", "elemental_sage": "mage", "void_caster": "mage"}

static func fresh() -> Dictionary:
	var owned = {}
	for id in STARTERS + BONUS_STARTERS: owned[id] = OwnedHero.record(id)
	return {"owned": owned, "active": "aren", "companions": [], "seed": 101, "receipt": {}, "tickets": 0, "tokens": 0, "history": [], "draw_rng": DrawRng.initial(), "chapters": {"coast": false}}

# Additive content entitlement; legacy mandatory starters stay unchanged.
static func with_starter_content(payload: Dictionary) -> Dictionary:
	var next = payload.duplicate(true)
	for id in BONUS_STARTERS:
		if not next.owned.has(id): next.owned[id] = OwnedHero.record(id)
	return next

static func envelope(payload: Dictionary, revision: int, operation: String, profile_id: String = "default") -> Dictionary:
	var bytes = JSON.stringify(payload)
	return {"schema_version": SCHEMA, "game_version": GAME, "content_version": CONTENT, "profile_id": profile_id, "revision": revision, "saved_at_utc": Time.get_datetime_string_from_system(true), "operation_id": operation, "payload_json": bytes, "payload_sha256": bytes.sha256_text()}
