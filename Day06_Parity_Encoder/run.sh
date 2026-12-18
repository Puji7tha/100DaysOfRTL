#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export LIB="${LIB:-$HOME/pdk/nangate45_slow.lib}"
mkdir -p sim

simulate() {
    {
        iverilog -g2012 -Wall -s tb_parity_encoder -o sim/parity_encoder.out \
            rtl/parity_encoder.v tb/tb_parity_encoder.v &&
        vvp sim/parity_encoder.out
    } 2>&1 | tee sim/parity_encoder-sim.log
}

synthesize() {
    yosys -p 'tcl synth/map.tcl' 2>&1 | tee sim/parity_encoder-synth.log
}

analyze_timing() {
    if [[ ! -s sim/parity_encoder-mapped.v ]]; then
        echo "Missing mapped netlist. Run ./run.sh synth first." >&2
        return 1
    fi
    sta -no_init -exit sta/report.tcl 2>&1 | tee sim/parity_encoder-sta.log
    # OpenSTA 2.0.17 can exit successfully after a Tcl error.
    if grep -q '^Error:' sim/parity_encoder-sta.log; then
        return 1
    fi
}

case "${1:-}" in
    sim)   simulate ;;
    synth) synthesize ;;
    sta)   analyze_timing ;;
    all)   simulate; synthesize; analyze_timing ;;
    *) echo "Usage: $0 {sim|synth|sta|all}" >&2; exit 2 ;;
esac
