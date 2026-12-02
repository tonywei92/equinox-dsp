import { useMemo, useRef } from 'react'
import { Canvas, useFrame, useThree } from '@react-three/fiber'
import { Float, RoundedBox, Sparkles, Environment, MeshTransmissionMaterial } from '@react-three/drei'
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
    const mx = state.pointer.x * 0.45
    const my = state.pointer.y * 0.28

    if (p < 0.45) {
      // Act 1 -> Act 2: Sweeping orbital dive from front EQ console into 3D Spatial Chamber
      const t = p / 0.45
      const ease = t * t * (3 - 2 * t)
      targetPos.set(
        THREE.MathUtils.lerp(0, 4.6, ease) + mx,
        THREE.MathUtils.lerp(1.1, 2.4, ease) + my,
        THREE.MathUtils.lerp(8.4, 5.2, ease)
      )
      targetLook.set(
        THREE.MathUtils.lerp(0, -0.4, ease),
        THREE.MathUtils.lerp(0.1, 0.35, ease),
        0
      )
    } else {
      // Act 2 -> Act 3: Dramatic pull-up into overhead architectural studio view
      const t = (p - 0.45) / 0.55
      const ease = t * t * (3 - 2 * t)
      targetPos.set(
        THREE.MathUtils.lerp(4.6, -3.4, ease) + mx,
        THREE.MathUtils.lerp(2.4, 4.8, ease) + my,
        THREE.MathUtils.lerp(5.2, 7.6, ease)
      )
      targetLook.set(
        THREE.MathUtils.lerp(-0.4, 0, ease),
        THREE.MathUtils.lerp(0.35, -0.4, ease),
        0
      )
    }

    camera.position.lerp(targetPos, Math.min(1, delta * 3.8))
    camera.lookAt(targetLook)
  })

  return null
}

function AcousticStage({ preset, spatial, scrollProgress }: SceneProps) {
  const rigRef = useRef<THREE.Group>(null)
  const chamberRef = useRef<THREE.Mesh>(null)
  const ringRefs = useRef<(THREE.Mesh | null)[]>([])
  const barRefs = useRef<(THREE.Mesh | null)[]>([])
  const capRefs = useRef<(THREE.Mesh | null)[]>([])
  const currentHeights = useRef<number[]>(new Array(10).fill(1.4))

  const activeColor = useMemo(() => new THREE.Color(preset.color), [preset.color])
  const spatialColor = useMemo(() => new THREE.Color(spatial.color), [spatial.color])

  useFrame((state, delta) => {
    const t = state.clock.getElapsedTime()
    const inSpatialAct = Math.max(0, Math.min(1, (scrollProgress - 0.18) / 0.32))

    if (rigRef.current) {
      rigRef.current.rotation.y = Math.sin(t * 0.25) * 0.12
    }

    // Animate 10 EQ faders
    for (let i = 0; i < 10; i++) {
      const db = preset.bands[i] ?? 0
      const wave = Math.sin(t * (2.4 + i * 0.22) + i * 0.65) * 0.22 + Math.cos(t * 1.5 + i) * 0.08
      const targetH = Math.max(0.32, 1.5 + (db / 12.0) * 1.45 + wave)
      currentHeights.current[i] = THREE.MathUtils.lerp(currentHeights.current[i], targetH, Math.min(1, delta * 7.0))

      const h = currentHeights.current[i]
      const bar = barRefs.current[i]
      const cap = capRefs.current[i]
      if (bar) {
        bar.scale.y = h
        bar.position.y = -1.2 + h * 0.5
      }
      if (cap) {
        cap.position.y = -1.2 + h + 0.12
      }
    }

    // Morph 3D Geodesic Spatial Chamber
    if (chamberRef.current) {
      const targetScale = (0.85 + spatial.size * 2.1) * (0.4 + inSpatialAct * 0.75)
      chamberRef.current.scale.setScalar(
        THREE.MathUtils.lerp(chamberRef.current.scale.x, targetScale, Math.min(1, delta * 3.2))
      )
      chamberRef.current.rotation.y = t * 0.14
      chamberRef.current.rotation.x = Math.sin(t * 0.18) * 0.25
    }

    // Expanding acoustic reverb rings
    for (let r = 0; r < 4; r++) {
      const ring = ringRefs.current[r]
      if (!ring) continue
      const phase = ((t * 0.35 + r * 0.25) % 1)
      const radius = 1.6 + phase * (3.6 * spatial.spread)
      ring.scale.set(radius, radius, 1)
      const mat = ring.material as THREE.MeshBasicMaterial
      mat.opacity = (1 - phase) * (0.14 + inSpatialAct * 0.35)
    }
  })

  return (
    <group ref={rigRef}>
      {/* Geodesic 3D Spatial Chamber Wireframe */}
      <mesh ref={chamberRef} position={[0, 0.2, 0]}>
        <icosahedronGeometry args={[1.4, 2]} />
        <meshBasicMaterial color={spatialColor} wireframe transparent opacity={0.14} />
      </mesh>

      {/* Expanding Acoustic Reverb Rings */}
      {[0, 1, 2, 3].map((r) => (
        <mesh
          key={r}
          ref={(el) => {
            ringRefs.current[r] = el
          }}
          rotation={[Math.PI / 2, 0, 0]}
          position={[0, -1.35, 0]}
        >
          <ringGeometry args={[0.96, 1.0, 64]} />
          <meshBasicMaterial color={spatialColor} transparent opacity={0.22} side={THREE.DoubleSide} />
        </mesh>
      ))}

      <Float speed={1.2} rotationIntensity={0.05} floatIntensity={0.18}>
        {/* Precision Anodized Chassis */}
        <RoundedBox args={[8.8, 0.28, 2.3]} radius={0.12} smoothness={4} position={[0, -1.42, 0]}>
          <meshStandardMaterial color="#0C0D12" metalness={0.9} roughness={0.2} />
        </RoundedBox>

        {/* Analog VU Amber-Orange Signal Strip */}
        <mesh position={[0, -1.42, 1.16]}>
          <boxGeometry args={[8.1, 0.035, 0.02]} />
          <meshStandardMaterial color={activeColor} emissive={activeColor} emissiveIntensity={3.2} toneMapped={false} />
        </mesh>

        {/* 10 Crystal-Glass & Illuminated Faders */}
        {Array.from({ length: 10 }, (_, i) => {
          const x = (i - 4.5) * 0.8
          return (
            <group key={i} position={[x, 0, 0]}>
              <RoundedBox args={[0.14, 3.2, 0.14]} radius={0.05} smoothness={3} position={[0, 0.35, -0.26]}>
                <MeshTransmissionMaterial
                  backside
                  samples={4}
                  thickness={0.35}
                  roughness={0.15}
                  chromaticAberration={0.04}
                  color="#1E293B"
                />
              </RoundedBox>

              <mesh
                ref={(el) => {
                  barRefs.current[i] = el
                }}
                position={[0, -0.5, 0]}
              >
                <boxGeometry args={[0.34, 1, 0.34]} />
                <meshStandardMaterial
                  color={activeColor}
                  emissive={activeColor}
                  emissiveIntensity={1.55}
                  metalness={0.35}
                  roughness={0.18}
                  toneMapped={false}
                />
              </mesh>

              <RoundedBox
                ref={(el) => {
                  capRefs.current[i] = el
                }}
                args={[0.5, 0.14, 0.5]}
                radius={0.05}
                smoothness={3}
                position={[0, 0.4, 0]}
              >
                <meshStandardMaterial color="#F2F0EB" metalness={0.85} roughness={0.14} />
              </RoundedBox>
            </group>
          )
        })}
      </Float>
    </group>
  )
}

export function EqualizerScene({ preset, spatial, scrollProgress }: SceneProps) {
  return (
    <Canvas camera={{ position: [0, 1.1, 8.4], fov: 38 }} dpr={[1, 2]} gl={{ antialias: true, alpha: true }}>
      <ambientLight intensity={0.35} />
      <directionalLight position={[6, 9, 6]} intensity={1.5} color="#FFF7ED" />
      <pointLight position={[-6, 3, 4]} intensity={2.2} color={preset.color} />
      <pointLight position={[6, 2, -4]} intensity={2.0} color={spatial.color} />

      <CameraChoreographer scrollProgress={scrollProgress} />
      <AcousticStage preset={preset} spatial={spatial} scrollProgress={scrollProgress} />

      <Sparkles count={60} scale={[12, 6, 8]} size={1.8} speed={0.28} opacity={0.4} color="#F2F0EB" />
      <Environment preset="studio" />
    </Canvas>
  )
}
