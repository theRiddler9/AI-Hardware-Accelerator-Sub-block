`timescale 1ns / 1ps
//
// STEP 4 — RTL core. Must match model/fixed_point_model.py bit-for-bit.
// Q4.12 fixed point, 3-stage pipeline (abs -> PWL calc -> sign restore).
//
module sigmoid_pwl (
    input  wire              clk,
    input  wire              rst_n,
    input  wire signed [15:0] din_q4_12,
    input  wire               valid_in,
    output reg  signed [15:0] dout_q4_12,
    output reg                valid_out
);

    // Pipeline Stage 1 Registers
    reg        sign_reg;
    reg [15:0] abs_x;
    reg        stage1_valid;

    // Pipeline Stage 2 Registers
    reg signed [15:0] y_pos;
    reg               stage2_sign;
    reg               stage2_valid;

    // Stage 1: Absolute value extraction
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sign_reg     <= 1'b0;
            abs_x        <= 16'd0;
            stage1_valid <= 1'b0;
        end else begin
            stage1_valid <= valid_in;
            sign_reg     <= din_q4_12[15];
            abs_x        <= din_q4_12[15] ? -din_q4_12 : din_q4_12;
        end
    end

    // Stage 2: Piecewise linear calculation using shifts and adds
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_pos        <= 16'd0;
            stage2_sign  <= 1'b0;
            stage2_valid <= 1'b0;
        end else begin
            stage2_valid <= stage1_valid;
            stage2_sign  <= sign_reg;

            // Q4.12 thresholds: 1.0 = 16'h1000, 2.375 = 16'h2600, 5.0 = 16'h5000
            if (abs_x >= 16'h5000) begin
                y_pos <= 16'h1000; // y = 1.0
            end else if (abs_x >= 16'h2600) begin
                y_pos <= (abs_x >> 5) + 16'd3456;  // y = 0.03125x + 0.84375
            end else if (abs_x >= 16'h1000) begin
                y_pos <= (abs_x >> 3) + 16'd2560;  // y = 0.125x + 0.625
            end else begin
                y_pos <= (abs_x >> 2) + 16'd2048;  // y = 0.25x + 0.5
            end
        end
    end

    // Stage 3: Output generation (Inversion for negative inputs)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dout_q4_12 <= 16'd0;
            valid_out  <= 1'b0;
        end else begin
            valid_out  <= stage2_valid;
            dout_q4_12 <= stage2_sign ? (16'h1000 - y_pos) : y_pos;
        end
    end

endmodule
