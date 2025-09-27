class pkt_parser_scoreboard extends uvm_component;
  `uvm_component_utils(pkt_parser_scoreboard)

  // Analysis imports from monitors
  uvm_analysis_imp #(output_item, pkt_parser_scoreboard) egrs_imp_export;
  uvm_analysis_imp #(base_packet_seq_item,  pkt_parser_scoreboard) ingr_imp_export;

  // Queue of inputs for reference
  output_item in_q[$];
  int ap_pp_ingr_pkg_cnt;int match, mismatch;
uvm_event     in_scb_evnt  ;
common_config common_cfg   ;

//what's the difference between build_phase and new
  function new(string name, uvm_component parent);
  // function void build_phase(uvm_phase phase);
    super.new(name, parent);
    egrs_imp_export = new("egrs_imp_export", this);
    ingr_imp_export  = new("ingr_imp_export", this);
    in_scb_evnt     = uvm_event_pool::get_global("ingr_scb_event");
    // in_scb_evnt     = uvm_event_pool::get_global("in_scb_event");
     uvm_config_db #(common_config)::get(this, "*", "common_cfg", common_cfg);

  endfunction

  // Handle input packets from input monitor
  virtual function void write_ingrs(base_packet_seq_item in_txn);
  // Generate expected output
  output_item expected;
    expected = gen_expected(in_txn);
    in_q.push_back(expected);
      ap_pp_ingr_pkg_cnt++        ;
    // in_q.push_back(in_txn.clone());//what's this clne func do? why not directly pass explected
    `uvm_info("SCOREBOARD", $sformatf("Received input packet, queued %0d packets", in_q.size()), UVM_LOW);
  endfunction
virtual function void write_egrs (output_item actual);
output_item expected;
    if (in_q.size() == 0)
      `uvm_error("SCB", $sformatf("Data not Present"))
    else 
      expected = in_q.pop_front();
    
    if(actual.compare(expected)) 
      match++;
    else begin
      mismatch++;
    end
  endfunction  
  // Handle output packets from output monitor
 


function output_item gen_expected(base_packet_seq_item in_txn);
  output_item exp;
  ipv4_packet_seq_item p4;
  ipv6_packet_seq_item p6;
  exp = output_item::type_id::create("exp");

  // Copy payload
  exp.payload_length = in_txn.payload.size();
  exp.payload = new[exp.payload_length];
  for (int i=0; i<exp.payload_length; i++)
    exp.payload[i] = in_txn.payload[i];

  // Metadata extraction depends on type
  if ($cast(p4, in_txn)) begin
    exp.src_addr      = p4.src_ip4;
    exp.protocol_type = p4.protocol;
    exp.header_offset = p4.ihl * 4;      // IPv4 header length in bytes
    exp.total_length  = p4.total_length;
    exp.pkt_type      = "ipv4"; 
  end
  else if ($cast(p6, in_txn)) begin
    exp.src_addr      = p6.src_ip;
    exp.protocol_type = p6.next_hdr;
    exp.header_offset = 40;              // IPv6 fixed header size
    exp.total_length  = p6.payload_length + 40; // hdr + payload
    exp.pkt_type      = "ipv6";
  end
  else begin
    `uvm_error("SCOREBOARD", "Unknown packet type received in scoreboard")
  end

  return exp;
endfunction
// I don't think we need this raise and drop objections in main_phase since env will drop as soon as it recieves trigger from scoreboard
// virtual function main_phase(uvm_phase phase);
//     phase.raise_objection(this);
//     // Wait until all expected packets have been received
//     wait (in_q.size() == 0 && ap_pp_ingr_pkg_cnt == common_cfg.num_packets);
//     `uvm_info("SCOREBOARD", "All packets processed", UVM_LOW)
//     phase.drop_objection(this);
//   endfunction
  virtual task main_phase(uvm_phase phase);
    super.main_phase(phase);
    wait(common_cfg.num_packets == match+mismatch );
    in_scb_evnt.trigger();
  endtask // main_phase


  virtual function void report_phase(uvm_phase phase);
    `uvm_info("SCOREBOARD", $sformatf("Scoreboard results: matched=%0d, mismatched=%0d, in_q=%0d",
                                      match, mismatch, in_q.size()), UVM_LOW)
  endfunction
endclass
//metadata