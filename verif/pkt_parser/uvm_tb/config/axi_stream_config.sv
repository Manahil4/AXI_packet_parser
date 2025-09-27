//------------------------------------------------------------------------------
// Filename      : axi_stream_config.sv
// Description   : Unified configuration for AXI-Stream interfaces
//------------------------------------------------------------------------------
`ifndef AXI_STREAM_CONFIG_SV
`define AXI_STREAM_CONFIG_SV
//
class axi_stream_config extends uvm_object;

  uvm_cmdline_processor clp = uvm_cmdline_processor::get_inst();

  function new(string name = "axi_stream_config");
    super.new(name);
  endfunction

  //------------------------------------------
  // AXI Stream Interface Parameters
  //------------------------------------------
  int DATA_WIDTH          = 32;    // TDATA bus width in bits
  int USER_WIDTH          = 1;     // TUSER bus width in bits (sideband info)
  bit HAS_KEEP            = 1;     // TKEEP signal presence (byte validity)
//
  //------------------------------------------
  // Packet Constraints
  //------------------------------------------
  int min_packet_bytes    = 64;    // Minimum packet length (bytes)
  int max_packet_bytes    = 1500;  // Maximum packet length (bytes)
  //------------------------------------------
  // Protocol Features & Sideband Controls
  //------------------------------------------
  //------------------------------------------
  // Error Injection Control
  //------------------------------------------

// this is for selecting either ipv4 or ipv6, so we can stitch ethernet+ipv4/6
  bit select_ipv4        = 1;     // Select IPv4 for stitching, else IPv6
  // UVM factory registration
  `uvm_object_utils_begin(axi_stream_config)
    // Interface parameters
    `uvm_field_int(DATA_WIDTH,  UVM_DEFAULT)
    `uvm_field_int(USER_WIDTH,  UVM_DEFAULT)
    `uvm_field_int(HAS_KEEP,    UVM_DEFAULT)
    
    // Packet constraints
    `uvm_field_int(min_packet_bytes,       UVM_DEFAULT)
    `uvm_field_int(max_packet_bytes,       UVM_DEFAULT)
    
    // Protocol features
    `uvm_field_int(select_ipv4,            UVM_DEFAULT) // Select IPv4 / ipv6 for stitching 
  `uvm_object_utils_end

  // Read optional overrides from command line
  function void read_cmdline_args();
    string arg_value;
    // Interface parameters
    if (clp.get_arg_value("+DATA_WIDTH=", arg_value))          DATA_WIDTH = arg_value.atoi();
    if (clp.get_arg_value("+USER_WIDTH=", arg_value))          USER_WIDTH = arg_value.atoi();
    if (clp.get_arg_value("+HAS_KEEP=", arg_value))            HAS_KEEP = arg_value.atoi();
    
    // Packet constraints
    if (clp.get_arg_value("+min_packet_bytes=", arg_value))    min_packet_bytes = arg_value.atoi();
    if (clp.get_arg_value("+max_packet_bytes=", arg_value))    max_packet_bytes = arg_value.atoi();
    
    // Protocol features

     // here is selector for ipv4 or ipv6, so we can stitch ethernet+ipv4/6
     if (clp.get_arg_value("+select_ipv4=", arg_value))        select_ipv4 = arg_value.atoi();
  endfunction

  // Calculate bytes per transfer (beat)
  function int bytes_per_beat();
    return DATA_WIDTH / 8;
  endfunction


endclass : axi_stream_config

`endif 