uniform float u_Time;

vec4 sampleBase(vec2 uv) {
    if (u_XbrEnabled > 0.5)
        return xbrSampleAt(uv);
    return texture2D(u_Tex0, uv);
}

void main() {
    float distortion = sin(v_TexCoord.y * 50.0 + u_Time * 1.6) * 0.0015;
    vec2 heatUV = v_TexCoord + vec2(0.0, distortion);

    vec4 baseColor = sampleBase(heatUV);

    vec3 heatColor = vec3(1.0, 0.75, 0.4);  // cor quente
    float tintStrength = 0.15;

    vec3 finalColor = mix(baseColor.rgb, heatColor, tintStrength);

    gl_FragColor = vec4(finalColor, baseColor.a);
}
