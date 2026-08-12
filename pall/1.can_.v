`timescale 1ns/1ps

module can_tx #(
    parameter CLK_FREQ = 50_000_000,
    parameter CAN_BAUD = 500_000
)(
    input  wire        clk,
    input  wire        reset,

    input  wire        tx_start,
    input  wire [10:0] tx_id,
    input  wire [3:0]  tx_dlc,
    input  wire [63:0] tx_data,

    input  wire        can_rx,

    output reg         can_tx,
    output reg         tx_busy,
    output reg         tx_done,
    output reg         tx_error
);

    localparam integer BIT_TICKS = CLK_FREQ / CAN_BAUD;

    reg [31:0] baud_counter;

    reg [10:0] id_reg;
    reg [3:0]  dlc_reg;
    reg [63:0] data_reg;

    reg [7:0] frame_bits;
    reg [7:0] bit_index;

    reg [14:0] crc;
    reg [5:0]  crc_count;

    reg [3:0] state;

    localparam IDLE       = 4'd0;
    localparam SOF        = 4'd1;
    localparam ID          = 4'd2;
    localparam RTR         = 4'd3;
    localparam IDE         = 4'd4;
    localparam RESERVED    = 4'd5;
    localparam DLC         = 4'd6;
    localparam DATA        = 4'd7;
    localparam CRC         = 4'd8;
    localparam CRC_DELIM   = 4'd9;
    localparam ACK         = 4'd10;
    localparam ACK_DELIM   = 4'd11;
    localparam EOF         = 4'd12;
    localparam ERROR       = 4'd13;

    reg [6:0] data_bit_count;
    reg [3:0] dlc_count;
    reg [3:0] eof_count;

    function [14:0] next_crc;
        input [14:0] crc_in;
        input        bit_in;

        reg feedback;
        begin
            feedback = bit_in ^ crc_in[14];

            next_crc[14] = crc_in[13];
            next_crc[13] = crc_in[12];
            next_crc[12] = crc_in[11];
            next_crc[11] = crc_in[10];
            next_crc[10] = crc_in[9];
            next_crc[9]  = crc_in[8];
            next_crc[8]  = crc_in[7];
            next_crc[7]  = crc_in[6];
            next_crc[6]  = crc_in[5] ^ feedback;
            next_crc[5]  = crc_in[4];
            next_crc[4]  = crc_in[3];
            next_crc[3]  = crc_in[2];
            next_crc[2]  = crc_in[1];
            next_crc[1]  = crc_in[0] ^ feedback;
            next_crc[0]  = feedback;
        end
    endfunction

    always @(posedge clk or posedge reset) begin

        if (reset) begin
            can_tx       <= 1'b1;
            tx_busy      <= 1'b0;
            tx_done      <= 1'b0;
            tx_error     <= 1'b0;

            baud_counter <= 0;

            id_reg       <= 0;
            dlc_reg      <= 0;
            data_reg     <= 0;

            crc          <= 0;
            crc_count    <= 0;

            data_bit_count <= 0;
            dlc_count      <= 0;
            eof_count      <= 0;

            state <= IDLE;
        end

        else begin

            tx_done  <= 1'b0;
            tx_error <= 1'b0;

            if (state == IDLE) begin

                can_tx  <= 1'b1;
                tx_busy <= 1'b0;

                if (tx_start) begin

                    id_reg   <= tx_id;
                    dlc_reg  <= tx_dlc;
                    data_reg <= tx_data;

                    crc <= 15'b0;

                    tx_busy <= 1'b1;

                    state <= SOF;
                end
            end

            else begin

                if (baud_counter < BIT_TICKS-1) begin
                    baud_counter <= baud_counter + 1;
                end

                else begin

                    baud_counter <= 0;

                    case (state)

                        // Start of frame - dominant
                        SOF: begin
                            can_tx <= 1'b0;

                            crc <= next_crc(15'b0, 1'b0);

                            bit_index <= 0;
                            state <= ID;
                        end

                        // 11-bit identifier
                        ID: begin

                            can_tx <= id_reg[10-bit_index];

                            crc <= next_crc(
                                crc,
                                id_reg[10-bit_index]
                            );

                            if (bit_index == 10) begin
                                bit_index <= 0;
                                state <= RTR;
                            end
                            else begin
                                bit_index <= bit_index + 1;
                            end
                        end

                        // Data frame RTR = dominant
                        RTR: begin

                            can_tx <= 1'b0;

                            crc <= next_crc(crc, 1'b0);

                            state <= IDE;
                        end

                        // Standard frame IDE = dominant
                        IDE: begin

                            can_tx <= 1'b0;

                            crc <= next_crc(crc, 1'b0);

                            state <= RESERVED;
                        end

                        // Reserved bit
                        RESERVED: begin

                            can_tx <= 1'b0;

                            crc <= next_crc(crc, 1'b0);

                            dlc_count <= 0;

                            state <= DLC;
                        end

                        // DLC
                        DLC: begin

                            can_tx <= dlc_reg[3-dlc_count];

                            crc <= next_crc(
                                crc,
                                dlc_reg[3-dlc_count]
                            );

                            if (dlc_count == 3) begin
                                data_bit_count <= 0;

                                if (dlc_reg == 0)
                                    state <= CRC;
                                else
                                    state <= DATA;
                            end
                            else begin
                                dlc_count <= dlc_count + 1;
                            end
                        end

                        // Data field
                        DATA: begin

                            can_tx <= data_reg[
                                63-data_bit_count
                            ];

                            crc <= next_crc(
                                crc,
                                data_reg[63-data_bit_count]
                            );

                            if (data_bit_count ==
                                ((dlc_reg * 8)-1)) begin

                                crc_count <= 0;
                                state <= CRC;

                            end
                            else begin
                                data_bit_count <=
                                    data_bit_count + 1;
                            end
                        end

                        // CRC sequence
                        CRC: begin

                            can_tx <= crc[14-crc_count];

                            if (crc_count == 14) begin
                                state <= CRC_DELIM;
                            end
                            else begin
                                crc_count <= crc_count + 1;
                            end
                        end

                        // CRC delimiter
                        CRC_DELIM: begin

                            can_tx <= 1'b1;

                            state <= ACK;
                        end

                        // ACK slot
                        ACK: begin

                            // Receiver should pull CAN bus dominant
                            // during ACK slot.
                            can_tx <= 1'b1;

                            if (can_rx == 1'b0) begin
                                state <= ACK_DELIM;
                            end
                            else begin
                                state <= ERROR;
                            end
                        end

                        // ACK delimiter
                        ACK_DELIM: begin

                            can_tx <= 1'b1;

                            eof_count <= 0;

                            state <= EOF;
                        end

                        // Seven recessive EOF bits
                        EOF: begin

                            can_tx <= 1'b1;

                            if (eof_count == 6) begin

                                tx_busy <= 1'b0;
                                tx_done <= 1'b1;

                                state <= IDLE;

                            end
                            else begin
                                eof_count <= eof_count + 1;
                            end
                        end

                        ERROR: begin

                            can_tx   <= 1'b1;
                            tx_busy  <= 1'b0;
                            tx_error <= 1'b1;

                            state <= IDLE;
                        end

                        default: begin
                            state <= IDLE;
                        end

                    endcase
                end
            end
        end
    end

endmodule