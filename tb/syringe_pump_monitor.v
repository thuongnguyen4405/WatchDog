//------------------------------------------------------------------------------
// Module      : syringe_pump_monitor
// Project     : Automated Syringe Pump Supervisor
// Role        : Runtime monitor for ASIC-style countdown watchdog DV.
//------------------------------------------------------------------------------

`timescale 1ns/1ps

module syringe_pump_monitor (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        mcu_kick,
    input  wire        irq_req,
    input  wire        nmi_req,
    input  wire        reset_out,
    input  wire        safe_mode_req,
    input  wire        motor_disable,
    input  wire        motor_step,
    input  wire        motor_dir,
    input  wire        motor_enable_feedback,
    input  wire        infusion_active,
    input  wire        fault_log_valid,
    input  wire [3:0]  fault_state,
    input  wire [1:0]  stage_state,
    input  wire [15:0] status_word,
    input  wire [3:0]  status_led,
    input  wire [31:0] step_count,
    input  wire [63:0] delivered_ul_x1000
);

reg mcu_kick_d;
reg irq_req_d;
reg nmi_req_d;
reg reset_out_d;
reg safe_mode_req_d;
reg motor_disable_d;
reg motor_step_d;
reg fault_log_valid_d;
reg [1:0] stage_state_d;
reg [3:0] fault_state_d;

wire tick_rise          = mcu_kick & ~mcu_kick_d;
wire irq_rise           = irq_req & ~irq_req_d;
wire nmi_rise           = nmi_req & ~nmi_req_d;
wire rst_rise           = reset_out & ~reset_out_d;
wire safe_rise          = safe_mode_req & ~safe_mode_req_d;
wire motor_disable_rise = motor_disable & ~motor_disable_d;
wire step_rise          = motor_step & ~motor_step_d;
wire fault_log_rise     = fault_log_valid & ~fault_log_valid_d;

function [127:0] stage_name;
    input [1:0] stage;
    begin
        case (stage)
            2'd0: stage_name = "NORMAL";
            2'd1: stage_name = "IRQ_STAGE_TIMER1";
            2'd2: stage_name = "SAFE_STAGE_TIMER2";
            2'd3: stage_name = "RESET_STAGE_TIMER3";
            default: stage_name = "UNKNOWN_STAGE";
        endcase
    end
endfunction

function [127:0] fault_name;
    input [3:0] fault;
    begin
        case (fault)
            4'd0: fault_name = "NO_FAULT";
            4'd1: fault_name = "TIMER1_TIMEOUT_IRQ";
            4'd2: fault_name = "TIMER2_TIMEOUT_NMI_SAFE";
            4'd3: fault_name = "TIMER3_TIMEOUT_RESET";
            4'd4: fault_name = "MOTOR_STEP_UNSAFE";
            4'd5: fault_name = "LIMIT_SWITCH";
            4'd6: fault_name = "OVER_CURRENT";
            4'd7: fault_name = "EMERGENCY_STOP";
            4'd8: fault_name = "EARLY_TICK_WINDOW_FAULT";
            default: fault_name = "UNKNOWN_FAULT";
        endcase
    end
endfunction

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        mcu_kick_d       <= 1'b0;
        irq_req_d        <= 1'b0;
        nmi_req_d        <= 1'b0;
        reset_out_d      <= 1'b0;
        safe_mode_req_d  <= 1'b0;
        motor_disable_d  <= 1'b0;
        motor_step_d     <= 1'b0;
        fault_log_valid_d<= 1'b0;
        stage_state_d    <= 2'd0;
        fault_state_d    <= 4'd0;
    end else begin
        mcu_kick_d        <= mcu_kick;
        irq_req_d         <= irq_req;
        nmi_req_d         <= nmi_req;
        reset_out_d       <= reset_out;
        safe_mode_req_d   <= safe_mode_req;
        motor_disable_d   <= motor_disable;
        motor_step_d      <= motor_step;
        fault_log_valid_d <= fault_log_valid;
        stage_state_d     <= stage_state;
        fault_state_d     <= fault_state;

        if (stage_state != stage_state_d) begin
            $display("[%0t] MONITOR: STAGE %0s -> %0s", $time, stage_name(stage_state_d), stage_name(stage_state));
        end
        if (fault_state != fault_state_d) begin
            $display("[%0t] MONITOR: FAULT %0s -> %0s", $time, fault_name(fault_state_d), fault_name(fault_state));
        end
        if (tick_rise) begin
            $display("[%0t] MONITOR: MCU TICK received", $time);
        end
        if (irq_rise) begin
            $display("[%0t] MONITOR: TIMER1 IRQ_OUT asserted", $time);
        end
        if (nmi_rise) begin
            $display("[%0t] MONITOR: TIMER2 NMI_OUT asserted", $time);
        end
        if (safe_rise) begin
            $display("[%0t] MONITOR: SAFE_MODE asserted", $time);
        end
        if (motor_disable_rise) begin
            $display("[%0t] MONITOR: MOTOR_DISABLE asserted", $time);
        end
        if (rst_rise) begin
            $display("[%0t] MONITOR: TIMER3 RST_OUT asserted", $time);
        end
        if (step_rise) begin
            $display("[%0t] MONITOR: STEP count=%0d dir=%0b enable_fb=%0b dose_ul_x1000=%0d", $time, step_count, motor_dir, motor_enable_feedback, delivered_ul_x1000);
        end
        if (step_rise && (safe_mode_req || motor_disable || !motor_enable_feedback)) begin
            $display("[%0t] MONITOR_ERROR: STEP while unsafe. safe=%0b disable=%0b enable_fb=%0b", $time, safe_mode_req, motor_disable, motor_enable_feedback);
        end
        if (fault_log_rise) begin
            $display("[%0t] MONITOR: FAULT_LOG valid fault=%0s status=0x%04h led=0x%01h", $time, fault_name(fault_state), status_word, status_led);
        end
    end
end

endmodule
