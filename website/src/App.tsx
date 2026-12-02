import { useEffect, useRef, useState } from 'react'
import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'
import { EqualizerScene, HERO_PRESETS, SPATIAL_DEMOS } from './EqualizerScene'

gsap.registerPlugin(ScrollTrigger)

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

const SPACE_HIGHLIGHTS = [
  'Cathedral', 'Concert Hall', 'Opera House', 'Studio', 'Living Room',
  'Stadium', 'Cave', 'Underwater', 'Space', 'Dream', '+ 10 more'
]

const SHOWCASE_SLIDES = [
  {
    id: 'eq',
    label: '10-Band EQ',
    title: 'Precision 10-band curve',
    desc: 'Drag any band from 31 Hz to 16 kHz (±12 dB) with live spectrum feedback and 19 built-in presets.',
    bars: [0.72, 0.85, 0.62, 0.40, 0.35, 0.48, 0.65, 0.78, 0.68, 0.55],
    accent: '#FF5A1F'
  },
  {
    id: 'fx',
    label: 'Sound Effects',
    title: '8 real-time audio effects',
    desc: 'Toggle Bass Boost, Virtual Surround, Stereo Width, Loudness, Clarity, Compressor, Limiter, and Crossfeed.',
    bars: [0.92, 0.88, 0.70, 0.52, 0.58, 0.64, 0.72, 0.80, 0.74, 0.60],
    accent: '#38BDF8'
  },
  {
    id: 'spatial',
    label: '3D Spatial',
    title: '20 acoustic environments',
    desc: 'Switch from Studio to Cathedral, Concert Hall, or Space—plus binaural 3D spatialization for headphones.',
    bars: [0.55, 0.64, 0.72, 0.82, 0.90, 0.86, 0.78, 0.68, 0.58, 0.48],
    accent: '#2DD4BF'
  }
]

export default function App() {
  const [scrollProgress, setScrollProgress] = useState(0)
  const [latestVersion, setLatestVersion] = useState('v1.0.1')
  const [activeSlide, setActiveSlide] = useState(0)
  const shellRef = useRef<HTMLDivElement>(null)
  const progressBarRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const id = window.setInterval(() => {
      setActiveSlide((prev) => (prev + 1) % SHOWCASE_SLIDES.length)
    }, 3600)
    return () => window.clearInterval(id)
  }, [])

  // GSAP ScrollTrigger choreography
  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const ctx = gsap.context(() => {
      // 1. Hero orchestrated entrance + scrubbed warp-out on scroll
      gsap.from('.hero-copy > *', {
        y: 44,
        opacity: 0,
        duration: 0.95,
        stagger: 0.1,
        ease: 'power4.out',
        clearProps: 'transform'
      })

      gsap.to('.hero-copy', {
        scale: 0.84,
        y: -110,
        opacity: 0,
        filter: 'blur(8px)',
        ease: 'none',
        scrollTrigger: {
          trigger: '.hero-act',
          start: 'top top',
          end: 'bottom 25%',
          scrub: 0.5
        }
      })

      // 2. Scrubbed top scroll progress hairline
      if (progressBarRef.current) {
        gsap.to(progressBarRef.current, {
          scaleX: 1,
          ease: 'none',
          scrollTrigger: {
            trigger: document.documentElement,
            start: 'top top',
            end: 'bottom bottom',
            scrub: 0.15
          }
        })
      }

      // 3. 3D perspective slab unfold & exit tilt scrubbed to scroll
      gsap.utils.toArray<HTMLElement>('.panel').forEach((panel) => {
        gsap.fromTo(
          panel,
          {
            y: 120,
            scale: 0.86,
            rotateX: 18,
            opacity: 0,
            transformPerspective: 1200,
            transformOrigin: 'center bottom'
          },
          {
            y: 0,
            scale: 1,
            rotateX: 0,
            opacity: 1,
            ease: 'power2.out',
            scrollTrigger: {
              trigger: panel,
              start: 'top 95%',
              end: 'top 38%',
              scrub: 0.65
            }
          }
        )

        gsap.to(panel, {
          y: -50,
          scale: 0.93,
          rotateX: -10,
          opacity: 0.35,
          transformPerspective: 1200,
          transformOrigin: 'center top',
          ease: 'power1.in',
          scrollTrigger: {
            trigger: panel,
            start: 'bottom 35%',
            end: 'bottom -10%',
            scrub: 0.65
          }
        })
      })

      // 4. Cinematic clip-path wipe on section headlines
      gsap.utils.toArray<HTMLElement>('.panel h2').forEach((heading) => {
        gsap.fromTo(
          heading,
          { clipPath: 'inset(0 100% 0 0)', x: -24 },
          {
            clipPath: 'inset(0 0% 0 0)',
            x: 0,
            ease: 'power3.out',
            scrollTrigger: {
              trigger: heading,
              start: 'top 90%',
              end: 'top 52%',
              scrub: 0.5
            }
          }
        )
      })

      // 5. Staggered space tags & effect rows
      gsap.from('.space-tag', {
        y: 24,
        scale: 0.85,
        opacity: 0,
        duration: 0.5,
        stagger: 0.04,
        ease: 'back.out(1.7)',
        scrollTrigger: {
          trigger: '.space-tags',
          start: 'top 86%',
          toggleActions: 'play none none reverse'
        }
      })

      gsap.from('.fx-row', {
        x: 36,
        opacity: 0,
        duration: 0.5,
        stagger: 0.055,
        ease: 'power3.out',
        scrollTrigger: {
          trigger: '.effects-list',
          start: 'top 85%',
          toggleActions: 'play none none reverse'
        }
      })
    }, shellRef)

    return () => ctx.revert()
  }, [])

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
    <div className="shell" ref={shellRef}>
      <div className="scroll-progress" ref={progressBarRef} aria-hidden="true" />
      {/* Persistent Full-Viewport 3D Acoustic Stage with Scroll-Driven Camera Choreography */}
      <div className="stage-fixed" aria-hidden="true">
        <EqualizerScene preset={HERO_PRESETS[0]} spatial={SPATIAL_DEMOS[0]} scrollProgress={scrollProgress} />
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

            <div className="cta-row" style={{ marginTop: '28px' }}>
              <a href="#download" className="btn-solid">
                Download {latestVersion}
              </a>
              <a href="https://github.com/tonywei92/equinox-dsp" target="_blank" rel="noreferrer" className="btn-ghost">
                View on GitHub
              </a>
            </div>

            <div className="hero-meta">
              <span>macOS 14.2+</span>
              <span>No virtual drivers</span>
              <span>Free &amp; Open Source</span>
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

            <div className="space-tags">
              {SPACE_HIGHLIGHTS.map((name) => (
                <span key={name} className="space-tag">
                  {name}
                </span>
              ))}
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

        {/* ACT 3.5: Interactive Feature Showcase with Smooth Transitions */}
        <section className="act showcase-act">
          <div className="panel panel-wide showcase-panel">
            <div className="showcase-copy">
              <h2>Always one click away.</h2>
              <p>
                Dial in your EQ, toggle effects, switch 3D spaces, and adjust volume—without leaving what you're doing.
              </p>
              <div className="slide-tabs">
                {SHOWCASE_SLIDES.map((s, idx) => (
                  <button
                    key={s.id}
                    className={`slide-tab ${activeSlide === idx ? 'is-active' : ''}`}
                    onClick={() => setActiveSlide(idx)}
                  >
                    {s.label}
                  </button>
                ))}
              </div>
            </div>

            <div className="live-card" style={{ '--slide-accent': SHOWCASE_SLIDES[activeSlide].accent } as React.CSSProperties}>
              <div className="live-card-head">
                <span className="live-dot" />
                <span className="live-title">{SHOWCASE_SLIDES[activeSlide].title}</span>
                <span className="live-ver">{latestVersion}</span>
              </div>
              <p className="live-desc">{SHOWCASE_SLIDES[activeSlide].desc}</p>
              <div className="live-bars" aria-hidden="true">
                {SHOWCASE_SLIDES[activeSlide].bars.map((val, i) => (
                  <div key={i} className="live-bar-track">
                    <div
                      className="live-bar-fill"
                      style={{ transform: `scaleY(${val})` }}
                    />
                  </div>
                ))}
              </div>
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
