"""Flat-directory QDK launcher. All physics and quantum operations live in Q#."""
import argparse
from collections import Counter
from datetime import datetime, timezone
import json
import math
from pathlib import Path
from uuid import uuid4

from qdk import qsharp

ROOT = Path(__file__).resolve().parent
CORE = ('Optics.qs', 'Mosaic.qs', 'QuantumLink.qs', 'Topology.qs', 'Platform.qs')
KERNEL = 'Photonic.Topology.BraidAzureKernel()'
OPTICS = 'Photonic.Optics.'
MOSAIC = 'Photonic.Mosaic.'
LINK = 'Photonic.QuantumLink.'
TOPO = 'Photonic.Topology.'
PLATFORM = 'Photonic.Platform.'

def initialize(base=False, full=False):
    qsharp.init(target_profile=qsharp.TargetProfile.Base if base else qsharp.TargetProfile.Unrestricted)
    files = CORE + (('Regression.qs',) if full else ())
    for name in files:
        qsharp.eval((ROOT / name).read_text(encoding='utf-8'))

def read(expression):
    return qsharp.eval(expression)

def histogram(expression, shots):
    return dict(sorted(Counter(''.join('1' if bit == qsharp.Result.One else '0' for bit in row)
                               for row in (qsharp.eval(expression) for _ in range(shots))).items()))

def require(condition, message):
    if not condition:
        raise AssertionError(message)

def tests(full):
    initialize(full=full)
    qsharp.set_quantum_seed(1729)
    checks = 0
    def test(condition, label):
        nonlocal checks
        require(condition, label)
        checks += 1
    def close(x, y, rel=1e-10, abs_=1e-13):
        return math.isclose(x, y, rel_tol=rel, abs_tol=abs_)
    theta, rs, rp, ts, tp = read(OPTICS+'Fresnel(1.0, 1.5, 0.0)')
    test(theta == 0 and close(rs, .04) and close(rp, .04), 'Normal incidence')
    test(close(rs+ts,1) and close(rp+tp,1), 'Interface power conservation')
    test(read(OPTICS+'Fresnel(1.5,1.0,1.0)')[1:] == (1.,1.,0.,0.), 'Total internal reflection control case')
    test(close(read(OPTICS+'Fresnel(1.0,1.5,0.982793723247329)')[2],0.), 'Brewster zero')
    for fn, args in [(OPTICS+'Delay','1.0, 0.0'), (OPTICS+'CapillaryIndices','1.0,1.0,0.00001,2.4'),
                     (MOSAIC+'MixingMatrix','8,0.3,0.9'), (LINK+'DarkVector','0.0,0.0'),
                     (TOPO+'DiracWallXi','100.0,1.0e-22,1.0e-22')]:
        try:
            read(fn+'('+args+')')
        except qsharp.QSharpError:
            test(True, 'Rejected invalid input: '+fn)
        else:
            test(False, 'Accepted invalid input: '+fn)
    field, flux = read(OPTICS+'PeriodicYee([1.0,0.0,0.0],[0.0,0.0,0.0],0.5,1)')
    test(field == [0.5,0.25,0.25] and flux == [0.5,0.0,-0.5], 'Yee stencil')
    field, flux = read(OPTICS+'PeriodicYee([1.0,0.0,0.0],[0.0,0.0,0.0],0.5,64)')
    test(close(sum(field),1) and close(sum(flux),0), 'Periodic invariants')
    test(close(read(OPTICS+'SlabWallReflectance(1.0,1.5,0.0,5.0e-7,1.5e-6,false)'),0.), 'Slab resonance')
    report = read(PLATFORM+'FiberReport(1000.0,1.55e-6,1.00027,15.0e-6,3.5e-7,0.25)')
    test(report[0] < report[1] and report[2] < 299792458. and 0.30 < report[4] < 0.33, 'Phase/group distinction and delay gain')
    test(report[5] > 0.9 and report[6] > 0.9 and 0 < report[8] < 1, 'Grazing wall and finite end-to-end loss')
    test(read(MOSAIC+'GrossRate(100, 2.0e9)') == 2e11, 'MOSAIC gross rate reference')
    test(read(MOSAIC+'ReceivedLanes(Photonic.Mosaic.MixingMatrix(3,0.1,0.8),[0.0,1.0,0.0])') == [0.1,0.8,0.1], 'Passive crosstalk orientation')
    a, b = [read(LINK+expr) for expr in ('TransduceInputRef(10.0,0.3,2.0)','TransduceOutputRef(10.0,0.3,0.6)')]
    test(close(a,b) and close(a,3.6), 'Noise-reference equivalence')
    a, b, c = read(LINK+'DarkVector(3.0,4.0)')
    test(b == 0 and close(3*a+4*c,0) and close(a*a+c*c,1), 'Dark cancellation and normalization')
    test(read(TOPO+'BilinearOnOccupation(0)') == -1 and read(TOPO+'FermionParity(0)') == 1, 'Parity convention')
    test([read(TOPO+f'ClassDInvariant({mu},1.0,0.7)') for mu in ('0.0','2.0','3.0')] == [-1,0,1], 'Class D transition')
    test(read(TOPO+'ClassDInvariant(0.0,1.0,0.0)') == 0, 'Gapless unpaired chain')
    test(close(sum(read(TOPO+'SshEdgeWeights(16,0.4,1.0)')),1), 'SSH normalization')
    test(close(read(TOPO+'DiracCone(0.0,100.0,-1.0e-22)'),1e-22,abs_=1e-35), 'Dirac rest gap')
    test(histogram(TOPO+'BraidOrderEcho(true)',32) == {'00':32},'Identical braid word echo')
    test(histogram(TOPO+'BraidRelationEcho()',32) == {'00':32}, 'Adjacent braid relation')
    braid = histogram(KERNEL,1024)
    test(set(braid) == {'00','11'} and 0.42 < braid['11']/1024 < 0.58, 'Braid noncommutativity within even parity')
    unit = histogram(LINK+'DualRailShot(1.0,1.2,0.4,0.0)',32)
    test(unit == {'1000':32}, 'Unit-transmission state echo')
    phase = histogram(LINK+'DualRailShot(1.0,1.5707963267948966,0.9,3.141592653589793)',32)
    test(phase == {'0100':32}, 'Phase flip maps plus to minus')
    loss = histogram(LINK+'DualRailShot(0.42,1.2,0.4,0.0)',1024)
    test(set(loss) <= {'1000','0010','0001'} and 0.34 < loss.get('1000',0)/1024 < 0.50, 'Pure loss and conditional state fidelity')
    dark = histogram(LINK+'DarkPassageShot(20.0,64)',256)
    test(set(dark) <= {'100','010','001'} and dark.get('001',0) >= 230, 'Adiabatic transfer and excitation conservation')
    aligned = histogram(TOPO+'KitaevShot(2,0.0,1.0,1.0,1.5707963267948966,1)',32)
    test(aligned == {'11':32}, 'Kitaev solvable XX limit')
    hopping = histogram(TOPO+'KitaevShot(2,0.0,1.0,0.0,1.5707963267948966,1)',32)
    test(hopping == {'00':32}, 'No pairing: vacuum remains vacuum')
    cases = read('Photonic.Regression.All()') if full else 0
    print(json.dumps({'status':'pass','targeted_checks':checks,'generated_assertions':cases,
                      'braid_outcomes':braid,'dual_rail_outcomes':loss,'dark_passage_outcomes':dark},indent=2))

def demo(shots, output):
    initialize()
    qsharp.set_quantum_seed(25640377)
    def fields(keys, expr):
        return dict(zip(keys.split(), read(PLATFORM+expr), strict=True))
    fiber = fields('phase_index group_index group_speed_m_s delay_s delay_gain_vs_smf wall_rs wall_rp total_loss_db transmission',
                   'FiberReport(1000.0,1.55e-6,1.00027,15.0e-6,3.5e-7,0.25)')
    mosaic = fields('gross_bps payload_bps power_w energy_per_payload_bit_j photons_per_one ber_toy iid_frame_success',
                    'ClassicalReport(100,2.0e9,1.1e-8,5.2e-7,4.5,0.000003)')
    link = fields('optical_segment_transmission success_probability plus_fidelity_dephasing_only accepted_throughput_hz article_style_heuristic',
                  'QuantumReport(1000.0,0.25,0.30,0.30,0.00002,0.0001)')
    terminal = fields('effective_velocity_m_s mass_energy_j xi_left_m xi_right_m positive_energy_j splitting_estimate_j', 'TerminalReport()')
    eta = repr(link['success_probability'])
    record = {'schema_version':1, 'run_id':str(uuid4()), 'timestamp_utc':datetime.now(timezone.utc).isoformat(),
              'evidence_kind':'simulation_with_illustrative_inputs', 'backend':'local_qdk_sparse', 'shots':shots,
              'fiber':fiber, 'mosaic':mosaic, 'transduction_link':link, 'terminal':terminal,
              'circuits':{'braid_echo':histogram(KERNEL,shots),
                          'link_pure_loss_only':histogram(LINK+f'DualRailShot({eta},1.5707963267948966,0.0,0.0)',shots),
                          'dark_passage':histogram(LINK+'DarkPassageShot(20.0,64)',shots)}}
    output.write_text(json.dumps(record,allow_nan=False)+'\n',encoding='utf-8')
    print(json.dumps(record,indent=2,allow_nan=False))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command',required=True)
    t = sub.add_parser('test'); t.add_argument('--full',action='store_true')
    d = sub.add_parser('demo'); d.add_argument('--shots',type=int,default=1024); d.add_argument('--out',type=Path,default=Path('run.ndjson'))
    q = sub.add_parser('qir'); q.add_argument('--out',type=Path,default=Path('braid.ll'))
    args = parser.parse_args()
    if args.command == 'test':
        tests(args.full)
    elif args.command == 'demo':
        if not 1 <= args.shots <= 100000:
            parser.error('--shots must lie in [1,100000]')
        demo(args.shots,args.out)
    else:
        initialize(base=True)
        program = qsharp.compile(KERNEL)
        args.out.write_text(str(program),encoding='utf-8')
        print('Base-profile QIR written:',args.out)

if __name__ == '__main__':
    main()
