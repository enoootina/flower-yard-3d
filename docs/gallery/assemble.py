"""Bundle the game views offline. Keep the original study outside Git."""
import base64, json, sys
from pathlib import Path
src, study, android, output=map(Path,sys.argv[1:])
views={p.stem[7:]:p for p in src.glob("yard26-*.png")}
views.update(ref=study, android=android)
assert len(views)==8
images={k:'data:image/png;base64,'+base64.b64encode(v.read_bytes()).decode() for k,v in views.items()}
template=Path(__file__).with_name("preview.html.in").read_text()
output.write_text(template.replace('__ASSETS__',json.dumps(images,ensure_ascii=False)))
