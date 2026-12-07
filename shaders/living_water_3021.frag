#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uOrigin;
uniform vec2 uSize;
uniform vec2 uWorldOffset;
uniform vec2 uWorldSpan;
uniform float uTime;
uniform float uWindX;
uniform float uIsOval;
uniform float uCenterWorldX;

uniform sampler2D uBedTex;

out vec4 fragColor;

// fp16/highp-safe hash (Dave Hoskins): never multiplies by large constants so it cannot overflow fp16 at y > 210!
float hash21(vec2 p) {
  p = fract(p * vec2(0.1031, 0.1030));
  p += dot(p, p.yx + 33.33);
  return fract((p.x + p.y) * p.x);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
    mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

// Fast organic noise-warped interference Voronoi-like caustics (O(1) GPU cost)
float causticsPattern(vec2 uv, float t) {
  float warp = valueNoise(uv * 0.26 + vec2(t * 0.08, -t * 0.14)) * 2.4;
  vec2 p1 = uv * 0.38 + vec2(t * 0.16 + warp * 0.35, -t * 0.48 + warp * 0.25);
  vec2 p2 = uv * 0.53 + vec2(-t * 0.21 - warp * 0.28, -t * 0.34 + warp * 0.30);
  float w1 = sin(p1.x * 2.9 + cos(p1.y * 2.6 + t * 0.85) + warp);
  float w2 = cos(p2.y * 3.2 - sin(p2.x * 2.5 - t * 1.05) - warp * 0.7);
  float c = 1.0 - abs(w1 + w2) * 0.5;
  return pow(clamp(c, 0.0, 1.0), 4.6);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 localUv = (frag - uOrigin) / max(uSize, vec2(1.0));
  vec2 worldCell = uWorldOffset + localUv * uWorldSpan;

  // Organic bathymetry mask: 0 at rocky shore, 1 in deep abyssal center
  float depth = 0.0;
  float bridgeWake = 0.0;

  if (uIsOval > 0.5) {
    // Highland lateral crystal lake
    vec2 centered = (localUv - vec2(0.5)) * 2.0;
    float edgeNoise = (valueNoise(worldCell * 0.32) - 0.5) * 0.18;
    float dist = length(centered) + edgeNoise;
    depth = clamp(1.0 - dist, 0.0, 1.0);
  } else {
    // Continuous Great Hydro-Canyon meandering around x = uCenterWorldX (256.0)
    float meander = sin((worldCell.y - 168.0) * 0.048) * 2.8 +
                    cos((worldCell.y - 84.0) * 0.095) * 1.15;
    // Widen slightly into crystal lagoon bowls between the 5 bridges
    float bowl = 0.0;
    bowl += exp(-pow((worldCell.y - 74.0) / 14.0, 2.0)) * 3.8;
    bowl += exp(-pow((worldCell.y - 134.0) / 14.0, 2.0)) * 3.8;
    bowl += exp(-pow((worldCell.y - 202.0) / 14.0, 2.0)) * 3.8;
    bowl += exp(-pow((worldCell.y - 262.0) / 14.0, 2.0)) * 3.8;
    float halfWidth = 8.4 + bowl + (valueNoise(worldCell * 0.25) - 0.5) * 2.4;

    float dx = abs(worldCell.x - (uCenterWorldX + meander));
    // Fade canyon gracefully near extreme polar edges (y < 8 or y > 328)
    float polarFade = smoothstep(2.0, 16.0, worldCell.y) * smoothstep(334.0, 320.0, worldCell.y);
    depth = clamp(1.0 - dx / max(halfWidth, 1.0), 0.0, 1.0) * polarFade;

    // Bridge pillar wakes immediately downstream of the 5 symmetric bridges
    // (44, 104, 168, 232, 292)
    float dyBridge = min(
      min(abs(worldCell.y - 44.0), abs(worldCell.y - 104.0)),
      min(abs(worldCell.y - 168.0), min(abs(worldCell.y - 232.0), abs(worldCell.y - 292.0)))
    );
    float pillarX = abs(abs(worldCell.x - (uCenterWorldX + meander)) - 4.2);
    if (dyBridge < 9.5 && pillarX < 2.6) {
      bridgeWake = (1.0 - dyBridge / 9.5) * (1.0 - pillarX / 2.6);
    }
  }

  if (depth <= 0.01) {
    fragColor = vec4(0.0);
    return;
  }

  // Dual crossed directional waves flowing north -> south + subtle wind drift
  vec2 flow = vec2(uWindX * 0.08, 0.58);
  vec2 waveUv1 = worldCell * 0.14 + vec2(uTime * 0.10, -uTime * 0.34);
  vec2 waveUv2 = worldCell * 0.22 + vec2(-uTime * 0.14 + uWindX * 0.05, -uTime * 0.22);
  float wA = valueNoise(waveUv1);
  float wB = valueNoise(waveUv2);
  vec2 refractOff = vec2(wA - 0.5, wB - 0.5) * (0.045 + 0.03 * depth);

  // Sample seamless riverbed pebbles & sand with animated UV refraction
  vec2 bedUv = fract(worldCell * 0.085 + refractOff);
  vec3 bedCol = texture(uBedTex, bedUv).rgb;

  // Realistic bathymetric depth absorption: crystal shallow turquoise -> deep abyssal teal-sapphire
  vec3 shallowCol = mix(bedCol * vec3(0.68, 0.96, 1.02), vec3(0.10, 0.66, 0.78), 0.42);
  vec3 midWater = vec3(0.04, 0.42, 0.62);
  vec3 abyssCol = vec3(0.015, 0.16, 0.30);

  vec3 waterCol = mix(shallowCol, midWater, smoothstep(0.06, 0.48, depth));
  waterCol = mix(waterCol, abyssCol, smoothstep(0.42, 0.92, depth));

  // Dynamic Voronoi/interference caustics strongest in shallow-to-mid depths
  float caust = causticsPattern(worldCell + flow * uTime * 1.4, uTime);
  waterCol += vec3(0.32, 0.88, 0.98) * caust * (1.0 - depth * 0.58) * 0.44;

  // Submerged TerraVein cyan/emerald energy current undulating in the canyon center
  if (uIsOval < 0.5) {
    float veinWave = sin(worldCell.y * 0.16 - uTime * 1.8) * 1.4;
    float veinDist = abs(worldCell.x - (uCenterWorldX + veinWave));
    float veinGlow = exp(-veinDist * 0.65) * smoothstep(0.35, 0.75, depth);
    float pulse = 0.68 + 0.32 * sin(uTime * 2.6 - worldCell.y * 0.12);
    waterCol += mix(vec3(0.0, 0.88, 1.0), vec3(0.08, 0.92, 0.62), 0.5 + 0.5 * sin(worldCell.y * 0.07)) *
                veinGlow * 0.38 * pulse;
  }

  // Solar Fresnel specular glints on wave crests aligned with wind
  float crest = smoothstep(0.66, 0.92, (wA + wB) * 0.5 + 0.12 * sin(worldCell.y * 0.9 - uTime * 2.8 + uWindX));
  waterCol += vec3(0.88, 0.98, 1.0) * crest * (0.28 + 0.36 * depth);

  // Animated organic shoreline foam & bridge-pillar wakes
  float foamNoise = valueNoise(worldCell * 0.65 + vec2(uTime * 0.25, -uTime * 0.75));
  float shoreBand = smoothstep(0.01, 0.07, depth) * (1.0 - smoothstep(0.08, 0.22, depth));
  float foamWave = smoothstep(0.32, 0.72, foamNoise + 0.22 * sin(uTime * 2.4 - depth * 28.0));
  float foam = clamp(shoreBand * foamWave * 0.88 + bridgeWake * (0.55 + 0.45 * foamNoise), 0.0, 1.0);
  waterCol = mix(waterCol, vec3(0.86, 0.97, 1.0), foam * 0.82);

  // Soft shoreline alpha feathering (lets shore rocks show cleanly under shallow rim)
  float alpha = smoothstep(0.01, 0.14, depth);
  alpha = clamp(alpha + foam * 0.35, 0.0, 0.96);
  fragColor = vec4(waterCol * alpha, alpha);
}
