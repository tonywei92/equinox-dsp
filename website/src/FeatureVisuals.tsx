import React, { useEffect, useState } from 'react'

const BANDS = ['31', '62', '125', '250', '500', '1k', '2k', '4k', '8k', '16k']
const PRESET_CURVES: { name: string; levels: number[] }[] = [
  { name: 'Electronic', levels: [78, 74, 58, 42, 38, 52, 62, 72, 80, 84] },
  { name: 'Bass Boost', levels: [88, 84, 70, 58, 48, 48, 50, 54, 54, 50] },
  { name: 'Vocal', levels: [38, 42, 48, 58, 72, 82, 78, 66, 54, 46] },
  { name: 'Rock', levels: [74, 68, 58, 46, 40, 48, 62, 72, 76, 70] },
  { name: 'Movie', levels: [76, 70, 58, 50, 58, 66, 70, 66, 60, 56] }
]

/** Sleek live-animated 10-band EQ visual for the Hero stage */
export function HeroEQVisual() {
  const [idx, setIdx] = useState(0)

  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const id = window.setInterval(() => {
      setIdx((prev) => (prev + 1) % PRESET_CURVES.length)
    }, 2400)
    return () => window.clearInterval(id)
  }, [])

  const current = PRESET_CURVES[idx]

  return (
    <div className="hero-eq-console" aria-hidden="true">
      <div className="hero-eq-head">
        <span className="eq-dot" />
        <span className="eq-label">10-Band EQ</span>
        <span className="eq-badge">{current.name}</span>
      </div>
      <div className="hero-eq-bars">
        {BANDS.map((hz, i) => (
          <div key={hz} className="eq-col">
            <div className="eq-track">
              <div
                className="eq-fill"
                style={{ height: `${current.levels[i]}%` }}
              />
              <div
                className="eq-knob"
                style={{ bottom: `calc(${current.levels[i]}% - 6px)` }}
              />
            </div>
            <span className="eq-hz">{hz}</span>
          </div>
        ))}
      </div>
    </div>
  )
}

/** Custom vector UI preview for each of the 4 horizontal gallery chapters */
export function ChapterVisual({ index }: { index: string }) {
  if (index === '01') {
    return (
      <div className="ch-visual">
        <svg viewBox="0 0 360 110" className="eq-svg" aria-hidden="true">
          <defs>
            <linearGradient id="eqGrad" x1="0" y1="0" x2="1" y2="0">
              <stop offset="0%" stopColor="#FF5A1F" />
              <stop offset="50%" stopColor="#38BDF8" />
              <stop offset="100%" stopColor="#2DD4BF" />
            </linearGradient>
            <linearGradient id="eqFill" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#FF5A1F" stopOpacity="0.32" />
              <stop offset="100%" stopColor="#FF5A1F" stopOpacity="0.0" />
            </linearGradient>
          </defs>
          <line x1="0" y1="55" x2="360" y2="55" stroke="rgba(255,255,255,0.12)" strokeDasharray="4 4" />
          <path
            d="M0,34 C40,20 75,38 115,66 C155,86 195,62 235,44 C275,26 315,24 360,34 L360,110 L0,110 Z"
            fill="url(#eqFill)"
          />
          <path
            d="M0,34 C40,20 75,38 115,66 C155,86 195,62 235,44 C275,26 315,24 360,34"
            fill="none"
            stroke="url(#eqGrad)"
            strokeWidth="3"
            strokeLinecap="round"
          />
          {[
            [18, 29], [58, 26], [96, 52], [136, 74], [176, 70],
            [216, 52], [256, 36], [296, 27], [336, 30]
          ].map(([cx, cy], i) => (
            <circle key={i} cx={cx} cy={cy} r="4.5" fill="#F2F0EB" stroke="#FF5A1F" strokeWidth="2" />
          ))}
        </svg>
      </div>
    )
  }

  if (index === '02') {
    const items = [
      ['Bass Boost', true], ['Surround', false],
      ['Stereo Width', true], ['Loudness', false],
      ['Clarity', true], ['Compressor', false],
      ['Limiter', true], ['Crossfeed', true]
    ] as const
    return (
      <div className="ch-visual ch-fx-grid" aria-hidden="true">
        {items.map(([name, on]) => (
          <div key={name} className={`mini-pill ${on ? 'is-on' : ''}`}>
            <span className="mini-dot" />
            <span>{name}</span>
          </div>
        ))}
      </div>
    )
  }

  if (index === '03') {
    return (
      <div className="ch-visual ch-spatial-vis" aria-hidden="true">
        <div className="radar-rings">
          <span className="r-ring r1" />
          <span className="r-ring r2" />
          <span className="r-ring r3" />
          <span className="r-core" />
        </div>
        <div className="spatial-readout">
          <div className="sr-row"><span>Environment</span><strong>Cathedral</strong></div>
          <div className="sr-row"><span>Decay (RT60)</span><strong>6.2 s</strong></div>
          <div className="sr-row"><span>Binaural 3D</span><strong>Active</strong></div>
        </div>
      </div>
    )
  }

  return (
    <div className="ch-visual ch-menubar-vis" aria-hidden="true">
      <div className="fake-menubar">
        <span className="mb-apple"></span>
        <span className="mb-text">Equinox</span>
        <span className="mb-spacer" />
        <span className="mb-icon-active">
          <i /><i /><i />
        </span>
        <span className="mb-clock">100%</span>
      </div>
      <div className="mb-status-row">
        <span className="eq-dot" />
        <span>Core Audio Process Tap · MacBook Pro Speakers · 0% Drivers</span>
      </div>
    </div>
  )
}
