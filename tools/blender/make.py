"""Rebuilds a move from its choreography and writes everything the game and the repository keep.

    blender --background --python tools/blender/make.py -- windmill_dunk

For a move named <name> it runs assets/blender/animations/<name>.py (which must offer build(),
NAME and LAST) and writes:

    assets/blender/animations/<name>.blend              the editable Blender file
    assets/exports/animations/<name>.json               the clip, as plain data
    assets/exports/animations/<name>.fbx                the same motion for Roblox's Animation Editor
    StarterPlayerScripts/Client/Clips/<NAME>.luau       what the game plays (or <CLIP_DIR>/<NAME>.luau
                                                        when the move sets CLIP_DIR, e.g. the lab's own clips)

A move whose cameras(take, venue) takes a venue gets a camera track for each of the game's venues
(huss_export.VENUES, or the move's own VENUES), each with its aim points.

Options after the move's name:
    --no-blend   do not save the .blend (it changes on every save; skip it for a quick re-export)
    --no-fbx     do not write the FBX

The same steps work from a live Blender (an assistant's Blender MCP, or the Scripting tab):

    import sys; sys.path[:0] = [r"<repo>/tools/blender", r"<repo>/assets/blender/animations"]
    import make; make.run("windmill_dunk")
"""
import importlib
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
ANIMATIONS = os.path.join(REPO, "assets", "blender", "animations")
for path in (HERE, ANIMATIONS):
    if path not in sys.path:
        sys.path.insert(0, path)

import huss_export  # noqa: E402
import huss_rig  # noqa: E402


def run(name, save_blend=True, fbx=True, fresh_scene=False):
    if fresh_scene:
        bpy.ops.wm.read_factory_settings(use_empty=True)
    move = importlib.import_module(name)
    importlib.reload(move)
    take = move.build()
    report = move.check(take) if hasattr(move, "check") else []
    clip = huss_export.sample(take.rig, take.ball, 0, move.LAST, name=move.NAME)
    if hasattr(move, "cameras") and huss_export.takes_venue(move.cameras):
        # A camera for each venue: the clip carries every venue's track (huss_export.venue_cameras).
        huss_export.venue_cameras(clip, move.cameras, take, 0, move.LAST, getattr(move, "VENUES", huss_export.VENUES))
    source = "assets/blender/animations/%s.py" % name
    written = [
        huss_export.write_json(clip, "assets/exports/animations/%s.json" % name),
        # A move may name another folder for its clip (CLIP_DIR): the prototypes play in the lab only.
        huss_export.write_luau(clip, "%s/%s.luau" % (getattr(move, "CLIP_DIR", "StarterPlayerScripts/Client/Clips"), move.NAME), source=source),
    ]
    if fbx:
        written.append(huss_export.write_fbx(take.rig, "assets/exports/animations/%s.fbx" % name))
    if save_blend:
        blend = os.path.join(ANIMATIONS, name + ".blend")
        bpy.context.scene.frame_set(0)
        bpy.ops.wm.save_as_mainfile(filepath=blend, check_existing=False, compress=True)
        written.append(blend)
    print("== %s: %d frames, %.3f s, %d joints, joint drift %.6f studs" % (move.NAME, clip["frames"], clip["duration"], len(clip["joints"]), clip["jointDrift"]))
    print("== events: " + ", ".join("%s %.3f" % (e["name"], e["time"]) for e in clip["events"]))
    print("== camera: " + ("%d cuts" % len(clip["camera"]["cuts"]) if clip["camera"] else "none"))
    for venue, track in ([(clip["camera"]["venue"], clip["camera"])] if clip["camera"] and "venue" in clip["camera"] else []) + list(clip.get("cameras", {}).items()):
        print("== camera at %s: cuts on %s" % (venue, ", ".join(str(v) for v in track["cuts"]) or "none"))
    for line in report:
        print("== check: " + line)
    for path in written:
        print("== wrote " + os.path.relpath(path, REPO).replace(os.sep, "/"))
    faults = [line for line in report if line.startswith("!")]
    return clip, faults


if __name__ == "__main__":
    arguments = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not arguments:
        print(__doc__)
        sys.exit(2)
    run(arguments[0], save_blend="--no-blend" not in arguments, fbx="--no-fbx" not in arguments, fresh_scene=True)
