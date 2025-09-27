class axi_output_agent extends uvm_agent;
  `uvm_component_utils(axi_output_agent)

  function new(string name="axi_output_agent", uvm_component parent=null);
    super.new(name, parent);
  endfunction

  axi_output_monitor mntr;  // Changed to AXI-specific monitor

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mntr = axi_output_monitor::type_id::create("mntr", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
  endfunction
endclass