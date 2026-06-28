//------------------------------------------------------------------------------
// Module      : timer2_safe_recovery
// Project     : Automated Syringe Pump Supervisor
// Description : ASIC-style countdown timer - Stage 2.
//------------------------------------------------------------------------------

module timer2_safe_recovery (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        start,
    input  wire        stop,
    input  wire [31:0] reload_value,

    output reg         active,
    output reg         timeout_event,
    output reg  [31:0] counter_value
);

wire [31:0] reload_safe;
assign reload_safe = (reload_value == 32'd0) ? 32'd1 : reload_value;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        active        <= 1'b0;
        timeout_event <= 1'b0;
        counter_value <= 32'd0;
    end else begin
        timeout_event <= 1'b0;

        if (stop) begin
            active        <= 1'b0;
            counter_value <= 32'd0;
        end else if (start) begin
            active        <= 1'b1;
            counter_value <= reload_safe;
        end else if (active) begin
            if (counter_value == 32'd1) begin
                counter_value <= 32'd0;
                active        <= 1'b0;
                timeout_event <= 1'b1;
            end else if (counter_value != 32'd0) begin
                counter_value <= counter_value - 32'd1;
            end
        end
    end
end

endmodule
