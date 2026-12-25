`timescale 1ns / 1ps

module tb_fpga_top_uart;

    localparam int unsigned BAUD_DIV = 16;
    localparam int CLK_PERIOD = 10;
    localparam real BIT_NS = BAUD_DIV * CLK_PERIOD;
    localparam int NUM_PIXELS = 784;
    localparam logic [3:0] EXPECTED_DIGIT = 4'd4;

    logic clk;
    logic rst;
    logic rx;
    logic tx;
    logic [6:0] seg7;
    logic [7:0] an;
    logic [3:0] led;

    logic [7:0] test_image [0:NUM_PIXELS-1];

    fpga_top #(
        .BAUD_DIV(BAUD_DIV)
    ) dut (
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .tx(tx),
        .seg7(seg7),
        .an(an),
        .led(led)
    );

    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    task uart_send_async(input logic [7:0] b);
        integer k;
        rx = 1'b0;
        #(BIT_NS);
        for (k = 0; k < 8; k++) begin
            rx = b[k];
            #(BIT_NS);
        end
        rx = 1'b1;
        #(BIT_NS);
    endtask

    task send_image;
        integer i;
        for (i = 0; i < NUM_PIXELS; i++)
            uart_send_async(test_image[i]);
    endtask

    task uart_recv_async(output logic [7:0] b);
        integer k;
        begin : recv
            for (k = 0; k < 20000000; k++) begin
                if (tx === 1'b0)
                    disable recv;
                @(posedge clk);
            end
            $display("FAIL: timeout waiting for UART TX start bit");
            $finish(1);
        end
        #(BIT_NS / 2);
        if (tx !== 1'b0) begin
            $display("FAIL: start bit not low at mid-bit");
            $finish(1);
        end
        for (k = 0; k < 8; k++) begin
            #(BIT_NS);
            b[k] = tx;
        end
        #(BIT_NS);
        if (tx !== 1'b1) begin
            $display("FAIL: stop bit not high");
            $finish(1);
        end
    endtask

    logic [7:0] rx_byte;
    logic [7:0] expected_byte;

    initial begin
        $readmemh("sim/cnn/test_images/test_image_4.mem", test_image);
        expected_byte = 8'h30 + {4'd0, EXPECTED_DIGIT};

        rst = 1'b1;
        rx  = 1'b1;
        repeat (8) @(posedge clk);
        rst = 1'b0;
        repeat (20) @(posedge clk);

        if (tx !== 1'b1) begin
            $display("FAIL: tx idle not high after reset");
            $finish(1);
        end

        fork
            send_image;
            uart_recv_async(rx_byte);
        join

        if (rx_byte !== expected_byte) begin
            $display("FAIL: expected ASCII %c (%h) got %h", expected_byte, expected_byte, rx_byte);
            $finish(1);
        end

        $display("PASS: predicted digit ASCII %c", rx_byte);
        $finish(0);
    end

    initial begin
        #(CLK_PERIOD * 20000000);
        $display("FAIL: timeout waiting for inference UART TX");
        $finish(1);
    end

endmodule
