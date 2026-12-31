from pathlib import Path
from playwright.sync_api import sync_playwright
import sys
filename=Path(sys.argv[1]).resolve().as_uri()
with sync_playwright() as pw:
 b=pw.chromium.launch(channel='chrome',headless=True,args=['--disable-dev-shm-usage','--disable-gpu'])
 for w,h in [(393,852),(360,746),(1280,820),(900,970),(750,360),(344,882),(608,648),(640,640)]:
  p=b.new_page(viewport={"width":w,"height":h},is_mobile=True,has_touch=True)
  errors=[]
  p.on("pageerror",lambda e: errors.append(str(e)))
  p.goto(filename)
  p.wait_for_function('document.querySelectorAll("#rail button").length===7')
  p.evaluate('Promise.all([...document.images].map(x=>x.decode()))')
  if w in [393,1280,608,750,640]:p.screenshot(path=f'check/gallery{w}.jpg',quality=85,full_page=True)
  print([w,h],p.evaluate('''() => [document.body.scrollWidth,document.body.scrollHeight,document.querySelector('#stage').offsetHeight,document.querySelector('#rail').offsetTop]'''))
  for i in [1,2,3,4,5,6,0]:
   p.locator('#rail button').nth(i).tap()
   p.evaluate('document.querySelector("#base").decode()')
   assert p.locator('#range').is_visible()==(i<2)
   assert p.locator('#rail button').nth(i).get_attribute('aria-pressed')=='true'
   assert p.evaluate('document.documentElement.scrollWidth <= innerWidth+1')
   assert p.evaluate('document.querySelector("#base").naturalWidth>0')
   if i<2:
    p.locator('#a').tap()
    assert p.locator('#range').input_value()=='100'
    p.locator('#b').tap()
    assert p.locator('#range').input_value()=='0'
    p.locator('#ab').tap()
    assert p.locator('#range').input_value()=='50'
    box=p.locator('#stage').bounding_box()
    p.touchscreen.tap(box['x']+box['width']*.75,box['y']+box['height']*.5)
    assert 73<=int(p.locator('#range').input_value())<=80,p.locator('#range').input_value()
  assert not errors,errors
  p.close()
 b.close()
