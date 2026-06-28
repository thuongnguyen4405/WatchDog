//------------------------------------------------------------------------------
// Module      : uart_tx
// Description : Simple UART transmitter, 8N1.
//------------------------------------------------------------------------------

module uart_tx (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       baud_tick,
    input  wire       tx_start,
    input  wire [7:0] tx_data,

    output reg        tx,
    output reg        tx_busy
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
        tx        <= 1'b1;
        tx_busy   <= 1'b0;
    end else begin
        case (state)
            ST_IDLE: begin
                tx      <= 1'b1;
                tx_busy <= 1'b0;

                if (tx_start) begin
                    shift_reg <= tx_data;
                    bit_cnt   <= 3'd0;
                    tx_busy   <= 1'b1;
                    state     <= ST_START;
                end
            end

            ST_START: begin
                tx <= 1'b0;
                if (baud_tick) begin
                    state <= ST_DATA;
                end
            end

            ST_DATA: begin
                tx <= shift_reg[bit_cnt];

                if (baud_tick) begin
                    if (bit_cnt == 3'd7) begin
                        state <= ST_STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 3'd1;
                    end
                end
            end

            ST_STOP: begin
                tx <= 1'b1;

                if (baud_tick) begin
                    tx_busy <= 1'b0;
                    state   <= ST_IDLE;
                end
            end

            default: begin
                state <= ST_IDLE;
            end
        endcase
    end
end

endmodule
