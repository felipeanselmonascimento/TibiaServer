// ============================================================
// RUBINOT map shader — galaxy nebula (purple galactic dust)
//
//   Nebula dust — samples fog_halloween.png in 3 layers
//                 (tinted purple), world-anchored via u_WalkOffset
//                 (same pattern as winter_snow).
//   Stars       — procedural, screen-fixed (v_ScreenCoord).
//   Shooting    — ported from bg_fog, screen-fixed.
// ============================================================

uniform float     u_Time;
uniform sampler2D u_Tex1;           // fog_halloween.png (dust noise)
uniform vec2      u_WalkOffset;
uniform float     u_CurrentOpacity;

varying vec2 v_ScreenCoord;         // raw UV (for screen-fixed effects)

const float ASPECT = 1.78;          // 16:9

// ------------------------------------------------------------
// Hashes (sin-based, 1 cycle)
// ------------------------------------------------------------
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float hash2(vec2 p)  { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec2 p)  { return fract(sin(dot(p, vec2(269.5, 183.3))) * 43758.5453); }

// Cheap smooth bell curve for pinpoint stars.
float bell(float x) {
    float t = 1.0 - clamp(x, 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}



void main() {
    vec3 game;
    if (u_XbrEnabled > 0.5)
        game = xbrSample().rgb;
    else
        game = texture2D(u_Tex0, v_TexCoord).rgb;

    // Everything world-anchored (same pattern as winter_snow and the nebula):
    // v_TexCoord + u_WalkOffset. fract() wraps the repeating pattern into [0,1]
    // so hash-based star positions always have a match.
    vec2 uv = fract(v_TexCoord + u_WalkOffset);

    // Purple cosmic palette
    vec3 deepPurple = vec3(0.18, 0.06, 0.30);
    vec3 violet     = vec3(0.50, 0.22, 0.85);
    vec3 magenta    = vec3(0.80, 0.30, 1.00);
    vec3 lavender   = vec3(0.85, 0.70, 1.00);
    vec3 starCool   = vec3(0.95, 0.90, 1.00);

    // ============================================================
    // NEBULA DUST — 3 layers of fog_halloween.png, world-anchored
    //   Same pattern as winter_snow: (v_TexCoord + u_WalkOffset +
    //   drift * t * speed) / zoom. Dust stays attached to the world
    //   as the player walks through it.
    // ============================================================
    vec2  dir1 = vec2( 0.30,  0.20);
    float sp1  = 0.015;
    float zm1  = 0.30;
    vec2  h1   = (v_TexCoord + u_WalkOffset + dir1 * u_Time * sp1) / zm1;
    float n1   = dot(texture2D(u_Tex1, h1).rgb, vec3(0.333));

    vec2  dir2 = vec2(-0.20,  0.40);
    float sp2  = 0.010;
    float zm2  = 0.55;
    vec2  h2   = (v_TexCoord + u_WalkOffset + dir2 * u_Time * sp2) / zm2;
    float n2   = dot(texture2D(u_Tex1, h2).rgb, vec3(0.333));

    vec2  dir3 = vec2( 0.40, -0.30);
    float sp3  = 0.008;
    float zm3  = 0.85;
    vec2  h3   = (v_TexCoord + u_WalkOffset + dir3 * u_Time * sp3) / zm3;
    float n3   = dot(texture2D(u_Tex1, h3).rgb, vec3(0.333));

    // Composite density, remap to [0,1] favoring bright regions
    float density = n1 * 0.50 + n2 * 0.35 + n3 * 0.25;
    density = smoothstep(0.18, 0.80, density);

    // Gradient across density
    vec3 dustColor = mix(deepPurple, violet,  density);
    dustColor      = mix(dustColor, magenta,  smoothstep(0.50, 0.90, density) * 0.80);
    dustColor      = mix(dustColor, lavender, smoothstep(0.82, 0.98, density) * 0.55);

    // Subtle pulse for living-nebula feel
    float pulse = 0.92 + 0.08 * sin(u_Time * 0.45);
    vec3 nebulaContrib = dustColor * density * 1.35 * pulse;

    // ============================================================
    // FAR STARS — 70 aspect-corrected Gaussian points
    //   Ported verbatim from bg_fog_fragment.frag (login background).
    // ============================================================
    float farStars = 0.0;
    for (float i = 0.0; i < 70.0; i += 1.0) {
        vec2 pos;
        pos.x = hash2(vec2(i * 1.17, i * 3.09));
        pos.y = hash2(vec2(i * 2.73, i * 0.51)) * 0.85 + 0.02;

        vec2 d = uv - pos;
        d.x   *= ASPECT;
        float r = length(d);

        float sz = 0.0008 + hash3(vec2(i, i)) * 0.0012;

        float twSpeed = 0.5 + hash3(vec2(i, 0.0)) * 1.8;
        float tw      = 0.15 + 0.85 * pow(0.5 + 0.5 * sin(u_Time * twSpeed + i * 6.28), 4.0);

        farStars += bell(r / sz) * tw;
    }

    // ============================================================
    // NEAR STARS — 18 with 4-point diffraction spikes
    //   Ported verbatim from bg_fog_fragment.frag.
    // ============================================================
    float nearStars = 0.0;
    for (float i = 0.0; i < 18.0; i += 1.0) {
        vec2 pos;
        pos.x = hash2(vec2(i * 2.71 + 11.0, i * 5.17));
        pos.y = hash2(vec2(i * 3.31 +  7.0, i * 1.93)) * 0.82 + 0.03;

        vec2 d = uv - pos;
        d.x   *= ASPECT;

        float s1 = hash3(vec2(i + 100.0, 0.0));
        float s2 = hash3(vec2(i + 200.0, 0.0));
        float sz = 0.0018 + s1 * 0.0022;

        float coreTw  = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(u_Time * (0.7 + s1 * 1.3) + i * 3.14), 2.5);
        float spikeTw = 0.15 + 0.85 * pow(0.5 + 0.5 * sin(u_Time * (1.3 + s2 * 1.7) + i * 4.71), 4.0);

        float r    = length(d);
        float core = exp(-(r * r) / (sz * sz * 0.35)) * coreTw;

        vec2  ad     = abs(d);
        float sH     = exp(-ad.y / (sz * 0.20) - ad.x / (sz * 5.0));
        float sV     = exp(-ad.x / (sz * 0.20) - ad.y / (sz * 5.0));
        float spikes = (sH + sV) * 0.45 * spikeTw;

        nearStars += core + spikes;
    }

    float stars       = farStars * 0.55 + nearStars;
    vec3  starTint    = mix(starCool, vec3(1.00, 0.85, 0.95), 0.35 + 0.25 * sin(u_Time * 0.15));
    vec3  starContrib = starTint * stars * 0.85;

    // ============================================================
    // SHOOTING STARS — 4 concurrent streaks, always L→R
    //   Ported from bg_fog_fragment.frag. Uses screen-space UV
    //   (v_TexCoord) so they always enter from the left edge
    //   regardless of world walk offset.
    // ============================================================
    vec2 uvScreen = v_TexCoord;
    float shoot = 0.0;
    for (float k = 0.0; k < 4.0; k += 1.0) {
        float cycle  = 7.0 + k * 3.5;   // 7, 10.5, 14, 17.5
        float offset = k * 2.1;
        float st     = mod(u_Time + offset, cycle);

        if (st < 1.1) {
            float cycleIdx = floor((u_Time + offset) / cycle);

            // Always start just off-screen on the LEFT edge.
            vec2 startP = vec2(
                -0.05,
                hash2(vec2(cycleIdx * 3.7, k + 2.0)) * 0.50 + 0.05
            );
            float angle = -0.10 + hash2(vec2(cycleIdx, k + 3.0)) * 0.45;
            vec2  dir   = vec2(cos(angle), sin(angle));

            vec2 toP = uvScreen - startP;
            toP.x  *= ASPECT;
            vec2 dirA = normalize(vec2(dir.x * ASPECT, dir.y));

            float along = dot(toP, dirA);
            float perp  = dot(toP, vec2(-dirA.y, dirA.x));

            float head   = st * 1.5;
            float lenCap = 0.14;

            float tail  = smoothstep(head - lenCap, head, along) *
                          (1.0 - smoothstep(head, head + 0.004, along));
            float thick = exp(-abs(perp) / 0.0008);
            float glow  = exp(-abs(perp) / 0.0060) * 0.35;
            float fadeOut = smoothstep(1.1, 0.25, st);

            shoot += tail * (thick + glow) * fadeOut;
        }
    }
    vec3 shootContrib = starCool * shoot * 0.90 + lavender * shoot * 0.25;

    // ============================================================
    // COMPOSE
    //   Strong darkening on the game so nebula/stars really pop.
    //   Darkening scales with u_CurrentOpacity so the fade in/out
    //   smoothly transitions between normal map and cosmic look.
    //   Also shifts toward deep purple for "void" feel.
    // ============================================================
    float darken    = mix(1.0, 0.78, u_CurrentOpacity);   // ~22% darker at full cosmic
    vec3  voidTint  = mix(vec3(1.0), vec3(0.85, 0.80, 0.95), u_CurrentOpacity);
    vec3  darkened  = game * darken * voidTint;

    vec3 cosmic     = nebulaContrib + starContrib + shootContrib;
    vec3 finalColor = darkened + cosmic * u_CurrentOpacity;

    gl_FragColor = vec4(finalColor, 1.0);
}
