import bpy, numpy as np
for o in bpy.context.scene.objects:
 if o.name.startswith(('树','校园人物')) or o.type!='MESH':continue
 m=o.data
 print(o.name, len(m.loop_triangles),len(m.materials),[round(x) for x in o.dimensions], [round(x,2) for x in o.location])
for m in bpy.data.materials:
 n=m.node_tree.nodes.get('Principled BSDF') if m.node_tree else None
 if n:print("M",m.name,*(round(t,3) for t in list(n.inputs[0].default_value)[:3]),round(n.inputs["Roughness"].default_value,2),round(n.inputs['Metallic'].default_value,2))
