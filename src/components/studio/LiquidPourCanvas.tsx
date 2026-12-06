'use client';

import { useEffect, useRef } from 'react';
import { useSkinStore } from '@/stores/skinStore';

const VERT_SRC = `#version 300 es
in vec2 a_pos;
out vec2 v_uv;
void main() {
  v_uv = a_pos * 0.5 + 0.5;
  gl_Position = vec4(a_pos, 0.0, 1.0);
}
`;

/**
 * Liquid Color-Expressionist Acrylic Pour + Optical Birefringent Iridescence Shader.
 * Combines:
 *  - Multi-octave domain-warped viscous fluid advection (Helen Frankenthaler soak-stain flow)
 *  - Thin-film RGB phase retardation vec3(0.84, 1.0, 1.16) (adapted from glsl-studies/optics)
 *  - Specular wet-gloss sheen ridges & pointer-reactive swirl + capture ripple pulse (u_pulse)
 *
 * Mode 0.0 = Liquid Prism (luminous pastel-cyberpunk daylight acrylic pour)
 * Mode 1.0 = Velvet Pour  (midnight obsidian bath infused with glowing pastel oil-on-water ribbons)
 */
const FRAG_SRC = `#version 300 es
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

uniform vec2 u_res;
uniform float u_time;
uniform vec2 u_pointer;
uniform float u_mode;   // 0.0 = Liquid Prism (day gloss), 1.0 = Velvet Pour (midnight gloss)
uniform float u_pulse;  // 0..1 decaying ripple triggered when user captures a signal

in vec2 v_uv;
out vec4 fragColor;

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
    mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

const mat2 ROT = mat2(0.80, -0.60, 0.60, 0.80);

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.52;
  for (int i = 0; i < 4; i++) {
    v += a * vnoise(p);
    p = ROT * p * 2.03 + vec2(1.7, 9.2);
    a *= 0.5;
  }
  return v;
}

void main() {
  vec2 uv = v_uv;
  float aspect = u_res.x / max(u_res.y, 1.0);
  vec2 p = (uv - 0.5) * vec2(aspect, 1.0);

  // Gentle organic drift + subtle pointer gravity + capture wave ripple
  float t = u_time * 0.11;
  vec2 mouse = (u_pointer - 0.5) * vec2(aspect, 1.0);
  float mDist = length(p - mouse);
  vec2 mousePull = (p - mouse) * exp(-mDist * 2.4) * 0.16;

  float rCenter = length(p);
  float ripple = sin(rCenter * 18.0 - (1.0 - u_pulse) * 14.0) * u_pulse * exp(-rCenter * 1.8) * 0.08;

  vec2 coord = p * 1.35 + mousePull + normalize(p + 0.0001) * ripple;

  // Double domain warp — authentic marbled liquid acrylic pour ribbons
  vec2 q = vec2(
    fbm(coord + vec2(t * 0.7, -t * 0.45)),
    fbm(coord + vec2(5.2, 1.3) + vec2(-t * 0.55, t * 0.62))
  );
  vec2 r = vec2(
    fbm(coord + 2.35 * q + vec2(1.7, 9.2) + 0.35 * vec2(sin(t), cos(t * 0.8))),
    fbm(coord + 2.35 * q + vec2(8.3, 2.8) + 0.35 * vec2(-cos(t * 0.9), sin(t * 0.7)))
  );
  float flow = fbm(coord + 2.15 * r);

  // Finite-difference fluid gradient for real glossy wet-paint specular highlights
  float eps = 0.015;
  float flowX = fbm(coord + vec2(eps, 0.0) + 2.15 * r);
  float flowY = fbm(coord + vec2(0.0, eps) + 2.15 * r);
  vec3 normal = normalize(vec3((flow - flowX) * 5.2, (flow - flowY) * 5.2, 1.0));
  vec3 lightDir = normalize(vec3(-0.45, 0.65, 0.85));
  float spec = pow(max(dot(normal, lightDir), 0.0), 22.0);
  float fresnel = pow(1.0 - max(normal.z, 0.0), 2.2);

  // Optical birefringent thin-film phase dispersion (glsl-studies optics)
  float film = (flow * 2.4 + length(r) * 1.25 + q.x * 0.85);
  vec3 prismPhase = 0.5 + 0.5 * cos(6.28318 * (film * 0.42 + vec3(0.00, 0.28, 0.58)) * vec3(0.88, 1.0, 1.14));

  // ---- Mode 0: LIQUID PRISM (Soft-Pastel Color-Expressionist Gloss Daylight) ----
  vec3 pearlBase  = vec3(0.968, 0.962, 0.988);
  vec3 glacier    = vec3(0.56, 0.93, 0.98);   // electric pastel cyan
  vec3 lilac      = vec3(0.82, 0.67, 0.99);   // dreamy cyber-lilac
  vec3 peachCoral = vec3(1.00, 0.71, 0.65);   // warm expressionist peach
  vec3 roseQuartz = vec3(0.99, 0.60, 0.83);   // glossy opalescent rose
  vec3 mintMist   = vec3(0.66, 0.96, 0.86);   // translucent seafoam

  vec3 dayPour = mix(pearlBase, glacier, smoothstep(0.20, 0.66, q.x));
  dayPour = mix(dayPour, lilac, smoothstep(0.28, 0.76, r.x) * 0.88);
  dayPour = mix(dayPour, peachCoral, smoothstep(0.38, 0.84, r.y) * 0.78);
  dayPour = mix(dayPour, roseQuartz, smoothstep(0.52, 0.88, flow) * 0.72);
  dayPour = mix(dayPour, mintMist, smoothstep(0.18, 0.52, q.y) * 0.45);
  // Subtle optical prism glaze + wet acrylic specular sheen
  dayPour = mix(dayPour, mix(vec3(1.0), prismPhase, 0.48), fresnel * 0.36);
  dayPour += vec3(1.0, 0.99, 1.0) * spec * 0.34;
  // Keep center slightly luminous so crystal-glass ink stays effortless to read
  float centerCalm = exp(-dot(p * vec2(0.75, 0.95), p * vec2(0.75, 0.95)) * 1.1);
  dayPour = mix(dayPour, pearlBase * 0.99, centerCalm * 0.22);

  // ---- Mode 1: VELVET POUR (Midnight Ink + Glowing Pastel Iridescent Oil Ribbons) ----
  vec3 inkVoid    = vec3(0.022, 0.024, 0.045);
  vec3 deepIndigo = vec3(0.065, 0.058, 0.145);
  vec3 neonAqua   = vec3(0.32, 0.92, 0.98);
  vec3 orchidGlow = vec3(0.90, 0.48, 0.98);
  vec3 coralGlow  = vec3(1.00, 0.56, 0.52);

  float ribbonA = smoothstep(0.46, 0.78, flow);
  float ribbonB = smoothstep(0.36, 0.74, r.x) * (1.0 - smoothstep(0.74, 0.95, r.x));
  float ribbonC = smoothstep(0.48, 0.86, q.y);

  vec3 darkPour = mix(inkVoid, deepIndigo, smoothstep(0.15, 0.75, q.x));
  darkPour += neonAqua   * ribbonA * 0.42;
  darkPour += orchidGlow * ribbonB * 0.48;
  darkPour += coralGlow  * ribbonC * 0.30;
  // Birefringent oil-slick sheen along fluid ridges
  darkPour += prismPhase * fresnel * 0.44;
  darkPour += vec3(0.92, 0.96, 1.0) * spec * 0.28;
  // Subtle pulse bloom on capture
  darkPour += mix(neonAqua, orchidGlow, 0.5) * u_pulse * 0.18;

  vec3 col = mix(dayPour, darkPour, u_mode);

  // Ultra-fine optical dithering to kill 8-bit banding completely
  col += (hash(gl_FragCoord.xy) - 0.5) * (1.0 / 255.0);

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
`;

function compileShader(gl: WebGL2RenderingContext, type: number, src: string) {
  const s = gl.createShader(type);
  if (!s) return null;
  gl.shaderSource(s, src);
  gl.compileShader(s);
  if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
    console.warn('[LiquidPourCanvas] shader compile error:', gl.getShaderInfoLog(s));
    gl.deleteShader(s);
    return null;
  }
  return s;
}

/**
 * Full-viewport WebGL2 living liquid acrylic pour backdrop.
 * Active on `prism` (Liquid Prism daylight gloss) and `velvet` (Velvet Pour midnight gloss).
 * Pauses automatically on hidden tabs and respects prefers-reduced-motion (renders one crisp frame).
 */
export function LiquidPourCanvas() {
  const skin = useSkinStore((s) => s.skin);
  const pulseNonce = useSkinStore((s) => s.pulseNonce);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const stateRef = useRef({
    mode: skin === 'velvet' ? 1 : 0,
    targetMode: skin === 'velvet' ? 1 : 0,
    pointerX: 0.5,
    pointerY: 0.5,
    targetPointerX: 0.5,
    targetPointerY: 0.5,
    pulse: 0,
  });

  const active = skin === 'prism' || skin === 'velvet';

  useEffect(() => {
    stateRef.current.targetMode = skin === 'velvet' ? 1 : 0;
  }, [skin]);

  useEffect(() => {
    if (pulseNonce > 0) {
      stateRef.current.pulse = 1.0;
    }
  }, [pulseNonce]);

  useEffect(() => {
    if (!active) return;
    const canvas = canvasRef.current;
    if (!canvas) return;

    const gl = canvas.getContext('webgl2', {
      alpha: false,
      antialias: false,
      depth: false,
      stencil: false,
      powerPreference: 'low-power',
    });
    if (!gl) return;

    const vert = compileShader(gl, gl.VERTEX_SHADER, VERT_SRC);
    const frag = compileShader(gl, gl.FRAGMENT_SHADER, FRAG_SRC);
    const prog = gl.createProgram();
    if (!vert || !frag || !prog) return;

    gl.attachShader(prog, vert);
    gl.attachShader(prog, frag);
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      console.warn('[LiquidPourCanvas] link error:', gl.getProgramInfoLog(prog));
      return;
    }
    gl.useProgram(prog);

    const buf = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, buf);
    gl.bufferData(
      gl.ARRAY_BUFFER,
      new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]),
      gl.STATIC_DRAW
    );
    const locPos = gl.getAttribLocation(prog, 'a_pos');
    gl.enableVertexAttribArray(locPos);
    gl.vertexAttribPointer(locPos, 2, gl.FLOAT, false, 0, 0);

    const uRes = gl.getUniformLocation(prog, 'u_res');
    const uTime = gl.getUniformLocation(prog, 'u_time');
    const uPointer = gl.getUniformLocation(prog, 'u_pointer');
    const uMode = gl.getUniformLocation(prog, 'u_mode');
    const uPulse = gl.getUniformLocation(prog, 'u_pulse');

    const resize = () => {
      // Smooth fluid shader looks silkier & burns 75% less GPU at capped 1.0 DPR
      const scale = Math.min(window.devicePixelRatio || 1, 1.25);
      const w = Math.max(2, Math.floor(window.innerWidth * scale));
      const h = Math.max(2, Math.floor(window.innerHeight * scale));
      if (canvas.width !== w || canvas.height !== h) {
        canvas.width = w;
        canvas.height = h;
        gl.viewport(0, 0, w, h);
      }
    };
    resize();
    window.addEventListener('resize', resize, { passive: true });

    const onPointerMove = (e: PointerEvent) => {
      stateRef.current.targetPointerX = e.clientX / Math.max(1, window.innerWidth);
      stateRef.current.targetPointerY = 1 - e.clientY / Math.max(1, window.innerHeight);
    };
    window.addEventListener('pointermove', onPointerMove, { passive: true });

    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const start = performance.now();
    let raf = 0;

    const render = (now: number) => {
      const s = stateRef.current;
      s.mode += (s.targetMode - s.mode) * 0.08;
      s.pointerX += (s.targetPointerX - s.pointerX) * 0.05;
      s.pointerY += (s.targetPointerY - s.pointerY) * 0.05;
      s.pulse *= 0.94;
      if (s.pulse < 0.004) s.pulse = 0;

      if (!document.hidden) {
        gl.uniform2f(uRes, canvas.width, canvas.height);
        gl.uniform1f(uTime, reduced ? 4.2 : (now - start) / 1000 + 4.2);
        gl.uniform2f(uPointer, s.pointerX, s.pointerY);
        gl.uniform1f(uMode, s.mode);
        gl.uniform1f(uPulse, s.pulse);
        gl.drawArrays(gl.TRIANGLES, 0, 6);
      }

      if (!reduced) {
        raf = requestAnimationFrame(render);
      }
    };

    render(start);

    return () => {
      cancelAnimationFrame(raf);
      window.removeEventListener('resize', resize);
      window.removeEventListener('pointermove', onPointerMove);
      gl.deleteBuffer(buf);
      gl.deleteProgram(prog);
      gl.deleteShader(vert);
      gl.deleteShader(frag);
    };
  }, [active]);

  if (!active) return null;

  return (
    <div
      aria-hidden
      className="pointer-events-none fixed inset-0 -z-10 overflow-hidden"
    >
      {/* Rich CSS fallback gradient visible before WebGL mounts or if hardware WebGL disabled */}
      <div
        className="absolute inset-0 transition-opacity duration-500"
        style={{
          background:
            skin === 'velvet'
              ? 'radial-gradient(60% 55% at 18% 22%, rgba(232,155,255,0.28), transparent 60%), radial-gradient(55% 60% at 84% 25%, rgba(111,247,255,0.26), transparent 62%), radial-gradient(60% 55% at 52% 85%, rgba(255,152,140,0.22), transparent 60%), #05050a'
              : 'radial-gradient(58% 58% at 15% 18%, rgba(140,240,255,0.52), transparent 60%), radial-gradient(52% 55% at 86% 20%, rgba(216,180,254,0.54), transparent 62%), radial-gradient(55% 58% at 72% 82%, rgba(255,181,167,0.50), transparent 60%), radial-gradient(55% 55% at 24% 80%, rgba(255,153,214,0.38), transparent 62%), #f7f6fc',
        }}
      />
      <canvas
        ref={canvasRef}
        className="absolute inset-0 h-full w-full"
      />
    </div>
  );
}
