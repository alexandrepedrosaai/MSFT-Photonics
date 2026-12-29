namespace Photonic.Optics {
    import Std.Math.*;
    import Std.Convert.IntAsDouble;
    import Std.Core.Length;

    function LightSpeed() : Double { return 299792458.0; }
    function Planck() : Double { return 6.62607015e-34; }
    function Boltzmann() : Double { return 1.380649e-23; }
    function ExpReal(x : Double) : Double { return 2.718281828459045 ^ x; }
    function TwoPi() : Double { return 6.283185307179586; }
    function Positive(x : Double) : Double {
        if not (x > 0.0 and x <= 1.0e300) { fail "Expected a finite positive value."; }
        return x;
    }
    function Nonnegative(x : Double) : Double {
        if not (x >= 0.0 and x <= 1.0e300) { fail "Expected a finite nonnegative value."; }
        return x;
    }
    function Probability(x : Double) : Double {
        if not (x >= 0.0 and x <= 1.0) { fail "Expected a probability in [0, 1]."; }
        return x;
    }
    function Clamp01(x : Double) : Double {
        if x < 0.0 { return 0.0; }
        if x > 1.0 { return 1.0; }
        return x;
    }
    function OneMinusExpNeg(x : Double) : Double {
        if x < 0.0001 { return x * (1.0 - x * (0.5 - x * (1.0/6.0 - x/24.0))); }
        return 1.0 - ExpReal(-x);
    }
    function Frequency(wavelengthM : Double) : Double { return LightSpeed() / Positive(wavelengthM); }
    function PhotonEnergy(wavelengthM : Double) : Double { return Planck() * Frequency(wavelengthM); }
    function PhotonFlux(powerW : Double, wavelengthM : Double) : Double { return Nonnegative(powerW) / PhotonEnergy(wavelengthM); }
    function PhaseRad(neff : Double, lengthM : Double, wavelengthM : Double) : Double {
        return TwoPi() * Positive(neff) * Nonnegative(lengthM) / Positive(wavelengthM);
    }
    function GroupSpeed(ng : Double) : Double { return LightSpeed() / Positive(ng); }
    function Delay(lengthM : Double, ng : Double) : Double { return Nonnegative(lengthM) / GroupSpeed(ng); }
    function DelayGain(ngHcf : Double, ngSmf : Double) : Double { return 1.0 - Positive(ngHcf)/Positive(ngSmf); }
    function PathDelay(propagation : Double, trx : Double, switching : Double, protocol : Double, queue : Double, serial : Double) : Double {
        return Nonnegative(propagation) + Nonnegative(trx) + Nonnegative(switching) + Nonnegative(protocol) + Nonnegative(queue) + Nonnegative(serial);
    }
    function DbTransmission(db : Double) : Double { return ExpReal(-0.23025850929940458 * Nonnegative(db)); }
    function TotalLossDb(alphaDbKm : Double, lengthM : Double, connectorDb : Double, wireBondDb : Double, bendDb : Double) : Double {
        return Nonnegative(alphaDbKm)*Nonnegative(lengthM)/1000.0 + Nonnegative(connectorDb) + Nonnegative(wireBondDb) + Nonnegative(bendDb);
    }
    function OpticalPower(powerW : Double, db : Double) : Double { return Nonnegative(powerW) * DbTransmission(db); }
    function PoyntingPlaneWave(ePeak : Double, n : Double) : Double {
        // Time average for a nonmagnetic, lossless, homogeneous medium.
        return 0.5 * 8.8541878188e-12 * LightSpeed() * Positive(n) * ePeak * ePeak;
    }
    function FieldSample(amplitude : Double, k : Double, x : Double, omega : Double, timeS : Double, phase : Double) : Double {
        return amplitude * Cos(k*x - omega*timeS + phase);
    }
    function TwoBeam(i1 : Double, i2 : Double, visibility : Double, phase : Double) : Double {
        let a = Nonnegative(i1);
        let b = Nonnegative(i2);
        return a + b + 2.0*Probability(visibility)*Sqrt(a*b)*Cos(phase);
    }
    function Fresnel(n1 : Double, n2 : Double, theta : Double) : (Double, Double, Double, Double, Double) {
        // (theta transmitted, Rs, Rp, Ts, Tp), nonmagnetic transparent half-spaces.
        let ni = Positive(n1);
        let nt = Positive(n2);
        if not (theta >= 0.0 and theta < 1.5707963267948966) { fail "Incidence is measured from the surface normal."; }
        let ratio = ni * Sin(theta) / nt;
        if ratio >= 1.0 { return (1.5707963267948966, 1.0, 1.0, 0.0, 0.0); }
        let ci = Cos(theta);
        let ct = Sqrt(1.0 - ratio*ratio);
        let rs = (ni*ci - nt*ct)/(ni*ci + nt*ct);
        let rp = (nt*ci - ni*ct)/(nt*ci + ni*ct);
        return (ArcSin(ratio), rs*rs, rp*rp, 1.0-rs*rs, 1.0-rp*rp);
    }
    function SlabWallReflectance(nCore : Double, nWall : Double, theta : Double, thicknessM : Double, lambdaM : Double, pPol : Bool) : Double {
        // Symmetric lossless core/glass/core planar film. Not a full-vector HCF solver.
        if not (nWall > nCore and nCore > 0.0) { fail "This wall model requires glass index above core index."; }
        let (thetaGlass, rs, rp, _, _) = Fresnel(nCore, nWall, theta);
        let delta = TwoPi()*nWall*Positive(thicknessM)*Cos(thetaGlass)/Positive(lambdaM);
        let r = pPol ? rp | rs;
        let s = Sin(delta);
        let term = 4.0*r*s*s;
        return term/((1.0-r)*(1.0-r)+term);
    }
    function WallResonance(thicknessM : Double, nCore : Double, nWall : Double, order : Int) : Double {
        if nWall <= nCore or order <= 0 { fail "Require a higher index wall and positive resonance order."; }
        return 2.0*Positive(thicknessM)*Sqrt(nWall*nWall-Positive(nCore)*nCore)/IntAsDouble(order);
    }
    function CapillaryIndices(nCore : Double, wavelengthM : Double, radiusM : Double, modeRoot : Double) : (Double, Double) {
        // Capillary beta = sqrt((nCore*k0)^2-(u/a)^2); core n is fixed in this derivative.
        let n = Positive(nCore);
        let ratio = Positive(modeRoot)*Positive(wavelengthM)/(TwoPi()*Positive(radiusM));
        if ratio >= n { fail "Mode is below cutoff in the capillary approximation."; }
        let phaseIndex = Sqrt(n*n - ratio*ratio);
        return (phaseIndex, n*n/phaseIndex);
    }
    function GrazingBounceLossDbKm(reflectance : Double, radiusM : Double, theta : Double) : Double {
        // Diagnostic only: ray crosses the diameter between wall strikes.
        let r = Probability(reflectance);
        if r <= 0.0 or not (theta > 0.0 and theta < 1.5707963267948966) { fail "Require nonzero reflectance and a forward propagating ray."; }
        let axialM = 2.0*Positive(radiusM)*Tan(theta);
        return -4342.944819032518*Log(r)/axialM;
    }
    function GaussianPulseWidth(fieldSigmaS : Double, beta2 : Double, lengthM : Double) : Double {
        // Envelope A(t)=exp(-t^2/(2 sigma^2)); beta2 in s^2/m; no nonlinear effects.
        let s = Positive(fieldSigmaS);
        let chirp = beta2*Nonnegative(lengthM)/(s*s);
        return s*Sqrt(1.0+chirp*chirp);
    }
    function GroupDelayVariation(beta2 : Double, lengthM : Double, deltaOmega : Double) : Double {
        return beta2*Nonnegative(lengthM)*deltaOmega;
    }
    function GaussianLateralCoupling(offsetM : Double, modeRadiusM : Double) : Double {
        let d = offsetM/Positive(modeRadiusM);
        return ExpReal(-d*d);
    }
    function GratingCoupling(peak : Double, deltaLambda : Double, powerFwhm : Double) : Double {
        let d = deltaLambda/Positive(powerFwhm);
        return Probability(peak)*ExpReal(-2.772588722239781*d*d);
    }
    function PeriodicYee(initialE : Double[], initialH : Double[], courant : Double, steps : Int) : (Double[], Double[]) {
        // Normalized 1D Maxwell staggered-grid solver. H scaled by the wave impedance.
        // H[i] is at i+1/2 spatially and staggered by half a time step; periodic boundaries.
        let n = Length(initialE);
        if n < 3 or n > 4096 or Length(initialH) != n or steps < 0 or steps > 2048 { fail "Unsupported grid or step count."; }
        if not (courant > 0.0 and courant <= 1.0) { fail "Courant must lie in (0,1]."; }
        mutable e = initialE;
        mutable h = initialH;
        for _ in 1 .. steps {
            for i in 0 .. n-1 {
                let right = (i+1)%n;
                set h w/= i <- h[i] - courant*(e[right]-e[i]);
            }
            for i in 0 .. n-1 {
                let left = (i+n-1)%n;
                set e w/= i <- e[i] - courant*(h[i]-h[left]);
            }
        }
        return (e,h);
    }
}
