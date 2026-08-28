`timescale 1ns / 1ps
//
// STEP 6 — Minimal AXI4-Lite slave wrapping the compute core.
//
// NOTE: In practice, do this via Vivado's "Tools > Create and Package
// New IP > AXI4-Lite Peripheral" wizard instead of hand-writing the AXI
// FSM from scratch — it generates a template identical in spirit to this
// file with the read/write state machine already correct, and you just
// add the `sigmoid_pwl` instantiation + register wiring below. This file
// is here so you know exactly what to edit in that generated template,
// and so you can simulate register behavior without opening Vivado.
//
// Register map (see docs/register_map.md):
//   0x00 slv_reg0 : [15:0] input data (W), [16] start (W)
//   0x04 slv_reg1 : [15:0] output data (R)
//   0x08 slv_reg2 : [0] valid (R), [1] busy (R)
//
module axi_lite_wrapper #(
    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 4
)(
    input  wire                              s_axi_aclk,
    input  wire                              s_axi_aresetn,

    input  wire [C_S_AXI_ADDR_WIDTH-1:0]     s_axi_awaddr,
    input  wire                              s_axi_awvalid,
    output reg                               s_axi_awready,

    input  wire [C_S_AXI_DATA_WIDTH-1:0]     s_axi_wdata,
    input  wire [C_S_AXI_DATA_WIDTH/8-1:0]   s_axi_wstrb,
    input  wire                              s_axi_wvalid,
    output reg                               s_axi_wready,

    output reg  [1:0]                        s_axi_bresp,
    output reg                               s_axi_bvalid,
    input  wire                              s_axi_bready,

    input  wire [C_S_AXI_ADDR_WIDTH-1:0]     s_axi_araddr,
    input  wire                              s_axi_arvalid,
    output reg                               s_axi_arready,

    output reg  [C_S_AXI_DATA_WIDTH-1:0]     s_axi_rdata,
    output reg  [1:0]                        s_axi_rresp,
    output reg                               s_axi_rvalid,
    input  wire                              s_axi_rready
);

    // ---- Software-facing registers ----
    reg [31:0] slv_reg0; // input + start
    reg [31:0] slv_reg1; // output (read-only from SW side, driven by core)
    reg [31:0] slv_reg2; // status (read-only from SW side, driven by core)

    wire signed [15:0] core_din   = slv_reg0[15:0];
    wire               core_start = slv_reg0[16];
    wire signed [15:0] core_dout;
    wire               core_valid;

    // ---- Instantiate your compute core here ----
    sigmoid_pwl core_inst (
        .clk        (s_axi_aclk),
        .rst_n      (s_axi_aresetn),
        .din_q4_12  (core_din),
        .valid_in   (core_start),
        .dout_q4_12 (core_dout),
        .valid_out  (core_valid)
    );

    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
            slv_reg1 <= 32'd0;
            slv_reg2 <= 32'd0;
        end else begin
            if (core_valid) begin
                slv_reg1 <= {16'd0, core_dout};
                slv_reg2 <= 32'd1; // valid=1
            end
        end
    end

    // ---- AXI4-Lite write channel (simple always-ready FSM) ----
    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
            s_axi_awready <= 1'b0;
            s_axi_wready  <= 1'b0;
            s_axi_bvalid  <= 1'b0;
            s_axi_bresp   <= 2'b00;
            slv_reg0      <= 32'd0;
        end else begin
            s_axi_awready <= s_axi_awvalid && s_axi_wvalid && !s_axi_awready;
            s_axi_wready  <= s_axi_awvalid && s_axi_wvalid && !s_axi_wready;

            if (s_axi_awvalid && s_axi_wvalid && s_axi_awready && s_axi_wready) begin
                case (s_axi_awaddr[3:2])
                    2'b00: slv_reg0 <= s_axi_wdata; // 0x00
                    default: ; // slv_reg1/2 are read-only from software
                endcase
                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= 2'b00; // OKAY
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    // ---- AXI4-Lite read channel ----
    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
            s_axi_arready <= 1'b0;
            s_axi_rvalid  <= 1'b0;
            s_axi_rresp   <= 2'b00;
            s_axi_rdata   <= 32'd0;
        end else begin
            s_axi_arready <= s_axi_arvalid && !s_axi_arready;
            if (s_axi_arvalid && s_axi_arready) begin
                case (s_axi_araddr[3:2])
                    2'b00: s_axi_rdata <= slv_reg0;
                    2'b01: s_axi_rdata <= slv_reg1;
                    2'b10: s_axi_rdata <= slv_reg2;
                    default: s_axi_rdata <= 32'd0;
                endcase
                s_axi_rvalid <= 1'b1;
                s_axi_rresp  <= 2'b00;
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

endmodule
