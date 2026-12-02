import { useEffect, useMemo, useRef } from 'react'
import { Canvas, useFrame, useThree } from '@react-three/fiber'
import * as THREE from 'three'

export interface PresetCurve {
  name: string
  bands: number[]
  color: string
  speed: number
  energy: number
}

export interface SpatialEnvDemo {
  name: string
  rt60: string
  size: number
  color: string
  spread: number
  rippleFreq: number
}

export const HERO_PRESETS: PresetCurve[] = [
  { name: 'Electronic', bands: [6.0, 5.5, 2.0, -1.5, -2.0, 0.5, 2.0, 4.0, 5.5, 6.0], color: '#FF5A1F', speed: 2.1, energy: 1.35 },
  { name: 'Bass Boost', bands: [9.0, 8.0, 5.0, 1.5, -0.5, -0.5, 0.0, 0.5, 0.5, 0.0], color: '#F97316', speed: 1.15, energy: 1.55 },
  { name: 'Vocal', bands: [-2.5, -2.0, -0.5, 1.5, 4.5, 6.5, 5.5, 3.0, 0.5, -1.0], color: '#2DD4BF', speed: 1.0, energy: 0.95 },
  { name: 'Movie', bands: [6.5, 5.0, 2.0, 0.0, 1.5, 3.0, 4.0, 3.0, 2.0, 1.0], color: '#38BDF8', speed: 1.3, energy: 1.25 },
  { name: 'Flat', bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], color: '#94A3B8', speed: 0.65, energy: 0.25 }
]

export const SPATIAL_DEMOS: SpatialEnvDemo[] = [
  { name: 'Cathedral', rt60: '6.2s', size: 1.65, color: '#2DD4BF', spread: 1.6, rippleFreq: 7.5 },
  { name: 'Space', rt60: '10.5s', size: 2.1, color: '#818CF8', spread: 2.2, rippleFreq: 4.5 },
  { name: 'Concert Hall', rt60: '2.6s', size: 1.3, color: '#FF5A1F', spread: 1.35, rippleFreq: 9.0 },
  { name: 'Underwater', rt60: '2.8s', size: 1.5, color: '#06B6D4', spread: 1.4, rippleFreq: 5.5 },
  { name: 'Cave', rt60: '5.4s', size: 1.75, color: '#F59E0B', spread: 1.7, rippleFreq: 12.0 },
  { name: 'Studio', rt60: '0.38s', size: 0.35, color: '#E2E8F0', spread: 0.5, rippleFreq: 14.0 }
]

interface SceneProps {
  preset: PresetCurve
  spatial: SpatialEnvDemo
  scrollProgress: number
}

const VERTEX_SHADER = /* glsl */ `
  uniform float uTime;
  uniform float uBands[10];
  uniform float uSpatial;
  uniform float uRippleFreq;
  uniform float uEnergy;
  uniform float uPulse;
  uniform float uScroll;
  uniform vec2 uMouse;
  uniform float uMouseVel;

  varying vec2 vUv;
  varying float vElevation;
  varying float vEdgeFade;
  varying float vMouseGlow;

  float sampleEQ(float xNorm) {
    float pos = clamp(xNorm, 0.0, 1.0) * 9.0;
    int i0 = int(floor(pos));
    int i1 = min(9, i0 + 1);
    float f = smoothstep(0.0, 1.0, fract(pos));
    float b0 = 0.0;
    float b1 = 0.0;
    for (int i = 0; i < 10; i++) {
      if (i == i0) b0 = uBands[i];
      if (i == i1) b1 = uBands[i];
    }
    return mix(b0, b1, f);
  }

  void main() {
    vUv = uv;
    vec3 pos = position;

    float eqGain = sampleEQ(uv.x);
    float distCenter = length(pos.xy * vec2(0.15, 0.26));

    // Expressive EQ-sculpted waves
    float wave1 = sin(pos.x * 1.25 - uTime * 1.4 + pos.y * 0.7) * 0.34 * uEnergy;
    float wave2 = cos(pos.x * 2.4 + uTime * 0.95 - pos.y * 1.15) * 0.18 * uEnergy;

    // Spatial acoustic chamber ripples
    float ripple = sin(distCenter * uRippleFreq - uTime * 2.2) * 0.36 * uSpatial * (0.35 + uScroll * 0.85);

    // Tactile impulse shockwave when switching presets or spaces
    float shock = sin(distCenter * 14.0 - (1.0 - uPulse) * 10.0) * 0.45 * uPulse;

    // Interactive mouse acoustic wake & magnetic lift
    vec2 mouseUV = uMouse * 0.5 + 0.5;
    float dMouse = length((uv - mouseUV) * vec2(1.8, 1.0));
    float mouseLift = exp(-dMouse * dMouse * 10.0) * (0.38 + uMouseVel * 0.55);
    float mouseRipple = sin(dMouse * 22.0 - uTime * 4.5) * exp(-dMouse * 4.2) * (0.12 + uMouseVel * 0.22);
    vMouseGlow = exp(-dMouse * dMouse * 14.0) * (0.35 + uMouseVel * 0.85);

    float yEnvelope = exp(-pow(pos.y * 0.40, 2.0));
    float elevation = (eqGain * 0.30 + wave1 + wave2) * yEnvelope + (ripple + shock + mouseLift + mouseRipple) * yEnvelope;

    pos.z += elevation;
    vElevation = elevation;

    float xFade = smoothstep(0.0, 0.14, uv.x) * smoothstep(1.0, 0.86, uv.x);
    float yFade = smoothstep(0.0, 0.20, uv.y) * smoothstep(1.0, 0.80, uv.y);
    vEdgeFade = xFade * yFade;

    gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 1.0);
  }
`

const FRAGMENT_SHADER = /* glsl */ `
  uniform vec3 uColorA;
  uniform vec3 uColorB;
  uniform float uPulse;

  varying vec2 vUv;
  varying float vElevation;
  varying float vEdgeFade;
  varying float vMouseGlow;

  void main() {
    float gridY = abs(fract(vUv.y * 28.0 - 0.5) - 0.5) / fwidth(vUv.y * 28.0);
    float lineY = 1.0 - smoothstep(0.0, 1.35, gridY);

    float contour = abs(fract(vElevation * 3.8 - 0.5) - 0.5) / fwidth(vElevation * 3.8);
    float lineC = 1.0 - smoothstep(0.0, 1.45, contour);

    float glow = clamp(vElevation * 0.45 + 0.48, 0.0, 1.0);
    vec3 baseCol = mix(uColorB, uColorA, smoothstep(0.1, 0.9, vUv.x * 0.55 + glow * 0.65));

    float flash = 1.0 + uPulse * 0.55 + vMouseGlow * 0.9;
    vec3 col = (baseCol * (0.14 + glow * 0.36) + baseCol * (lineY * 0.9 + lineC * 0.55)) * flash;
    float alpha = clamp((0.26 + lineY * 0.74 + lineC * 0.4 + vMouseGlow * 0.25) * vEdgeFade, 0.0, 1.0);

    gl_FragColor = vec4(col, alpha);
  }
`

function CameraChoreographer({ scrollProgress }: { scrollProgress: number }) {
  const { camera } = useThree()
  const targetPos = useMemo(() => new THREE.Vector3(), [])
  const targetLook = useMemo(() => new THREE.Vector3(), [])

  useFrame((state, delta) => {
    const p = Math.max(0, Math.min(1, scrollProgress))
    const mx = state.pointer.x * 0.4
    const my = state.pointer.y * 0.25

    if (p < 0.5) {
      const t = p / 0.5
      const ease = t * t * (3 - 2 * t)
      targetPos.set(
        THREE.MathUtils.lerp(0.0, 2.8, ease) + mx,
        THREE.MathUtils.lerp(-2.8, -1.6, ease) + my,
        THREE.MathUtils.lerp(5.4, 4.4, ease)
      )
      targetLook.set(0, THREE.MathUtils.lerp(0.2, 0.0, ease), 0)
    } else {
      const t = (p - 0.5) / 0.5
      const ease = t * t * (3 - 2 * t)
      targetPos.set(
        THREE.MathUtils.lerp(2.8, -2.2, ease) + mx,
        THREE.MathUtils.lerp(-1.6, -3.4, ease) + my,
        THREE.MathUtils.lerp(4.4, 5.8, ease)
      )
      targetLook.set(0, 0, 0)
    }

    camera.position.lerp(targetPos, Math.min(1, delta * 3.8))
    camera.lookAt(targetLook)
  })

  return null
}

function HarmonicWaveMesh({ preset, spatial, scrollProgress }: SceneProps) {
  const matRef = useRef<THREE.ShaderMaterial>(null)
  const currentBands = useRef<number[]>(new Array(10).fill(0))
  const currentColorA = useRef(new THREE.Color(preset.color))
  const currentColorB = useRef(new THREE.Color(spatial.color))
  const targetColorA = useMemo(() => new THREE.Color(preset.color), [preset.color])
  const targetColorB = useMemo(() => new THREE.Color(spatial.color), [spatial.color])
  const timeRef = useRef(0)
  const pulseRef = useRef(0)
  const targetMouse = useRef(new THREE.Vector2(0, 0))
  const smoothMouse = useRef(new THREE.Vector2(0, 0))
  const mouseVel = useRef(0)

  useEffect(() => {
    const onMove = (e: PointerEvent) => {
      const nx = (e.clientX / window.innerWidth) * 2 - 1
      const ny = -(e.clientY / window.innerHeight) * 2 + 1
      const dx = nx - targetMouse.current.x
      const dy = ny - targetMouse.current.y
      mouseVel.current = Math.min(1.5, mouseVel.current + Math.hypot(dx, dy) * 3.2)
      targetMouse.current.set(nx, ny)
    }
    window.addEventListener('pointermove', onMove, { passive: true })
    return () => window.removeEventListener('pointermove', onMove)
  }, [])

  // Trigger tactile shockwave whenever preset or spatial environment changes
  useEffect(() => {
    pulseRef.current = 1.0
  }, [preset.name, spatial.name])

  const uniforms = useMemo(
    () => ({
      uTime: { value: 0 },
      uBands: { value: new Array(10).fill(0) },
      uSpatial: { value: 1.0 },
      uRippleFreq: { value: 7.5 },
      uEnergy: { value: 1.0 },
      uPulse: { value: 0.0 },
      uScroll: { value: 0.0 },
      uMouse: { value: new THREE.Vector2(0, 0) },
      uMouseVel: { value: 0.0 },
      uColorA: { value: new THREE.Color(preset.color) },
      uColorB: { value: new THREE.Color(spatial.color) }
    }),
    []
  )

  useFrame((_, delta) => {
    if (!matRef.current) return
    const dt = Math.min(0.05, delta)

    timeRef.current += dt * preset.speed
    pulseRef.current = Math.max(0, pulseRef.current - dt * 2.2)
    smoothMouse.current.lerp(targetMouse.current, Math.min(1, dt * 8.0))
    mouseVel.current = Math.max(0, mouseVel.current - dt * 2.6)

    matRef.current.uniforms.uTime.value = timeRef.current
    matRef.current.uniforms.uPulse.value = pulseRef.current
    matRef.current.uniforms.uMouse.value.copy(smoothMouse.current)
    matRef.current.uniforms.uMouseVel.value = mouseVel.current
    matRef.current.uniforms.uScroll.value = THREE.MathUtils.lerp(
      matRef.current.uniforms.uScroll.value,
      scrollProgress,
      dt * 4
    )
    matRef.current.uniforms.uSpatial.value = THREE.MathUtils.lerp(
      matRef.current.uniforms.uSpatial.value,
      spatial.size,
      dt * 3.5
    )
    matRef.current.uniforms.uRippleFreq.value = THREE.MathUtils.lerp(
      matRef.current.uniforms.uRippleFreq.value,
      spatial.rippleFreq,
      dt * 3.5
    )
    matRef.current.uniforms.uEnergy.value = THREE.MathUtils.lerp(
      matRef.current.uniforms.uEnergy.value,
      preset.energy,
      dt * 4.0
    )

    for (let i = 0; i < 10; i++) {
      currentBands.current[i] = THREE.MathUtils.lerp(
        currentBands.current[i],
        preset.bands[i] ?? 0,
        dt * 6.5
      )
    }
    matRef.current.uniforms.uBands.value = [...currentBands.current]

    currentColorA.current.lerp(targetColorA, dt * 4.5)
    currentColorB.current.lerp(targetColorB, dt * 4.5)
    matRef.current.uniforms.uColorA.value.copy(currentColorA.current)
    matRef.current.uniforms.uColorB.value.copy(currentColorB.current)
  })

  return (
    <mesh rotation={[-0.25, 0, 0]} position={[0, 0.25, 0]}>
      <planeGeometry args={[15, 7.5, 128, 48]} />
      <shaderMaterial
        ref={matRef}
        vertexShader={VERTEX_SHADER}
        fragmentShader={FRAGMENT_SHADER}
        uniforms={uniforms}
        transparent
        depthWrite={false}
        side={THREE.DoubleSide}
      />
    </mesh>
  )
}

export function EqualizerScene({ preset, spatial, scrollProgress }: SceneProps) {
  return (
    <Canvas
      camera={{ position: [0, -2.8, 5.4], fov: 42 }}
      dpr={[1, 1.5]}
      gl={{ antialias: true, alpha: true, powerPreference: 'high-performance' }}
    >
      <CameraChoreographer scrollProgress={scrollProgress} />
      <HarmonicWaveMesh preset={preset} spatial={spatial} scrollProgress={scrollProgress} />
    </Canvas>
  )
}
