`timescale 1 ns / 1 ps

module BoardClock_tb;
    logic clk = 0;
    logic reset = 0;
    logic [15:0] switches_in = 16'h8000;
    wire [15:0] leds_out;
    realtime rising_edge, falling_edge;

    Basys3Top board(.clk(clk), .reset(reset),
        .switches_in(switches_in), .leds_out(leds_out));

    always #5 clk = ~clk;

    initial begin
        // Assert board reset after configuration and settle the boot switch.
        #200 reset = 1;
        @(posedge board.cpu_clk);
        rising_edge = $realtime;
        @(negedge board.cpu_clk);
        falling_edge = $realtime;
        @(posedge board.cpu_clk);
        if (($realtime - rising_edge) != 1000.0 ||
            ($realtime - falling_edge) != 500.0 ||
            (falling_edge - rising_edge) != 500.0)
            $fatal(1, "Expected a 1 MHz CPU clock at 50 percent duty cycle");

        @(negedge board.cpu_clk);
        reset = 0;
        repeat (2) begin
            @(posedge board.cpu_clk);
            #1;
            if (board.reset_sync[2] !== 1'b1)
                $fatal(1, "CPU reset released before switch synchronization");
        end
        @(posedge board.cpu_clk);
        #1;
        if (board.reset_sync[2] !== 1'b0 || board.cpu.pc_current !== 32'h400)
            $fatal(1, "SW15 high must boot Task 2 at 0x400");

        @(negedge board.cpu_clk);
        switches_in = 0;
        repeat (3) @(negedge board.cpu_clk);
        if (board.cpu.pc_current < 32'h400)
            $fatal(1, "Switching mode during execution must not reboot the CPU");

        reset = 1;
        repeat (3) @(negedge board.cpu_clk);
        reset = 0;
        repeat (3) @(posedge board.cpu_clk);
        #1;
        if (board.reset_sync[2] !== 1'b0 || board.cpu.pc_current !== 32'h0)
            $fatal(1, "SW15 low must boot Task 1 at 0x0 after reset");

        $display("PASS BoardClock_tb: 1000 ns period, 500 ns high and low, both boot modes");
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "BoardClock_tb timed out");
    end
endmodule
