//------------------------------------------------------------------------------
// Module      : pulse_generator
// Project     : Automated Syringe Pump Supervisor
// Description : ASIC-style pulse stretcher using countdown counter.
//------------------------------------------------------------------------------

module pulse_generator (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        event_in,
    input  wire [31:0] pulse_width,
    output reg         pulse_out
);

reg [31:0] pulse_cnt;

wire [31:0] width_safe;
assign width_safe = (pulse_width == 32'd0) ? 32'd1 : pulse_width;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        pulse_cnt <= 32'd0;
        pulse_out <= 1'b0;
    end else begin
        if (event_in) begin
            pulse_cnt <= width_safe;
            pulse_out <= 1'b1;
        end else if (pulse_cnt > 32'd1) begin
            pulse_cnt <= pulse_cnt - 32'd1;
            pulse_out <= 1'b1;
        end else begin
            pulse_cnt <= 32'd0;
            pulse_out <= 1'b0;
        end
    end
end

endmodule
