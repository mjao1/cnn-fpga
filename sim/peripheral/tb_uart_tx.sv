`timescale 1ns / 1ps

module tb_uart_tx;

    parameter int unsigned BAUD_DIV = 32;
    parameter int CLK_PERIOD = 10;
    parameter real BIT_NS = BAUD_DIV * CLK_PERIOD;

    logic clk;
    logic rst;
    logic [7:0] data;
    logic start;
    logic tx;
    logic busy;

    uart_tx #(
        .BAUD_DIV(BAUD_DIV)
    ) dut (
        .clk_i(clk),
        .rst_i(rst),
        .data_i(data),
        .start_i(start),
        .tx_o(tx),
        .busy_o(busy)
    );

    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    task uart_recv_async(output logic [7:0] b);
        integer k;
        begin : recv
            for (k = 0; k < 500000; k++) begin
                if (tx === 1'b0)
                    disable recv;
                @(posedge clk);
            end
            $display("FAIL: timeout waiting for start bit");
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

    task send_and_check(input logic [7:0] expected);
        logic [7:0] got;
        begin
            @(posedge clk);
            data  = expected;
            start = 1'b1;
            @(posedge clk);
            #1;
            start = 1'b0;
            if (busy !== 1'b1) begin
                $display("FAIL: busy not set after start");
                $finish(1);
            end
            uart_recv_async(got);
            if (got !== expected) begin
                $display("FAIL: expected %h got %h", expected, got);
                $finish(1);
            end
            begin : wait_idle
                integer n;
                for (n = 0; n < 500000; n++) begin
                    if (busy === 1'b0)
                        disable wait_idle;
                    @(posedge clk);
                end
                $display("FAIL: timeout waiting for busy clear");
                $finish(1);
            end
            $display("PASS: transmitted %h", expected);
        end
    endtask

    initial begin
        rst   = 1'b1;
        start = 1'b0;
        data  = 8'd0;
        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (10) @(posedge clk);

        if (tx !== 1'b1) begin
            $display("FAIL: tx idle not high");
            $finish(1);
        end

        send_and_check(8'hA5);
        repeat (20) @(posedge clk);
        send_and_check(8'h00);
        repeat (20) @(posedge clk);
        send_and_check(8'hFF);
        repeat (20) @(posedge clk);
        send_and_check(8'h30);
        repeat (20) @(posedge clk);
        send_and_check(8'h39);

        $finish(0);
    end

endmodule
