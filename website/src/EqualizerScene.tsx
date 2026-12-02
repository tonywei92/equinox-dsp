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

function CameraChoreographer({ scrollProgress }: { scrollProgress: number }) {
  const { camera } = useThree()
  const targetPos = useMemo(() => new THREE.Vector3(), [])
  const targetLook = useMemo(() => new THREE.Vector3(), [])

  useFrame((state, delta) => {
    const p = Math.max(0, Math.min(1, scrollProgress))
    const mx = state.pointer.x * 0.35
    const my = state.pointer.y * 0.2

    if (p < 0.45) {
      const t = p / 0.45
      const ease = t * t * (3 - 2 * t)
      targetPos.set(
        THREE.MathUtils.lerp(0, 4.2, ease) + mx,
        THREE.MathUtils.lerp(0.9, 2.1, ease) + my,
        THREE.MathUtils.lerp(8.2, 5.4, ease)
      )
      targetLook.set(THREE.MathUtils.lerp(0, -0.3, ease), THREE.MathUtils.lerp(0.1, 0.25, ease), 0)
    } else {
      const t = (p - 0.45) / 0.55
      const ease = t * t * (3 - 2 * t)
      targetPos.set(
        THREE.MathUtils.lerp(4.2, -3.2, ease) + mx,
        THREE.MathUtils.lerp(2.1, 4.4, ease) + my,
        THREE.MathUtils.lerp(5.4, 7.6, ease)
      )
      targetLook.set(THREE.MathUtils.lerp(-0.3, 0, ease), THREE.MathUtils.lerp(0.25, -0.3, ease), 0)
    }

    camera.position.lerp(targetPos, Math.min(1, delta * 4.5))
    camera.lookAt(targetLook)
  })

  return null
}

function StylizedAcousticRig({ preset, spatial, scrollProgress }: SceneProps) {
  const rigRef = useRef<THREE.Group>(null)
  const chamberRef = useRef<THREE.Mesh>(null)
  const barRefs = useRef<(THREE.Mesh | null)[]>([])
  const nodeRefs = useRef<(THREE.Mesh | null)[]>([])
  const ringRefs = useRef<(THREE.Mesh | null)[]>([])
  const currentHeights = useRef<number[]>(new Array(10).fill(1.2))

  // Reusable lightweight geometries (zero per-frame allocations)
  const pillarGeo = useMemo(() => new THREE.CylinderGeometry(0.065, 0.065, 1, 12), [])
  const nodeGeo = useMemo(() => new THREE.OctahedronGeometry(0.14, 0), [])
  const ringGeo = useMemo(() => new THREE.RingGeometry(0.97, 1.0, 48), [])
  const chamberGeo = useMemo(() => new THREE.IcosahedronGeometry(1.5, 1), [])

  // Dynamic glowing oscilloscope wave line connecting all 10 bands
  const { lineObj, linePositions } = useMemo(() => {
    const segs = 40
    const positions = new Float32Array((segs + 1) * 3)
    const geo = new THREE.BufferGeometry()
    geo.setAttribute('position', new THREE.BufferAttribute(positions, 3))
    const mat = new THREE.LineBasicMaterial({ color: preset.color, transparent: true, opacity: 0.9 })
    return { lineObj: new THREE.Line(geo, mat), linePositions: positions }
  }, [])

  const activeColor = useMemo(() => new THREE.Color(preset.color), [preset.color])
  const spatialColor = useMemo(() => new THREE.Color(spatial.color), [spatial.color])

  useFrame((state, delta) => {
    const t = state.clock.getElapsedTime()
    const inSpatialAct = Math.max(0, Math.min(1, (scrollProgress - 0.18) / 0.32))

    if (rigRef.current) {
      rigRef.current.rotation.y = Math.sin(t * 0.22) * 0.12
    }

    // Update 10 sleek frequency pillars + floating diamond nodes
    for (let i = 0; i < 10; i++) {
      const db = preset.bands[i] ?? 0
      const pulse = Math.sin(t * (2.2 + i * 0.2) + i * 0.7) * 0.2 + Math.cos(t * 1.4 + i) * 0.07
      const targetH = Math.max(0.25, 1.35 + (db / 12.0) * 1.35 + pulse)
      currentHeights.current[i] = THREE.MathUtils.lerp(currentHeights.current[i], targetH, Math.min(1, delta * 7.5))

      const h = currentHeights.current[i]
      const bar = barRefs.current[i]
      const node = nodeRefs.current[i]
      if (bar) {
        bar.scale.y = h
        bar.position.y = -1.2 + h * 0.5
      }
      if (node) {
        node.position.y = -1.2 + h + 0.22
        node.rotation.y = t * 1.2 + i * 0.4
      }
    }

    // Smoothly interpolate glowing 3D frequency ribbon across the 10 bands
    const segs = 40
    for (let s = 0; s <= segs; s++) {
      const u = s / segs
      const bandPos = u * 9
      const b0 = Math.min(9, Math.floor(bandPos))
      const b1 = Math.min(9, b0 + 1)
      const frac = bandPos - b0
      const smoothFrac = frac * frac * (3 - 2 * frac)
      const hInterp = THREE.MathUtils.lerp(currentHeights.current[b0], currentHeights.current[b1], smoothFrac)
      linePositions[s * 3] = (u * 9 - 4.5) * 0.78
      linePositions[s * 3 + 1] = -1.2 + hInterp + 0.22
      linePositions[s * 3 + 2] = 0
    }
    lineObj.geometry.attributes.position.needsUpdate = true
    ;(lineObj.material as THREE.LineBasicMaterial).color.lerp(activeColor, Math.min(1, delta * 5))

    // Lightweight geodesic spatial chamber
    if (chamberRef.current) {
      const targetScale = (0.85 + spatial.size * 1.9) * (0.45 + inSpatialAct * 0.7)
      chamberRef.current.scale.setScalar(
        THREE.MathUtils.lerp(chamberRef.current.scale.x, targetScale, Math.min(1, delta * 3.5))
      )
      chamberRef.current.rotation.y = t * 0.12
      chamberRef.current.rotation.x = Math.sin(t * 0.15) * 0.2
    }

    // 3 expanding acoustic reverb rings
    for (let r = 0; r < 3; r++) {
      const ring = ringRefs.current[r]
      if (!ring) continue
      const phase = (t * 0.32 + r / 3) % 1
      const radius = 1.4 + phase * (3.4 * spatial.spread)
      ring.scale.set(radius, radius, 1)
      const mat = ring.material as THREE.MeshBasicMaterial
      mat.opacity = (1 - phase) * (0.16 + inSpatialAct * 0.34)
    }
  })

  return (
    <group ref={rigRef}>
      {/* Geodesic 3D Spatial Wireframe */}
      <mesh ref={chamberRef} geometry={chamberGeo} position={[0, 0.2, 0]}>
        <meshBasicMaterial color={spatialColor} wireframe transparent opacity={0.14} />
      </mesh>

      {/* Expanding Acoustic Reverb Rings */}
      {[0, 1, 2].map((r) => (
        <mesh
          key={r}
          ref={(el) => {
            ringRefs.current[r] = el
          }}
          geometry={ringGeo}
          rotation={[Math.PI / 2, 0, 0]}
          position={[0, -1.25, 0]}
        >
          <meshBasicMaterial color={spatialColor} transparent opacity={0.2} side={THREE.DoubleSide} />
        </mesh>
      ))}

      {/* Minimalist floating frequency baseline */}
      <mesh position={[0, -1.22, 0]}>
        <boxGeometry args={[7.4, 0.02, 0.02]} />
        <meshBasicMaterial color="#F2F0EB" transparent opacity={0.22} />
      </mesh>

      {/* Live Glowing Frequency Wave Ribbon */}
      <primitive object={lineObj} />

      {/* 10 Stylized Frequency Pillars + Floating Diamond Nodes */}
      {Array.from({ length: 10 }, (_, i) => {
        const x = (i - 4.5) * 0.78
        return (
          <group key={i} position={[x, 0, 0]}>
            <mesh
              ref={(el) => {
                barRefs.current[i] = el
              }}
              geometry={pillarGeo}
              position={[0, -0.5, 0]}
            >
              <meshBasicMaterial color={activeColor} transparent opacity={0.72} />
            </mesh>
            <mesh
              ref={(el) => {
                nodeRefs.current[i] = el
              }}
              geometry={nodeGeo}
              position={[0, 0.3, 0]}
            >
              <meshBasicMaterial color="#F2F0EB" />
            </mesh>
          </group>
        )
      })}
    </group>
  )
}

export function EqualizerScene({ preset, spatial, scrollProgress }: SceneProps) {
  return (
    <Canvas
      camera={{ position: [0, 0.9, 8.2], fov: 38 }}
      dpr={[1, 1.5]}
      gl={{ antialias: true, alpha: true, powerPreference: 'high-performance' }}
    >
      <CameraChoreographer scrollProgress={scrollProgress} />
      <StylizedAcousticRig preset={preset} spatial={spatial} scrollProgress={scrollProgress} />
    </Canvas>
  )
}
