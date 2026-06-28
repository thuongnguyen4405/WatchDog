# Automated Syringe Pump Supervisor - ASIC Countdown Watchdog

This version rewrites the project as an ASIC-style countdown watchdog for an Automated Syringe Pump Supervisor.

## Main features

- 3-stage watchdog using countdown timers
- Timer1 window watchdog: timeout + early TICK detection
- Timer2 safe recovery timer: NMI + safe mode + motor disable
- Timer3 fault log delay timer: reset_out pulse
- UART command/config front-end
- Motor safety monitor for A4988/DRV8825 STEP/ENABLE observation
- Dose counter based on step count
- Fault injection testbench

## Timing baseline in testbench

| Parameter | Value |
|---|---|
| TICK_PERIOD | 50 ms |
| WINDOW_TIME | 10 ms |
| Timer1 timeout | 50 ms |
| IRQ_OUT width | 5 ms |
| Timer2 timeout | 10 ms |
| NMI_OUT width | 5 ms |
| Timer3 timeout | 15 ms |
| RST_OUT width | 20 ms |

## Run ModelSim

```bash
cd sim
make clean
make compile
make sim
```

Open waveform:

```bash
make wave
```
