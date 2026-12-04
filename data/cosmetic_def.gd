class_name CosmeticDef
extends Resource
## A jet skin or an exhaust colour. Purely cosmetic: nothing here changes how
## the jet flies or fights.

enum Kind { GLIDER, TRAIL }
## BOT is the 3D BA-2 robot and SHIP a 3D Quaternius ship (see JetModel);
## the others are sprites.
enum Shape { DART, KITE, MOTH, WING, BOT, SHIP }

## Stable name used in save data; never change it once shipped.
@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.GLIDER
## Price in orbs; 0 means owned from the start.
@export var price: int = 0
## Colour of the jet, or of its exhaust flame.
@export var color: Color = Color(1.0, 0.8, 0.42)

@export_group("Glider")
@export var shape: Shape = Shape.DART
## For a SHIP: which model in assets/ships/, and which of its paints.
@export var ship_model: String = ""
@export var ship_paint: String = ""

@export_group("Trail")
@export var dot_size: float = 0.7
@export var amount: int = 40
@export var lifetime: float = 0.9
