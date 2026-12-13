.SILENT:

top_module := $(notdir $(CURDIR))
ARGS ?=

vivado:
	mkdir -p verify/build/vivado
	vivado -mode batch -nojournal -log verify/build/vivado/vivado.log \
	  -source verify/vivado_build.tcl $(if $(ARGS),-tclargs $(ARGS)) > verify/build/vivado/console.txt 2>&1 \
	  || { tail -30 verify/build/vivado/vivado.log; exit 1; }
	@grep -q "All user specified timing constraints are met" verify/build/vivado/timing.rpt \
	  && echo "timing met" || { echo "TIMING NOT MET (verify/build/vivado/timing.rpt)"; exit 1; }
	
coverage:
	COVERAGE=1 WAVES=0 python3.12 verify/$(top_module).py
	mkdir -p verify/build/coverage
	verilator_coverage --write verify/build/coverage/merged.dat verify/sim_build/*/coverage.dat
	verilator_coverage --annotate verify/build/coverage/annotate --annotate-all verify/build/coverage/merged.dat

lint:
	verilator -Wall --lint-only src/*.sv

cocotb:
	WAVES=1 python3.12 verify/$(top_module).py

formal:
	sby -f -j 8 verify/$(top_module).sby

fast: lint coverage

#vivado to ensure that build is passed, maybe it is better be changed
full: lint coverage formal vivado

.PHONY: formal cocotb lint coverage vivado full fast