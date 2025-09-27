
//------------------------------------------------------------------------------
// Filename      : common_config.sv
// Description   : Stores common parameters for the entire AXI Stream Packet Parser TB
//------------------------------------------------------------------------------
//
class common_config extends uvm_object;

  // Command line argument processor
  uvm_cmdline_processor clp = uvm_cmdline_processor::get_inst();

  // Constructor
  function new(string name = "common_config");
    super.new(name);
  endfunction
  // Example common parameters
  int num_packets     = 100;       // Number of packets per sequence
  int watchdog_timer  = 1_000_000; // Timeout for simulations (cycles)

  // UVM factory registration
  `uvm_object_utils_begin(common_config)
    `uvm_field_int(num_packets,   UVM_DEC)
    `uvm_field_int(watchdog_timer, UVM_DEC)
  `uvm_object_utils_end


  // Read optional overrides from command line
  function void read_cmdline_args();
    string arg_value;
    if (clp.get_arg_value("+num_packets=", arg_value))
      num_packets = arg_value.atoi();
    if (clp.get_arg_value("+watchdog_timer=", arg_value))
      watchdog_timer = arg_value.atoi();
  endfunction

endclass