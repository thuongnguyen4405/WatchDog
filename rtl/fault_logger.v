//------------------------------------------------------------------------------
// Module      : fault_logger
// Description : Latch first/important fault cause for MCU debug after reset.
//------------------------------------------------------------------------------

module fault_logger (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        clear_fault_pulse,
    input  wire        fault_log_enable,

    input  wire        irq_event,
    input  wire        nmi_event,
    input  wire        reset_event,

    input  wire        motor_fault_event,
    input  wire [3:0]  motor_fault_code,

    input  wire [1:0]  stage_state,
    input  wire [31:0] timer1_counter,
    input  wire [31:0] timer2_counter,
    input  wire [31:0] timer3_counter,

    input  wire [31:0] step_count,
    input  wire [63:0] delivered_ul_x1000,

    output reg         fault_log_valid,
    output reg  [3:0]  fault_state,
    output reg  [1:0]  fault_stage_snapshot,
    output reg  [31:0] fault_timer_snapshot,
    output reg  [31:0] fault_step_snapshot,
    output reg  [31:0] fault_dose_snapshot
);

localparam FAULT_NONE      = 4'd0;
localparam FAULT_TIMER1_TO = 4'd1;
localparam FAULT_TIMER2_TO = 4'd2;
localparam FAULT_TIMER3_TO = 4'd3;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        fault_log_valid      <= 1'b0;
        fault_state          <= FAULT_NONE;
        fault_stage_snapshot <= 2'd0;
        fault_timer_snapshot <= 32'd0;
        fault_step_snapshot  <= 32'd0;
        fault_dose_snapshot  <= 32'd0;
    end else begin
        if (clear_fault_pulse) begin
            fault_log_valid      <= 1'b0;
            fault_state          <= FAULT_NONE;
            fault_stage_snapshot <= 2'd0;
            fault_timer_snapshot <= 32'd0;
            fault_step_snapshot  <= 32'd0;
            fault_dose_snapshot  <= 32'd0;
        end else if (fault_log_enable) begin
            if (reset_event) begin
                fault_log_valid      <= 1'b1;
                fault_state          <= FAULT_TIMER3_TO;
                fault_stage_snapshot <= stage_state;
                fault_timer_snapshot <= timer3_counter;
                fault_step_snapshot  <= step_count;
                fault_dose_snapshot  <= delivered_ul_x1000[31:0];
            end else if (nmi_event) begin
                fault_log_valid      <= 1'b1;
                fault_state          <= FAULT_TIMER2_TO;
                fault_stage_snapshot <= stage_state;
                fault_timer_snapshot <= timer2_counter;
                fault_step_snapshot  <= step_count;
                fault_dose_snapshot  <= delivered_ul_x1000[31:0];
            end else if (irq_event && !fault_log_valid) begin
                fault_log_valid      <= 1'b1;
                fault_state          <= FAULT_TIMER1_TO;
                fault_stage_snapshot <= stage_state;
                fault_timer_snapshot <= timer1_counter;
                fault_step_snapshot  <= step_count;
                fault_dose_snapshot  <= delivered_ul_x1000[31:0];
            end else if (motor_fault_event) begin
                fault_log_valid      <= 1'b1;
                fault_state          <= motor_fault_code;
                fault_stage_snapshot <= stage_state;
                fault_timer_snapshot <= 32'd0;
                fault_step_snapshot  <= step_count;
                fault_dose_snapshot  <= delivered_ul_x1000[31:0];
            end
        end
    end
end

endmodule
