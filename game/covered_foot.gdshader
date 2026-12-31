shader_type spatial;
// Keep the foot surface available to the ankle rig and sole measurements.
// While a boot is worn only its outer shell contributes pixels and shadows.
uniform float ankle_y;
uniform mat3 ankle_basis;
void vertex() {
 POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
