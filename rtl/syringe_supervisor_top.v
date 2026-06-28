//------------------------------------------------------------------------------
// Module      : syringe_supervisor_top
// Project     : Automated Syringe Pump Supervisor
// Description : Top-level FPGA safety supervisor for syringe pump system.
//------------------------------------------------------------------------------

module syringe_supervisor_top (
    input  wire        clk,
    input  wire        rst_n,

    // PC configuration UART
    input  wire        uart_rx,
    output wire        uart_tx,

    // MCU heartbeat
    input  wire        mcu_kick,

    // Motor driver / actuator observation
    input  wire        motor_step,
    input  wire        motor_dir,
    input  wire        motor_enable_feedback,
    input  wire        infusion_active,

    // Safety external sensors
    input  wire        limit_switch,
    input  wire        oc_fault,
    input  wire        emergency_stop,

    // MCU interrupt/reset outputs
    output wire        irq_req,
    output wire        nmi_req,
    output wire        reset_out,

    // Motor safety outputs
    output wire        safe_mode_req,
    output wire        motor_disable,

    // Debug/status outputs
    output wire        fault_log_valid,
    output wire [3:0]  fault_state,
    output wire [1:0]  stage_state,
    output wire [15:0] status_word,
    output wire [3:0]  status_led,

    output wire [31:0] step_count,
    output wire [63:0] delivered_ul_x1000
);

//------------------------------------------------------------------------------
// UART connection
//------------------------------------------------------------------------------
wire baud_tick;

wire       rx_valid;
wire [7:0] rx_data;
wire       rx_busy;

wire       tx_start;
wire [7:0] tx_data;
wire       tx_busy;

baud_tick_generator u_baud_tick_generator (
    .clk       (clk),
    .rst_n     (rst_n),
    .baud_tick (baud_tick)
);

uart_rx u_uart_rx (
    .clk       (clk),
    .rst_n     (rst_n),
    .baud_tick (baud_tick),
    .rx        (uart_rx),
    .rx_valid  (rx_valid),
    .rx_data   (rx_data),
    .rx_busy   (rx_busy)
);

uart_tx u_uart_tx (
    .clk       (clk),
    .rst_n     (rst_n),
    .baud_tick (baud_tick),
    .tx_start  (tx_start),
    .tx_data   (tx_data),
    .tx        (uart_tx),
    .tx_busy   (tx_busy)
);

//------------------------------------------------------------------------------
// Command decoder to register access
//------------------------------------------------------------------------------
wire        reg_wr_en;
wire        reg_rd_en;
wire [7:0]  reg_addr;
wire [31:0] reg_wdata;
wire [31:0] reg_rdata;

command_decoder u_command_decoder (
    .clk       (clk),
    .rst_n     (rst_n),

    .rx_valid  (rx_valid),
    .rx_data   (rx_data),

    .tx_busy   (tx_busy),
    .tx_start  (tx_start),
    .tx_data   (tx_data),

    .reg_wr_en (reg_wr_en),
    .reg_rd_en (reg_rd_en),
    .reg_addr  (reg_addr),
    .reg_wdata (reg_wdata),
    .reg_rdata (reg_rdata)
);

//------------------------------------------------------------------------------
// Configuration registers
//------------------------------------------------------------------------------
wire        wdt_enable;
wire        irq_enable;
wire        nmi_enable;
wire        reset_enable;
wire        motor_disable_enable;
wire        fault_log_enable;
wire        external_fault_enable;

wire [31:0] timer1_reload;
wire [31:0] timer1_window;
wire [31:0] timer2_reload;
wire [31:0] timer3_reload;

wire [31:0] irq_pulse_width;
wire [31:0] nmi_pulse_width;
wire [31:0] reset_pulse_width;

wire [31:0] safe_cfg;
wire [31:0] ul_per_step_x1000;

wire        uart_kick_pulse;
wire        clear_fault_pulse;

config_registers u_config_registers (
    .clk                   (clk),
    .rst_n                 (rst_n),

    .reg_wr_en             (reg_wr_en),
    .reg_rd_en             (reg_rd_en),
    .reg_addr              (reg_addr),
    .reg_wdata             (reg_wdata),
    .reg_rdata             (reg_rdata),

    .status_word           (status_word),
    .fault_state           (fault_state),
    .fault_log_valid       (fault_log_valid),
    .step_count            (step_count),
    .delivered_ul_x1000    (delivered_ul_x1000),

    .wdt_enable            (wdt_enable),
    .irq_enable            (irq_enable),
    .nmi_enable            (nmi_enable),
    .reset_enable          (reset_enable),
    .motor_disable_enable  (motor_disable_enable),
    .fault_log_enable      (fault_log_enable),
    .external_fault_enable (external_fault_enable),

    .timer1_reload         (timer1_reload),
    .timer1_window         (timer1_window),
    .timer2_reload         (timer2_reload),
    .timer3_reload         (timer3_reload),

    .irq_pulse_width       (irq_pulse_width),
    .nmi_pulse_width       (nmi_pulse_width),
    .reset_pulse_width     (reset_pulse_width),

    .safe_cfg              (safe_cfg),
    .ul_per_step_x1000     (ul_per_step_x1000),

    .uart_kick_pulse       (uart_kick_pulse),
    .clear_fault_pulse     (clear_fault_pulse)
);

//------------------------------------------------------------------------------
// MCU kick synchronizer
//------------------------------------------------------------------------------
wire mcu_kick_sync_level;
wire mcu_kick_pulse;
wire watchdog_kick_pulse;

sync_edge_detect u_mcu_kick_sync (
    .clk        (clk),
    .rst_n      (rst_n),
    .async_in   (mcu_kick),
    .sync_level (mcu_kick_sync_level),
    .rise_pulse (mcu_kick_pulse)
);

assign watchdog_kick_pulse = mcu_kick_pulse | uart_kick_pulse;

//------------------------------------------------------------------------------
// External safety input synchronizers
//------------------------------------------------------------------------------
wire limit_switch_sync;
wire oc_fault_sync;
wire emergency_stop_sync;

wire limit_switch_pulse;
wire oc_fault_pulse;
wire emergency_stop_pulse;

sync_edge_detect u_limit_switch_sync (
    .clk        (clk),
    .rst_n      (rst_n),
    .async_in   (limit_switch),
    .sync_level (limit_switch_sync),
    .rise_pulse (limit_switch_pulse)
);

sync_edge_detect u_oc_fault_sync (
    .clk        (clk),
    .rst_n      (rst_n),
    .async_in   (oc_fault),
    .sync_level (oc_fault_sync),
    .rise_pulse (oc_fault_pulse)
);

sync_edge_detect u_emergency_stop_sync (
    .clk        (clk),
    .rst_n      (rst_n),
    .async_in   (emergency_stop),
    .sync_level (emergency_stop_sync),
    .rise_pulse (emergency_stop_pulse)
);

//------------------------------------------------------------------------------
// Watchdog core 3-stage
//------------------------------------------------------------------------------
wire raw_irq_event;
wire raw_nmi_event;
wire raw_reset_event;

wire [3:0] core_fault_state;

wire timer1_active;
wire timer2_active;
wire timer3_active;

wire        timer1_window_open;
wire [31:0] timer1_counter;
wire [31:0] timer2_counter;
wire [31:0] timer3_counter;

watchdog_core_3stage u_watchdog_core_3stage (
    .clk                (clk),
    .rst_n              (rst_n),

    .wdt_enable         (wdt_enable),
    .kick_pulse         (watchdog_kick_pulse),
    .clear_fault_pulse  (clear_fault_pulse),

    .timer1_reload      (timer1_reload),
    .timer1_window      (timer1_window),
    .timer2_reload      (timer2_reload),
    .timer3_reload      (timer3_reload),

    .irq_event          (raw_irq_event),
    .nmi_event          (raw_nmi_event),
    .reset_event        (raw_reset_event),

    .stage_state        (stage_state),
    .core_fault_state   (core_fault_state),

    .timer1_active      (timer1_active),
    .timer2_active      (timer2_active),
    .timer3_active      (timer3_active),

    .timer1_window_open (timer1_window_open),
    .timer1_counter     (timer1_counter),
    .timer2_counter     (timer2_counter),
    .timer3_counter     (timer3_counter)
);

//------------------------------------------------------------------------------
// IRQ / NMI pulse generator
//------------------------------------------------------------------------------
irq_nmi_generator u_irq_nmi_generator (
    .clk              (clk),
    .rst_n            (rst_n),

    .irq_event        (raw_irq_event),
    .nmi_event        (raw_nmi_event),

    .irq_enable       (irq_enable),
    .nmi_enable       (nmi_enable),

    .irq_pulse_width  (irq_pulse_width),
    .nmi_pulse_width  (nmi_pulse_width),

    .irq_req          (irq_req),
    .nmi_req          (nmi_req)
);

//------------------------------------------------------------------------------
// Motor safety monitor
//------------------------------------------------------------------------------
wire       motor_step_pulse;
wire       motor_fault_event;
wire [3:0] motor_fault_code;

motor_safety_monitor u_motor_safety_monitor (
    .clk                   (clk),
    .rst_n                 (rst_n),

    .motor_step            (motor_step),
    .motor_dir             (motor_dir),
    .motor_enable_feedback (motor_enable_feedback),

    .safe_mode_req         (safe_mode_req),
    .motor_disable         (motor_disable),

    .limit_switch          (limit_switch_sync),
    .oc_fault              (oc_fault_sync),
    .emergency_stop        (emergency_stop_sync),
    .external_fault_enable (external_fault_enable),

    .step_pulse            (motor_step_pulse),
    .motor_fault_event     (motor_fault_event),
    .motor_fault_code      (motor_fault_code)
);

//------------------------------------------------------------------------------
// Fail-safe controller
// Timer2 timeout OR motor/external fault enters safe mode.
//------------------------------------------------------------------------------
wire safe_set_event;
assign safe_set_event = raw_nmi_event | motor_fault_event;

fail_safe_controller u_fail_safe_controller (
    .clk                  (clk),
    .rst_n                (rst_n),

    .safe_set_event        (safe_set_event),
    .clear_fault_pulse     (clear_fault_pulse),
    .motor_disable_enable  (motor_disable_enable),
    .safe_cfg              (safe_cfg),

    .safe_mode_req         (safe_mode_req),
    .motor_disable         (motor_disable)
);

//------------------------------------------------------------------------------
// Dose counter
//------------------------------------------------------------------------------
dose_counter u_dose_counter (
    .clk                (clk),
    .rst_n              (rst_n),

    .step_pulse         (motor_step_pulse),
    .infusion_active    (infusion_active),
    .safe_mode_req      (safe_mode_req),
    .motor_disable      (motor_disable),
    .clear_fault_pulse  (clear_fault_pulse),

    .ul_per_step_x1000  (ul_per_step_x1000),

    .step_count         (step_count),
    .delivered_ul_x1000 (delivered_ul_x1000)
);

//------------------------------------------------------------------------------
// Reset generator
//------------------------------------------------------------------------------
reset_generator u_reset_generator (
    .clk               (clk),
    .rst_n             (rst_n),

    .reset_event       (raw_reset_event),
    .reset_enable      (reset_enable),
    .reset_pulse_width (reset_pulse_width),

    .reset_out         (reset_out)
);

//------------------------------------------------------------------------------
// Fault logger
//------------------------------------------------------------------------------
fault_logger u_fault_logger (
    .clk                  (clk),
    .rst_n                (rst_n),

    .clear_fault_pulse    (clear_fault_pulse),
    .fault_log_enable     (fault_log_enable),

    .irq_event            (raw_irq_event),
    .nmi_event            (raw_nmi_event),
    .reset_event          (raw_reset_event),

    .motor_fault_event    (motor_fault_event),
    .motor_fault_code     (motor_fault_code),

    .stage_state          (stage_state),
    .timer1_counter       (timer1_counter),
    .timer2_counter       (timer2_counter),
    .timer3_counter       (timer3_counter),

    .step_count           (step_count),
    .delivered_ul_x1000   (delivered_ul_x1000),

    .fault_log_valid      (fault_log_valid),
    .fault_state          (fault_state),
    .fault_stage_snapshot (),
    .fault_timer_snapshot (),
    .fault_step_snapshot  (),
    .fault_dose_snapshot  ()
);

//------------------------------------------------------------------------------
// Status register
//------------------------------------------------------------------------------
status_register u_status_register (
    .wdt_enable      (wdt_enable),
    .stage_state     (stage_state),

    .irq_req         (irq_req),
    .nmi_req         (nmi_req),
    .reset_out       (reset_out),

    .safe_mode_req   (safe_mode_req),
    .motor_disable   (motor_disable),
    .infusion_active (infusion_active),

    .fault_log_valid (fault_log_valid),
    .fault_state     (fault_state),

    .status_word     (status_word),
    .status_led      (status_led)
);

endmodule
