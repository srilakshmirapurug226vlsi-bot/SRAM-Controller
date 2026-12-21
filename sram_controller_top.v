module sram_controller_top #(
    parameter ADDR_WIDTH = 10,
    parameter DATA_WIDTH = 32,
    parameter NUM_BANKS  = 4
)(
    input  wire                    clk,
    input  wire                    rst_n,
    input  wire                    req,
    input  wire                    we,
    input  wire [ADDR_WIDTH-1:0]   addr,
    input  wire [DATA_WIDTH-1:0]   wdata,
    input  wire [3:0]              wmask,
    output reg  [DATA_WIDTH-1:0]   rdata,
    output reg                     ack
);

    wire [1:0] bank_sel  = addr[9:8];
    wire [7:0] word_addr = addr[7:0];

    reg [NUM_BANKS-1:0]  csb_reg;
    reg                  web_reg;
    reg [7:0]            addr_reg;
    reg [DATA_WIDTH-1:0] wdata_reg;
    reg [3:0]            wmask_reg;
    reg [1:0]            bank_sel_d1;
    reg                  read_pending;

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            csb_reg      <= {NUM_BANKS{1'b1}};
            web_reg      <= 1'b1;
            addr_reg     <= 8'd0;
            wdata_reg    <= {DATA_WIDTH{1'b0}};
            wmask_reg    <= 4'b0000;
            bank_sel_d1  <= 2'b00;
            read_pending <= 1'b0;
            ack          <= 1'b0;
        end else begin
            csb_reg      <= {NUM_BANKS{1'b1}};
            web_reg      <= 1'b1;
            ack          <= 1'b0;
            read_pending <= 1'b0;

            if (req && !read_pending && !ack) begin
                for (i = 0; i < NUM_BANKS; i = i + 1) begin
                    if (bank_sel == i[1:0])
                        csb_reg[i] <= 1'b0;
                end

                web_reg     <= ~we;
                addr_reg    <= word_addr;
                wdata_reg   <= wdata;
                wmask_reg   <= wmask;
                bank_sel_d1 <= bank_sel;

                if (we)
                    ack <= 1'b1;
                else
                    read_pending <= 1'b1;
            end else if (read_pending) begin
                ack <= 1'b1;
            end
        end
    end

    wire [DATA_WIDTH-1:0] macro_dout [0:NUM_BANKS-1];

    genvar b;
    generate
        for (b = 0; b < NUM_BANKS; b = b + 1) begin : gen_sram_banks
            sky130_sram_1kbyte_1rw1r_32x256_8 u_sram_bank (
                .clk0   (clk),
                .csb0   (csb_reg[b]),
                .web0   (web_reg),
                .wmask0 (wmask_reg),
                .addr0  (addr_reg),
                .din0   (wdata_reg),
                .dout0  (macro_dout[b]),
                .clk1   (1'b0),
                .csb1   (1'b1),
                .addr1  (8'd0),
                .dout1  ()
            );
        end
    endgenerate

    reg [DATA_WIDTH-1:0] muxed_rdata;
    always @(*) begin
        case (bank_sel_d1)
            2'b00:   muxed_rdata = macro_dout[0];
            2'b01:   muxed_rdata = macro_dout[1];
            2'b10:   muxed_rdata = macro_dout[2];
            2'b11:   muxed_rdata = macro_dout[3];
            default: muxed_rdata = {DATA_WIDTH{1'b0}};
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rdata <= {DATA_WIDTH{1'b0}};
        else if (read_pending)
            rdata <= muxed_rdata;
    end
endmodule
