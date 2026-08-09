uniform float u_Time;
uniform sampler2D u_Tex0;
uniform vec4 u_Color;

varying vec2 v_TexCoord;

void main()
{
    vec4 texColor = texture2D(u_Tex0, v_TexCoord);

    // Edge distances
    float dL = v_TexCoord.x;
    float dR = 1.0 - v_TexCoord.x;
    float dT = v_TexCoord.y;
    float dB = 1.0 - v_TexCoord.y;

    // Border thickness per axis (compensate 320:43 aspect ratio)
    float bX = 0.008;
    float bY = 0.06;

    // How much each edge contributes (1.0 = on border, 0.0 = off)
    float fL = step(dL, bX) * (1.0 - dL / bX);
    float fR = step(dR, bX) * (1.0 - dR / bX);
    float fT = step(dT, bY) * (1.0 - dT / bY);
    float fB = step(dB, bY) * (1.0 - dB / bY);

    // Total border presence
    float onBorder = max(max(fL, fR), max(fT, fB));

    // === TRAVELING LIGHT on border ===
    float wSum = fT + fR + fB + fL + 0.001;
    float pT = v_TexCoord.x;
    float pR = 1.0 + v_TexCoord.y;
    float pB = 2.0 + (1.0 - v_TexCoord.x);
    float pL = 3.0 + (1.0 - v_TexCoord.y);
    float perim = (pT * fT + pR * fR + pB * fB + pL * fL) / wSum;

    float lightPos = fract(u_Time * 0.5) * 4.0;
    float dist = abs(perim - lightPos);
    dist = min(dist, 4.0 - dist);

    float light = smoothstep(0.7, 0.0, dist);
    light = light * light;
    light *= onBorder;
    light *= texColor.a;

    // === INNER GLOW - constant soft glow inside the box ===
    // Use normalized edge distances directly (not multiplied by texColor.a)
    // so the glow appears even where the highlight image is transparent
    float edgeMin = min(min(dL / bX, dR / bX), min(dT / bY, dB / bY));
    float innerGlow = smoothstep(0.0, 8.0, edgeMin) * smoothstep(20.0, 8.0, edgeMin);
    innerGlow *= 0.08;

    // Combine: border light uses texColor.a for clean edges,
    // inner glow is independent of the texture alpha
    vec3 goldColor = vec3(0.9, 0.7, 0.3);
    vec3 finalColor = goldColor * (light + innerGlow);
    float finalAlpha = light * 0.9 * texColor.a + innerGlow;

    if (finalAlpha < 0.005)
        discard;

    gl_FragColor = vec4(finalColor, finalAlpha) * u_Color;
}
