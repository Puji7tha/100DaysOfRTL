#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p sim
iverilog -Wall -g2012 -s tb_decoder -o sim/test rtl/decoder.v tb/tb_decoder.v
vvp sim/test +waves
yosys -V
for top in decoder decoder_compare; do
    yosys -l "sim/$top.log" -p "read_verilog rtl/decoder.v; synth -top $top; check -assert; stat; ltp"
    if [[ -n "${LIB:-}" ]]; then
        export TOP="$top" LIB
        yosys -p "tcl synth/map.tcl" | tee "sim/$top-map.log"
        sta -exit sta/report.tcl | tee "sim/$top-sta.log"
    fi
done
