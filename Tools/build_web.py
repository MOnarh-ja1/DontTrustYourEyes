"""Reproducibly stage smaller web-only texture imports. Source project stays intact."""
import re, shutil, subprocess, sys
from pathlib import Path
src=Path(__file__).resolve().parents[1]
stage=Path(sys.argv[1]).resolve()
if stage==src or stage in src.parents or src in stage.parents:
    sys.exit('Use a new temporary directory outside the project.')
stage.mkdir(parents=True,exist_ok=True)
if not (stage/'.web-stage').exists() and list(stage.iterdir()):
    sys.exit('Staging directory must be empty on the first run.')
(stage/'.web-stage').touch()
paths=[src/'project.godot',src/'export_presets.cfg']
for path in ['Game','Maps','Lighting','Assets']:
    paths.extend(x for x in (src/path).rglob('*') if x.is_file() and not x.name.endswith('.glb.import'))
for p in paths:
    target=stage/p.relative_to(src)
    if p.name.endswith('.import') and target.exists(): continue
    target.parent.mkdir(parents=True,exist_ok=True)
    if p.name.endswith('.png.import'):
        lim=512
        if p.name.startswith('Atlas_'):lim=1536 if p.name.endswith(('BC.png.import','E.png.import')) else 256
        if p.name.startswith(('Tile','Concrete','Fracture','Occlusion')):lim=1024
        if p.name.startswith(('Diode','Leak','Dirt','Glass')):lim=256
        target.write_text(re.sub(r'process/size_limit=\d+',f'process/size_limit={lim}',p.read_text()))
    elif not target.exists() or target.read_bytes()!=p.read_bytes():
        shutil.copy2(p,target)
subprocess.run(['godot','--headless','--path',str(stage),'--import'],check=True)
if '--stage' not in sys.argv:
    out=src/'out/Web'
    out.mkdir(parents=True,exist_ok=True)
    subprocess.run(['godot','--headless','--path',str(stage),'--export-release','Web',str(out/'index.html')],check=True)
    subprocess.run([sys.executable,str(src/'Tools/single_html.py')],check=True)
