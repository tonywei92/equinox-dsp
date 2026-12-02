import Foundation

/// Standard 10-band graphic EQ center frequencies in Hz.
public enum EQConstants {
    public static let bandFrequencies: [Double] = [
        31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000
    ]
    public static let bandLabels: [String] = [
        "31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"
    ]
    public static let bandCount: Int = 10
    public static let minGainDB: Float = -12.0
    public static let maxGainDB: Float = 12.0
    public static let defaultQ: Double = 1.4142135623730951 // sqrt(2), 1-octave bandwidth
}

/// Normalized biquad filter coefficients (a0 = 1.0).
public struct BiquadCoefficients: Equatable, Sendable {
    public var b0: Double
    public var b1: Double
    public var b2: Double
    public var a1: Double
    public var a2: Double

    public static let identity = BiquadCoefficients(b0: 1, b1: 0, b2: 0, a1: 0, a2: 0)

    public init(b0: Double, b1: Double, b2: Double, a1: Double, a2: Double) {
        self.b0 = b0
        self.b1 = b1
        self.b2 = b2
        self.a1 = a1
        self.a2 = a2
    }

    /// RBJ Audio EQ Cookbook: Peaking EQ filter.
    public static func peaking(sampleRate: Double, frequency: Double, q: Double, gainDB: Double) -> BiquadCoefficients {
        guard sampleRate > 0, frequency > 0, frequency < sampleRate * 0.499 else { return .identity }
        if abs(gainDB) < 0.001 { return .identity }

        let a = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let alpha = sin(w0) / (2.0 * max(q, 0.1))

        let b0 = 1.0 + alpha * a
        let b1 = -2.0 * cosW0
        let b2 = 1.0 - alpha * a
        let a0 = 1.0 + alpha / a
        let a1 = -2.0 * cosW0
        let a2 = 1.0 - alpha / a

        let invA0 = 1.0 / a0
        return BiquadCoefficients(
            b0: b0 * invA0,
            b1: b1 * invA0,
            b2: b2 * invA0,
            a1: a1 * invA0,
            a2: a2 * invA0
        )
    }

    /// RBJ Audio EQ Cookbook: Low-shelf filter.
    public static func lowShelf(sampleRate: Double, frequency: Double, slope: Double = 0.707, gainDB: Double) -> BiquadCoefficients {
        guard sampleRate > 0, frequency > 0, frequency < sampleRate * 0.499 else { return .identity }
        if abs(gainDB) < 0.001 { return .identity }

        let a = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let alpha = (sinW0 / 2.0) * sqrt((a + 1.0 / a) * (1.0 / max(slope, 0.1) - 1.0) + 2.0)
        let twoSqrtAAlpha = 2.0 * sqrt(a) * alpha

        let b0 = a * ((a + 1.0) - (a - 1.0) * cosW0 + twoSqrtAAlpha)
        let b1 = 2.0 * a * ((a - 1.0) - (a + 1.0) * cosW0)
        let b2 = a * ((a + 1.0) - (a - 1.0) * cosW0 - twoSqrtAAlpha)
        let a0 = (a + 1.0) + (a - 1.0) * cosW0 + twoSqrtAAlpha
        let a1 = -2.0 * ((a - 1.0) + (a + 1.0) * cosW0)
        let a2 = (a + 1.0) + (a - 1.0) * cosW0 - twoSqrtAAlpha

        let invA0 = 1.0 / a0
        return BiquadCoefficients(
            b0: b0 * invA0,
            b1: b1 * invA0,
            b2: b2 * invA0,
            a1: a1 * invA0,
            a2: a2 * invA0
        )
    }

    /// RBJ Audio EQ Cookbook: High-shelf filter.
    public static func highShelf(sampleRate: Double, frequency: Double, slope: Double = 0.707, gainDB: Double) -> BiquadCoefficients {
        guard sampleRate > 0, frequency > 0, frequency < sampleRate * 0.499 else { return .identity }
        if abs(gainDB) < 0.001 { return .identity }

        let a = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let alpha = (sinW0 / 2.0) * sqrt((a + 1.0 / a) * (1.0 / max(slope, 0.1) - 1.0) + 2.0)
        let twoSqrtAAlpha = 2.0 * sqrt(a) * alpha

        let b0 = a * ((a + 1.0) + (a - 1.0) * cosW0 + twoSqrtAAlpha)
        let b1 = -2.0 * a * ((a - 1.0) + (a + 1.0) * cosW0)
        let b2 = a * ((a + 1.0) + (a - 1.0) * cosW0 - twoSqrtAAlpha)
        let a0 = (a + 1.0) - (a - 1.0) * cosW0 + twoSqrtAAlpha
        let a1 = 2.0 * ((a - 1.0) - (a + 1.0) * cosW0)
        let a2 = (a + 1.0) - (a - 1.0) * cosW0 - twoSqrtAAlpha

        let invA0 = 1.0 / a0
        return BiquadCoefficients(
            b0: b0 * invA0,
            b1: b1 * invA0,
            b2: b2 * invA0,
            a1: a1 * invA0,
            a2: a2 * invA0
        )
    }

    /// RBJ Audio EQ Cookbook: 2nd-order Low-pass filter.
    public static func lowPass(sampleRate: Double, frequency: Double, q: Double = 0.7071) -> BiquadCoefficients {
        guard sampleRate > 0, frequency > 0, frequency < sampleRate * 0.499 else { return .identity }

        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let alpha = sin(w0) / (2.0 * max(q, 0.1))

        let b0 = (1.0 - cosW0) * 0.5
        let b1 = 1.0 - cosW0
        let b2 = (1.0 - cosW0) * 0.5
        let a0 = 1.0 + alpha
        let a1 = -2.0 * cosW0
        let a2 = 1.0 - alpha

        let invA0 = 1.0 / a0
        return BiquadCoefficients(
            b0: b0 * invA0,
            b1: b1 * invA0,
            b2: b2 * invA0,
            a1: a1 * invA0,
            a2: a2 * invA0
        )
    }

    /// RBJ Audio EQ Cookbook: 2nd-order All-pass filter (for phase spatialization).
    public static func allPass(sampleRate: Double, frequency: Double, q: Double = 0.7071) -> BiquadCoefficients {
        guard sampleRate > 0, frequency > 0, frequency < sampleRate * 0.499 else { return .identity }

        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let alpha = sin(w0) / (2.0 * max(q, 0.1))

        let b0 = 1.0 - alpha
        let b1 = -2.0 * cosW0
        let b2 = 1.0 + alpha
        let a0 = 1.0 + alpha
        let a1 = -2.0 * cosW0
        let a2 = 1.0 - alpha

        let invA0 = 1.0 / a0
        return BiquadCoefficients(
            b0: b0 * invA0,
            b1: b1 * invA0,
            b2: b2 * invA0,
            a1: a1 * invA0,
            a2: a2 * invA0
        )
    }

    /// Exact magnitude response in linear amplitude at a given frequency.
    public func magnitudeResponse(at frequency: Double, sampleRate: Double) -> Double {
        let w = 2.0 * Double.pi * frequency / sampleRate
        let phi = pow(sin(w * 0.5), 2.0)

        let numTerm1 = pow(b0 + b1 + b2, 2.0)
        let numTerm2 = 4.0 * (b0 * b1 + 4.0 * b0 * b2 + b1 * b2) * phi
        let numTerm3 = 16.0 * b0 * b2 * phi * phi
        let numerator = max(0.0, numTerm1 - numTerm2 + numTerm3)

        let denTerm1 = pow(1.0 + a1 + a2, 2.0)
        let denTerm2 = 4.0 * (a1 + 4.0 * a2 + a1 * a2) * phi
        let denTerm3 = 16.0 * a2 * phi * phi
        let denominator = max(1e-20, denTerm1 - denTerm2 + denTerm3)

        return sqrt(numerator / denominator)
    }
}

/// Real-time-safe stereo Direct Form II Transposed biquad filter.
/// Zero allocations, inlineable per-sample processing.
public struct StereoBiquad {
    public var coeffs: BiquadCoefficients
    private var z1L: Double = 0
    private var z2L: Double = 0
    private var z1R: Double = 0
    private var z2R: Double = 0

    public init(coeffs: BiquadCoefficients = .identity) {
        self.coeffs = coeffs
    }

    @inline(__always)
    public mutating func reset() {
        z1L = 0; z2L = 0
        z1R = 0; z2R = 0
    }

    @inline(__always)
    public mutating func process(left: Double, right: Double) -> (Double, Double) {
        let outL = coeffs.b0 * left + z1L
        z1L = coeffs.b1 * left - coeffs.a1 * outL + z2L
        z2L = coeffs.b2 * left - coeffs.a2 * outL

        let outR = coeffs.b0 * right + z1R
        z1R = coeffs.b1 * right - coeffs.a1 * outR + z2R
        z2R = coeffs.b2 * right - coeffs.a2 * outR

        return (outL, outR)
    }
}

/// Single-channel Direct Form II Transposed biquad filter.
public struct MonoBiquad {
    public var coeffs: BiquadCoefficients
    private var z1: Double = 0
    private var z2: Double = 0

    public init(coeffs: BiquadCoefficients = .identity) {
        self.coeffs = coeffs
    }

    @inline(__always)
    public mutating func reset() {
        z1 = 0; z2 = 0
    }

    @inline(__always)
    public mutating func process(_ x: Double) -> Double {
        let y = coeffs.b0 * x + z1
        z1 = coeffs.b1 * x - coeffs.a1 * y + z2
        z2 = coeffs.b2 * x - coeffs.a2 * y
        return y
    }
}
