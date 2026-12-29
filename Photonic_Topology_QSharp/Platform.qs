namespace Photonic.Platform {
    import Std.Math.*;
    import Photonic.Optics as O;
    import Photonic.Mosaic as M;
    import Photonic.QuantumLink as Q;
    import Photonic.Topology as T;

    function FiberReport(lengthM : Double, lambdaM : Double, gasIndex : Double, radiusM : Double, wallM : Double, alphaDbKm : Double) : Double[] {
        let (phaseIndex, groupIndex) = O.CapillaryIndices(gasIndex,lambdaM,radiusM,2.404825557695773);
        let theta = ArcCos(2.404825557695773*lambdaM/(O.TwoPi()*gasIndex*radiusM));
        // theta is the angle from the normal, not the angle from the axis.
        let rs = O.SlabWallReflectance(gasIndex,1.45,theta,wallM,lambdaM,false);
        let rp = O.SlabWallReflectance(gasIndex,1.45,theta,wallM,lambdaM,true);
        let budget = O.TotalLossDb(alphaDbKm,lengthM,0.4,0.5,0.1);
        return [phaseIndex,groupIndex,O.GroupSpeed(groupIndex),O.Delay(lengthM,groupIndex),O.DelayGain(groupIndex,1.468),rs,rp,budget,O.DbTransmission(budget)];
    }
    function ClassicalReport(lanes : Int, laneBps : Double, powerPerLaneW : Double, lambdaM : Double, pathDb : Double, xtalk : Double) : Double[] {
        // Distinct MicroLED/MCF path. Using an alternative HCF segment needs a separate adapter/calibration.
        let gross = M.GrossRate(lanes,laneBps);
        let payload = M.PayloadRate(lanes,laneBps,0.9,0.97,0.999);
        let txPower = M.ElectricalPower(lanes,laneBps,1.8e-12,0.4);
        let photons = O.PhotonFlux(O.OpticalPower(powerPerLaneW,pathDb),lambdaM)/O.Positive(laneBps);
        let photons0 = photons*O.Probability(xtalk);
        let ber = M.OokBerOneClick(photons0,photons+photons0,0.65,0.00001);
        return [gross,payload,txPower,M.EnergyPerPayloadBit(txPower,payload),photons,ber,M.FrameSuccessIid(ber,12000)];
    }
    function QuantumReport(lengthM : Double, alphaDbKm : Double, tx : Double, rx : Double, timeS : Double, t2S : Double) : Double[] {
        let db = O.TotalLossDb(alphaDbKm,lengthM,0.4,0.5,0.1);
        let fiber = O.DbTransmission(db);
        let eta = Q.ConditionalSuccess(tx,rx,fiber,0.9,0.8);
        let f = Q.PlusFidelity(timeS,t2S);
        return [fiber,eta,f,Q.AcceptedRate(1000.0,eta,1.0),Q.LinkHeuristic(tx,0.9,db,0.00038)];
    }
    function TerminalReport() : Double[] {
        let (v,m) = T.KitaevLinearization(-2.2e-22,1.0e-22,0.6e-22,2.0e-8,false);
        let (left,right) = T.DiracWallXi(v,-m,m);
        return [v,m,left,right,T.DiracCone(1.0e6,v,m),T.SplittingEnvelope(1.0e-22,1.0e-6,right)];
    }
}
