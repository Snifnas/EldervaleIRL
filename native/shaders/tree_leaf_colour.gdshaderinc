// Inputs are linear albedo values. Preserve the vein and shadow contrast
// from the leaf photograph while taking the blue-green cast out of the crown.
vec3 tree_leaf_colour(vec3 albedo, float patch) {
	float lightness = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	vec3 muted = mix(vec3(lightness), albedo, 0.51);
	return muted * mix(vec3(1.02, 0.92, 0.91), vec3(1.10, 0.98, 0.95), patch);
}
