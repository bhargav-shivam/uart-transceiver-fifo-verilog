# Parameterized UART Transceiver with Synchronous FIFO (Verilog HDL)

A full-duplex, parameterized UART transceiver implemented in Verilog HDL with synchronous TX/RX FIFO buffers, 16x receiver oversampling, and framing error detection.

## Architecture
- **`baud_gen.v`**: Configurable clock divider generating a 16x oversampling tick (`CLK_FREQ / (BAUD_RATE * 16)`).
- **`sync_fifo.v`**: Parameterized synchronous FIFO using an extra-MSB pointer scheme for `full` and `empty` flag generation.
- **`uart_tx.v`**: 4-state FSM (`IDLE`, `START`, `DATA`, `STOP`) serializing parallel data LSB-first.
- **`uart_rx.v`**: 4-state FSM using 16x oversampling to sample incoming bits at the midpoint and flag stop-bit framing errors.
- **`uart_top.v`**: Top-level integration connecting TX/RX engines, baud generator, and TX/RX FIFOs.

## Simulation & Verification
Verified using **Icarus Verilog** and **GTKWave** via a self-checking loopback testbench (`tb/tb_uart_top.v`) covering back-to-back burst transfers, FIFO status flags, and framing error injection.

```bash
iverilog -o uart_sim rtl/baud_gen.v rtl/sync_fifo.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v tb/tb_uart_top.v
vvp uart_sim
gtkwave uart_tb.vcd
## Simulation Waveform
![UART Loopback Simulation Waveform](waveform.png)
