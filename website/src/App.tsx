import { useEffect, useState } from 'react'
import { EqualizerScene, HERO_PRESETS, SPATIAL_DEMOS } from './EqualizerScene'

const DSP_EFFECTS = [
  { name: 'Bass Boost', spec: 'Deeper low end, zero muddiness' },
  { name: 'Virtual Surround', spec: 'Wider, more immersive soundstage' },
  { name: 'Stereo Width', spec: 'Expand separation or narrow to mono' },
  { name: 'Loudness', spec: 'Full, rich sound at low volume' },
  { name: 'Clarity', spec: 'Crisper vocals and fine detail' },
  { name: 'Compressor', spec: 'Even out quiet dialogue and loud peaks' },
  { name: 'Limiter', spec: 'Zero clipping on heavy EQ boosts' },
  { name: 'Crossfeed', spec: 'Natural speaker feel on headphones' }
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
            <h1>Equalizer &amp; Sound Effects for Mac.</h1>
            <p className="lead">
              10-band EQ, 8 audio effects, and 20 3D spatial environments for every app—right from your menu bar.
            </p>

            <div className="control-strip">
              <span className="strip-label">Try a preset</span>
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
                Download {latestVersion}
              </a>
              <a href="https://github.com/tonywei92/equinox-dsp" target="_blank" rel="noreferrer" className="btn-ghost">
                View on GitHub
              </a>
            </div>
          </div>
        </section>

        {/* ACT 2: 3D Spatial Audio & Environmental Simulation */}
        <section id="spatial" className="act spatial-act">
          <div className="panel panel-left">
            <h2>Step inside the music.</h2>
            <p>
              Transform any track into a Cathedral, Concert Hall, or Studio—with 20 real-time acoustic spaces, custom impulse responses, and binaural 3D for headphones.
            </p>

            <div className="control-strip">
              <span className="strip-label">Try a space</span>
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
                <span className="mono-val">20 Spaces</span>
                <span className="tele-desc">Studio to Cathedral, Underwater &amp; Space</span>
              </div>
              <div>
                <span className="mono-val">Headphone 3D</span>
                <span className="tele-desc">Binaural spatial audio &amp; distance</span>
              </div>
            </div>
          </div>
        </section>

        {/* ACT 3: Real-Time DSP Chain & Driver-Free Architecture */}
        <section id="dsp" className="act dsp-act">
          <div className="panel panel-wide">
            <div className="panel-split">
              <div>
                <h2>Zero drivers. Zero lag.</h2>
                <p>
                  Equinox hooks directly into macOS audio—no virtual drivers, no broken volume keys, and instant recovery if you quit. Just pure, real-time sound.
                </p>
                <div className="spec-metrics">
                  <div>
                    <span className="mono-val">10-Band EQ</span>
                    <span className="tele-desc">31 Hz – 16 kHz, ±12 dB</span>
                  </div>
                  <div>
                    <span className="mono-val">19 Presets</span>
                    <span className="tele-desc">Plus custom JSON import/export</span>
                  </div>
                  <div>
                    <span className="mono-val">macOS 14.2+</span>
                    <span className="tele-desc">Native Swift &amp; Core Audio</span>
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
              <h2>Always one click away.</h2>
              <p>
                Dial in your EQ, toggle effects, switch 3D spaces, and adjust volume—without leaving what you're doing.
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
            <h2>Get Equinox {latestVersion}</h2>
            <p>
              Free, open source, and built for macOS 14.2+. Unzip, drag to Applications, and listen.
            </p>
            <div className="cta-row" style={{ marginTop: '24px' }}>
              <a href="https://github.com/tonywei92/equinox-dsp/releases/latest" target="_blank" rel="noreferrer" className="btn-solid">
                Download for macOS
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
            <h2>Built for Mac audio lovers.</h2>
            <p>
              Free forever under GNU GPL-3.0, with built-in updates via GitHub Releases.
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
