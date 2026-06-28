# ASIC-style Countdown Watchdog Specification

## Timer architecture

All watchdog stages use countdown timers.

```text
start/reload -> counter <= reload_value
active       -> counter <= counter - 1
timeout      -> counter == 1
expired      -> counter = 0
```

This is suitable for ASIC-style RTL because terminal-count logic is simple, reset/reload behavior is deterministic, and no gated clock is required.

## Timer1: Window watchdog

Timer1 checks two conditions:

1. Missing TICK: no valid TICK before counter reaches zero.
2. Early TICK: TICK arrives before WINDOW_TIME has elapsed.

For countdown mode:

```text
elapsed_time = reload_value - counter_value
window_open  = counter_value <= reload_value - window_value
```

## Timer2: NMI / safe stage

Timer2 starts after Timer1 fault. If MCU cannot clear the fault within 10 ms, Timer2 asserts NMI and activates safe mode/motor disable.

## Timer3: fault log delay / reset stage

Timer3 starts after Timer2 timeout. It gives a 15 ms grace period for EEPROM/fault logging, then asserts reset_out for 20 ms.

## Test scenarios

- Scenario 0: Golden run / normal operation
- Scenario 1: Software recovery through IRQ
- Scenario 2: Hardware interlock by NMI
- Scenario 3: Fault log delay and reset shutdown
- Scenario 4: Early TICK window fault
