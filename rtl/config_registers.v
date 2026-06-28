//------------------------------------------------------------------------------
// Module      : config_registers
// Project     : Automated Syringe Pump Supervisor
// Description : Internal register bank configured by UART command decoder.
//------------------------------------------------------------------------------

module config_registers (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        reg_wr_en,
    input  wire        reg_rd_en,
    input  wire [7:0]  reg_addr,
    input  wire [31:0] reg_wdata,
    output reg  [31:0] reg_rdata,

    input  wire [15:0] status_word,
    input  wire [3:0]  fault_state,
    input  wire        fault_log_valid,
    input  wire [31:0] step_count,
    input  wire [63:0] delivered_ul_x1000,

    output reg         wdt_enable,
    output reg         irq_enable,
    output reg         nmi_enable,
    output reg         reset_enable,
    output reg         motor_disable_enable,
    output reg         fault_log_enable,
    output reg         external_fault_enable,

    output reg  [31:0] timer1_reload,
    output reg  [31:0] timer1_window,
    output reg  [31:0] timer2_reload,
    output reg  [31:0] timer3_reload,

    output reg  [31:0] irq_pulse_width,
    output reg  [31:0] nmi_pulse_width,
    output reg  [31:0] reset_pulse_width,

    output reg  [31:0] safe_cfg,
    output reg  [31:0] ul_per_step_x1000,

    output reg         uart_kick_pulse,
    output reg         clear_fault_pulse
);

localparam ADDR_CONTROL           = 8'h00;
localparam ADDR_TIMER1_RELOAD     = 8'h01;
localparam ADDR_TIMER1_WINDOW     = 8'h02;
localparam ADDR_TIMER2_RELOAD     = 8'h03;
localparam ADDR_TIMER3_RELOAD     = 8'h04;
localparam ADDR_IRQ_PULSE_WIDTH   = 8'h05;
localparam ADDR_NMI_PULSE_WIDTH   = 8'h06;
localparam ADDR_RESET_PULSE_WIDTH = 8'h07;
localparam ADDR_SAFE_CFG          = 8'h08;
localparam ADDR_DOSE_CFG          = 8'h09;
localparam ADDR_CLEAR_FAULT       = 8'h0A;
localparam ADDR_KICK              = 8'h0B;
localparam ADDR_STATUS            = 8'h0C;
localparam ADDR_FAULT             = 8'h0D;
localparam ADDR_STEP_COUNT        = 8'h0E;
localparam ADDR_DOSE_LOW          = 8'h0F;
localparam ADDR_DOSE_HIGH         = 8'h10;

localparam KICK_KEY               = 32'hA5A5_5A5A;
localparam CLEAR_KEY              = 32'h55AA_1234;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        wdt_enable            <= 1'b0;
        irq_enable            <= 1'b1;
        nmi_enable            <= 1'b1;
        reset_enable          <= 1'b1;
        motor_disable_enable  <= 1'b1;
        fault_log_enable      <= 1'b1;
        external_fault_enable <= 1'b1;

        timer1_reload         <= 32'd50000;
        timer1_window         <= 32'd10000;
        timer2_reload         <= 32'd10000;
        timer3_reload         <= 32'd15000;

        irq_pulse_width       <= 32'd5000;
        nmi_pulse_width       <= 32'd5000;
        reset_pulse_width     <= 32'd20000;

        safe_cfg              <= 32'h0000_0001;
        ul_per_step_x1000     <= 32'd1650;

        uart_kick_pulse       <= 1'b0;
        clear_fault_pulse     <= 1'b0;
    end else begin
        uart_kick_pulse   <= 1'b0;
        clear_fault_pulse <= 1'b0;

        if (reg_wr_en) begin
            case (reg_addr)
                ADDR_CONTROL: begin
                    wdt_enable            <= reg_wdata[0];
                    irq_enable            <= reg_wdata[1];
                    nmi_enable            <= reg_wdata[2];
                    reset_enable          <= reg_wdata[3];
                    motor_disable_enable  <= reg_wdata[4];
                    fault_log_enable      <= reg_wdata[5];
                    external_fault_enable <= reg_wdata[6];
                end
                ADDR_TIMER1_RELOAD:     timer1_reload     <= reg_wdata;
                ADDR_TIMER1_WINDOW:     timer1_window     <= reg_wdata;
                ADDR_TIMER2_RELOAD:     timer2_reload     <= reg_wdata;
                ADDR_TIMER3_RELOAD:     timer3_reload     <= reg_wdata;
                ADDR_IRQ_PULSE_WIDTH:   irq_pulse_width   <= reg_wdata;
                ADDR_NMI_PULSE_WIDTH:   nmi_pulse_width   <= reg_wdata;
                ADDR_RESET_PULSE_WIDTH: reset_pulse_width <= reg_wdata;
                ADDR_SAFE_CFG:          safe_cfg          <= reg_wdata;
                ADDR_DOSE_CFG:          ul_per_step_x1000 <= reg_wdata;
                ADDR_KICK: begin
                    if (reg_wdata == KICK_KEY) begin
                        uart_kick_pulse <= 1'b1;
                    end
                end
                ADDR_CLEAR_FAULT: begin
                    if (reg_wdata == CLEAR_KEY) begin
                        clear_fault_pulse <= 1'b1;
                    end
                end
                default: begin
                    // Reserved write ignored.
                end
            endcase
        end
    end
end

always @(*) begin
    case (reg_addr)
        ADDR_CONTROL: begin
            reg_rdata = {25'd0,
                         external_fault_enable,
                         fault_log_enable,
                         motor_disable_enable,
                         reset_enable,
                         nmi_enable,
                         irq_enable,
                         wdt_enable};
        end
        ADDR_TIMER1_RELOAD:     reg_rdata = timer1_reload;
        ADDR_TIMER1_WINDOW:     reg_rdata = timer1_window;
        ADDR_TIMER2_RELOAD:     reg_rdata = timer2_reload;
        ADDR_TIMER3_RELOAD:     reg_rdata = timer3_reload;
        ADDR_IRQ_PULSE_WIDTH:   reg_rdata = irq_pulse_width;
        ADDR_NMI_PULSE_WIDTH:   reg_rdata = nmi_pulse_width;
        ADDR_RESET_PULSE_WIDTH: reg_rdata = reset_pulse_width;
        ADDR_SAFE_CFG:          reg_rdata = safe_cfg;
        ADDR_DOSE_CFG:          reg_rdata = ul_per_step_x1000;
        ADDR_STATUS:            reg_rdata = {16'd0, status_word};
        ADDR_FAULT:             reg_rdata = {27'd0, fault_log_valid, fault_state};
        ADDR_STEP_COUNT:        reg_rdata = step_count;
        ADDR_DOSE_LOW:          reg_rdata = delivered_ul_x1000[31:0];
        ADDR_DOSE_HIGH:         reg_rdata = delivered_ul_x1000[63:32];
        default:                reg_rdata = 32'd0;
    endcase
end

endmodule
