extends Node
## In-app purchase wrapper. Only the mock exists so far: every purchase
## succeeds at once and costs nothing, so the flows can be played on desktop
## and in test builds. Real store billing goes behind these same calls.
## Purchases are cosmetic or convenience only; none of them affect combat.

const REMOVE_ADS: String = "remove_ads"
const BIOME_PACK: String = "biome_pack"
const GLIDER_BUNDLE: String = "glider_bundle"

## Display data. Real prices come from the store once billing is connected.
const PRODUCTS: Dictionary = {
	REMOVE_ADS: {"title": "Remove ads", "detail": "No more ads between runs", "price": "$2.99"},
	BIOME_PACK: {"title": "Zone pack", "detail": "Unlocks every zone", "price": "$3.99"},
	GLIDER_BUNDLE: {"title": "Jet bundle", "detail": "Unlocks every jet and exhaust", "price": "$1.99"},
}


func is_owned(product: String) -> bool:
	return SaveService.purchases.has(product)


## Buys a product, then calls on_done(success: bool).
func purchase(product: String, on_done: Callable) -> void:
	if not PRODUCTS.has(product):
		on_done.call_deferred(false)
		return
	_grant(product)
	on_done.call_deferred(true)


## Re-applies everything the player has bought before, then calls
## on_done(success: bool). The mock has no store account to ask, so it
## re-applies what the save file already lists.
func restore(on_done: Callable) -> void:
	for product: String in SaveService.purchases.duplicate():
		_grant(product)
	on_done.call_deferred(true)


func _grant(product: String) -> void:
	if not SaveService.purchases.has(product):
		SaveService.purchases.append(product)
	match product:
		REMOVE_ADS:
			SaveService.ad_free = true
		BIOME_PACK:
			for biome: BiomeDef in Catalog.BIOMES:
				SaveService.unlock(biome.id)
		GLIDER_BUNDLE:
			for item: CosmeticDef in Catalog.JETS + Catalog.TRAILS:
				SaveService.unlock(item.id)
	SaveService.save_data()
