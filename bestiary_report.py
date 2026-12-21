"""One row per playable bestiary entry. Requires verify_bestiary.sh output."""
import csv,json,re
from pathlib import Path
src=Path('game/main.gd').read_text()
def ids(key):return json.loads(re.search('const '+key+'=(.*)',src)[1])
pieces=list(csv.DictReader(open('components.csv')))
links=list(csv.DictReader(open('contacts.csv')))
assert len(pieces)==328 and len(links)==290
with open('bestiary.csv','w',encoding='utf-8-sig',newline='') as f:
 out=csv.writer(f,delimiter=';')
 out.writerow(['Монстр','Код','Подвижные части с корпусом','Отдельные группы','Суставы','Проверки контакта','Потери контакта'])
 for key,title in zip(ids('SPECIES'),ids('MONSTER_NAMES'),strict=True):
  group=[p for p in pieces if p['mesh'].split('__')[0]=='mob_'+key]
  joints=[p for p in links if p['species']==key]
  assert len(group)==len(joints)+1 and joints
  out.writerow([title,key,len(group),sum(int(p['extra_groups']) for p in group),len(joints),sum(int(p['tested']) for p in joints),sum(int(p['misses']) for p in joints)])
