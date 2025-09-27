class pkt_parser_env extends uvm_env;
  `uvm_component_utils(pkt_parser_env)

  // =============================
  // Constructor Method
  // =============================
  function new(string name="pkt_parser_env", uvm_component parent=null);
    super.new(name, parent);
  endfunction
//
  // Internal Signals and Handles Declaration
  axi_input_agent               ingr_agnt     ;
  axi_output_agent               egrs_agnt     ;
  pkt_parser_scoreboard              scrbrd        ;
  int                     wd_timer      ;
  common_config           common_cfg    ;
  uvm_event               in_scb_evnt  ;

  // =============================
  // Build Phase Method
  // =============================
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);    
    // Creating Agents pkt_parser_scoreboard
    ingr_agnt   = axi_input_agent::type_id::create("ingr_agnt", this);
    egrs_agnt   = axi_output_agent::type_id::create("egrs_agnt", this);
    scrbrd      = pkt_parser_scoreboard::type_id::create("scrbrd", this);
    in_scb_evnt = uvm_event_pool::get_global("ingr_scb_event");
    // Getting common_config
    uvm_config_db #(common_config)::get(this, "*", "common_cfg", common_cfg);
    // // Implicit Call for inp_sequence
    // uvm_config_db#(uvm_object_wrapper)::set(this,"ingr_agnt.sqncr.main_phase", "default_sequence", base_packet_seq_item::type_id::get());
  endfunction  //build_phase

  // =============================
  // Connect Phase Method
  // =============================
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    //connecting analysis port to pkt_parser_scoreboard
    ingr_agnt.mntr.mon_analysis_port.connect(scrbrd.ingr_imp_export);
    egrs_agnt.mntr.mon_analysis_port.connect(scrbrd.egrs_imp_export);
  endfunction  //connect_phase

  virtual task main_phase(uvm_phase phase);
    phase.raise_objection(this);
    `uvm_info("pkt_parser_env", "Starting main_phase.. ", UVM_MEDIUM)
    super.main_phase(phase);
     wd_timer = common_cfg.watchdog_timer;


    fork
      begin
        #wd_timer;
        `uvm_error("pkt_parser_env", $sformatf("wd_timer Timed out"))
        //#500
      end
      begin
         in_scb_evnt.wait_trigger();
         // idle time at the end of simulation
        `uvm_info("pkt_parser_env", "pkt_parser_scoreboard Verification Complete..", UVM_MEDIUM)
      end
    join_any
    `uvm_info("pkt_parser_env", "main_phase done.. ", UVM_MEDIUM)
    phase.drop_objection(this);
  
  endtask // main_phase

endclass
