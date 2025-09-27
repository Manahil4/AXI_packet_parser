class pkt_parser_base_test extends uvm_test;
  `uvm_component_utils(pkt_parser_base_test)

  // Component handles
  pkt_parser_env       env;
  common_config        common_cfg;
  axi_stream_config    axi_cfg;
  
  // Virtual Interfaces
  virtual axi_st_input            axi_inp_intf;
  virtual axi_st_output           axi_output_intf;

  function new(string name = "pkt_parser_base_test", uvm_component parent=null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    common_cfg = common_config::type_id::create("common_cfg", this);
    axi_cfg  = axi_stream_config::type_id::create("axi_cfg", this);
    
    uvm_config_db #(common_config)::set(this, "*", "common_cfg", common_cfg);
    uvm_config_db #(axi_stream_config)::set(this, "*", "axi_cfg", axi_cfg);
    
    // Create environment
    env = pkt_parser_env::type_id::create("env", this);

    // Get virtual interfaces
    if (!uvm_config_db#(virtual axi_st_input)::get(this, "", "axi_inp_intf", axi_inp_intf))
      `uvm_fatal("TEST", "Did not get axi_inp_intf")
    if (!uvm_config_db#(virtual axi_st_output)::get(this, "", "axi_out_intf", axi_output_intf))
      `uvm_fatal("TEST", "Did not get axi_out_intf")
            
    // Set modports for components
    uvm_config_db#(virtual axi_st_input.driver_mp)::set(this, "pkt_parser_env.ingr_agnt.drvr", "vif", axi_inp_intf.driver_mp);
    uvm_config_db#(virtual axi_st_input.monitor_mp)::set(this, "pkt_parser_env.ingr_agnt.mntr", "vif", axi_inp_intf.monitor_mp);
    uvm_config_db#(virtual axi_st_output.monitor_mp)::set(this, "pkt_parser_env.egrs_agnt.mntr", "vif", axi_output_intf.monitor_mp);
  endfunction

  virtual task reset_phase(uvm_phase phase);
    phase.raise_objection(this);
    `uvm_info("pkt_parser_base_test", "Starting reset_phase..", UVM_MEDIUM)
    super.reset_phase(phase);
    vif_init_zero(); 
    `uvm_info("pkt_parser_base_test", "reset_phase done..", UVM_MEDIUM)
    repeat (100) @(posedge axi_inp_intf.clk); // idle cycles
    phase.drop_objection(this);
  endtask

  task vif_init_zero();
    // Initialize input interface signals (driven by testbench)
    axi_inp_intf.tdata = 0;
    axi_inp_intf.tuser = 0;
    axi_inp_intf.tvalid = 0;
    axi_inp_intf.tlast = 0;
    axi_inp_intf.tkeep = 0;
    
    // Initialize output interface signals (driven by testbench)
    axi_output_intf.tready = 1; // Set ready to 1 by default
  endtask
endclass