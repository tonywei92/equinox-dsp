import { useEffect, useState } from 'react'
import { EqualizerScene, HERO_PRESETS, SPATIAL_DEMOS } from './EqualizerScene'

const DSP_EFFECTS = [
  { name: 'Bass Boost', spec: 'Deeper, punchier low end without muddying vocals' },
  { name: 'Virtual Surround', spec: 'Wider, more immersive room soundstage' },
  { name: 'Stereo Width', spec: 'Expand stereo separation or narrow to mono' },
  { name: 'Loudness', spec: 'Keeps music full and rich at low volume' },
  { name: 'Clarity', spec: 'Crisper vocals, podcasts, and fine detail' },
  { name: 'Compressor', spec: 'Balances quiet dialogue and loud peaks' },
  { name: 'Limiter', spec: 'Prevents clipping and distortion on heavy EQ boosts' },
  { name: 'Crossfeed', spec: 'Natural speaker-like listening on headphones' }
]

export default function App() {
  const [activePreset, setActivePreset] = useState(HERO_PRESETS[0])
  const [activeSpatial, setActiveSpatial] = useState(SPATIAL_DEMOS[0])
  const [scrollProgress, setScrollProgress] = useState(0)
  const [latestVersion, setLatestVersion] = useState('v1.0.0')

  useEffect(() => {
    fetch('https://api.github.com/repos/tonywei92/equinox-dsp/releases/latest')
      .then((r) => (r.ok ? r.json() : null))
      .then((data) => {
        if (data?.tag_name) setLatestVersion(data.tag_name)
      })
      .catch(() => {})
  }, [])

  useEffect(() => {
    const onScroll = () => {
      const maxScroll = Math.max(1, document.documentElement.scrollHeight - window.innerHeight)
      setScrollProgress(window.scrollY / maxScroll)
    }
    const onPointerMove = (e: PointerEvent) => {
      const target = (e.target as HTMLElement | null)?.closest('.panel') as HTMLElement | null
      if (!target) return
      const rect = target.getBoundingClientRect()
      target.style.setProperty('--mx', `${e.clientX - rect.left}px`)
      target.style.setProperty('--my', `${e.clientY - rect.top}px`)
    }
    window.addEventListener('scroll', onScroll, { passive: true })
    window.addEventListener('pointermove', onPointerMove, { passive: true })
    onScroll()
    return () => {
      window.removeEventListener('scroll', onScroll)
      window.removeEventListener('pointermove', onPointerMove)
    }
  }, [])

  return (
    <div className="shell">
      {/* Persistent Full-Viewport 3D Acoustic Stage with Scroll-Driven Camera Choreography */}
      <div className="stage-fixed" aria-hidden="true">
        <EqualizerScene preset={activePreset} spatial={activeSpatial} scrollProgress={scrollProgress} />
      </div>

      <header className="topbar">
        <a href="#" className="wordmark">Equinox</a>
        <nav className="nav-items">
          <a href="#spatial" className="nav-hide-sm">3D Spatial</a>
          <a href="#dsp" className="nav-hide-sm">Effects</a>
          <a href="#about" className="nav-hide-sm">About</a>
          <a href="#download">Download</a>
          <a href="https://github.com/tonywei92/equinox-dsp" target="_blank" rel="noreferrer" className="nav-gh">
            GitHub
          </a>
        </nav>
      </header>

      <main className="content">
        {/* ACT 1: Hero */}
        <section className="act hero-act">
          <div className="hero-copy">
            <h1>System-wide Equalizer &amp; Sound Effects for macOS.</h1>
            <p className="lead">
              Shape the sound of every app on your Mac right from your menu bar—with a 10-band equalizer, 8 real-time sound effects, and 20 3D spatial environments. No virtual audio drivers required.
            </p>

            <div className="control-strip">
              <span className="strip-label">Audition 3D EQ curve</span>
              <div className="chip-row">
                {HERO_PRESETS.map((p) => (
                  <button
                    key={p.name}
                    className={`chip ${activePreset.name === p.name ? 'is-active' : ''}`}
                    onClick={() => setActivePreset(p)}
                  >
                    {p.name}
                  </button>
                ))}
              </div>
            </div>

            <div className="cta-row">
              <a href="#download" className="btn-solid">
                Download {latestVersion} for macOS
              </a>
              <a href="https://github.com/tonywei92/equinox-dsp" target="_blank" rel="noreferrer" className="btn-ghost">
                Inspect source (GPL-3.0)
              </a>
            </div>
          </div>
        </section>

        {/* ACT 2: 3D Spatial Audio & Environmental Simulation */}
        <section id="spatial" className="act spatial-act">
          <div className="panel panel-left">
            <h2>Twenty physical spaces, simulated in real time.</h2>
            <p>
              Switch between lightweight algorithmic reverb—with pre-delay, 6-tap early reflections, and frequency-dependent damping—or SIMD-accelerated convolution reverb using your own WAV and AIFF impulse responses.
            </p>

            <div className="control-strip">
              <span className="strip-label">Morph the 3D acoustic chamber</span>
              <div className="chip-row">
                {SPATIAL_DEMOS.map((env) => (
                  <button
                    key={env.name}
                    className={`chip chip-teal ${activeSpatial.name === env.name ? 'is-active' : ''}`}
                    onClick={() => setActiveSpatial(env)}
                  >
                    {env.name}
                    <span className="mono-tag">{env.rt60}</span>
                  </button>
                ))}
              </div>
            </div>

            <div className="telemetry-row">
              <div>
                <span className="mono-val">20</span>
                <span className="tele-desc">Acoustic environments from Studio to Cathedral, Underwater, and Space</span>
              </div>
              <div>
                <span className="mono-val">HRTF</span>
                <span className="tele-desc">Binaural headphone ITD, head-shadow filtering, and distance air absorption</span>
              </div>
            </div>
          </div>
        </section>

        {/* ACT 3: Real-Time DSP Chain & Driver-Free Architecture */}
        <section id="dsp" className="act dsp-act">
          <div className="panel panel-wide">
            <div className="panel-split">
              <div>
                <h2>Zero virtual drivers. Zero audio-thread allocations.</h2>
                <p>
                  Equinox uses macOS Core Audio Process Taps (<code>CATapMutedWhenTapped</code>) paired with a private aggregate device. Hardware volume keys keep working, device switches rebuild cleanly, and if the app ever quits or crashes, macOS restores direct audio immediately.
                </p>
                <div className="spec-metrics">
                  <div>
                    <span className="mono-val">31 Hz – 16 kHz</span>
                    <span className="tele-desc">10-band RBJ biquad EQ (±12 dB)</span>
                  </div>
                  <div>
                    <span className="mono-val">19 + Custom</span>
                    <span className="tele-desc">Built-in &amp; JSON user presets</span>
                  </div>
                  <div>
                    <span className="mono-val">macOS 14.2+</span>
                    <span className="tele-desc">Native Swift, SwiftUI &amp; vDSP</span>
                  </div>
                </div>
              </div>

              <div className="effects-list">
                {DSP_EFFECTS.map((fx) => (
                  <div key={fx.name} className="fx-row">
                    <span className="fx-name">{fx.name}</span>
                    <span className="fx-spec">{fx.spec}</span>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </section>

        {/* ACT 3.5: Menu Bar Showcase */}
        <section className="act showcase-act">
          <div className="panel panel-wide showcase-panel">
            <div className="showcase-copy">
              <h2>Lives quietly in your menu bar.</h2>
              <p>
                Click the Equinox icon for instant fade-in access to your 10-band EQ curve, live spectrum, 8 sound effects, 20 3D spatial environments, and hardware-synced volume—without ever leaving your current app.
              </p>
            </div>
            <div className="showcase-frame">
              <img src="./menu-preview.png" alt="Equinox macOS Menu Bar Dialog" loading="lazy" />
            </div>
          </div>
        </section>

        {/* ACT 4: Download */}
        <section id="download" className="act build-act">
          <div className="panel panel-build">
            <h2>Download Equinox {latestVersion}</h2>
            <p>
              Free and open source for macOS 14.2 (Sonoma) and newer. Unzip, drag Equinox.app to Applications, and grant System Audio Recording permission on first launch.
            </p>
            <div className="cta-row" style={{ marginTop: '24px' }}>
              <a href="https://github.com/tonywei92/equinox-dsp/releases/latest" target="_blank" rel="noreferrer" className="btn-solid">
                Download {latestVersion} (.zip)
              </a>
              <a href="https://ko-fi.com/tonysong" target="_blank" rel="noreferrer" className="btn-ghost">
                Support on Ko-fi
              </a>
            </div>
          </div>
        </section>

        {/* ACT 5: About & Version */}
        <section id="about" className="act build-act">
          <div className="panel panel-build">
            <h2>About Equinox</h2>
            <p>
              Equinox is an open-source, driver-free system-wide audio equalizer and 3D spatial DSP engine crafted specifically for macOS 14.2+. It includes built-in automatic update checks powered by GitHub Releases.
            </p>
            <div className="spec-metrics">
              <div>
                <span className="mono-val">tonywei92</span>
                <span className="tele-desc">Creator &amp; maintainer</span>
              </div>
              <div>
                <span className="mono-val">{latestVersion}</span>
                <span className="tele-desc">Latest GitHub Release</span>
              </div>
              <div>
                <span className="mono-val">GNU GPL-3.0</span>
                <span className="tele-desc">Free &amp; open-source copyleft license</span>
              </div>
              <div>
                <span className="mono-val">macOS 14.2+</span>
                <span className="tele-desc">Apple Silicon &amp; Intel</span>
              </div>
            </div>
          </div>
        </section>
      </main>

      <footer className="foot">
        <span>Equinox {latestVersion} — GNU GPL-3.0</span>
        <span>Built natively for macOS with Swift, Core Audio &amp; React Three Fiber</span>
      </footer>
    </div>
  )
}
