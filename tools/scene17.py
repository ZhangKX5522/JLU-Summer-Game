"""Single scene recipe used by both the flight and game geometry builds."""
from importlib import import_module

REVISIONS=(
    'teaching','north','legacy','sports','east','lisiguang','qing',
    'routes','may','dining','lawn','dingxin','central','jingxin',
    'ding17','law17','grade17','portals18','ground24','dorm18','garden18','fabric18','garden25','beiyuan25','walk17',
)

def apply(root):
    import signs,bpy
    if bpy.context.scene.get('jlu_revision'):
        raise RuntimeError('Use the unmodified JLU.blend at commit 3dbeddd (see DEVELOPMENT.md)')
    signs.regenerate(root)
    # Resolve the full material palette before geometry creation.
    revisions=[import_module('align_'+key) for key in REVISIONS]
    import perimeter27, sites27
    for mod in revisions:
        if mod.__name__ == 'align_walk17':
            perimeter27.apply(root)
        mod.apply(root)
    sites27.apply(root)
    import windows38
    bpy.context.view_layer.update()
    windows38.apply()
    bpy.context.view_layer.update()
