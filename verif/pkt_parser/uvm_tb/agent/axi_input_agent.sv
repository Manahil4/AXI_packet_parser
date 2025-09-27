
class axi_input_agent extends uvm_agent;
  `uvm_component_utils(axi_input_agent)
  
  axi_input_driver drvr;
  axi_input_monitor mntr;
  //as yu know axi_stitched_pkt_seq generates ipv4/6 seq item which are childs of base seq so what should be seqcnr type while i ddn't make any sqncr , so does i  need to make iiiiit
  uvm_sequencer #(base_packet_seq_item) sqncr;
  
  function new(string name = "axi_input_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  // =============================
  // Build Phase Method
  // =============================
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sqncr = uvm_sequencer#(base_packet_seq_item)::type_id::create("sqncr", this);
    mntr = axi_input_monitor::type_id::create("mntr", this);
    drvr = axi_input_driver::type_id::create("drvr", this);
  endfunction

  // =============================
  // Connect Phase Method
  // =============================
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    drvr.seq_item_port.connect(sqncr.seq_item_export);
  endfunction

endclass
  