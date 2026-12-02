import { useEffect, useRef, useState } from 'react'
import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'
import { EqualizerScene, HERO_PRESETS, SPATIAL_DEMOS } from './EqualizerScene'
import { ChapterVisual, HeroEQVisual } from './FeatureVisuals'

gsap.registerPlugin(ScrollTrigger)

const CHAPTERS = [
  {
    index: '01',
    kicker: '10-Band Graphic EQ',
    title: 'Sculpt every frequency.',
    body: 'Fine-tune 31 Hz to 16 kHz (±12 dB) with smooth, click-free biquad filters, master preamp, 19 built-in presets, and custom JSON profiles.',
    stats: ['31 Hz – 16 kHz', '±12 dB Range', '19 Built-In Presets'],
    accent: '#FF5A1F'
  },
  {
    index: '02',
    kicker: '8 Real-Time Effects',
    title: 'Punch, width, clarity.',
    body: 'Bass Boost, Virtual Surround, Stereo Width, Loudness, Clarity, Compressor, Brickwall Limiter, and headphone Crossfeed—all toggled in one click.',
    stats: ['Zero Clipping', 'Headphone Crossfeed', 'Real-Time DSP'],
    accent: '#38BDF8'
  },
  {
    index: '03',
    kicker: '3D Spatial Audio',
    title: 'Twenty acoustic worlds.',
    body: 'Step inside a Cathedral, Concert Hall, Studio, Underwater, or Space. Supports custom WAV/AIFF impulse responses and Binaural 3D for headphones.',
    stats: ['20 Environments', 'Convolution IR', 'Binaural 3D'],
    accent: '#2DD4BF'
  },
  {
    index: '04',
    kicker: 'Driver-Free macOS Engine',
    title: 'Zero drivers. Zero lag.',
    body: 'Powered by native macOS Core Audio Process Taps. Volume keys keep working, CPU stays feather-light, and audio restores instantly if you quit.',
    stats: ['macOS 14.2+', 'Menu Bar First', 'Auto-Updates'],
    accent: '#A855F7'
  }
]

const MARQUEE_ITEMS = [
  'CATHEDRAL', 'CONCERT HALL', 'STUDIO', 'BASS BOOST', 'CLARITY',
  'UNDERWATER', 'SPACE', 'CROSSFEED', 'LIMITER', 'OPERA HOUSE', 'DREAM'
]

export default function App() {
  const [scrollProgress, setScrollProgress] = useState(0)
  const [latestVersion, setLatestVersion] = useState('v1.0.1')
  const rootRef = useRef<HTMLDivElement>(null)
  const progressRef = useRef<HTMLDivElement>(null)
  const trackWrapRef = useRef<HTMLDivElement>(null)
  const trackRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    fetch('https://api.github.com/repos/tonywei92/equinox-dsp/releases/latest')
      .then((r) => (r.ok ? r.json() : null))
      .then((d) => {
        if (d?.tag_name) setLatestVersion(d.tag_name)
      })
      .catch(() => {})
  }, [])

  useEffect(() => {
    const onScroll = () => {
      const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight)
      setScrollProgress(window.scrollY / max)
    }
    window.addEventListener('scroll', onScroll, { passive: true })
    onScroll()
    return () => window.removeEventListener('scroll', onScroll)
  }, [])

  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const ctx = gsap.context(() => {
      // Top scrubbed progress hairline
      if (progressRef.current) {
        gsap.to(progressRef.current, {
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

      // Hero kinetic entrance (on .hero-display wrapper so it never conflicts with scroll split)
      gsap.from('.hero-display', {
        y: 48,
        opacity: 0,
        duration: 0.95,
        ease: 'power4.out'
      })

      // Hero split-apart warp on scroll (explicit fromTo so starting opacity is always 1)
      gsap.fromTo(
        '.hero-line-1',
        { xPercent: 0, opacity: 1 },
        {
          xPercent: -18,
          opacity: 0,
          ease: 'none',
          immediateRender: false,
          scrollTrigger: { trigger: '.hero-stage', start: 'top top', end: 'bottom 20%', scrub: 0.5 }
        }
      )
      gsap.fromTo(
        '.hero-line-2',
        { xPercent: 0, opacity: 1 },
        {
          xPercent: 18,
          opacity: 0,
          ease: 'none',
          immediateRender: false,
          scrollTrigger: { trigger: '.hero-stage', start: 'top top', end: 'bottom 20%', scrub: 0.5 }
        }
      )
      gsap.fromTo(
        '.hero-bottom',
        { y: 0, opacity: 1 },
        {
          y: -60,
          opacity: 0,
          ease: 'none',
          immediateRender: false,
          scrollTrigger: { trigger: '.hero-stage', start: 'top top', end: 'bottom 30%', scrub: 0.5 }
        }
      )

      // Scrubbed kinetic marquee ribbon
      gsap.to('.marquee-inner', {
        xPercent: -35,
        ease: 'none',
        scrollTrigger: {
          trigger: '.marquee-band',
          start: 'top bottom',
          end: 'bottom top',
          scrub: 0.4
        }
      })

      // Pinned horizontal chapter gallery on desktop
      const mm = gsap.matchMedia()
      mm.add('(min-width: 861px)', () => {
        const track = trackRef.current
        const wrap = trackWrapRef.current
        if (!track || !wrap) return
        const totalMove = () => -(track.scrollWidth - window.innerWidth)

        gsap.to(track, {
          x: totalMove,
          ease: 'none',
          scrollTrigger: {
            trigger: wrap,
            pin: true,
            scrub: 0.85,
            end: () => `+=${Math.max(1200, track.scrollWidth - window.innerWidth)}`,
            invalidateOnRefresh: true
          }
        })
      })

      // Finale dramatic zoom-in reveal
      gsap.from('.finale-title', {
        scale: 0.78,
        y: 80,
        opacity: 0,
        ease: 'power3.out',
        scrollTrigger: {
          trigger: '.finale',
          start: 'top 85%',
          end: 'top 35%',
          scrub: 0.6
        }
      })
    }, rootRef)

    return () => ctx.revert()
  }, [])

  return (
    <div className="eq-root" ref={rootRef}>
      <div className="scroll-hairline" ref={progressRef} aria-hidden="true" />

      {/* Persistent 60fps GLSL 3D Harmonic Soundwave */}
      <div className="webgl-bg" aria-hidden="true">
        <EqualizerScene preset={HERO_PRESETS[0]} spatial={SPATIAL_DEMOS[0]} scrollProgress={scrollProgress} />
      </div>

      <header className="nav-bar">
        <a href="#" className="brand-name">Equinox</a>
        <div className="nav-right">
          <a href="#chapters" className="nav-link nav-hide-sm">Features</a>
          <a href="#download" className="nav-link">Download</a>
          <a href="https://github.com/tonywei92/equinox-dsp" target="_blank" rel="noreferrer" className="nav-pill">
            GitHub
          </a>
        </div>
      </header>

      {/* ACT 1: Monumental Kinetic Hero */}
      <section className="hero-stage">
        <div className="hero-top-grid">
          <div className="hero-display">
            <div className="line-mask">
              <h1 className="hero-line hero-line-1">Equalizer &amp;</h1>
            </div>
            <div className="line-mask">
              <h1 className="hero-line hero-line-2">Sound Effects</h1>
            </div>
          </div>

          <HeroEQVisual />
        </div>

        <div className="hero-bottom">
          <p className="hero-sub">
            10-band EQ, 8 real-time effects, and 20 3D spatial environments for every app on your Mac.
          </p>
          <div className="hero-cta">
            <a href="#download" className="cta-primary">Download {latestVersion}</a>
            <a href="https://github.com/tonywei92/equinox-dsp" target="_blank" rel="noreferrer" className="cta-outline">
              Open Source (GPL-3.0)
            </a>
          </div>
        </div>
      </section>

      {/* ACT 2: Kinetic Scroll-Scrubbed Marquee */}
      <section className="marquee-band" aria-hidden="true">
        <div className="marquee-inner">
          {[...MARQUEE_ITEMS, ...MARQUEE_ITEMS].map((word, i) => (
            <span key={i} className="marquee-word">
              {word}
            </span>
          ))}
        </div>
      </section>

      {/* ACT 3: Pinned Horizontal Feature Gallery */}
      <section id="chapters" className="horizontal-wrap" ref={trackWrapRef}>
        <div className="horizontal-track" ref={trackRef}>
          {CHAPTERS.map((ch) => (
            <article
              key={ch.index}
              className="chapter-slide"
              style={{ '--ch-accent': ch.accent } as React.CSSProperties}
            >
              <div className="chapter-top">
                <span className="chapter-num">{ch.index}</span>
                <span className="chapter-kicker">{ch.kicker}</span>
              </div>
              <h2 className="chapter-title">{ch.title}</h2>
              <p className="chapter-body">{ch.body}</p>
              <ChapterVisual index={ch.index} />
              <div className="chapter-stats">
                {ch.stats.map((st) => (
                  <span key={st} className="chapter-stat">{st}</span>
                ))}
              </div>
            </article>
          ))}
        </div>
      </section>

      {/* ACT 4: Dramatic Full-Bleed Download Finale */}
      <section id="download" className="finale">
        <p className="finale-kicker">macOS 14.2+ · Free &amp; Open Source · By tonywei92</p>
        <h2 className="finale-title">Get Equinox {latestVersion}</h2>
        <p className="finale-sub">
          Unzip, drag to Applications, and hear your Mac the way it was meant to sound.
        </p>
        <div className="finale-actions">
          <a
            href="https://github.com/tonywei92/equinox-dsp/releases/latest"
            target="_blank"
            rel="noreferrer"
            className="cta-primary cta-lg"
          >
            Download for macOS
          </a>
          <a href="https://ko-fi.com/tonysong" target="_blank" rel="noreferrer" className="cta-outline cta-lg">
            Support on Ko-fi
          </a>
        </div>
      </section>

      <footer className="eq-footer">
        <span>Equinox {latestVersion} · GNU GPL-3.0</span>
        <span>Created &amp; maintained by tonywei92</span>
      </footer>
    </div>
  )
}
