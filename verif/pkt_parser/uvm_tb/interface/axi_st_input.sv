interface axi_st_input #(
    parameter ID_WIDTH = 11,
    parameter DATA_WIDTH = 128,
    parameter USER_WIDTH = 3,
    parameter DEST_WIDTH = 2
)(
    input logic clk,
    input logic rst_n
);
    // Signal declarations
    logic [DATA_WIDTH-1:0] tdata;
    logic [USER_WIDTH-1:0] tuser;
    logic tvalid;
    logic tready;
    logic tlast;
    logic [(DATA_WIDTH/8)-1:0] tkeep;

    // Modport for UVM driver (testbench drives DUT slave)
    modport driver_mp (
        output tdata, tuser, tvalid, tlast, tkeep,  // Driver outputs to DUT
        input tready,                                // Driver inputs from DUT
        input clk, rst_n
    );

    // Modport for UVM monitor (passive observation)
    modport monitor_mp (
        input tdata, tuser, tvalid, tready, tlast, tkeep,  // Monitor observes all
        input clk, rst_n
    );
endinterface
