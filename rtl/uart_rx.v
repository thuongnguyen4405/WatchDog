//------------------------------------------------------------------------------
// Module      : uart_rx
// Description : Simple UART receiver, 8N1.
//------------------------------------------------------------------------------

module uart_rx (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       baud_tick,
    input  wire       rx,

    output reg        rx_valid,
    output reg [7:0]  rx_data,
    output reg        rx_busy
);

localparam ST_IDLE  = 2'd0;
localparam ST_START = 2'd1;
localparam ST_DATA  = 2'd2;
localparam ST_STOP  = 2'd3;

reg [1:0] state;
reg [2:0] bit_cnt;
reg [7:0] shift_reg;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state     <= ST_IDLE;
        bit_cnt   <= 3'd0;
        shift_reg <= 8'd0;
        rx_data   <= 8'd0;
        rx_valid  <= 1'b0;
        rx_busy   <= 1'b0;
    end else begin
        rx_valid <= 1'b0;

        case (state)
            ST_IDLE: begin
                rx_busy <= 1'b0;
                if (rx == 1'b0) begin
                    rx_busy <= 1'b1;
                    state   <= ST_START;
                end
            end

            ST_START: begin
                if (baud_tick) begin
                    state   <= ST_DATA;
                    bit_cnt <= 3'd0;
                end
            end

            ST_DATA: begin
                if (baud_tick) begin
                    shift_reg[bit_cnt] <= rx;

                    if (bit_cnt == 3'd7) begin
                        state <= ST_STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 3'd1;
                    end
                end
            end

            ST_STOP: begin
                if (baud_tick) begin
                    rx_data  <= shift_reg;
                    rx_valid <= 1'b1;
                    rx_busy  <= 1'b0;
                    state    <= ST_IDLE;
                end
            end

            default: begin
                state <= ST_IDLE;
            end
        endcase
    end
end

endmodule
