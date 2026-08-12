# CAN Bus Controller in Verilog

## 📌 Project Overview

This project implements a **CAN (Controller Area Network) Bus Transmitter** using Verilog HDL.

The design is based on the **CAN 2.0A standard** and supports standard CAN frames with an **11-bit identifier** and up to **8 bytes of data**.

The project is intended for **ECE, VLSI, FPGA, and Digital Design** applications.

---

## 🎯 Objectives

- Design a CAN bus controller using Verilog HDL.
- Generate a standard CAN data frame.
- Support 11-bit CAN identifiers.
- Support DLC values from 0 to 8 bytes.
- Generate a CRC-15 value.
- Implement CAN ACK detection.
- Verify the design using a Verilog testbench.
- Analyze the transmission using simulation waveforms.

---

## 🧩 Features

- CAN 2.0A standard frame format
- 11-bit identifier
- Data length code (DLC)
- Up to 8-byte payload
- CRC-15 generation
- ACK slot monitoring
- Start-of-frame generation
- End-of-frame generation
- Transmission status signals
- Error indication
- Parameterized clock and CAN baud rate

---

## 🏗️ Block Diagram

```text
                 +----------------------+
                 |    CAN Controller    |
                 |                      |
 TX_START ------>|                      |
 TX_ID ---------->|                    |
 TX_DLC --------->|                    |
 TX_DATA -------->|                    |
                 |                      |
                 |  Frame Generator     |
                 |       ↓              |
                 |  CRC Generator       |
                 |       ↓              |
                 |  CAN TX Logic        |
                 |       ↓              |
                 +----------+-----------+
                            |
                            |
                         CAN_TX
                            |
                     +------+------+
                     |   CAN Bus   |
                     +------+------+
                            |
                         CAN_RX
                            |
                 +----------+-----------+
                 |   ACK Detection      |
                 +----------------------+