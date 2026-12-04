extends Control
## Shop: spend credits on weapon upgrades, jets, exhaust colours and
## zones, and the real-money store. Real money only ever buys cosmetics or
## convenience; weapon upgrades can only be earned by playing.

signal back_pressed

const TUNING: CombatTuning = preload("res://data/combat_tuning.tres")
const REPAIR_PRICE: int = 25
const MISSILES_PRICE: int = 20

## The level just completed while the shop is open between levels, or 0 when
## it was opened from the main menu.
var level_break: int = 0
## Name of the zone the next level is flown over.
var next_zone: String = ""

var _title: Label
var _back: Button
var _balance: Label
var _notice: Label
var _list: VBoxContainer


func _ready() -> void:
	var content: VBoxContainer = UiKit.screen(self, 0.9)
	_title = UiKit.label("Shop", 56)
	content.add_child(_title)
	_balance = UiKit.label("", 32)
	content.add_child(_balance)
	_notice = UiKit.label(" ", 26, true)
	content.add_child(_notice)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 760.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = UiKit.column(10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	_back = UiKit.button("Back", back_pressed.emit, true)
	content.add_child(_back)
	SaveService.changed.connect(_rebuild)
	visibility_changed.connect(_on_visibility_changed)
	_rebuild()


## Opens the shop as the stop between two levels: weapon upgrades and
## supplies only, and the way out leads to the next level.
func open_for_level(level: int, zone_name: String) -> void:
	level_break = level
	next_zone = zone_name
	_notice.text = " "
	_rebuild()


## Back to the ordinary shop reached from the main menu.
func close_level_break() -> void:
	level_break = 0


func _on_visibility_changed() -> void:
	_notice.text = " "
	_rebuild()


func _rebuild() -> void:
	if not is_visible_in_tree():
		return
	_balance.text = "%d credits" % SaveService.credits
	for child: Node in _list.get_children():
		child.queue_free()
	_title.text = "Level %d complete" % level_break if level_break > 0 else "Shop"
	_back.text = "Start level %d: %s" % [level_break + 1, next_zone] if level_break > 0 else "Back"
	_add_heading("Weapon upgrades")
	for track: String in Upgrades.TRACKS:
		_add_upgrade(track)
	var carry: int = Upgrades.max_missiles(SaveService.upgrade_level(Upgrades.RACK), TUNING)
	if level_break > 0:
		_add_heading("Supplies")
		_add_supply("Repair armour\n%d of %d" % [GameState.armor, GameState.max_armor],
				REPAIR_PRICE, GameState.armor < GameState.max_armor, _buy_repair)
		_add_supply("Missiles +%d\n%d of %d" % [TUNING.missiles_per_pickup, GameState.missiles, carry],
				MISSILES_PRICE, GameState.missiles < carry, _buy_missiles)
		return
	_add_heading("Jets")
	for item: CosmeticDef in Catalog.JETS:
		_add_item(item.id, item.display_name, item.price, SaveService.equipped_jet == item.id, _equip_jet)
	_add_heading("Exhaust")
	for item: CosmeticDef in Catalog.TRAILS:
		_add_item(item.id, item.display_name, item.price, SaveService.equipped_trail == item.id, _equip_trail)
	_add_heading("Zones")
	for biome: BiomeDef in Catalog.BIOMES:
		_add_item(biome.id, biome.display_name, biome.price, SaveService.selected_biome == biome.id, _select_biome)
	_add_heading("Store")
	for product: String in StoreService.PRODUCTS:
		_add_product(product)


func _add_heading(text: String) -> void:
	var heading: Label = UiKit.label(text, 28, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list.add_child(heading)


## One row: the name, and a button that buys the item or puts it to use.
func _add_item(id: String, title: String, price: int, in_use: bool, use: Callable) -> void:
	var action: Button
	if in_use:
		action = UiKit.button("In use", Callable(self, "_nothing"))
		action.disabled = true
	elif SaveService.owns(id):
		action = UiKit.button("Use", use.bind(id))
	else:
		action = UiKit.button("%d credits" % price, _buy.bind(id, title, price, use), SaveService.credits >= price)
	_add_row(title, action)


## One upgrade track: its level, what the next level gives, and what it costs.
func _add_upgrade(track: String) -> void:
	var level: int = SaveService.upgrade_level(track)
	var top: int = Upgrades.max_level(track)
	var title: String = "%s  %d/%d\n" % [Upgrades.TRACKS[track]["title"], level, top]
	var action: Button
	if level >= top:
		title += Upgrades.step_name(track, level)
		action = UiKit.button("Max", Callable(self, "_nothing"))
		action.disabled = true
	else:
		var price: int = Upgrades.price(track, level)
		title += "Next: %s" % Upgrades.step_name(track, level + 1).to_lower()
		action = UiKit.button("%d credits" % price, _buy_upgrade.bind(track), SaveService.credits >= price)
	_add_row(title, action)


func _buy_upgrade(track: String) -> void:
	var missing: int = Upgrades.price(track, SaveService.upgrade_level(track)) - SaveService.credits
	if SaveService.buy_upgrade(track):
		_notice.text = "%s: %s" % [Upgrades.TRACKS[track]["title"], Upgrades.step_name(track, SaveService.upgrade_level(track)).to_lower()]
	else:
		_notice.text = "You need %d more credits for that upgrade" % missing


## One supply row: something used up in the run, bought for the next level.
func _add_supply(title: String, price: int, needed: bool, on_bought: Callable) -> void:
	var action: Button
	if needed:
		action = UiKit.button("%d credits" % price, on_bought, SaveService.credits >= price)
	else:
		action = UiKit.button("Full", Callable(self, "_nothing"))
		action.disabled = true
	_add_row(title, action)


func _buy_repair() -> void:
	if GameState.armor < GameState.max_armor and SaveService.spend(REPAIR_PRICE):
		GameState.armor += 1
		_notice.text = "Armour repaired"
	else:
		_notice.text = "You need %d more credits for a repair" % (REPAIR_PRICE - SaveService.credits)
	_rebuild()


func _buy_missiles() -> void:
	var carry: int = Upgrades.max_missiles(SaveService.upgrade_level(Upgrades.RACK), TUNING)
	if GameState.missiles < carry and SaveService.spend(MISSILES_PRICE):
		GameState.missiles = mini(GameState.missiles + TUNING.missiles_per_pickup, carry)
		_notice.text = "Missiles loaded"
	else:
		_notice.text = "You need %d more credits for missiles" % (MISSILES_PRICE - SaveService.credits)
	_rebuild()


func _add_product(product: String) -> void:
	var info: Dictionary = StoreService.PRODUCTS[product]
	var action: Button
	if StoreService.is_owned(product):
		action = UiKit.button("Owned", Callable(self, "_nothing"))
		action.disabled = true
	else:
		action = UiKit.button(info["price"], _purchase.bind(product))
	_add_row("%s\n%s" % [info["title"], info["detail"]], action)


func _add_row(title: String, action: Button) -> void:
	var row: HBoxContainer = UiKit.row()
	var name_label: Label = UiKit.label(title, 30)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	action.custom_minimum_size = Vector2(210.0, 80.0)
	row.add_child(action)
	_list.add_child(row)


func _buy(id: String, title: String, price: int, use: Callable) -> void:
	if SaveService.buy(id, price):
		_notice.text = "%s unlocked" % title
		use.call(id)
	else:
		_notice.text = "You need %d more credits for %s" % [price - SaveService.credits, title]


func _purchase(product: String) -> void:
	StoreService.purchase(product, _on_purchase_done.bind(product))


func _on_purchase_done(success: bool, product: String) -> void:
	var title: String = StoreService.PRODUCTS[product]["title"]
	_notice.text = "%s bought. Thank you!" % title if success else "The purchase did not go through. You were not charged."
	_rebuild()


func _equip_jet(id: String) -> void:
	SaveService.equipped_jet = id
	SaveService.save_data()


func _equip_trail(id: String) -> void:
	SaveService.equipped_trail = id
	SaveService.save_data()


func _select_biome(id: String) -> void:
	SaveService.selected_biome = id
	SaveService.save_data()


func _nothing() -> void:
	pass
