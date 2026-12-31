shader_type spatial;
render_mode unshaded, cull_disabled;

uniform mat3 waist;
uniform vec3 knee_l;
uniform vec3 knee_r;
uniform vec3 ankle_l;
uniform vec3 ankle_r;
uniform float span;
uniform float seam_height;

// Ease the bend over a band around the knee. Below the ankle the cloth
// hangs freely instead of extrapolating a raised shin to the ground.
vec2 leg(vec3 knee, vec3 ankle, float side, float depth) {
 vec2 hip = vec2(span * side, 0.);
 float bend = max(-knee.y, 0.10);
 float shin = max(knee.y - ankle.y, 0.10);
 // Account for the upper thigh rotating around the hip joint. Its
 // forward surface advances before the centreline reaches this section.
 float t = depth - bend;
 float below = 0.5 * (t + sqrt(t * t + 0.012));
 vec2 thigh = (knee.xz - hip) * max(0., depth - below + 0.036 * (1.-smoothstep(0.08,0.36,depth))) / bend;
 vec2 calf = (ankle.xz - knee.xz) * min(1., below / shin);
 return thigh + calf;
}

void vertex() {
 float depth = max(0., -VERTEX.y);
 float free = smoothstep(-seam_height, 0.016, -VERTEX.y);
 vec2 left = leg(knee_l, ankle_l, -1., depth);
 vec2 right = leg(knee_r, ankle_r, 1., depth);
 float side = smoothstep(-1.5 * span, 1.5 * span, VERTEX.x);
 vec2 leg_motion = mix(left, right, side);
 // Bridge the leading and trailing legs, with a smooth handover at contact.
 float separation = right.y - left.y;
 float spread = 0.5 * (sqrt(separation * separation + 0.0016) - 0.04);
 float face = smoothstep(-0.10, 0.10, VERTEX.z) * 2. - 1.;
 float reach = (left.y + right.y) * 0.5 + spread * face;
 float panel = smoothstep(0.0, 0.145, abs(VERTEX.z));
 vec2 motion = vec2(leg_motion.x, mix(leg_motion.y * 0.96, reach, panel * 0.74));
 // A tilted thigh cuts a wider ellipse through a horizontal slice.
 // Grow the leading fold by r*(sec(theta)-1) near the pivot. The
 // trailing side and the waistband retain their own profiles.
 vec2 slope = vec2(knee_l.z, knee_r.z) / max(vec2(.12), -vec2(knee_l.y, knee_r.y));
 vec2 forward = clamp(slope * face, vec2(0.), vec2(1.15));
 vec2 extra = sqrt(vec2(1.) + forward * forward) - vec2(1.);
 float lead = mix(extra.x, extra.y, side);
 float tension = 1. - smoothstep(.055,.245,depth);
 motion.y += face * tension * (span * 1.25) * mix(lead,max(extra.x,extra.y),.24);

 motion = clamp(motion, vec2(-0.14, -0.5), vec2(0.14, 0.5));
 vec3 rest = VERTEX;
 rest.xz += motion;
 // The advancing knee takes up slack along its own fold.
 rest.y += min(0.075, dot(motion, motion) * 0.42);
 VERTEX = mix(waist * VERTEX, rest, free);
 NORMAL = normalize(mix(waist * NORMAL, NORMAL, free));
}

void fragment() {
 // Light the folds according to their posed geometry.
 vec3 surface = cross(dFdx(VERTEX), dFdy(VERTEX));
 if (dot(surface, surface) > 1e-14) {
  surface = normalize(surface);
  NORMAL = normalize(mix(NORMAL, dot(surface, NORMAL) < 0. ? -surface : surface, 0.65));
 }
 // Use the same key and sky colours as the character's upper garment.
 vec3 n = normalize(NORMAL);
 float key = max(0., dot(n, normalize(vec3(-.57,.82,.67))));
 vec3 sky = mix(vec3(.23,.18,.27), vec3(.5,.53,.65), .5 + .5*n.y);
 vec3 light = sky * (.5 + .5*n.z) + vec3(.14,.125,.146) + vec3(.86,.734,.59)*key;
 vec3 c = COLOR.rgb * light + vec3(.017,.029,.045)*pow(1.-abs(n.z),4.);
 ALBEDO = OUTPUT_IS_SRGB ? max(1.055*pow(c,vec3(1./2.4))-.055,vec3(0.)) : c;
}
