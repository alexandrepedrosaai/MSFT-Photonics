namespace Photonic.QuantumLink {
    import Std.Math.*;
    import Std.Convert.IntAsDouble;
    import Std.Intrinsic.*;
    import Std.Measurement.MResetZ;
    import Photonic.Optics as O;

    function ThermalOccupation(hz : Double, kelvin : Double) : Double {
        let x = O.Planck()*O.Positive(hz)/(O.Boltzmann()*O.Positive(kelvin));
        if x > 700.0 {
            let u = O.ExpReal(-x);
            return u/(1.0-u);
        }
        if x < 0.0001 { return 1.0/x-0.5+x/12.0; }
        return 1.0/(O.ExpReal(x)-1.0);
    }
    function NoiseAtOutput(inputNoise : Double, eta : Double) : Double {
        return O.Probability(eta)*O.Nonnegative(inputNoise);
    }
    function TransduceInputRef(signal : Double, eta : Double, nAddIn : Double) : Double {
        return O.Probability(eta)*(O.Nonnegative(signal)+O.Nonnegative(nAddIn));
    }
    function TransduceOutputRef(signal : Double, eta : Double, nAddOut : Double) : Double {
        return O.Probability(eta)*O.Nonnegative(signal)+O.Nonnegative(nAddOut);
    }
    function Cooperativity(g : Double, kappa : Double, gamma : Double) : Double {
        return 4.0*g*g/(O.Positive(kappa)*O.Positive(gamma));
    }
    function ConverterEfficiency(cm : Double, co : Double, em : Double, eo : Double) : Double {
        let m = O.Nonnegative(cm);
        let o = O.Nonnegative(co);
        let den = 1.0+m+o;
        return O.Probability(em)*O.Probability(eo)*4.0*m*o/(den*den);
    }
    function DarkVector(gm : Double, go : Double) : (Double, Double, Double) {
        let norm = O.Positive(Sqrt(gm*gm+go*go));
        return (go/norm, 0.0, -gm/norm);
    }
    function ConditionalSuccess(tx : Double, rx : Double, fiber : Double, coupling : Double, detection : Double) : Double {
        return O.Probability(tx)*O.Probability(rx)*O.Probability(fiber)*O.Probability(coupling)*O.Probability(detection);
    }
    function LinkHeuristic(eta : Double, coupling : Double, db : Double, error : Double) : Double {
        return O.Probability(eta)*O.Probability(coupling)*O.DbTransmission(db)*(1.0-O.Probability(error));
    }
    function PlusFidelity(tS : Double, t2S : Double) : Double {
        return (1.0+O.ExpReal(-O.Nonnegative(tS)/O.Positive(t2S)))/2.0;
    }
    function AcceptedRate(attemptHz : Double, success : Double, accepted : Double) : Double {
        return O.Nonnegative(attemptHz)*O.Probability(success)*O.Probability(accepted);
    }
    operation MixExcitation(theta : Double, source : Qubit, dest : Qubit) : Unit is Adj {
        // Real rotation in the single-excitation sector; also preserves |00>.
        CNOT(dest,source);
        Controlled Ry([source],(2.0*theta,dest));
        CNOT(dest,source);
    }
    operation PureLoss(eta : Double, signal : Qubit, vacuumEnv : Qubit) : Unit {
        MixExcitation(ArcCos(Sqrt(O.Probability(eta))), signal, vacuumEnv);
    }
    operation DualRailShot(eta : Double, theta : Double, phi : Double, phase : Double) : (Result, Result, Result, Result) {
        // Environment is measured to expose loss; equal rail attenuation preserves the conditioned state.
        use rail = Qubit[2];
        use env = Qubit[2];
        X(rail[0]);
        MixExcitation(theta/2.0, rail[0], rail[1]);
        R1(phi,rail[1]);
        PureLoss(eta,rail[0],env[0]);
        PureLoss(eta,rail[1],env[1]);
        R1(phase,rail[1]);
        R1(-phi,rail[1]);
        Adjoint MixExcitation(theta/2.0,rail[0],rail[1]);
        return (MResetZ(rail[0]),MResetZ(rail[1]),MResetZ(env[0]),MResetZ(env[1]));
    }
    operation Rxx(angle : Double, a : Qubit, b : Qubit) : Unit is Adj + Ctl {
        within { H(a); H(b); CNOT(a,b); }
        apply { Rz(angle,b); }
    }
    operation Ryy(angle : Double, a : Qubit, b : Qubit) : Unit is Adj + Ctl {
        within { Adjoint S(a); Adjoint S(b); H(a); H(b); CNOT(a,b); }
        apply { Rz(angle,b); }
    }
    operation Exchange(angle : Double, a : Qubit, b : Qubit) : Unit is Adj {
        Rxx(angle,a,b);
        Ryy(angle,a,b);
    }
    operation DarkPassageShot(area : Double, steps : Int) : (Result, Result, Result) {
        // Counterintuitive resonant STIRAP pulses, finite symmetric Trotter split.
        if steps < 1 or steps > 2048 { fail "Passage steps outside [1,2048]."; }
        let strength = O.Nonnegative(area)/IntAsDouble(steps);
        use modes = Qubit[3];
        X(modes[0]);
        for j in 0..steps-1 {
            let angle = 1.5707963267948966*(IntAsDouble(j)+0.5)/IntAsDouble(steps);
            let gm = strength*Sin(angle);
            let go = strength*Cos(angle);
            Exchange(gm/2.0,modes[0],modes[1]);
            Exchange(go,modes[1],modes[2]);
            Exchange(gm/2.0,modes[0],modes[1]);
        }
        return (MResetZ(modes[0]),MResetZ(modes[1]),MResetZ(modes[2]));
    }
}
