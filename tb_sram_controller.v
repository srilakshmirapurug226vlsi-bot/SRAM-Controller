`timescale 1ns / 1ps

module tb_sram_controller;

    parameter ADDR_WIDTH = 10;
    parameter DATA_WIDTH = 32;
    parameter NUM_BANKS  = 4;

    reg                   clk;
    reg                   rst_n;
    reg                   req;
    reg                   we;
    reg  [ADDR_WIDTH-1:0] addr;
    reg  [DATA_WIDTH-1:0] wdata;
    reg  [3:0]            wmask;
    wire [DATA_WIDTH-1:0] rdata;
    wire                  ack;

    sram_controller_top #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_BANKS(NUM_BANKS)
    ) dut (
        .clk   (clk),
        .rst_n (rst_n),
        .req   (req),
        .we    (we),
        .addr  (addr),
        .wdata (wdata),
        .wmask (wmask),
        .rdata (rdata),
        .ack   (ack)
    );

    always #5 clk = ~clk;

    task write_mem(input [9:0] t_addr, input [31:0] t_data, input [3:0] t_mask);
        begin
            @(posedge clk);
            req   <= 1'b1;
            we    <= 1'b1;
            addr  <= t_addr;
            wdata <= t_data;
            wmask <= t_mask;
            @(posedge clk);
            while (!ack) @(posedge clk);
            req   <= 1'b0;
            we    <= 1'b0;
            $display("[WRITE] Time=%0t | Bank=%0d | Addr=0x%03h | Data=0x%08h | Mask=%b",
                     $time, t_addr[9:8], t_addr, t_data, t_mask);
        end
    endtask

    task read_mem(input [9:0] t_addr);
        begin
            @(posedge clk);
            req  <= 1'b1;
            we   <= 1'b0;
            addr <= t_addr;
            @(posedge clk);
            while (!ack) @(posedge clk);
            req  <= 1'b0;
            $display("[READ ] Time=%0t | Bank=%0d | Addr=0x%03h | RData=0x%08h",
                     $time, t_addr[9:8], t_addr, rdata);
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_sram_controller);

        clk   = 0;
        rst_n = 0;
        req   = 0;
        we    = 0;
        addr  = 0;
        wdata = 0;
        wmask = 4'b0000;

        #20 rst_n = 1;

        write_mem(10'h005, 32'hAAAA_1111, 4'b1111);
        write_mem(10'h10A, 32'hBBBB_2222, 4'b1111);
        write_mem(10'h210, 32'hCCCC_3333, 4'b1111);
        write_mem(10'h3FF, 32'hDDDD_4444, 4'b1111);

        write_mem(10'h005, 32'h0000_0099, 4'b0001);

        read_mem(10'h005);
        read_mem(10'h10A);
        read_mem(10'h210);
        read_mem(10'h3FF);

        #30;
        $display("=== Simulation Completed Successfully ===");
        $finish;
    end

endmodule

module sky130_sram_1kbyte_1rw1r_32x256_8 (
    input  wire        clk0,
    input  wire        csb0,
    input  wire        web0,
    input  wire [3:0]  wmask0,
    input  wire [7:0]  addr0,
    input  wire [31:0] din0,
    output reg  [31:0] dout0,
    input  wire        clk1,
    input  wire        csb1,
    input  wire [7:0]  addr1,
    output reg  [31:0] dout1
);
    reg [31:0] mem [0:255];

    always @(posedge clk0) begin
        if (!csb0) begin
            if (!web0) begin
                if (wmask0[0]) mem[addr0][7:0]   <= din0[7:0];
                if (wmask0[1]) mem[addr0][15:8]  <= din0[15:8];
                if (wmask0[2]) mem[addr0][23:16] <= din0[23:16];
                if (wmask0[3]) mem[addr0][31:24] <= din0[31:24];
            end else begin
                dout0 <= mem[addr0];
            end
        end
    end
endmodule
