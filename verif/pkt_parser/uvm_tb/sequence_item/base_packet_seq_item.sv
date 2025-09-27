
`ifndef BASE_PACKET_SEQ_ITEM_SV
`define BASE_PACKET_SEQ_ITEM_SV

class base_packet_seq_item extends uvm_sequence_item;

  // constructor
  function new(string name = "base_packet_seq_item");
    super.new(name);
  endfunction
  
  // clone helper
  function base_packet_seq_item clone();
    base_packet_seq_item c;
    $cast(c, super.clone());
    return c;
  endfunction

  // ---------------------------
  // Stimulus / INPUT (driven), I don't know how these input fields map to tdata in axi stream, does i need to map it here through vif?
  // ---------------------------
  rand bit [47:0] dst_mac;        // ethernet dst (input)
  rand bit [47:0] src_mac;        // ethernet src (input)
  rand bit [15:0] ether_type;     // 0x0800 / 0x86DD (input)
  rand byte       payload[];      // raw payload to be sent (input)

//
  // ---------- -----------------
  // Parsed Metadata / OUTPUT (expected from DUT)
  // These are the fields the scoreboard will compare (no NOCOMPARE).
  
  `uvm_object_utils_begin(base_packet_seq_item)
    // stimulus - do not compare (we use NOCOMPARE because scoreboard compares parsed outputs)
    `uvm_field_int(dst_mac,    UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(src_mac,    UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_int(ether_type, UVM_ALL_ON | UVM_NOCOMPARE)
    `uvm_field_array_int(payload, UVM_ALL_ON | UVM_NOCOMPARE)

  `uvm_object_utils_end


  // display (useful debugging)
  virtual function void display(string name = "base_packet_seq_item");
    string msg;
    msg = $sformatf("\n=== %s ===\n", name);
    msg = {msg, $sformatf("INPUT: dst_mac=%012h src_mac=%012h ether_type=%04h\n",dst_mac, src_mac, ether_type)};
    msg = {msg, $sformatf("INPUT: payload_len=%0d\n",payload.size())};
    // msg = {msg, $sformatf("PARSED: dst_mac=%012h src_mac=%012h ether_type=%04h\n",parsed_dst_mac, parsed_src_mac, parsed_ether_type)};
    // msg = {msg, $sformatf("PARSED FLAGS: pkt_valid=%0b ipv6=%0b err=%0d\n",pkt_valid_flag, ipv6_detected, parser_error)};
    `uvm_info(name, msg, UVM_MEDIUM)
  endfunction

endclass : base_packet_seq_item

`endif // BASE_PACKET_SEQ_ITEM_SV
