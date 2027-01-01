"""Generate a release export in a clean checkout before local signing."""
from pathlib import Path
import re,sys
if len(sys.argv)!=2 or sys.argv[1] not in ('apk','aab'):
    sys.exit('Usage: python3 android/store_preset.py apk|aab')
p=Path(__file__).resolve().parents[1]/'export_presets.cfg'
s=p.read_text()
for key,value in {
    'package/unique_name':'"com.enoootina.floweryard"',
    'package/name':'"Цветочный дворик"',
    'version/code':'70',
    'package/signed':'false',
    'exclude_filter':'"DESIGN_REFERENCE.html,README.md,tests/*,docs/*,android/*.keystore,android/*.py,android/*.sh"',
}.items():
    s,count=re.subn('^'+re.escape(key)+'=.*$',key+'='+value,s,flags=re.M)
    assert count==1,key
s=re.sub('^(gradle_build/export_format|keystore/[^=]+)=.*\n','',s,flags=re.M)
s=s.replace('gradle_build/use_gradle_build=true','gradle_build/use_gradle_build=true\ngradle_build/export_format='+str(int(sys.argv[1]=='aab')))
p.write_text(s)
