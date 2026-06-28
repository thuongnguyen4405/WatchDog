//------------------------------------------------------------------------------
// Module      : motor_safety_monitor
// Description : Monitor syringe pump motor safety.
//------------------------------------------------------------------------------

module motor_safety_monitor (
    input  wire       clk,
    input  wire       rst_n,

    input  wire       motor_step,
    input  wire       motor_dir,
    input  wire       motor_enable_feedback,

    input  wire       safe_mode_req,
    input  wire       motor_disable,

    input  wire       limit_switch,
    input  wire       oc_fault,
    input  wire       emergency_stop,
    input  wire       external_fault_enable,

    output reg        step_pulse,
    output reg        motor_fault_event,
    output reg [3:0]  motor_fault_code
);

localparam FAULT_NONE          = 4'd0;
localparam FAULT_MOTOR_STEP    = 4'd4;
localparam FAULT_LIMIT_SWITCH  = 4'd5;
localparam FAULT_OVER_CURRENT  = 4'd6;
localparam FAULT_ESTOP         = 4'd7;

reg motor_step_d;

wire step_rise;
assign step_rise = motor_step & ~motor_step_d;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        motor_step_d      <= 1'b0;
        step_pulse        <= 1'b0;
        motor_fault_event <= 1'b0;
        motor_fault_code  <= FAULT_NONE;
    end else begin
        motor_step_d      <= motor_step;
        step_pulse        <= step_rise;
        motor_fault_event <= 1'b0;
        motor_fault_code  <= FAULT_NONE;

        if (external_fault_enable) begin
            if (emergency_stop) begin
                motor_fault_event <= 1'b1;
                motor_fault_code  <= FAULT_ESTOP;
            end else if (oc_fault) begin
                motor_fault_event <= 1'b1;
                motor_fault_code  <= FAULT_OVER_CURRENT;
            end else if (limit_switch) begin
                motor_fault_event <= 1'b1;
                motor_fault_code  <= FAULT_LIMIT_SWITCH;
            end else if (step_rise && (safe_mode_req || motor_disable || !motor_enable_feedback)) begin
                motor_fault_event <= 1'b1;
                motor_fault_code  <= FAULT_MOTOR_STEP;
            end
        end
    end
end

endmodule
