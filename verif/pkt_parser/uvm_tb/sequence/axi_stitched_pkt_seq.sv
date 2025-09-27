// I'm not using axi_stitched_ppkt_seq_item, as I'm following below approach for AXI stitching
//Model B:Stitched sequence is just a dispatcher that runs either ipv4_sequence or ipv6_sequence. In that case, the stitched item is unused.
//This seq doesn’t actually generate or send stitched seq items to the driver.

// Instead, it selects which child sequence to start (ipv4_sequence or ipv6_sequence).

// That means the driver only ever sees ipv4_packet_seq_item or ipv6_packet_seq_item. The stitched item is never created, randomized, or sent.
// I dropped the #(axi_stitched_pkt_seq_item) parameter from class axi_stitched_pkt_seq extends uvm_sequence #(axi_stitched_pkt_seq_item); , as this seq doesn't generate it

class axi_stitched_pkt_seq extends uvm_sequence #(base_packet_seq_item); 
  `uvm_object_utils(axi_stitched_pkt_seq)
  ipv4_sequence ipv4_seq;
  ipv6_sequence ipv6_seq;

  axi_stream_config    ax_cfg;

  function new(string name="axi_stitched_pkt_seq");
    super.new(name);
  endfunction

  virtual task body();
  // Decide which sub-sequence to run
  if (ax_cfg.select_ipv4) begin
     ipv4_seq = ipv4_sequence::type_id::create("ipv4_seq");
    ipv4_seq.start(m_sequencer);
  end
  else begin
     ipv6_seq = ipv6_sequence::type_id::create("ipv6_seq");
    ipv6_seq.start(m_sequencer);
  end
endtask

endclass

//Model A; 
//class axi_stitched_pkt_seq extends uvm_sequence #(axi_stitched_pkt_seq_item);
//   `uvm_object_utils(axi_stitched_pkt_seq)

//   virtual task body();
//     axi_stitched_pkt_seq_item req = axi_stitched_pkt_seq_item::type_id::create("req");

//     start_item(req);
//     if (!req.randomize()) `uvm_fatal("SEQ", "Randomization failed")

//     // Randomize/compose sub-items
//     req.base = base_pkt_seq_item::type_id::create("base");
//     void'(req.base.randomize());

//     if (req.use_ipv4) begin
//       req.ipv4 = ipv4_pkt_seq_item::type_id::create("ipv4");
//       void'(req.ipv4.randomize());
//     end else begin
//       req.ipv6 = ipv6_pkt_seq_item::type_id::create("ipv6");
//       void'(req.ipv6.randomize());
//     end

//     finish_item(req);
//   endtask
// endclass
