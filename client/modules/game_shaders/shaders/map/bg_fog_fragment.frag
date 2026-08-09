// ============================================================
// RUBINOT background shader — ICE vs FIRE storm
//
// Tuned to the title art: a frost demon on the left, a lava
// demon on the right, with green lightning splitting the stormy
// sky between them.
//
// Composition (bottom-up):
//   1. Storm haze       — drifting dark clouds across the sky
//   2. Ice tint + mist  — cold blue haze on the LEFT half
//   3. Fire tint + heat — warm ember haze on the RIGHT half
//   4. Frost particles  — 22 slow snowflakes drifting on the left
//   5. Fire embers      — 20 rising motes on the right
//   6. Lava pulse       — warm glow at the bottom-right ground
//   7. Frost glow       — cool glow at the bottom-left ground
//   8. Green lightning  — 3 branching bolts in the center sky
//   9. Lightning flash  — global green flash on each strike
//  10. Breath pulse + vignette
//
// All particles are aspect-corrected so they appear circular
// on a 16:9 screen. Effects multiply against a luma-darkness
// mask so the demons and logo stay readable.
// ============================================================

uniform float     u_Time;
uniform sampler2D u_Tex1; // fog_halloween.png (reused as cloud/haze noise)

// u_Tex0 / u_XbrEnabled / u_TextureSize / v_TexCoord and the xbrSample()
// helper are provided by the shared XBR_HEADER prelude in shaders.lua.

const float ASPECT = 1.78; // 16:9 screen correction

// ------------------------------------------------------------
// Cheap hashes
// ------------------------------------------------------------
float hash1(float n)  { return fract(sin(n) * 43758.5453); }
float hash2(vec2  p)  { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec2  p)  { return fract(sin(dot(p, vec2(269.5, 183.3))) * 43758.5453); }

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

// Smooth bell curve centered on 0, value 1 at peak
float bell(float x) {
    float t = 1.0 - clamp(x, 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

void main() {
    vec2 uv         = v_TexCoord;
    vec4 baseColor  = (u_XbrEnabled > 0.5) ? xbrSample() : texture2D(u_Tex0, uv);
    vec3 finalColor = baseColor.rgb;

    // ------------------------------------------------------------
    // Masks
    //   darkMask    — fade effects where art is already bright
    //   bottomSafe  — fade near UI bar
    //   logoMask    — keep particles off the centered RubinOT logo
    //   leftZone    — frost half (full at uv.x ~ 0, none past 0.55)
    //   rightZone   — fire half  (none until ~0.45, full past 0.70)
    //   skyZone     — upper region where lightning lives
    // ------------------------------------------------------------
    float darkMask   = 1.0 - smoothstep(0.08, 0.55, luma(baseColor.rgb));
    float bottomSafe = smoothstep(1.00, 0.88, uv.y);
    float logoMask   = smoothstep(0.18, 0.34,
                          length((uv - vec2(0.5, 0.38)) * vec2(1.0, 1.4)));
    float leftZone   = smoothstep(0.58, 0.28, uv.x);
    float rightZone  = smoothstep(0.42, 0.72, uv.x);
    float skyZone    = smoothstep(0.55, 0.10, uv.y);

    // ------------------------------------------------------------
    // Palette
    // ------------------------------------------------------------
    vec3 frostDeep  = vec3(0.06, 0.14, 0.28);
    vec3 frostMid   = vec3(0.30, 0.55, 0.85);
    vec3 frostBright= vec3(0.75, 0.92, 1.00);
    vec3 fireDeep   = vec3(0.20, 0.04, 0.02);
    vec3 fireMid    = vec3(0.95, 0.35, 0.08);
    vec3 fireBright = vec3(1.00, 0.78, 0.30);
    vec3 stormGrey  = vec3(0.12, 0.13, 0.18);
    vec3 boltCore   = vec3(0.80, 1.00, 0.55);
    vec3 boltGlow   = vec3(0.20, 0.95, 0.35);

    // ============================================================
    // STORM HAZE — slow dark clouds across the whole sky
    // ============================================================
    vec2  cloudUV1 = uv * 1.2 + vec2( u_Time * 0.010,  u_Time * 0.002);
    vec2  cloudUV2 = uv * 1.8 + vec2(-u_Time * 0.006,  u_Time * 0.003);
    float cloudA   = texture2D(u_Tex1, fract(cloudUV1)).r;
    float cloudB   = texture2D(u_Tex1, fract(cloudUV2) + 0.27).r;
    float clouds   = smoothstep(0.40, 0.90, cloudA * 0.6 + cloudB * 0.4);
    finalColor    += stormGrey * clouds * 0.18 * skyZone * darkMask;

    // ============================================================
    // ICE TINT + MIST (LEFT)
    // ============================================================
    vec2  iceUV   = uv * 1.6 + vec2(-u_Time * 0.008, u_Time * 0.004);
    float iceNoise= texture2D(u_Tex1, fract(iceUV)).r;
    float iceMist = smoothstep(0.35, 0.85, iceNoise);
    vec3  iceColor= mix(frostDeep, frostMid, iceMist);
    finalColor   += iceColor * iceMist * 0.14 * leftZone * darkMask;

    // ============================================================
    // FIRE TINT + HEAT (RIGHT)
    // ============================================================
    vec2  fireUV   = uv * 1.5 + vec2( u_Time * 0.012, -u_Time * 0.006);
    float fireNoise= texture2D(u_Tex1, fract(fireUV) + 0.13).r;
    float fireMist = smoothstep(0.30, 0.85, fireNoise);
    vec3  heatColor= mix(fireDeep, fireMid, fireMist);
    finalColor    += heatColor * fireMist * 0.16 * rightZone * darkMask;

    // ============================================================
    // ICE LAYER (LEFT) — flakes + crystal sparkles + frost wisps
    //   Per-pixel early-out: pixels outside the left zone skip
    //   all three loops at once.
    // ============================================================
    if (leftZone > 0.001) {
        // -- Frost flakes: slow snowflakes drifting down ----------
        float frostFlakes = 0.0;
        for (float i = 0.0; i < 22.0; i += 1.0) {
            float seed = hash2(vec2(i * 3.71, i * 1.13));

            float sway = sin(u_Time * 0.4 + i * 1.7) * 0.012;
            float fx   = fract(seed * 6.13 + sway) * 0.62;  // confined to left ~60%
            float fy   = fract(u_Time * (0.020 + seed * 0.020) + hash3(vec2(i * 9.0, 0.0)));

            vec2 d = uv - vec2(fx, fy);
            d.x   *= ASPECT;
            float r  = length(d);
            float sz = 0.0020 + seed * 0.0028;

            float twinkle = 0.5 + 0.5 * sin(u_Time * (1.2 + seed * 1.6) + i * 4.7);
            float core    = exp(-(r * r) / (sz * sz * 0.4));
            float halo    = bell(r / (sz * 3.0)) * 0.30;
            float fade    = smoothstep(0.0, 0.10, fy) * smoothstep(1.0, 0.85, fy);

            frostFlakes += (core + halo) * twinkle * fade;
        }
        finalColor += frostBright * frostFlakes * 0.55 * leftZone * darkMask * bottomSafe;
        finalColor += frostMid    * frostFlakes * 0.18 * leftZone;

        // -- Ice sparkles: 6 crystals with 4-point diffraction ----
        //   Sharper than flakes, with horizontal+vertical spikes
        //   so they read as cold "glint" rather than fluffy snow.
        float iceSparkles = 0.0;
        for (float i = 0.0; i < 6.0; i += 1.0) {
            vec2 pos;
            pos.x = hash2(vec2(i * 2.71 + 11.0, i * 5.17)) * 0.55;       // left ~55%
            pos.y = hash2(vec2(i * 3.31 +  7.0, i * 1.93)) * 0.62 + 0.10; // mid sky

            vec2 d = uv - pos;
            d.x  *= ASPECT;

            float s1 = hash3(vec2(i + 100.0, 0.0));
            float s2 = hash3(vec2(i + 200.0, 0.0));
            float sz = 0.0019 + s1 * 0.0020;

            float coreTw  = 0.20 + 0.80 * pow(0.5 + 0.5 * sin(u_Time * (0.8 + s1 * 1.6) + i * 3.14), 4.0);
            float spikeTw = 0.15 + 0.85 * pow(0.5 + 0.5 * sin(u_Time * (1.4 + s2 * 1.9) + i * 4.71), 5.0);

            float r = length(d);
            float core = exp(-(r * r) / (sz * sz * 0.35)) * coreTw;

            // Cross-shaped diffraction spikes (cheap, separable)
            vec2  ad = abs(d);
            float sH = exp(-ad.y / (sz * 0.20) - ad.x / (sz * 5.0));
            float sV = exp(-ad.x / (sz * 0.20) - ad.y / (sz * 5.0));
            float spikes = (sH + sV) * 0.40 * spikeTw;

            iceSparkles += core + spikes;
        }
        finalColor += frostBright * iceSparkles * 0.85 * leftZone * darkMask * bottomSafe;

        // -- Frost wisps: 2 flowing horizontal currents at floor --
        float frostWisps = 0.0;
        for (float w = 0.0; w < 2.0; w += 1.0) {
            float baseY = 0.90 + hash1(w * 7.3) * 0.05;
            float speed = 0.04 + hash1(w * 13.0) * 0.04;
            float wx    = uv.x + u_Time * speed + hash1(w * 19.0) * 5.0;

            float wave  = sin(wx * 4.0 + u_Time * 0.6 + w * 2.0) * 0.014;
            wave       += sin(wx * 9.0 - u_Time * 0.4 + w * 4.5) * 0.006;

            float dist    = abs(uv.y - baseY - wave);
            float line    = smoothstep(0.0025, 0.0, dist);
            float glow    = smoothstep(0.020, 0.0, dist) * 0.30;
            float shimmer = 0.55 + 0.45 * sin(wx * 12.0 + u_Time * 1.8 + w * 3.14);
            float edgeFade= smoothstep(0.0, 0.15, uv.x) * smoothstep(0.60, 0.30, uv.x);

            frostWisps += (line + glow) * shimmer * edgeFade;
        }
        float wispMask = smoothstep(0.88, 0.91, uv.y);
        finalColor += mix(frostMid, frostBright, 0.45) * frostWisps * wispMask * 0.42 * leftZone;
    }

    // ============================================================
    // FIRE LAYER (RIGHT) — ambient embers + fast sparks
    //   Per-pixel early-out: pixels outside the right zone skip
    //   both loops at once.
    // ============================================================
    if (rightZone > 0.001) {
        // -- Ambient embers: a few slow warm motes drifting up ----
        //   Pulled back from 20 → 8 so the new sparks lead the eye.
        float embers   = 0.0;
        vec3  emberCol = vec3(0.0);
        for (float j = 0.0; j < 8.0; j += 1.0) {
            float seed = hash2(vec2(j * 4.31, j * 1.97));

            float drift = sin(u_Time * 0.5 + j * 2.1) * 0.018;
            float ex = 0.45 + fract(seed * 7.13 + drift) * 0.55;
            float ey = fract(1.0 - (u_Time * (0.060 + seed * 0.050) + hash3(vec2(j * 11.0, 0.0))));

            float fade = smoothstep(0.0, 0.12, ey) * smoothstep(1.0, 0.88, ey);

            vec2 d = uv - vec2(ex, ey);
            d.x   *= ASPECT;
            float r  = length(d);
            float sz = 0.003 + seed * 0.006;

            float core = bell(r / sz);
            float halo = bell(r / (sz * 3.2)) * 0.30;
            float flicker = 0.40 + 0.60 * sin(u_Time * 3.2 + j * 4.7);

            float intensity = (core + halo) * flicker * fade;
            embers   += intensity;
            vec3 col  = mix(fireMid, fireBright, hash3(vec2(j, j * 2.0)));
            emberCol += col * intensity;
        }
        if (embers > 0.001) {
            finalColor += (emberCol / embers) * embers * 0.45 * rightZone * darkMask * logoMask;
        }

        // -- Sparks: 10 fast streaks shooting outward from the lava
        //   Each spark has a ballistic arc (initial velocity + light
        //   gravity), bright white-yellow head, short thin tail.
        //   Color cools from hot white → orange → dim red over life.
        float sparks   = 0.0;
        vec3  sparkCol = vec3(0.0);
        for (float k = 0.0; k < 10.0; k += 1.0) {
            float cycle    = 0.80 + k * 0.11 + hash1(k * 4.1) * 0.50;  // [0.80 .. 1.91]s
            float offset   = k * 0.21;
            float cycleIdx = floor((u_Time + offset) / cycle);
            float prog     = mod(u_Time + offset, cycle) / cycle;       // 0..1 over life

            float seed1 = hash2(vec2(cycleIdx * 1.3 + k, cycleIdx * 2.7));
            float seed2 = hash2(vec2(cycleIdx * 5.7 + 3.0, k + 3.0));

            // Spawn near the lava base on the right
            vec2 startP = vec2(
                0.55 + seed1 * 0.38,    // 0.55 .. 0.93
                0.82 + seed2 * 0.12     // 0.82 .. 0.94
            );

            // Initial velocity: mostly upward (y is -1 in UV), with lateral spread
            float vAng = -1.57 + (seed1 - 0.5) * 1.4;
            vec2  vDir = vec2(cos(vAng), sin(vAng));
            float vSpd = 0.16 + seed2 * 0.10;

            // Current position with light gravity arc
            float grav = prog * prog * 0.07;
            vec2  curP = startP + vDir * (prog * vSpd) + vec2(0.0, grav);

            // Aspect-corrected local frame (along = forward, perp = sideways)
            vec2 toP = uv - curP;
            toP.x  *= ASPECT;
            vec2  dirA  = normalize(vec2(vDir.x * ASPECT, vDir.y));
            float along = dot(toP, dirA);
            float perp  = dot(toP, vec2(-dirA.y, dirA.x));

            // Bright tiny head
            float r      = length(toP);
            float headSz = 0.0022 + seed2 * 0.0014;
            float head   = exp(-(r * r) / (headSz * headSz * 0.45));

            // Short thin tail trailing the head (negative along)
            float tailLen  = 0.022;
            float tailMask = smoothstep(-tailLen, -0.001, along) *
                             (1.0 - smoothstep(-0.001, 0.005, along));
            float thick    = exp(-abs(perp) / 0.0010);
            float tail     = tailMask * thick * 0.70;

            // Lifecycle fade + high-freq crackle for that sparky feel
            float fade    = smoothstep(0.0, 0.06, prog) * smoothstep(1.0, 0.55, prog);
            float crackle = 0.65 + 0.35 * sin(u_Time * 32.0 + k * 7.3);

            // Hot white → red as it cools
            vec3 col = mix(vec3(1.00, 0.92, 0.55), vec3(1.00, 0.30, 0.04), prog);

            float intensity = (head + tail) * fade * crackle;
            sparks   += intensity;
            sparkCol += col * intensity;
        }
        if (sparks > 0.001) {
            finalColor += (sparkCol / sparks) * sparks * 0.95 * rightZone * darkMask * logoMask;
        }
    }

    // ============================================================
    // LAVA GLOW — pulsing warm light at the bottom-right ground
    // ============================================================
    vec2  lavaPos = vec2(0.78, 0.92);
    vec2  toLava  = uv - lavaPos;
    toLava.x    *= ASPECT;
    float lavaR  = length(toLava);
    float lavaPulse = 0.75 + 0.25 * sin(u_Time * 1.3);
    float lavaGlow  = exp(-lavaR / 0.22) * lavaPulse;
    finalColor    += fireMid    * lavaGlow * 0.20 * rightZone;
    finalColor    += fireBright * exp(-lavaR / 0.07) * lavaPulse * 0.15;

    // ============================================================
    // FROST GLOW — cool light at the bottom-left ground
    // ============================================================
    vec2  frostPos = vec2(0.22, 0.92);
    vec2  toFrost  = uv - frostPos;
    toFrost.x    *= ASPECT;
    float frostR = length(toFrost);
    float frostPulse = 0.80 + 0.20 * sin(u_Time * 1.0 + 1.7);
    float frostGlow  = exp(-frostR / 0.22) * frostPulse;
    finalColor    += frostMid    * frostGlow * 0.18 * leftZone;
    finalColor    += frostBright * exp(-frostR / 0.07) * frostPulse * 0.10;

    // ============================================================
    // GREEN LIGHTNING — 3 branching bolts in the center sky
    //   Each bolt has an independent life cycle (idle → strike →
    //   fade), non-harmonic cycles so strikes never sync. Each
    //   strike picks a new seed: spawn point, angle, length, jag.
    //
    //   Cycles span ~10-22s so strikes are rare and dramatic
    //   instead of constant flickering. Two layers of early-out:
    //     1. uv.y > 0.70 skips the whole loop (bolts can't reach
    //        below the upper map area anyway).
    //     2. active <= 0 skips the bolt geometry math (~95% of
    //        each cycle is idle).
    // ============================================================
    float bolts     = 0.0;
    float flashAccum= 0.0; // accumulates strike "brightness" for the global flash

    if (uv.y < 0.70) {
        for (float a = 0.0; a < 3.0; a += 1.0) {
            // Cycle lengths spread across ~10-22s, offset so strikes stagger
            float cycleT   = 10.0 + a * 2.8 + hash1(a * 5.3) * 3.5;
            float tRel     = u_Time + a * 4.3;
            float lifeAbsT = mod(tRel, cycleT);  // seconds into current cycle

            // Active window in absolute seconds (~0.5s visible strike),
            // independent of cycle length. Sharp attack, smooth decay.
            float active = smoothstep(0.00, 0.06, lifeAbsT) *
                           smoothstep(0.50, 0.15, lifeAbsT);

            if (active > 0.001) {
                // New seed each strike — bolt changes shape and origin
                float cycIdx  = floor(tRel / cycleT);
                float boltSeed= hash1(a * 13.7 + cycIdx * 2.91);

                // Origin sits in the upper-center sky, between the demons.
                vec2 origin = vec2(
                    0.38 + hash1(cycIdx * 1.7 + a) * 0.26,   // 0.38 .. 0.64
                    0.06 + hash1(cycIdx * 3.1 + a) * 0.10    // 0.06 .. 0.16
                );

                // Mostly downward, slight horizontal lean
                float angle = 1.20 + (boltSeed - 0.5) * 0.90;
                vec2  dir   = vec2(cos(angle), sin(angle));

                // Work in aspect-corrected space for a straight trajectory
                vec2 toP = uv - origin;
                toP.x  *= ASPECT;
                vec2 dirA = normalize(vec2(dir.x * ASPECT, dir.y));

                float along = dot(toP, dirA);
                float perp  = dot(toP, vec2(-dirA.y, dirA.x));

                // Length of the main bolt — caps in the sky/upper map area
                float lenCap = 0.28 + boltSeed * 0.18;
                float mask   = smoothstep(0.005, 0.020, along) *
                               smoothstep(lenCap, lenCap - 0.05, along);

                // Low-frequency curve + 3 octaves of jag → real-bolt look
                float curve = sin(along * 14.0 + boltSeed * 31.0) * 0.010;
                float jag   = sin(along *  90.0 + boltSeed *  80.0) * 0.0050;
                jag        += sin(along * 180.0 - boltSeed *  40.0 + along * 6.0) * 0.0024;
                jag        += sin(along * 360.0 + boltSeed * 150.0) * 0.0011;

                float d = abs(perp - curve - jag);

                // Taper from root to tip
                float taper = mix(1.0, 0.30, smoothstep(0.02, lenCap, along));

                // Sharp core + wider glow halo
                float coreLine = exp(-d / (0.0012 * taper)) * mask;
                float glowLine = exp(-d / (0.0080 * taper)) * mask * 0.45;
                float mainBolt = coreLine + glowLine;

                // Two side branches forking off the main bolt
                float branchSum = 0.0;
                for (float b = 0.0; b < 2.0; b += 1.0) {
                    float bSeed = hash1(boltSeed * 7.3 + b * 11.1 + cycIdx * 1.9);
                    float bStart= 0.10 + bSeed * 0.12;
                    float bAng  = (bSeed - 0.5) * 1.8;
                    float bLen  = 0.06 + bSeed * 0.08;

                    // Branch local frame: rotate from main direction
                    float cb = cos(bAng), sb = sin(bAng);
                    vec2  bDir = normalize(vec2(cb * dirA.x - sb * dirA.y,
                                                sb * dirA.x + cb * dirA.y));
                    vec2  bOrigin = dirA * bStart;
                    vec2  toB     = toP - bOrigin;
                    float bAlong  = dot(toB, bDir);
                    float bPerp   = dot(toB, vec2(-bDir.y, bDir.x));

                    float bMask  = smoothstep(0.000, 0.010, bAlong) *
                                   smoothstep(bLen, bLen - 0.03, bAlong);
                    float bJag   = sin(bAlong * 160.0 + bSeed * 90.0) * 0.0030;
                    bJag        += sin(bAlong * 320.0 - bSeed * 50.0) * 0.0014;
                    float bD     = abs(bPerp - bJag);
                    float bTaper = mix(0.7, 0.25, smoothstep(0.01, bLen, bAlong));
                    float bCore  = exp(-bD / (0.0009 * bTaper)) * bMask;
                    float bGlow  = exp(-bD / (0.0060 * bTaper)) * bMask * 0.40;
                    branchSum   += bCore + bGlow;
                }

                bolts      += (mainBolt + branchSum * 0.85) * active;
                flashAccum += active;
            }
        }
    }

    // The bolt itself
    finalColor += boltCore * bolts * 1.20;
    finalColor += boltGlow * bolts * 0.55;

    // Global green flash on strike — softer so it doesn't overwhelm
    float flash = clamp(flashAccum, 0.0, 1.0);
    finalColor += boltGlow * flash * 0.08 * skyZone;
    finalColor += boltCore * flash * 0.025;

    // ============================================================
    // BREATH PULSE + VIGNETTE
    // ============================================================
    finalColor *= 1.0 + sin(u_Time * 0.4) * 0.02;

    vec2  vc       = uv - 0.5;
    float vignette = mix(0.78, 1.0, clamp(1.0 - dot(vc, vc) * 0.75, 0.0, 1.0));
    finalColor    *= vignette;

    gl_FragColor = vec4(clamp(finalColor, 0.0, 1.0), baseColor.a);
}
