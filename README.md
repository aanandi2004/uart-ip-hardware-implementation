# UART Controller IP (SystemVerilog)

A synthesizable UART Controller IP designed in SystemVerilog supporting configurable baud rates, FIFO buffering, parity generation/checking, frame error detection, and multi-byte data transfer.

---

## Features

- Configurable Baud Rate Generator
- UART Transmitter
- UART Receiver
- TX FIFO
- RX FIFO
- TX Controller
- RX Controller
- Even/Odd/No Parity
- Framing Error Detection
- FIFO Overflow Detection
- Multi-byte Transfer
- Loopback Verification
- Synthesizable RTL
- Yosys Netlist Generation
- OpenLane RTL-to-GDS Flow

---

## Architecture

```
             +----------------------+
             | Baud Rate Generator  |
             +----------+-----------+
                        |
            baud_tick
                        |
      +-----------------+-----------------+
      |                                   |
+-----v------+                     +------v------+
| TX Control |                     | RX Control  |
+-----+------+                     +------+------+
      |                                   |
+-----v------+                     +------v------+
| TX FIFO     |                    | RX FIFO     |
+-----+------+                     +------+------+
      |                                   |
+-----v------+                     +------v------+
| UART TX     |<------Serial------>| UART RX     |
+------------+                     +-------------+
```

---

## Project Structure

```
docs/
rtl/
tb/
sim/
synthesis/
layout/
floorplan/
gds/
sta/
uvm/
```

---

## RTL Modules

| Module | Description |
|---------|-------------|
| baud_gen.sv | Configurable baud rate generator |
| fifo.sv | Generic synchronous FIFO |
| uart_tx.sv | UART transmitter |
| uart_rx.sv | UART receiver |
| uart_tx_controller.sv | TX FIFO controller |
| uart_rx_controller.sv | RX FIFO controller |
| uart_top.sv | Top-level UART IP |

---

## Verification

Simulation performed using

- Icarus Verilog
- GTKWave

Verification includes

- Single-byte transmission
- Multi-byte transmission
- FIFO operation
- Configurable baud rate
- Loopback testing
- Overflow detection
- Parity verification
- Framing error detection

---

## Synthesis

Synthesized using

- Yosys

Outputs

- Gate-level Netlist
- RTL Statistics
- Module Schematics

---

## Physical Design

Implemented using

- OpenLane
- Sky130 PDK

Flow

- Floorplanning
- Placement
- Clock Tree Synthesis
- Routing
- Static Timing Analysis

---

## Documentation

Schematics generated using Yosys.

Waveforms generated using GTKWave.

---

## Tools

- SystemVerilog
- Icarus Verilog
- GTKWave
- Yosys
- OpenLane
- Sky130 PDK

---

## Future Improvements

- APB Bus Interface
- Interrupt Support
- DMA Interface
- UVM Verification Environment
- Formal Verification

## Author

**Aanandi Aarya**