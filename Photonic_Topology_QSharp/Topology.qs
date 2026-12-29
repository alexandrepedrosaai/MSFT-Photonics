namespace Photonic.Topology {
    import Std.Math.*;
    import Std.Core.Length;
    import Std.Convert.IntAsDouble;
    import Std.Intrinsic.*;
    import Std.Measurement.MResetZ;
    import Photonic.Optics as O;
    import Photonic.QuantumLink as Q;

    function Hbar() : Double { return O.Planck()/O.TwoPi(); }
    function BilinearOnOccupation(occupation : Int) : Int {
        if occupation != 0 and occupation != 1 { fail "Occupation must be 0 or 1."; }
        // c=(gamma_0+i gamma_1)/2, i gamma_0 gamma_1 = 2n-1.
        return 2*occupation-1;
    }
    function FermionParity(occupation : Int) : Int { return -BilinearOnOccupation(occupation); }
    function KitaevBulk(kA : Double, mu : Double, hopping : Double, pairing : Double) : Double {
        let z = -mu-2.0*hopping*Cos(kA);
        let y = 2.0*pairing*Sin(kA);
        return Sqrt(z*z+y*y);
    }
    function ClassDInvariant(mu : Double, hopping : Double, pairing : Double) : Int {
        let edge = 2.0*O.Positive(hopping);
        let m0 = -mu-edge;
        let mpi = -mu+edge;
        if m0 == 0.0 or mpi == 0.0 { return 0; }
        if pairing == 0.0 and AbsD(mu) < edge { return 0; }
        return (m0 < 0.0) != (mpi < 0.0) ? -1 | 1;
    }
    function SplittingEnvelope(scale : Double, lengthM : Double, xiM : Double) : Double {
        return O.Nonnegative(scale)*O.ExpReal(-O.Nonnegative(lengthM)/O.Positive(xiM));
    }
    function SignedSplitting(scale : Double, lengthM : Double, xiM : Double, kf : Double, phase : Double) : Double {
        return SplittingEnvelope(scale,lengthM,xiM)*Cos(kf*lengthM+phase);
    }
    function ThermalActivation(gapJ : Double, kelvin : Double) : Double {
        return O.ExpReal(-O.Nonnegative(gapJ)/(O.Boltzmann()*O.Positive(kelvin)));
    }
    function ErrorDuring(rateHz : Double, durationS : Double) : Double {
        return O.OneMinusExpNeg(O.Nonnegative(rateHz)*O.Nonnegative(durationS));
    }
    function DiracCone(pInvM : Double, effectiveVelocity : Double, massEnergyJ : Double) : Double {
        // Positive massive Dirac-type BdG branch; pInvM is wave number, not physical momentum.
        let kinetic = Hbar()*O.Positive(effectiveVelocity)*pInvM;
        return Sqrt(kinetic*kinetic+massEnergyJ*massEnergyJ);
    }
    function KitaevLinearization(muJ : Double, hoppingJ : Double, pairingJ : Double, spacingM : Double, nearPi : Bool) : (Double, Double) {
        // Local k.p expansion about k=0 or pi/a. Return signed slope velocity and mass energy.
        let sign = nearPi ? -1.0 | 1.0;
        return (sign*2.0*pairingJ*O.Positive(spacingM)/Hbar(), -muJ-sign*2.0*hoppingJ);
    }
    function DiracWallXi(velocity : Double, massInsideJ : Double, massOutsideJ : Double) : (Double, Double) {
        if massInsideJ == 0.0 or massOutsideJ == 0.0 or ((massInsideJ < 0.0) == (massOutsideJ < 0.0)) { fail "Jackiw-Rebbi envelope needs a mass sign change."; }
        let hv = Hbar()*O.Positive(velocity);
        return (hv/AbsD(massInsideJ), hv/AbsD(massOutsideJ));
    }
    function DiracWallDensity(xM : Double, velocity : Double, massLeftJ : Double, massRightJ : Double) : Double {
        let (xiL,xiR) = DiracWallXi(velocity,massLeftJ,massRightJ);
        let side = xM < 0.0 ? xiL | xiR;
        return 2.0/(xiL+xiR)*O.ExpReal(-2.0*AbsD(xM)/side);
    }
    function SshBand(kA : Double, intra : Double, inter : Double) : Double {
        let x = O.Nonnegative(intra)+O.Nonnegative(inter)*Cos(kA);
        let y = inter*Sin(kA);
        return Sqrt(x*x+y*y);
    }
    function SshWinding(intra : Double, inter : Double) : Int {
        let a = O.Nonnegative(intra);
        let b = O.Nonnegative(inter);
        if a == b { return -1; } // gap closing: invariant undefined
        return b > a ? 1 | 0;
    }
    function SshEdgeWeights(cells : Int, intra : Double, inter : Double) : Double[] {
        // Truncated semi-infinite left-edge profile; not an exact finite-chain eigenstate.
        if cells < 1 or cells > 4096 or SshWinding(intra,inter) != 1 { fail "Expected topological SSH termination."; }
        let ratio = (intra/inter)*(intra/inter);
        mutable weights = [0.0, size = cells];
        mutable value = 1.0;
        mutable norm = 0.0;
        for j in 0..cells-1 {
            set weights w/= j <- value;
            set norm += value;
            set value *= ratio;
        }
        for j in 0..cells-1 { set weights w/= j <- weights[j]/norm; }
        return weights;
    }
    operation KitaevStep(mu : Double, t : Double, d : Double, dt : Double, sites : Qubit[]) : Unit {
        // Dimensionless t, d, mu and dt, or coherent reciprocal units with hbar=1.
        // H = mu/2 sum Z - (t+d)/2 sum XX - (t-d)/2 sum YY, open boundary.
        let n = Length(sites);
        for s in sites { Rz(mu*dt/2.0,s); }
        for j in 0..n-2 { Q.Rxx(-(t+d)*dt/2.0,sites[j],sites[j+1]); }
        for j in 0..n-2 { Q.Ryy(-(t-d)*dt,sites[j],sites[j+1]); }
        for j in n-2..-1..0 { Q.Rxx(-(t+d)*dt/2.0,sites[j],sites[j+1]); }
        for s in sites { Rz(mu*dt/2.0,s); }
    }
    operation KitaevShot(n : Int, mu : Double, t : Double, d : Double, duration : Double, steps : Int) : Result[] {
        if n < 2 or n > 12 or steps < 1 or steps > 2048 { fail "Kitaev simulator bounds exceeded."; }
        use sites = Qubit[n];
        let dt = O.Nonnegative(duration)/IntAsDouble(steps);
        for _ in 1..steps { KitaevStep(mu,t,d,dt,sites); }
        mutable measured = [Zero, size = n];
        for j in 0..n-1 { set measured w/= j <- MResetZ(sites[j]); }
        return measured;
    }
    operation BraidA(q : Qubit) : Unit is Adj {
        // B01=e^(pi gamma0 gamma1/4), gamma0 gamma1=i Z0.
        Rz(-1.5707963267948966,q);
    }
    operation BraidB(a : Qubit, b : Qubit) : Unit is Adj {
        // B12=e^(pi gamma1 gamma2/4), gamma1 gamma2=i X0 X1.
        Q.Rxx(-1.5707963267948966,a,b);
    }
    operation BraidOrderEcho(referenceOrder : Bool) : (Result, Result) {
        // Prepare via A then B or B then A; undo A then B in both arms.
        // Uniformly even total occupation; mismatch is not merely a global phase.
        use q = Qubit[2];
        if referenceOrder { BraidA(q[0]); BraidB(q[0],q[1]); }
        else { BraidB(q[0],q[1]); BraidA(q[0]); }
        Adjoint BraidB(q[0],q[1]);
        Adjoint BraidA(q[0]);
        return (MResetZ(q[0]),MResetZ(q[1]));
    }
    operation BraidRelationEcho() : (Result, Result) {
        // Braid-group relation ABA = BAB in the encoded model.
        use q = Qubit[2];
        BraidA(q[0]); BraidB(q[0],q[1]); BraidA(q[0]);
        Adjoint BraidB(q[0],q[1]); Adjoint BraidA(q[0]); Adjoint BraidB(q[0],q[1]);
        return (MResetZ(q[0]),MResetZ(q[1]));
    }
    operation BraidAzureKernel() : (Result, Result) {
        // This result-only gate circuit, not the fiber simulation, is the Azure QIR export.
        return BraidOrderEcho(false);
    }
}
