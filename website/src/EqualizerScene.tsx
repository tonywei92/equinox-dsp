import { useMemo, useRef } from 'react'
import { Canvas, useFrame, useThree } from '@react-three/fiber'
import * as THREE from 'three'

export interface PresetCurve {
  name: string
  bands: number[]
  color: string
}

export interface SpatialEnvDemo {
  name: string
  rt60: string
  size: number
  color: string
  spread: number
}

export const HERO_PRESETS: PresetCurve[] = [
  { name: 'Electronic', bands: [5.0, 4.5, 2.0, -1.0, -1.5, 0.5, 1.5, 3.0, 4.0, 4.5], color: '#FF5A1F' },
  { name: 'Bass Boost', bands: [6.5, 5.5, 3.5, 1.5, 0.0, 0.0, 0.0, 0.5, 0.5, 0.0], color: '#F97316' },
  { name: 'Vocal', bands: [-2.0, -1.5, -0.5, 1.0, 2.5, 4.0, 3.5, 2.0, 0.5, -0.5], color: '#2DD4BF' },
  { name: 'Movie', bands: [4.5, 3.5, 1.5, 0.0, 1.0, 2.0, 2.5, 2.0, 1.5, 1.0], color: '#38BDF8' },
  { name: 'Flat', bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], color: '#94A3B8' }
]

export const SPATIAL_DEMOS: SpatialEnvDemo[] = [
  { name: 'Cathedral', rt60: '6.2s', size: 1.45, color: '#2DD4BF', spread: 1.5 },
  { name: 'Space', rt60: '10.5s', size: 1.75, color: '#818CF8', spread: 1.9 },
  { name: 'Concert Hall', rt60: '2.6s', size: 1.25, color: '#FF5A1F', spread: 1.3 },
  { name: 'Underwater', rt60: '2.8s', size: 1.15, color: '#06B6D4', spread: 1.1 },
  { name: 'Cave', rt60: '5.4s', size: 1.4, color: '#F59E0B', spread: 1.4 },
  { name: 'Studio', rt60: '0.38s', size: 0.72, color: '#E2E8F0', spread: 0.8 }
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
  uniform float uScroll;

  varying vec2 vUv;
  varying float vElevation;
  varying float vEdgeFade;

  // Sample smoothly across the 10 EQ bands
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
    float distCenter = length(pos.xy * vec2(0.16, 0.28));

    // Flowing harmonic wave shaped by the 10-band EQ curve
    float wave1 = sin(pos.x * 1.15 - uTime * 1.35 + pos.y * 0.65) * 0.28;
    float wave2 = cos(pos.x * 2.1 + uTime * 0.9 - pos.y * 1.1) * 0.14;
    float ripple = sin(distCenter * 9.0 - uTime * 2.1) * 0.22 * uSpatial * (0.25 + uScroll * 0.9);

    // Sculptural bell envelope along Y so front/back taper smoothly into darkness
    float yEnvelope = exp(-pow(pos.y * 0.42, 2.0));
    float elevation = (eqGain * 0.14 + wave1 + wave2) * yEnvelope + ripple * yEnvelope;

    pos.z += elevation;
    vElevation = elevation;

    // Smooth radial fade at edges so the wave floats seamlessly in space
    float xFade = smoothstep(0.0, 0.16, uv.x) * smoothstep(1.0, 0.84, uv.x);
    float yFade = smoothstep(0.0, 0.22, uv.y) * smoothstep(1.0, 0.78, uv.y);
    vEdgeFade = xFade * yFade;

    gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 1.0);
  }
`

const FRAGMENT_SHADER = /* glsl */ `
  uniform vec3 uColorA;
  uniform vec3 uColorB;
  uniform float uTime;

  varying vec2 vUv;
  varying float vElevation;
  varying float vEdgeFade;

  void main() {
    // Crisp luminous frequency contour lines along Y and elevation
    float gridY = abs(fract(vUv.y * 28.0 - 0.5) - 0.5) / fwidth(vUv.y * 28.0);
    float lineY = 1.0 - smoothstep(0.0, 1.35, gridY);

    float contour = abs(fract(vElevation * 4.5 - 0.5) - 0.5) / fwidth(vElevation * 4.5);
    float lineC = 1.0 - smoothstep(0.0, 1.5, contour);

    float glow = clamp(vElevation * 0.65 + 0.45, 0.0, 1.0);
    vec3 baseCol = mix(uColorB, uColorA, smoothstep(0.15, 0.85, vUv.x * 0.65 + glow * 0.55));

    // Dark velvet body + bright luminous frequency contours
    vec3 col = baseCol * (0.14 + glow * 0.32) + baseCol * (lineY * 0.85 + lineC * 0.45);
    float alpha = clamp((0.28 + lineY * 0.72 + lineC * 0.35) * vEdgeFade, 0.0, 1.0);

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

  const uniforms = useMemo(
    () => ({
      uTime: { value: 0 },
      uBands: { value: new Array(10).fill(0) },
      uSpatial: { value: 1.0 },
      uScroll: { value: 0.0 },
      uColorA: { value: new THREE.Color(preset.color) },
      uColorB: { value: new THREE.Color(spatial.color) }
    }),
    []
  )

  useFrame((state, delta) => {
    if (!matRef.current) return
    const dt = Math.min(0.05, delta)
    matRef.current.uniforms.uTime.value = state.clock.getElapsedTime()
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

    for (let i = 0; i < 10; i++) {
      currentBands.current[i] = THREE.MathUtils.lerp(
        currentBands.current[i],
        preset.bands[i] ?? 0,
        dt * 5.5
      )
    }
    matRef.current.uniforms.uBands.value = [...currentBands.current]

    currentColorA.current.lerp(targetColorA, dt * 4)
    currentColorB.current.lerp(targetColorB, dt * 4)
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
