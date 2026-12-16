// Lighting looks per place. `curse` runs 0 -> 1: golden morning -> amber dusk -> cursed night.
// Keys are blended linearly between the three stops, so the game can ease the curse in over a level.
import * as THREE from 'three';

export const LOOKS = {
  cubbon: [
    { // 0: golden morning greens
      sunColor: 0xffe2b4, sun: 3.4, sunElev: 30, sunAzim: 140,
      skyTop: 0x5d97d4, skyHorizon: 0xf6e2bd, skyBottom: 0xa8b48c, sunGlow: 0xfff0c8,
      fog: 0xe9dcbc, fogNear: 60, fogFar: 210,
      hemiSky: 0xfff0d2, hemiGround: 0x5b6b3c, hemi: 0.75, env: 0.4,
      exposure: 1.0, saturation: 1.1, tint: [1.03, 1.0, 0.93], vignette: 0.22,
      bloom: 0.25, lamps: 0.0, dust: 0.0, mist: 0.0,
    },
    { // 0.5: amber dusk, lamps come on
      sunColor: 0xffa060, sun: 3.0, sunElev: 15, sunAzim: 115,
      skyTop: 0x34406e, skyHorizon: 0xee9a63, skyBottom: 0x6a5a4a, sunGlow: 0xffb070,
      fog: 0xb98b72, fogNear: 45, fogFar: 160,
      hemiSky: 0xe0aa98, hemiGround: 0x4a4a32, hemi: 0.8, env: 0.3,
      exposure: 1.05, saturation: 0.95, tint: [1.05, 0.96, 0.95], vignette: 0.35,
      bloom: 0.55, lamps: 0.7, dust: 0.25, mist: 0.08,
    },
    { // 1: cursed night, grey-purple with Kylian's green and purple motes
      sunColor: 0xb7a9ff, sun: 1.4, sunElev: 38, sunAzim: 200,
      skyTop: 0x150f26, skyHorizon: 0x4a3c5e, skyBottom: 0x231d2c, sunGlow: 0x9c8cff,
      fog: 0x3b3550, fogNear: 25, fogFar: 110,
      hemiSky: 0x8676b0, hemiGround: 0x2a3329, hemi: 0.8, env: 0.2,
      exposure: 1.2, saturation: 0.62, tint: [0.95, 0.93, 1.1], vignette: 0.55,
      bloom: 0.75, lamps: 1.1, dust: 1.0, mist: 0.32,
    },
  ],
};

const mixColor = (a, b, t) => new THREE.Color(a).lerp(new THREE.Color(b), t);

export function lookAt(place, curse) {
  const stops = LOOKS[place];
  const x = Math.min(Math.max(curse, 0), 1) * (stops.length - 1);
  const i = Math.min(Math.floor(x), stops.length - 2), t = x - i;
  const a = stops[i], b = stops[i + 1], out = {};
  for (const k of Object.keys(a)) {
    if (typeof a[k] === 'number' && /^(sky|fog$|hemiSky|hemiGround|sunColor|sunGlow)/.test(k)) out[k] = mixColor(a[k], b[k], t);
    else if (Array.isArray(a[k])) out[k] = a[k].map((v, j) => v + (b[k][j] - v) * t);
    else out[k] = a[k] + (b[k] - a[k]) * t;
  }
  return out;
}

// Gradient sky dome with a sun glow; colours come from the look.
export function makeSky() {
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: {
      top: { value: new THREE.Color() }, horizon: { value: new THREE.Color() }, bottom: { value: new THREE.Color() },
      glow: { value: new THREE.Color() }, sunDir: { value: new THREE.Vector3(0, 1, 0) },
    },
    vertexShader: `varying vec3 vDir; void main(){ vDir = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); gl_Position.z = gl_Position.w; }`,
    fragmentShader: `uniform vec3 top, horizon, bottom, glow, sunDir; varying vec3 vDir;
      void main(){ float y = vDir.y;
        vec3 c = y > 0.0 ? mix(horizon, top, pow(smoothstep(0.0, 0.6, y), 0.6)) : mix(horizon, bottom, smoothstep(0.0, 0.25, -y));
        float s = max(dot(normalize(vDir), normalize(sunDir)), 0.0);
        c += glow * (pow(s, 900.0) * 6.0 + pow(s, 12.0) * 0.35 + pow(s, 3.0) * 0.12 * (1.0 - abs(y)));
        gl_FragColor = vec4(c, 1.0); }`,
  });
  const sky = new THREE.Mesh(new THREE.SphereGeometry(500, 32, 16), mat);
  sky.renderOrder = -1; sky.frustumCulled = false;
  return sky;
}

export const GradeShader = {
  uniforms: { tDiffuse: { value: null }, saturation: { value: 1 }, tint: { value: new THREE.Vector3(1, 1, 1) }, vignette: { value: 0.3 } },
  vertexShader: `varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }`,
  fragmentShader: `uniform sampler2D tDiffuse; uniform float saturation, vignette; uniform vec3 tint; varying vec2 vUv;
    void main(){ vec3 c = texture2D(tDiffuse, vUv).rgb;
      float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
      c = mix(vec3(l), c, saturation) * tint;
      c *= 1.0 - vignette * smoothstep(0.3, 0.85, distance(vUv, vec2(0.5)));
      gl_FragColor = vec4(c, 1.0); }`,
};

// Soft round sprite texture for lamp halos, ground light pools and curse motes.
export function softDot(size = 64) {
  const c = document.createElement('canvas'); c.width = c.height = size;
  const g = c.getContext('2d'), r = size / 2, grd = g.createRadialGradient(r, r, 0, r, r, r);
  grd.addColorStop(0, 'rgba(255,255,255,1)'); grd.addColorStop(0.35, 'rgba(255,255,255,0.45)'); grd.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = grd; g.fillRect(0, 0, size, size);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}
