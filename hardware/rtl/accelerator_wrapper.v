/*
    Module: accelerator_wrapper
    Description: Wrapper for CNN accelerator with status registers and interrupt support
    Author: System Integration
    Date: 2025-11-24

    This module wraps the original accelerator_control module and adds:
    - Status registers for MicroBlaze monitoring
    - Interrupt generation
    - Extended register interface
*/

`timescale 1ns/1ps

module accelerator_wrapper #(
    parameter C_S_AXI_DATA_WIDTH = 32,
    parameter C_S_AXI_ADDR_WIDTH = 16,
    parameter C_M_AXI_ADDR_WIDTH = 32,
    parameter C_M_AXI_DATA_WIDTH = 512
)(
    // System clocks and resets
    input  wire                             s_axi_aclk,         // 100MHz for MicroBlaze interface
    input  wire                             s_axi_aresetn,
    input  wire                             accel_clk,          // 200MHz for accelerator
    input  wire                             accel_resetn,

    // AXI-lite Slave Interface (from MicroBlaze)
    // Write Address Channel
    input  wire [C_S_AXI_ADDR_WIDTH-1:0]   s_axi_awaddr,
    input  wire [2:0]                       s_axi_awprot,
    input  wire                             s_axi_awvalid,
    output wire                             s_axi_awready,

    // Write Data Channel
    input  wire [C_S_AXI_DATA_WIDTH-1:0]   s_axi_wdata,
    input  wire [(C_S_AXI_DATA_WIDTH/8)-1:0] s_axi_wstrb,
    input  wire                             s_axi_wvalid,
    output wire                             s_axi_wready,

    // Write Response Channel
    output wire [1:0]                       s_axi_bresp,
    output wire                             s_axi_bvalid,
    input  wire                             s_axi_bready,

    // Read Address Channel
    input  wire [C_S_AXI_ADDR_WIDTH-1:0]   s_axi_araddr,
    input  wire [2:0]                       s_axi_arprot,
    input  wire                             s_axi_arvalid,
    output wire                             s_axi_arready,

    // Read Data Channel
    output wire [C_S_AXI_DATA_WIDTH-1:0]   s_axi_rdata,
    output wire [1:0]                       s_axi_rresp,
    output wire                             s_axi_rvalid,
    input  wire                             s_axi_rready,

    // AXI4 Master Interface (to DDR)
    // Read Address Channel
    output wire [C_M_AXI_ADDR_WIDTH-1:0]   m_axi_araddr,
    output wire [7:0]                       m_axi_arlen,
    output wire [2:0]                       m_axi_arsize,
    output wire [1:0]                       m_axi_arburst,
    output wire                             m_axi_arlock,
    output wire [3:0]                       m_axi_arcache,
    output wire [2:0]                       m_axi_arprot,
    output wire [3:0]                       m_axi_arqos,
    output wire                             m_axi_arvalid,
    input  wire                             m_axi_arready,

    // Read Data Channel
    input  wire [C_M_AXI_DATA_WIDTH-1:0]   m_axi_rdata,
    input  wire [1:0]                       m_axi_rresp,
    input  wire                             m_axi_rlast,
    input  wire                             m_axi_rvalid,
    output wire                             m_axi_rready,

    // Write Address Channel
    output wire [C_M_AXI_ADDR_WIDTH-1:0]   m_axi_awaddr,
    output wire [7:0]                       m_axi_awlen,
    output wire [2:0]                       m_axi_awsize,
    output wire [1:0]                       m_axi_awburst,
    output wire                             m_axi_awlock,
    output wire [3:0]                       m_axi_awcache,
    output wire [2:0]                       m_axi_awprot,
    output wire [3:0]                       m_axi_awqos,
    output wire                             m_axi_awvalid,
    input  wire                             m_axi_awready,

    // Write Data Channel
    output wire [C_M_AXI_DATA_WIDTH-1:0]   m_axi_wdata,
    output wire [C_M_AXI_DATA_WIDTH/8-1:0] m_axi_wstrb,
    output wire                             m_axi_wlast,
    output wire                             m_axi_wvalid,
    input  wire                             m_axi_wready,

    // Write Response Channel
    input  wire [1:0]                       m_axi_bresp,
    input  wire                             m_axi_bvalid,
    output wire                             m_axi_bready,

    // Interrupt Output
    output wire                             interrupt
);

    // Internal AXI-lite signals for accelerator
    wire [7:0]  accel_axi_awaddr;
    wire [2:0]  accel_axi_awprot;
    wire        accel_axi_awvalid;
    wire        accel_axi_awready;
    wire [31:0] accel_axi_wdata;
    wire [3:0]  accel_axi_wstrb;
    wire        accel_axi_wvalid;
    wire        accel_axi_wready;
    wire [1:0]  accel_axi_bresp;
    wire        accel_axi_bvalid;
    wire        accel_axi_bready;
    wire [7:0]  accel_axi_araddr;
    wire [2:0]  accel_axi_arprot;
    wire        accel_axi_arvalid;
    wire        accel_axi_arready;
    wire [31:0] accel_axi_rdata;
    wire [1:0]  accel_axi_rresp;
    wire        accel_axi_rvalid;
    wire        accel_axi_rready;

    // Status and control signals
    wire [2:0]  task_state;
    wire [2:0]  conv_state;
    wire        accelerator_busy;
    wire        task_done;
    wire        order_done;
    wire [15:0] order_count;

    // Interrupt control registers
    reg  [31:0] intr_enable;
    reg  [31:0] intr_status;
    reg         task_done_d1, task_done_d2;
    reg         order_done_d1, order_done_d2;

    // Extended register interface
    reg         ext_reg_access;
    reg  [31:0] ext_reg_rdata;
    reg         ext_reg_rvalid;

    // Clock domain crossing for status signals
    reg  [2:0]  task_state_sync [2:0];
    reg  [2:0]  conv_state_sync [2:0];
    reg         busy_sync [2:0];
    reg  [15:0] order_count_sync [2:0];

    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            task_state_sync[0] <= 3'd0;
            task_state_sync[1] <= 3'd0;
            task_state_sync[2] <= 3'd0;
            conv_state_sync[0] <= 3'd0;
            conv_state_sync[1] <= 3'd0;
            conv_state_sync[2] <= 3'd0;
            busy_sync[0] <= 1'b0;
            busy_sync[1] <= 1'b0;
            busy_sync[2] <= 1'b0;
            order_count_sync[0] <= 16'd0;
            order_count_sync[1] <= 16'd0;
            order_count_sync[2] <= 16'd0;
        end else begin
            task_state_sync[0] <= task_state;
            task_state_sync[1] <= task_state_sync[0];
            task_state_sync[2] <= task_state_sync[1];

            conv_state_sync[0] <= conv_state;
            conv_state_sync[1] <= conv_state_sync[0];
            conv_state_sync[2] <= conv_state_sync[1];

            busy_sync[0] <= accelerator_busy;
            busy_sync[1] <= busy_sync[0];
            busy_sync[2] <= busy_sync[1];

            order_count_sync[0] <= order_count;
            order_count_sync[1] <= order_count_sync[0];
            order_count_sync[2] <= order_count_sync[1];
        end
    end

    // Edge detection for interrupts
    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            task_done_d1 <= 1'b0;
            task_done_d2 <= 1'b0;
            order_done_d1 <= 1'b0;
            order_done_d2 <= 1'b0;
        end else begin
            task_done_d1 <= task_done;
            task_done_d2 <= task_done_d1;
            order_done_d1 <= order_done;
            order_done_d2 <= order_done_d1;
        end
    end

    wire task_done_edge = task_done_d1 && !task_done_d2;
    wire order_done_edge = order_done_d1 && !order_done_d2;

    // Interrupt status register
    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            intr_status <= 32'd0;
        end else begin
            // Set interrupt flags on edges
            if (task_done_edge)
                intr_status[0] <= 1'b1;
            if (order_done_edge)
                intr_status[1] <= 1'b1;

            // Clear on write (write-1-to-clear)
            if (ext_reg_access && s_axi_wvalid && (s_axi_awaddr[7:0] == 8'h84)) begin
                intr_status <= intr_status & ~s_axi_wdata;
            end
        end
    end

    // Interrupt enable register
    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn) begin
            intr_enable <= 32'd0;
        end else begin
            if (ext_reg_access && s_axi_wvalid && (s_axi_awaddr[7:0] == 8'h88)) begin
                intr_enable <= s_axi_wdata;
            end
        end
    end

    // Generate interrupt
    assign interrupt = |(intr_status & intr_enable);

    // Extended register read mux
    always @(*) begin
        ext_reg_rdata = 32'd0;
        ext_reg_access = 1'b0;

        case (s_axi_araddr[7:0])
            8'h80: begin  // STATUS register
                ext_reg_access = 1'b1;
                ext_reg_rdata = {
                    16'd0,                      // [31:16] Reserved
                    order_count_sync[2],        // [15:8]  Order count
                    1'b0,                       // [7]     Error (not implemented)
                    busy_sync[2],               // [6]     Busy
                    conv_state_sync[2],         // [5:3]   Conv state
                    task_state_sync[2]          // [2:0]   Task state
                };
            end

            8'h84: begin  // INTR_STATUS register
                ext_reg_access = 1'b1;
                ext_reg_rdata = intr_status;
            end

            8'h88: begin  // INTR_ENABLE register
                ext_reg_access = 1'b1;
                ext_reg_rdata = intr_enable;
            end

            8'h8C: begin  // TASK_DONE register
                ext_reg_access = 1'b1;
                ext_reg_rdata = {31'd0, task_done};
            end

            default: begin
                ext_reg_access = 1'b0;
                ext_reg_rdata = 32'd0;
            end
        endcase
    end

    // Extended register read valid
    always @(posedge s_axi_aclk) begin
        if (!s_axi_aresetn)
            ext_reg_rvalid <= 1'b0;
        else if (ext_reg_access && s_axi_arvalid && s_axi_arready)
            ext_reg_rvalid <= 1'b1;
        else if (s_axi_rready)
            ext_reg_rvalid <= 1'b0;
    end

    // AXI-lite address routing
    assign accel_axi_awaddr  = (s_axi_awaddr[7:0] < 8'h80) ? s_axi_awaddr[7:0] : 8'd0;
    assign accel_axi_awprot  = s_axi_awprot;
    assign accel_axi_awvalid = s_axi_awvalid && (s_axi_awaddr[7:0] < 8'h80);
    assign accel_axi_wdata   = s_axi_wdata;
    assign accel_axi_wstrb   = s_axi_wstrb;
    assign accel_axi_wvalid  = s_axi_wvalid && (s_axi_awaddr[7:0] < 8'h80);
    assign accel_axi_bready  = s_axi_bready;

    assign accel_axi_araddr  = (s_axi_araddr[7:0] < 8'h80) ? s_axi_araddr[7:0] : 8'd0;
    assign accel_axi_arprot  = s_axi_arprot;
    assign accel_axi_arvalid = s_axi_arvalid && (s_axi_araddr[7:0] < 8'h80) && !ext_reg_access;
    assign accel_axi_rready  = s_axi_rready;

    // AXI-lite response routing
    assign s_axi_awready = (s_axi_awaddr[7:0] < 8'h80) ? accel_axi_awready : 1'b1;
    assign s_axi_wready  = (s_axi_awaddr[7:0] < 8'h80) ? accel_axi_wready : 1'b1;
    assign s_axi_bresp   = (s_axi_awaddr[7:0] < 8'h80) ? accel_axi_bresp : 2'b00;
    assign s_axi_bvalid  = (s_axi_awaddr[7:0] < 8'h80) ? accel_axi_bvalid : s_axi_wvalid;

    assign s_axi_arready = ext_reg_access ? 1'b1 : accel_axi_arready;
    assign s_axi_rdata   = ext_reg_access ? ext_reg_rdata : accel_axi_rdata;
    assign s_axi_rresp   = ext_reg_access ? 2'b00 : accel_axi_rresp;
    assign s_axi_rvalid  = ext_reg_access ? ext_reg_rvalid : accel_axi_rvalid;

    // Instantiate the original accelerator
    accelerator_control #(
        .MEM_ADDR_WIDTH     (C_M_AXI_ADDR_WIDTH),
        .MEM_DATA_WIDTH     (C_M_AXI_DATA_WIDTH),
        .AXIL_DATA_WIDTH    (32),
        .AXIL_ADDR_WIDTH    (8)
    ) u_accelerator_control (
        // Clocks and resets
        .system_clk         (accel_clk),
        .system_rst_n       (accel_resetn),

        // AXI4 Master (DDR access)
        .m00_axi_araddr     (m_axi_araddr),
        .m00_axi_arlen      (m_axi_arlen),
        .m00_axi_arsize     (m_axi_arsize),
        .m00_axi_arburst    (m_axi_arburst),
        .m00_axi_arlock     (m_axi_arlock),
        .m00_axi_arcache    (m_axi_arcache),
        .m00_axi_arprot     (m_axi_arprot),
        .m00_axi_arqos      (m_axi_arqos),
        .m00_axi_arvalid    (m_axi_arvalid),
        .m00_axi_arready    (m_axi_arready),
        .m00_axi_rdata      (m_axi_rdata),
        .m00_axi_rresp      (m_axi_rresp),
        .m00_axi_rlast      (m_axi_rlast),
        .m00_axi_rvalid     (m_axi_rvalid),
        .m00_axi_rready     (m_axi_rready),
        .m00_axi_awaddr     (m_axi_awaddr),
        .m00_axi_awlen      (m_axi_awlen),
        .m00_axi_awsize     (m_axi_awsize),
        .m00_axi_awburst    (m_axi_awburst),
        .m00_axi_awlock     (m_axi_awlock),
        .m00_axi_awcache    (m_axi_awcache),
        .m00_axi_awprot     (m_axi_awprot),
        .m00_axi_awqos      (m_axi_awqos),
        .m00_axi_awvalid    (m_axi_awvalid),
        .m00_axi_awready    (m_axi_awready),
        .m00_axi_wdata      (m_axi_wdata),
        .m00_axi_wstrb      (m_axi_wstrb),
        .m00_axi_wlast      (m_axi_wlast),
        .m00_axi_wvalid     (m_axi_wvalid),
        .m00_axi_wready     (m_axi_wready),
        .m00_axi_bresp      (m_axi_bresp),
        .m00_axi_bvalid     (m_axi_bvalid),
        .m00_axi_bready     (m_axi_bready),

        // AXI-lite Slave (control interface)
        .s00_axi_aclk       (s_axi_aclk),
        .s00_axi_aresetn    (s_axi_aresetn),
        .s00_axi_awaddr     (accel_axi_awaddr),
        .s00_axi_awprot     (accel_axi_awprot),
        .s00_axi_awvalid    (accel_axi_awvalid),
        .s00_axi_awready    (accel_axi_awready),
        .s00_axi_wdata      (accel_axi_wdata),
        .s00_axi_wstrb      (accel_axi_wstrb),
        .s00_axi_wvalid     (accel_axi_wvalid),
        .s00_axi_wready     (accel_axi_wready),
        .s00_axi_bresp      (accel_axi_bresp),
        .s00_axi_bvalid     (accel_axi_bvalid),
        .s00_axi_bready     (accel_axi_bready),
        .s00_axi_araddr     (accel_axi_araddr),
        .s00_axi_arprot     (accel_axi_arprot),
        .s00_axi_arvalid    (accel_axi_arvalid),
        .s00_axi_arready    (accel_axi_arready),
        .s00_axi_rdata      (accel_axi_rdata),
        .s00_axi_rresp      (accel_axi_rresp),
        .s00_axi_rvalid     (accel_axi_rvalid),
        .s00_axi_rready     (accel_axi_rready),

        // Video stream output (unused in MicroBlaze system)
        .axi_stream_tvalid  (),
        .axi_stream_tdata   (),
        .axi_stream_tkeep   (),
        .axi_stream_tlast   (),
        .axi_stream_tready  (1'b0),
        .axi_stream_tuser   ()
    );

    // Status signal extraction (connect to internal signals of accelerator)
    // Note: You may need to modify accelerator_control.v to expose these signals
    assign task_state = 3'd0;        // TODO: Connect to actual task_state
    assign conv_state = 3'd0;        // TODO: Connect to actual conv_state
    assign accelerator_busy = 1'b0;  // TODO: Connect to actual busy signal
    assign task_done = 1'b0;         // TODO: Connect to actual task_done signal
    assign order_done = 1'b0;        // TODO: Connect to actual order_done signal
    assign order_count = 16'd0;      // TODO: Connect to actual order counter

endmodule
