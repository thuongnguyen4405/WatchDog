//------------------------------------------------------------------------------
// Module      : baud_tick_generator
// Project     : Automated Syringe Pump Supervisor
// Description : Generate 1-clock baud tick for UART RX/TX.
//------------------------------------------------------------------------------

module baud_tick_generator #(
    parameter CLK_FREQ_HZ = 50000000,
    parameter BAUD_RATE   = 115200
) (
    input  wire clk,
    input  wire rst_n,
    output reg  baud_tick
);

localparam integer BAUD_DIV = CLK_FREQ_HZ / BAUD_RATE;

reg [31:0] div_cnt;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        div_cnt   <= 32'd0;
        baud_tick <= 1'b0;
    end else begin
        baud_tick <= 1'b0;

        if (div_cnt >= (BAUD_DIV - 1)) begin
            div_cnt   <= 32'd0;
            baud_tick <= 1'b1;
        end else begin
            div_cnt <= div_cnt + 32'd1;
        end
    end
end

endmodule
