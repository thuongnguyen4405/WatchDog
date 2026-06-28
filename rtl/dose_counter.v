//------------------------------------------------------------------------------
// Module      : dose_counter
// Description : Count motor step pulses and estimate delivered dose.
//------------------------------------------------------------------------------

module dose_counter (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        step_pulse,
    input  wire        infusion_active,
    input  wire        safe_mode_req,
    input  wire        motor_disable,
    input  wire        clear_fault_pulse,

    input  wire [31:0] ul_per_step_x1000,

    output reg  [31:0] step_count,
    output wire [63:0] delivered_ul_x1000
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        step_count <= 32'd0;
    end else begin
        if (clear_fault_pulse) begin
            step_count <= 32'd0;
        end else if (step_pulse && infusion_active && !safe_mode_req && !motor_disable) begin
            step_count <= step_count + 32'd1;
        end
    end
end

assign delivered_ul_x1000 = step_count * ul_per_step_x1000;

endmodule
