# Automated Syringe Pump Supervisor

## Project Goal

This project implements an FPGA-based safety supervisor for an automated syringe pump system.

The FPGA does not directly replace the MCU. The MCU still controls normal infusion logic. The FPGA supervisor observes the MCU heartbeat, motor activity, and external safety sensors. When the MCU or actuator behavior becomes unsafe, the FPGA watchdog escalates recovery through three stages.

## Physical System

- Syringe: 50ml syringe
- Motor: NEMA17 stepper motor
- Driver: A4988 or DRV8825
- Mechanism: lead screw + slider
- Display: OLED/LCD for delivered volume
- Debug: oscilloscope to inspect STEP pulse noise and width

## Safety Flow

```text
Normal:
    MCU sends periodic kick
    Motor STEP pulses are counted
    Dose counter estimates delivered volume

Stage 1:
    MCU misses kick
    Timer1 timeout
    FPGA asserts IRQ warning

Stage 2:
    MCU does not recover
    Timer2 timeout
    FPGA asserts NMI, safe_mode_req, and motor_disable

Stage 3:
    System still faulty
    Timer3 timeout
    FPGA logs fault and asserts reset_out to reset MCU
```

## RTL Module Flow

```text
UART RX
  -> Command Decoder
  -> Config Registers
  -> Watchdog Core 3 Stage
  -> IRQ/NMI Generator
  -> Fail-Safe Controller
  -> Reset Generator

MCU Kick
  -> Sync Edge Detect
  -> Watchdog Core 3 Stage

Motor STEP/DIR/Enable + Safety Sensors
  -> Motor Safety Monitor
  -> Dose Counter
  -> Fault Logger
  -> Status Register
```

## Main Registers

| Address | Register |
|---|---|
| 0x00 | CONTROL |
| 0x01 | TIMER1_RELOAD |
| 0x02 | TIMER2_RELOAD |
| 0x03 | TIMER3_RELOAD |
| 0x04 | PULSE_WIDTH |
| 0x05 | SAFE_CFG |
| 0x06 | DOSE_CFG |
| 0x07 | CLEAR_FAULT |
| 0x08 | KICK |
| 0x09 | STATUS |
| 0x0A | FAULT |
| 0x0B | STEP_COUNT |
| 0x0C | DOSE_LOW |
| 0x0D | DOSE_HIGH |

## Simulation

```bash
cd sim
make wave
```
