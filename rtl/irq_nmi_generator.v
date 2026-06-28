//------------------------------------------------------------------------------
// Module      : irq_nmi_generator
// Project     : Automated Syringe Pump Supervisor
// Description : Generate stretched IRQ and NMI pulses.
//------------------------------------------------------------------------------

module irq_nmi_generator (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        irq_event,
    input  wire        nmi_event,

    input  wire        irq_enable,
    input  wire        nmi_enable,

    input  wire [31:0] irq_pulse_width,
    input  wire [31:0] nmi_pulse_width,

    output wire        irq_req,
    output wire        nmi_req
);

pulse_generator u_irq_pulse_generator (
    .clk         (clk),
    .rst_n       (rst_n),
    .event_in    (irq_event & irq_enable),
    .pulse_width (irq_pulse_width),
    .pulse_out   (irq_req)
);

pulse_generator u_nmi_pulse_generator (
    .clk         (clk),
    .rst_n       (rst_n),
    .event_in    (nmi_event & nmi_enable),
    .pulse_width (nmi_pulse_width),
    .pulse_out   (nmi_req)
);

endmodule
