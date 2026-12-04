"""Packages the Godot web export in web/build/ into web/game/ for publishing.

Export first:
    godot --headless --path . --export-release "Web" web/build/index.html
then run this script. The page host caps each file at 15 MB and only serves
web file types, so the engine binary and the game pack are both split into
pieces with a .wasm name (engineN.wasm, packN.wasm); driftlight.html puts
them back together when loading. boot_config.js says how many pieces there are.
"""
import json
import shutil
from pathlib import Path

WEB = Path(__file__).parent
BUILD = WEB / "build"
GAME = WEB / "game"
PIECE_BYTES = 14 * 1024 * 1024

for old in list(GAME.glob("engine*.wasm")) + list(GAME.glob("pack*.wasm")):
    old.unlink()

wasm = (BUILD / "index.wasm").read_bytes()
pieces = [wasm[i:i + PIECE_BYTES] for i in range(0, len(wasm), PIECE_BYTES)]
for number, piece in enumerate(pieces):
    (GAME / f"engine{number}.wasm").write_bytes(piece)

for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copyfile(BUILD / name, GAME / name)

pack = (BUILD / "index.pck").read_bytes()
pack_pieces = [pack[i:i + PIECE_BYTES] for i in range(0, len(pack), PIECE_BYTES)]
for number, piece in enumerate(pack_pieces):
    (GAME / f"pack{number}.wasm").write_bytes(piece)
config = {"wasmParts": len(pieces), "wasmSize": len(wasm), "pckParts": len(pack_pieces), "pckSize": len(pack)}
print(config)
(GAME / "boot_config.js").write_text(f"window.DRIFTLIGHT_BUILD = {json.dumps(config)};\n")
