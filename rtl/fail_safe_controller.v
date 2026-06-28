//------------------------------------------------------------------------------
// Module      : fail_safe_controller
// Description : Latch safe mode and motor disable.
//------------------------------------------------------------------------------

module fail_safe_controller (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        safe_set_event,
    input  wire        clear_fault_pulse,
    input  wire        motor_disable_enable,
    input  wire [31:0] safe_cfg,

    output reg         safe_mode_req,
    output wire        motor_disable
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        safe_mode_req <= 1'b0;
    end else begin
        if (clear_fault_pulse) begin
            safe_mode_req <= 1'b0;
        end else if (safe_set_event) begin
            safe_mode_req <= 1'b1;
        end
    end
end

assign motor_disable = safe_mode_req & motor_disable_enable & safe_cfg[0];

endmodule
