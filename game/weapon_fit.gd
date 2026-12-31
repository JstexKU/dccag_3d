extends RefCounted

const Blades=preload("res://blade_fit.gd")

# Import and reliefs share grip coordinates. Y sets reach, bow Z sets the draw.
static func section(kind):
 if kind in Blades.TYPES:return Blades.section(kind)
 match kind:
  "shield":return Vector3(1.,1.,.60)
  "spell":return Vector3(.58,1.,.58)
  "hammer","mace":return Vector3(.74,1.,.65)
  "axe":return Vector3(.79,1.,.61)
  "bow":return Vector3(.69,1.,1.)
  "book":return Vector3(.88,1.,.69)
  "song":return Vector3(.88,1.,.78)
  # Fists and claws are already sized at the hand socket.
  _:return Vector3.ONE
