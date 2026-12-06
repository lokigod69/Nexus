#include <metal_stdlib>
using namespace metal;

namespace {

inline float nxHash(float2 p) {
    float3 p3 = fract(float3(p.x, p.y, p.x) * 0.1031f);
    p3 += dot(p3, p3.yzx + 33.33f);
    return fract((p3.x + p3.y) * p3.z);
}

inline float nxVNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0f - 2.0f * f);
    float a = nxHash(i);
    float b = nxHash(i + float2(1.0f, 0.0f));
    float c = nxHash(i + float2(0.0f, 1.0f));
    float d = nxHash(i + float2(1.0f, 1.0f));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

inline float nxFbm(float2 p) {
    // Column-major 2x2 rotation matrix matching GLSL mat2(0.80, -0.60, 0.60, 0.80)
    const float2x2 rot = float2x2(float2(0.80f, -0.60f), float2(0.60f, 0.80f));
    float v = 0.0f;
    float a = 0.52f;
    for (int i = 0; i < 4; i++) {
        v += a * nxVNoise(p);
        p = (rot * p) * 2.03f + float2(1.7f, 9.2f);
        a *= 0.5f;
    }
    return v;
}

} // namespace

/// 120Hz SwiftUI Metal Liquid Acrylic Pour + Optical Birefringent Iridescence Shader.
/// 1:1 port of `src/components/studio/LiquidPourCanvas.tsx`:
///  - Multi-octave double domain-warped viscous fluid advection
///  - Birefringent thin-film RGB phase retardation `float3(0.88, 1.0, 1.14)`
///  - Finite-difference fluid gradient wet-gloss specular sheen & Fresnel catchlight
///  - Pointer/touch gravity swirl & expanding `pulse` capture wave ripple
///
/// `mode`: 0.0 = Liquid Prism (daylight pastel acrylic pour), 1.0 = Velvet Pour (midnight oil ribbons)
[[ stitchable ]] half4 liquidPour(
    float2 position,
    half4 currentColor,
    float2 size,
    float time,
    float2 pointer,
    float mode,
    float pulse
) {
    float safeW = max(size.x, 1.0f);
    float safeH = max(size.y, 1.0f);

    // Match WebGL2 bottom-left UV origin so ribbons flow identically across Web & iOS
    float2 uv = float2(position.x / safeW, 1.0f - (position.y / safeH));
    float aspect = safeW / safeH;
    float2 p = (uv - 0.5f) * float2(aspect, 1.0f);

    // Gentle organic drift + subtle touch gravity + expanding capture wave ripple
    float t = time * 0.11f;
    float2 mouse = (float2(pointer.x, 1.0f - pointer.y) - 0.5f) * float2(aspect, 1.0f);
    float mDist = length(p - mouse);
    float2 mousePull = (p - mouse) * exp(-mDist * 2.4f) * 0.16f;

    float rCenter = length(p);
    float clampedPulse = clamp(pulse, 0.0f, 1.0f);
    float ripple = sin(rCenter * 18.0f - (1.0f - clampedPulse) * 14.0f)
        * clampedPulse
        * exp(-rCenter * 1.8f)
        * 0.085f;

    // Preserve generous ribbon scale across tall portrait iPhones & landscape iPads
    float portraitBoost = mix(1.52f, 1.35f, smoothstep(0.55f, 1.15f, aspect));
    float2 coord = p * portraitBoost + mousePull + normalize(p + float2(0.0001f)) * ripple;

    // Double domain warp — authentic marbled liquid acrylic pour ribbons
    float2 q = float2(
        nxFbm(coord + float2(t * 0.70f, -t * 0.45f)),
        nxFbm(coord + float2(5.2f, 1.3f) + float2(-t * 0.55f, t * 0.62f))
    );
    float2 r = float2(
        nxFbm(coord + 2.35f * q + float2(1.7f, 9.2f) + 0.35f * float2(sin(t), cos(t * 0.8f))),
        nxFbm(coord + 2.35f * q + float2(8.3f, 2.8f) + 0.35f * float2(-cos(t * 0.9f), sin(t * 0.7f)))
    );
    float flow = nxFbm(coord + 2.15f * r);

    // Finite-difference fluid surface normal for real glossy wet-paint specular highlights
    const float eps = 0.015f;
    float flowX = nxFbm(coord + float2(eps, 0.0f) + 2.15f * r);
    float flowY = nxFbm(coord + float2(0.0f, eps) + 2.15f * r);
    float3 normal = normalize(float3((flow - flowX) * 5.2f, (flow - flowY) * 5.2f, 1.0f));
    float3 lightDir = normalize(float3(-0.45f, 0.65f, 0.85f));
    float spec = pow(max(dot(normal, lightDir), 0.0f), 22.0f);
    float fresnel = pow(1.0f - max(normal.z, 0.0f), 2.2f);

    // Optical birefringent thin-film RGB phase dispersion (vec3(0.88, 1.0, 1.14))
    float film = (flow * 2.4f + length(r) * 1.25f + q.x * 0.85f);
    float3 prismPhase = 0.5f + 0.5f * cos(
        6.28318f * (film * 0.42f + float3(0.00f, 0.28f, 0.58f)) * float3(0.88f, 1.0f, 1.14f)
    );

    // ---- Mode 0: LIQUID PRISM (Pastel Cyan, Lilac, Peach-Coral, Rose Quartz, Pearl Daylight) ----
    const float3 pearlBase  = float3(0.968f, 0.962f, 0.988f);
    const float3 glacier    = float3(0.56f, 0.93f, 0.98f);
    const float3 lilac      = float3(0.82f, 0.67f, 0.99f);
    const float3 peachCoral = float3(1.00f, 0.71f, 0.65f);
    const float3 roseQuartz = float3(0.99f, 0.60f, 0.83f);
    const float3 mintMist   = float3(0.66f, 0.96f, 0.86f);

    float3 dayPour = mix(pearlBase, glacier, smoothstep(0.20f, 0.66f, q.x));
    dayPour = mix(dayPour, lilac, smoothstep(0.28f, 0.76f, r.x) * 0.88f);
    dayPour = mix(dayPour, peachCoral, smoothstep(0.38f, 0.84f, r.y) * 0.78f);
    dayPour = mix(dayPour, roseQuartz, smoothstep(0.52f, 0.88f, flow) * 0.72f);
    dayPour = mix(dayPour, mintMist, smoothstep(0.18f, 0.52f, q.y) * 0.45f);
    dayPour = mix(dayPour, mix(float3(1.0f), prismPhase, 0.48f), fresnel * 0.36f);
    dayPour += float3(1.0f, 0.99f, 1.0f) * spec * 0.34f;
    // Subtle luminous pearl center + iridescent capture ripple shimmer
    float2 calmCoord = p * float2(0.75f, 0.95f);
    float centerCalm = exp(-dot(calmCoord, calmCoord) * 1.1f);
    dayPour = mix(dayPour, pearlBase * 0.99f, centerCalm * 0.20f);
    dayPour = mix(dayPour, prismPhase, clampedPulse * exp(-rCenter * 1.6f) * 0.22f);

    // ---- Mode 1: VELVET POUR (Midnight #05050A Oil-over-Water Glowing Pastel Ribbons) ----
    const float3 inkVoid    = float3(0.020f, 0.020f, 0.039f); // #05050A
    const float3 deepIndigo = float3(0.065f, 0.058f, 0.145f);
    const float3 neonAqua   = float3(0.32f, 0.92f, 0.98f);
    const float3 orchidGlow = float3(0.90f, 0.48f, 0.98f);
    const float3 coralGlow  = float3(1.00f, 0.56f, 0.52f);

    float ribbonA = smoothstep(0.46f, 0.78f, flow);
    float ribbonB = smoothstep(0.36f, 0.74f, r.x) * (1.0f - smoothstep(0.74f, 0.95f, r.x));
    float ribbonC = smoothstep(0.48f, 0.86f, q.y);

    float3 darkPour = mix(inkVoid, deepIndigo, smoothstep(0.15f, 0.75f, q.x));
    darkPour += neonAqua   * ribbonA * 0.44f;
    darkPour += orchidGlow * ribbonB * 0.50f;
    darkPour += coralGlow  * ribbonC * 0.32f;
    darkPour += prismPhase * fresnel * 0.46f;
    darkPour += float3(0.92f, 0.96f, 1.0f) * spec * 0.30f;
    darkPour += mix(neonAqua, orchidGlow, 0.5f) * clampedPulse * 0.20f;

    float3 col = mix(dayPour, darkPour, clamp(mode, 0.0f, 1.0f));

    // Ultra-fine optical dithering to eliminate 8-bit gradient banding
    col += (nxHash(position) - 0.5f) * (1.0f / 255.0f);

    return half4(half3(clamp(col, 0.0f, 1.0f)), 1.0h);
}
