`timescale 1ns/1ps

module tb_can_tx;

    reg clk;
    reg reset;

    reg        tx_start;
    reg [10:0] tx_id;
    reg [3:0]  tx_dlc;
    reg [63:0] tx_data;

    wire can_tx;
    reg  can_rx;

    wire tx_busy;
    wire tx_done;
    wire tx_error;

    // Use 1 MHz clock for faster simulation
    can_tx #(
        .CLK_FREQ(1_000_000),
        .CAN_BAUD(100_000)
    ) dut (
        .clk(clk),
        .reset(reset),

        .tx_start(tx_start),
        .tx_id(tx_id),
        .tx_dlc(tx_dlc),
        .tx_data(tx_data),

        .can_rx(can_rx),

        .can_tx(can_tx),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .tx_error(tx_error)
    );

    // 1 MHz clock
    always #500 clk = ~clk;

    initial begin

        clk = 0;
        reset = 1;

        tx_start = 0;
        tx_id    = 11'h123;
        tx_dlc   = 4'd8;

        tx_data = 64'h1122334455667788;

        // ACK from another CAN node
        can_rx = 1'b1;

        #5000;

        reset = 0;

        #5000;

        $display("------------------------------------------");
        $display("CAN BUS TRANSMITTER TEST");
        $display("------------------------------------------");

        $display("CAN ID       = 0x%03h", tx_id);
        $display("DLC          = %0d", tx_dlc);
        $display("DATA         = 0x%016h", tx_data);

        // Start transmission
        tx_start = 1'b1;

        #1000;

        tx_start = 1'b0;

        // Wait until ACK slot
        wait (tx_busy == 1'b1);

        // Simulate another CAN node acknowledging
        #150000;
        can_rx = 1'b0;

        #10000;
        can_rx = 1'b1;

        wait (tx_done == 1'b1);

        $display("------------------------------------------");
        $display("CAN TRANSMISSION COMPLETE");
        $display("TX DONE      = %b", tx_done);
        $display("TX ERROR     = %b", tx_error);
        $display("------------------------------------------");

        #10000;

        $finish;

    end

endmodule