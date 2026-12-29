namespace Photonic.Mosaic {
    import Std.Math.*;
    import Std.Core.Length;
    import Std.Convert.IntAsDouble;
    import Photonic.Optics as O;

    function GrossRate(lanes : Int, laneBps : Double) : Double {
        if lanes < 0 or lanes > 65536 { fail "Unsupported lane count."; }
        return IntAsDouble(lanes)*O.Nonnegative(laneBps);
    }
    function PayloadRate(lanes : Int, laneBps : Double, fec : Double, protocol : Double, availability : Double) : Double {
        return GrossRate(lanes,laneBps)*O.Probability(fec)*O.Probability(protocol)*O.Probability(availability);
    }
    function Serialization(bytes : Int, laneBps : Double) : Double {
        if bytes < 0 { fail "Negative byte length."; }
        return 8.0*IntAsDouble(bytes)/O.Positive(laneBps);
    }
    function ElectricalPower(lanes : Int, laneBps : Double, joulesPerGrossBit : Double, fixedW : Double) : Double {
        return GrossRate(lanes,laneBps)*O.Nonnegative(joulesPerGrossBit) + O.Nonnegative(fixedW);
    }
    function EnergyPerPayloadBit(powerW : Double, payloadBps : Double) : Double {
        return O.Nonnegative(powerW)/O.Positive(payloadBps);
    }
    function Amdahl(part : Double, speedup : Double) : Double {
        let f = O.Probability(part);
        return 1.0/(1.0-f+f/O.Positive(speedup));
    }
    function MicroLedSmallSignal(fHz : Double, cornerHz : Double) : Double {
        // Illustrative one-pole intensity-modulation response. Returns amplitude magnitude.
        let x = O.Nonnegative(fHz)/O.Positive(cornerHz);
        return 1.0/Sqrt(1.0+x*x);
    }
    function CurrentToPhotonsPerBit(currentA : Double, externalQuantumEfficiency : Double, rate : Double) : Double {
        return O.Nonnegative(currentA)*O.Probability(externalQuantumEfficiency)/(1.602176634e-19*O.Positive(rate));
    }
    function MixingMatrix(lanes : Int, neighborLeak : Double, desired : Double) : Double[][] {
        // Column j is the optical power sent by source j; undelivered power is a loss.
        if lanes < 1 or lanes > 128 { fail "Matrix limited to 1..128 lanes."; }
        let c = O.Probability(neighborLeak);
        let d = O.Probability(desired);
        if d+2.0*c > 1.0 { fail "Model would create power."; }
        mutable matrix = [[0.0], size = lanes];
        for r in 0..lanes-1 {
            mutable row = [0.0, size = lanes];
            for s in 0..lanes-1 {
                let offset = AbsI(r-s);
                set row w/= s <- offset == 0 ? d | (offset == 1 ? c | 0.0);
            }
            set matrix w/= r <- row;
        }
        return matrix;
    }
    function ReceivedLanes(matrix : Double[][], launchW : Double[]) : Double[] {
        let n = Length(matrix);
        if n != Length(launchW) or n < 1 or n > 128 { fail "Expected a square transfer matrix."; }
        mutable delivered = [0.0, size = n];
        for j in 0..n-1 {
            mutable columnSum = 0.0;
            for i in 0..n-1 {
                if Length(matrix[i]) != n { fail "Expected a square transfer matrix."; }
                let coeff = O.Probability(matrix[i][j]);
                set columnSum += coeff;
                set delivered w/= i <- delivered[i] + coeff*O.Nonnegative(launchW[j]);
            }
            if columnSum > 1.000000000001 { fail "Coupling coefficients violate passivity."; }
        }
        return delivered;
    }
    function ClickProbability(meanSignal : Double, efficiency : Double, darkMean : Double) : Double {
        return O.OneMinusExpNeg(O.Nonnegative(meanSignal)*O.Probability(efficiency)+O.Nonnegative(darkMean));
    }
    function OokBerOneClick(photons0 : Double, photons1 : Double, eta : Double, darkMean : Double) : Double {
        // Equal priors; declare one iff a threshold detector clicks. Not a MOSAIC BER calibration.
        let pFalse = ClickProbability(photons0, eta, darkMean);
        let pMiss = O.ExpReal(-(O.Nonnegative(photons1)*O.Probability(eta)+O.Nonnegative(darkMean)));
        return 0.5*(pFalse+pMiss);
    }
    function FrameSuccessIid(ber : Double, bits : Int) : Double {
        if bits < 0 { fail "Bit count cannot be negative."; }
        let p = O.Probability(ber);
        if bits == 0 { return 1.0; }
        if p == 1.0 { return 0.0; }
        let logSurvival = p < 0.00001 ? -p*(1.0+p*(0.5+p/3.0)) | Log(1.0-p);
        return O.ExpReal(IntAsDouble(bits)*logSurvival);
    }
}
