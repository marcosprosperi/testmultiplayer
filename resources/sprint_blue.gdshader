shader_type canvas_item;
// Repaint the crimson enamel only. Keep the gold trim and steel reflections.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float enamel = smoothstep(0.09, 0.27, c.r - max(c.g, c.b)) * smoothstep(-0.06, 0.02, c.b - c.g);
	COLOR = vec4(mix(c.rgb, vec3(c.g * 0.7, c.r * 0.76, c.r), enamel), c.a);
}
