VARYING vec4 vColor;
VARYING float vFront;

// 16 sound bands (0..1): uBandsL0/1 = left speaker low..high, uBandsR0/1 = right
float bandAt(float i, vec4 lo, vec4 hi) {
    float v0 = i < 4.0 ? lo[int(i)] : hi[int(i) - 4];
    float j = min(i + 1.0, 7.0);
    float v1 = j < 4.0 ? lo[int(j)] : hi[int(j) - 4];
    return mix(v0, v1, fract(i));
}

void MAIN()
{
    // Radial wave: bends rings/particles into an organic, slowly moving outline.
    float a = atan(VERTEX.y, VERTEX.x);
    float w = sin(a * 3.0 + uTime * 0.9) * 0.6 + sin(a * 5.0 - uTime * 1.3 + VERTEX.z * 8.0) * 0.4;
    VERTEX.xy *= 1.0 + uWave * w;

    // Sound ring: left half follows the left speaker, right half the right one;
    // bass at the bottom, highs at the top. Pushes particles outward and brightens them.
    float band = 0.0;
    if (uReact > 0.0) {
        // angle on screen, not on the spinning ring, so bass stays at the bottom
        vec2 sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
        float sa = atan(sp.y, sp.x);
        float idx = (sin(sa) + 1.0) * 0.5 * 7.0;           // bottom 0 .. top 7
        band = sp.x < 0.0 ? bandAt(idx, uBandsL0, uBandsL1) : bandAt(idx, uBandsR0, uBandsR1);
        VERTEX.xy *= 1.0 + uReact * band;
    }

    vColor = COLOR * vec4(1.0, 1.0, 1.0, 1.0 + band * 2.0);
    vFront = normalize((MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz).z;
    POINT_SIZE = uPointSize * (1.0 + band);
    POSITION = MODELVIEWPROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
