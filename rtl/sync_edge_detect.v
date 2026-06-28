//------------------------------------------------------------------------------
// Module      : sync_edge_detect
// Description : Synchronize async input and generate rising edge pulse.
//------------------------------------------------------------------------------

module sync_edge_detect (
    input  wire clk,
    input  wire rst_n,
    input  wire async_in,

    output reg  sync_level,
    output reg  rise_pulse
);

reg ff1;
reg ff2;
reg ff3;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ff1        <= 1'b0;
        ff2        <= 1'b0;
        ff3        <= 1'b0;
        sync_level <= 1'b0;
        rise_pulse <= 1'b0;
    end else begin
        ff1        <= async_in;
        ff2        <= ff1;
        ff3        <= ff2;
        sync_level <= ff2;
        rise_pulse <= ff2 & ~ff3;
    end
end

endmodule
