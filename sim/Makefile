# ============================================================
# ModelSim / QuestaSim Makefile
# Project : Automated Syringe Pump Supervisor
# Location: sim/Makefile
# ============================================================

WORK_LIB   := work
TOP_MODULE := tb_syringe_supervisor_top
FILELIST   := filelist.f
WLF_FILE   := syringe_waveform.wlf

VLOG_FLAGS := +acc
VSIM_FLAGS := -voptargs=+acc

.PHONY: all compile sim wave gui view clean help

all: clean compile sim

compile:
	rm -rf $(WORK_LIB)
	vlib $(WORK_LIB)
	vmap $(WORK_LIB) $(WORK_LIB)
	vlog $(VLOG_FLAGS) -work $(WORK_LIB) -f $(FILELIST)

sim:
	vsim -c $(VSIM_FLAGS) -wlf $(WLF_FILE) $(WORK_LIB).$(TOP_MODULE) \
	-do "log -r /*; run -all; quit -f"

wave: clean compile
	vsim -gui -onfinish stop $(VSIM_FLAGS) -wlf $(WLF_FILE) $(WORK_LIB).$(TOP_MODULE) \
	-do "log -r /*; add wave -divider SYSTEM; add wave sim:/$(TOP_MODULE)/clk sim:/$(TOP_MODULE)/rst_n; add wave -divider WATCHDOG; add wave sim:/$(TOP_MODULE)/dut/u_watchdog_core_3stage/*; add wave -divider OUTPUTS; add wave sim:/$(TOP_MODULE)/irq_req sim:/$(TOP_MODULE)/nmi_req sim:/$(TOP_MODULE)/safe_mode_req sim:/$(TOP_MODULE)/motor_disable sim:/$(TOP_MODULE)/reset_out; add wave -divider MOTOR_DOSE; add wave sim:/$(TOP_MODULE)/motor_step sim:/$(TOP_MODULE)/motor_dir sim:/$(TOP_MODULE)/motor_enable_feedback sim:/$(TOP_MODULE)/infusion_active sim:/$(TOP_MODULE)/step_count sim:/$(TOP_MODULE)/delivered_ul_x1000; add wave -divider FAULT_STATUS; add wave sim:/$(TOP_MODULE)/fault_log_valid sim:/$(TOP_MODULE)/fault_state sim:/$(TOP_MODULE)/stage_state sim:/$(TOP_MODULE)/status_word sim:/$(TOP_MODULE)/status_led; run -all; wave zoom full"

gui: wave

view:
	vsim -view $(WLF_FILE)

clean:
	rm -rf $(WORK_LIB)
	rm -f transcript
	rm -f vsim.wlf
	rm -f $(WLF_FILE)
	rm -f *.wlf
	rm -f *.log

help:
	@echo "Usage:"
	@echo "  make compile   Compile RTL and testbench"
	@echo "  make sim       Run terminal simulation and generate syringe_waveform.wlf"
	@echo "  make wave      Compile, open GUI, add waves, run simulation"
	@echo "  make gui       Same as make wave"
	@echo "  make view      Open generated waveform"
	@echo "  make clean     Clean generated files"
