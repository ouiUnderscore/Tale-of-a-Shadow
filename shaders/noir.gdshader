shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode write, compare_always, 1;   // « c'est elle » : voir silhouette_ombre.gdshader
// Le fond de sa capuche : du noir, rien d'autre.
#include "res://shaders/surface_encre.gdshaderinc"

void vertex() {
	VERTEX = emerger(VERTEX, NORMAL, 0.0);
}

void fragment() {
	ALBEDO = vec3(0.0);
}
