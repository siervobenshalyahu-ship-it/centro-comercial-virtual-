class_name Sombreadores
extends RefCounted
## Ropa para el cuerpo base (de una sola pieza): zapatos, pantalón, camisa y piel según la altura del cuerpo.

static var _ropa: Shader


static func ropa(camisa: Color, pantalon: Color, zapatos: Color, textura: Texture2D, tono: Color, manga: float) -> ShaderMaterial:
	if _ropa == null:
		_ropa = Shader.new()
		_ropa.code = """
shader_type spatial;
uniform vec4 camisa : source_color = vec4(0.5, 0.2, 0.2, 1.0);
uniform vec4 pantalon : source_color = vec4(0.15, 0.17, 0.25, 1.0);
uniform vec4 zapatos : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform vec4 tono : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float manga = 0.34;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 lp;
varying vec2 uvv;

void vertex() {
	lp = VERTEX;
	uvv = UV;
}

void fragment() {
	float y = lp.y;
	vec3 t = texture(tex, uvv).rgb;
	vec3 c = t * tono.rgb;
	float tel = mix(1.0, dot(t, vec3(0.3, 0.59, 0.11)) * 1.6 + 0.2, 0.3);
	if (y < 0.09) {
		c = zapatos.rgb;
	} else if (y < 0.93) {
		c = pantalon.rgb * tel;
	} else if (y < 1.5) {
		if (abs(lp.x) < manga) {
			c = camisa.rgb * tel;
		}
	}
	if (y > 0.89 && y < 0.95) {
		c = vec3(0.07, 0.06, 0.05);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _ropa
	m.set_shader_parameter("camisa", camisa)
	m.set_shader_parameter("pantalon", pantalon)
	m.set_shader_parameter("zapatos", zapatos)
	m.set_shader_parameter("tono", tono)
	m.set_shader_parameter("manga", manga)
	m.set_shader_parameter("tex", textura)
	return m
