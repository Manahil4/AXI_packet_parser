interface axi_st_output #(
    parameter ID_WIDTH = 11,
    parameter DATA_WIDTH = 128,
    parameter USER_WIDTH = 128,
    parameter DEST_WIDTH = 2
)(
    input logic clk,
    input logic rst_n
);
    // Signal declarations
    logic [DATA_WIDTH-1:0] tdata;
    logic [USER_WIDTH-1:0] tuser;
    logic tvalid;
    logic tready = 1;  // Default value
    logic tlast;
    logic [(DATA_WIDTH/8)-1:0] tkeep;

    // Modport for UVM monitor (observes DUT outputs)
    modport monitor_mp (
        input tdata, tuser, tvalid, tlast, tkeep,  // Monitor observes DUT outputs
        input tready,                               // Monitor observes ready signal
        input clk, rst_n
    );
endinterface