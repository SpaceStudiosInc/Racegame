shader_type canvas_item;

uniform vec4 hull_color : source_color = vec4(0.012, 0.663, 0.957, 1.0);
uniform vec4 hull_highlight_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 stripe_color : source_color = vec4(1.0, 0.596, 0.0, 1.0);
uniform vec4 stripe_highlight_color : source_color = vec4(1.0, 0.922, 0.231, 1.0);
uniform vec4 treads_color : source_color = vec4(0.475, 0.333, 0.282, 1.0);
uniform vec4 accent_color : source_color = vec4(0.957, 0.263, 0.212, 1.0);
uniform vec4 cockpit_color : source_color = vec4(0.988, 0.733, 0.682, 1.0);
uniform vec4 detail_purple_color : source_color = vec4(0.612, 0.153, 0.690, 1.0);
uniform vec4 detail_green_color : source_color = vec4(0.545, 0.765, 0.290, 1.0);
uniform vec4 wheel_color : source_color = vec4(0.051, 1.0, 0.0, 1.0);

const float THRESH = 0.05;

bool matches(vec3 c, vec3 key) {
    return distance(c, key) < THRESH;
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    vec3 c = tex.rgb;
    vec3 result = c;

    if (matches(c, vec3(0.012, 0.663, 0.957))) {
        result = hull_color.rgb;
    } else if (matches(c, vec3(1.0, 1.0, 1.0))) {
        result = hull_highlight_color.rgb;
    } else if (matches(c, vec3(1.0, 0.596, 0.0))) {
        result = stripe_color.rgb;
    } else if (matches(c, vec3(1.0, 0.922, 0.231))) {
        result = stripe_highlight_color.rgb;
    } else if (matches(c, vec3(0.475, 0.333, 0.282))) {
        result = treads_color.rgb;
    } else if (matches(c, vec3(0.957, 0.263, 0.212))) {
        result = accent_color.rgb;
    } else if (matches(c, vec3(0.988, 0.733, 0.682))) {
        result = cockpit_color.rgb;
    } else if (matches(c, vec3(0.612, 0.153, 0.690))) {
        result = detail_purple_color.rgb;
    } else if (matches(c, vec3(0.545, 0.765, 0.290))) {
        result = detail_green_color.rgb;
    } else if (matches(c, vec3(0.051, 1.0, 0.0))) {
        result = wheel_color.rgb;
    }
    // black and dark gray fall through untouched

    COLOR = vec4(result, tex.a);
}
