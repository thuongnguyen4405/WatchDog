//------------------------------------------------------------------------------
// Testbench   : tb_syringe_supervisor_top
// Project     : Automated Syringe Pump Supervisor
// Role        : ASIC-style countdown watchdog fault injection testbench.
//------------------------------------------------------------------------------

`timescale 1ns/1ps

module tb_syringe_supervisor_top;

reg clk;
reg rst_n;
reg uart_rx;
wire uart_tx;
reg mcu_kick;
reg motor_step;
reg motor_dir;
reg motor_enable_feedback;
reg infusion_active;
reg limit_switch;
reg oc_fault;
reg emergency_stop;

wire irq_req;
wire nmi_req;
wire reset_out;
wire safe_mode_req;
wire motor_disable;
wire fault_log_valid;
wire [3:0] fault_state;
wire [1:0] stage_state;
wire [15:0] status_word;
wire [3:0] status_led;
wire [31:0] step_count;
wire [63:0] delivered_ul_x1000;

localparam integer CYCLES_PER_MS = 100;
localparam integer TICK_PERIOD_MS     = 50;
localparam integer WINDOW_TIME_MS     = 10;
localparam integer TIMER1_TIMEOUT_MS  = 50;
localparam integer TIMER2_TIMEOUT_MS  = 10;
localparam integer TIMER3_TIMEOUT_MS  = 15;
localparam integer IRQ_WIDTH_MS       = 5;
localparam integer NMI_WIDTH_MS       = 5;
localparam integer RESET_WIDTH_MS     = 20;

localparam integer WINDOW_TIME_CYCLES    = WINDOW_TIME_MS    * CYCLES_PER_MS;
localparam integer TIMER1_TIMEOUT_CYCLES = TIMER1_TIMEOUT_MS * CYCLES_PER_MS;
localparam integer TIMER2_TIMEOUT_CYCLES = TIMER2_TIMEOUT_MS * CYCLES_PER_MS;
localparam integer TIMER3_TIMEOUT_CYCLES = TIMER3_TIMEOUT_MS * CYCLES_PER_MS;
localparam integer IRQ_WIDTH_CYCLES      = IRQ_WIDTH_MS      * CYCLES_PER_MS;
localparam integer NMI_WIDTH_CYCLES      = NMI_WIDTH_MS      * CYCLES_PER_MS;
localparam integer RESET_WIDTH_CYCLES    = RESET_WIDTH_MS    * CYCLES_PER_MS;

integer pass_count;
integer fail_count;

reg irq_req_d;
reg nmi_req_d;
reg reset_out_d;
reg safe_mode_req_d;
reg motor_disable_d;

reg irq_seen;
reg nmi_seen;
reg reset_seen;
reg safe_seen;
reg motor_disable_seen;

integer irq_high_cnt;
integer nmi_high_cnt;
integer reset_high_cnt;
integer irq_last_width;
integer nmi_last_width;
integer reset_last_width;

syringe_supervisor_top dut (
    .clk                   (clk),
    .rst_n                 (rst_n),
    .uart_rx               (uart_rx),
    .uart_tx               (uart_tx),
    .mcu_kick              (mcu_kick),
    .motor_step            (motor_step),
    .motor_dir             (motor_dir),
    .motor_enable_feedback (motor_enable_feedback),
    .infusion_active       (infusion_active),
    .limit_switch          (limit_switch),
    .oc_fault              (oc_fault),
    .emergency_stop        (emergency_stop),
    .irq_req               (irq_req),
    .nmi_req               (nmi_req),
    .reset_out             (reset_out),
    .safe_mode_req         (safe_mode_req),
    .motor_disable         (motor_disable),
    .fault_log_valid       (fault_log_valid),
    .fault_state           (fault_state),
    .stage_state           (stage_state),
    .status_word           (status_word),
    .status_led            (status_led),
    .step_count            (step_count),
    .delivered_ul_x1000    (delivered_ul_x1000)
);

syringe_pump_monitor u_monitor (
    .clk                   (clk),
    .rst_n                 (rst_n),
    .mcu_kick              (mcu_kick),
    .irq_req               (irq_req),
    .nmi_req               (nmi_req),
    .reset_out             (reset_out),
    .safe_mode_req         (safe_mode_req),
    .motor_disable         (motor_disable),
    .motor_step            (motor_step),
    .motor_dir             (motor_dir),
    .motor_enable_feedback (motor_enable_feedback),
    .infusion_active       (infusion_active),
    .fault_log_valid       (fault_log_valid),
    .fault_state           (fault_state),
    .stage_state           (stage_state),
    .status_word           (status_word),
    .status_led            (status_led),
    .step_count            (step_count),
    .delivered_ul_x1000    (delivered_ul_x1000)
);

initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        irq_req_d          <= 1'b0;
        nmi_req_d          <= 1'b0;
        reset_out_d        <= 1'b0;
        safe_mode_req_d    <= 1'b0;
        motor_disable_d    <= 1'b0;
        irq_seen           <= 1'b0;
        nmi_seen           <= 1'b0;
        reset_seen         <= 1'b0;
        safe_seen          <= 1'b0;
        motor_disable_seen <= 1'b0;
        irq_high_cnt       <= 0;
        nmi_high_cnt       <= 0;
        reset_high_cnt     <= 0;
        irq_last_width     <= 0;
        nmi_last_width     <= 0;
        reset_last_width   <= 0;
    end else begin
        irq_req_d       <= irq_req;
        nmi_req_d       <= nmi_req;
        reset_out_d     <= reset_out;
        safe_mode_req_d <= safe_mode_req;
        motor_disable_d <= motor_disable;

        if (irq_req && !irq_req_d) irq_seen <= 1'b1;
        if (nmi_req && !nmi_req_d) nmi_seen <= 1'b1;
        if (reset_out && !reset_out_d) reset_seen <= 1'b1;
        if (safe_mode_req && !safe_mode_req_d) safe_seen <= 1'b1;
        if (motor_disable && !motor_disable_d) motor_disable_seen <= 1'b1;

        if (irq_req) irq_high_cnt <= irq_high_cnt + 1;
        else if (irq_req_d) begin irq_last_width <= irq_high_cnt; irq_high_cnt <= 0; end

        if (nmi_req) nmi_high_cnt <= nmi_high_cnt + 1;
        else if (nmi_req_d) begin nmi_last_width <= nmi_high_cnt; nmi_high_cnt <= 0; end

        if (reset_out) reset_high_cnt <= reset_high_cnt + 1;
        else if (reset_out_d) begin reset_last_width <= reset_high_cnt; reset_high_cnt <= 0; end
    end
end

task wait_cycles;
    input integer num_cycles;
    integer i;
    begin
        for (i = 0; i < num_cycles; i = i + 1) @(posedge clk);
    end
endtask

task wait_ms;
    input integer num_ms;
    begin
        wait_cycles(num_ms * CYCLES_PER_MS);
    end
endtask

task clear_event_flags;
    begin
        irq_seen           = 1'b0;
        nmi_seen           = 1'b0;
        reset_seen         = 1'b0;
        safe_seen          = 1'b0;
        motor_disable_seen = 1'b0;
        irq_high_cnt       = 0;
        nmi_high_cnt       = 0;
        reset_high_cnt     = 0;
        irq_last_width     = 0;
        nmi_last_width     = 0;
        reset_last_width   = 0;
    end
endtask

task check_pass;
    input [1023:0] msg;
    begin pass_count = pass_count + 1; $display("[PASS] %0s", msg); end
endtask

task check_fail;
    input [1023:0] msg;
    begin fail_count = fail_count + 1; $display("[FAIL] %0s", msg); end
endtask

task check_bit;
    input [1023:0] name;
    input actual;
    input expected;
    begin
        if (actual === expected) check_pass(name);
        else begin check_fail(name); $display("       Expected=%0b Actual=%0b", expected, actual); end
    end
endtask

task check_int;
    input [1023:0] name;
    input integer actual;
    input integer expected;
    begin
        if (actual == expected) check_pass(name);
        else begin check_fail(name); $display("       Expected=%0d Actual=%0d", expected, actual); end
    end
endtask

task apply_reset;
    begin
        uart_rx               = 1'b1;
        mcu_kick              = 1'b0;
        motor_step            = 1'b0;
        motor_dir             = 1'b1;
        motor_enable_feedback = 1'b1;
        infusion_active       = 1'b0;
        limit_switch          = 1'b0;
        oc_fault              = 1'b0;
        emergency_stop        = 1'b0;
        rst_n                 = 1'b0;
        wait_cycles(20);
        rst_n                 = 1'b1;
        wait_cycles(20);
        clear_event_flags();
    end
endtask

task configure_baseline;
    begin
        dut.u_config_registers.wdt_enable            = 1'b0;
        dut.u_config_registers.timer1_reload         = TIMER1_TIMEOUT_CYCLES;
        dut.u_config_registers.timer1_window         = WINDOW_TIME_CYCLES;
        dut.u_config_registers.timer2_reload         = TIMER2_TIMEOUT_CYCLES;
        dut.u_config_registers.timer3_reload         = TIMER3_TIMEOUT_CYCLES;
        dut.u_config_registers.irq_pulse_width       = IRQ_WIDTH_CYCLES;
        dut.u_config_registers.nmi_pulse_width       = NMI_WIDTH_CYCLES;
        dut.u_config_registers.reset_pulse_width     = RESET_WIDTH_CYCLES;
        dut.u_config_registers.irq_enable            = 1'b1;
        dut.u_config_registers.nmi_enable            = 1'b1;
        dut.u_config_registers.reset_enable          = 1'b1;
        dut.u_config_registers.motor_disable_enable  = 1'b1;
        dut.u_config_registers.fault_log_enable      = 1'b1;
        dut.u_config_registers.external_fault_enable = 1'b1;
        dut.u_config_registers.safe_cfg              = 32'h0000_0001;
        dut.u_config_registers.ul_per_step_x1000     = 32'd1650;
        wait_cycles(5);
        dut.u_config_registers.wdt_enable            = 1'b1;
        $display("[%0t] CONFIG: T1=%0dms WINDOW=%0dms T2=%0dms T3=%0dms", $time, TIMER1_TIMEOUT_MS, WINDOW_TIME_MS, TIMER2_TIMEOUT_MS, TIMER3_TIMEOUT_MS);
    end
endtask

task send_mcu_tick;
    begin
        @(posedge clk);
        mcu_kick = 1'b1;
        wait_cycles(3);
        mcu_kick = 1'b0;
        wait_cycles(1);
    end
endtask

task send_motor_steps;
    input integer num_steps;
    integer i;
    begin
        for (i = 0; i < num_steps; i = i + 1) begin
            motor_step = 1'b1;
            wait_cycles(20);
            motor_step = 1'b0;
            wait_cycles(20);
        end
    end
endtask

task send_clear_fault;
    begin
        force dut.u_config_registers.clear_fault_pulse = 1'b1;
        wait_cycles(2);
        release dut.u_config_registers.clear_fault_pulse;
        wait_cycles(2);
    end
endtask

task scenario_0_golden_run;
    begin
        $display("\n============================================================");
        $display("SCENARIO 0: GOLDEN RUN / NORMAL OPERATION");
        $display("============================================================");
        apply_reset(); configure_baseline();
        infusion_active = 1'b1;
        send_mcu_tick();
        wait_ms(20); send_motor_steps(10); wait_ms(24);
        if (!irq_req && !nmi_req && !reset_out && !safe_mode_req && !motor_disable) check_pass("S0: no fault outputs before valid 45ms tick"); else check_fail("S0: unexpected fault output");
        send_mcu_tick();
        wait_ms(20); send_motor_steps(10); wait_ms(24);
        send_mcu_tick();
        wait_ms(5);
        check_bit("S0: IRQ inactive", irq_seen, 1'b0);
        check_bit("S0: NMI inactive", nmi_seen, 1'b0);
        check_bit("S0: RST inactive", reset_seen, 1'b0);
        check_bit("S0: MOTOR_DISABLE inactive", motor_disable, 1'b0);
    end
endtask

task scenario_1_irq_recovery;
    begin
        $display("\n============================================================");
        $display("SCENARIO 1: SOFTWARE RECOVERY THROUGH IRQ");
        $display("============================================================");
        apply_reset(); configure_baseline();
        infusion_active = 1'b1;
        send_mcu_tick();
        wait_ms(20);
        $display("[%0t] FAULT INJECTION: I2C stuck, MCU stops TICK", $time);
        wait_ms(35);
        check_bit("S1: IRQ triggered by Timer1 timeout", irq_seen, 1'b1);
        check_bit("S1: NMI not triggered yet", nmi_seen, 1'b0);
        check_bit("S1: MOTOR_DISABLE inactive before Timer2", motor_disable, 1'b0);
        wait_ms(2);
        send_clear_fault();
        send_mcu_tick();
        wait_ms(6);
        check_int("S1: IRQ width 5ms", irq_last_width, IRQ_WIDTH_CYCLES);
        check_bit("S1: NMI not triggered after recovery", nmi_seen, 1'b0);
        check_bit("S1: RST not triggered after recovery", reset_seen, 1'b0);
        check_bit("S1: MOTOR_DISABLE remains inactive", motor_disable, 1'b0);
        check_bit("S1: Stage is NORMAL", stage_state == 2'd0, 1'b1);
    end
endtask

task scenario_2_3_nmi_and_reset;
    begin
        $display("\n============================================================");
        $display("SCENARIO 2: HARDWARE INTERLOCK BY NMI");
        $display("SCENARIO 3: FAULT LOG DELAY AND SAFE RESET");
        $display("============================================================");
        apply_reset(); configure_baseline();
        infusion_active = 1'b1;
        send_mcu_tick();
        wait_ms(30);
        $display("[%0t] FAULT INJECTION: HardFault, no more TICK", $time);
        wait_ms(25);
        check_bit("S2: IRQ triggered", irq_seen, 1'b1);
        wait_ms(2);
        check_int("S2: IRQ width 5ms", irq_last_width, IRQ_WIDTH_CYCLES);
        wait_ms(8);
        check_bit("S2: NMI triggered", nmi_seen, 1'b1);
        check_bit("S2: SAFE_MODE active", safe_mode_req, 1'b1);
        check_bit("S2: MOTOR_DISABLE active", motor_disable, 1'b1);
        wait_ms(6);
        check_int("S2: NMI width 5ms", nmi_last_width, NMI_WIDTH_CYCLES);
        send_motor_steps(3);
        wait_ms(12);
        check_bit("S3: RST triggered", reset_seen, 1'b1);
        check_bit("S3: fault log valid", fault_log_valid, 1'b1);
        check_bit("S3: motor locked during reset", motor_disable, 1'b1);
        wait_ms(25);
        check_int("S3: RST width 20ms", reset_last_width, RESET_WIDTH_CYCLES);
        check_bit("S3: motor locked after reset release", motor_disable, 1'b1);
        check_bit("S3: safe mode latched", safe_mode_req, 1'b1);
    end
endtask

task scenario_4_early_tick;
    begin
        $display("\n============================================================");
        $display("SCENARIO 4: EARLY TICK WINDOW FAULT");
        $display("============================================================");
        apply_reset(); configure_baseline();
        infusion_active = 1'b1;
        send_mcu_tick();
        wait_ms(5);
        send_mcu_tick();
        wait_ms(1);
        check_bit("S4: Early TICK generates IRQ", irq_seen, 1'b1);
        check_bit("S4: core fault is EARLY_TICK", dut.u_watchdog_core_3stage.core_fault_state == 4'd8, 1'b1);
        check_bit("S4: stage moves to IRQ", stage_state == 2'd1, 1'b1);
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    $display("\n============================================================");
    $display("AUTOMATED SYRINGE PUMP SUPERVISOR");
    $display("ASIC-STYLE COUNTDOWN WATCHDOG FAULT INJECTION TEST");
    $display("============================================================");
    scenario_0_golden_run();
    scenario_1_irq_recovery();
    scenario_2_3_nmi_and_reset();
    scenario_4_early_tick();
    $display("\n============================================================");
    $display("TEST SUMMARY: PASS=%0d FAIL=%0d", pass_count, fail_count);
    $display("============================================================");
    if (fail_count == 0) $display("RESULT: ALL SCENARIOS PASSED"); else $display("RESULT: TEST FAILED");
    wait_cycles(1000);
    $finish;
end

endmodule
