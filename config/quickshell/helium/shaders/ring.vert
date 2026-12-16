VARYING vec4 vColor;
VARYING vec2 vGauge;

void MAIN()
{
    vColor = COLOR;
    vGauge = UV0;   // x = position around the ring from the top, clockwise 0..1; y = 0 inner (RAM), 1 outer (CPU)
    POSITION = MODELVIEWPROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
