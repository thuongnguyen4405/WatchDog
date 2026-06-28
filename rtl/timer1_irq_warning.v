//------------------------------------------------------------------------------
// Module      : timer1_irq_warning
// Project     : Automated Syringe Pump Supervisor
// Description : ASIC-style countdown Window Watchdog Timer - Stage 1.
//
// Rule:
//   - First TICK after enable is accepted to arm the timer.
//   - Counter loads reload_value and counts down.
//   - Early TICK: TICK arrives before window_value elapsed.
//   - Timeout   : counter reaches zero before valid TICK.
//------------------------------------------------------------------------------

module timer1_irq_warning (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        run_en,
    input  wire        kick_pulse,

    input  wire [31:0] reload_value,
    input  wire [31:0] window_value,

    output reg         irq_event,
    output reg         timeout_event,
    output reg         early_tick_event,
    output reg         window_open,
    output reg  [31:0] counter_value
);

wire [31:0] reload_safe;
wire [31:0] window_safe;
wire [31:0] window_threshold;

assign reload_safe = (reload_value == 32'd0) ? 32'd1 : reload_value;
assign window_safe = (window_value >= reload_safe) ? 32'd0 : window_value;
assign window_threshold = reload_safe - window_safe;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        counter_value    <= 32'd0;
        irq_event        <= 1'b0;
        timeout_event    <= 1'b0;
        early_tick_event <= 1'b0;
        window_open      <= 1'b0;
    end else begin
        irq_event        <= 1'b0;
        timeout_event    <= 1'b0;
        early_tick_event <= 1'b0;

        if (!run_en) begin
            counter_value <= reload_safe;
            window_open   <= 1'b0;
        end else begin
            window_open <= (counter_value <= window_threshold) && (counter_value != 32'd0);

            if (kick_pulse) begin
                if (counter_value > window_threshold) begin
                    early_tick_event <= 1'b1;
                    irq_event        <= 1'b1;
                end else if (counter_value != 32'd0) begin
                    counter_value <= reload_safe;
                    window_open   <= 1'b0;
                end
            end else if (counter_value == 32'd1) begin
                counter_value <= 32'd0;
                timeout_event <= 1'b1;
                irq_event     <= 1'b1;
            end else if (counter_value != 32'd0) begin
                counter_value <= counter_value - 32'd1;
            end
        end
    end
end

endmodule
