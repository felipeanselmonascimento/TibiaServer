uniform float u_Time;
uniform sampler2D u_Tex1;
uniform vec2 u_WalkOffset;
uniform float u_CurrentOpacity;

void main() {
    vec4 baseColor;
    if (u_XbrEnabled > 0.5)
        baseColor = xbrSample();
    else
        baseColor = texture2D(u_Tex0, v_TexCoord);

    vec2 direction = vec2(-1.0, 0.0);
    float speed = 0.04;

    vec2 baseCoord = v_TexCoord + vec2(u_WalkOffset.x, u_WalkOffset.y) + (direction * u_Time * speed);

    vec2 fogUV1 = baseCoord;
    vec2 fogUV2 = baseCoord * 1.3 + vec2(0.33, 0.1);
    vec2 fogUV3 = baseCoord * 0.7 + vec2(0.66, -0.1);

    fogUV1.x = fract(fogUV1.x);
    fogUV2.x = fract(fogUV2.x);
    fogUV3.x = fract(fogUV3.x);

    vec4 fog1 = texture2D(u_Tex1, fogUV1);
    vec4 fog2 = texture2D(u_Tex1, fogUV2);
    vec4 fog3 = texture2D(u_Tex1, fogUV3);

    vec4 fogTexture = fog1;
    fogTexture.rgb = mix(fogTexture.rgb, fog2.rgb, fog2.a * 0.5);
    fogTexture.rgb = mix(fogTexture.rgb, fog3.rgb, fog3.a * 0.3);
    fogTexture.a = (fog1.a + fog2.a * 0.5 + fog3.a * 0.3) / 1.8;

    // Tint verde aplicado SOBRE a textura original, preservando sua forma
    vec3 gasColor = vec3(0.30, 0.90, 0.15);
    fogTexture.rgb = mix(fogTexture.rgb, fogTexture.rgb * gasColor, 0.85);

    // Pulso sutil
    float pulse = 1.0 + 0.06 * sin(u_Time * 1.8);
    float fogDensity = fogTexture.a * u_CurrentOpacity * pulse;

    vec3 finalColor = mix(baseColor.rgb, fogTexture.rgb, fogDensity);

    gl_FragColor = vec4(finalColor, baseColor.a);
}
