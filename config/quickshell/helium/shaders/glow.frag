VARYING vec4 vColor;
VARYING float vFront;

void MAIN()
{
    // Fade the far side so the shape reads as 3D; output premultiplied for additive blending.
    float depth = mix(uBackFade, 1.0, smoothstep(-0.6, 0.6, vFront));
    float a = clamp(vColor.a * depth * uBright, 0.0, 1.0);
    FRAGCOLOR = vec4(vColor.rgb * uTint * a, a);
}
