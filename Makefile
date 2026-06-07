# Define variables
VIVADO = vivado
SIM_PATH = script/sim_script.tcl
SYNTH_PATH = script/synth_script.tcl   
POST_SYNT_PATH = script/post_synth_script.tcl   

# Default target
all: clean

# Target per avviare la simulazione
run-sim:
	@echo "Running behavioural simulation..."
	$(VIVADO) -mode batch -source $(SIM_PATH)
run-post-synth:
	@echo "Running post synthesis simulation..."
	$(VIVADO) -mode batch -source $(POST_SYNT_PATH)

synth:
	@echo "Running synthesis..."
	$(VIVADO) -mode batch -source $(SYNTH_PATH)

# Target per pulire i file generati
clean:
	@echo "Cleaning simulation files..."
	@rm -rf *.jou *.log *.wdb *.pb *.sim

.PHONY: all simulate clean
