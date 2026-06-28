//------------------------------------------------------------------------------
// Module      : reset_generator
// Project     : Automated Syringe Pump Supervisor
// Description : Generate reset_out pulse for MCU.
//------------------------------------------------------------------------------

module reset_generator (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        reset_event,
    input  wire        reset_enable,
    input  wire [31:0] reset_pulse_width,

    output wire        reset_out
);

pulse_generator u_reset_pulse_generator (
    .clk         (clk),
    .rst_n       (rst_n),
    .event_in    (reset_event & reset_enable),
    .pulse_width (reset_pulse_width),
    .pulse_out   (reset_out)
);

endmodule
