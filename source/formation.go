package main

// Build a contiguous file on the same road mesh used by the pathfinder.
// Only needed when the view has no walking history (arrival, exit or load).
func (t *TownMap) formation(at Point) [5]Point {
	line := [5]Point{at}
	var extend func(int) bool
	extend = func(n int) bool {
		if n == len(line) {
			return true
		}
		p := line[n-1]
	next:
		for _, d := range []Point{{0, 1}, {-1, 0}, {1, 0}, {0, -1}} {
			q := Point{p.X + d.X, p.Y + d.Y}
			if !t.walkable(q) || t.doorAt(q) >= 0 {
				continue
			}
			for _, old := range line[:n] {
				if q == old {
					continue next
				}
			}
			line[n] = q
			if extend(n + 1) {
				return true
			}
		}
		return false
	}
	if !extend(1) {
		for i := range line {
			line[i] = at
		}
	}
	return line
}
