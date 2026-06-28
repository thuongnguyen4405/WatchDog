//------------------------------------------------------------------------------
// Module      : command_decoder
// Description : Decode UART command packet into register access.
//
// Protocol:
//   WRITE : A5 01 ADDR DATA[31:24] DATA[23:16] DATA[15:8] DATA[7:0]
//   READ  : A5 02 ADDR
//   KICK  : A5 03 00
//   CLEAR : A5 04 00
//------------------------------------------------------------------------------

module command_decoder (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        rx_valid,
    input  wire [7:0]  rx_data,

    input  wire        tx_busy,
    output reg         tx_start,
    output reg  [7:0]  tx_data,

    output reg         reg_wr_en,
    output reg         reg_rd_en,
    output reg  [7:0]  reg_addr,
    output reg  [31:0] reg_wdata,
    input  wire [31:0] reg_rdata
);

localparam SOF       = 8'hA5;
localparam CMD_WRITE = 8'h01;
localparam CMD_READ  = 8'h02;
localparam CMD_KICK  = 8'h03;
localparam CMD_CLEAR = 8'h04;

localparam REG_CLEAR_FAULT = 8'h0A;
localparam REG_KICK        = 8'h0B;

localparam KICK_KEY  = 32'hA5A5_5A5A;
localparam CLEAR_KEY = 32'h55AA_1234;

localparam ACK_OK    = 8'hAC;

localparam ST_IDLE      = 4'd0;
localparam ST_CMD       = 4'd1;
localparam ST_ADDR      = 4'd2;
localparam ST_D3        = 4'd3;
localparam ST_D2        = 4'd4;
localparam ST_D1        = 4'd5;
localparam ST_D0        = 4'd6;
localparam ST_READ_WAIT = 4'd7;
localparam ST_SEND_ACK  = 4'd8;
localparam ST_SEND_R3   = 4'd9;
localparam ST_SEND_R2   = 4'd10;
localparam ST_SEND_R1   = 4'd11;
localparam ST_SEND_R0   = 4'd12;

reg [3:0]  state;
reg [7:0]  cmd;
reg [31:0] read_data_latched;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state             <= ST_IDLE;
        cmd               <= 8'd0;
        reg_addr          <= 8'd0;
        reg_wdata         <= 32'd0;
        reg_wr_en         <= 1'b0;
        reg_rd_en         <= 1'b0;
        tx_start          <= 1'b0;
        tx_data           <= 8'hFF;
        read_data_latched <= 32'd0;
    end else begin
        reg_wr_en <= 1'b0;
        reg_rd_en <= 1'b0;
        tx_start  <= 1'b0;

        case (state)
            ST_IDLE: begin
                if (rx_valid && (rx_data == SOF)) begin
                    state <= ST_CMD;
                end
            end

            ST_CMD: begin
                if (rx_valid) begin
                    cmd   <= rx_data;
                    state <= ST_ADDR;
                end
            end

            ST_ADDR: begin
                if (rx_valid) begin
                    reg_addr <= rx_data;

                    if (cmd == CMD_WRITE) begin
                        state <= ST_D3;
                    end else if (cmd == CMD_READ) begin
                        reg_rd_en <= 1'b1;
                        state     <= ST_READ_WAIT;
                    end else if (cmd == CMD_KICK) begin
                        reg_addr  <= REG_KICK;
                        reg_wdata <= KICK_KEY;
                        reg_wr_en <= 1'b1;
                        state     <= ST_SEND_ACK;
                    end else if (cmd == CMD_CLEAR) begin
                        reg_addr  <= REG_CLEAR_FAULT;
                        reg_wdata <= CLEAR_KEY;
                        reg_wr_en <= 1'b1;
                        state     <= ST_SEND_ACK;
                    end else begin
                        state <= ST_IDLE;
                    end
                end
            end

            ST_D3: begin
                if (rx_valid) begin
                    reg_wdata[31:24] <= rx_data;
                    state <= ST_D2;
                end
            end

            ST_D2: begin
                if (rx_valid) begin
                    reg_wdata[23:16] <= rx_data;
                    state <= ST_D1;
                end
            end

            ST_D1: begin
                if (rx_valid) begin
                    reg_wdata[15:8] <= rx_data;
                    state <= ST_D0;
                end
            end

            ST_D0: begin
                if (rx_valid) begin
                    reg_wdata[7:0] <= rx_data;
                    reg_wr_en      <= 1'b1;
                    state          <= ST_SEND_ACK;
                end
            end

            ST_READ_WAIT: begin
                read_data_latched <= reg_rdata;
                state <= ST_SEND_R3;
            end

            ST_SEND_ACK: begin
                if (!tx_busy) begin
                    tx_data  <= ACK_OK;
                    tx_start <= 1'b1;
                    state    <= ST_IDLE;
                end
            end

            ST_SEND_R3: begin
                if (!tx_busy) begin
                    tx_data  <= read_data_latched[31:24];
                    tx_start <= 1'b1;
                    state    <= ST_SEND_R2;
                end
            end

            ST_SEND_R2: begin
                if (!tx_busy) begin
                    tx_data  <= read_data_latched[23:16];
                    tx_start <= 1'b1;
                    state    <= ST_SEND_R1;
                end
            end

            ST_SEND_R1: begin
                if (!tx_busy) begin
                    tx_data  <= read_data_latched[15:8];
                    tx_start <= 1'b1;
                    state    <= ST_SEND_R0;
                end
            end

            ST_SEND_R0: begin
                if (!tx_busy) begin
                    tx_data  <= read_data_latched[7:0];
                    tx_start <= 1'b1;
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
