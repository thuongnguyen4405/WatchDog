//------------------------------------------------------------------------------
// Module      : watchdog_core_3stage
// Project     : Automated Syringe Pump Supervisor
// Description : ASIC-style 3-stage watchdog core using countdown timers.
//------------------------------------------------------------------------------

module watchdog_core_3stage (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        wdt_enable,
    input  wire        kick_pulse,
    input  wire        clear_fault_pulse,

    input  wire [31:0] timer1_reload,
    input  wire [31:0] timer1_window,
    input  wire [31:0] timer2_reload,
    input  wire [31:0] timer3_reload,

    output wire        irq_event,
    output wire        nmi_event,
    output wire        reset_event,

    output reg  [1:0]  stage_state,
    output reg  [3:0]  core_fault_state,

    output wire        timer1_active,
    output wire        timer2_active,
    output wire        timer3_active,

    output wire        timer1_window_open,
    output wire [31:0] timer1_counter,
    output wire [31:0] timer2_counter,
    output wire [31:0] timer3_counter
);

localparam ST_NORMAL      = 2'd0;
localparam ST_IRQ_STAGE   = 2'd1;
localparam ST_SAFE_STAGE  = 2'd2;
localparam ST_RESET_STAGE = 2'd3;

localparam FAULT_NONE       = 4'd0;
localparam FAULT_TIMER1_TO  = 4'd1;
localparam FAULT_TIMER2_TO  = 4'd2;
localparam FAULT_TIMER3_TO  = 4'd3;
localparam FAULT_EARLY_TICK = 4'd8;

reg timer2_start;
reg timer3_start;
reg first_tick_seen;

wire timer1_irq_event;
wire timer1_timeout_event;
wire timer1_early_tick_event;

wire timer2_timeout_event;
wire timer3_timeout_event;

wire timer1_run_en;
wire timer2_stop;
wire timer3_stop;
wire timer1_kick_pulse;

assign timer1_run_en = wdt_enable && (stage_state == ST_NORMAL) && first_tick_seen;
assign timer1_active = timer1_run_en;
assign timer2_stop   = clear_fault_pulse | ~wdt_enable;
assign timer3_stop   = clear_fault_pulse | ~wdt_enable;

// First tick only arms the watchdog; it is not checked as early tick.
assign timer1_kick_pulse = kick_pulse & first_tick_seen;

assign irq_event   = timer1_irq_event;
assign nmi_event   = timer2_timeout_event;
assign reset_event = timer3_timeout_event;

timer1_irq_warning u_timer1_irq_warning (
    .clk              (clk),
    .rst_n            (rst_n),
    .run_en           (timer1_run_en),
    .kick_pulse       (timer1_kick_pulse),
    .reload_value     (timer1_reload),
    .window_value     (timer1_window),
    .irq_event        (timer1_irq_event),
    .timeout_event    (timer1_timeout_event),
    .early_tick_event (timer1_early_tick_event),
    .window_open      (timer1_window_open),
    .counter_value    (timer1_counter)
);

timer2_safe_recovery u_timer2_safe_recovery (
    .clk           (clk),
    .rst_n         (rst_n),
    .start         (timer2_start),
    .stop          (timer2_stop),
    .reload_value  (timer2_reload),
    .active        (timer2_active),
    .timeout_event (timer2_timeout_event),
    .counter_value (timer2_counter)
);

timer3_fault_reset u_timer3_fault_reset (
    .clk           (clk),
    .rst_n         (rst_n),
    .start         (timer3_start),
    .stop          (timer3_stop),
    .reload_value  (timer3_reload),
    .active        (timer3_active),
    .timeout_event (timer3_timeout_event),
    .counter_value (timer3_counter)
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        stage_state      <= ST_NORMAL;
        core_fault_state <= FAULT_NONE;
        timer2_start     <= 1'b0;
        timer3_start     <= 1'b0;
        first_tick_seen  <= 1'b0;
    end else begin
        timer2_start <= 1'b0;
        timer3_start <= 1'b0;

        if (!wdt_enable) begin
            stage_state      <= ST_NORMAL;
            core_fault_state <= FAULT_NONE;
            first_tick_seen  <= 1'b0;
        end else begin
            case (stage_state)
                ST_NORMAL: begin
                    if (!first_tick_seen) begin
                        if (kick_pulse) begin
                            first_tick_seen <= 1'b1;
                        end
                    end else if (timer1_irq_event) begin
                        stage_state  <= ST_IRQ_STAGE;
                        timer2_start <= 1'b1;

                        if (timer1_early_tick_event) begin
                            core_fault_state <= FAULT_EARLY_TICK;
                        end else begin
                            core_fault_state <= FAULT_TIMER1_TO;
                        end
                    end
                end

                ST_IRQ_STAGE: begin
                    if (clear_fault_pulse) begin
                        stage_state      <= ST_NORMAL;
                        core_fault_state <= FAULT_NONE;
                        first_tick_seen  <= 1'b0;
                    end else if (timer2_timeout_event) begin
                        stage_state      <= ST_SAFE_STAGE;
                        core_fault_state <= FAULT_TIMER2_TO;
                        timer3_start     <= 1'b1;
                    end
                end

                ST_SAFE_STAGE: begin
                    if (clear_fault_pulse) begin
                        stage_state      <= ST_NORMAL;
                        core_fault_state <= FAULT_NONE;
                        first_tick_seen  <= 1'b0;
                    end else if (timer3_timeout_event) begin
                        stage_state      <= ST_RESET_STAGE;
                        core_fault_state <= FAULT_TIMER3_TO;
                    end
                end

                ST_RESET_STAGE: begin
                    if (clear_fault_pulse) begin
                        stage_state      <= ST_NORMAL;
                        core_fault_state <= FAULT_NONE;
                        first_tick_seen  <= 1'b0;
                    end
                end

                default: begin
                    stage_state      <= ST_NORMAL;
                    core_fault_state <= FAULT_NONE;
                    first_tick_seen  <= 1'b0;
                end
            endcase
        end
    end
end

endmodule
