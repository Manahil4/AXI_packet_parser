
package pkt_parser_pkg;                       // package declaration
  `include "uvm_macros.svh" 
  import uvm_pkg::*;                  // import UVM package

  //configs
  `include "axi_stream_config.sv"
  `include "common_config.sv"
  // Sequence Item
  `include "base_packet_seq_item.sv"
  `include "ipv4_packet_seq_item.sv"
  `include "ipv6_packet_seq_item.sv"
  // output seq item
  `include "output_item.sv"


  // Drivers
  `include "axi_input_driver.sv"
  // Monitor
  `include "axi_input_monitor.sv"
  `include "axi_output_monitor.sv"
  // Agents 
  `include "axi_input_agent.sv"
  `include "axi_output_agent.sv"
  // Scoreboard
  `include "pkt_parser_scoreboard.sv"
  // Sequences
  `include "base_packet_sequence.sv"
  `include "ipv4_sequence.sv"
  `include "ipv6_sequence.sv"
  `include "axi_stitched_pkt_seq.sv"
  
  // Enironment 
  `include "pkt_parser_env.sv"
  // Tests
  `include "pkt_parser_base_test.sv"
  `include "../test/short_test/test.sv"
  
endpackage 

