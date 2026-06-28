//------------------------------------------------------------------------------
// Module      : status_register
// Description : Build compact status word and LED status.
//------------------------------------------------------------------------------

module status_register (
    input  wire       wdt_enable,
    input  wire [1:0] stage_state,

    input  wire       irq_req,
    input  wire       nmi_req,
    input  wire       reset_out,

    input  wire       safe_mode_req,
    input  wire       motor_disable,
    input  wire       infusion_active,

    input  wire       fault_log_valid,
    input  wire [3:0] fault_state,

    output reg [15:0] status_word,
    output reg [3:0]  status_led
);

always @(*) begin
    status_word        = 16'd0;
    status_word[0]     = wdt_enable;
    status_word[2:1]   = stage_state;
    status_word[3]     = irq_req;
    status_word[4]     = nmi_req;
    status_word[5]     = reset_out;
    status_word[6]     = safe_mode_req;
    status_word[7]     = motor_disable;
    status_word[8]     = infusion_active;
    status_word[9]     = fault_log_valid;
    status_word[13:10] = fault_state;

    status_led         = 4'd0;
    status_led[0]      = wdt_enable;
    status_led[1]      = infusion_active;
    status_led[2]      = safe_mode_req;
    status_led[3]      = fault_log_valid;
end

endmodule
