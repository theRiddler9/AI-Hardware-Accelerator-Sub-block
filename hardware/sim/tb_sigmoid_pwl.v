`timescale 1ns / 1ps
//
// STEP 5 — Testbench. Reads data/test_vectors/vectors.csv (din_hex,dout_hex)
// and checks the RTL core matches the Python fixed-point model bit-exactly.
//
// Run with: iverilog -o sim.out tb_sigmoid_pwl.v ../src/core/sigmoid_pwl.v \
//           && vvp sim.out
// (or add both files to a Vivado simulation source set and run behavioral sim)
//
module tb_sigmoid_pwl;

    reg         clk = 0;
    reg         rst_n = 0;
    reg  signed [15:0] din_q4_12 = 0;
    reg         valid_in = 0;
    wire signed [15:0] dout_q4_12;
    wire        valid_out;

    integer errors = 0;
    integer checked = 0;

    sigmoid_pwl dut (
        .clk(clk), .rst_n(rst_n),
        .din_q4_12(din_q4_12), .valid_in(valid_in),
        .dout_q4_12(dout_q4_12), .valid_out(valid_out)
    );

    always #5 clk = ~clk; // 100 MHz

    // --- Load vectors from CSV (skip header row) ---
    integer fd, r;
    reg [8*32-1:0] line;
    reg [15:0] din_arr  [0:255];
    reg [15:0] dout_arr [0:255];
    integer n_vectors = 0;

    initial begin
        fd = $fopen("../../data/test_vectors/vectors.csv", "r");
        if (fd == 0) begin
            $display("ERROR: run model/generate_coeffs.py first to create vectors.csv");
            $finish;
        end
        r = $fgets(line, fd); // skip header
        while (!$feof(fd)) begin
            r = $fscanf(fd, "%*f,%h,%h\n", din_arr[n_vectors], dout_arr[n_vectors]);
            if (r == 2) n_vectors = n_vectors + 1;
        end
        $fclose(fd);
        $display("Loaded %0d test vectors", n_vectors);
    end

    integer i;
    initial begin
        rst_n = 0; valid_in = 0;
        #20 rst_n = 1;
        #10;
        for (i = 0; i < n_vectors; i = i + 1) begin
            @(posedge clk);
            din_q4_12 = din_arr[i];
            valid_in  = 1;
            @(posedge clk);
            valid_in  = 0;
            // 3-stage pipeline latency
            repeat (3) @(posedge clk);
            checked = checked + 1;
            if (dout_q4_12 !== dout_arr[i]) begin
                errors = errors + 1;
                $display("MISMATCH #%0d: din=%h expected=%h got=%h",
                          i, din_arr[i], dout_arr[i], dout_q4_12);
            end
        end
        $display("Checked %0d vectors, %0d mismatches", checked, errors);
        if (errors == 0) $display("PASS");
        else $display("FAIL");
        $finish;
    end

endmodule
