module tb_pkt_parser_prcr; 
  import uvm_pkg::*;
  import pkt_parser_pkg::*;

  // Clock and reset
  bit clk;
  bit rst_n;

  // Interface instances
  axi_st_input  #(.DATA_WIDTH(64), .USER_WIDTH(0)) axi_st_input_intf(.clk(clk), .rst_n(rst_n));
  axi_st_output #(.DATA_WIDTH(64), .USER_WIDTH(0)) axi_output_intf(.clk(clk), .rst_n(rst_n));

  // DUT instantiation
  pkt_parser_prcr dut (
    .clk          (clk),
    .rst_n        (rst_n),
    .s_axis_tdata (axi_st_input_intf.tdata),
    .s_axis_tvalid(axi_st_input_intf.tvalid),
    .s_axis_tready(axi_st_input_intf.tready),
    .s_axis_tlast (axi_st_input_intf.tlast),
    .s_axis_tkeep (axi_st_input_intf.tkeep),
    .m_axis_tdata (axi_output_intf.tdata),
    .m_axis_tvalid(axi_output_intf.tvalid),
    .m_axis_tready(axi_output_intf.tready),
    .m_axis_tlast (axi_output_intf.tlast),
    .m_axis_tkeep (axi_output_intf.tkeep)
  );

  // Initial/UVM Configuration
  initial begin
    rst_n = 0;
    #20 rst_n = 1;
    
    // Set full interfaces
    uvm_config_db #(virtual axi_st_input)::set(null, "*", "axi_inp_intf", axi_st_input_intf);
    uvm_config_db #(virtual axi_st_output)::set(null, "*", "axi_out_intf", axi_output_intf);
    
    // Set modports (optional - can also be set in test)
    // uvm_config_db #(virtual axi_st_input.monitor_mp)::set(null, "*", "axi_inp_monitor_mp", axi_st_input_intf.monitor_mp);
    // uvm_config_db #(virtual axi_st_output.monitor_mp)::set(null, "*", "axi_out_monitor_mp", axi_output_intf.monitor_mp);

    // Initialize interface signals
    axi_st_input_intf.tdata = 0;
    axi_st_input_intf.tuser = 0;
    axi_st_input_intf.tvalid = 0;
    axi_st_input_intf.tlast = 0;
    axi_st_input_intf.tkeep = 0;
    axi_output_intf.tready = 1;

    run_test();
  end

  // Clock generation
  always #5 clk = ~clk;
endmodule