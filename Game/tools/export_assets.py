# Export game copies: one GLB per asset, with one joined mesh per LOD (LOD0, LOD1, LOD2),
# modifiers applied, world placement kept (asset origin = studio origin).
# Usage (Blender 4.2+ or the bpy module):
#   BLEND_DIR=<folder with batch01.blend, signals.blend, Dimension_Gates_Moss_Variants.blend, p02.blend, p03.blend>
#   OUT_DIR=Game/models/Active  blender -b -P export_assets.py [-- P03_Tower ...]
# The blend names are local copies of Dimension_Batch_01, Dimension_Signals_M01,
# Dimension_Gates_Moss_Variants, P02_M01_Tilted_Basalt_Fin and P03_M02_Glass_Tower.
import bpy, sys, json, os
from mathutils import Vector
BLEND_DIR = os.environ.get("BLEND_DIR", ".")
OUT_DIR = os.environ.get("OUT_DIR", ".")

SPECS = [
 ("R07_Start", "Dimension_Gates_Moss_Variants.blend", "R07_Start", ["R07_Start  /  LOD0"], True),
 ("R08_Finish", "Dimension_Gates_Moss_Variants.blend", "R08_Finish", ["R08_Finish  /  LOD0"], True),
 # out, blend, scene substring, [lod collection substrings], apply_modifiers
 ("P01_Observatory", "batch01.blend", "P01", ["00   •   Editable", "01   •   Mid", "02   •   Far"], True),
 ("P05_Skyline", "batch01.blend", "P05", ["00   •   Editable", "01   •   Mid", "02   •   Far"], True),
 ("P06_Arch", "batch01.blend", "P06", ["00   •   Editable", "01   •   Mid", "02   •   Far"], True),
 ("P08_Terraces", "batch01.blend", "P08", ["00   •   Editable", "01   •   Mid", "02   •   Far"], True),
 ("P10_Tower", "batch01.blend", "P10", ["00   •   Editable", "01   •   Mid", "02   •   Far"], True),
 ("R04_Marker", "signals.blend", "04", ["R04  •  Corner marker"], True),
 ("R05_Beat", "signals.blend", "05", ["R05  •  Beat light"], True),
 ("R06_Strip", "signals.blend", "06", ["R06  •  Energy strip"], True),
 ("P02_Fin", "p02.blend", "P02", ["LOD0", "LOD1", "LOD2"], True),
 ("P03_Tower", "p03.blend", "P03", ["LOD0", "LOD1", "LOD2"], True),
]

only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
report = {}
for out, blend, scene_key, lods, apply_mods in SPECS:
    if only and out not in only:
        continue
    bpy.ops.wm.open_mainfile(filepath=os.path.join(BLEND_DIR, blend))
    sc = next(s for s in bpy.data.scenes if scene_key in s.name)
    bpy.context.window.scene = sc
    dg = bpy.context.evaluated_depsgraph_get()
    def find_coll(c, key):
        if key in c.name and "Studio" not in c.name and "STUDIO" not in c.name:
            return c
        for ch in c.children:
            r = find_coll(ch, key)
            if r: return r
        return None
    new_objs = []
    info = {}
    for li, key in enumerate(lods):
        coll = find_coll(sc.collection, key)
        if coll is None:
            print("MISSING", out, key); continue
        coll.hide_render = False
        coll.hide_viewport = False
        objs = [o for o in coll.all_objects if o.type in ('MESH', 'CURVE', 'FONT')]
        meshes = []
        for o in objs:
            o.hide_set(False); o.hide_viewport = False
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        parts = []
        for o in objs:
            src = o.evaluated_get(dg) if apply_mods else o
            try:
                m = bpy.data.meshes.new_from_object(src, preserve_all_data_layers=False, depsgraph=dg) if apply_mods else bpy.data.meshes.new_from_object(o)
            except Exception as e:
                print("skip", o.name, e); continue
            m.transform(o.matrix_world)
            if not apply_mods:
                pass
            ob = bpy.data.objects.new("part", m)
            sc.collection.objects.link(ob)
            parts.append(ob)
        if not parts:
            continue
        bpy.ops.object.select_all(action='DESELECT')
        for p in parts: p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1:
            bpy.ops.object.join()
        j = bpy.context.view_layer.objects.active
        j.name = "LOD%d" % li
        j.data.name = "LOD%d" % li
        tris = sum(len(p.vertices) - 2 for p in j.data.polygons)
        bb = [j.matrix_world @ Vector(c) for c in j.bound_box]
        mn = [min(v[i] for v in bb) for i in range(3)]; mx = [max(v[i] for v in bb) for i in range(3)]
        info["LOD%d" % li] = {"tris": tris, "min": [round(v, 2) for v in mn], "max": [round(v, 2) for v in mx], "mats": [s.material.name if s.material else None for s in j.material_slots]}
        new_objs.append(j)
    bpy.ops.object.select_all(action='DESELECT')
    for o in new_objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT_DIR + "/%s.glb" % out, export_format='GLB', use_selection=True,
        export_apply=False, export_yup=True, export_cameras=False, export_lights=False, export_materials='EXPORT', export_animations=False)
    report[out] = info
    print("DONE", out, json.dumps(info))
json.dump(report, open(OUT_DIR + "/report_%s.json" % ("_".join(only) if only else "all"), "w"), indent=1)
