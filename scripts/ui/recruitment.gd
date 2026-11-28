extends "res://scripts/ui/guild_screen.gd"

signal draw_requested(count: int)
signal exchange_requested(hero: String)
signal acknowledged(draw: String)
signal back_requested
var catalog: ContentCatalog
var payload: Dictionary = ProfileData.fresh()
var pool: GachaPoolDefinition = load("res://data/gacha/guild_pool.tres")
var mode: String = "pool"
var pending: Dictionary = {}
var consumed: bool = false
var reveal_tween: Tween
var reveal_cards: Array[Control] = []

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	if reveal_tween != null: reveal_tween.kill()
	reveal_cards.clear()
	clear_page()
	consumed = false
	build_page("The Summoning Hall", "Every oath brings a new ally", "%d tickets   ·   %d tokens" % [payload.tickets, payload.tokens])
	var awaiting = RecruitmentHistory.awaiting(payload)
	if not awaiting.is_empty():
		Style.text(body, "YOUR SUMMONS HAVE ARRIVED", 16, Style.GOLD)
		show_receipt(awaiting, true)
		action(footer, "Continue", func(): send_once(func(): acknowledged.emit(awaiting.operation_id)), true).grab_focus()
		action(footer, "Reveal all", finish_reveal)
		return
	if mode == "confirm":
		var content = Style.surface(body)
		Style.text(content, "SEAL THE OATH", 20, Style.GOLD)
		Style.wrap(content, pending.message, 15, Style.LIGHT)
		Style.wrap(content, "Your balance after: %d %s" % [payload.tickets - pending.count if pending.has("count") else payload.tokens - 5, "tickets" if pending.has("count") else "tokens"])
		action(footer, "Confirm", func(): send_once(func():
			if pending.has("count"): draw_requested.emit(pending.count)
			else: exchange_requested.emit(pending.hero)), true).grab_focus()
		action(footer, "Cancel", func(): mode = "pool"; rebuild())
		return
	if mode == "history":
		Style.text(body, "CHRONICLE OF SUMMONS", 16, Style.GOLD)
		if payload.history.is_empty(): Style.text(body, "Your first oath is yet to be sworn.")
		for receipt in payload.history: show_receipt(receipt)
		action(footer, "Back to recruitment", func(): mode = "pool"; rebuild()).grab_focus()
		return
	var row = HBoxContainer.new()
	body.add_child(row)
	for entry in pool.entries:
		var hero = catalog.characters[entry.character_id]
		var feature = Style.surface(row)
		var item = Card.new()
		item.portrait_scale = 2.0
		item.setup(hero, payload.owned.has(String(hero.id)), "%.0f%%  /  EACH SUMMON" % (entry.probability(pool.total_weight()) * 100.0))
		feature.add_child(item)
		item.pressed.connect(func(): show_hero(hero, payload.owned.has(String(hero.id))))
		item.custom_minimum_size.y = 104
		var id = String(hero.id)
		var why = TokenExchangeService.reason(payload, id)
		var exchange = action(feature, "Recruited" if payload.owned.has(id) else "Recruit " + hero.display_name + " · 5 tokens", func():
			pending = {"hero": id, "message": "Exchange 5 tokens to recruit " + hero.display_name + "?"}
			mode = "confirm"
			rebuild())
		exchange.disabled = why != ""
		exchange.tooltip_text = why
		if not payload.owned.has(id) and payload.tokens < 5:
			exchange.text += " (need %d)" % (5 - payload.tokens)
	var summons = HBoxContainer.new()
	body.add_child(summons)
	for count in [pool.single_cost, pool.batch_count]:
		var summon = action(summons, ("Single pull" if count == 1 else "Ten pull") + " · %d ticket%s" % [count, "" if count == 1 else "s"], func():
			pending = {"count": count, "message": "Spend %d tickets for %d independent summon%s?" % [count, count, "" if count == 1 else "s"]}
			mode = "confirm"
			rebuild(), true)
		summon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		summon.disabled = payload.tickets < count
		if summon.disabled: summon.text += " (need %d)" % (count - payload.tickets)
		summon.tooltip_text = "Earn tickets on expeditions." if summon.disabled else "Review the cost before confirming."
	Style.text(body, "Each draw: 50% / 50%  ·  Duplicate: +1 token", 11, Style.TEAL)
	Style.text(body, "Independent draws. No pity or ten-pull guarantee.", 10, Style.MUTED)
	action(footer, "Back to guild", func(): back_requested.emit()).grab_focus()
	action(footer, "View saved history", func(): mode = "history"; rebuild())
	help_button(footer)
	enter_page()

func send_once(callback: Callable) -> void:
	if consumed: return
	consumed = true
	for item in find_children("*", "Button", true, false): item.disabled = true
	callback.call()

func show_receipt(receipt: Dictionary, animate: bool = false) -> void:
	Style.text(body, "Summons %d–%d  ·  %d tickets" % [receipt.sequence_start + 1, receipt.sequence_end, receipt.cost], 11, Style.MUTED)
	var grid = GridContainer.new()
	grid.columns = 5
	body.add_child(grid)
	for i in range(receipt.results.size()):
		var result = receipt.results[i]
		var hero = catalog.characters[StringName(result.hero)]
		var item = hero_card(grid, hero, true, "+1 TOKEN" if result.duplicate else "NEW HERO", false, func(): show_hero(hero, true))
		item.name = "Outcome_%d" % i
		item.tooltip_text = "#%d · %s · %s" % [i + 1, hero.display_name, "Duplicate: +1 token" if result.duplicate else "New hero recruited"]
		if animate:
			item.modulate.a = 0
			reveal_cards.append(item)
	if animate:
		reveal_tween = create_tween()
		for item in reveal_cards:
			reveal_tween.tween_property(item, "modulate:a", 1.0, 0.12)

func finish_reveal() -> void:
	if reveal_tween != null: reveal_tween.kill()
	for item in reveal_cards:
		if is_instance_valid(item): item.modulate.a = 1
