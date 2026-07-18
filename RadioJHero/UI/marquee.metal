#include <metal_stdlib>
using namespace metal;

[[ stitchable ]] float2 marquee(float2 position, float time, float phase) {
    float x = fmod(position.x + time * 50, phase);

    if (x < 0) {
        x += phase;
    }

    return float2(x, position.y);
}
