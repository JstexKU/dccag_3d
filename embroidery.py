"""Raised embroidery follows the pleated surface and its existing vertex animation."""
def embroidery(job,drape):
 def line(path):
  for (x,y),(u,v) in zip(path,path[1:]):
   def sample(t):
    a,b,c=drape(x+t*(u-x),y+t*(v-y))
    return (a,b-.012,c)
   arc([sample(i/6) for i in range(7)],.009,'e4a452')
 for s in [-1,1]:
  def edge(*points):line([(s*x,y) for x,y in points])
  if job=='tank':edge((0,.76),(.39,.622),(.39,.42),(.18,.48),(0,.43))
  elif job=='warrior':
   edge((.35,.76),(0,.54),(.29,.351),(.41,.44),(.181,.412))
  elif job=='rogue':
   edge((0,.836),(.139,.648),(.361,.51),(.156,.547),(.084,.43))
  elif job=='mage':
   edge((0,.752),(.44,.49),(0,.319))
   edge((.289,.731),(.274,.402),(0,.632))
  elif job=='cleric':
   edge((0,.817),(.071,.594),(.315,.557),(.068,.519),(.049,.374))
  elif job=='paladin':
   for j in range(5):
    a=j*pi/5
    edge((.21*sin(a),.49+.12*cos(a)),(.417*sin(a),.49+.243*cos(a)))
  elif job=='ranger':
   edge((0,.794),(.37,.545),(.27,.399),(0,.646))
   edge((0,.698),(.257,.54))
  elif job=='monk':
   edge((0,.701),(.273,.611),(.446,.43),(.201,.583),(0,.561))
  elif job=='bard':
   edge((0,.746),(.267,.631),(.335,.389),(.158,.496),(.114,.655))
  elif job=='warlock':
   edge((0,.822),(.286,.416),(.478,.368),(.262,.631),(0,.474))
