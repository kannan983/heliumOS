VARYING vec4 vColor;
VARYING vec2 vGauge;

void MAIN()
{
    // Gauge: segments up to the value are lit, the rest stay faint.
    // uGauges = 0 shows the plain decorative ring (random brightness only).
    float value = vGauge.y < 0.5 ? uInner : uOuter;
    float u = vGauge.y < 0.5 ? fract(vGauge.x + 0.5) : vGauge.x;   // inner (RAM) starts at the bottom, outer (CPU) at the top
    float lit = uGauges > 0.5 ? step(u, value) : 1.0;
    float a = clamp(vColor.a * uBright * mix(0.18, 1.6, lit), 0.0, 1.0);
    vec3 c = mix(vColor.rgb, uHot.rgb, lit * uGauges * smoothstep(0.75, 0.95, value));  // warm when high
    FRAGCOLOR = vec4(c * a, a);
}
