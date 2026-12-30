// Clear glass at the edges, a denser background tint behind the text.
// Works like an inset CSS box-shadow: the fade starts at the window edge and
// ends FADE pixels in. Sizes are physical pixels: on Retina, 2 px = 1 pt.
const float FADE          = 64.0;  // fade distance ("blur") from sides and bottom
const float FADE_TOP      = 128.0;  // fade distance from the top
const float WINDOW_CORNER = 32.0;  // corner radius where the fade starts
const float TINT_CORNER   = 32.0;  // corner radius where the fade ends
const float TINT          = 0.65;  // tint alpha once fully faded in (0 to 1)

// Tint color. iBackgroundColor follows the theme, including light/dark.
// For a fixed color, use RGB from 0 to 255, for example:
//   #define TINT_COLOR (vec3(29.0, 31.0, 33.0) / 255.0)
#define TINT_COLOR iBackgroundColor

// Signed distance to a rounded box, given the distances inward from its two
// nearest edges. Negative inside, positive outside.
float roundedBox(vec2 inward, float radius) {
    vec2 q = radius - inward;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float tintMask(vec2 pos) {
    // On macOS, y = 0 is the top of the terminal.
    bool top = pos.y < iResolution.y * 0.5;
    vec2 edge = min(pos, iResolution.xy - pos);
    vec2 fade = vec2(FADE, top ? FADE_TOP : FADE);

    float fromWindow = max(-roundedBox(edge, WINDOW_CORNER), 0.0);
    float toTint = max(roundedBox(edge - fade, TINT_CORNER), 0.0);

    // 0 at the window edge, 1 where the full tint begins.
    float t = fromWindow / max(fromWindow + toTint, 0.001);
    // Ease out: visible right from the edge, with a soft finish.
    return 1.0 - (1.0 - t) * (1.0 - t);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 term = texture(iChannel0, fragCoord / iResolution.xy);
    float a = TINT * tintMask(fragCoord);
    // Ghostty uses premultiplied alpha: put the tint under the terminal.
    fragColor = term + vec4(TINT_COLOR * a, a) * (1.0 - term.a);
}
